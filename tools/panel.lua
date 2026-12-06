-- The operating panel and the transfer panel. Included into tools/tts.lua by gen-tts.mjs.
-- Cards and counters are read where they lie, every time. Goods are never pieces: a company's are numbers
-- shown on its charter, and the market's stock is a number in each stock box.
OP = nil       -- { c = company index, sold = total sold for dividend, got = harvested this turn per good, undo = {} }
TR = nil       -- { a =, b =, n = goods per good, h = harvesters per phase, cash =, ok = {} }; positive: a gives b
BUSY = false   -- cards take a moment to move in a deal; ignore clicks until they have
GOODS = {}     -- company index -> { count per good }. A charter's goods are numbers, not loose cubes
STOCK = { 0, 0, 0, 0, 0 } -- the resource market's stock, per good
UI_LAST = {}

local function txt(id, s)
  s = tostring(s)
  if UI_LAST[id] == s then return end
  UI_LAST[id] = s
  UI.setValue(id, (s:gsub("&", "&amp;"):gsub("<", "&lt;"):gsub(">", "&gt;")))
end
local function att(id, k, v)
  v = tostring(v)
  if UI_LAST[id .. "." .. k] == v then return end
  UI_LAST[id .. "." .. k] = v
  UI.setAttribute(id, k, v)
end
local function btn(id, label, on)
  att(id, "text", label)
  att(id, "interactable", on and "true" or "false")
  att(id, "color", on and "#33506e" or "#2a2f36")
  att(id, "textColor", on and "#ffffff" or "#77808a")
end

-- ---------------------------------------------------------------- reading the table
local function company(i) return DATA.companies[i] end

-- a point on a charter: lx across, lz up, from its center, whichever way the charter is turned
function charterFrame(c)
  local o = getObjectFromGUID(c.charter)
  if o == nil then return nil end
  local p, a = o.getPosition(), math.rad(o.getRotation().y - 180)
  return { x = p.x, y = p.y, z = p.z, cos = math.cos(a), sin = math.sin(a) }
end

function onCharter(c, p)
  local f = charterFrame(c)
  if f == nil then return false end
  local dx, dz = p.x - f.x, p.z - f.z
  local lx, lz = dx * f.cos - dz * f.sin, dx * f.sin + dz * f.cos
  return math.abs(lx) <= DATA.charterW / 2 and math.abs(lz) <= DATA.charterD / 2
end

function charterPoint(c, lx, lz, up)
  local f = charterFrame(c)
  return { f.x + lx * f.cos + lz * f.sin, f.y + up, f.z - lx * f.sin + lz * f.cos }
end

-- The cubes are a limit (DATA.cubes of each good): what is not in the market stock or on a charter is in the supply.
-- With no cubes of a good left, none can be harvested or imported.
function supplyLeft(gi)
  local n = DATA.cubes - (STOCK[gi] or 0)
  for _, g in pairs(GOODS) do n = n - (g[gi] or 0) end
  return n
end
function outOfCubes(gi)
  if supplyLeft(gi) > 0 then return false end
  broadcastToAll("No " .. DATA.goods[gi].name:lower() .. " is left in the supply: the cubes have run out.", { 1, 0.75, 0.6 })
  return true
end

function goodsOf(i, gi)
  return GOODS[i] ~= nil and GOODS[i][gi] or 0
end

function addGoods(i, gi, n)
  if GOODS[i] == nil then GOODS[i] = { 0, 0, 0, 0, 0 } end
  GOODS[i][gi] = math.max(0, GOODS[i][gi] + n)
  showGoods(i)
end

function addStock(gi, n)
  STOCK[gi] = math.max(0, STOCK[gi] + n)
  showStock()
end

local function stepOf(g) return nearest(g.marker, g.steps) or 1 end

-- every card in an object: itself, or a deck's contents
function cardsIn(o)
  if o.type == "Card" then return { { name = o.getName() } } end
  local list = {}
  for _, e in ipairs(o.getObjects()) do list[#list + 1] = { name = (e.nickname ~= nil and e.nickname ~= "") and e.nickname or e.name or "", guid = e.guid } end
  return list
end

-- Reading every card on the table is slow, and one refresh asks dozens of questions about them. Inside
-- readingOnce they are read a single time. Only for code that asks and doesn't move anything.
local READ = nil
local function tableCards()
  if READ ~= nil then return READ end
  local list = {}
  for _, o in ipairs(getObjects()) do
    if o.type == "Card" or o.type == "Deck" then
      local p = o.getPosition()
      for _, k in ipairs(cardsIn(o)) do list[#list + 1] = { name = k.name, p = p } end
    end
  end
  return list
end

function readingOnce(fn)
  if READ ~= nil then return fn() end
  READ = tableCards()
  local ok, result = pcall(fn)
  READ = nil
  if not ok then error(result, 0) end
  return result
end

-- shares of company c (10% each) lying where test(position) is true, and whether the president is among them
function sharesWhere(c, test)
  local n, pres = 0, false
  local prefix = c.name .. " "
  for _, k in ipairs(tableCards()) do
    if k.name:sub(1, #prefix) == prefix and k.name:find("%", 1, true) and test(k.p) then
      if isPresident(k.name) then n, pres = n + 2, true else n = n + 1 end
    end
  end
  return n, pres
end

function inSeat(s) return function(p) return math.abs(p.x - s.x) <= s.w / 2 and math.abs(p.z - s.z) <= s.d / 2 end end

function presidentOf(c)
  for _, s in ipairs(DATA.seats) do
    local _, pres = sharesWhere(c, inSeat(s))
    if pres then return s.color end
  end
  return nil
end

function floated(c)
  return sharesWhere(c, function(p) return inSlot(p, c.ipo) end) <= 4
end

local function cellOf(c)
  local key = stackOf(c.token)
  return key ~= nil and DATA.cells[tonumber(key)] or nil
end

-- floated companies on the market, in the order they operate
function operatingOrder()
  return readingOnce(readOrder)
end

function readOrder()
  local list = {}
  for i, c in ipairs(DATA.companies) do
    local cell = cellOf(c)
    if cell ~= nil and not cell.bankrupt and floated(c) then
      local t = getObjectFromGUID(c.token)
      list[#list + 1] = { i = i, c = c, cell = cell, done = t ~= nil and isFlipped(t) }
    end
  end
  table.sort(list, function(a, b)
    if a.cell.value ~= b.cell.value then return a.cell.value > b.cell.value end
    if a.cell.col ~= b.cell.col then return a.cell.col > b.cell.col end
    if a.cell.row ~= b.cell.row then return a.cell.row < b.cell.row end
    return (RANK[a.c.token] or 0) < (RANK[b.c.token] or 0)
  end)
  return list
end

function nextToOperate()
  for _, e in ipairs(operatingOrder()) do
    if not e.done then return e.i end
  end
  return nil
end

function harvestersOf(c)
  local list = {}
  for _, o in ipairs(getObjects()) do
    if (o.type == "Card" or o.type == "Deck") and not HELD[o.getGUID()] and onCharter(c, o.getPosition()) then
      for _, k in ipairs(cardsIn(o)) do
        local ph = k.name:match("^(%d): ")
        if ph ~= nil then list[#list + 1] = { phase = tonumber(ph), obj = o, guid = k.guid } end
      end
    end
  end
  return list
end

local function countPhase(list, phase)
  local n = 0
  for _, h in ipairs(list) do if h.phase == phase then n = n + 1 end end
  return n
end

function phaseNow() return nearest(DATA.phaseMarker, DATA.phaseSpots) or 1 end

-- ---------------------------------------------------------------- moving goods
-- a list of { g = good index, from =, to = }, places being "stock", "supply" or a company index
function moveGoods(moves)
  local function change(place, gi, n)
    if place == "stock" then addStock(gi, n) elseif place ~= "supply" then addGoods(place, gi, n) end
  end
  for _, m in ipairs(moves) do
    change(m.from, m.g, -1)
    change(m.to, m.g, 1)
  end
end

local function busy()
  BUSY = true
  Wait.time(function() BUSY = false; refreshPanels() end, 0.45)
end

local function say(s, color) printToAll(s, color or { 0.85, 0.92, 1 }) end

-- carry out an action and remember how to take it back
-- A new company's first build is its home: a village, an open slot, or (from green) an upgrade. Nothing else may come
-- first, and while it can pay for a village its turn can't go on without one.
HOME = {}
HOME_RULE = true
function needsHome(i) return HOME_RULE and not HOME[i] end

-- what buying the rest of a recipe would cost the company: from the market while it has them, then imported. With
-- `x`, after x.n more of good x.g (and the market that many fewer), or after a deal that brings x.goods of each.
function recipeCost(i, recipe, x)
  local n = 0
  for gi, g in ipairs(DATA.goods) do
    local more = x ~= nil and (x.goods ~= nil and x.goods[gi] or x.g == gi and x.n) or 0
    local short = math.max(0, (recipe[g.id] or 0) - goodsOf(i, gi) - more)
    local there = math.min(short, math.max(0, STOCK[gi] - (x ~= nil and x.g == gi and x.fromStock and more or 0)))
    n = n + there * DATA.pay[stepOf(g)] + (short - there) * DATA.import
  end
  return n
end

-- what a village would still cost the company
function villageCost(i, x) return recipeCost(i, DATA.recipes.village, x) end

-- a recipe in words, in market order: "brick, bread, 2 iron"
function recipeText(recipe)
  local out = {}
  for _, g in ipairs(DATA.goods) do
    local n = recipe[g.id] or 0
    if n > 0 then out[#out + 1] = (n > 1 and (n .. " ") or "") .. g.name:lower() end
  end
  return table.concat(out, ", ")
end

-- A company that can still pay for its home may do nothing that would leave it unable to. True if this is such a thing:
-- the treasury changing by `cash`, and the goods by x.
function strandsHome(i, cash, x)
  if not mustBuildHome(i) then return false end
  return counterValue(company(i).counter) + cash < villageCost(i, x)
end

function mustBuildHome(i) return needsHome(i) and counterValue(company(i).counter) >= villageCost(i) end

local function act(what, moves, cash, got, sold, built, paid)
  local c = company(OP.c)
  moveGoods(moves)
  addMoney(c.counter, cash)
  for _, x in ipairs(paid or {}) do addMoney(x.counter, x.n) end
  if got ~= nil then OP.got[got.g] = OP.got[got.g] + got.n end
  if got ~= nil and got.n > 0 then OP.harvested = (OP.harvested or 0) + 1 end
  local home = false
  if built then
    OP.built = true
    if built ~= "road" and not HOME[OP.c] then HOME[OP.c], home = true, true end
  end
  OP.sold = OP.sold + (sold or 0)
  table.insert(OP.undo, { what = what, moves = moves, cash = cash, got = got, sold = sold or 0, built = built, home = home, paid = paid })
  clearUndo()
  say(c.name .. ": " .. what)
end

local function undo()
  local u = table.remove(OP.undo)
  if u == nil then return end
  if u.step ~= nil then -- a Done button: the step opens again
    OP[u.step] = nil
    say(company(OP.c).name .. ": took back: " .. u.what)
    refreshPanels()
    return
  end
  local back = {}
  for _, m in ipairs(u.moves) do
    local there = m.to == "supply" and 1 or m.to == "stock" and STOCK[m.g] or m.to ~= "stock" and m.to ~= "supply" and goodsOf(m.to, m.g) or 0
    if there == 0 then
      say("Can't undo: the " .. DATA.goods[m.g].name .. " is no longer there.", { 1, 0.7, 0.6 })
      table.insert(OP.undo, u)
      return
    end
    back[#back + 1] = { g = m.g, from = m.to, to = m.from }
  end
  moveGoods(back)
  addMoney(company(OP.c).counter, -u.cash)
  for _, x in ipairs(u.paid or {}) do addMoney(x.counter, -x.n) end
  if u.got ~= nil then OP.got[u.got.g] = OP.got[u.got.g] - u.got.n end
  if u.got ~= nil and u.got.n > 0 then OP.harvested = OP.harvested - 1 end
  if u.built then OP.built = false end
  if u.home then HOME[OP.c] = nil end
  OP.sold = OP.sold - u.sold
  say(company(OP.c).name .. ": took back: " .. u.what)
  refreshPanels()
end

-- ---------------------------------------------------------------- dividends
function cellAtRC(row, col)
  for i, c in ipairs(DATA.cells) do
    if c.row == row and c.col == col then return i end
  end
  return nil
end

-- what is actually paid out of a sale: $1 a share for every $10. The company keeps the rest, and the rest doesn't move the price
function paidOut(total) return 10 * math.floor(total / 10) end

function marketSteps(total, price)
  if total <= 0 then return -1 end
  if total >= 2 * price then return 2 end
  if total >= price then return 1 end
  return 0
end

-- where a token ends up: right, or up at the right edge; left, or down at the left edge
-- A step into a price the company may not enter isn't taken, nor any after it. Without a company, nothing is capped.
function marketMove(cellIndex, steps, ci)
  local at, cap = cellIndex, ci and priceCap(ci)
  for _ = 1, math.abs(steps) do
    local c = DATA.cells[at]
    if steps > 0 then
      local to = cellAtRC(c.row, c.col + 1) or cellAtRC(c.row - 1, c.col) or at
      if cap and DATA.cells[to].value >= cap.from then break end
      at = to
    else at = cellAtRC(c.row, c.col - 1) or cellAtRC(c.row + 1, c.col) or at end
  end
  return at
end

-- who gets what: { per =, seats = { {color, counter, shares, pay} }, pool = shares, company = amount }
function dividendSplit(c, total)
  local d = { per = math.floor(total / 10), seats = {}, pool = 0, company = 0 }
  for _, s in ipairs(DATA.seats) do
    local n = sharesWhere(c, inSeat(s))
    if n > 0 then d.seats[#d.seats + 1] = { color = s.color, counter = s.counter, shares = n, pay = n * d.per } end
  end
  d.pool = sharesWhere(c, function(p) return inSlot(p, c.pool) end)
  d.company = d.pool * d.per + (total - 10 * d.per)
  return d
end

-- The revenue token goes to the space of the dividend per share (0 if withheld), stacked on any already there.
-- A dividend over 50 waits on 50.
function placeRevenue(ci, per)
  local t = getObjectFromGUID(DATA.revenueTokens[ci])
  local spot = DATA.revenueSpots[math.min(per, 50) + 1]
  if t == nil or spot == nil then return end
  local under = 0
  for i, g in ipairs(DATA.revenueTokens) do
    local o = i ~= ci and getObjectFromGUID(g) or nil
    if o ~= nil then
      local p = o.getPosition()
      if math.abs(p.x - spot.x) < 0.3 and math.abs(p.z - spot.z) < 0.3 then under = under + 1 end
    end
  end
  setFace(t, false)
  t.setPositionSmooth({ spot.x, DATA.tokenY + under * DATA.tokenH, spot.z }, false, true)
end

-- What the harvest sold for is paid out in full, or withheld in full: all of it goes to the treasury, and nothing is paid.
local function payDividend(withhold)
  local c, sold = company(OP.c), OP.sold
  local total = withhold and 0 or sold
  local key = stackOf(c.token)
  if key == nil then say(c.name .. " has no share price token on the market.", { 1, 0.7, 0.6 }) return end
  local from = tonumber(key)
  local to = marketMove(from, marketSteps(paidOut(total), DATA.cells[from].value), OP.c)
  local d, parts = dividendSplit(c, total), {}
  for _, s in ipairs(d.seats) do
    addMoney(s.counter, s.pay)
    parts[#parts + 1] = playerName(s.color) .. " $" .. s.pay .. " (" .. s.shares .. ")"
  end
  addMoney(c.counter, d.company + sold - total)
  if d.company > 0 then parts[#parts + 1] = "company $" .. d.company end
  local t = getObjectFromGUID(c.token)
  setFace(t, true)
  removeFromStack(c.token)
  local k = tostring(to)
  STACKS[k] = STACKS[k] or {}
  table.insert(STACKS[k], 1, c.token)
  if to ~= from then RANK[c.token] = newRank() end
  tidy(k)
  if to ~= from then tidy(key) end
  local a, b = DATA.cells[from], DATA.cells[to]
  say(c.name .. (total > 0 and (" pays $" .. paidOut(total) .. (total > paidOut(total) and (" and keeps $" .. (total - paidOut(total))) or "") .. ", $" .. d.per .. " a share: " .. table.concat(parts, ", ")) or sold > 0 and (" withholds $" .. sold) or " pays nothing")
    .. ". Share price " .. (b.bankrupt and "enters B: the company CLOSES" or to == from and ("stays $" .. a.value) or ("$" .. a.value .. " to $" .. b.value)) .. ".",
    { 1, 0.95, 0.7 })
  if marketMove(from, marketSteps(paidOut(total), a.value)) ~= to then say(c.name .. " is held by its price cap: it needs " .. capNeeds(priceCap(OP.c)) .. ".", { 1, 0.95, 0.7 }) end
  if b.bankrupt then
    failCompany(OP.c)
    return
  end
  placeRevenue(OP.c, d.per)
  OP.sold, OP.got, OP.undo, OP.paid = 0, { 0, 0, 0, 0, 0 }, {}, true
  refreshPanels()
end

-- ---------------------------------------------------------------- the operating panel
OPS = {} -- what each company has done this turn, so closing the panel and opening it again loses nothing

-- A company's turn goes in order: trade and deals, build, harvest, sell for the dividend, harvesters. Once it has
-- harvested the first steps are over, or it could sell its harvest to the treasury and call it trading.
TRADE_FIRST = true -- nor once it has built
function tradingOver()
  return OP.paid or OP.tradeDone or (OP.harvested or 0) > 0 or (TRADE_FIRST and OP.built == true)
end

-- Which step of its turn the company is on, 1 to 6: trade, build, harvest, sell, pay, harvesters. A step ends when the
-- company does something of a later one, or with the panel's Done button.
function opStep()
  if OP.paid then return 6 end
  if OP.sellDone then return 5 end
  if OP.harvestDone or OP.sold > 0 then return 4 end
  if (OP.harvested or 0) > 0 or OP.built or OP.buildDone then return 3 end
  if OP.tradeDone then return 2 end
  return 1
end

-- Only the company whose turn it is can act; any other company's panel is a view. nil, or why not.
function opLocked()
  if OP == nil then return "No company." end
  if NOW ~= nil and OP.c ~= NOW then return "View only: it is " .. company(NOW).name .. "'s turn." end
  return nil
end

-- What a deal may contain now: goods and cash before harvesting; then the new harvest, sold for the dividend; then,
-- after the dividend, a harvester for the company operating.
function dealMode()
  if OP.paid then return "harvester" end
  return tradingOver() and "dividend" or "trade"
end

function storageNow() return DATA.phaseStorage[phaseNow()] end

function goodsTotal(i)
  local n = 0
  for gi in ipairs(DATA.goods) do n = n + goodsOf(i, gi) end
  return n
end

function openOperate(i)
  OP = OPS[i] or { c = i, sold = 0, got = { 0, 0, 0, 0, 0 }, undo = {}, paid = false, harvested = 0 }
  OPS[i] = OP
  local token = getObjectFromGUID(company(i).token)
  if roundIndex() ~= 1 and stackOf(company(i).token) ~= nil and token ~= nil and isFlipped(token) then OP.paid = true end
  TR = nil
  UI.setAttribute("op", "active", "true")
  UI.setAttribute("tr", "active", "false")
  refreshPanels()
end

local function missing(recipe)
  local out = {}
  for gi, g in ipairs(DATA.goods) do
    local short = (recipe[g.id] or 0) - goodsOf(OP.c, gi)
    if short > 0 then out[#out + 1] = (short > 1 and (short .. " ") or "") .. g.name:lower() end
  end
  return out
end

function refreshOperate()
  local c = company(OP.c)
  local cash, names = counterValue(c.counter), {}
  local order = operatingOrder()
  for _, e in ipairs(order) do
    names[#names + 1] = (e.i == OP.c and "[" or "") .. e.c.id .. " $" .. e.cell.value .. (e.done and " done" or "") .. (e.i == OP.c and "]" or "")
  end
  local nextI = nextToOperate()
  local cell = cellOf(c)
  local hs = {}
  for _, h in ipairs(harvestersOf(c)) do hs[#hs + 1] = h.phase end
  table.sort(hs)
  local lock = opLocked()
  txt("op_title", c.name .. "   $" .. cash)
  att("op_head", "color", c.color or "#33506e")
  att("op_title", "color", c.ink or "#ffffff")
  txt("op_sub", "President: " .. (presidentOf(c) ~= nil and playerName(presidentOf(c)) or "no one") .. ".   Harvesters: " .. (#hs > 0 and table.concat(hs, ", ") or "none") .. ", limit " .. DATA.phaseLimits[phaseNow()] .. ".   Goods: " .. goodsTotal(OP.c) .. ", may keep " .. storageNow() .. ".")
  -- the operating order as chips: done, operating, next, later
  local now, after = NOW or nextI, nil
  for k = 1, #DATA.companies do
    local e = order[k]
    att("op_ord_" .. k, "active", e ~= nil and "true" or "false")
    if e ~= nil then
      local on, done = e.i == now, e.done and e.i ~= now
      if not on and not done and after == nil then after = e.i end
      local next = after == e.i and not on
      att("op_ord_" .. k, "text", e.c.id .. " $" .. e.cell.value .. (done and " done" or on and " now" or next and " next" or ""))
      local bg = on and "#c9a227" or done and "#24402e" or next and "#33506e" or "#1a222b"
      att("op_ord_" .. k, "color", bg)
      att("op_ord_" .. k, "colors", bg .. "|" .. bg .. "|" .. bg .. "|" .. bg)
      att("op_ord_" .. k, "textColor", on and "#12171d" or done and "#a9e0b8" or next and "#ffffff" or "#8fa3b8")
    end
  end
  -- the steps of the turn
  local step = opStep()
  for k = 1, 7 do
    local cur, done = k == step, k < step
    local bg = cur and "#c9a227" or done and "#24402e" or "#1a222b"
    att("op_step_" .. k, "text", ({ "1 Trade", "2 Build", "3 Harvest", "4 Sell", "5 Pay", "6 Harvesters", "End" })[k])
    att("op_step_" .. k, "color", bg)
    att("op_step_" .. k, "colors", bg .. "|" .. bg .. "|" .. bg .. "|" .. bg)
    att("op_step_" .. k, "textColor", cur and "#12171d" or done and "#a9e0b8" or "#8fa3b8")
  end
  -- the current step's box framed in gold: the table for trading, harvesting and selling; the builds; paying
  att("op_box_table", "outline", (step == 1 or step == 3 or step == 4) and "#c9a227" or "#33414f")
  att("op_box_build", "outline", step == 2 and "#c9a227" or "#33414f")
  att("op_box_pay", "outline", step == 5 and "#c9a227" or "#33414f")
  for k, name in ipairs({ "1. Trade with the market", "2. Build one (pays the goods; place the piece yourself)", "3. Harvest", "4. Sell harvest" }) do
    txt("op_lbl_" .. k, name)
    att("op_lbl_" .. k, "color", k == step and "#ffe08a" or "#8fa3b8")
  end
  local proceeds = OP.sold > 0 and ("$" .. OP.sold) or "nothing yet"
  local guide = ({
    "Now: trade. Buy or sell goods at the market, or Deal with another company. Building or harvesting ends trading. Next: Build.",
    "Now: build one thing, or skip. A build pays its goods; then place the piece on the island yourself. Next: Harvest.",
    "Now: harvest. Click Harvest +1 for each good your harvesters take, bonus goods included. Next: Sell.",
    "Now: sell the new harvest. Sell 1 adds its price to the dividend, or sell to another company with Deal. Proceeds: " .. proceeds .. ". Next: Pay.",
    "Now: pay the proceeds to the shareholders, or withhold them in the treasury. Next: Harvesters.",
    "Now: buy harvesters if you want: drag one from the bank onto the charter, or Deal for one. Then End turn.",
  })[step]
  if mustBuildHome(OP.c) and not OP.paid then guide = "Now: build the home: a village on the coast ($" .. villageCost(OP.c) .. " from here) or a marker in an open slot. Nothing else comes first." end
  txt("op_now", lock or guide)
  att("op_now", "color", lock and "#ffb37a" or "#ffe08a")
  local skip = ({ "Done trading ›", OP.built and "Done building ›" or "Skip building ›", "Done harvesting ›", "Done selling ›", nil, nil })[step]
  btn("op_skip", skip or (step == 5 and "Pay or withhold" or "End turn ›"), skip ~= nil and not BUSY and not (step == 2 and mustBuildHome(OP.c)) or step == 6 and not BUSY)
  btn("op_end", "End turn", OP.paid and not BUSY)
  local over, excess = tradingOver(), goodsTotal(OP.c) - storageNow()
  for gi, g in ipairs(DATA.goods) do
    local i = stepOf(g)
    local stock, have = STOCK[gi], goodsOf(OP.c, gi)
    local price = stock > 0 and DATA.pay[i] or DATA.import
    txt("op_s" .. gi, stock)
    txt("op_h" .. gi, have .. (OP.got[gi] > 0 and ("  (+" .. OP.got[gi] .. ")") or ""))
    btn("op_buy_" .. gi, (stock > 0 and "Buy $" or "Import $") .. price, cash >= price and not over and not BUSY and not strandsHome(OP.c, -price, { g = gi, n = 1, fromStock = stock > 0 }))
    if OP.paid and excess > 0 then btn("op_sell_" .. gi, "Give up 1", have > 0 and not BUSY)
    else btn("op_sell_" .. gi, "Sell $" .. g.steps[i].price, have > 0 and not over and not BUSY and not strandsHome(OP.c, g.steps[i].price, { g = gi, n = -1, fromStock = true })) end
    local m = OP.mode
    if m ~= nil then btn("op_harv_" .. gi, m.k == "demand" and "Remove 1" or m.k == "windfall" and "From stock" or "Take 1", not BUSY and (m.k == "importer" or stock > 0))
    else btn("op_harv_" .. gi, "Harvest +1", not OP.paid and not BUSY) end
    btn("op_div_" .. gi, "Sell 1 $" .. g.steps[i].price, have > 0 and OP.got[gi] > 0 and not OP.paid and not BUSY)
  end
  local ph = DATA.phaseNumbers[phaseNow()]
  for _, k in ipairs({ "road", "village", "town", "city" }) do
    local short = missing(DATA.recipes[k])
    local early = (k == "town" and DATA.harvesters[phaseNow()].color == "yellow") or (k == "city" and ph < 5)
    btn("op_build_" .. k, k == "road" and "Roads (1 or 2)" or k:sub(1, 1):upper() .. k:sub(2), #short == 0 and not early and not over and not OP.built and not (k == "road" and needsHome(OP.c)) and not BUSY)
    -- the recipe as the charter's chips, bright where the company has the good and faded where it must buy it;
    -- under them, what the rest costs, or why it can't be built
    local n, had = 0, {}
    for gi, g in ipairs(DATA.goods) do
      for _ = 1, DATA.recipes[k][g.id] or 0 do
        n = n + 1
        had[gi] = (had[gi] or 0) + 1
        local id = "op_cost_" .. k .. "_" .. n
        att(id, "active", "true")
        att(id, "image", "good-" .. g.id)
        att(id, "color", had[gi] <= goodsOf(OP.c, gi) and "#FFFFFF" or "#FFFFFF4D")
      end
    end
    for m = n + 1, 5 do att("op_cost_" .. k .. "_" .. m, "active", "false") end
    local need = #short > 0 and ("buy: $" .. recipeCost(OP.c, DATA.recipes[k])) or "ready"
    txt("op_need_" .. k, OP.built and "built this turn" or (k == "road" and needsHome(OP.c)) and "its home comes first" or early and (k == "town" and "from green" or "from phase 5") or need)
    att("op_need_" .. k, "color", (#short > 0 and recipeCost(OP.c, DATA.recipes[k]) > cash) and "#ffb37a" or "#8fa3b8")
  end
  for _, k in ipairs({ "village", "town", "city" }) do
    btn("op_slot_" .. k, OP.slotWait == k and ("Placing... (click: cancel)") or ("Slot in " .. k .. " $" .. DATA.slotFee[k]), cash >= DATA.slotFee[k] and not over and not OP.built and not BUSY)
  end
  local d = dividendSplit(c, OP.sold)
  local lines = {}
  for _, s in ipairs(d.seats) do lines[#lines + 1] = shortName(s.color) .. " " .. s.shares .. " sh $" .. s.pay end
  if d.company > 0 then lines[#lines + 1] = "company $" .. d.company end
  local move, held = "no share price token on the market", nil
  if cell ~= nil then
    local from = tonumber((stackOf(c.token)))
    local b = DATA.cells[marketMove(from, marketSteps(paidOut(OP.sold), cell.value), OP.c)]
    move = b.bankrupt and "B: CLOSES" or b == cell and ("stays $" .. cell.value) or ("$" .. cell.value .. " to $" .. b.value)
    if marketMove(from, marketSteps(paidOut(OP.sold), cell.value)) ~= marketMove(from, marketSteps(paidOut(OP.sold), cell.value), OP.c) then move = move .. " (capped: it needs " .. capNeeds(priceCap(OP.c)) .. ")" end
    if OP.sold > 0 then
      local w = DATA.cells[marketMove(from, marketSteps(0, cell.value))]
      held = w.bankrupt and "B: CLOSES" or "$" .. w.value
    end
  end
  btn("op_transfer", OP.paid and "Buy from company" or over and "Sell to company" or "Deal with company", not BUSY)
  txt("op_div", OP.paid and ("The dividend is done. Buy harvesters, then end the turn." .. (excess > 0 and ("\nToo many goods: give up " .. excess .. ". They go back to the market, unpaid.") or ""))
    or ("Sold: $" .. OP.sold .. ". Paid in full, $" .. d.per .. " a share: " .. table.concat(lines, ", ") .. "\nShare price: " .. move .. (held and (" if paid, " .. held .. " if withheld") or "")))
  btn("op_hold", OP.sold > 0 and ("Withhold $" .. OP.sold) or "Withhold", OP.sold > 0 and cell ~= nil and not OP.paid and not BUSY)
  btn("op_pay", OP.sold > 0 and ("Pay $" .. paidOut(OP.sold) .. (OP.sold > paidOut(OP.sold) and (", keep $" .. (OP.sold - paidOut(OP.sold))) or "")) or "Pay nothing", cell ~= nil and not OP.paid and not BUSY)
  refreshEffects()
  btn("op_undo", #OP.undo > 0 and ("Undo: " .. OP.undo[#OP.undo].what) or "Undo", #OP.undo > 0 and not BUSY)
  if lock then
    local ids = { "op_transfer", "op_hold", "op_pay", "op_undo", "op_skip", "op_end" }
    for gi in ipairs(DATA.goods) do for _, k in ipairs({ "buy", "sell", "harv", "div" }) do ids[#ids + 1] = "op_" .. k .. "_" .. gi end end
    for _, k in ipairs({ "road", "village", "town", "city" }) do ids[#ids + 1] = "op_build_" .. k end
    for _, k in ipairs({ "village", "town", "city" }) do ids[#ids + 1] = "op_slot_" .. k end
    for k = 1, 8 do ids[#ids + 1] = "op_eff_" .. k end
    for _, id in ipairs(ids) do btn(id, UI_LAST[id .. ".text"] or "-", false) end
  end
end

function opClick(player, value, id)
  if OP == nil then return end
  if id == "op_close" then UI.setAttribute("op", "active", "false"); OP = nil; return end
  if BUSY then return end
  local c, cash = company(OP.c), counterValue(company(OP.c).counter)
  local kind, arg = id:match("^op_(%a+)_?(%w*)$")
  local gi = tonumber(arg)
  local g = gi ~= nil and DATA.goods[gi] or nil
  local lock = opLocked()
  if lock ~= nil then say(lock, { 1, 0.8, 0.5 }) refreshPanels() return end
  if kind == "end" then tbClick() return end
  if kind == "skip" then
    local step = opStep()
    if step == 6 then tbClick() return end
    local flag = ({ "tradeDone", "buildDone", "harvestDone", "sellDone" })[step]
    if flag == nil or (step == 2 and mustBuildHome(OP.c)) then return end
    local what = ({ "done trading", OP.built and "done building" or "no building", "done harvesting", "done selling" })[step]
    OP[flag] = true
    table.insert(OP.undo, { what = what, step = flag, moves = {}, cash = 0, sold = 0 })
    say(c.name .. ": " .. what .. ".")
    refreshPanels()
    return
  end
  if kind == "undo" then undo() return end
  if kind == "pay" or kind == "hold" then
    if OP.paid or (kind == "hold" and OP.sold == 0) then return end
    if mustBuildHome(OP.c) then
      say(c.name .. " must build its home first: a village on the edge, or a marker in an open slot.", { 1, 0.7, 0.6 })
      return
    end
    payDividend(kind == "hold")
    return
  end
  if kind == "transfer" then
    openTransfer()
    return
  end
  local over = tradingOver()
  if over and (kind == "buy" or kind == "build" or kind == "slot") then return end
  if OP.built and (kind == "build" or kind == "slot") then return end
  if kind == "build" and arg == "road" and needsHome(OP.c) then return end
  if kind == "harv" and OP.mode == nil and not OP.paid and mustBuildHome(OP.c) then
    say(c.name .. " must build its home first: a village on the edge, or a marker in an open slot.", { 1, 0.7, 0.6 })
    return
  end
  if OP.paid and ((kind == "harv" and OP.mode == nil) or kind == "div") then return end
  if kind == "sell" and over then -- after the dividend, only what it may not keep, and for nothing
    if OP.paid and goodsTotal(OP.c) > storageNow() and goodsOf(OP.c, gi) > 0 then
      act("gives up 1 " .. g.name:lower() .. " to the market", { { g = gi, from = OP.c, to = "stock" } }, 0)
    end
    refreshPanels()
    return
  end
  if kind == "buy" then
    local fromStock = STOCK[gi] > 0
    local price = fromStock and DATA.pay[stepOf(g)] or DATA.import
    if strandsHome(OP.c, -price, { g = gi, n = 1, fromStock = fromStock }) then
      say(c.name .. " couldn't pay for its home after that.", { 1, 0.7, 0.6 })
    elseif not fromStock and outOfCubes(gi) then
      return
    elseif cash >= price then
      act((fromStock and "buys 1 " or "imports 1 ") .. g.name:lower() .. " for $" .. price, { { g = gi, from = fromStock and "stock" or "supply", to = OP.c } }, -price)
    end
  elseif kind == "sell" then
    local price = g.steps[stepOf(g)].price
    if strandsHome(OP.c, price, { g = gi, n = -1, fromStock = true }) then
      say(c.name .. " couldn't pay for its home after that.", { 1, 0.7, 0.6 })
    elseif goodsOf(OP.c, gi) > 0 then act("sells 1 " .. g.name:lower() .. " for $" .. price, { { g = gi, from = OP.c, to = "stock" } }, price) end
  elseif kind == "eff" then
    useEffect(gi)
  elseif kind == "harv" and OP.mode ~= nil then
    abilityGood(gi) -- a private's goods aren't harvested, so they can't be sold for the dividend
  elseif kind == "harv" then
    if outOfCubes(gi) then return end
    act("harvests 1 " .. g.name:lower(), { { g = gi, from = "supply", to = OP.c } }, 0, { g = gi, n = 1 })
  elseif kind == "div" then
    local price = g.steps[stepOf(g)].price
    if OP.got[gi] > 0 and goodsOf(OP.c, gi) > 0 then
      act("sells 1 " .. g.name:lower() .. " of its harvest, $" .. price, { { g = gi, from = OP.c, to = "stock" } }, 0, { g = gi, n = -1 }, price)
    end
  elseif kind == "build" then
    local recipe, moves = DATA.recipes[arg], {}
    if #missing(recipe) > 0 then return end
    for i, good in ipairs(DATA.goods) do
      for _ = 1, recipe[good.id] or 0 do moves[#moves + 1] = { g = i, from = OP.c, to = "supply" } end
    end
    act("pays for a " .. arg .. " (place the piece)", moves, 0, nil, nil, arg)
  elseif kind == "slot" then
    local fee = DATA.slotFee[arg]
    if cash < fee then return end
    if arg == "village" then
      act("buys a slot in a village for $" .. fee .. " (place the marker)", {}, -fee, nil, nil, "slot")
    elseif OP.slotWait == arg then
      OP.slotWait = nil -- clicked again: not after all
      say(c.name .. " doesn't buy the slot after all.")
    else
      OP.slotWait = arg
      say(c.name .. ": put its marker on the " .. arg .. ". The $" .. fee .. " is paid then, to the companies already there.")
    end
  end
  refreshPanels()
end

-- ---------------------------------------------------------------- a slot's fee goes to the companies already there
-- A town's or city's slot is paid when the company's marker is put on it: then the mod sees whose markers are there.
function slotMarkerPlaced(m)
  if OP == nil or OP.slotWait == nil or BUSY then return end
  local c = company(OP.c)
  if m.getName():sub(1, #c.name) ~= c.name then return end
  local site, level = siteUnder(m.getPosition())
  if site == nil then return end
  local want = OP.slotWait
  local name = ({ [0] = "village", [1] = "town", [2] = "city" })[level]
  if name ~= want then say("That marker is on a " .. name .. "; the slot was bought in a " .. want .. ".", { 1, 0.7, 0.6 }) return end
  local there, fee = companiesOn(site, OP.c), DATA.slotFee[want]
  if counterValue(c.counter) < fee then say(c.name .. " can't pay the $" .. fee .. ".", { 1, 0.7, 0.6 }) return end
  local paid, names = {}, {}
  for _, k in ipairs(there) do
    paid[#paid + 1] = { counter = company(k).counter, n = math.floor(fee / #there) }
    names[#names + 1] = company(k).name
  end
  OP.slotWait = nil
  act("buys a slot in a " .. want .. " for $" .. fee .. (#names > 0 and (", paid to " .. table.concat(names, " and ")) or ", to the bank"), {}, -fee, nil, nil, "slot", paid)
  refreshPanels()
end

-- ---------------------------------------------------------------- the transfer panel
function openTransfer()
  TR = { a = OP.c, b = nil, n = { 0, 0, 0, 0, 0 }, h = {}, cash = 0, ok = {} }
  for i = 1, #DATA.phaseNumbers do TR.h[i] = 0 end
  UI.setAttribute("tr", "active", "true")
  refreshPanels()
end

local function closeTransfer()
  TR = nil
  UI.setAttribute("tr", "active", "false")
end

-- the companies a deal can be made with: floated, not the one operating, and with a home (or nobody is there yet)
function dealPartners()
  local list = {}
  for i, c in ipairs(DATA.companies) do
    if i ~= TR.a and floated(c) and cellOf(c) ~= nil and not needsHome(i) then list[#list + 1] = i end
  end
  return list
end

function trPick(player, value, id)
  if TR == nil then return end
  TR.b = dealPartners()[tonumber(id:match("^tr_pick_(%d)$"))]
  TR.n, TR.cash, TR.ok = { 0, 0, 0, 0, 0 }, 0, {}
  for i = 1, #DATA.phaseNumbers do TR.h[i] = 0 end
  refreshPanels()
end

-- what each side can give of row kind/index
local function bounds(kind, i)
  local a, b = company(TR.a), company(TR.b)
  -- goods change hands before harvesting; harvesters after the dividend, and only to the company operating
  local mode = dealMode()
  if kind == "g" and mode == "harvester" then return 0, 0 end
  if kind == "h" and mode ~= "harvester" then return 0, 0 end
  if kind == "g" and mode == "dividend" then return math.min(OP.got[i], goodsOf(TR.a, i)), 0 end
  if kind ~= "g" and kind ~= "h" and mode == "dividend" then return 0, counterValue(b.counter) end
  if kind == "g" then return goodsOf(TR.a, i), goodsOf(TR.b, i) end
  if kind == "h" then return 0, countPhase(harvestersOf(b), DATA.phaseNumbers[i]) end
  return counterValue(a.counter), counterValue(b.counter)
end

-- nil if the deal may be made, otherwise why not
function dealProblem()
  if TR.b == nil then return #dealPartners() > 0 and "Choose a company." or "No other company has floated and built its home." end
  local gives, takes = false, false
  for i, n in ipairs(TR.n) do
    local x, y = bounds("g", i)
    if n > x or -n > y then return "A company no longer has the goods." end
    gives, takes = gives or n > 0, takes or n < 0
  end
  local netH = 0
  for i, n in ipairs(TR.h) do
    local x, y = bounds("h", i)
    if n > x or -n > y then return "A company no longer has the harvester." end
    gives, takes, netH = gives or n > 0, takes or n < 0, netH + n
  end
  local x, y = bounds("cash")
  if TR.cash > x or -TR.cash > y then return "A company no longer has the cash." end
  if not gives and not takes then return TR.cash ~= 0 and "Cash can't be given for nothing." or "Nothing to transfer yet." end
  if gives and not takes and TR.cash > -1 then return company(TR.b).name .. " must pay at least $1." end
  if takes and not gives and TR.cash < 1 then return company(TR.a).name .. " must pay at least $1." end
  local got = {}
  for i, n in ipairs(TR.n) do got[i] = -n end
  if dealMode() ~= "dividend" and strandsHome(TR.a, -TR.cash, { goods = got }) then return company(TR.a).name .. " couldn't pay for its home after that." end
  local late = dealMode() == "harvester" and overLimit()[1] or nil
  if late ~= nil then return company(late.c).name .. " must discard down to its limit first." end
  local limit = DATA.phaseLimits[phaseNow()]
  if netH < 0 and #harvestersOf(company(TR.a)) - netH > limit then return company(TR.a).name .. " would be over its harvester limit of " .. limit .. "." end
  return nil
end

function dealSummary()
  local a, b = company(TR.a), company(TR.b)
  local give, take = {}, {}
  local function add(n, what) if n > 0 then give[#give + 1] = n .. " " .. what elseif n < 0 then take[#take + 1] = -n .. " " .. what end end
  for i, n in ipairs(TR.n) do add(n, DATA.goods[i].name:lower()) end
  for i, n in ipairs(TR.h) do add(n, DATA.phaseNumbers[i] .. "-harvester") end
  if TR.cash > 0 then give[#give + 1] = "$" .. TR.cash elseif TR.cash < 0 then take[#take + 1] = "$" .. -TR.cash end
  local lines = {}
  if #give > 0 then lines[#lines + 1] = a.name .. " gives " .. table.concat(give, ", ") end
  if #take > 0 then lines[#lines + 1] = b.name .. " gives " .. table.concat(take, ", ") end
  return table.concat(lines, "\n")
end

-- Must this president confirm? Only if they are a different player, and at the table.
local function needs(side)
  local color = presidentOf(company(side == "a" and TR.a or TR.b))
  if color == nil or isHotseat() then return nil end -- one person plays every seat in hotseat
  for _, p in ipairs(getSeatedPlayers()) do if p == color then return color end end
  return nil
end

-- Each company's column shows what it gives: a signed value underneath (positive: the operating company gives).
local function giving(side, v) if side == "a" then return math.max(v, 0) end return math.max(-v, 0) end

local function plural(n, one, many) return n == 1 and one or many end

function refreshTransfer()
  local a = company(TR.a)
  local b = TR.b ~= nil and company(TR.b) or nil
  local mode = dealMode()
  txt("tr_title", "Deal: " .. a.name .. (b ~= nil and (" with " .. b.name) or ": choose a company"))
  txt("tr_mode", mode == "trade" and "Step 1, trading: goods and cash. (Step 4: the new harvest. After the dividend: harvesters.)"
    or mode == "dividend" and ("Step 4: " .. a.id .. " sells goods from its new harvest; the price goes into its dividend.")
    or ("After the dividend: " .. a.id .. " buys a harvester from another company, for at least $1."))
  local partners = dealPartners()
  for k = 1, 7 do
    local i = partners[k]
    att("tr_pick_" .. k, "active", i ~= nil and "true" or "false")
    if i ~= nil then
      att("tr_pick_" .. k, "text", company(i).id)
      local co = company(i)
      att("tr_pick_" .. k, "color", (co.color or "#33506e") .. (i == TR.b and "" or "59"))
      att("tr_pick_" .. k, "textColor", i == TR.b and (co.ink or "#ffffff") or "#dce8f6")
    end
  end
  for s, co in pairs({ a = a, b = b }) do
    att("tr_band_" .. s, "active", co ~= nil and "true" or "false")
    if co ~= nil then att("tr_band_" .. s, "color", co.color or "#1a222b"); att("tr_head_" .. s, "color", co.ink or "#ffffff") end
  end
  txt("tr_head_a", b ~= nil and (a.id .. " gives " .. b.id .. "  →") or "")
  txt("tr_head_b", b ~= nil and ("←  " .. b.id .. " gives " .. a.id) or "")
  -- one row per thing a side may give now
  local function row(side, id, kind, i, v)
    local show = false
    if b ~= nil then
      if kind == "g" then show = mode == "trade" or (mode == "dividend" and side == "a")
      elseif kind == "c" then show = mode == "trade" or (mode == "dividend" and side == "b") or (mode == "harvester" and side == "a")
      else local x, y = bounds("h", i); show = mode == "harvester" and side == "b" and y > 0 end
    end
    att("tr_row_" .. side .. "_" .. id, "active", show and "true" or "false")
    if not show then return end
    local x, y = bounds(kind, i)
    local most, n = side == "a" and x or y, giving(side, v)
    local other = giving(side == "a" and "b" or "a", v) -- the same thing coming the other way: one direction at a time
    txt("tr_v_" .. side .. "_" .. id, kind == "c" and ("$" .. n) or n)
    att("tr_v_" .. side .. "_" .. id, "color", n > 0 and "#ffe08a" or "#dce8f6")
    if kind == "c" then
      for _, s in ipairs({ "m10", "m1", "p1", "p10", "p50" }) do
        local up = s:sub(1, 1) == "p"
        btn("tr_give_" .. side .. "_" .. id .. "_" .. s, (up and "+" or "-") .. s:sub(2), not BUSY and other == 0 and (up and n < most or not up and n > 0))
      end
    else
      btn("tr_give_" .. side .. "_" .. id .. "_m1", "-", not BUSY and n > 0)
      btn("tr_give_" .. side .. "_" .. id .. "_p1", "+", not BUSY and other == 0 and n < most)
      local have = kind == "g" and goodsOf(side == "a" and TR.a or TR.b, i) or most
      local change = kind == "g" and (side == "a" and -v or v) or 0
      txt("tr_note_" .. side .. "_" .. id, "has " .. have .. (change ~= 0 and (" → " .. (have + change)) or ""))
    end
  end
  for side in ("ab"):gmatch(".") do
    for i in ipairs(DATA.goods) do row(side, "g" .. i, "g", i, TR.n[i]) end
    row(side, "c", "c", 0, TR.cash)
    for i in ipairs(DATA.phaseNumbers) do row(side, "h" .. i, "h", i, TR.h[i]) end
  end
  -- what happens: a line of chips each way, charter to charter; cash and harvesters in words
  local lines, after = {}, { a = {}, b = {} }
  for w, sign in pairs({ a = 1, b = -1 }) do
    local from, to = w == "a" and a or b, w == "a" and b or a
    local k = 0
    if b ~= nil then
      for gi, n in ipairs(TR.n) do
        if n * sign > 0 then
          k = k + 1
          att("tr_w" .. w .. "_i" .. k, "active", "true")
          att("tr_w" .. w .. "_i" .. k, "image", "good-" .. DATA.goods[gi].id)
          att("tr_w" .. w .. "_i" .. k, "tooltip", DATA.goods[gi].name)
          txt("tr_w" .. w .. "_n" .. k, "×" .. math.abs(n))
        end
      end
    end
    txt("tr_w" .. w .. "_lead", k > 0 and (from.id .. "'s charter → " .. to.id .. "'s charter:") or "")
    for m = k + 1, #DATA.goods do
      att("tr_w" .. w .. "_i" .. m, "active", "false")
      txt("tr_w" .. w .. "_n" .. m, "")
    end
  end
  local moved = false
  if b ~= nil then
    for _, n in ipairs(TR.n) do moved = moved or n ~= 0 end
    for i, n in ipairs(TR.h) do
      if n ~= 0 then
        local from, to = n > 0 and a or b, n > 0 and b or a
        lines[#lines + 1] = math.abs(n) .. " " .. DATA.phaseNumbers[i] .. "-harvester" .. plural(math.abs(n), " moves", "s move") .. " from " .. from.id .. "'s charter to " .. to.id .. "'s charter."
      end
    end
    if TR.cash ~= 0 then
      local from, to = TR.cash > 0 and a or b, TR.cash > 0 and b or a
      local m = math.abs(TR.cash)
      if mode == "dividend" then
        lines[#lines + 1] = "$" .. m .. " from " .. b.id .. "'s treasury goes into " .. a.id .. "'s dividend (proceeds $" .. OP.sold .. " → $" .. (OP.sold - TR.cash) .. ")."
        after.b[#after.b + 1] = "cash $" .. counterValue(b.counter) .. " → $" .. (counterValue(b.counter) + TR.cash)
      else
        lines[#lines + 1] = "$" .. m .. " moves from " .. from.id .. "'s treasury to " .. to.id .. "'s treasury."
        after.a[#after.a + 1] = "cash $" .. counterValue(a.counter) .. " → $" .. (counterValue(a.counter) - TR.cash)
        after.b[#after.b + 1] = "cash $" .. counterValue(b.counter) .. " → $" .. (counterValue(b.counter) + TR.cash)
      end
    end
  end
  txt("tr_what", b == nil and "" or (moved or #lines > 0) and "What happens:" or "Nothing yet: use + in each column for what that company gives.")
  txt("tr_what_more", table.concat(lines, "\n"))
  txt("tr_after_a", #after.a > 0 and (a.id .. " " .. table.concat(after.a, ", ")) or "")
  txt("tr_after_b", b ~= nil and #after.b > 0 and (b.id .. " " .. table.concat(after.b, ", ")) or "")
  -- who has agreed
  local problem = dealProblem()
  local ca, cb = b ~= nil and needs("a") or nil, b ~= nil and needs("b") or nil
  local function status(side, co, color)
    local id = "tr_status_" .. side
    if co == nil then txt(id, "") return end
    local ok = TR.ok[side]
    txt(id, co.id .. " · " .. (color ~= nil and playerName(color) or "no one to ask") .. (color == nil and "" or ok and ": agreed" or ": waiting"))
    att(id, "color", (color == nil or ok) and "#a9e0b8" or "#ffe08a")
  end
  status("a", a, ca)
  status("b", b, cb)
  local wait = {}
  if problem == nil then
    if ca ~= nil and not TR.ok.a then wait[#wait + 1] = playerName(ca) end
    if cb ~= nil and cb ~= ca and not TR.ok.b then wait[#wait + 1] = playerName(cb) end
  end
  txt("tr_sum", problem or (#wait > 0 and ("Waiting for " .. table.concat(wait, " and ") .. " to agree.") or "Ready."))
  att("tr_sum", "color", problem and "#ffb37a" or "#a9e0b8")
  btn("tr_confirm", (ca == nil and cb == nil) and "Make the deal" or "Agree", problem == nil and not BUSY)
  btn("tr_clear", "Clear", b ~= nil and not BUSY)
end

local function carryOut()
  local a, b = company(TR.a), company(TR.b)
  local moves = {}
  for i, n in ipairs(TR.n) do
    for _ = 1, math.abs(n) do moves[#moves + 1] = { g = i, from = n > 0 and TR.a or TR.b, to = n > 0 and TR.b or TR.a } end
  end
  local s = dealSummary():gsub("\n", "; ")
  local hs = { [TR.a] = harvestersOf(a), [TR.b] = harvestersOf(b) }
  local placed = 0
  for i, n in ipairs(TR.h) do
    local from, to = n > 0 and TR.a or TR.b, n > 0 and TR.b or TR.a
    for _ = 1, math.abs(n) do
      for k, h in ipairs(hs[from]) do
        if h.phase == DATA.phaseNumbers[i] then
          table.remove(hs[from], k)
          local at = charterPoint(company(to), DATA.harvX, DATA.harvZ, 0.5 + placed * 0.25)
          placed = placed + 1
          -- taking a deck's second-last card destroys the deck; the last card is then its remainder
          local card = h.obj
          if h.guid ~= nil and h.obj.remainder ~= nil then card = h.obj.remainder
          elseif h.guid ~= nil then card = h.obj.takeObject({ guid = h.guid, position = at, smooth = false }) end
          HARV_FROM[card.getGUID()] = nil -- the script moved it, nobody is dragging it
          placeHarvester(to, card, isFlipped(h.obj))
          break
        end
      end
    end
  end
  moveGoods(moves)
  if dealMode() == "dividend" then -- the new harvest: what is paid for it goes into the dividend, not the treasury
    for i, n in ipairs(TR.n) do OP.got[i] = OP.got[i] - n end
    OP.sold = OP.sold - TR.cash
  else
    addMoney(a.counter, -TR.cash)
  end
  addMoney(b.counter, TR.cash)
  say("Deal: " .. s .. ".", { 0.8, 1, 0.8 })
  if OP ~= nil then OP.undo = {} end -- earlier steps can't be taken back across a deal
  closeTransfer()
  busy()
end

function trClick(player, value, id)
  if TR == nil then return end
  if id == "tr_cancel" then closeTransfer() return end
  if BUSY then return end
  if id == "tr_confirm" then
    if dealProblem() ~= nil then refreshPanels() return end
    local ca, cb = needs("a"), needs("b")
    if ca == nil or player.color == ca then TR.ok.a = true end
    if cb == nil or player.color == cb then TR.ok.b = true end
    if cb ~= nil and cb == ca and TR.ok.a then TR.ok.b = true end
    if TR.ok.a and TR.ok.b then carryOut()
    else broadcastToAll("Deal proposed, waiting for the other president:\n" .. dealSummary(), { 1, 0.95, 0.7 }) end
    refreshPanels()
    return
  end
  if TR.b == nil then return end
  if id == "tr_clear" then
    TR.n, TR.cash, TR.ok = { 0, 0, 0, 0, 0 }, 0, {}
    for k = 1, #DATA.phaseNumbers do TR.h[k] = 0 end
    refreshPanels()
    return
  end
  -- a column's buttons: what that company gives, more or less, never both ways at once
  local side, gkind, gi, gsign, gamount = id:match("^tr_give_(%a)_(%a)(%d*)_(%a)(%d+)$")
  if side ~= nil then
    gi = tonumber(gi)
    local cur = gkind == "g" and TR.n[gi] or gkind == "h" and TR.h[gi] or TR.cash
    local x, y = bounds(gkind, gi)
    local mine, theirs = giving(side, cur), giving(side == "a" and "b" or "a", cur)
    if theirs > 0 then return end
    local most = side == "a" and x or y
    mine = math.max(0, math.min(most, mine + tonumber(gamount) * (gsign == "p" and 1 or -1)))
    local v = side == "a" and mine or -mine
    if gkind == "g" then TR.n[gi] = v elseif gkind == "h" then TR.h[gi] = v else TR.cash = v end
    TR.ok = {}
    refreshPanels()
    return
  end
  local kind, i, sign, amount = id:match("^tr_step_(%a)(%d*)_(%a)(%d+)$")
  if kind == nil then return end
  local d = tonumber(amount) * (sign == "p" and 1 or -1)
  i = tonumber(i)
  local x, y = bounds(kind, i)
  local function clamp(v) return math.max(-y, math.min(x, v)) end
  if kind == "g" then TR.n[i] = clamp(TR.n[i] + d) elseif kind == "h" then TR.h[i] = clamp(TR.h[i] + d) else TR.cash = clamp(TR.cash + d) end
  TR.ok = {} -- a changed deal needs everyone's agreement again
  refreshPanels()
end

function refreshPanels()
  if OP == nil and TR == nil then return end
  readingOnce(function()
    if OP ~= nil then refreshOperate() end
    if TR ~= nil then refreshTransfer() end
  end)
end

-- one click function per charter, since a button can't carry a value
for i = 1, 8 do
  _G["operate" .. i] = function()
    if NOW ~= nil and NOW ~= i then
      broadcastToAll("It is " .. company(NOW).name .. "'s turn: its panel stays open.", { 1, 0.8, 0.5 })
      openOperate(NOW)
      return
    end
    openOperate(i)
  end
end

-- Goods on a charter and stock in the market: numbers in their boxes. Click one to add 1, right-click to take 1
-- away. The panels do this for you, so it is only for putting something right.
GOODS_SHOWN = {}
function showGoods(i)
  local o = getObjectFromGUID(company(i).charter)
  if o == nil or GOODS_SHOWN[i] == nil then return end
  for gi in ipairs(DATA.goods) do
    local n = goodsOf(i, gi)
    if GOODS_SHOWN[i][gi] ~= n then
      GOODS_SHOWN[i][gi] = n
      o.editButton({ index = gi, label = n, font_color = n > 0 and { 1, 1, 1 } or { 1, 1, 1, 0.35 } })
    end
  end
end

local function byHand(what, n)
  say(what .. (n > 0 and " +1" or " -1") .. " by hand.", { 1, 0.9, 0.7 })
end

function clickGoods(i, gi, alt)
  local n = alt and -1 or 1
  if n < 0 and goodsOf(i, gi) == 0 then return end
  addGoods(i, gi, n)
  byHand(company(i).name .. ": " .. DATA.goods[gi].name:lower(), n)
  refreshPanels()
end

function clickStock(gi, alt)
  local n = alt and -1 or 1
  if n < 0 and STOCK[gi] == 0 then return end
  addStock(gi, n)
  byHand("Market stock: " .. DATA.goods[gi].name:lower(), n)
  refreshPanels()
end

STOCK_SHOWN = nil
function showStock()
  local o = getObjectFromGUID(DATA.goodsMat)
  if o == nil or STOCK_SHOWN == nil then return end
  for gi in ipairs(DATA.goods) do
    if STOCK_SHOWN[gi] ~= STOCK[gi] then
      STOCK_SHOWN[gi] = STOCK[gi]
      o.editButton({ index = gi - 1, label = STOCK[gi] })
    end
  end
end

function buildStockButtons()
  local o = getObjectFromGUID(DATA.goodsMat)
  if o == nil then Wait.time(buildStockButtons, 0.5) return end
  o.clearButtons()
  local sc = o.getScale()
  STOCK_SHOWN = {}
  for gi, g in ipairs(DATA.goods) do
    o.createButton({
      click_function = "stockClick" .. gi, function_owner = Global, label = "0", tooltip = g.name .. " in stock. Click +1, right-click -1",
      position = { g.boxX / sc.x, 0.15, -g.boxZ / sc.z }, rotation = { 0, 0, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
      width = 800, height = 700, font_size = 560, color = g.color, font_color = { 1, 1, 1 },
    })
  end
  showStock()
end

for gi = 1, 5 do
  _G["stockClick" .. gi] = function(_, color, alt) clickStock(gi, alt) end
end

function resetGoods()
  GOODS = {}
  for i in ipairs(DATA.companies) do showGoods(i) end
end

for i = 1, 8 do
  for gi = 1, 5 do
    _G["goodsClick" .. i .. "_" .. gi] = function(_, color, alt) clickGoods(i, gi, alt) end
  end
end

function buildCharterButtons()
  for i, c in ipairs(DATA.companies) do
    local o = getObjectFromGUID(c.charter)
    if o == nil then Wait.time(buildCharterButtons, 0.5) return end
    o.clearButtons()
    local sc = o.getScale()
    o.createButton({
      click_function = "operate" .. i, function_owner = Global, label = "Operate",
      position = { 0, 0.15, 1.1 }, rotation = { 0, 0, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
      width = 620, height = 160, font_size = 110, color = { 0.95, 0.9, 0.75 },
    })
    -- a button's x runs the same way as the charter's art here, and its z the opposite way
    GOODS_SHOWN[i] = {}
    for gi, g in ipairs(DATA.goods) do
      o.createButton({
        click_function = "goodsClick" .. i .. "_" .. gi, function_owner = Global, label = "0", tooltip = g.name .. ". Click +1, right-click -1",
        position = { g.slotX / sc.x, 0.15, -(g.slotZ - 0.1) / sc.z }, rotation = { 0, 0, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
        width = 200, height = 250, font_size = 190, color = g.color, font_color = { 1, 1, 1 },
      })
    end
    addTreasuryButton(i, o, sc)
    showGoods(i)
  end
end
