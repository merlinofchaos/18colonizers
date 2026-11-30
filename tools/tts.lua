-- 18Colonizers: stage 2 script. GENERATED into the save by tools/gen-tts.mjs; edit this file, not the save.
-- New Game deals the island, sets goods prices and stock, and sets money. Everything else is by hand for now.
DATA = JSON.decode([==[{{DATA}}]==])

function onLoad()
  Wait.time(buildButtons, 1.5)
  Wait.time(showBank, 1, -1)
end

function buildButtons()
  local plate = getObjectFromGUID(DATA.plate)
  if plate == nil then Wait.time(buildButtons, 0.5) return end
  plate.clearButtons()
  for i, n in ipairs({ 3, 4, 5 }) do
    plate.createButton({
      click_function = "newGame" .. n, function_owner = Global, label = "New game: " .. n .. " players",
      position = { 0, 0.6, (i - 2) * 0.36 }, rotation = { 0, 180, 0 },
      width = 900, height = 150, font_size = 70, color = { 0.95, 0.9, 0.75 },
    })
  end
end

-- The bank is what nobody else holds, so it is computed and never edited.
function bankValue()
  local held = 0
  for _, list in ipairs({ DATA.playerCounters, DATA.companyCounters }) do
    for _, guid in ipairs(list) do
      local o = getObjectFromGUID(guid)
      if o ~= nil then held = held + (o.Counter.getValue() or 0) end
    end
  end
  return DATA.bank - held
end

function nothing() end

bankShown = nil
function showBank()
  local plate = getObjectFromGUID(DATA.bankPlate)
  if plate == nil then return end
  local v = bankValue()
  if v == bankShown then return end
  bankShown = v
  local sc = plate.getScale()
  plate.clearButtons()
  plate.createButton({
    click_function = "nothing", function_owner = Global, label = "Bank\n$" .. v,
    position = { 0, 0.6, 0 }, rotation = { 0, 180, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
    width = 1100, height = 620, font_size = 270, color = { 0.1, 0.1, 0.1 },
    font_color = v > 0 and { 0.85, 0.95, 0.85 } or { 1, 0.4, 0.35 },
  })
end

function newGame3(_, color) newGame(3, color) end
function newGame4(_, color) newGame(4, color) end
function newGame5(_, color) newGame(5, color) end

function shuffled(list)
  local t = {}
  for i, v in ipairs(list) do t[i] = v end
  for i = #t, 2, -1 do
    local j = math.random(i)
    t[i], t[j] = t[j], t[i]
  end
  return t
end

function dealIsland()
  local spots = shuffled(DATA.spots)
  for i, guid in ipairs(DATA.hexes) do
    local o = getObjectFromGUID(guid)
    if o ~= nil then
      o.setLock(false)
      o.setPosition({ spots[i].x, DATA.hexY, spots[i].z })
      o.setRotation({ 0, 0, 0 })
      o.setLock(true)
    end
  end
end

function resetMarket()
  for _, o in ipairs(getObjectsWithTag("good")) do destroyObject(o) end
  for _, g in ipairs(DATA.goods) do
    local m = getObjectFromGUID(g.marker)
    if m ~= nil then m.setPosition({ g.start.x, DATA.matY, g.start.z }) end
    local bag = getObjectFromGUID(g.bag)
    if bag ~= nil then
      for k = 1, DATA.startStock do
        local dx = ((k - 1) % 3 - 1) * 0.55
        local dz = (math.floor((k - 1) / 3) - 0.5) * 0.55
        bag.takeObject({ position = { g.stock.x + dx, DATA.matY + 0.3, g.stock.z + dz }, smooth = false })
      end
    end
  end
end

function place(guid, p)
  local o = getObjectFromGUID(guid)
  if o ~= nil then o.setPosition({ p.x, DATA.matY, p.z }) end
end

function setCounter(guid, value)
  local o = getObjectFromGUID(guid)
  if o ~= nil then o.Counter.setValue(value) end
end

function resetMoney(n)
  local cash = DATA.cash[tostring(n)]
  for i, guid in ipairs(DATA.playerCounters) do setCounter(guid, i <= n and cash or 0) end
  for _, guid in ipairs(DATA.companyCounters) do setCounter(guid, 0) end
end

function newGame(n, color)
  math.randomseed(os.time())
  dealIsland()
  resetMarket()
  resetMoney(n)
  place(DATA.roundMarker, DATA.roundStart)
  place(DATA.phaseMarker, DATA.phaseStart)
  broadcastToAll("New game for " .. n .. " players: $" .. DATA.cash[tostring(n)] .. " each, certificate limit "
    .. DATA.certLimit[tostring(n)] .. ". Reload the save to put other pieces back.", { 1, 1, 1 })
end
