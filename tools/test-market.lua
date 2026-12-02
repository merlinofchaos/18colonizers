-- Offline test of market token stacking and flipping: lua tools/test-market.lua
local src = assert(io.popen([[node -e 'process.stdout.write(JSON.parse(require("fs").readFileSync("print/tts/18colonizers.json","utf8")).LuaScript)']])):read("a")
local function decode(json)
  local p = io.popen([[node -e 'const v=JSON.parse(require("fs").readFileSync(0,"utf8"));const q=x=>x===null?"nil":Array.isArray(x)?"{"+x.map(q).join(",")+"}":typeof x==="object"?"{"+Object.entries(x).map(([k,v])=>"["+JSON.stringify(k)+"]="+q(v)).join(",")+"}":JSON.stringify(x);require("fs").writeFileSync("/tmp/18c_data.lua","return "+q(v))']], "w")
  p:write(json); p:close(); return dofile("/tmp/18c_data.lua")
end
Time = { time = 0 }
Turns = { enable = false }
PLAYERS_AT = {}
Player = { getPlayers = function() return PLAYERS_AT end }
getSeatedPlayers = function() return {} end
UI = { setAttribute = function() end, setValue = function() end }
JSON = { decode = decode, encode = function() return "" end }
Wait = { time = function(f, t, n) if n == nil then f() end end, frames = function(f) f() end }
local objs = {}
function getObjectFromGUID(g) return objs[g] end
assert(load(src))()
for _, g in ipairs(DATA.priceTokens) do
  local o = { pos = { x = 100, y = 1, z = 100 }, rot = { x = 0, y = 0, z = 0 } }
  o.getGUID = function() return g end
  o.hasTag = function(t) return t == "price" end
  o.getPosition = function() return o.pos end
  o.getRotation = function() return o.rot end
  o.setRotation = function(r) o.rot = { x = r[1], y = r[2], z = r[3] } end
  o.setPositionSmooth = function(p) o.pos = { x = p[1], y = p[2], z = p[3] } end
  objs[g] = o
end
local T = DATA.priceTokens
local function drop(i, cell, dx, dz)
  local c = DATA.cells[cell]; objs[T[i]].pos = { x = c.x + (dx or 0), y = 3, z = c.z + (dz or 0) }
  onObjectDrop("Red", objs[T[i]])
end
local function order(cell)
  local s = {}; for _, g in ipairs(STACKS[tostring(cell)] or {}) do for i, t in ipairs(T) do if t == g then s[#s + 1] = i end end end
  return table.concat(s, ",")
end
local function eq(a, b, what) assert(a == b, what .. ": got " .. tostring(a) .. ", wanted " .. tostring(b)) end
function getObjectsWithTag(tag) local r = {}; for _, o in pairs(objs) do if o.hasTag(tag) then r[#r + 1] = o end end; return r end
local function flip(i, v) objs[T[i]].rot.z = v and 180 or 0 end
-- parring: face up, each goes under
drop(1, 20, 0.3, -0.3); drop(2, 20); drop(3, 20, -0.2, 0.2)
eq(order(20), "1,2,3", "face-up arrivals go underneath")
assert(objs[T[1]].pos.y > objs[T[2]].pos.y and objs[T[2]].pos.y > objs[T[3]].pos.y, "heights disagree with order")
for i = 1, 3 do eq(objs[T[i]].pos.x, DATA.cells[20].x, "token centred") end
drop(3, 20, 0.1); eq(order(20), "1,2,3", "face up and put back: keeps its place")
-- an OR: 1 operates and moves right, then 2, then 3. Each is flipped and lands on top.
flip(1, true); drop(1, 21); flip(2, true); drop(2, 21); flip(3, true); drop(3, 21)
eq(order(20), "", "old space emptied"); eq(order(21), "3,2,1", "operated tokens land on top")
turnAllStacks()
eq(order(21), "1,2,3", "turning the stack over restores operating order")
for i = 1, 3 do assert(not isFlipped(objs[T[i]]), "end of OR missed one") end
-- operating without moving: flipped in place or dropped back, it keeps its rank ahead of a newcomer
flip(1, true); onObjectRotate(objs[T[1]], 0, 180, "Red", 0, 0)
assert(isFlipped(objs[T[1]]) and not isFlipped(objs[T[2]]), "flipping one token flipped another")
eq(order(21), "1,2,3", "flipping in place does not reorder")
flip(4, true); drop(4, 21); eq(order(21), "4,1,2,3", "operated newcomer on top of waiting tokens")
flip(2, true); drop(2, 21); eq(order(21), "2,4,1,3", "operated without moving, dropped on top")
flip(3, true); drop(3, 21); turnAllStacks()
eq(order(21), "1,2,3,4", "stayers keep their order, the newcomer is last")
-- a company parred but not floated stays face up through an OR and is not reordered
drop(5, 30); drop(6, 30); flip(7, true); drop(7, 30); eq(order(30), "7,5,6", "operated token above unfloated ones")
turnAllStacks(); eq(order(30), "5,6,7", "unfloated companies keep their order")
-- right-click corrections and single stack
setOrder(objs[T[6]], true); eq(order(30), "6,5,7", "operates first"); setOrder(objs[T[6]], false); eq(order(30), "5,7,6", "operates last")
flipStack(nil, nil, objs[T[5]]); eq(order(30), "6,7,5", "stack turned over"); assert(isFlipped(objs[T[5]]), "turned over")
setOrder(objs[T[6]], true); eq(order(30), "7,5,6", "first in a flipped stack is the bottom")
flipStack(nil, nil, objs[T[5]]); eq(order(30), "6,5,7", "and it comes out first")
-- leaving the market, and a deleted token
objs[T[6]].pos = { x = 0, y = 1, z = -20 }; onObjectDrop("Red", objs[T[6]])
eq(order(30), "5,7", "dropped off the market"); eq(objs[T[7]].pos.y, DATA.tokenY, "stack closed up")
objs[T[5]] = nil; tidy("30"); eq(order(30), "7", "deleted token forgotten")
-- par chart: nine drops on one box fill its eight places without doubling up
local b, places = DATA.parBoxes[3], {}
for i = 1, 8 do
  local o = { pos = { x = b.x, y = 3, z = b.z }, rot = { x = 0, y = 0, z = 0 } }
  o.getGUID = function() return "par" .. i end; o.hasTag = function(t) return t == "par" end
  o.getPosition = function() return o.pos end; o.setRotation = function() end
  o.setPositionSmooth = function(p) o.pos = { x = p[1], y = p[2], z = p[3] } end
  objs["par" .. i] = o; onObjectDrop("Red", o)
  local k = o.pos.x .. "," .. o.pos.z; assert(not places[k], "two par tokens in one place"); places[k] = true
end
-- every cell claims its own centre, and no point is claimed by a cell it is not over
for i, c in ipairs(DATA.cells) do eq(cellAt({ x = c.x, z = c.z }), i, "cell centre") end
printToAll = function() end
-- rounds (no certificates on the table yet, so every company here counts as sold out)
function getObjects() return {} end
broadcastToAll = function() end
local function marker(g, p) local o = { pos = { x = p.x, y = 1, z = p.z } }; o.hasTag = function() return false end; o.getGUID = function() return g end; o.getPosition = function() return o.pos end
  o.setPosition = function(q) o.pos = { x = q[1], y = q[2], z = q[3] } end; objs[g] = o; return o end
local rm, pm = marker(DATA.roundMarker, DATA.roundSpots[1]), marker(DATA.phaseMarker, DATA.phaseSpots[1])
local function phase(i) pm.pos = { x = DATA.phaseSpots[i].x, y = 1, z = DATA.phaseSpots[i].z } end
local function go() endRound(); return roundIndex() end
eq(go(), 2, "SR to OR 1"); eq(go(), 1, "phase 1: one OR, then SR")
phase(2); go(); eq(go(), 1, "phase 2 is yellow: one OR, then SR")
phase(3); go(); eq(go(), 3, "phase 3, green: OR 1 to OR 2"); eq(go(), 1, "phase 3: then SR")
phase(5); go(); eq(go(), 3, "phase 5: OR 2"); eq(go(), 4, "phase 5: OR 3"); eq(go(), 1, "phase 5: then SR")
phase(1); go(); phase(2); eq(go(), 1, "a phase change during a one-OR set doesn't lengthen it")
phase(4); go(); phase(5); eq(go(), 3, "still two ORs"); eq(go(), 1, "and no third")
phase(7); rm.pos = { x = DATA.roundSpots[3].x, y = 1, z = DATA.roundSpots[3].z }
eq(go(), 4, "marker moved by hand: carries on from there"); eq(go(), 1, "and finishes")
flip(1, true); go(); eq(isFlipped(objs[T[1]]), true, "ending a stock round doesn't turn stacks"); go(); eq(isFlipped(objs[T[1]]), false, "ending an OR does")
-- certificates and sold-out moves
STACKS, RANK = {}, {}
local said
broadcastToAll = function(m) said = m end
local function cert(company, kind, at)
  local o = { type = kind, pos = { x = at.x, y = 2, z = at.z }, rot = { x = 0, y = 180, z = 0 }, held = 0 }
  local g = "c" .. tostring(o); o.getGUID = function() return g end; o.hasTag = function(t) return t == "cert" end
  o.getName = function() return kind == "Card" and company .. " 10%" or "" end
  o.getPosition = function() return o.pos end; o.getRotation = function() return o.rot end; o.setRotation = function() end
  o.setPositionSmooth = function(p) o.pos = { x = p[1], y = p[2], z = p[3] } end
  o.putObject = function(q) o.held = o.held + 1; objs[q.getGUID()] = nil end
  objs[g] = o; return o
end
function getObjects() local r = {}; for _, o in pairs(objs) do if o.type then r[#r + 1] = o end end; return r end
local A, B, C = DATA.companies[1], DATA.companies[2], DATA.companies[3]
local c1 = cert(A.name, "Card", { x = A.pool.x + 0.6, z = A.pool.z - 0.5 }); onObjectDrop("Red", c1)
eq(c1.pos.x, A.pool.x, "certificate centred in the pool place"); eq(c1.pos.z, A.pool.z, "and in depth")
onObjectDrop("Red", cert(A.name, "Card", { x = A.pool.x - 0.4, z = A.pool.z })); eq(c1.held, 1, "a second certificate joins the first")
local wrong = cert(B.name, "Card", { x = A.ipo.x + 0.3, z = A.ipo.z }); onObjectDrop("Red", wrong)
eq(wrong.pos.x, A.ipo.x + 0.3, "another company's certificate is left alone"); assert(said:find("not a"), "and reported")
objs[wrong.getGUID()] = nil
local away = cert(B.name, "Card", { x = -10, z = -15 }); onObjectDrop("Red", away); eq(away.pos.x, -10, "cards elsewhere are left alone")
-- A has shares in the pool, B is sold out, C has shares in the IPO, D (top row) is sold out
cert(C.name, "Deck", C.ipo)
local function cellRC(r, c) for i, x in ipairs(DATA.cells) do if x.row == r and x.col == c then return i end end end
for i, at in ipairs({ { 4, 3 }, { 4, 3 }, { 4, 3 }, { 0, 5 }, { 3, 3 } }) do
  local o = { pos = { x = 0, y = 1, z = 0 }, rot = { x = 0, y = 0, z = 0 } }
  local g = T[i]; o.getGUID = function() return g end; o.hasTag = function(t) return t == "price" end
  o.getPosition = function() return o.pos end; o.getRotation = function() return o.rot end
  o.setRotation = function(r) o.rot = { x = r[1], y = r[2], z = r[3] } end
  o.setPositionSmooth = function(p) o.pos = { x = p[1], y = p[2], z = p[3] } end
  objs[g] = o; drop(i, cellRC(at[1], at[2]))
end
rm.pos = { x = DATA.roundSpots[1].x, y = 1, z = DATA.roundSpots[1].z }
cert(DATA.companies[5].name, "Deck", DATA.companies[5].ipo)
local messages = {}; broadcastToAll = function(m) messages[#messages + 1] = m end
go()
eq(order(cellRC(4, 3)), "1,3", "companies with unsold shares stay"); eq(order(cellRC(3, 3)), "5,2", "the sold-out company moves up, under")
eq(order(cellRC(0, 5)), "4", "nothing above the top row")
assert(messages[1]:find("Cinder Cape Company %$80 to %$90"), "move announced: " .. messages[1])
eq(roundIndex(), 2, "and the OR starts")
do -- a sold-out company is held by its cap, and only by it
  local real, lv = markerLevels, {}; markerLevels = function(i) eq(i, 4, "asks about the company that moves") return lv end
  for _, i in ipairs({ 1, 2, 3, 5 }) do removeFromStack(T[i]) end
  local function again() rm.pos = { x = DATA.roundSpots[1].x, y = 1, z = DATA.roundSpots[1].z }; removeFromStack(T[4]); STACKS = {}; drop(4, cellRC(3, 4)); messages = {}; go() end
  again(); eq(order(cellRC(3, 4)), "4", "$100 to $110 without a town: held"); assert(messages[1]:find("capped: it needs a town", 1, true), messages[1])
  lv = { 1 }; again(); eq(order(cellRC(2, 4)), "4", "with a town it rises")
  markerLevels = real
end
-- presidents on top, whatever way the deck was made
local function cards(s) local r = {}; for k in s:gmatch("%S") do r[#r + 1] = { Nickname = k == "P" and "X 20% president" or "X 10%", CardID = k == "P" and 7 or 8, tag = k .. #r } end; return r end
local function show(l) if l == nil then return nil end; local s = {}; for _, c in ipairs(l) do s[#s + 1] = isPresident(c.Nickname) and "P" or "s" end; return table.concat(s, " ") end
eq(show(presidentsOnTop(cards("P s s"), false)), "s s P", "president from the bottom")
eq(show(presidentsOnTop(cards("s P s"), false)), "s s P", "from the middle")
eq(presidentsOnTop(cards("s s P"), false), nil, "already on top: deck left alone")
eq(presidentsOnTop(cards("s s s"), false), nil, "no president: left alone")
eq(presidentsOnTop(cards("P P"), false), nil, "only presidents: left alone")
eq(show(presidentsOnTop(cards("s s P"), true)), "P s s", "face down, the first card is the top")
do
  local spawned, destroyedDeck = nil, false
  local d = { type = "Deck", resting = true, is_face_down = false, data = { ContainedObjects = cards("s P s"), DeckIDs = { 8, 7, 8 }, GUID = "dk" } }
  d.getGUID = function() return "dk" end; d.hasTag = function() return true end; d.getData = function() return d.data end
  objs.dk = d
  local oldDestroy = destroyObject
  destroyObject = function(o) if o == d then destroyedDeck = true end; objs[o.getGUID()] = nil end
  spawnObjectData = function(p) spawned = p.data end
  d.held_by_color = "Red"; floatPresident("dk", 0); assert(not destroyedDeck, "a held deck must not be touched"); d.held_by_color = nil
  onObjectEnterContainer(d, { hasTag = function(t) return t == "cert" end })
  assert(destroyedDeck and spawned, "deck not rebuilt")
  eq(show(spawned.ContainedObjects), "s s P", "rebuilt order"); eq(table.concat(spawned.DeckIDs, ","), "8,8,7", "ids follow the cards"); eq(#spawned.ContainedObjects, 3, "no card lost")
  destroyObject = oldDestroy
end
-- resource market: exports, then prices
do
  destroyObject = function(o) objs[o.getGUID()] = nil end
  local lines = {}; printToAll = function(m) lines[#lines + 1] = m end
  local function index(g) for i, x in ipairs(DATA.goods) do if x == g then return i end end end
  local function setup(g, n, price)
    STOCK[index(g)] = n
    for i, s in ipairs(g.steps) do if s.price == price then marker(g.marker, s) end end
  end
  local function result(g) return STOCK[index(g)], g.steps[nearest(g.marker, g.steps)].price end
  local function case(ph, g, n, price, wantN, wantP, what)
    phase(ph); setup(g, n, price); closeMarket()
    local a, b = result(g); eq(a, wantN, what .. ": stock"); eq(b, wantP, what .. ": price")
  end
  local G = DATA.goods[1]
  for _, g in ipairs(DATA.goods) do setup(g, 5, 20) end
  case(1, G, 5, 25, 5, 25, "yellow, $25 is over the ceiling"); case(1, G, 5, 20, 4, 20, "yellow exports 1 at $20")
  case(1, G, 5, 10, 3, 10, "yellow exports 2 at $10")
  case(1, G, 3, 15, 2, 20, "yellow exports 1 at $15, then short: up")
  case(3, G, 10, 20, 7, 20, "green exports 3 at $20; 7 left is not a glut")
  case(3, G, 11, 20, 8, 15, "green, 8 left: down"); case(2, G, 10, 20, 9, 15, "the 2s are yellow: 1 at $20")
  case(4, G, 9, 25, 9, 20, "green ceiling is $20; a glut still falls")
  case(5, G, 4, 25, 0, 35, "brown exports what there is, and none left is up two")
  case(7, G, 30, 10, 5, 10, "brown exports 25 at $10"); case(7, G, 18, 10, 0, 20, "or all there is, and then there is none: up two"); case(5, G, 18, 20, 6, 20, "12 at $20"); case(5, G, 40, 30, 40, 20, "none over the ceiling of $25, and 15 or more falls two")
  case(1, G, 0, 40, 0, 40, "cannot rise past the top"); case(1, G, 20, 10, 18, 10, "cannot fall past the bottom")
  for _, k in ipairs({ { 0, 35 }, { 1, 30 }, { 2, 30 }, { 3, 25 }, { 7, 25 }, { 8, 20 }, { 14, 20 }, { 15, 15 }, { 40, 15 } }) do case(1, G, k[1], 25, k[1], k[2], k[1] .. " left") end; case(1, G, 0, 35, 0, 40, "two steps stop at the top"); case(1, G, 22, 15, 21, 10, "and at the bottom")
  local other = DATA.goods[2]; setup(other, 5, 25); case(1, G, 5, 10, 3, 10, "one good's exports"); eq(STOCK[2], 5, "leave the others alone")
  lines = {}; rm.pos = { x = DATA.roundSpots[1].x, y = 1, z = DATA.roundSpots[1].z }; go(); eq(#lines, 0, "starting the first OR doesn't move the market")
  phase(2); lines = {}; SET_ORS = 2; go(); eq(#lines, 5, "ending OR 1 moves it, before OR 2")
  lines = {}; go(); eq(#lines, 5, "and so does ending the last OR, before the stock round")
end
print("market tokens ok: " .. #DATA.cells .. " cells, stacking, order, flipping, par chart, rounds, certificates, sold-out moves, presidents, exports and prices")
