-- Taking back stock round actions, and fixing the table by hand. Included into the save after robber.lua.
--
-- Undo: before each stock round action (a par, a purchase, a sale, a bribe, a pass or the end of a turn) the
-- table is checkpointed: the script's whole state (what onSave writes) and where every certificate, share price
-- token, par disc, charter and marker lies. Undo goes back one checkpoint at a time, as far as the start of the
-- stock round, and even past the pass that ended it, until the operating round's first action.
--
-- Fix mode: certificates, harvesters and privates go wherever they are dropped, with no checks, prompts or money
-- (see fixCard in harvest.lua). Money is fixed with the
-- money panel (click a balance). Leaving fix mode reads each company's par from the disc on its par spot, and
-- checks presidencies and floating.

UNDO_SR = {}  -- checkpoints, oldest first: { what =, state =, certs = { { g =, x =, z =, flip = } }, things = { ... }, charters = { ... } }
FIX = false
local UNDO_MAX = 40
local RESTORING = false

-- every certificate, by guid, with the place of the pile it is in
local function certSpots(heldGuid, heldSpot)
  local list = {}
  for _, o in ipairs(getObjects()) do
    if (o.type == "Card" or o.type == "Deck") and o.hasTag("cert") then
      local p, flip = o.getPosition(), o.getRotation().z > 90 and o.getRotation().z < 270
      if o.type == "Card" then
        local g = o.getGUID()
        local at = g == heldGuid and heldSpot or p
        list[#list + 1] = { g = g, x = at.x, z = at.z, flip = flip }
      else
        for _, k in ipairs(o.getObjects()) do list[#list + 1] = { g = k.guid, x = p.x, z = p.z, flip = flip } end
      end
    end
  end
  return list
end

local function thingGuids()
  local list = { DATA.priority, DATA.roundMarker, DATA.phaseMarker, DATA.robber }
  for _, g in ipairs(DATA.priceTokens) do list[#list + 1] = g end
  for _, g in ipairs(DATA.revenueTokens) do list[#list + 1] = g end
  for _, d in ipairs(DATA.parDiscs) do for _, g in ipairs(d.guids) do list[#list + 1] = g end end
  return list
end

-- heldGuid / heldSpot: a certificate in the air on its way somewhere, recorded where it came from
function checkpoint(what, heldGuid, heldSpot)
  if RESTORING then return end
  local things, charters = {}, {}
  for _, g in ipairs(thingGuids()) do
    local o = getObjectFromGUID(g)
    if o ~= nil then
      local p, r = o.getPosition(), o.getRotation()
      things[#things + 1] = { g = g, x = p.x, y = p.y, z = p.z, rx = r.x, ry = r.y, rz = r.z }
    end
  end
  for ci, c in ipairs(DATA.companies) do
    local o = getObjectFromGUID(c.charter)
    if o ~= nil then local p = o.getPosition(); charters[ci] = { x = p.x, z = p.z } end
  end
  table.insert(UNDO_SR, { what = what, state = onSave(), certs = certSpots(heldGuid, heldSpot), things = things, charters = charters })
  if #UNDO_SR > UNDO_MAX then table.remove(UNDO_SR, 1) end
  showTurn()
end

-- an action that didn't happen after all (refused): forget its checkpoint
function dropCheckpoint()
  table.remove(UNDO_SR)
  showTurn()
end

function clearUndo()
  if #UNDO_SR > 0 then UNDO_SR = {}; showTurn() end
end

-- a certificate by guid: loose, or inside a deck
local function findCert(g)
  local o = getObjectFromGUID(g)
  if o ~= nil then return o, nil end
  for _, d in ipairs(getObjects()) do
    if d.type == "Deck" and d.hasTag("cert") then
      for _, k in ipairs(d.getObjects()) do if k.guid == g then return nil, d end end
    end
  end
  return nil, nil
end

local function wherePile(g)
  local o, d = findCert(g)
  local q = (o or d)
  return q ~= nil and q.getPosition() or nil
end

-- certificates not where the checkpoint had them, moved one at a time (decks need a moment to settle)
local function restoreCerts(list, done)
  local moves = {}
  for _, k in ipairs(list) do
    local p = wherePile(k.g)
    if p == nil or math.abs(p.x - k.x) > 0.3 or math.abs(p.z - k.z) > 0.3 then moves[#moves + 1] = k end
  end
  local i = 0
  local function step()
    i = i + 1
    local k = moves[i]
    if k == nil then done() return end
    local o, d = findCert(k.g)
    if o == nil and d ~= nil then
      local p = d.getPosition()
      o = d.takeObject({ guid = k.g, smooth = false, position = { p.x, p.y + 2, p.z } })
    end
    if o ~= nil then
      o.setRotation({ 0, 180, k.flip and 180 or 0 })
      putCert(o, { x = k.x, z = k.z })
    end
    Wait.time(step, 0.15)
  end
  step()
end

function undoClick()
  if PEND ~= nil then broadcastToAll("Answer the question on screen first.", { 1, 0.8, 0.5 }) return end
  if RESTORING then return end
  local u = table.remove(UNDO_SR)
  if u == nil then broadcastToAll("Nothing in this stock round to take back.", { 1, 0.8, 0.5 }) return end
  RESTORING = true
  restoreState(JSON.decode(u.state))
  for ci, at in pairs(u.charters) do
    local o = getObjectFromGUID(DATA.companies[ci].charter)
    local p = o ~= nil and o.getPosition() or nil
    if p ~= nil and (math.abs(p.x - at.x) > 0.3 or math.abs(p.z - at.z) > 0.3) then teleportCharter(ci, at) end
  end
  Wait.frames(function()
    for _, t in ipairs(u.things) do
      local o = getObjectFromGUID(t.g)
      if o ~= nil then o.setRotation({ t.rx, t.ry, t.rz }); o.setPosition({ t.x, t.y, t.z }) end
    end
    for key in pairs(STACKS) do tidy(key) end
    restoreCerts(u.certs, function()
      RESTORING = false
      showTurn()
      refreshPanels()
      say("Took back: " .. u.what .. ".", { 1, 0.95, 0.7 })
    end)
  end, 2)
end

-- ---------------------------------------------------------------- fix mode
function fixClick()
  FIX = not FIX
  if FIX then
    broadcastToAll("Fix mode: certificates, harvesters and privates go wherever they are dropped, with no checks and no money. Click a balance to move money; move the phase marker by hand if the phase changed. Press Fix again when the table is right.", { 1, 0.85, 0.5 })
  else
    -- a company's par is the disc on its par spot
    for ci in ipairs(DATA.companies) do
      local v = parShownAt(ci)
      if v ~= PAR[ci] then
        PAR[ci] = v
        say(company(ci).name .. (v ~= nil and (": par $" .. v) or ": not started") .. ".")
      end
      if v ~= nil then whenSettled(ci, function() afterTrade(ci) end) end
    end
    broadcastToAll("Fix mode is off. Par prices were read from the par discs; presidencies and floating checked.", { 1, 0.95, 0.7 })
  end
  showTurn()
end

-- the par shown by the disc on a company's par spot, or nil
function parShownAt(ci)
  local o = parDiscAt(ci)
  if o == nil then return nil end
  local g = o.getGUID()
  for _, d in ipairs(DATA.parDiscs) do
    for _, h in ipairs(d.guids) do
      if h == g then return d.values[isFlipped(o) and 2 or 1] or d.values[1] end
    end
  end
  return nil
end

-- where a dropped certificate goes in fix mode: the pile of the place it is in
function fixCert(o)
  local to = placeAt(o.getPosition())
  if to == nil then return end
  if to.kind == "seat" then
    local info = certInfo(o)
    if info == nil then return end
    putCert(o, certHome(to.s, info.c, info.pres and info.cards == 1))
  else
    seatCert(o)
  end
end
