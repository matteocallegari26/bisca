local T = require("tests.runner"); local Font = require("src.gfx.font"); local Sprites = require("src.gfx.sprites")
T.describe("font e sprite", function()
T.it("il font copre tutto il set di caratteri", function()
  T.eq(Font.missing(Font.SMALL), {}); T.eq(Font.missing(Font.BIG), {})
  for _, data in ipairs({Font.SMALL, Font.BIG}) do for ch, rows in pairs(data.glyphs) do
    T.eq(#rows, data.h, ch); for _, r in ipairs(rows) do T.eq(#r, #rows[1], ch) end end end
end)
T.it("fromMap", function()
  local img = Sprites.fromMap({"#.", ".#"}, {["#"] = {1, 0, 0, 1}})
  T.eq({img:getWidth(), img:getHeight()}, {2, 2}); T.eq({img:getPixel(0, 0)}, {1, 0, 0, 1}); T.eq(select(4, img:getPixel(1, 0)), 0)
end)
T.it("dati degli sprite: dimensioni e nessuna carta vuota", function()
  local d = Sprites.buildData()
  for id = 1, 40 do local c = d.card[id]; T.eq({c:getWidth(), c:getHeight()}, {Sprites.CARD_W, Sprites.CARD_H}, id) end
  T.eq(d.card[1]:getWidth(), 34); T.eq(d.joker.tesoriere:getHeight(), 42)
  local J = require("src.core.jokers"); for _, def in ipairs(J.defs) do T.ok(d.joker[def.id] ~= nil, def.id) end
  for i = 1, 7 do T.ok(d.bot[i] ~= nil, i) end
  -- due carte diverse non sono identiche
  T.ok(d.card[1]:getString() ~= d.card[2]:getString())
  for _, s in ipairs({16, 32, 48, 256}) do local ic = Sprites.iconImageData(s); T.eq({ic:getWidth(), ic:getHeight()}, {s, s}) end
end)
end)
