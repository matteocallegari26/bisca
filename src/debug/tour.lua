-- Tour degli screenshot: ogni tappa prepara una schermata, aspetta qualche
-- fotogramma e salva un PNG. Uso: lovec . --screenshot shots

local Tour = {steps = {}, active = false}

function Tour.add(name, setup)
  Tour.steps[#Tour.steps + 1] = {name = name, setup = setup}
end

local function ensureDir(dir)
  local f = io.open(dir .. "/.probe", "w")
  if f then
    f:close()
    os.remove(dir .. "/.probe")
    return
  end
  os.execute('mkdir "' .. dir:gsub("/", "\\") .. '" 2>nul')
end

-- Tappe del tour (i task successivi ne aggiungono altre qui).
function Tour.defineSteps()
  Tour.steps = {}

  Tour.add("00_display", function()
    G.debugDraw = function()
      love.graphics.setColor(1, 1, 1, 0.9)
      for x = 0, 480, 40 do love.graphics.rectangle("fill", x, 0, 1, 270) end
      for y = 0, 270, 40 do love.graphics.rectangle("fill", 0, y, 480, 1) end
      love.graphics.setColor(1, 1, 1, 1)
    end
    return 20
  end)

  if Tour.extraSteps then Tour.extraSteps(Tour.add) end
end

function Tour.run(dir)
  Tour.dir = dir or "shots"
  ensureDir(Tour.dir)
  Tour.defineSteps()
  Tour.idx = 0
  Tour.active = true
  Tour.next()
end

function Tour.next()
  Tour.idx = Tour.idx + 1
  G.debugDraw = nil
  if Tour.idx > #Tour.steps then
    print("Tour completato: " .. #Tour.steps .. " screenshot in " .. Tour.dir)
    Tour.active = false
    love.event.quit(0)
    return
  end
  local step = Tour.steps[Tour.idx]
  Tour.frames = step.setup() or 30
  Tour.capturing = false
  Tour.pendingNext = false
end

function Tour.update()
  if not Tour.active then return end
  if Tour.pendingNext then
    Tour.next()
    return
  end
  if Tour.capturing then return end
  Tour.frames = Tour.frames - 1
  if Tour.frames <= 0 then
    Tour.capturing = true
    local name = Tour.steps[Tour.idx].name
    love.graphics.captureScreenshot(function(img)
      local data = img:encode("png"):getString()
      local f = assert(io.open(Tour.dir .. "/" .. name .. ".png", "wb"))
      f:write(data)
      f:close()
      print("screenshot: " .. name)
      Tour.pendingNext = true
    end)
  end
end

return Tour
