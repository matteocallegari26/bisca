-- Regole del gioco in 4 pagine illustrate.
local P = require("src.gfx.palette")
local W = require("src.ui.widgets")
local Scenes = require("src.ui.scenes")
local Cards = require("src.core.cards")
local I18n = require("src.i18n")

local Rules = {}

local PX, PY, PW, PH = 30, 16, 420, 238
local BODY_X, BODY_W = PX + 16, PW - 32

-- Pagine: chiavi dei testi in src/lang.
local PAGES = {
  {title = "rules.goal.title", body = {"rules.goal.1", "rules.goal.2", "rules.goal.3", "rules.goal.7", "rules.goal.4", "rules.goal.5", "rules.goal.6"}},
  {title = "rules.strength.title", table = true, body = {"rules.strength.1"}, foot = {"rules.strength.foot", "rules.strength.ace"}},
  {title = "rules.one.title", body = {"rules.one.1", "rules.one.2", "rules.one.4", "rules.one.3", "rules.one.5"}},
  {title = "rules.score.title", body = {"rules.score.1", "rules.score.2", "rules.score.3", "rules.score.4"}},
  {title = "rules.mp.title", body = {"rules.mp.1", "rules.mp.2", "rules.mp.5", "rules.mp.3", "rules.mp.4"}},
}

function Rules:enter(params)
  self.page = (params and params.page) or 1
  self.buttons = {
    W.button{x = PX + 14, y = PY + PH - 24, w = 24, h = 16, label = "<", style = "secondary",
             onClick = function() self.page = math.max(1, self.page - 1) end},
    W.button{x = PX + PW - 38, y = PY + PH - 24, w = 24, h = 16, label = ">", style = "secondary",
             onClick = function() self.page = math.min(#PAGES, self.page + 1) end},
    W.button{x = 200, y = PY + PH - 24, w = 80, h = 16, tkey = "common.back", style = "primary",
             onClick = function() Scenes.pop() end},
  }
end

local function paragraphs(list, y, font)
  local lh = font:getHeight() + 1
  for _, key in ipairs(list) do
    local text = I18n.t(key)
    local _, lines = font:getWrap(text, BODY_W)
    W.text(text, BODY_X, y, {font = font, color = P.text, width = BODY_W})
    y = y + #lines * lh + 5
  end
  return y
end

local RANK_LABEL = {"1", "2", "3", "4", "5", "6", "7", "C", "F", "R"}

local function suitTable(y)
  local F = G.fonts
  local S = G.sprites
  for s = 1, 4 do
    local ry = y + (s - 1) * 22
    love.graphics.setColor(1, 1, 1, 1)
    love.graphics.draw(S.suitBig[s], BODY_X, ry)
    W.text(Cards.suitName(s), BODY_X + 20, W.textY(F.small, ry, 16), {font = F.small, color = P.suit[s].light})
    for r = 1, 10 do
      local tx = BODY_X + 72 + (r - 1) * 25
      local ace = Cards.isChoice(Cards.get(s, r))      -- la più alta o la più bassa, a scelta
      if ace then
        love.graphics.setColor(P.gold)
        W.roundRect(tx - 1.5, ry - 1.5, 25, 19)
      end
      love.graphics.setColor(P.ink)
      W.roundRect(tx, ry, 22, 16)
      love.graphics.setColor(P.cream)
      love.graphics.rectangle("fill", tx + 1, ry + 1, 20, 14)
      W.text(RANK_LABEL[r], tx + 11, W.textY(F.small, ry, 16), {font = F.small, color = P.suit[s].dark,
        align = "center", shadow = false})
      if ace then
        love.graphics.setColor(P.suit[s].dark)
        love.graphics.polygon("fill", tx + 3, ry + 9.5, tx + 7, ry + 9.5, tx + 5, ry + 6)
        love.graphics.polygon("fill", tx + 15, ry + 6.5, tx + 19, ry + 6.5, tx + 17, ry + 10)
        love.graphics.setColor(1, 1, 1, 1)
      end
    end
    W.text(string.format("%d-%d", (s - 1) * 10, (s - 1) * 10 + 9), BODY_X + 72 + 250 + 6,
      W.textY(F.small, ry, 16), {font = F.small, color = P.textDim})
  end
  W.text(I18n.t("rules.weaker"), BODY_X + 330, y - 11, {font = F.small, color = P.textDim})
  W.text(I18n.t("rules.stronger"), BODY_X + 330, y + 4 * 22 - 2, {font = F.small, color = P.gold})
  return y + 4 * 22 + 8
end

function Rules:draw()
  local F = G.fonts
  local page = PAGES[self.page]
  W.dim(0.55)
  W.panel(PX, PY, PW, PH, "dark")
  W.text(I18n.t(page.title), 240, PY + 8, {font = F.big, color = P.gold, align = "center"})
  local y = paragraphs(page.body, PY + 30, F.small)
  if page.table then
    y = suitTable(y + 10)
    paragraphs(page.foot, y, F.small)
  end
  W.text(self.page .. "/" .. #PAGES, PX + PW - 46, W.textY(F.small, PY + PH - 24, 16), {font = F.small,
    color = P.textDim, align = "right"})
  self.buttons[1].enabled = self.page > 1
  self.buttons[2].enabled = self.page < #PAGES
  W.drawButtons(self.buttons)
end

function Rules:pointer(x, y) W.updateButtons(self.buttons, x, y) end
function Rules:press(x, y) W.pressButtons(self.buttons, x, y) end
function Rules:key(k)
  if k == "escape" then Scenes.pop()
  elseif k == "left" then self.page = math.max(1, self.page - 1)
  elseif k == "right" then self.page = math.min(#PAGES, self.page + 1) end
end

return Rules
