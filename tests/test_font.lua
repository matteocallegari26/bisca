local T = require("tests.runner"); local Font = require("src.gfx.font"); local Sprites = require("src.gfx.sprites")
local Raster = require("src.gfx.raster"); local Suits = require("src.gfx.suits")
T.describe("font e sprite", function()
T.it("il font copre tutto il set di caratteri", function()
  T.eq(Font.missing(Font.SMALL), {}); T.eq(Font.missing(Font.BIG), {})
  for _, data in ipairs({Font.SMALL, Font.BIG}) do for ch, rows in pairs(data.glyphs) do
    T.eq(#rows, data.h, ch); for _, r in ipairs(rows) do T.eq(#r, #rows[1], ch) end end end
end)
T.it("map disegna da una griglia di caratteri", function()
  local r = Raster.new(2, 2); r:map({"#.", ".#"}, {["#"] = {1, 0, 0, 1}}, 0, 0); local img = r.data
  T.eq({img:getWidth(), img:getHeight()}, {2, 2}); T.eq({img:getPixel(0, 0)}, {1, 0, 0, 1}); T.eq(select(4, img:getPixel(1, 0)), 0)
end)
T.it("scale2x raddoppia e arrotonda le diagonali", function()
  local r = Raster.new(2, 2); r:set(0, 0, {1, 0, 0, 1}); r:set(1, 1, {1, 0, 0, 1})
  local s = r:scale2x(); T.eq({s.w, s.h}, {4, 4})
  T.eq(select(4, s.data:getPixel(0, 0)), 1); T.eq(select(4, s.data:getPixel(1, 1)), 0)
  T.eq(select(4, s.data:getPixel(3, 0)), 0)
end)
T.it("dati degli sprite: densità quadrupla e nessuna carta vuota", function()
  local d = Sprites.buildData(); local k = Sprites.RES
  T.eq(k, 4)
  for id = 1, 40 do local c = d.card[id]; T.eq({c:getWidth(), c:getHeight()}, {Sprites.CARD_W * k, Sprites.CARD_H * k}, id) end
  T.eq(d.joker.tesoriere:getHeight(), Sprites.JOKER_H * k); T.eq(d.back:getWidth(), Sprites.CARD_W * k)
  local J = require("src.core.jokers"); for _, def in ipairs(J.defs) do T.ok(d.joker[def.id] ~= nil, def.id) end
  for i = 1, 7 do T.eq(d.bot[i]:getWidth(), 24 * k, i) end
  T.ok(d.card[1]:getString() ~= d.card[2]:getString())
  T.ok(#d.logoLetters == 5)
end)
T.it("immagini dei semi: sfondo bianco tolto dai bordi, bianco interno conservato, ritaglio e adattamento", function()
  local img = love.image.newImageData(20, 20)
  img:mapPixel(function() return 1, 1, 1, 1 end)
  for y = 8, 11 do for x = 5, 10 do img:setPixel(x, y, 0.8, 0.1, 0.1, 1) end end
  img:setPixel(7, 9, 1, 1, 1, 1)
  local c = Suits.clean(img)
  T.eq({c:getWidth(), c:getHeight()}, {6, 4})
  T.eq(select(4, c:getPixel(2, 1)), 1)
  local f = Suits.fit(c, 8)
  T.eq({f:getWidth(), f:getHeight()}, {8, 8}); T.eq(select(4, f:getPixel(0, 0)), 0); T.ok(select(4, f:getPixel(4, 4)) > 0)
end)
T.it("il font ha la lineetta lunga usata nei testi dell'interfaccia", function()
  local Font = require("src.gfx.font")
  T.ok(Font.CHARSET:find("—", 1, true) ~= nil)
end)
end)
