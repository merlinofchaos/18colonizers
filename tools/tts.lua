-- 18Colonizers: stage 2 script. GENERATED into the save by tools/gen-tts.mjs; edit this file, not the save.
-- New Game deals the island, sets goods prices and stock, and sets money. Everything else is by hand for now.
DATA = JSON.decode([==[{{DATA}}]==])

-- ---------------------------------------------------------------- stock market tokens
-- STACKS: cell index (as text) -> token GUIDs, top first. Recorded rather than read from heights, so a
-- bump cannot change it. RANK: token GUID -> when it reached its space; lower operates first. A token that
-- operates without changing space keeps its rank. Both are saved with the game.
STACKS = {}
RANK = {}
NEXT_RANK = 1
CELL_REACH = 0.5

function cellAt(p)
  local best, bestD = nil, nil
  for i, c in ipairs(DATA.cells) do
    local dx, dz = math.abs(p.x - c.x), math.abs(p.z - c.z)
    if dx <= CELL_REACH and dz <= CELL_REACH + 0.1 and (bestD == nil or dx + dz < bestD) then best, bestD = i, dx + dz end
  end
  return best
end

function stackOf(guid)
  for key, list in pairs(STACKS) do
    for i, g in ipairs(list) do
      if g == guid then return key, i end
    end
  end
  return nil, nil
end

function isPriceToken(o)
  return o ~= nil and o.hasTag("price")
end

function isFlipped(o)
  local z = o.getRotation().z % 360
  return z > 90 and z < 270
end

-- put a stack's tokens exactly in place, keeping each one's face
function tidy(key)
  local list = STACKS[key]
  if list == nil then return end
  local c, n, kept = DATA.cells[tonumber(key)], #list, {}
  for _, guid in ipairs(list) do
    if getObjectFromGUID(guid) ~= nil then kept[#kept + 1] = guid end
  end
  if #kept == 0 then STACKS[key] = nil return end
  STACKS[key], n = kept, #kept
  for i, guid in ipairs(kept) do
    local o = getObjectFromGUID(guid)
    o.setRotation({ 0, 0, isFlipped(o) and 180 or 0 })
    o.setPositionSmooth({ c.x, DATA.tokenY + (n - i) * (DATA.tokenH + 0.005), c.z }, false, true)
  end
end

function removeFromStack(guid)
  local key, i = stackOf(guid)
  if key == nil then return nil end
  table.remove(STACKS[key], i)
  if #STACKS[key] == 0 then STACKS[key] = nil end
  return key
end

function newRank()
  NEXT_RANK = NEXT_RANK + 1
  return NEXT_RANK
end

-- Face up (parred, or moved by a share sale): to the bottom. Flipped (has just operated): to the top, so
-- that turning the stack over at the end of the OR leaves the earliest arrival on top.
-- A face-up token put back on its own space keeps its place.
function seatToken(o)
  local guid = o.getGUID()
  local from, at = stackOf(guid)
  local cell = cellAt(o.getPosition())
  local key = cell ~= nil and tostring(cell) or nil
  if key ~= nil and key == from and not isFlipped(o) then tidy(key) return end
  if from ~= nil then removeFromStack(guid) end
  if key ~= nil then
    STACKS[key] = STACKS[key] or {}
    if isFlipped(o) then table.insert(STACKS[key], 1, guid) else table.insert(STACKS[key], guid) end
    if key ~= from then RANK[guid] = newRank() end
    tidy(key)
  else
    RANK[guid] = nil
  end
  if from ~= nil and from ~= key then tidy(from) end
end

-- ---------------------------------------------------------------- the par chart: first free place in the box
function seatOnPar(o)
  local p = o.getPosition()
  for _, box in ipairs(DATA.parBoxes) do
    if math.abs(p.x - box.x) <= box.w / 2 and math.abs(p.z - box.z) <= box.d / 2 then
      local used = {}
      for _, tag in ipairs({ "par", "price" }) do
        for _, t in ipairs(getObjectsWithTag(tag)) do
          if t ~= o then
            local q = t.getPosition()
            for i, s in ipairs(box.spots) do
              if math.abs(q.x - s.x) < 0.2 and math.abs(q.z - s.z) < 0.2 then used[i] = true end
            end
          end
        end
      end
      local best, bestD = nil, nil
      for i, s in ipairs(box.spots) do
        local d = (p.x - s.x) ^ 2 + (p.z - s.z) ^ 2
        if not used[i] and (bestD == nil or d < bestD) then best, bestD = s, d end
      end
      if best ~= nil then
        o.setRotation({ 0, 0, 0 })
        o.setPositionSmooth({ best.x, DATA.tokenY, best.z }, false, true)
      end
      return true
    end
  end
  return false
end

function onObjectDrop(color, o)
  if not (isPriceToken(o) or o.hasTag("par")) then return end
  local guid = o.getGUID()
  -- wait for the hand to let go, and let a box-selected group land one at a time
  Wait.frames(function()
    if getObjectFromGUID(guid) == nil then return end
    if isPriceToken(o) then seatToken(o) end
    seatOnPar(o)
  end, 2)
end

-- F (or R) on a token: let it finish turning, then straighten its stack
function onObjectRotate(o, spin, flip, color, oldSpin, oldFlip)
  if not isPriceToken(o) or flip == oldFlip then return end
  local guid = o.getGUID()
  Wait.time(function()
    local key = stackOf(guid)
    if key ~= nil then tidy(key) end
  end, 0.8)
end

function setFace(o, flipped)
  o.setRotation({ 0, 0, flipped and 180 or 0 })
end

-- Turn a stack over. Flipped to face up: earliest arrival on top. Face up to flipped: the reverse.
function turnStack(key, flipped)
  local list = STACKS[key]
  if list == nil then return end
  table.sort(list, function(a, b)
    local ra, rb = RANK[a] or 0, RANK[b] or 0
    if flipped then return ra > rb end
    return ra < rb
  end)
  for _, guid in ipairs(list) do
    local t = getObjectFromGUID(guid)
    if t ~= nil then setFace(t, flipped) end
  end
  tidy(key)
end

function flipStack(color, pos, o)
  local key = stackOf(o.getGUID())
  if key ~= nil then turnStack(key, not isFlipped(o)) end
end

-- correct an operating order by hand. In a flipped stack the first to operate is at the bottom.
function setOrder(o, first)
  local guid = o.getGUID()
  local key, i = stackOf(guid)
  if key == nil then return end
  local list = STACKS[key]
  table.remove(list, i)
  if first then
    local low = NEXT_RANK
    for _, g in ipairs(list) do low = math.min(low, RANK[g] or 0) end
    RANK[guid] = low - 1
  else
    RANK[guid] = newRank()
  end
  if first ~= isFlipped(o) then table.insert(list, 1, guid) else table.insert(list, guid) end
  tidy(key)
end

-- every stack turned over, face up, earliest arrival on top
function turnAllStacks()
  local keys = {}
  for key in pairs(STACKS) do keys[#keys + 1] = key end
  for _, key in ipairs(keys) do turnStack(key, false) end
end

-- ---------------------------------------------------------------- rounds
-- The markers on the board are the truth, so moving one by hand is how to undo or correct a round.
-- SET_ORS is fixed when a set of operating rounds starts; a phase change during it doesn't count.
SET_ORS = nil
BROKE = false

function nearest(guid, spots)
  local o = getObjectFromGUID(guid)
  if o == nil then return nil end
  local p, best, bestD = o.getPosition(), nil, nil
  for i, s in ipairs(spots) do
    local d = (p.x - s.x) ^ 2 + (p.z - s.z) ^ 2
    if bestD == nil or d < bestD then best, bestD = i, d end
  end
  return best
end

function roundIndex() return nearest(DATA.roundMarker, DATA.roundSpots) end -- 1 = SR, 2 to 4 = OR 1 to 3

function phaseORs()
  local i = nearest(DATA.phaseMarker, DATA.phaseSpots)
  return i ~= nil and DATA.phaseORs[i] or 1
end

-- what the button will do: the round it goes to, and its label
function nextRound()
  local r = roundIndex()
  if r == nil then return 1, "" end
  if r == 1 then return 2, "End of SR: start OR 1 of " .. phaseORs() end
  local n = r - 1
  local last = n >= (SET_ORS or phaseORs())
  if last then return 1, "End of OR " .. n .. ": stock round" end
  return r + 1, "End of OR " .. n .. ": start OR " .. (n + 1) .. " of " .. (SET_ORS or phaseORs())
end

function endRound()
  local from = roundIndex()
  if from == nil then return end
  if from > 1 then SET_ORS = SET_ORS or phaseORs() end -- marker was moved into an OR by hand
  local to = nextRound()
  if from == 1 then SET_ORS = phaseORs() end
  if from > 1 then turnAllStacks() end
  if to == 1 then SET_ORS = nil end
  place(DATA.roundMarker, DATA.roundSpots[to])
  if from > 1 and to == 1 and BROKE then
    broadcastToAll("The bank has broken and the set is finished: the game is over.", { 1, 0.6, 0.5 })
  elseif to == 1 then
    broadcastToAll("Stock round.", { 1, 1, 1 })
  else
    broadcastToAll("OR " .. (to - 1) .. " of " .. SET_ORS .. ": pay privates, export, then adjust prices.", { 1, 1, 1 })
  end
  Wait.time(showRoundButton, 0.2)
end

roundLabel = nil
function showRoundButton()
  local plate = getObjectFromGUID(DATA.flipPlate)
  if plate == nil then return end
  local _, label = nextRound()
  if label == roundLabel then return end
  roundLabel = label
  local sc = plate.getScale()
  plate.clearButtons()
  plate.createButton({
    click_function = "endRound", function_owner = Global, label = label,
    position = { 0, 0.6, 0 }, rotation = { 0, 180, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
    width = 2400, height = 300, font_size = 150, color = { 0.95, 0.9, 0.75 },
  })
end

function buildMarketControls()
  if getObjectFromGUID(DATA.flipPlate) == nil then Wait.time(buildMarketControls, 0.5) return end
  showRoundButton()
  Wait.time(showRoundButton, 1, -1) -- the label follows the markers when they are moved by hand
  for _, guid in ipairs(DATA.priceTokens) do
    local t = getObjectFromGUID(guid)
    if t ~= nil then
      t.addContextMenuItem("Flip whole stack", function(c, p) flipStack(c, p, t) end)
      t.addContextMenuItem("Operates first here", function() setOrder(t, true) end)
      t.addContextMenuItem("Operates last here", function() setOrder(t, false) end)
    end
  end
end

function onSave()
  return JSON.encode({ stacks = STACKS, rank = RANK, nextRank = NEXT_RANK, setORs = SET_ORS, broke = BROKE })
end

function onLoad(saved)
  if saved ~= nil and saved ~= "" then
    local st = JSON.decode(saved)
    if st ~= nil and st.stacks ~= nil then STACKS, RANK, NEXT_RANK = st.stacks, st.rank or {}, st.nextRank or 1 end
    if st ~= nil then SET_ORS, BROKE = st.setORs, st.broke == true end
  end
  Wait.time(buildMarketControls, 1.5)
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
  if v <= 0 and not BROKE then
    BROKE = true
    broadcastToAll("The bank has broken. The game ends when this set of operating rounds is finished.", { 1, 0.6, 0.5 })
  end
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
  place(DATA.roundMarker, DATA.roundSpots[1])
  place(DATA.phaseMarker, DATA.phaseSpots[1])
  SET_ORS, BROKE = nil, false
  broadcastToAll("New game for " .. n .. " players: $" .. DATA.cash[tostring(n)] .. " each, certificate limit "
    .. DATA.certLimit[tostring(n)] .. ". Reload the save to put other pieces back.", { 1, 1, 1 })
end
