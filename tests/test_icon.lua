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
T.describe("icone per telefono", function()
T.it("l'icona senza trasparenza ha ogni pixel pieno e il centro uguale", function()
  local art = Icon.art(64); local o = Icon.opaque(art)
  for y = 0, 63 do for x = 0, 63 do local _, _, _, a = o:getPixel(x, y); T.ok(a == 1, x .. "," .. y) end end
  T.eq({o:getPixel(32, 32)}, {art:getPixel(32, 32)})
  local P = require("src.gfx.palette"); local r, g, b = o:getPixel(0, 0)
  T.ok(math.abs(r - P.ink[1]) < 0.01 and math.abs(g - P.ink[2]) < 0.01 and math.abs(b - P.ink[3]) < 0.01, "angolo color bordo")
end)
T.it("misure delle icone di Android e iPhone", function()
  T.eq(Icon.SIZES, {20, 29, 40, 48, 58, 60, 72, 76, 80, 87, 96, 120, 144, 152, 167, 180, 192, 512, 1024})
  T.ok(Icon.IOS[1024]); T.ok(Icon.IOS[180]); T.ok(not Icon.IOS[192]); T.ok(not Icon.IOS[512])
end)
end)
