-- Effetti sonori sintetizzati al volo (nessun file audio).
local Sfx = {defs = {}, sources = {}, enabled = false, tickStep = 0}

local RATE = 44100
local TWO_PI = math.pi * 2

-- o = {wave, freq, freqEnd, steps, dur, attack, decay, vol}
-- steps: elenco di frequenze suonate in sequenza (arpeggio) al posto di freq.
function Sfx.synth(o)
  local dur = o.dur or 0.1
  local n = math.floor(dur * RATE)
  local sd = love.sound.newSoundData(n, RATE, 16, 1)
  local wave = o.wave or "square"
  local f0 = o.freq or 440
  local f1 = o.freqEnd or f0
  local attack = math.max(o.attack or 0.004, 1 / RATE)
  local decay = math.max(o.decay or dur, 1e-3)
  local vol = o.vol or 0.5
  local steps = o.steps
  local rng = love.math.newRandomGenerator(o.seed or 7)
  local phase, noiseVal, noiseLeft = 0, 0, 0
  for i = 0, n - 1 do
    local t = i / RATE
    local p = i / math.max(1, n - 1)
    local f
    if steps then
      f = steps[math.min(#steps, math.floor(p * #steps) + 1)]
    else
      f = f0 + (f1 - f0) * p
    end
    phase = (phase + f / RATE) % 1
    local s
    if wave == "square" then
      s = phase < 0.5 and 1 or -1
    elseif wave == "triangle" then
      s = 1 - 4 * math.abs(phase - 0.5)
    elseif wave == "saw" then
      s = 2 * phase - 1
    elseif wave == "sine" then
      s = math.sin(phase * TWO_PI)
    else
      noiseLeft = noiseLeft - 1
      if noiseLeft <= 0 then
        noiseVal = rng:random() * 2 - 1
        noiseLeft = math.max(1, math.floor(RATE / math.max(f, 1)))
      end
      s = noiseVal
    end
    local env
    if steps then
      local seg = 1 / #steps
      local local_t = (p % seg) / seg * (dur / #steps)
      env = local_t < attack and local_t / attack or math.exp(-(local_t - attack) / decay)
    else
      env = t < attack and t / attack or math.exp(-(t - attack) / decay)
    end
    local tail = dur - t
    if tail < 0.005 then env = env * math.max(0, tail / 0.005) end
    local v = s * env * vol
    if v > 1 then v = 1 elseif v < -1 then v = -1 end
    sd:setSample(i, v)
  end
  return sd
end

Sfx.defs = {
  deal  = {wave = "noise", freq = 7000, freqEnd = 2500, dur = 0.08, attack = 0.002, decay = 0.03, vol = 0.3},
  play  = {wave = "noise", freq = 3500, freqEnd = 700, dur = 0.12, attack = 0.001, decay = 0.04, vol = 0.45},
  hover = {wave = "sine", freq = 880, freqEnd = 1000, dur = 0.04, decay = 0.02, vol = 0.12},
  trick = {wave = "square", steps = {392, 523, 659}, dur = 0.21, decay = 0.05, vol = 0.18},
  tick  = {wave = "square", freq = 523.25, dur = 0.07, decay = 0.03, vol = 0.18},
  molt  = {wave = "saw", freq = 220, freqEnd = 520, dur = 0.22, decay = 0.1, vol = 0.22},
  joker = {wave = "triangle", freq = 660, freqEnd = 1320, dur = 0.14, decay = 0.07, vol = 0.32},
  life  = {wave = "square", freq = 240, freqEnd = 70, dur = 0.45, attack = 0.01, decay = 0.2, vol = 0.25},
  coin  = {wave = "square", steps = {988, 1319}, dur = 0.16, decay = 0.06, vol = 0.18},
  buy   = {wave = "triangle", steps = {523, 659, 784, 1047}, dur = 0.28, decay = 0.06, vol = 0.32},
  boss  = {wave = "saw", freq = 110, freqEnd = 52, dur = 0.9, attack = 0.04, decay = 0.5, vol = 0.32},
  click = {wave = "square", freq = 1200, dur = 0.03, decay = 0.012, vol = 0.15},
}

local POOL = 4

function Sfx.init()
  Sfx.enabled = false
  if not love.audio or not love.sound then return end
  for name, def in pairs(Sfx.defs) do
    local ok, sd = pcall(Sfx.synth, def)
    if ok then
      local pool = {}
      for i = 1, POOL do
        local ok2, src = pcall(love.audio.newSource, sd, "static")
        if ok2 then pool[i] = src end
      end
      if #pool > 0 then Sfx.sources[name] = {list = pool, next = 1} end
    end
  end
  Sfx.enabled = next(Sfx.sources) ~= nil
end

function Sfx.resetTick()
  Sfx.tickStep = 0
end

-- Il tono di "tick" sale di un semitono a ogni chiamata (massimo due ottave).
function Sfx.nextTickPitch()
  local p = 2 ^ (math.min(Sfx.tickStep, 24) / 12)
  Sfx.tickStep = Sfx.tickStep + 1
  return p
end

local function volume()
  local ok, Settings = pcall(require, "src.settings")
  if ok and Settings.get then return Settings.get("volume") or 0.7 end
  return 0.7
end

function Sfx.play(name, pitch)
  if not Sfx.enabled then return end
  local slot = Sfx.sources[name]
  if not slot then return end
  if name == "tick" and not pitch then pitch = Sfx.nextTickPitch() end
  local src = slot.list[slot.next]
  slot.next = slot.next % #slot.list + 1
  pcall(function()
    src:stop()
    src:setPitch(pitch or 1)
    src:setVolume(volume())
    src:play()
  end)
end

return Sfx
