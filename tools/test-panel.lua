-- Offline test of the operating and transfer panels, on a small simulated table: lua tools/test-panel.lua
local src = assert(io.popen([[node -e 'process.stdout.write(JSON.parse(require("fs").readFileSync("print/tts/18colonizers.json","utf8")).LuaScript)']])):read("a")
local function decode(json)
  local p = io.popen([[node -e 'const v=JSON.parse(require("fs").readFileSync(0,"utf8"));const q=x=>x===null?"nil":Array.isArray(x)?"{"+x.map(q).join(",")+"}":typeof x==="object"?"{"+Object.entries(x).map(([k,v])=>"["+JSON.stringify(k)+"]="+q(v)).join(",")+"}":JSON.stringify(x);require("fs").writeFileSync("/tmp/18c_data.lua","return "+q(v))']], "w")
  p:write(json); p:close(); return dofile("/tmp/18c_data.lua")
end
Turns = { enable = false }
PLAYERS_AT = {}
Player = { getPlayers = function() return PLAYERS_AT end }
JSON = { decode = decode, encode = function() return "" end }
Wait = { time = function(f, t, n) if n == nil then f() end end, frames = function(f) f() end }
local ui = {}
UI = { setAttribute = function(id, k, v) ui[id .. "." .. k] = v end, setValue = function(id, v) ui[id] = v end }
local said = {}
printToAll = function(m) said[#said + 1] = m end
broadcastToAll = printToAll
local seated = {}
getSeatedPlayers = function() return seated end
Time = { time = 0 }
math.randomseed(1)

local objs, uid = {}, 0
function getObjectFromGUID(g) return objs[g] end
function getObjects() local r = {}; for _, o in pairs(objs) do r[#r + 1] = o end; return r end
function getObjectsWithTag(t) local r = {}; for _, o in pairs(objs) do if o.tag == t then r[#r + 1] = o end end; return r end
function destroyObject(o) objs[o.guid] = nil end
local function obj(f)
  uid = uid + 1
  f.guid = f.guid or ("o" .. uid); f.pos = f.pos or { x = 99, y = 1, z = 99 }; f.rot = f.rot or { x = 0, y = 180, z = 0 }; f.name = f.name or ""
  local function v(p) return { x = p.x or p[1], y = p.y or p[2], z = p.z or p[3] } end
  f.getGUID = function() return f.guid end; f.getName = function() return f.name end; f.hasTag = function(t) return f.tag == t end
  f.getPosition = function() return f.pos end; f.setPosition = function(p) f.pos = v(p) end; f.setPositionSmooth = function(p) f.pos = v(p) end
  f.getRotation = function() return f.rot end; f.setRotation = function(r) f.rot = v(r) end; f.setLock = function() end; f.setScale = function() end; f.getLock = function() return false end
  f.clearButtons = function() f.buttons = {} end; f.buttons = {}; f.createButton = function(b) f.buttons[#f.buttons + 1] = b end; f.editButton = function(b) for k, v in pairs(b) do f.buttons[b.index + 1][k] = v end end; f.addContextMenuItem = function() f.menu = (f.menu or 0) + 1 end; f.clearContextMenu = function() f.menu = 0 end; f.getScale = function() return { x = 1.8, y = 1, z = 1.8 } end
  objs[f.guid] = f; return f
end
assert(load(src))()

local function eq(a, b, what) if a ~= b then error(what .. ": got " .. tostring(a) .. ", wanted " .. tostring(b), 2) end end
for _, s in ipairs(DATA.seats) do obj({ guid = s.plate }) end
for i, c in ipairs(DATA.companies) do
  -- the first four charters in seat areas, one of them turned sideways and one upside down
  local s = DATA.seats[(i - 1) % 5 + 1]
  obj({ guid = c.charter, type = "Tile", pos = { x = s.x - 1.5, y = 1.2, z = s.z + 4 - 5 * ((i - 1) // 5) }, rot = { x = 0, y = ({ 180, 90, 0, 135 })[i] or 180, z = 0 } })
  obj({ guid = c.token, tag = "price", rot = { x = 0, y = 0, z = 0 } })
  obj({ guid = DATA.revenueTokens[i], tag = "revenue", pos = { x = 0, y = 1, z = 40 }, rot = { x = 0, y = 0, z = 0 } })
end
local function marker(g, s) obj({ guid = g, pos = { x = s.x, y = 1, z = s.z } }) end
for _, g in ipairs(DATA.goods) do
  marker(g.marker, g.steps[3])
end
obj({ guid = DATA.goodsMat }); buildStockButtons(); for gi = 1, 5 do addStock(gi, 5) end
marker(DATA.phaseMarker, DATA.phaseSpots[1]); marker(DATA.roundMarker, DATA.roundSpots[2])
local function cell(r, c) for i, x in ipairs(DATA.cells) do if x.row == r and x.col == c then return i end end end
local function list(i, at, r) local c = DATA.companies[i]; STACKS[tostring(at)] = STACKS[tostring(at)] or {}; table.insert(STACKS[tostring(at)], c.token); RANK[c.token] = r end
local function card(name, at) return obj({ type = "Card", tag = "cert", name = name, pos = { x = at.x, y = 2, z = at.z } }) end
local function deck(names, at) local o = obj({ type = "Deck", tag = "cert", pos = { x = at.x, y = 2, z = at.z } }); o.cards = {}
  for k, n in ipairs(names) do o.cards[k] = { nickname = n, guid = o.guid .. "_" .. k } end
  o.getObjects = function() return o.cards end
  o.takeObject = function(t)
    assert(objs[o.guid], "took a card from a deck that no longer exists")
    for k, c in ipairs(o.cards) do
      if c.guid == t.guid then
        table.remove(o.cards, k); local taken = obj({ type = "Card", name = c.nickname, pos = { x = t.position[1], y = t.position[2], z = t.position[3] } })
        if #o.cards == 1 then o.remainder = obj({ type = "Card", name = o.cards[1].nickname, pos = o.pos }); objs[o.guid] = nil end
        return taken
      end
    end
    error("no such card in the deck")
  end
  return o end
local function certArea(i) local s = DATA.seats[i]; return { x = s.x + 3, z = s.z } end
local A, B, C = DATA.companies[1], DATA.companies[2], DATA.companies[3]
local function P(c) return c.name .. " 20% president" end
local function S(c) return c.name .. " 10%" end
-- A: Red 50% (president), Blue 20%, 10% in the pool, 20% in the IPO
deck({ S(A), S(A), S(A), P(A) }, certArea(1)); deck({ S(A), S(A), S(B) }, certArea(2)); card(S(A), A.pool); deck({ S(A), S(A) }, A.ipo)
-- B: Blue president; C: not floated, 70% still in the IPO
card(P(B), { x = certArea(2).x, z = certArea(2).z - 3 }); deck({ S(B), S(B), S(B), S(B), S(B), S(B), S(B) }, certArea(3))
card(P(C), certArea(4)); deck({ S(C), S(C), S(C), S(C), S(C), S(C), S(C), S(C) }, C.ipo)
list(1, cell(4, 3), 1); list(2, cell(3, 3), 2); list(3, cell(2, 3), 3)
setCounter(A.counter, 200); setCounter(B.counter, 100)
local red, blue = { color = "Red" }, { color = "Blue" }
local function click(id, who) opClick(who or red, "-1", id) end
local function have(c, gi) for i, x in ipairs(DATA.companies) do if x == c then return goodsOf(i, gi) end end end
buildCharterButtons()
local function stock(gi) return STOCK[gi] end

HOME_RULE = false
TRADE_FIRST = false -- so is this one's
-- reading the table
eq(presidentOf(A), "Red", "president of A"); eq(presidentOf(B), "Blue", "president of B, card inside no deck")
assert(floated(A) and floated(B) and not floated(C), "floated")
local ord = operatingOrder(); eq(#ord, 2, "only floated companies operate"); eq(ord[1].i, 2, "highest price first"); eq(nextToOperate(), 2, "next")

-- every charter rotation: a bought cube lands on its own charter, in all five goods boxes
for i = 1, 4 do
  openOperate(i); setCounter(DATA.companies[i].counter, 500)
  for gi = 1, 5 do click("op_buy_" .. gi); eq(have(DATA.companies[i], gi), 1, "bought onto charter " .. i .. " good " .. gi) end
  for _ = 1, 5 do click("op_undo") end
  for gi = 1, 5 do eq(have(DATA.companies[i], gi), 0, "undo takes it off"); eq(stock(gi), 5, "and back to stock") end
  eq(counterValue(DATA.companies[i].counter), 500, "and the money back")
end
setCounter(A.counter, 200); setCounter(B.counter, 100)

-- goods and stock are numbers in their own boxes: click adds one, right-click takes one away
for i = 1, 4 do
  for gi in ipairs(DATA.goods) do
    local c, f = DATA.companies[i], "goodsClick" .. i .. "_" .. gi
    _G[f](nil, "Red", true); eq(have(c, gi), 0, "never below nothing"); _G[f](nil, "Red", false); eq(have(c, gi), 1, "added")
    eq(objs[c.charter].buttons[gi + 1].label, 1, "shown in its own box"); eq(objs[c.charter].buttons[gi + 1].click_function, f, "and its box is the one clicked")
    _G[f](nil, "Red", true); eq(have(c, gi), 0, "taken away"); eq(objs[c.charter].buttons[gi + 1].label, 0, "shown")
  end
end
for gi = 1, 5 do
  _G["stockClick" .. gi](nil, "Red", false); eq(stock(gi), 6, "stock +1"); eq(objs[DATA.goodsMat].buttons[gi].label, 6, "shown in its own box")
  _G["stockClick" .. gi](nil, "Red", true); eq(stock(gi), 5, "stock -1")
end
-- an undo can't create goods: the market no longer has what was sold to it
openOperate(1); addGoods(1, 3, 1); click("op_sell_3"); local was = counterValue(A.counter); STOCK[3] = 0; click("op_undo")
eq(counterValue(A.counter), was, "undo refused"); eq(have(A, 3), 0, "and nothing appears"); addStock(3, 5); setCounter(A.counter, 200)

-- trade
-- out of turn: another company's panel is a view, its buttons off and its clicks refused
NOW = 2; openOperate(1); assert(ui["op_now"]:find("View only: it is Cinder Cape Company's turn"), tostring(ui["op_now"])); eq(ui["op_buy_1.interactable"], "false", "buttons off")
click("op_buy_1"); eq(counterValue(A.counter), 200, "and a click is refused"); operate1(); eq(OP.c, 2, "a charter's Operate opens the company whose turn it is")
NOW = nil; openOperate(1)
-- the steps: Done moves on, and Undo takes it back
eq(opStep(), 1, "step 1, trade"); eq(ui["op_skip.text"], "Done trading ›", "its button"); click("op_skip"); eq(opStep(), 2, "step 2, build")
eq(ui["op_buy_1.interactable"], "false", "trading is over"); assert(ui["op_now"]:find("^Now: build"), ui["op_now"]); click("op_undo"); eq(opStep(), 1, "undone: trading again")
click("op_buy_1"); eq(counterValue(A.counter), 174, "buys brick at $26"); eq(stock(1), 4, "from stock")
for _ = 1, 4 do click("op_buy_1") end; eq(stock(1), 0, "stock emptied"); eq(counterValue(A.counter), 70, "paid for five")
eq(ui["op_buy_1.text"], "Import $60", "empty box says import"); click("op_buy_1"); eq(counterValue(A.counter), 10, "imported at $60"); eq(have(A, 1), 6, "six brick")
click("op_buy_2"); eq(counterValue(A.counter), 10, "can't buy without the cash"); eq(have(A, 2), 0, "and nothing moves")
click("op_sell_1"); eq(counterValue(A.counter), 30, "sells at $20 to treasury"); eq(stock(1), 1, "back in stock"); eq(OP.sold, 0, "treasury sales aren't dividends")
click("op_undo"); eq(counterValue(A.counter), 10, "undo a sale"); eq(have(A, 1), 6, "undo a sale: cube"); click("op_undo"); eq(counterValue(A.counter), 70, "undo an import"); eq(stock(1), 0, "an undone import doesn't go to stock")
-- build
eq(ui["op_build_road.interactable"], "false", "road needs lumber"); eq(ui["op_need_road"], "buy: $" .. recipeCost(1, DATA.recipes.road), "shows the cost, and what is left to buy at what price"); click("op_build_road"); eq(have(A, 1), 5, "refused")
click("op_buy_2"); click("op_build_road"); eq(have(A, 1), 4, "road takes brick"); eq(have(A, 2), 0, "and lumber"); click("op_undo"); eq(have(A, 1), 5, "undo a build"); eq(have(A, 2), 1, "undo a build")
eq(ui["op_need_town"], "from green", "towns wait for green"); eq(ui["op_cost_city_4.image"], "good-iron", "a city's recipe, as chips: the second iron"); eq(ui["op_cost_city_5.image"], "good-gold", "then gold"); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[2].x, y = 1, z = DATA.phaseSpots[2].z }; refreshPanels(); eq(ui["op_need_town"], "from green", "the 2s are still yellow"); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[3].x, y = 1, z = DATA.phaseSpots[3].z }; refreshPanels(); assert(not ui["op_need_town"]:find("from green"), "green: towns"); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[1].x, y = 1, z = DATA.phaseSpots[1].z }; refreshPanels()
click("op_slot_village"); eq(counterValue(A.counter), 4, "slot fee"); click("op_undo")
do -- a town's or city's fee is paid when the marker is put on it, to the companies already there; undone, it comes back
  local money = counterValue(A.counter); setCounter(A.counter, 500)
  local d = math.sqrt((DATA.spots[1].x - DATA.spots[2].x) ^ 2 + (DATA.spots[1].z - DATA.spots[2].z) ^ 2) / math.sqrt(3)
  local n = 0
  local function site(name, k) n = n + 1; local s = DATA.spots[k]; return obj({ guid = "slot" .. n, tag = "site", name = name, pos = { x = s.x, y = 1, z = s.z + d } }) end
  local made = {}
  local function markerOf(ci, k) local key = ci .. ":" .. k; made[key] = made[key] or obj({ guid = "mk" .. key, tag = "marker", name = DATA.companies[ci].name .. " marker" }); return made[key] end
  local function put(m, s, dx) m.pos = { x = s.pos.x + (dx or 0) * d * 0.1, y = 1.3, z = s.pos.z }; slotMarkerPlaced(m) end
  local town, city = site("Town", 1), site("City", 4)
  local b, c3 = counterValue(B.counter), counterValue(DATA.companies[3].counter)
  put(markerOf(2, 1), town); put(markerOf(2, 2), city, -1); put(markerOf(3, 1), city, 1)
  eq(counterValue(B.counter), b, "markers put down outside a slot purchase pay nothing")
  click("op_slot_town"); eq(counterValue(A.counter), 500, "nothing paid until the marker is down"); eq(ui["op_slot_town.text"], "Placing... (click: cancel)", "waiting")
  put(markerOf(1, 1), city); eq(counterValue(A.counter), 500, "on a city: not the town it bought"); assert(said[#said]:find("on a city"), said[#said])
  local m1 = markerOf(1, 1); m1.pos = { x = town.pos.x, y = 1.3, z = town.pos.z }; onObjectDrop("Red", m1); eq(counterValue(A.counter), 400, "dropping the marker pays $100"); eq(counterValue(B.counter), b + 100, "to the company there"); eq(OP.built, true, "as its build"); eq(OP.slotWait, nil, "done")
  click("op_undo"); eq(counterValue(A.counter), 500, "undone"); eq(counterValue(B.counter), b, "and taken back"); eq(OP.built or false, false, "unbuilt")
  click("op_slot_city"); put(markerOf(1, 2), city, 2); eq(counterValue(A.counter), 300, "a city: $200"); eq(counterValue(B.counter), b + 100, "half"); eq(counterValue(DATA.companies[3].counter), c3 + 100, "and half"); click("op_undo")
  markerOf(3, 1).pos = { x = 40, y = 1, z = 40 }; click("op_slot_city"); put(markerOf(1, 2), city, 2); eq(counterValue(B.counter), b + 200, "one company there: all of it"); click("op_undo")
  markerOf(2, 1).pos = { x = 40, y = 1, z = 42 }; local bank = bankValue(); click("op_slot_town"); put(markerOf(1, 1), town); eq(bankValue(), bank + 100, "an empty town: to the bank"); click("op_undo")
  click("op_slot_town"); click("op_slot_town"); eq(OP.slotWait, nil, "clicked again: canceled"); put(markerOf(1, 1), town); eq(counterValue(A.counter), 500, "so nothing is paid")
  for _, m in pairs(made) do objs[m.guid] = nil end
  objs[town.getGUID()], objs[city.getGUID()] = nil, nil; setCounter(A.counter, money)
end
-- harvest, then sell for the dividend: only what was harvested
eq(ui["op_div_1.interactable"], "false", "goods not harvested this turn can't be sold for the dividend")
for _ = 1, 4 do click("op_harv_5") end; eq(have(A, 5), 4, "harvested iron")
do -- the cubes are a limit: with none left in the supply, none can be harvested
  local was, keep = have(A, 5), STOCK[5]
  eq(supplyLeft(5), DATA.cubes - STOCK[5] - was, "the supply is what is not in the market or on a charter")
  STOCK[5] = STOCK[5] + supplyLeft(5); click("op_harv_5"); eq(have(A, 5), was, "no iron cubes left: none harvested")
  STOCK[5] = keep
end
local money = counterValue(A.counter)
for _ = 1, 5 do click("op_div_5") end; eq(OP.sold, 80, "four sold, the fifth refused"); eq(counterValue(A.counter), money, "dividend money isn't the treasury's"); eq(stock(5), 9, "they went to stock")
click("op_undo"); eq(OP.sold, 60, "undo a dividend sale"); click("op_div_5"); eq(OP.sold, 80, "sold again")
-- $80 on an $80 share: $8 a share; Red 5, Blue 2, pool 1 to the company, IPO nothing; exactly the price moves right once
click("op_pay"); eq(counterValue(DATA.seats[1].counter), 40, "Red paid"); eq(counterValue(DATA.seats[2].counter), 16, "Blue paid"); eq(counterValue(DATA.seats[3].counter), 0, "no shares, no pay")
eq(counterValue(A.counter), money + 8, "pool share pays the company"); eq(stackOf(A.token), tostring(cell(4, 4)), "right once"); assert(isFlipped(objs[A.token]), "token flipped")
local rv, sp = objs[DATA.revenueTokens[OP.c]].pos, DATA.revenueSpots[9]; eq(rv.x, sp.x, "revenue token on 8"); eq(rv.z, sp.z, "revenue token on 8 (z)")
click("op_pay"); eq(counterValue(DATA.seats[1].counter), 40, "can't pay twice"); eq(#OP.undo, 0, "a dividend can't be undone")
placeRevenue(2, 8); eq(objs[DATA.revenueTokens[2]].pos.y, DATA.tokenY + DATA.tokenH, "a second token on 8 stacks")
placeRevenue(3, 64); eq(objs[DATA.revenueTokens[3]].pos.x, DATA.revenueSpots[51].x, "over 50 waits on 50")
-- rounding: $87 pays $8 a share, the odd $7 goes to the treasury
local d = dividendSplit(A, 87); eq(d.per, 8, "rounded down"); eq(d.company, 8 + 7, "remainder to treasury")
-- every step of the payout rule, and the edges of the market
eq(marketSteps(0, 80), -1, "nothing"); eq(marketSteps(1, 80), 0, "some"); eq(marketSteps(79, 80), 0, "short of the price"); eq(marketSteps(80, 80), 1, "the price"); eq(marketSteps(159, 80), 1, "short of double"); eq(marketSteps(160, 80), 2, "double")
eq(marketMove(cell(0, 14), 1), cell(0, 14), "top right stays"); eq(marketMove(cell(4, 11), 1), cell(3, 11), "right edge goes up"); eq(marketMove(cell(4, 11), 2), cell(3, 12), "and then right")
eq(marketMove(cell(0, 0), -1), cell(1, 0), "left edge goes down"); assert(DATA.cells[marketMove(cell(7, 0), -1)].bankrupt, "left of $50 is bankrupt")
-- price caps: what a company's markers let it enter
for _, x in ipairs({ { {}, 110 }, { { 0, 0, 0, 0 }, 110 }, { { 1 }, 140 }, { { 1, 1, 1, 1 }, 200 }, { { 1, 1 }, 200 }, { { 2, 0 }, 140 }, { { 2, 1 }, 200 }, { { 2, 2 }, 200 }, { { 2, 1, 1 }, 350 }, { { 2, 2, 2 }, 350 }, { { 2, 2, 0, 0 }, 200 }, { { 2, 2, 1, 0 } } }) do
  local c = capFor(x[1]); eq(c and c.from, x[2], "the cap with " .. table.concat(x[1], ","))
end
eq(capNeeds(DATA.ceilings[1]), "a town or city", "words"); eq(capNeeds(DATA.ceilings[2]), "2 towns or cities", "words"); eq(capNeeds(DATA.ceilings[3]), "3 towns or cities, a city among them", "words"); eq(capNeeds(DATA.ceilings[4]), "4 settlements, 3 of them towns or cities and 2 of them cities", "words")
do
  local real, lv = markerLevels, {}; markerLevels = function() return lv end
  local function go(at, n) return DATA.cells[marketMove(at, n, 1)].value end
  eq(go(cell(2, 3), 1), 100, "no town: held at 100"); lv = { 1 }; eq(go(cell(2, 3), 1), 110, "a town: 110"); eq(go(cell(2, 4), 2), 125, "a double takes one step"); eq(go(cell(2, 5), 2), 125, "or none"); eq(go(cell(2, 9), -1), 175, "falls are free")
  lv = { 2, 1 }; eq(marketMove(cell(4, 11), 1, 1), cell(4, 11), "up at the edge is capped"); lv = { 2, 1, 1 }; eq(marketMove(cell(4, 11), 1, 1), cell(3, 11), "and allowed")
  markerLevels = real
end
-- withholding
openOperate(2); click("op_pay", blue); eq(stackOf(B.token), tostring(cell(3, 2)), "paying nothing moves left"); eq(nextToOperate(), nil, "everyone has operated")

-- withholding: everything sold goes to the treasury, nobody is paid, and the price moves as for paying nothing
do
  eq(ui["op_hold.interactable"], "false", "nothing to withhold once paid"); local function reset(i, o) setFace(objs[o.token], false); OPS = {}; OP = nil; openOperate(i) end
  local was = stackOf(B.token); reset(2, B); local s1, s2, m = counterValue(DATA.seats[1].counter), counterValue(DATA.seats[2].counter), counterValue(B.counter)
  eq(ui["op_hold.interactable"], "false", "nothing sold"); click("op_hold", blue); eq(OP.paid, false, "refused"); eq(stackOf(B.token), was, "and nothing moved")
  for _ = 1, 3 do click("op_harv_1", blue) end; click("op_div_1", blue); click("op_div_1", blue); local n = OP.sold; assert(n > 0, "sold two"); eq(ui["op_hold.interactable"], "true", "may withhold"); eq(ui["op_hold.text"], "Withhold $" .. n, "all of it"); assert(ui["op_div"]:find("if withheld", 1, true), ui["op_div"])
  eq(counterValue(B.counter), m, "not in the treasury until it decides"); click("op_hold", blue); eq(counterValue(B.counter), m + n, "then all of it is")
  eq(counterValue(DATA.seats[1].counter), s1, "Red isn't paid"); eq(counterValue(DATA.seats[2].counter), s2, "nor Blue"); eq(stackOf(B.token), tostring(marketMove(tonumber(was), -1)), "left once"); assert(isFlipped(objs[B.token]), "it has operated"); eq(OP.paid, true, "its sales are over")
  click("op_hold", blue); click("op_pay", blue); eq(counterValue(B.counter), m + n, "once only"); eq(counterValue(DATA.seats[1].counter), s1, "and no paying after withholding"); eq(#OP.undo, 0, "it can't be undone")
  -- put everything back as it was
  addGoods(2, 1, -1); addStock(1, -2); setCounter(B.counter, m); local k = stackOf(B.token); removeFromStack(B.token); STACKS[was] = STACKS[was] or {}; table.insert(STACKS[was], 1, B.token); tidy(was); if k ~= was then tidy(k) end
end
-- a payout is held by the company's cap: in the preview, on the board and in words
do
  local real, lv, asked = markerLevels, {}, nil; markerLevels = function(i) asked = i return lv end
  local was, m, s1, s2 = stackOf(B.token), counterValue(B.counter), counterValue(DATA.seats[1].counter), counterValue(DATA.seats[2].counter)
  local function at(c) local k = stackOf(B.token); removeFromStack(B.token); tidy(k); STACKS[tostring(c)] = STACKS[tostring(c)] or {}; table.insert(STACKS[tostring(c)], 1, B.token); tidy(tostring(c)) end
  for _, x in ipairs({ { {}, 100, "stays $100 (capped: it needs a town or city)" }, { { 1 }, 110, "$100 to $110" } }) do
    lv = x[1]; at(cell(2, 3)); setFace(objs[B.token], false); OPS = {}; OP = nil; openOperate(2); OP.harvested, OP.sold = 1, 100; refreshPanels()
    assert(ui["op_div"]:find("Share price: " .. x[3], 1, true), "the preview: " .. ui["op_div"]); click("op_pay", blue); eq(asked, 2, "its own markers"); eq(DATA.cells[tonumber((stackOf(B.token)))].value, x[2], "the board")
  end
  markerLevels = real; at(tonumber(was)); setCounter(B.counter, m); setCounter(DATA.seats[1].counter, s1); setCounter(DATA.seats[2].counter, s2)
end
-- the price moves by what is paid, in round tens, not by what was sold
do
  eq(paidOut(157), 150, "157 pays 150"); eq(paidOut(150), 150, "exact"); eq(paidOut(9), 0, "under $1 a share")
  local was, m, s1, s2 = stackOf(B.token), counterValue(B.counter), counterValue(DATA.seats[1].counter), counterValue(DATA.seats[2].counter)
  local v = DATA.cells[tonumber(was)].value
  local function try(sold, steps, text)
    setFace(objs[B.token], false); OPS = {}; OP = nil; openOperate(2); OP.harvested, OP.sold = 1, sold; refreshPanels()
    eq(ui["op_pay.text"], text, "the button"); local w = DATA.cells[marketMove(tonumber(was), steps)]; local says = w.value == v and "stays $" .. v or "$" .. v .. " to $" .. w.value; assert(ui["op_div"]:find("Share price: " .. says, 1, true), "the preview: " .. ui["op_div"]); click("op_pay", blue); eq(stackOf(B.token), tostring(marketMove(tonumber(was), steps)), "sold " .. sold .. " at " .. v)
    eq(counterValue(B.counter), m + dividendSplit(B, sold).company, "the company keeps the odd dollars")
    local k = stackOf(B.token); removeFromStack(B.token); STACKS[was] = STACKS[was] or {}; table.insert(STACKS[was], 1, B.token); tidy(was); if k ~= was then tidy(k) end
    setCounter(B.counter, m); setCounter(DATA.seats[1].counter, s1); setCounter(DATA.seats[2].counter, s2)
  end
  local up = 10 * math.ceil(v / 10)
  try(up, 1, "Pay $" .. up); try(up + 7, 1, "Pay $" .. up .. ", keep $7"); try(up - 1, 0, "Pay $" .. (up - 10) .. ", keep $9"); try(9, -1, "Pay $0, keep $9")
  -- a price that isn't a round ten: $75 sold pays $70, which is less than the price
  local odd; for i, c in ipairs(DATA.cells) do if c.value == 75 and not odd then odd = tostring(i) end end
  removeFromStack(B.token); local real = was; was, v = odd, 75; STACKS[odd] = STACKS[odd] or {}; table.insert(STACKS[odd], 1, B.token); tidy(odd)
  try(75, 0, "Pay $70, keep $5"); try(79, 0, "Pay $70, keep $9"); try(80, 1, "Pay $80")
  removeFromStack(B.token); was = real; STACKS[was] = STACKS[was] or {}; table.insert(STACKS[was], 1, B.token); tidy(was); tidy(odd)
  setFace(objs[B.token], true); OPS = {}; OP = nil; openOperate(2)
end
-- the order of a turn: after harvesting, no trading, building or dealing; after paying, no harvesting
eq(ui["op_buy_1.interactable"], "false", "paid: no buying"); local n, k = counterValue(B.counter), have(B, 1); click("op_buy_1"); eq(counterValue(B.counter), n, "refused"); click("op_harv_1"); eq(have(B, 1), k, "no harvesting either"); click("op_transfer"); assert(TR ~= nil, "but it may buy a harvester from another company"); TR = nil
setFace(objs[B.token], false); OPS = {}; openOperate(2); addGoods(2, 1, 2); click("op_sell_1"); eq(counterValue(B.counter), n + 20, "trading comes first"); click("op_harv_2"); eq(ui["op_sell_1.interactable"], "false", "harvested: trading is over"); click("op_sell_1"); eq(counterValue(B.counter), n + 20, "refused"); click("op_buy_3"); eq(have(B, 3), 0, "no buying"); click("op_slot_village"); eq(counterValue(B.counter), n + 20, "no slots"); addGoods(2, 1, 1); addGoods(2, 2, 1); click("op_build_road"); eq(have(B, 1), 2, "no building"); addGoods(2, 1, -1); addGoods(2, 2, -1)
click("op_close"); openOperate(2); eq(OP.got[2], 1, "closing and opening the panel forgets nothing"); click("op_sell_1"); eq(counterValue(B.counter), n + 20, "nor lets trading start again"); click("op_undo"); eq(OP.harvested, 0, "the harvest undone"); click("op_sell_1"); eq(counterValue(B.counter), n + 40, "so trading is open again"); click("op_undo"); click("op_undo"); eq(counterValue(B.counter), n, "all undone"); addGoods(2, 1, -have(B, 1))
local before = { counterValue(A.counter), counterValue(B.counter), GOODS[1] and { table.unpack(GOODS[1]) }, GOODS[2] and { table.unpack(GOODS[2]) }, { table.unpack(STOCK) } }
-- selling the new harvest to another company, for the dividend: only what was harvested this turn, one way, at any price
do
  for _, c in ipairs({ A, B }) do setFace(objs[c.token], false) end; OPS = {}; OP = nil; setCounter(A.counter, 100); setCounter(B.counter, 500); addGoods(1, 2, 1 - have(A, 2)); local oldg = have(B, 5)
  local function tc(id) trClick(red, "-1", id) end
  openOperate(1); for _ = 1, 3 do click("op_harv_5") end; click("op_harv_2"); eq(have(A, 2), 2, "one lumber from before, one new"); click("op_div_5"); eq(OP.sold, 20, "one iron to the market"); eq(ui["op_transfer.text"], "Sell to company", "now it sells"); click("op_transfer"); trPick(red, "-1", "tr_pick_1"); assert(ui["tr_mode"]:find("sells goods from its new harvest"), ui["tr_mode"])
  for _ = 1, 5 do tc("tr_step_g5_p1"); tc("tr_step_g2_p1") end; eq(TR.n[5], 2, "the two iron left of this harvest"); eq(TR.n[2], 1, "the new lumber, not the old"); tc("tr_step_g1_m1"); eq(TR.n[1], 0, "it can't take goods"); tc("tr_step_c_p50"); eq(TR.cash, 0, "nor pay"); assert(dealProblem():find("must pay at least $1"), "nor give them away: " .. tostring(dealProblem())); tc("tr_step_h1_m1"); eq(TR.h[1], 0, "no harvesters")
  for _ = 1, 9 do tc("tr_step_c_m50") end; eq(dealProblem(), nil, "an absurd price is fine"); local bank = bankValue(); tc("tr_confirm"); eq(counterValue(B.counter), 50, "Cinder Cape pays 450"); eq(counterValue(A.counter), 100, "not into the treasury"); eq(OP.sold, 470, "into the dividend"); eq(have(B, 5), oldg + 2, "with the goods"); eq(have(A, 2), 1, "the old lumber stays"); eq(OP.got[5] + OP.got[2], 0, "nothing new left"); eq(bankValue(), bank + 450, "the bank holds it until it is paid"); eq(#OP.undo, 0, "a deal can't be undone")
  click("op_transfer"); trPick(red, "-1", "tr_pick_1"); tc("tr_step_g2_p1"); eq(TR.n[2], 0, "old goods can't be sold for the dividend"); tc("tr_cancel"); click("op_undo"); eq(OP.harvested, 4, "the harvest stands"); eq(ui["op_buy_1.interactable"], "false", "so trading stays closed")
  local r = counterValue(DATA.seats[1].counter); click("op_pay"); eq(counterValue(DATA.seats[1].counter), r + 5 * 47, "paid out to the shares"); eq(counterValue(A.counter), 100 + 47, "and one for the pool share"); eq(ui["op_transfer.text"], "Buy from company", "and then harvesters only")
  setCounter(DATA.seats[1].counter, r); for _, s in ipairs(DATA.seats) do setCounter(s.counter, 0) end; addGoods(2, 5, -2); addGoods(2, 2, -have(B, 2)); addGoods(1, 2, -have(A, 2))
end
-- one build a turn
do
  for _, c in ipairs({ A, B }) do setFace(objs[c.token], false) end; OPS = {}; OP = nil; setCounter(A.counter, 300); openOperate(1); addGoods(1, 1, 4); addGoods(1, 2, 4); local n = have(A, 1); click("op_build_road"); eq(have(A, 1), n - 1, "built"); click("op_build_road"); eq(have(A, 1), n - 1, "not twice"); eq(ui["op_need_road"], "built this turn", "says so"); click("op_slot_village"); eq(counterValue(A.counter), 300, "nor a slot"); click("op_undo"); click("op_slot_village"); eq(counterValue(A.counter), 260, "undone, so another may be chosen"); click("op_build_road"); eq(have(A, 1), n, "but only one"); click("op_undo"); addGoods(1, 1, -have(A, 1)); addGoods(1, 2, -have(A, 2))
end
setCounter(A.counter, before[1]); setCounter(B.counter, before[2]); GOODS[1], GOODS[2], STOCK = before[3], before[4], before[5]; showGoods(1); showGoods(2); showStock(); TR = nil
-- storage: what can't be kept goes back to the market for nothing, and only that
local function phase(i) objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[i].x, y = 1, z = DATA.phaseSpots[i].z } end
for i, want in ipairs({ 3, 3, 5, 5, 7, 7, 7 }) do phase(i); eq(storageNow(), want, "storage in phase " .. DATA.phaseNumbers[i]) end; phase(1)
OPS = {}; setFace(objs[B.token], true); openOperate(2); addGoods(2, 1, 3); addGoods(2, 5, 2); refreshPanels(); eq(ui["op_sell_1.text"], "Give up 1", "over: give up"); eq(ui["op_sell_3.interactable"], "false", "only what it has"); assert(ui["op_div"]:find("give up 2"), ui["op_div"]); assert(ui["op_sub"]:find("Goods: 5, may keep 3"), ui["op_sub"])
local was, s5 = counterValue(B.counter), stock(5); click("op_sell_5"); eq(have(B, 5), 1, "gave one up"); eq(stock(5), s5 + 1, "to the market"); eq(counterValue(B.counter), was, "for nothing"); click("op_undo"); eq(have(B, 5), 2, "can be taken back"); click("op_sell_5"); click("op_sell_1"); eq(goodsTotal(2), 3, "down to three"); click("op_sell_1"); eq(goodsTotal(2), 3, "and no further"); eq(ui["op_sell_1.interactable"], "false", "nothing more to give up")
assert(ui["op_sell_1.text"]:find("Sell"), "back to an ordinary, closed button"); phase(3); addGoods(2, 1, 2); refreshPanels(); eq(ui["op_sell_1.text"]:find("Give") == nil, true, "five may be kept in green"); phase(1); addGoods(2, 1, -have(B, 1)); addGoods(2, 5, -have(B, 5))
for _, c in ipairs({ A, B }) do setFace(objs[c.token], false) end; OPS = {}; OP = nil
-- transfers
local function tclick(id, who) trClick(who or red, "-1", id) end
openOperate(1); click("op_transfer"); eq(dealProblem(), "Choose a company.", "no partner yet")
eq(#dealPartners(), 1, "only the other floated company is offered"); eq(ui["tr_pick_1.text"], "CC", "labeled"); eq(ui["tr_pick_2.active"], "false", "no second button"); trPick(red, "-1", "tr_pick_2"); eq(TR.b, nil, "no such company"); trPick(red, "-1", "tr_pick_1"); eq(TR.b, 2, "picked")
eq(dealProblem(), "Nothing to transfer yet.", "empty deal")
for _ = 1, 9 do tclick("tr_step_g1_p1") end; eq(TR.n[1], have(A, 1), "can't give more than it has"); tclick("tr_step_g2_m1"); eq(TR.n[2], 0, "can't take what the other hasn't got")
assert(dealProblem():find("must pay at least"), "goods for nothing refused"); tclick("tr_step_c_m50"); eq(TR.cash, -50, "taking cash"); for _ = 1, 9 do tclick("tr_step_c_m50") end; eq(TR.cash, -counterValue(B.counter), "limited to the other's cash")
TR.n[1] = 2; TR.cash = -30; refreshPanels(); eq(dealProblem(), nil, "a proper deal")
eq(ui["tr_wa_lead"], "TW's charter → CC's charter:", "what happens, from where to where"); eq(ui["tr_wa_i1.image"], "good-brick", "brick, as a chip"); eq(ui["tr_wa_n1"], "×2", "two of them"); eq(ui["tr_wb_lead"], "", "nothing the other way")
eq(ui["tr_what_more"], "$30 moves from CC's treasury to TW's treasury.", "cash in words"); eq(ui["tr_sum"], "Ready.", "ready"); assert(ui["tr_note_a_g1"]:find("→"), "the brick row: before and after"); assert(ui["tr_after_a"]:find("cash"), "and the cash after")
-- both presidents at the table
seated = { "Red", "Blue" }; refreshPanels(); assert(ui["tr_sum"]:find("Waiting for Red and Blue to agree"), "waits for both"); assert(ui["tr_status_b"]:find("waiting"), "each side shows it")
local ca, cb, na = counterValue(A.counter), counterValue(B.counter), have(A, 1)
tclick("tr_confirm", red); assert(TR ~= nil and TR.ok.a and not TR.ok.b, "one is not enough"); eq(counterValue(A.counter), ca, "nothing moved yet"); assert(ui["tr_sum"]:find("Waiting for Blue to"), "now waits for Blue")
tclick("tr_confirm", red); assert(TR ~= nil, "Red can't confirm for Blue"); tclick("tr_confirm", { color = "Green" }); assert(TR ~= nil, "nor can a bystander")
tclick("tr_step_c_p1", red); assert(not TR.ok.a, "changing the deal clears the agreement"); tclick("tr_step_c_m1", red)
tclick("tr_confirm", blue); assert(TR ~= nil and TR.ok.b and not TR.ok.a, "Blue first is fine too"); tclick("tr_confirm", red); eq(TR, nil, "done")
eq(counterValue(A.counter), ca + 30, "cash in"); eq(counterValue(B.counter), cb - 30, "cash out"); eq(have(A, 1), na - 2, "goods out"); eq(have(B, 1), 2, "goods in, on the right charter")
-- hotseat: both presidents are the same person, so one Confirm does it
seated = { "Red", "Blue" }; PLAYERS_AT = { { color = "Red", steam_id = "me" }, { color = "Blue", steam_id = "me" } }
click("op_transfer"); trPick(red, "-1", "tr_pick_1"); tclick("tr_step_g1_p1"); tclick("tr_step_c_m1"); tclick("tr_confirm"); eq(TR, nil, "hotseat: one confirmation"); click("op_transfer"); trPick(red, "-1", "tr_pick_1"); tclick("tr_step_g1_m1"); tclick("tr_step_c_p1"); tclick("tr_confirm"); PLAYERS_AT = {}
-- the other president isn't at the table: one confirmation is enough
seated = { "Red" }; click("op_transfer"); trPick(red, "-1", "tr_pick_1"); tclick("tr_step_g1_m1"); tclick("tr_step_c_p10"); tclick("tr_confirm"); eq(TR, nil, "absent president needn't confirm"); eq(have(B, 1), 1, "goods taken back")
-- goods for goods needs no cash
click("op_transfer"); trPick(red, "-1", "tr_pick_1"); tclick("tr_step_g1_m1"); tclick("tr_step_g2_p1"); eq(dealProblem(), nil, "a swap"); tclick("tr_cancel"); eq(TR, nil, "canceled"); eq(have(B, 1), 1, "and nothing moved")
-- harvesters: only to the company operating, only after its dividend; loose and inside a deck, and the limit
local function at(c) local p = charterPoint(c, DATA.harvX, DATA.harvZ, 0.3); return { x = p[1], z = p[3] } end
local function deal(paid) OPS = {}; setFace(objs[A.token], paid); openOperate(1); TR = nil; click("op_transfer"); trPick(red, "-1", "tr_pick_1") end
obj({ type = "Card", name = "2: 2, $150", pos = { x = at(B).x, y = 2, z = at(B).z } })
deck({ "1: 1, $80", "1: 1, $80", "3: 3, $250" }, at(B)); obj({ type = "Card", name = "1: 1, $80", pos = { x = at(A).x, y = 2, z = at(A).z } })
eq(#harvestersOf(B), 4, "counted, loose and in a deck"); eq(#harvestersOf(A), 1, "and A's one"); setCounter(A.counter, 300)
deal(false); tclick("tr_step_h1_m1"); eq(TR.h[1], 0, "not before the dividend"); eq(ui["tr_row_b_h1.active"], "false", "not even shown"); tclick("tr_cancel")
deal(true); addGoods(1, 1, 1); tclick("tr_step_g1_p1"); eq(TR.n[1], 0, "no goods after it"); eq(ui["tr_row_a_g1.active"], "false", "nor shown"); eq(ui["tr_row_b_h1.active"], "true", "harvesters are"); tclick("tr_step_h1_p1"); eq(TR.h[1], 0, "it can't sell its own"); for _ = 1, 3 do tclick("tr_step_h1_m1") end; eq(TR.h[1], -2, "only the two B has")
assert(dealProblem():find("must pay at least"), "not for nothing"); tclick("tr_step_c_p1"); eq(dealProblem(), nil, "for $1"); tclick("tr_confirm"); eq(#harvestersOf(A), 3, "bought two"); eq(#harvestersOf(B), 2, "B has two left"); local left = {}; for _, h in ipairs(harvestersOf(B)) do left[#left + 1] = h.phase end; table.sort(left); eq(table.concat(left, ","), "2,3", "the right ones")
objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[4].x, y = 1, z = DATA.phaseSpots[4].z }; deal(true); tclick("tr_step_h3_m1"); tclick("tr_step_c_p1"); assert(dealProblem():find("over its harvester limit of 3"), "limit: " .. tostring(dealProblem())); tclick("tr_confirm"); assert(TR ~= nil, "refused"); tclick("tr_cancel")
objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[1].x, y = 1, z = DATA.phaseSpots[1].z }
-- a whole deck changes hands, the last card as the remainder
for _, c in ipairs({ A, B }) do for _, h in ipairs(harvestersOf(c)) do objs[h.obj.guid] = nil end end
deck({ "1: 1, $80", "1: 1, $80", "1: 1, $80" }, at(B)); deal(true)
for _ = 1, 3 do tclick("tr_step_h1_m1") end; tclick("tr_step_c_p1"); tclick("tr_confirm")
eq(#harvestersOf(B), 0, "all three left"); eq(#harvestersOf(A), 3, "all three arrived"); deal(false); tclick("tr_cancel")
-- something changes by hand while a deal is on the table
click("op_transfer"); trPick(red, "-1", "tr_pick_1"); tclick("tr_step_g1_p1"); tclick("tr_step_c_m1"); for _ = 1, have(A, 1) do goodsClick1_1(nil, "Red", true) end
assert(dealProblem():find("no longer has the goods"), "noticed"); tclick("tr_confirm"); assert(TR ~= nil, "and refused"); tclick("tr_cancel")
-- clicks while objects are still settling are ignored
BUSY = true; local m = counterValue(A.counter); openOperate(1); click("op_harv_1"); eq(have(A, 1), 0, "busy"); BUSY = false
click("op_close"); eq(OP, nil, "closed"); click("op_buy_1"); refreshPanels()
-- goods survive a save, and New Game clears them
for _, k in ipairs({ "plate", "flipPlate", "bankPlate" }) do obj({ guid = DATA[k] }) end
local kept; JSON.encode = function(x) kept = x; return "x" end
addGoods(3, 2, 4); onSave(); eq(kept.goods[3][2], 4, "saved")
local text = {}; for k, v in pairs(kept.goods) do text[tostring(k)] = v end
JSON.decode = function() return { goods = text, stock = kept.stock } end; local st = kept.stock[2]; kept.stock = { table.unpack(kept.stock) }; GOODS, STOCK = {}, { 0, 0, 0, 0, 0 }; onLoad("x"); eq(STOCK[2], st, "stock loaded"); eq(goodsOf(3, 2), 4, "loaded, though JSON made the keys text")
resetGoods(); eq(goodsOf(3, 2), 0, "cleared"); eq(objs[DATA.companies[3].charter].buttons[3].label, 0, "and shown cleared")
print("panels ok: order, trade, build, harvest, dividends, market moves, deals, harvesters, undo")
