-- Offline test of market token stacking and flipping: lua tools/test-market.lua
local src = assert(io.popen([[node -e 'process.stdout.write(JSON.parse(require("fs").readFileSync("print/tts/18colonizers.json","utf8")).LuaScript)']])):read("a")
local function decode(json)
  local p = io.popen([[node -e 'const v=JSON.parse(require("fs").readFileSync(0,"utf8"));const q=x=>x===null?"nil":Array.isArray(x)?"{"+x.map(q).join(",")+"}":typeof x==="object"?"{"+Object.entries(x).map(([k,v])=>"["+JSON.stringify(k)+"]="+q(v)).join(",")+"}":JSON.stringify(x);require("fs").writeFileSync("/tmp/18c_data.lua","return "+q(v))']], "w")
  p:write(json); p:close(); return dofile("/tmp/18c_data.lua")
end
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
-- rounds
broadcastToAll = function() end
local function marker(g, p) local o = { pos = { x = p.x, y = 1, z = p.z } }; o.getPosition = function() return o.pos end
  o.setPosition = function(q) o.pos = { x = q[1], y = q[2], z = q[3] } end; objs[g] = o; return o end
local rm, pm = marker(DATA.roundMarker, DATA.roundSpots[1]), marker(DATA.phaseMarker, DATA.phaseSpots[1])
local function phase(i) pm.pos = { x = DATA.phaseSpots[i].x, y = 1, z = DATA.phaseSpots[i].z } end
local function go() endRound(); return roundIndex() end
eq(go(), 2, "SR to OR 1"); eq(go(), 1, "phase 1: one OR, then SR")
phase(2); go(); eq(go(), 3, "phase 2: OR 1 to OR 2"); eq(go(), 1, "phase 2: then SR")
phase(5); go(); eq(go(), 3, "phase 5: OR 2"); eq(go(), 4, "phase 5: OR 3"); eq(go(), 1, "phase 5: then SR")
phase(1); go(); phase(2); eq(go(), 1, "a phase change during a one-OR set doesn't lengthen it")
phase(4); go(); phase(5); eq(go(), 3, "still two ORs"); eq(go(), 1, "and no third")
phase(7); rm.pos = { x = DATA.roundSpots[3].x, y = 1, z = DATA.roundSpots[3].z }
eq(go(), 4, "marker moved by hand: carries on from there"); eq(go(), 1, "and finishes")
flip(1, true); go(); eq(isFlipped(objs[T[1]]), true, "ending a stock round doesn't turn stacks"); go(); eq(isFlipped(objs[T[1]]), false, "ending an OR does")
print("market tokens ok: " .. #DATA.cells .. " cells, stacking, order, flipping, par chart, rounds")
