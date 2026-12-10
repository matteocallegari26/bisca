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
  r.nBots = Config.startBots
  r.dealer = nil
  r.boss = nil
  r.bossQueue = {}
  r.hitsThisGiro = 0
  r.lifePurchases = 0
  r.gameOver = false
  r.mattoUsed = false      -- la vita del matto si ha una volta per partita
  r.shop = nil
  return r
end

function Run:rules()
  return self.boss and self.boss.rules or {}
end

function Run:nPlayers()
  return 1 + self.nBots
end

function Run:handSize()
  return Config.handSizes[math.max(1, self.manoIndex)]
end

function Run:botLevel()
  return Bot.levelForGiro(math.max(1, self.giro))
end

function Run:botName(p)
  return Config.botNames[p - 1] or ("Bot " .. (p - 1))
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
  if self:isBossGiro(self.giro) then self.boss = self:nextBoss() end
  for _, inst in ipairs(self.jokers) do
    local def = Jokers.byId[inst.id]
    if def and def.onGiroStart then def.onGiroStart(inst.state) end
  end
  return {giro = self.giro, boss = self.boss}
end

function Run:newMano()
  self.manoIndex = self.manoIndex + 1
  local n = self:nPlayers()
  local rules = self:rules()
  if rules.notaio then
    self.dealer = 1
  elseif self.dealer == nil then
    self.dealer = n
  else
    self.dealer = self.dealer % n + 1
  end
  return Mano.new{nPlayers = n, dealer = self.dealer, handSize = self:handSize(), rng = self.rng, rules = rules}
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
  if self.lives <= 0 then
    if self.mattoUsed then
      self.gameOver = true
    else
      self.mattoUsed, self.lives, result.matto = true, 1, true
    end
  end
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
  if self.boss and self.nBots < Config.maxBots then
    self.nBots = self.nBots + 1
    b.newBot = true
    b.newBotName = self:botName(self.nBots + 1)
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
  local queue = {}
  for i, id in ipairs(self.bossQueue) do queue[i] = id end
  return {
    version = Run.VERSION, seed = self.seed, rngState = self.rng:getState(),
    giro = self.giro, manoIndex = self.manoIndex, lives = self.lives, coins = self.coins,
    score = self.score, sorsi = self.sorsi, nBots = self.nBots, dealer = self.dealer,
    bossId = self.boss and self.boss.id or false, bossQueue = queue,
    hitsThisGiro = self.hitsThisGiro, lifePurchases = self.lifePurchases, gameOver = self.gameOver,
    matto = self.mattoUsed,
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
  r.mattoUsed = t.matto == true      -- i salvataggi di prima non ce l'hanno: spetta ancora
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
