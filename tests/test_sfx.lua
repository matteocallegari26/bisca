local T = require("tests.runner"); local Sfx = require("src.audio.sfx")
T.describe("sfx", function()
T.it("sintesi audio", function()
  local sd = Sfx.synth{wave = "square", freq = 440, dur = 0.1, attack = 0.01, decay = 0.05, vol = 0.5}
  T.eq(sd:getSampleCount(), math.floor(0.1 * 44100))
  for i = 0, sd:getSampleCount() - 1, 97 do local s = sd:getSample(i); T.ok(s >= -1 and s <= 1) end
  for _, w in ipairs({"triangle", "saw", "sine", "noise"}) do
    local d = Sfx.synth{wave = w, freq = 300, freqEnd = 600, dur = 0.05, vol = 1}; T.ok(d:getSampleCount() > 0, w)
  end
end)
T.it("senza audio play non fa nulla e il tick sale di semitono", function()
  Sfx.init(); Sfx.play("click"); Sfx.play("nonesiste")
  Sfx.resetTick(); local a = Sfx.nextTickPitch(); local b = Sfx.nextTickPitch()
  T.near(b / a, 2 ^ (1 / 12), 1e-9); Sfx.resetTick(); T.near(Sfx.nextTickPitch(), a, 1e-9)
  for _, n in ipairs({"deal", "play", "hover", "trick", "tick", "molt", "joker", "life", "coin", "buy", "boss", "click"}) do
    T.ok(Sfx.defs[n] ~= nil, n)
  end
end)
end)
