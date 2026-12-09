-- Punteggio fiches × molt (spec 8.1).
-- ctx = {predicted, tricksWon, handSize, captured, wonTricks, coins, rules, hit}

local Cards = require("src.core.cards")
local Config = require("src.core.config")
local Jokers = require("src.core.jokers")

local Scoring = {}

local function apply(fiches, molt, eff)
  fiches = fiches + (eff.fiches or 0)
  molt = molt + (eff.molt or 0)
  if eff.xmolt then molt = molt * eff.xmolt end
  return fiches, molt
end

function Scoring.compute(ctx, jokers)
  jokers = jokers or {}
  local rules = ctx.rules or {}
  local fiches = Config.baseFiches
  local molt = 1 + ctx.predicted
  local steps = {{kind = "base", fiches = fiches, molt = molt}}

  local active = Jokers.active(jokers, rules)
  local sources = {}
  for i, a in ipairs(active) do
    local def, state = Jokers.scoringSource(jokers, a.index)
    sources[i] = {def = def, state = state, index = a.index}
  end

  -- fase carte
  for _, card in ipairs(ctx.captured or {}) do
    fiches = fiches + Cards.fiches(card, rules)
    steps[#steps + 1] = {kind = "card", card = card, fiches = fiches, molt = molt}
    for _, s in ipairs(sources) do
      if s.def and s.def.onCard then
        local eff = s.def.onCard(card, ctx, s.state)
        if eff then
          fiches, molt = apply(fiches, molt, eff)
          steps[#steps + 1] = {kind = "cardJoker", card = card, jokerIndex = s.index, effect = eff,
                               fiches = fiches, molt = molt}
        end
      end
    end
  end

  -- fase jolly, rigorosamente da sinistra a destra
  for _, s in ipairs(sources) do
    if s.def and s.def.onScore then
      local eff = s.def.onScore(ctx, s.state)
      if eff then
        fiches, molt = apply(fiches, molt, eff)
        steps[#steps + 1] = {kind = "joker", jokerIndex = s.index, effect = eff, fiches = fiches, molt = molt}
      end
    end
  end

  return {steps = steps, fiches = fiches, molt = molt, total = math.floor(fiches * molt)}
end

return Scoring
