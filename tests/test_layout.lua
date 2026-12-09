local T = require("tests.runner"); local Layout = require("src.ui.table.layout")
T.describe("disposizione del tavolo", function()
T.it("i posti dei bot stanno nell'area di gioco e non si sovrappongono", function()
  for nb = 3, 7 do local s = Layout.seats(nb)
    for p = 2, nb + 1 do local a = s[p]; T.ok(a.x >= 104 + 12 and a.x <= 432 - 12 and a.y >= 12 and a.y <= 150, nb .. ":" .. p)
      for q = p + 1, nb + 1 do local b = s[q]; T.ok(math.abs(a.x - b.x) >= 40 or math.abs(a.y - b.y) >= 34) end end end
end)
T.it("la mano di 5 carte sta tra i pannelli", function()
  for n = 1, 5 do for _, c in ipairs(Layout.hand(n)) do T.ok(c.x - 17 >= 104 and c.x + 17 <= 432 and c.y + 26 <= 270) end end
end)
T.it("i posti girano in senso antiorario: il primo bot a destra, l'ultimo a sinistra", function()
  for nb = 3, 7 do local s = Layout.seats(nb); T.ok(s[2].x > 268 and s[nb + 1].x < 268, nb) end
end)
T.it("la presa in corso sta al centro, dentro l'area e con posti distinti", function()
  for n = 4, 8 do local seen = {}
    for o = 1, n do local c = Layout.trickSlot(n, o)
      T.ok(c.x - 17 >= 104 and c.x + 17 <= 432 and c.y - 26 >= 40 and c.y + 26 <= 200, n .. ":" .. o)
      local k = c.x .. "," .. c.y; T.ok(not seen[k]); seen[k] = true end end
end)
T.it("gli slot dei jolly stanno nella colonna di destra", function()
  local col = Layout.JOKER_COL
  for i = 1, 5 do local c = Layout.jokerSlot(i)
    T.ok(c.x - 15 >= col.x and c.x + 15 <= col.x + col.w and c.y - 21 >= 0 and c.y + 21 <= 270, i) end
end)
end)
