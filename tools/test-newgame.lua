-- Offline test of tools/tts.lua: lua tools/test-newgame.lua   (needs a built print/tts/18colonizers.json)
local f = assert(io.open("print/tts/18colonizers.json")); local s = f:read("a"); f:close()
local src = assert(io.popen([[node -e 'process.stdout.write(JSON.parse(require("fs").readFileSync("print/tts/18colonizers.json","utf8")).LuaScript)']])):read("a")
-- minimal stand-ins for the TTS API
local function decode(json)
  local p = io.popen([[node -e 'const v=JSON.parse(require("fs").readFileSync(0,"utf8"));const q=x=>x===null?"nil":Array.isArray(x)?"{"+x.map(q).join(",")+"}":typeof x==="object"?"{"+Object.entries(x).map(([k,v])=>"["+JSON.stringify(k)+"]="+q(v)).join(",")+"}":JSON.stringify(x);require("fs").writeFileSync("/tmp/18c_data.lua","return "+q(v))']], "w")
  p:write(json); p:close(); return dofile("/tmp/18c_data.lua")
end
JSON = { decode = decode }
Wait = { time = function(fn) end }
local objs, taken, destroyed = {}, {}, 0
function getObjectFromGUID(g)
  if not objs[g] then
    local o = { guid = g, locked = true }
    o.setLock = function(v) o.locked = v end
    o.setPosition = function(p) o.pos = p end
    o.setRotation = function() end
    o.Counter = { setValue = function(v) o.value = v end, getValue = function() return o.value end }
    o.takeObject = function(t) taken[#taken + 1] = { bag = g, pos = t.position } end
    o.clearButtons = function() end
    o.createButton = function() end
    o.editButton = function() end
    objs[g] = o
  end
  return objs[g]
end
function getObjectsWithTag() return {} end
UI = { setAttribute = function() end, setValue = function() end }
function destroyObject() destroyed = destroyed + 1 end
function broadcastToAll() end
assert(load(src))()
for _, n in ipairs({ 3, 4, 5 }) do
  taken = {}
  _G["newGame" .. n](nil, "Red")
  local seen, count = {}, 0
  for _, g in ipairs(DATA.hexes) do
    local p = objs[g].pos; local k = string.format("%.3f,%.3f", p[1], p[3])
    assert(not seen[k], "two hexes dealt to one place"); seen[k] = true; count = count + 1
    assert(objs[g].locked, "hex left unlocked")
  end
  assert(count == 19)
  for _, sp in ipairs(DATA.spots) do assert(seen[string.format("%.3f,%.3f", sp.x, sp.z)], "a spot was left empty") end
  for gi = 1, 5 do assert(STOCK[gi] == 5, "stock of " .. gi .. " is " .. STOCK[gi]) end
  local total = bankValue()
  assert(total == 12000 - n * DATA.cash[tostring(n)], "bank is wrong: " .. total)
  for _, g in ipairs(DATA.playerCounters) do total = total + objs[g].value end
  assert(total == 12000, "money does not add up: " .. total)
  print(n .. " players ok: 19 hexes dealt, 5 of each good, money totals $" .. total)
end
