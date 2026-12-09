local T = require("tests.runner"); local Icon = require("src.gfx.icon")
T.describe("icona", function()
T.it("struttura del file ico", function()
  local a = love.image.newImageData(16, 16); local b = love.image.newImageData(256, 256)
  local s = Icon.encode({a, b})
  T.eq({s:byte(1, 6)}, {0, 0, 1, 0, 2, 0})                                  -- reserved, type=1, count=2
  T.eq(s:byte(7), 16); T.eq(s:byte(7 + 16), 0)                              -- larghezza 16, poi 256 → 0
  local size16 = 40 + 16 * 16 * 4 + 16 * 4                                  -- header + BGRA + maschera AND (righe da 32 bit)
  local size256 = 40 + 256 * 256 * 4 + 256 * 32
  T.eq(#s, 6 + 16 * 2 + size16 + size256)
end)
T.it("i pixel sono BGRA dal basso verso l'alto", function()
  local a = love.image.newImageData(16, 16)
  a:setPixel(0, 15, 1, 0, 0, 1)        -- rosso in basso a sinistra: è il primo pixel scritto
  local s = Icon.encode({a})
  local off = 6 + 16 + 40
  T.eq({s:byte(off + 1, off + 4)}, {0, 0, 255, 255})
end)
T.it("disegno dell'icona: angoli trasparenti, centro pieno, ogni misura", function()
  for _, n in ipairs({16, 32, 48, 256}) do
    local img = Icon.art(n)
    T.eq(img:getWidth(), n); T.eq(img:getHeight(), n)
    local _, _, _, a0 = img:getPixel(0, 0); T.eq(a0, 0, "angolo " .. n)
    local _, _, _, a1 = img:getPixel(math.floor(n / 2), math.floor(n / 2)); T.near(a1, 1, 1e-6, "centro " .. n)
  end
end)
end)
