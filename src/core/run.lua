-- Stato di una partita: giri, mani, vite, monete, boss, jolly, negozio (spec 7–10).

local Config = require("src.core.config")
local Rng = require("src.core.rng")
local Mano = require("src.core.mano")
local Jokers = require("src.core.jokers")
local Bosses = require("src.core.bosses")
local Scoring = require("src.core.scoring")
local Bot = require("src.core.bot")

local Run = {}
Run.__index = Run

Run.VERSION = 1

function Run.new(opts)
  opts = opts or {}
  local r = setmetatable({}, Run)
  r.seed = opts.seed or os.time()
  r.rng = Rng.new(r.seed)
  r.giro = 0
  r.manoIndex = 0
  r.lives = Config.startLives
  r.coins = Config.startCoins
  r.score = 0
  r.sorsi = 0
  r.jokers = {}
  r.nBots = Config.startBots   -- quanti bot siedono a inizio giro
  r.bots = {}                  -- {who = personaggio, lives, matto?}, nell'ordine dei posti
  r.seats = nil                -- posti in gioco nella mano: seats[p] = 1 (giocatore) o 1 + indice in bots
  r.dealer = nil
  r.boss = nil
  r.bossQueue = {}
  r.hitsThisGiro = 0
  r.lifePurchases = 0
  r.gameOver = false
  r.mattoUsed = false      -- la vita del matto è una sola per partita: va al primo che cade
  r.mattoMine = false      -- l'ha avuta il giocatore
  r.shop = nil
  return r
end

function Run:rules()
  return self.boss and self.boss.rules or {}
end

function Run:nPlayers()
  return self.seats and #self.seats or 1 + self.nBots
end

function Run:handSize()
  return Config.handSizes[math.max(1, self.manoIndex)]
end

function Run:botLevel()
  return Bot.levelForGiro(math.max(1, self.giro))
end

-- Il bot che siede al posto p (2..nPlayers) nella mano in corso.
function Run:botAt(p)
  return self.bots[(self.seats and self.seats[p] or p) - 1]
end

function Run:botName(p)
  local b = self:botAt(p)
  local who = b and b.who or p - 1
  return Config.botNames[who] or ("Bot " .. who)
end

-- Il primo personaggio libero dopo quello dato; se sono tutti seduti, lui stesso.
local function freeWho(self, after)
  local taken, n = {}, #Config.botNames
  for _, b in pairs(self.bots) do taken[b.who] = true end
  for k = 1, n do
    local who = (after + k - 1) % n + 1
    if not taken[who] then return who end
  end
  return after
end

-- Riempie il tavolo: ogni posto vuoto o di un eliminato va a un bot nuovo.
function Run:fillTable()
  while #self.bots > self.nBots do table.remove(self.bots) end
  for i = 1, self.nBots do
    local b = self.bots[i]
    if not b or b.lives <= 0 then
      self.bots[i] = {who = freeWho(self, b and b.who or i - 1), lives = Config.startLives}
    end
  end
end

local function botsAlive(self)
  local n = 0
  for _, b in ipairs(self.bots) do if b.lives > 0 then n = n + 1 end end
  return n
end

local function fillBossQueue(self)
  if #self.bossQueue == 0 then
    for i, b in ipairs(Bosses.defs) do self.bossQueue[i] = b.id end
    Rng.shuffle(self.bossQueue, self.rng)
  end
end

function Run:nextBoss()
  fillBossQueue(self)
  local id = table.remove(self.bossQueue, 1)
  return Bosses.byId[id]
end

-- Il prossimo boss senza toglierlo dalla coda (per l'avviso nel negozio).
function Run:peekBoss()
  fillBossQueue(self)
  return Bosses.byId[self.bossQueue[1]]
end

function Run:isBossGiro(g)
  return g % Config.bossEvery == 0
end

function Run:startGiro()
  self.giro = self.giro + 1
  self.shop = nil     -- il negozio si chiude quando parte il giro
  self.manoIndex = 0
  self.hitsThisGiro = 0
  self.boss = nil
  self:fillTable()
  if self:isBossGiro(self.giro) then self.boss = self:nextBoss() end
  for _, inst in ipairs(self.jokers) do
    local def = Jokers.byId[inst.id]
    if def and def.onGiroStart then def.onGiroStart(inst.state) end
  end
  return {giro = self.giro, boss = self.boss}
end

function Run:newMano()
  self.manoIndex = self.manoIndex + 1
  local rules = self:rules()
  if botsAlive(self) == 0 then self:fillTable() end      -- eliminati tutti: tavolo nuovo
  self.seats = {1}
  for i, b in ipairs(self.bots) do if b.lives > 0 then self.seats[#self.seats + 1] = i + 1 end end
  -- il mazziere gira tra i posti fissi e salta chi è uscito
  local n = 1 + #self.bots
  if rules.notaio then
    self.dealer = 1
  elseif self.dealer == nil then
    self.dealer = n
  else
    local d = math.floor(self.dealer)
    for _ = 1, n do
      d = d % n + 1
      if d == 1 or self.bots[d - 1].lives > 0 then break end
    end
    self.dealer = d
  end
  local dealer = 1
  for p, seat in ipairs(self.seats) do if seat == self.dealer then dealer = p end end
  return Mano.new{nPlayers = #self.seats, dealer = dealer, handSize = self:handSize(), rng = self.rng, rules = rules}
end

function Run:finishMano(mano)
  local rules = self:rules()
  local pred = mano.predictions[1] or 0
  local tricks = mano.tricksWon[1] or 0
  local hit = pred == tricks
  local won = {}
  for _, t in ipairs(mano.trickLog or {}) do
    if t.winner == 1 then won[#won + 1] = t end
  end
  local ctx = {
    predicted = pred, tricksWon = tricks, handSize = mano.handSize,
    captured = (mano.captured and mano.captured[1]) or {}, wonTricks = won,
    coins = self.coins, rules = rules, hit = hit,
  }
  local result = {hit = hit, predicted = pred, tricks = tricks, livesLost = 0, coinsLost = 0, rewards = {}}
  local active = Jokers.active(self.jokers, rules)

  if hit then
    result.score = Scoring.compute(ctx, self.jokers)
    self.score = self.score + result.score.total
  else
    local diff = math.abs(pred - tricks)
    local cancel = false
    for _, a in ipairs(active) do
      local def = Jokers.byId[a.inst.id]
      if def and def.onMiss then
        local r = def.onMiss(ctx, a.inst.state)
        if r and r.cancelLives then cancel = true; break end
      end
    end
    local lost = cancel and 0 or math.min(diff, self.lives)
    self.lives = self.lives - lost
    self.sorsi = self.sorsi + lost
    result.livesLost = lost
    result.cancelled = cancel
    if rules.missCoinPenalty then
      local c = math.min(self.coins, rules.missCoinPenalty)
      self.coins = self.coins - c
      result.coinsLost = c
    end
  end

  for _, a in ipairs(active) do
    local def = Jokers.byId[a.inst.id]
    if def and def.onManoEnd then
      local reward = def.onManoEnd(ctx, a.inst.state)
      if reward then
        if reward.coins then self.coins = self.coins + reward.coins end
        if reward.lives then self.lives = math.min(Config.maxLives, self.lives + reward.lives) end
        result.rewards[#result.rewards + 1] = {jokerIndex = a.index, reward = reward}
      end
    end
  end

  if hit then self.hitsThisGiro = self.hitsThisGiro + 1 end
  -- anche i bot perdono una vita per ogni presa di differenza
  result.bots = {}
  for p = 2, self:nPlayers() do
    local b, want = self:botAt(p), mano.predictions[p]
    if b and want then
      local gone = math.min(b.lives, math.abs(want - (mano.tricksWon[p] or 0)))
      b.lives = b.lives - gone
      result.bots[#result.bots + 1] = {player = p, lost = gone}
    end
  end
  -- vita del matto: il primo del tavolo che arriva a 0 torna con una vita, una
  -- volta per partita; se i primi cadono nella stessa mano tornano tutti
  if not self.mattoUsed then
    local back = {}
    if self.lives <= 0 then back[1], self.lives, self.mattoMine = 1, 1, true end
    for _, r in ipairs(result.bots) do
      local b = self:botAt(r.player)
      if b.lives <= 0 then back[#back + 1] = r.player; b.lives, b.matto = 1, true end
    end
    if #back > 0 then self.mattoUsed, result.matto = true, back end
  end
  for _, r in ipairs(result.bots) do
    r.lives = self:botAt(r.player).lives
    r.out = r.lives <= 0
  end
  if self.lives <= 0 then self.gameOver = true end
  if #result.bots > 0 and botsAlive(self) == 0 then result.tableWon = true end
  result.gameOver = self.gameOver
  return result
end

function Run:nextStep()
  if self.manoIndex >= #Config.handSizes then return "giroEnd" end
  return "mano"
end

function Run:endGiro()
  local interest = math.min(Config.interestMax, math.floor(self.coins / Config.interestPer))
  local b = {
    base = Config.giroBaseCoins,
    hits = self.hitsThisGiro * Config.coinPerHit,
    interest = interest,
    boss = self.boss and Config.bossBonusCoins or 0,
    newBot = false,
  }
  b.total = b.base + b.hits + b.interest + b.boss
  self.coins = self.coins + b.total
  self:fillTable()
  if self.boss and self.nBots < Config.maxBots then
    self.nBots = self.nBots + 1
    self:fillTable()
    b.newBot = true
    b.newBotWho = self.bots[self.nBots].who
    b.newBotName = Config.botNames[b.newBotWho]
  end
  return b
end

-- Negozio ---------------------------------------------------------------

local function jokerPrice(id)
  return Config.jokerPrice[Jokers.byId[id].rarity]
end
Run.jokerPrice = jokerPrice

function Run:sellPrice(i)
  local inst = self.jokers[i]
  if not inst then return 0 end
  return math.max(1, math.floor(jokerPrice(inst.id) / 2))
end

function Run:rollOffers()
  local taken = {}
  for _, inst in ipairs(self.jokers) do taken[inst.id] = true end
  local offers = {}
  for i = 1, Config.shopOffers do
    local pools = {}
    for _, d in ipairs(Jokers.defs) do
      if not taken[d.id] then
        pools[d.rarity] = pools[d.rarity] or {}
        table.insert(pools[d.rarity], d.id)
      end
    end
    local rarities = {}
    for _, rar in ipairs({"comune", "noncomune", "raro"}) do
      if pools[rar] then rarities[#rarities + 1] = rar end
    end
    if #rarities == 0 then
      offers[i] = false
    else
      local rar = Rng.weighted(self.rng, rarities, function(x) return Config.rarityWeights[x] end)
      local pool = pools[rar]
      local id = pool[self.rng:random(1, #pool)]
      offers[i] = id
      taken[id] = true
    end
  end
  self.shop.offers = offers
end

function Run:openShop()
  self.shop = {
    offers = {},
    rerolls = 0,
    rerollCost = Config.rerollBase,
    lifePrice = Config.lifePrice + Config.lifePriceStep * self.lifePurchases,
  }
  self:rollOffers()
  return self.shop
end

function Run:buyOffer(i)
  local shop = self.shop
  if not shop then return false, "negozio chiuso" end
  local id = shop.offers[i]
  if not id then return false, "esaurito" end
  if #self.jokers >= Config.maxJokers then return false, "posti esauriti" end
  local price = jokerPrice(id)
  if self.coins < price then return false, "monete insufficienti" end
  self.coins = self.coins - price
  self.jokers[#self.jokers + 1] = Jokers.newInstance(id)
  shop.offers[i] = false
  return true
end

function Run:buyLife()
  local shop = self.shop
  if not shop then return false, "negozio chiuso" end
  if self.lives >= Config.maxLives then return false, "vite al massimo" end
  if self.coins < shop.lifePrice then return false, "monete insufficienti" end
  self.coins = self.coins - shop.lifePrice
  self.lives = self.lives + 1
  self.lifePurchases = self.lifePurchases + 1
  shop.lifePrice = Config.lifePrice + Config.lifePriceStep * self.lifePurchases
  return true
end

function Run:reroll()
  local shop = self.shop
  if not shop then return false, "negozio chiuso" end
  if self.coins < shop.rerollCost then return false, "monete insufficienti" end
  self.coins = self.coins - shop.rerollCost
  shop.rerolls = shop.rerolls + 1
  shop.rerollCost = Config.rerollBase + Config.rerollStep * shop.rerolls
  self:rollOffers()
  return true
end

function Run:sellJoker(i)
  if not self.jokers[i] then return false, "nessun jolly" end
  self.coins = self.coins + self:sellPrice(i)
  table.remove(self.jokers, i)
  return true
end

function Run:moveJoker(from, to)
  local n = #self.jokers
  if from < 1 or from > n then return end
  to = math.max(1, math.min(n, to))
  local inst = table.remove(self.jokers, from)
  table.insert(self.jokers, to, inst)
end

-- Jolly interattivi ------------------------------------------------------

function Run:useBaro(mano, target)
  local inst = Jokers.passive(self.jokers, self:rules(), "baro")
  if not inst or inst.state.usedMano == mano then return nil end
  if target == 1 then return nil end
  local hand = mano.hands[target]
  if not hand or #hand == 0 then return nil end
  inst.state.usedMano = mano
  return hand[self.rng:random(1, #hand)]
end

function Run:useRipensamento(mano, delta)
  local inst = Jokers.passive(self.jokers, self:rules(), "ripensamento")
  if not inst or inst.state.used then return false end
  local ok = mano:changePrediction(1, delta)
  if ok then inst.state.used = true end
  return ok
end

-- Salvataggio ------------------------------------------------------------

local function copyState(state)
  local out = {}
  if type(state) ~= "table" then return out end
  for k, v in pairs(state) do
    local tv = type(v)
    if k ~= "usedMano" and (tv == "number" or tv == "string" or tv == "boolean") then out[k] = v end
  end
  return out
end

function Run:serialize()
  local jokers = {}
  for i, inst in ipairs(self.jokers) do jokers[i] = {id = inst.id, state = copyState(inst.state)} end
  local shop
  if self.shop then
    shop = {offers = {}, rerolls = self.shop.rerolls, rerollCost = self.shop.rerollCost, lifePrice = self.shop.lifePrice}
    for i, o in ipairs(self.shop.offers) do shop.offers[i] = o end
  end
  local queue, bots = {}, {}
  for i, id in ipairs(self.bossQueue) do queue[i] = id end
  for i, b in ipairs(self.bots) do bots[i] = {who = b.who, lives = b.lives, matto = b.matto} end
  return {
    version = Run.VERSION, seed = self.seed, rngState = self.rng:getState(),
    giro = self.giro, manoIndex = self.manoIndex, lives = self.lives, coins = self.coins,
    score = self.score, sorsi = self.sorsi, nBots = self.nBots, dealer = self.dealer,
    bossId = self.boss and self.boss.id or false, bossQueue = queue,
    hitsThisGiro = self.hitsThisGiro, lifePurchases = self.lifePurchases, gameOver = self.gameOver,
    matto = self.mattoUsed, mattoMine = self.mattoMine, bots = bots,
    jokers = jokers, shop = shop or false,
  }
end

-- Ricostruisce una partita salvata; nil se il salvataggio non è valido.
-- Un salvataggio strano non deve mai far cadere il gioco: ogni errore
-- imprevisto vale come "salvataggio non valido".
local decodeRun

function Run.deserialize(t)
  local ok, r = pcall(decodeRun, t)
  if ok then return r end
  return nil
end

-- I bot salvati; se qualcosa non torna nessuno, e il tavolo si rifà da capo.
local function readBots(list)
  local bots, seen = {}, {}
  if type(list) ~= "table" then return bots end
  for i, b in ipairs(list) do
    if type(b) ~= "table" or not Config.botNames[b.who] or seen[b.who] or type(b.lives) ~= "number"
       or b.lives % 1 ~= 0 or b.lives < 0 or b.lives > Config.startLives then return {} end
    seen[b.who] = true
    bots[i] = {who = b.who, lives = b.lives, matto = b.matto == true or nil}
  end
  return bots
end

decodeRun = function(t)
  if type(t) ~= "table" or t.version ~= Run.VERSION then return nil end
  for _, k in ipairs({"seed", "giro", "manoIndex", "lives", "coins", "score", "sorsi", "nBots",
                      "hitsThisGiro", "lifePurchases"}) do
    if type(t[k]) ~= "number" then return nil end
  end
  if type(t.rngState) ~= "string" or type(t.jokers) ~= "table" or type(t.bossQueue) ~= "table" then return nil end
  local r = Run.new{seed = t.seed}
  if not pcall(r.rng.setState, r.rng, t.rngState) then return nil end
  r.giro, r.manoIndex, r.lives, r.coins = t.giro, t.manoIndex, t.lives, t.coins
  r.score, r.sorsi, r.nBots = t.score, t.sorsi, math.max(1, math.min(Config.maxBots, t.nBots))
  r.dealer = type(t.dealer) == "number" and t.dealer or nil
  r.hitsThisGiro, r.lifePurchases = t.hitsThisGiro, t.lifePurchases
  r.gameOver = t.gameOver == true
  r.mattoUsed = t.matto == true      -- i salvataggi della 1.0 non ce l'hanno: spetta ancora
  -- quelli della 1.1 non dicono di chi è: allora poteva averla solo il giocatore
  if t.mattoMine == nil then r.mattoMine = r.mattoUsed else r.mattoMine = t.mattoMine == true end
  r.bots = readBots(t.bots)
  r.boss = (type(t.bossId) == "string" and Bosses.byId[t.bossId]) or nil
  r.bossQueue = {}
  for _, id in ipairs(t.bossQueue) do
    if Bosses.byId[id] then r.bossQueue[#r.bossQueue + 1] = id end
  end
  r.jokers = {}
  for _, j in ipairs(t.jokers) do
    if type(j) == "table" and Jokers.byId[j.id] and #r.jokers < Config.maxJokers then
      r.jokers[#r.jokers + 1] = {id = j.id, state = copyState(j.state)}
    end
  end
  if type(t.shop) == "table" and type(t.shop.offers) == "table" then
    r.shop = {offers = {}, rerolls = tonumber(t.shop.rerolls) or 0,
              rerollCost = tonumber(t.shop.rerollCost) or Config.rerollBase,
              lifePrice = tonumber(t.shop.lifePrice) or Config.lifePrice}
    for i = 1, Config.shopOffers do
      local o = t.shop.offers[i]
      r.shop.offers[i] = (type(o) == "string" and Jokers.byId[o]) and o or false
    end
  end
  return r
end

-- L'Indovino: la previsione che farebbe un bot esperto (senza errori) con la
-- mano del giocatore. nil se il jolly non è attivo, fuori dalla previsione o
-- con Il Buio (si prevede senza vedere le carte).
function Run:indovinoHint(mano)
  local rules = self:rules()
  if rules.blindPredict or not mano or mano.phase ~= "predict" then return nil end
  if not Jokers.passive(self.jokers, rules, "indovino") then return nil end
  local level = {}
  for k, v in pairs(Bot.level("esperto")) do level[k] = v end
  level.noise = 0
  return Bot.predict(mano:viewFor(1), level, self.rng, mano:legalPredictions(1))
end

return Run
