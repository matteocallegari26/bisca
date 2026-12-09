-- Piccolo sistema di test senza librerie.
-- I file di test chiamano T.describe / T.it al caricamento; Runner.run li esegue.

local T = {}
local registered = {}
local currentDescribe = nil
local currentModule = "?"

local function repr(v, depth)
  depth = depth or 0
  if type(v) == "string" then return string.format("%q", v) end
  if type(v) ~= "table" then return tostring(v) end
  if depth > 3 then return "{...}" end
  local keys = {}
  for k in pairs(v) do keys[#keys + 1] = k end
  table.sort(keys, function(a, b) return tostring(a) < tostring(b) end)
  local parts = {}
  for _, k in ipairs(keys) do
    parts[#parts + 1] = "[" .. repr(k, depth + 1) .. "]=" .. repr(v[k], depth + 1)
  end
  return "{" .. table.concat(parts, ", ") .. "}"
end
T.repr = repr

local function deepEq(a, b)
  if a == b then return true end
  if type(a) ~= "table" or type(b) ~= "table" then return false end
  for k, v in pairs(a) do
    if not deepEq(v, b[k]) then return false end
  end
  for k in pairs(b) do
    if a[k] == nil then return false end
  end
  return true
end
T.deepEq = deepEq

local function fail(msg, level)
  error({testFailure = true, msg = msg}, (level or 2) + 1)
end

function T.describe(name, fn)
  local prev = currentDescribe
  currentDescribe = name
  fn()
  currentDescribe = prev
end

function T.it(name, fn)
  registered[#registered + 1] = {
    group = currentDescribe or currentModule,
    name = name,
    fn = fn,
  }
end

function T.eq(actual, expected, msg)
  if not deepEq(actual, expected) then
    fail((msg and (tostring(msg) .. ": ") or "") .. "atteso " .. repr(expected) .. ", ottenuto " .. repr(actual), 2)
  end
end

function T.ok(v, msg)
  if not v then
    fail("condizione falsa" .. (msg ~= nil and (" (" .. tostring(msg) .. ")") or ""), 2)
  end
end

function T.near(a, b, eps, msg)
  eps = eps or 1e-9
  if type(a) ~= "number" or type(b) ~= "number" or math.abs(a - b) > eps then
    fail((msg and (tostring(msg) .. ": ") or "") .. "atteso " .. tostring(b) .. " ± " .. tostring(eps) .. ", ottenuto " .. tostring(a), 2)
  end
end

local Runner = {}

-- Esegue i test dei moduli elencati in tests/all.lua (filtrati per nome).
-- Restituisce il numero di fallimenti.
function Runner.run(filter)
  registered = {}
  local modules = require("tests.all")
  local failures = 0
  local total = 0
  for _, modName in ipairs(modules) do
    if not filter or modName:find(filter, 1, true) then
      currentModule = modName
      package.loaded[modName] = nil
      local ok, err = pcall(require, modName)
      if not ok then
        total = total + 1
        failures = failures + 1
        print("FALLITO: " .. modName .. " (caricamento): " .. tostring(err))
      end
    end
  end
  for _, t in ipairs(registered) do
    total = total + 1
    local ok, err = xpcall(t.fn, function(e)
      if type(e) == "table" and e.testFailure then return e.msg end
      return tostring(e) .. "\n" .. debug.traceback("", 2)
    end)
    if not ok then
      failures = failures + 1
      print("FALLITO: " .. t.group .. " › " .. t.name .. ": " .. tostring(err))
    end
  end
  if failures > 0 then
    print("FALLITI: " .. failures .. " su " .. total)
  else
    print("OK: " .. total .. " test")
  end
  return failures
end

T.Runner = Runner
T.run = Runner.run
return T
