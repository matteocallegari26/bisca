local T = require("tests.runner"); local Codec = require("src.net.codec")
T.describe("messaggi di rete", function()
T.it("andata e ritorno di ogni tipo", function()
  for _, v in ipairs({{t = "hello", v = 1, name = "Nonna {Pina}: 3;"}, {a = {1, 2, {b = true, c = false}}, n = -12.5, s = ""}, {}, {[3] = "x", [10] = {}}}) do
    T.eq(Codec.decode(Codec.encode(v)), v)
  end
end)
T.it("dati rovinati, codice Lua o troppo grandi: nil, mai un errore", function()
  local good = Codec.encode({t = "list", a = {1, 2, 3}})
  for i = 0, #good - 1 do T.eq(Codec.decode(good:sub(1, i)), nil, i) end
  for _, s in ipairs({"return {}", "{while true do end}", "s999999999:a", "s-1:", "n1e999;", "nnan;", good .. "x", ("{"):rep(5000), "\0\255"}) do T.eq(Codec.decode(s), nil, s:sub(1, 20)) end
  T.eq(Codec.decode(Codec.encode({s = ("a"):rep(Codec.MAX)})), nil)
  T.eq(Codec.decode(nil), nil); T.eq(Codec.decode(Codec.encode({})), {})
end)
T.it("rumore casuale non blocca e non rompe niente", function()
  local rng = love.math.newRandomGenerator(5); local good = Codec.encode({t = "x", list = {1, "due", {tre = true}}})
  for _ = 1, 3000 do
    local i = rng:random(1, #good); T.ok(pcall(Codec.decode, good:sub(1, i - 1) .. string.char(rng:random(0, 255)) .. good:sub(i + 1)))
  end
end)
end)
