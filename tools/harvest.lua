-- Harvesters, phases, privates in companies, forced purchases and failing companies. After auction.lua.
HARV_FROM = {} -- guid of a harvester or private being carried -> where it was lifted from

-- ---------------------------------------------------------------- where cards are
local function nearPile(p, h) return math.abs(p.x - h.x) < 1.6 and math.abs(p.z - h.z) < 1.0 end

-- { kind = "supply", i = }, { kind = "charter", c = }, { kind = "seat", s = }, or nil
function cardPlace(p)
  for i, h in ipairs(DATA.harvesters) do if nearPile(p, h) then return { kind = "supply", i = i } end end
  for i, c in ipairs(DATA.companies) do if onCharter(c, p) then return { kind = "charter", c = i } end end
  for s, seat in ipairs(DATA.seats) do if inSeat(seat)(p) then return { kind = "seat", s = s } end end
  return nil
end

-- a harvester or a pile of them, judged by its cards: a tag may not survive two cards merging into a deck
function isHarvester(o)
  if o.type ~= "Card" and o.type ~= "Deck" then return false end
  local k = cardsIn(o)[1]
  return k ~= nil and k.name:match("^%d: ") ~= nil
end

function harvIndex(name)
  local ph = tonumber(name:match("^(%d): "))
  for i, h in ipairs(DATA.harvesters) do if h.phase == ph then return i end end
  return nil
end

function supplyCount(i)
  local n = 0
  for _, o in ipairs(getObjects()) do
    if isHarvester(o) and not HELD[o.getGUID()] and nearPile(o.getPosition(), DATA.harvesters[i]) then
      for _, k in ipairs(cardsIn(o)) do if harvIndex(k.name) == i then n = n + 1 end end
    end
  end
  return n
end

-- the harvester on sale: they are bought in order. One being dragged still counts.
function onSale(carried)
  for i in ipairs(DATA.harvesters) do
    if i == carried or supplyCount(i) > 0 then return i end
  end
  return nil
end

-- four places on a charter for harvesters (companies can't own privates)
local function slotOn(ci, spots, o)
  for _, s in ipairs(spots) do
    local p, free = charterPoint(company(ci), s.x, s.z, 0.15), true
    for _, q in ipairs(getObjects()) do
      if q ~= o and q.type == "Card" and not HELD[q.getGUID()] then
        local at = q.getPosition()
        if math.abs(at.x - p[1]) < 0.4 and math.abs(at.z - p[3]) < 0.3 then free = false end
      end
    end
    if free then return p end
  end
  local s = spots[#spots]
  return charterPoint(company(ci), s.x + 0.15, s.z - 0.15, 0.4)
end

local function letGo(o)
  HELD[o.getGUID()] = nil
  o.setLock(false)
end

function placeHarvester(ci, o, flipped)
  letGo(o)
  o.setScale({ DATA.smallCard, 1, DATA.smallCard })
  o.setRotation({ 0, 180, flipped and 180 or 0 })
  o.setPosition(slotOn(ci, DATA.harvSlots, o))
end

local function cardBack(o, from)
  if from.kind == "charter" then
    if isHarvester(o) then placeHarvester(from.c, o, isFlipped(o)) return end
    -- a private never belongs on a charter: it goes to the company's president, or stays where it is if there is none
    local s = presidentSeat(from.c)
    if s == nil then letGo(o) return end
    from = { kind = "seat", s = s }
  end
  letGo(o)
  o.setScale({ DATA.fullCard, 1, DATA.fullCard })
  o.setRotation({ 0, 180, 0 })
  if from.kind == "seat" then
    local at = privateHome(from.s, o)
    o.setPosition({ at.x, DATA.cardY, at.z })
    return
  end
  local h = DATA.harvesters[from.i]
  for _, q in ipairs(getObjects()) do
    if q ~= o and isHarvester(q) and not HELD[q.getGUID()] and nearPile(q.getPosition(), h) then
      q.putObject(o)
      return
    end
  end
  o.setPosition({ h.x, DATA.cardY, h.z })
end

local function no(o, from, why)
  cardBack(o, from)
  broadcastToAll(why, { 1, 0.8, 0.5 })
end

-- ---------------------------------------------------------------- phases
function overLimit()
  local list = {}
  for i, c in ipairs(DATA.companies) do
    local n = #harvestersOf(c)
    if n > DATA.phaseLimits[phaseNow()] then list[#list + 1] = { c = i, n = n } end
  end
  return list
end

-- remove harvesters of a phase from every charter
local function rust(phase)
  local lost = {}
  for _, c in ipairs(DATA.companies) do
    for _, h in ipairs(harvestersOf(c)) do
      if h.phase == phase then
        lost[#lost + 1] = c.id
        if h.guid == nil then destroyObject(h.obj) elseif h.obj.remainder ~= nil then destroyObject(h.obj.remainder)
        else destroyObject(h.obj.takeObject({ guid = h.guid, smooth = false, position = { 0, 30, 0 } })) end
      end
    end
  end
  return lost
end

function closePrivate(i)
  local o = privateCard(i)
  if o ~= nil then destroyObject(o) end
  return o ~= nil
end

function startPhase(i)
  if i <= phaseNow() then return end
  local h = DATA.harvesters[i]
  place(DATA.phaseMarker, DATA.phaseSpots[i])
  local what = { "Phase " .. h.phase .. " begins: limit " .. h.limit .. ", " .. h.ors .. (h.ors == 1 and " OR" or " ORs") .. " a set (from the next set)" }
  if h.color == "green" and DATA.harvesters[i - 1].color == "yellow" then what[#what + 1] = "towns may be built" end
  if h.phase == 5 then what[#what + 1] = "cities may be built" end
  if h.rusts ~= nil then
    local lost = rust(h.rusts)
    what[#what + 1] = #lost > 0 and (h.rusts .. "s rust (" .. table.concat(lost, ", ") .. ")") or (h.rusts .. "s rust")
  end
  if h.closesPrivates then what[#what + 1] = "privates stop paying (those not used yet can still be)" end
  broadcastToAll(table.concat(what, "; ") .. ".", { 1, 0.95, 0.7 })
  Wait.time(function()
    for _, x in ipairs(overLimit()) do
      broadcastToAll(company(x.c).name .. " has " .. x.n .. " harvesters and the limit is " .. DATA.phaseLimits[phaseNow()] .. ": drag one off its charter to discard it, now.", { 1, 0.8, 0.5 })
    end
    refreshPanels()
  end, 0.5)
end

-- ---------------------------------------------------------------- buying
local function buyOptions(i, ok)
  local list = {}
  local h = DATA.harvesters[i]
  -- one-sided cards are just bought; the face choice stays for any two-sided ones
  if #h.faces == 1 then return { { label = "Buy the " .. h.faces[1] .. ", $" .. h.price, face = 1, ok = ok } } end
  for k, f in ipairs(h.faces) do list[#list + 1] = { label = f, face = k, ok = ok } end
  return list
end

function sellableElsewhere(s, ci)
  for k, c in ipairs(DATA.companies) do
    if k ~= ci and stackOf(c.token) ~= nil then
      local n, pres = sharesWhere(c, inSeat(DATA.seats[s]))
      local pool = sharesWhere(c, function(p) return inSlot(p, c.pool) end)
      local loose = pres and n - 2 or n
      if pool < 5 and (loose > 0 or (pres and successor(k, s, 1) ~= nil)) then return c end
    end
  end
  return nil
end

function goodsValue(ci)
  local n = 0
  for gi, g in ipairs(DATA.goods) do n = n + goodsOf(ci, gi) * g.steps[nearest(g.marker, g.steps)].price end
  return n
end

function sellAllGoods(ci)
  local n, c = goodsValue(ci), company(ci)
  for gi in ipairs(DATA.goods) do
    local k = goodsOf(ci, gi)
    addStock(gi, k)
    addGoods(ci, gi, -k)
  end
  transfer("bank", c.counter, n)
  say(c.name .. " sells all its goods for $" .. n .. ".")
  if OP ~= nil and OP.c == ci then OP.undo = {} end
end

-- A company without a harvester that can't pay. Treasury and goods first, then the president's cash, then the
-- president's shares in other companies, and if that isn't enough it fails.
local function askForced(o, from, ci, i)
  local c, h = company(ci), DATA.harvesters[i]
  local s = presidentSeat(ci)
  if s == nil then no(o, from, c.name .. " has no president in a player's area.") return end
  local have, goods, purse = counterValue(c.counter), goodsValue(ci), counterValue(DATA.seats[s].counter)
  local who = playerName(DATA.seats[s].color)
  local options, body = {}, c.name .. " has $" .. have .. " and must buy a harvester for $" .. h.price .. ". "
  if goods > 0 then
    body = body .. "Its goods, worth $" .. goods .. ", are sold first."
    options[1] = { label = "Sell goods", act = "goods" }
  elseif have + purse >= h.price then
    body = body .. who .. " pays the other $" .. h.price - have .. " of their $" .. purse .. "."
    options = buyOptions(i, true)
    for _, op in ipairs(options) do op.act = "buy" end
  else
    local other = sellableElsewhere(s, ci)
    body = body .. who .. " has $" .. purse .. ", $" .. h.price - have - purse .. " short. "
    if other ~= nil then
      body = body .. "Shares of other companies must be sold: cancel, drag them to the pool, and try again."
    else
      body = body .. who .. " has nothing left that can be sold, so the company closes."
      options[1] = { label = "It closes", act = "fail" }
    end
  end
  askCard({ kind = "forced", o = o.getGUID(), from = from, ci = ci, i = i, s = s }, c.name .. " must buy a harvester", body, options)
end

local function finishBuy(o, ci, i, face)
  local first = i > phaseNow()
  local c = company(ci)
  placeHarvester(ci, o, face == 2)
  say(c.name .. " buys a " .. DATA.harvesters[i].faces[face] .. " for $" .. DATA.harvesters[i].price .. ".")
  if first then startPhase(i) end
  Wait.time(refreshPanels, 0.5)
end

function handleHarvester(o, from)
  local to = cardPlace(o.getPosition())
  local i = harvIndex(o.getName())
  if o.type ~= "Card" or i == nil then no(o, from, "Drag one harvester at a time.") return end
  if PEND ~= nil then no(o, from, "Answer the question on screen first.") return end
  if from.kind == "charter" then
    if to ~= nil and to.kind == "charter" and to.c == from.c then placeHarvester(from.c, o, isFlipped(o)) return end
    if to ~= nil and to.kind == "charter" then no(o, from, "Companies trade harvesters with the Deal button in the operating panel.") return end
    if #harvestersOf(company(from.c)) + 1 > DATA.phaseLimits[phaseNow()] then
      askCard({ kind = "discard", o = o.getGUID(), from = from, ci = from.c }, company(from.c).name .. " discards a harvester",
        "It is over the limit of " .. DATA.phaseLimits[phaseNow()] .. ". " .. o.getName():match("^%d: (.-),") .. " leaves the game.", { { label = "Discard" } })
    else
      no(o, from, "A harvester can only be discarded when its company is over the limit.")
    end
    return
  end
  if to == nil or to.kind ~= "charter" then cardBack(o, from) return end
  local ci, c, h = to.c, company(to.c), DATA.harvesters[i]
  if not FLOATED[ci] then no(o, from, c.name .. " hasn't floated.") return end
  local sale = onSale(i)
  if sale ~= i then no(o, from, "Harvesters are bought in order: the " .. table.concat(DATA.harvesters[sale].faces, " / ") .. " comes first.") return end
  local n = #harvestersOf(c)
  if n >= DATA.phaseLimits[phaseNow()] then no(o, from, c.name .. " is at its limit of " .. DATA.phaseLimits[phaseNow()] .. ".") return end
  if roundIndex() == 1 then no(o, from, "Harvesters are bought in operating rounds.") return end
  if NOW ~= ci then no(o, from, "A company buys harvesters on its own turn" .. (NOW ~= nil and (": it is " .. company(NOW).name .. "'s.") or ".")) return end
  local token = getObjectFromGUID(c.token)
  if token == nil or not isFlipped(token) then no(o, from, c.name .. " buys harvesters after paying its dividend, or paying nothing.") return end
  local late = overLimit()[1]
  if late ~= nil then no(o, from, company(late.c).name .. " must discard down to its limit first.") return end
  local cash = counterValue(c.counter)
  if cash < h.price then
    if n > 0 then no(o, from, c.name .. " has only $" .. cash .. ".") else askForced(o, from, ci, i) end
    return
  end
  local warn = ""
  if i > phaseNow() then
    warn = " This starts phase " .. h.phase .. (h.rusts ~= nil and (", and the " .. h.rusts .. "s rust") or "") .. (h.closesPrivates and ", and privates stop paying" or "") .. "."
  end
  askCard({ kind = "harvester", o = o.getGUID(), from = from, ci = ci, i = i }, c.name .. " buys a harvester, $" .. h.price,
    c.name .. " has $" .. cash .. "." .. (#h.faces > 1 and " Choose its side; it can't be changed later." or "") .. warn, buyOptions(i, true))
end

-- ---------------------------------------------------------------- privates sold to companies
function privateIndex(name)
  for i, p in ipairs(DATA.privates) do if name:sub(1, #p.name + 1) == p.name .. "," then return i end end
  return nil
end

function handlePrivate(o, from)
  local to, i = cardPlace(o.getPosition()), privateIndex(o.getName())
  if from.kind == "supply" then from = nil end
  if i == nil or from == nil then
    letGo(o)
    return
  end
  if to ~= nil and to.kind == from.kind and to.c == from.c and to.s == from.s then cardBack(o, from) return end
  no(o, from, "A private stays with its owner. Use it from the panel of the company whose turn it is.")
end

-- ---------------------------------------------------------------- answers
function askCard(p, title, body, options)
  ask(p, title, body, options)
end

-- returns true if the question was one of these
function cardAnswer(p, op, o)
  local c = company(p.ci)
  if p.kind == "harvester" then
    local h = DATA.harvesters[p.i]
    if counterValue(c.counter) < h.price then return true end
    closeAsk()
    transfer(c.counter, "bank", h.price)
    finishBuy(o, p.ci, p.i, op.face)
  elseif p.kind == "forced" then
    closeAsk()
    if op.act == "goods" then
      sellAllGoods(p.ci)
      if counterValue(c.counter) >= DATA.harvesters[p.i].price then
        o.setPosition(charterPoint(c, 0, 0, 1.2))
        handleHarvester(o, p.from)
      else
        askForced(o, p.from, p.ci, p.i)
      end
    elseif op.act == "buy" then
      local h = DATA.harvesters[p.i]
      local need = h.price - counterValue(c.counter)
      transfer(DATA.seats[p.s].counter, c.counter, need)
      transfer(c.counter, "bank", h.price)
      say(playerName(DATA.seats[p.s].color) .. " pays $" .. need .. " toward it.")
      finishBuy(o, p.ci, p.i, op.face)
    else
      cardBack(o, p.from)
      failCompany(p.ci)
    end
  elseif p.kind == "discard" then
    closeAsk()
    destroyObject(o)
    say(c.name .. " discards a harvester.")
    Wait.time(refreshPanels, 0.3)
  else
    return false
  end
  return true
end

function cardCanceled(p, o)
  if p.kind == "harvester" or p.kind == "forced" or p.kind == "discard" then
    if o ~= nil then cardBack(o, p.from) end
    return true
  end
  return false
end

-- ---------------------------------------------------------------- a company fails
-- Its markers come off the board, goods and cash go to the bank, its shares are worthless, and it may be started
-- again. Roads and settlements stay. Its own pieces go back to where the game began.
function failCompany(ci)
  local c = company(ci)
  broadcastToAll(c.name .. " closes. Its markers come off the board, its harvesters and goods are discarded, its shares return to the IPO, and it may be started again.", { 1, 0.5, 0.4 })
  transfer(c.counter, "bank", counterValue(c.counter))
  for gi in ipairs(DATA.goods) do addGoods(ci, gi, -goodsOf(ci, gi)) end
  local key = stackOf(c.token)
  removeFromStack(c.token)
  if key ~= nil then tidy(key) end
  RANK[c.token], PAR[ci], FLOATED[ci], HOME[ci] = nil, nil, nil, nil
  local disc = parDiscAt(ci)
  if disc ~= nil then homeParDisc(disc) end
  for _, o in ipairs(getObjects()) do
    if o.type == "Card" and (isHarvester(o) or o.hasTag("private")) and onCharter(c, o.getPosition()) then destroyObject(o) end
    if o.type == "Deck" and isHarvester(o) and onCharter(c, o.getPosition()) then destroyObject(o) end
    if (o.type == "Card" or o.type == "Deck") and o.hasTag("cert") then
      local info = certInfo(o)
      if info ~= nil and info.c == ci then destroyObject(o) end
    end
  end
  for _, s in ipairs(START) do
    if s.key == "charter:" .. c.id or s.key == "price:" .. c.id or s.key == "revenue:" .. c.id or s.key:sub(1, #("marker:" .. c.id .. ":")) == "marker:" .. c.id .. ":" then
      local o = getObjectFromGUID(s.guid)
      if o ~= nil then
        o.setLock(s.lock)
        o.setRotation({ 0, s.ry, 0 })
        o.setPosition({ s.x, s.y, s.z })
      end
    elseif s.key == "deck:certs:" .. c.id then
      Wait.frames(function() spawnObjectJSON({ json = s.json, callback_function = function() end }) end, 2)
    end
  end
  if NOW == ci then NOW = nil end
  if OP ~= nil and OP.c == ci then
    OP = nil
    UI.setAttribute("op", "active", "false")
  end
  showTurn()
end

-- may this company end its operating turn? Returns why not, or nil.
function turnProblem(ci)
  local c = company(ci)
  if #harvestersOf(c) == 0 and onSale() ~= nil then
    local h = DATA.harvesters[onSale()]
    return c.name .. " must buy a harvester: drag the " .. table.concat(h.faces, " / ") .. " ($" .. h.price .. ") to its charter, or buy one from another company."
  end
  local excess = goodsTotal(ci) - storageNow()
  if excess > 0 then return c.name .. " may keep " .. storageNow() .. " goods and has " .. goodsTotal(ci) .. ": give up " .. excess .. " with the buttons in its panel. They go back to the market, unpaid." end
  for _, x in ipairs(overLimit()) do
    return company(x.c).name .. " is over its harvester limit: drag one off its charter." -- at once, whoever's turn it is
  end
  return nil
end

-- ---------------------------------------------------------------- privates' abilities
-- A private whose phases have come can be closed by its owner, in the turn of a company they are president of. Goods ones take effect through the panel's goods buttons; buildings are placed by hand.
function usablePrivates()
  local ph, list, owner = DATA.phaseNumbers[phaseNow()], {}, {}
  for _, o in ipairs(getObjects()) do -- one pass: the open panel asks this every second
    if o.type == "Card" and o.hasTag("private") then
      local i, p = privateIndex(o.getName()), o.getPosition()
      if i ~= nil then
        for s, seat in ipairs(DATA.seats) do if inSeat(seat)(p) then owner[i] = s end end
      end
    end
  end
  for i, p in ipairs(DATA.privates) do
    local mine = OP == nil or owner[i] == presidentSeat(OP.c)
    if owner[i] ~= nil and mine and p.from <= ph and ph <= p.upto then list[#list + 1] = { i = i, s = owner[i] } end
  end
  return list
end

-- may this ability be used now?
local function abilityOpen(p)
  if BUSY or OP.mode ~= nil then return false end
  if p.effect == "highway" then return roadsOpen() end
  if p.effect == "settlers" or p.effect == "migration" or p.effect == "explosion" then return not OP.built and not tradingOver() end
  return true
end

function refreshEffects()
  local list = usablePrivates()
  for k = 1, 8 do
    local x = list[k]
    if OP.mode ~= nil then x = k == 1 and x or nil end
    att("op_eff_" .. k, "active", (x ~= nil or (k == 1 and OP.mode ~= nil)) and "true" or "false")
    if OP.mode ~= nil and k == 1 then
      btn("op_eff_1", "Done (" .. DATA.privates[OP.mode.i].name .. ")", not BUSY)
    elseif x ~= nil then
      btn("op_eff_" .. k, DATA.privates[x.i].name .. " (" .. shortName(DATA.seats[x.s].color) .. ")", abilityOpen(DATA.privates[x.i]))
    end
  end
  local m = OP.mode
  txt("op_free", m == nil and robberNote() or m.k == "windfall" and "Windfall: take 1 good from the market's stock with the buttons above."
    or m.k == "importer" and ("Importer: take " .. m.left .. " more with the buttons above.")
    or ("Unexpected Demand: remove up to " .. m.left .. " more from the market's stock, then Done."))
end

-- the free roads may be laid until it harvests or pays, once it has its home
function roadsOpen()
  return not needsHome(OP.c) and not OP.paid and (OP.harvested or 0) == 0
end

-- one good, by the goods buttons, while a goods ability is being used
function abilityGood(gi)
  local m, c, g = OP.mode, company(OP.c), DATA.goods[gi]
  if m.k ~= "importer" and STOCK[gi] < 1 then return end
  if m.k == "importer" and outOfCubes(gi) then return end
  if m.k == "demand" then addStock(gi, -1)
  elseif m.k == "windfall" then addStock(gi, -1); addGoods(OP.c, gi, 1)
  else addGoods(OP.c, gi, 1) end
  m.left = m.left - 1
  say(c.name .. ": " .. DATA.privates[m.i].name .. (m.k == "demand" and ", removes 1 " or ", 1 ") .. g.name:lower() .. ".")
  if m.left <= 0 then OP.mode = nil end
  if m.k ~= "importer" then showStock() end
end

function useEffect(k)
  if OP.mode ~= nil then -- Done
    if k == 1 then OP.mode = nil; Wait.time(refreshPanels, 0.1) end
    return
  end
  local x = usablePrivates()[k]
  if x == nil then return end
  local p, c = DATA.privates[x.i], company(OP.c)
  if not abilityOpen(p) then return end
  local whose = " (" .. seatName(x.s) .. "'s, with their consent)"
  if p.effect == "windfall" or p.effect == "importer" or p.effect == "demand" then
    OP.mode = { k = p.effect, i = x.i, left = p.effect == "windfall" and 1 or p.effect == "importer" and 2 or 10 }
    say(c.name .. " uses " .. p.name .. whose .. ".")
  elseif p.effect == "highway" then -- beside the build, before or after it
    OP.undo = {}
    say(c.name .. " uses " .. p.name .. whose .. ": 2 free roads, beside its build (place the pieces).")
  else -- the build
    OP.built, OP.undo = true, {}
    HOME[OP.c] = true
    say(c.name .. " uses " .. p.name .. whose .. ": " .. (p.effect == "settlers" and "a free village" or p.effect == "migration" and "a free town" or "a free city") .. ", as its build this round (place the piece).")
  end
  closePrivate(x.i)
  Wait.time(refreshPanels, 0.3)
end

-- ---------------------------------------------------------------- picking up and dropping, from tts.lua
function cardLifted(o, container)
  if isHarvester(o) or o.hasTag("private") then
    local guid = o.getGUID()
    if HARV_FROM[guid] == nil then HARV_FROM[guid] = cardPlace((container or o).getPosition()) end
  end
end

-- Fix mode: a harvester or private goes where it is dropped, with no checks and no money. A harvester dropped on a
-- charter lines up there; on its supply pile, it rejoins the pile; anywhere else it stays, out of the game. A private
-- dropped in a player's area goes to its place there. The phase marker is moved by hand.
local function fixCard(o)
  local to = cardPlace(o.getPosition())
  if isHarvester(o) then
    if o.type ~= "Card" then letGo(o) return end
    local i = harvIndex(o.getName())
    if to ~= nil and to.kind == "charter" then placeHarvester(to.c, o, isFlipped(o)) return end
    if to ~= nil and to.kind == "supply" and i ~= nil then cardBack(o, { kind = "supply", i = i }) return end
    letGo(o)
    return
  end
  if to ~= nil and to.kind == "seat" then cardBack(o, to) return end
  letGo(o)
end

function cardDropped(o)
  local guid = o.getGUID()
  local from = HARV_FROM[guid]
  HARV_FROM[guid] = nil
  if from == nil then return end
  local p = o.getPosition()
  hold(o)
  o.setPosition({ p.x, p.y + 1.2, p.z })
  Wait.frames(function()
    local q = getObjectFromGUID(guid)
    if q == nil then return end
    if FIX then fixCard(q)
    elseif isHarvester(q) then handleHarvester(q, from) else handlePrivate(q, from) end
  end, 2)
end
