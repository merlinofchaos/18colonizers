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
    -- at once, not sliding: a token lifted to make room underneath would fall back before a sliding newcomer arrived,
    -- and the newcomer would land on top
    o.setPosition({ c.x, DATA.tokenY + (n - i) * (DATA.tokenH + 0.005), c.z })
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

-- ---------------------------------------------------------------- certificates: IPO and bank pool places
function isCertCard(o)
  return o ~= nil and (o.type == "Card" or o.type == "Deck") and o.hasTag("cert")
end

-- Certificates are full size on the shares board, where its IPO and pool spaces are drawn to fit them, and
-- small in a player's area, where a row of them sits beside the charters.
function certScaleAt(p)
  local m = DATA.sharesBoard
  if math.abs(p.x - m.x) <= m.w / 2 and math.abs(p.z - m.z) <= m.d / 2 then return DATA.boardCert end
  return DATA.seatCert
end
function fitCert(o, p)
  local s = certScaleAt(p)
  o.setScale({ s, 1, s })
end

function inSlot(p, s)
  return math.abs(p.x - s.x) <= DATA.slot.w / 2 and math.abs(p.z - s.z) <= DATA.slot.d / 2
end

function certsAt(s, except)
  for _, o in ipairs(getObjects()) do
    if o ~= except and (o.type == "Card" or o.type == "Deck") and inSlot(o.getPosition(), s) then return o end
  end
  return nil
end

-- a certificate only settles in its own company's places; a deck is trusted
function seatCert(o)
  local p = o.getPosition()
  for _, c in ipairs(DATA.companies) do
    for _, s in ipairs({ c.ipo, c.pool }) do
      if inSlot(p, s) then
        if o.type == "Card" and o.getName():sub(1, #c.name) ~= c.name then
          broadcastToAll(o.getName() .. " is not a " .. c.name .. " certificate.", { 1, 0.8, 0.5 })
          return
        end
        fitCert(o, s)
        local there = certsAt(s, o)
        if there ~= nil then
          there.putObject(o)
        else
          o.setRotation({ 0, 180, o.getRotation().z })
          o.setPositionSmooth({ s.x, DATA.cardY, s.z }, false, true)
        end
        return
      end
    end
  end
end

-- End of a stock round: a company whose certificates are all with players moves up a space. Sold out means
-- nothing of it lies in its IPO or pool place. Highest price first, then operating order.
function moveUpSoldOut()
  local list = {}
  for _, c in ipairs(DATA.companies) do
    local key = stackOf(c.token)
    if key ~= nil and certsAt(c.ipo) == nil and certsAt(c.pool) == nil then
      list[#list + 1] = { c = c, i = _, key = key, cell = DATA.cells[tonumber(key)] }
    end
  end
  table.sort(list, function(a, b)
    if a.cell.value ~= b.cell.value then return a.cell.value > b.cell.value end
    if a.cell.col ~= b.cell.col then return a.cell.col > b.cell.col end
    return (RANK[a.c.token] or 0) < (RANK[b.c.token] or 0)
  end)
  local said = {}
  for _, m in ipairs(list) do
    local to = nil
    for i, c in ipairs(DATA.cells) do
      if c.col == m.cell.col and c.row == m.cell.row - 1 and not c.bankrupt and not m.cell.bankrupt then to = i end
    end
    local cap = to ~= nil and priceCap(m.i) or nil
    if cap ~= nil and DATA.cells[to].value >= cap.from then
      said[#said + 1] = m.c.name .. " stays $" .. m.cell.value .. " (capped: it needs " .. capNeeds(cap) .. ")"
    elseif to ~= nil then
      removeFromStack(m.c.token)
      tidy(m.key)
      local key = tostring(to)
      STACKS[key] = STACKS[key] or {}
      table.insert(STACKS[key], m.c.token)
      RANK[m.c.token] = newRank()
      tidy(key)
      said[#said + 1] = m.c.name .. " $" .. m.cell.value .. " to $" .. DATA.cells[to].value
    else
      said[#said + 1] = m.c.name .. " is already at the top"
    end
  end
  if #said > 0 then broadcastToAll("Sold out, moving up: " .. table.concat(said, "; ") .. ".", { 0.8, 1, 0.8 }) end
end

-- ---------------------------------------------------------------- a president's certificate stays on top
-- Decks form in several ways (dropped together, the script, TTS itself), so watch for a certificate entering
-- any deck. The deck is rebuilt from its data in the right order. In a face-up deck the LAST card is the top.
function isPresident(name)
  return name ~= nil and name:find("president", 1, true) ~= nil
end

-- returns the card list with presidents moved to the top, or nil if they are there already
function presidentsOnTop(cards, faceDown)
  local pres, rest = {}, {}
  for _, c in ipairs(cards) do
    if isPresident(c.Nickname) then pres[#pres + 1] = c else rest[#rest + 1] = c end
  end
  if #pres == 0 or #rest == 0 then return nil end
  local out = {}
  for _, part in ipairs(faceDown and { pres, rest } or { rest, pres }) do
    for _, c in ipairs(part) do out[#out + 1] = c end
  end
  for i, c in ipairs(out) do
    if c ~= cards[i] then return out end
  end
  return nil
end

function floatPresident(guid, tries)
  local deck = getObjectFromGUID(guid)
  if deck == nil or deck.type ~= "Deck" then return end
  if deck.held_by_color ~= nil or not deck.resting then -- being carried or still falling: try again shortly
    if tries > 0 then Wait.time(function() floatPresident(guid, tries - 1) end, 0.4) end
    return
  end
  local data = deck.getData()
  local cards = presidentsOnTop(data.ContainedObjects, deck.is_face_down)
  if cards == nil then return end
  data.ContainedObjects = cards
  data.DeckIDs = {}
  for i, c in ipairs(cards) do data.DeckIDs[i] = c.CardID end
  data.Tags = { "cert" }
  destroyObject(deck)
  spawnObjectData({ data = data })
end

function onObjectEnterContainer(container, o)
  if container.type ~= "Deck" or not o.hasTag("cert") then return end
  local guid = container.getGUID()
  Wait.time(function() floatPresident(guid, 50) end, 0.4)
end

function onObjectRandomize(o)
  if o.type ~= "Deck" or not o.hasTag("cert") then return end
  local guid = o.getGUID()
  Wait.time(function() floatPresident(guid, 50) end, 1)
end

-- ---------------------------------------------------------------- the resource market at the end of an OR
-- exports first, then prices
function closeMarket()
  local e = DATA.phaseExports[nearest(DATA.phaseMarker, DATA.phaseSpots) or 1]
  for gi, g in ipairs(DATA.goods) do
    local i = nearest(g.marker, g.steps)
    if i ~= nil then
      local price = g.steps[i].price
      local out = price <= e.ceiling and math.min(STOCK[gi], math.floor(e.budget / price)) or 0
      addStock(gi, -out)
      local left, to = STOCK[gi], i
      if left < DATA.riseBelow then to = i + (left <= DATA.riseTwoAt and 2 or 1) elseif left > DATA.fallAbove then to = i - (left >= DATA.fallTwoFrom and 2 or 1) end
      to = math.max(1, math.min(#g.steps, to))
      place(g.marker, g.steps[to])
      local now = g.steps[to].price
      printToAll(g.name .. ": " .. (out > 0 and ("exported " .. out .. ", ") or "") .. left .. " in stock, "
        .. (now == price and ("price stays $" .. now) or ("price $" .. price .. " to $" .. now)) .. ".",
        now > price and { 0.7, 1, 0.7 } or now < price and { 1, 0.75, 0.7 } or { 0.9, 0.9, 0.9 })
    end
  end
end

function onObjectDrop(color, o)
  -- once on the island, the bandit stays on it
  if o.getGUID() == DATA.robber and ROBBER_FROM ~= nil then
    local back = ROBBER_FROM
    ROBBER_FROM = nil
    Wait.frames(function()
      if robberHex() == nil then
        o.setPositionSmooth({ back.x, back.y, back.z }, false, true)
        broadcastToAll("Once on the island, the bandit stays on it: move it to a hex, or leave it where it is.", { 1, 0.8, 0.5 })
      end
    end, 2)
  end
  if isCertCard(o) then
    local guid = o.getGUID()
    local from = ORIGIN[guid]
    ORIGIN[guid] = nil
    if from ~= nil then -- hold it in the air: left alone, TTS merges it into whatever pile it falls on
      local p = o.getPosition()
      hold(o)
      o.setPosition({ p.x, p.y + 1.2, p.z })
    end
    Wait.frames(function()
      local c = getObjectFromGUID(guid)
      if c ~= nil then handleCert(c, from) end
    end, 2)
    return
  end
  if isHarvester(o) or o.hasTag("private") then
    cardDropped(o)
    return
  end
  if o.hasTag("priority") then
    Wait.frames(function() seatPriority(o) end, 2)
    return
  end
  if o.hasTag("site") then
    Wait.time(checkColony, 1) -- when it has come to rest
    return
  end
  if o.hasTag("marker") then
    local guid = o.getGUID()
    Wait.time(function() local m = getObjectFromGUID(guid); if m ~= nil then slotMarkerPlaced(m) end end, 0.5)
    return
  end
  if not isPriceToken(o) then return end
  local guid = o.getGUID()
  -- wait for the hand to let go, and let a box-selected group land one at a time
  Wait.frames(function()
    if getObjectFromGUID(guid) == nil then return end
    seatToken(o)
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
OVER = false -- the game has ended
COLONY = nil -- "set" when every town and city is on the island, until that set is over; then "last": one stock round and one set

-- how many of a piece stand on the island: by a hex's corner or nearer. Ones lying elsewhere on the table don't count
function onIsland(name)
  local a, b, n = DATA.spots[1], DATA.spots[2], 0
  local near = ((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2) * 0.45 -- a corner is at 1/3 of the square of the distance between two hexes
  for _, o in ipairs(getObjectsWithTag("site")) do
    if o.getName() == name then
      local p = o.getPosition()
      for _, s in ipairs(DATA.spots) do
        if (p.x - s.x) ^ 2 + (p.z - s.z) ^ 2 < near then n = n + 1; break end
      end
    end
  end
  return n
end

-- the settlement piece a marker stands on, on the island: the piece and its level (0 village, 1 town, 2 city), or nil
local LEVEL = { Village = 0, Town = 1, City = 2 }
local function spread() local a, b = DATA.spots[1], DATA.spots[2]; return (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 end
function siteUnder(p)
  local d, island = spread(), false
  for _, s in ipairs(DATA.spots) do if (p.x - s.x) ^ 2 + (p.z - s.z) ^ 2 < d * 0.5 then island = true break end end
  if not island then return nil end
  local best, level = nil, nil
  for _, o in ipairs(getObjectsWithTag("site")) do
    local q, l = o.getPosition(), LEVEL[o.getName()]
    if l ~= nil and (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < d * 0.08 and (level == nil or l > level) then best, level = o, l end
  end
  return best, level
end

-- the companies with a marker on this piece, but this one
function companiesOn(site, but)
  local d, q, out = spread(), site.getPosition(), {}
  for _, m in ipairs(getObjectsWithTag("marker")) do
    local p = m.getPosition()
    if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < d * 0.08 then
      for i, c in ipairs(DATA.companies) do
        if i ~= but and m.getName():sub(1, #c.name) == c.name then
          local seen = false
          for _, k in ipairs(out) do if k == i then seen = true end end
          if not seen then out[#out + 1] = i end
        end
      end
    end
  end
  return out
end

-- The level of each settlement a company has a marker in: 0 village, 1 town, 2 city. A marker belongs to the piece it stands on
function markerLevels(ci)
  local a, b, name, out = DATA.spots[1], DATA.spots[2], DATA.companies[ci].name, {}
  local d = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2 -- the square of the distance between two hexes
  local level = { Village = 0, Town = 1, City = 2 }
  for _, m in ipairs(getObjectsWithTag("marker")) do
    if m.getName():sub(1, #name) == name then
      local p, best, island = m.getPosition(), nil, false
      for _, s in ipairs(DATA.spots) do if (p.x - s.x) ^ 2 + (p.z - s.z) ^ 2 < d * 0.5 then island = true break end end
      if island then
        for _, o in ipairs(getObjectsWithTag("site")) do
          local q, l = o.getPosition(), level[o.getName()]
          if l ~= nil and (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < d * 0.08 and (best == nil or l > best) then best = l end
        end
      end
      if best ~= nil then out[#out + 1] = best end
    end
  end
  return out
end

-- the first price a company with these levels may not enter: one of DATA.ceilings, or nil
function capFor(levels)
  local cities, towns = 0, 0
  for _, l in ipairs(levels) do
    if l >= 2 then cities = cities + 1 end
    if l >= 1 then towns = towns + 1 end
  end
  for _, c in ipairs(DATA.ceilings) do
    if cities < c.cities or towns < c.towns or #levels < c.all then return c end
  end
end
function priceCap(ci) return capFor(markerLevels(ci)) end

function capNeeds(c) -- each settlement counts once
  local tc = c.towns == 1 and "a town or city" or (c.towns .. " towns or cities")
  local city = c.cities == 1 and "a city" or (c.cities .. " cities")
  if c.all > c.towns then return c.all .. " settlements, " .. c.towns .. " of them towns or cities and " .. c.cities .. " of them cities" end
  return tc .. (c.cities > 0 and (", " .. city .. " among them") or "")
end

-- Fully colonized? It can still be taken back (a piece put down by mistake) until the set is over.
function checkColony()
  if COLONY == "last" or OVER then return end
  local all = onIsland("Town") >= DATA.pieces.town and onIsland("City") >= DATA.pieces.city
  if all and COLONY == nil then
    COLONY = "set"
    broadcastToAll("The island is fully colonized. After this set there is one more stock round and one last set.", { 1, 0.6, 0.5 })
  elseif not all and COLONY == "set" then
    COLONY = nil
    broadcastToAll("The island is no longer fully colonized.", { 1, 0.8, 0.5 })
  end
end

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
  if OVER then return r, "The game is over" end
  if r == 1 then return 2, "End of SR: start OR 1 of " .. phaseORs() end
  local n = r - 1
  local last = n >= (SET_ORS or phaseORs())
  if last then return 1, "End of OR " .. n .. ((BROKE or COLONY == "last") and ": the game ends" or ": stock round") end
  return r + 1, "End of OR " .. n .. ": start OR " .. (n + 1) .. " of " .. (SET_ORS or phaseORs())
end

function endRound()
  local from = roundIndex()
  if AUC ~= nil then
    broadcastToAll("The auction isn't over.", { 1, 0.8, 0.5 })
    return
  end
  if from == nil or OVER then return end
  if from > 1 then SET_ORS = SET_ORS or phaseORs() end -- marker was moved into an OR by hand
  local to = nextRound()
  if from == 1 then
    settleBribes()
    SET_ORS = phaseORs()
    FIRST_SR = false
    moveUpSoldOut()
    passPriority()
  end
  if from > 1 then
    turnAllStacks()
    broadcastToAll("End of OR " .. (from - 1) .. ": exports and prices.", { 1, 1, 1 })
    closeMarket()
  end
  if from > 1 and to == 1 then
    checkColony()
    if BROKE or COLONY == "last" then
      gameOver()
      return
    end
    if COLONY == "set" then
      COLONY = "last"
      broadcastToAll("The last stock round, and after it the last set of operating rounds.", { 1, 0.6, 0.5 })
    end
  end
  if to == 1 then SET_ORS = nil end
  place(DATA.roundMarker, DATA.roundSpots[to])
  if to == 1 then
    broadcastToAll("Stock round.", { 1, 1, 1 })
  else
    broadcastToAll("OR " .. (to - 1) .. " of " .. SET_ORS .. ".", { 1, 1, 1 })
    if phaseNow() < 5 then payPrivates() end -- they close when phase 5 starts
  end
  Wait.time(showRoundButton, 0.2)
  if TURN ~= nil then beginTurns() end
end

ROUND_TIMER = false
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
  if not ROUND_TIMER then -- New Game calls this again, and one timer is enough
    ROUND_TIMER = true
    Wait.time(showRoundButton, 1, -1) -- the label follows the markers when they are moved by hand
  end
  for _, guid in ipairs(DATA.priceTokens) do
    local t = getObjectFromGUID(guid)
    if t ~= nil then
      t.clearContextMenu() -- New Game runs this again on the same tokens
      t.addContextMenuItem("Flip whole stack", function(c, p) flipStack(c, p, t) end)
      t.addContextMenuItem("Operates first here", function() setOrder(t, true) end)
      t.addContextMenuItem("Operates last here", function() setOrder(t, false) end)
    end
  end
end

-- every company's turn so far, as a list: it knows its company, and JSON would turn the keys into text
function turnsTaken()
  local list = {}
  for _, w in pairs(OPS) do list[#list + 1] = w end
  return list
end

function soldList()
  local list = {}
  for k in pairs(SOLD) do list[#list + 1] = k end
  return list
end

function homes()
  local list = {}
  for i in pairs(HOME) do list[#list + 1] = i end
  return list
end

function onSave()
  return JSON.encode({ stacks = STACKS, rank = RANK, nextRank = NEXT_RANK, setORs = SET_ORS, broke = BROKE, over = OVER, colony = COLONY, op = OP, ops = turnsTaken(), home = homes(), goods = GOODS, stock = STOCK,
    money = MONEY, par = PAR, floated = FLOATED, players = PLAYERS, lastSeat = LAST_SEAT,
    active = ACTIVE, turn = TURN, acted = ACTED, bought = BOUGHT, soldBy = soldList(), firstSR = FIRST_SR, passes = PASSES, now = NOW, auction = AUC, names = NAMES,
    robberOn = ROBBER_ON, bribes = BRIBES })
end

-- the script's state from what onSave wrote: on loading, and when a stock round action is taken back
function restoreState(st)
  if st == nil then return end
  PAR, FLOATED, SOLD, HOME, OPS, OP = {}, {}, {}, {}, {}, nil
  UI.setAttribute("op", "active", "false")
  if st ~= nil and st.stacks ~= nil then STACKS, RANK, NEXT_RANK = st.stacks, st.rank or {}, st.nextRank or 1 end
  if st ~= nil then SET_ORS, BROKE, OVER, COLONY = st.setORs, st.broke == true, st.over == true, st.colony end
  if st ~= nil and st.stock ~= nil then STOCK = st.stock end
  if st ~= nil and st.money ~= nil then
    MONEY, PLAYERS, LAST_SEAT = st.money, st.players or 4, st.lastSeat
    AUC, NAMES = st.auction, st.names or {}
    ROBBER_ON, BRIBES = st.robberOn == true, st.bribes or {}
    if AUC ~= nil then Wait.time(function() UI.setAttribute("au", "active", "true"); refreshAuction() end, 1.7) end
    BOUGHT, FIRST_SR = st.bought == true, st.firstSR == true
    SOLD = {}
    for _, k in ipairs(st.soldBy or {}) do SOLD[k] = true end
    ACTIVE, TURN, ACTED, PASSES, NOW = st.active or firstSeats(PLAYERS), st.turn, st.acted == true, st.passes or 0, st.now
    Wait.time(function() refreshNames(); decideTurns(); syncTurns(); showTurn() end, 1.6)
    for k, v in pairs(st.par or {}) do PAR[tonumber(k)] = v end
    for k, v in pairs(st.floated or {}) do FLOATED[tonumber(k)] = v end
  end
  if st ~= nil and st.goods ~= nil then
    GOODS = {}
    for k, v in pairs(st.goods) do GOODS[tonumber(k)] = v end -- JSON turns the keys into text
  end
  if st ~= nil then
    HOME = {}
    for _, i in ipairs(st.home or {}) do HOME[i] = true end
    if st.home == nil then for i in pairs(FLOATED) do HOME[i] = true end end -- a save from before homes were kept
  end
  if st ~= nil and st.ops ~= nil then
    OPS = {}
    for _, w in ipairs(st.ops) do OPS[w.c] = w end
  end
  if st ~= nil and st.op ~= nil then -- a save or a rewind with the panel open
    OP = st.op
    OPS[OP.c] = OP
    Wait.time(function() UI.setAttribute("op", "active", "true") end, 1.5)
  end
end

function onLoad(saved)
  math.randomseed(os.time()) -- once: seeding again within the same second deals the same island
  if saved ~= nil and saved ~= "" then restoreState(JSON.decode(saved)) end
  Wait.time(buildMarketControls, 1.5)
  Wait.time(buildButtons, 1.5)
  Wait.time(showBank, 1, -1)
  Wait.time(buildCharterButtons, 1.5)
  Wait.time(buildStockButtons, 1.5)
  Wait.time(buildMoneyButtons, 1.5)
  Wait.time(function() -- a question that was open is forgotten, so let go of its certificate
    UI.setAttribute("sd", "active", "false")
    UI.setAttribute("mp", "active", "false")
    for _, o in ipairs(getObjects()) do
      if (isCertCard(o) or isHarvester(o) or o.hasTag("private")) and o.getLock() then o.setLock(false) end
    end
  end, 1.5)
  Wait.time(function() refreshPanels() end, 1, -1) -- follow changes made by hand
end

function buildButtons()
  local plate = getObjectFromGUID(DATA.plate)
  if plate == nil then Wait.time(buildButtons, 0.5) return end
  plate.clearButtons()
  local function add(k, fn, label, color)
    plate.createButton({
      click_function = fn, function_owner = Global, label = label, position = { 0, 0.6, 0.5 - k * 0.27 }, rotation = { 0, 180, 0 },
      width = 900, height = 125, font_size = 70, color = color,
    })
  end
  add(0, "newGameSeated", "New game: everyone seated", { 0.75, 0.95, 0.75 })
  for i, n in ipairs({ 3, 4, 5 }) do add(i, "newGame" .. n, "Test: first " .. n .. " seats", { 0.95, 0.9, 0.75 }) end
  add(4, "toggleRobber", "Bandit variant: " .. (ROBBER_ON and "ON" or "off"), ROBBER_ON and { 0.75, 0.8, 0.95 } or { 0.8, 0.8, 0.8 })
end

-- a real game: the players at the table, in seat order
function newGameSeated()
  local seats = seatedSeats()
  if #seats < 3 then
    broadcastToAll("A game needs 3 to 5 players in the colored seats; " .. #seats .. " seated. To try things out, use a Test button.", { 1, 0.8, 0.5 })
    return
  end
  newGame(seats)
end

function newGame3() newGame(firstSeats(3)) end
function newGame4() newGame(firstSeats(4)) end
function newGame5() newGame(firstSeats(5)) end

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
  for gi, g in ipairs(DATA.goods) do
    place(g.marker, g.start)
    addStock(gi, g.startStock - STOCK[gi])
  end
end

function place(guid, p)
  local o = getObjectFromGUID(guid)
  if o ~= nil then o.setPosition({ p.x, DATA.matY, p.z }) end
end

-- The bank is what nobody else holds, so it is computed and never edited: shown on its plate, and clicked to pay from it.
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
    click_function = "payFromBank", function_owner = Global, tooltip = "Click to transfer money from the bank", label = "Bank\n$" .. v,
    position = { 0, 0.6, 0 }, rotation = { 0, 180, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
    width = 1100, height = 620, font_size = 270, color = { 0.1, 0.1, 0.1 },
    font_color = v > 0 and { 0.85, 0.95, 0.85 } or { 1, 0.4, 0.35 },
  })
end

function firstSeats(n)
  local seats = {}
  for s = 1, n do seats[s] = s end
  return seats
end

function resetMoney(seats)
  local cash = DATA.cash[tostring(#seats)]
  for _, s in ipairs(DATA.seats) do setCounter(s.counter, 0) end
  for _, s in ipairs(seats) do setCounter(DATA.seats[s].counter, cash) end
  for _, c in ipairs(DATA.companies) do setCounter(c.counter, 0) end
end

function newGame(seats)
  local n = #seats
  UNDO_SR, FIX = {}, false
  broadcastToAll("Setting up a new game...", { 1, 1, 1 })
  local began = Time.time
  resetTable(function()
    GOODS_SHOWN, MONEY_SHOWN = {}, {} -- a replaced charter has no buttons until they are built again
    PLAYERS, ACTIVE, TURN, PASSES, NOW = n, seats, nil, 0, nil
    resetGoods()
    dealIsland()
    resetMarket()
    resetMoney(seats)
    SET_ORS, BROKE, OVER, COLONY, roundLabel, FIRST_SR = nil, false, false, nil, nil, true
    BRIBES = {}
    placeRobber()
    buildMarketControls()
    buildCharterButtons()
    buildStockButtons()
    buildMoneyButtons()
    local first = seats[math.random(n)]
    givePriority(first)
    broadcastToAll(seatName(first) .. " has priority.", { 1, 0.95, 0.7 })
    NAMES = {}
    refreshNames()
    decideTurns()
    if isHotseat() then broadcastToAll("Hotseat: use the turn bar at the top. Either seat may click anything.", { 1, 1, 1 }) end
    if SKIP_AUCTION then setTurn(first) else beginAuction(first) end
    broadcastToAll("New game for " .. n .. " players: $" .. DATA.cash[tostring(n)] .. " each, certificate limit "
      .. DATA.certLimit[tostring(n)] .. ". Ready in " .. string.format("%.1f", Time.time - began) .. " seconds.", { 1, 1, 1 })
  end)
end
