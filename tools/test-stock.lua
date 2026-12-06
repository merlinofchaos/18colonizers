-- Offline test of money, the stock round and New Game, on a simulated table built from the real starting pieces:
--   lua tools/test-stock.lua
local src = assert(io.popen([[node -e 'process.stdout.write(JSON.parse(require("fs").readFileSync("print/tts/18colonizers.json","utf8")).LuaScript)']])):read("a")
local function decode(json)
  local p = io.popen([[node -e 'const v=JSON.parse(require("fs").readFileSync(0,"utf8"));const q=x=>x===null?"nil":Array.isArray(x)?"{"+x.map(q).join(",")+"}":typeof x==="object"?"{"+Object.entries(x).map(([k,v])=>"["+JSON.stringify(k)+"]="+q(v)).join(",")+"}":JSON.stringify(x);require("fs").writeFileSync("/tmp/18c_data.lua","return "+q(v))']], "w")
  p:write(json); p:close(); return dofile("/tmp/18c_data.lua")
end
JSON = { decode = decode, encode = function() return "" end }
local now, timers = 0, {}
Wait = { time = function(f, t, n) if n == nil then timers[#timers + 1] = { at = now + (t or 0), f = f, n = #timers } end end, frames = function(f, k) timers[#timers + 1] = { at = now + (k or 1) / 60, f = f, n = #timers } end }
local function settleTable()
  local guard = 0
  while #timers > 0 do
    table.sort(timers, function(a, b) if a.at ~= b.at then return a.at < b.at end return a.n < b.n end)
    local t = table.remove(timers, 1); now = t.at; t.f(); guard = guard + 1; assert(guard < 5000, "timers never finish")
  end
end
local ui, said = {}, {}
UI = { setAttribute = function(id, k, v) ui[id .. "." .. k] = v end, setValue = function(id, v) ui[id] = v end }
printToAll = function(m) said[#said + 1] = m end
broadcastToAll = printToAll
local seated = {}
getSeatedPlayers = function() return seated end
Turns = { enable = false }
local steam, names = {}, {}
Player = { getPlayers = function() local r = {}; for _, c in ipairs(seated) do r[#r + 1] = { color = c, steam_id = steam[c] or c, steam_name = names[c] } end return r end }
local function heard(s) for _, m in ipairs(said) do if m:find(s, 1, true) then return true end end return false end

local objs, uid = {}, 0
function getObjectFromGUID(g) return objs[g] end
function getObjects() local r = {}; for _, o in pairs(objs) do r[#r + 1] = o end; table.sort(r, function(a, b) return a.guid < b.guid end); return r end
function getObjectsWithTag(t) local r = {}; for _, o in ipairs(getObjects()) do if o.hasTag(t) then r[#r + 1] = o end end; return r end
function destroyObject(o) objs[o.guid] = nil end
local spawn
local function v(p) return { x = p.x or p[1], y = p.y or p[2], z = p.z or p[3] } end
spawn = function(d)
  uid = uid + 1
  local f = { guid = d.GUID, data = d, name = d.Nickname, type = ({ Card = "Card", Deck = "Deck", HandTrigger = "Hand" })[d.Name] or d.Name, locked = d.Locked, buttons = {}, is_face_down = false, resting = true }
  if f.guid == nil or objs[f.guid] then f.guid = "n" .. uid end
  local t = d.Transform
  f.pos = { x = t.posX, y = t.posY, z = t.posZ }; f.rot = { x = t.rotX, y = t.rotY, z = t.rotZ }
  f.getGUID = function() return f.guid end; f.getName = function() return f.name end
  f.desc = d.Description or ""; f.getDescription = function() return f.desc end; f.setDescription = function(s) f.desc = s end
  f.hasTag = function(x) for _, k in ipairs(d.Tags or {}) do if k == x then return true end end return false end
  f.getPosition = function() return v(f.pos) end; f.setPosition = function(p) f.pos = v(p) end; f.setPositionSmooth = function(p) f.pos = v(p) end
  f.getRotation = function() return f.rot end; f.setRotation = function(r) f.rot = v(r) end; f.setLock = function(x) f.locked = x end; f.getLock = function() return f.locked end
  f.getScale = function() return { x = t.scaleX, y = t.scaleY, z = t.scaleZ } end; f.setScale = function(k) t.scaleX, t.scaleY, t.scaleZ = k[1], k[2], k[3] end
  f.clearButtons = function() f.buttons = {} end; f.createButton = function(b) f.buttons[#f.buttons + 1] = b end
  f.editButton = function(b) assert(f.buttons[b.index + 1], "no button " .. b.index); for k, x in pairs(b) do f.buttons[b.index + 1][k] = x end end
  f.addContextMenuItem = function() f.menu = (f.menu or 0) + 1 end; f.clearContextMenu = function() f.menu = 0 end
  f.getData = function() if f.cards then f.data.ContainedObjects = { table.unpack(f.cards) } end return f.data end
  if f.type == "Deck" then
    f.cards = {}
    for i, c in ipairs(d.ContainedObjects) do f.cards[i] = c end
    f.getObjects = function() local r = {}; for i, c in ipairs(f.cards) do r[i] = { nickname = c.Nickname, guid = c.GUID } end return r end
    f.takeObject = function(p)
      assert(objs[f.guid] == f, "took from a deck that is gone")
      local k = #f.cards
      for i, c in ipairs(f.cards) do if c.GUID == p.guid then k = i end end
      local c = table.remove(f.cards, k)
      c.Transform.posX, c.Transform.posY, c.Transform.posZ = f.pos.x, f.pos.y + 1, f.pos.z
      local o = spawn(c)
      onObjectLeaveContainer(f, o)
      if p.position then o.pos = v(p.position) end
      if #f.cards == 1 then local r = f.cards[1]; r.Transform.posX, r.Transform.posY, r.Transform.posZ = f.pos.x, f.pos.y, f.pos.z; f.remainder = spawn(r); objs[f.guid] = nil end
      return o
    end
  end
  f.putObject = function(q)
    assert(not q.locked, "put a locked card into a pile")
    local into = f
    if f.type == "Card" then
      local nd = { Name = "Deck", Nickname = "", Tags = f.hasTag("cert") and { "cert" } or {}, Transform = { posX = f.pos.x, posY = f.pos.y, posZ = f.pos.z, rotX = 0, rotY = 180, rotZ = 0, scaleX = 1, scaleY = 1, scaleZ = 1 }, ContainedObjects = { f.data } }
      f.data.GUID = f.guid; objs[f.guid] = nil; into = spawn(nd)
    end
    for _, c in ipairs(q.type == "Deck" and q.cards or { q.data }) do if q.type == "Card" then c.GUID = q.guid end; into.cards[#into.cards + 1] = c end
    objs[q.guid] = nil
    into.data.ContainedObjects = into.cards
    onObjectEnterContainer(into, q)
    return into
  end
  f.remainder = nil
  objs[f.guid] = f
  return f
end
Time = setmetatable({}, { __index = function() return now end })
local spawned, cache = 0, {}
spawnObjectJSON = function(p)
  spawned = spawned + 1
  Wait.time(function()
    cache[p.json] = cache[p.json] or decode(p.json)
    local function copy(x) if type(x) ~= "table" then return x end local r = {}; for k, y in pairs(x) do r[k] = copy(y) end return r end
    p.callback_function(spawn(copy(cache[p.json])))
  end, 0.35)
end
spawnObjectData = function(p) Wait.time(function() spawn(p.data) end, 0.35) end -- a spawned object takes time to exist
assert(load(src))()
REAL_TURN_PROBLEM = turnProblem; turnProblem = function() return nil end -- these companies needn't buy harvesters; test-harvest.lua checks that
HOME_RULE = false
TRADE_FIRST, NO_REBUY, CERT_SALE = false, false, false -- each has its own test
SELL_FIRST = false
NO_FIRST_SALES = false -- these tests sell whenever they like; the rule has its own test
ONE_PURCHASE = false -- and buy as fast as they like; that rule has its own test
SKIP_AUCTION = true -- most of these tests start at the stock round; the auction has its own below
local save = decode(assert(io.popen([[node -e 'const s=JSON.parse(require("fs").readFileSync("print/tts/18colonizers.json","utf8"));process.stdout.write(JSON.stringify(s.ObjectStates))']])):read("a"))
for _, d in ipairs(save) do spawn(d) end
onLoad("")
settleTable()

local function eq(a, b, what) if a ~= b then error(what .. ": got " .. tostring(a) .. ", wanted " .. tostring(b), 2) end end
local function total() local n = bankValue(); for _, k in ipairs(moneyParties()) do if k ~= "bank" then n = n + counterValue(k) end end return n end
local function cash(s) return counterValue(DATA.seats[s].counter) end
local function co(i) return counterValue(DATA.companies[i].counter) end
local function sh(s, c) return (sharesWhere(DATA.companies[c], function(p) local q = DATA.seats[s]; return math.abs(p.x - q.x) <= q.w / 2 and math.abs(p.z - q.z) <= q.d / 2 end)) end
local function where(i, kind) local c = DATA.companies[i]; return (sharesWhere(c, function(p) return inSlot(p, c[kind]) end)) end
local function pileAt(p, c) for _, o in ipairs(getObjects()) do if (o.type == "Card" or o.type == "Deck") and o.hasTag("cert") and math.abs(o.pos.x - p.x) < 1 and math.abs(o.pos.z - p.z) < 0.8 then return o end end end
local function seatPoint(s) return { x = DATA.seats[s].x + 1, z = DATA.seats[s].z - 4 } end
-- drag the top card of a pile (or the card itself) and let go at a point
local function drag(from, to)
  local o = pileAt(from); assert(o, "nothing to drag")
  if o.type == "Deck" then local top = o.getObjects()[#o.cards]; o = o.takeObject({ guid = top.guid }) end
  onObjectPickUp("Red", o); o.pos = { x = to.x, y = 3, z = to.z }; onObjectDrop("Red", o); settleTable(); return o
end
-- pars are chosen by their place among 60, 65, 70, 75, 80, 90, 100, whatever the least is now
local PARS = { 60, 65, 70, 75, 80, 90, 100 }
local function choose(k)
  if PEND ~= nil and (PEND.kind == "par" or PEND.kind == "freepar") then
    for i, b in ipairs(DATA.pars) do if b.value == PARS[k] then k = i; break end end
  end
  local s = askSeat(PEND); sdClick({ color = s and DATA.seats[s].color or "Red" }, "-1", "sd_opt_" .. k); settleTable()
end
local function cancel() local s = askSeat(PEND); sdClick({ color = s and DATA.seats[s].color or "Red" }, "-1", "sd_cancel"); settleTable() end
local function open() return ui["sd.active"] == "true" end
local function home(s, c) return certHome(s, c, false) end
local function homeP(s, c) return certHome(s, c, true) end
local function dump(c, s) drag(homeP(s, c), DATA.companies[c].pool) end
local function buy(c, s, kind) drag(DATA.companies[c][kind or "ipo"], seatPoint(s)); assert(open(), "no question asked: " .. tostring(said[#said])); choose(1) end
local function sell(c, s) drag(home(s, c), DATA.companies[c].pool) end
local function everything() for i, c in ipairs(DATA.companies) do local n = where(i, "ipo") + where(i, "pool"); for s = 1, 5 do n = n + sh(s, i) end; eq(n, 10, c.name .. "'s shares") end; eq(total(), 12000, "money") end
local function noneLocked() for _, o in ipairs(getObjects()) do if o.type == "Card" or o.type == "Deck" then assert(not o.locked, "a certificate was left locked") end end end

-- New Game: everything comes back, once
local count = #getObjects()
newGame(firstSeats(4)); settleTable()
eq(spawned, #DATA.companies + #DATA.harvesters, "only decks are respawned: one of certificates per company, and of harvesters"); local took = tonumber(said[#said]:match("Ready in ([%d.]+)")); assert(took and took < 0.6, "setup should follow the last piece, took " .. tostring(took))
eq(#getObjects(), count, "same number of pieces"); everything()
for s = 1, 4 do eq(cash(s), 600, "starting cash") end; eq(cash(5), 0, "nobody in seat 5"); eq(bankValue(), 9600, "bank")
for gi, want in ipairs({ 9, 5, 7, 7, 0 }) do eq(STOCK[gi], want, "opening stock") end
for gi, want in ipairs({ 15, 20, 20, 25, 25 }) do local g = DATA.goods[gi]; eq(g.steps[nearest(g.marker, g.steps)].price, want, g.name .. " starts by rarity") end
local TWc = getObjectFromGUID(DATA.companies[1].charter); assert(TWc and #TWc.buttons == 7, "charter buttons: " .. (TWc and #TWc.buttons or "no charter"))

-- money: only ever transfers
local function mp(id) mpClick({ color = "Red" }, "-1", id) end
openMoney("pl:Red"); mp("mp_step_p100"); mp("mp_step_p10"); eq(XFER.amount, 110, "amount"); mp("mp_to_3"); mp("mp_go"); eq(cash(1), 490, "Red pays"); eq(cash(2), 710, "Blue gets it"); eq(total(), 12000, "total"); eq(XFER, nil, "closed")
openMoney("pl:Blue"); for _ = 1, 12 do mp("mp_step_p100") end; eq(XFER.amount, 710, "can't give more than it has"); mp("mp_to_3"); mp("mp_go"); eq(cash(2), 710, "can't pay itself"); mp("mp_clear"); mp("mp_to_2"); mp("mp_go"); eq(cash(2), 710, "nothing is not a transfer"); mp("mp_cancel")
openMoney("pl:Blue"); mp("mp_step_p100"); mp("mp_step_p10"); mp("mp_to_2"); mp("mp_go"); eq(cash(1), 600, "paid back"); openMoney("bank"); mp("mp_step_p50"); mp("mp_to_7"); mp("mp_go"); eq(co(1), 50, "bank pays a company"); eq(TWc.buttons[7].label, "$50", "shown on its charter")
do local before = cash(1); openMoney("pl:Red"); mp("mp_step_p10"); mp("mp_to_3"); eq(cash(1), before, "choosing who gets it moves nothing yet"); assert(ui["mp_what"]:find("$10 moves from"), ui["mp_what"]); mp("mp_cancel") end
openMoney("co:TW"); mp("mp_step_p50"); mp("mp_to_1"); mp("mp_go"); eq(co(1), 0, "and back to the bank"); eq(bankValue(), 9600, "bank")
eq(getObjectFromGUID(DATA.seats[1].plate).buttons[1].label, "Red\n$600", "shown on Red's plate")

-- par: the charter and everything on it goes to the area, tokens to their places
local riders = 0; for _, o in ipairs(getObjects()) do if o.hasTag("marker") and onCharter(DATA.companies[1], o.pos) then riders = riders + 1 end end; eq(riders, 4, "four markers on the charter")
drag(DATA.companies[1].ipo, seatPoint(1)); assert(open(), "par question"); eq(#DATA.pars, 6, "six pars"); eq(ui["sd_opt_1.text"], "$65 ($130)\nup to 9 shares", "from 65: its cost, and the shares Red's $600 buys"); eq(ui["sd_opt_6.text"], "$100 ($200)\nup to 6 shares", "to 100"); eq(ui["sd_opt_6.color"], "#3d7a4f", "6 floats it alone"); eq(ui["sd_opt_6.interactable"], "true", "can afford 100")
local held = PEND.o; assert(objs[held].locked, "held in the air while the question is open")
cancel(); eq(where(1, "ipo"), 10, "canceled: back in the IPO"); eq(cash(1), 600, "nothing paid"); eq(PAR[1], nil, "not parred"); assert(not open(), "closed"); noneLocked()
drag(DATA.companies[1].ipo, seatPoint(1)); choose(5); eq(PAR[1], 80, "par 80"); eq(cash(1), 440, "paid twice par"); eq(sh(1, 1), 2, "has 20%"); everything(); noneLocked()
eq(DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].value, 80, "token on the market"); assert(DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].par, "on the par space")
-- the par disc: a 75|80 disc, flipped to 80, on Tidewater's par spot
local pd = parDiscAt(1); assert(pd, "a par disc on the par spot"); eq(parShown(pd), 80, "it shows 80"); assert(isFlipped(pd), "80 is the back of 75|80")
do local in75 = false; for _, d in ipairs(DATA.parDiscs) do for _, g in ipairs(d.guids) do if g == pd.getGUID() then in75 = d.values[1] == 75 end end end; assert(in75, "from the 75|80 discs") end
eq(math.abs(pd.pos.x - DATA.companies[1].parSpot.x) < 0.01 and math.abs(pd.pos.z - DATA.companies[1].parSpot.z) < 0.01, true, "centered on the spot")
do -- another company at 80 takes another disc; re-placing one company's par swaps its disc and sends the old one home
  local a = placeParDisc(2, 80); assert(a and a ~= pd, "a second disc"); eq(parShown(a), 80, "also 80"); eq(parDiscAt(1), pd, "Tidewater's disc stays")
  local b = placeParDisc(2, 65); eq(parShown(b), 65, "now 65"); assert(not isFlipped(b), "65 is face up"); eq(parDiscAt(2), b, "on its spot")
  if a ~= b then assert(math.abs(a.pos.x - DATA.companies[2].parSpot.x) > 0.5, "the 80 went home") end
  homeParDisc(b); eq(parDiscAt(2), nil, "home again")
  local used = {}; for k = 3, #DATA.companies do local o = placeParDisc(k, 100); assert(o and not used[o], "eight 90|100 discs go round"); used[o] = true; eq(parShown(o), 100, "100") end
  for k = 3, #DATA.companies do homeParDisc(parDiscAt(k)) end
end
TWc = objs[DATA.companies[1].charter]; local s1 = DATA.seats[1]; assert(math.abs(TWc.pos.x - s1.x) < s1.w / 2 and math.abs(TWc.pos.z - s1.z) < s1.d / 2 and TWc.locked, "charter in Red's area, locked")
riders = 0; for _, o in ipairs(getObjects()) do if o.hasTag("marker") and onCharter(DATA.companies[1], o.pos) then riders = riders + 1 end end; eq(riders, 4, "its markers came too")
eq(co(1), 0, "not floated yet"); eq(FLOATED[1], nil, "not floated")
-- a company not started can't be bought
local C2 = DATA.companies[2]
do local d = pileAt(C2.ipo); local o = d.takeObject({ guid = d.getObjects()[1].guid }); onObjectPickUp("Red", o); o.pos = { x = seatPoint(2).x, y = 3, z = seatPoint(2).z }; onObjectDrop("Red", o); settleTable()
  assert(not open(), "no question"); assert(heard("hasn't been started"), "explained"); eq(where(2, "ipo"), 10, "sent back") end
noneLocked()
-- buying from the IPO at par, and floating at 60%
buy(1, 1); eq(cash(1), 360, "IPO share at par"); buy(1, 2); buy(1, 2); eq(cash(2), 440, "Blue bought two"); eq(co(1), 0, "50% isn't enough"); buy(1, 3); eq(co(1), 800, "floated: ten times par"); assert(FLOATED[1], "marked"); everything(); noneLocked()
buy(1, 3); eq(co(1), 800, "floats only once")
eq(sh(1, 1) .. sh(2, 1) .. sh(3, 1), "322", "holdings"); eq(where(1, "ipo"), 3, "left in the IPO")
-- the certificates of one company pile up in one place, the president on top
local p = pileAt(homeP(1, 1)); eq(p.type, "Card", "the president lies by itself"); assert(isPresident(p.name), "and is the president"); p = pileAt(home(1, 1)); assert(not isPresident(p.name), "ordinary shares beside it"); p = pileAt(home(2, 1)); eq(p.type, "Deck", "piled"); eq(#p.cards, 2, "two in the pile")
-- canceling a purchase
drag(DATA.companies[1].ipo, seatPoint(4)); cancel(); eq(where(1, "ipo"), 3, "back in the IPO"); eq(cash(4), 600, "not charged"); noneLocked()
-- selling: price falls a space a share, the pool pays
local function offers() local r = {}; for k = 1, 7 do if ui["sd_opt_" .. k .. ".active"] == "true" then r[#r + 1] = ui["sd_opt_" .. k .. ".text"] end end return table.concat(r, " | ") end
local before = cash(3); sell(1, 3); assert(open(), "asked"); eq(offers(), "1 for $80 | 2 for $160", "as many as it has"); choose(1); eq(cash(3), before + 80, "paid the price before the fall"); eq(where(1, "pool"), 1, "in the pool"); eq(DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].value, 75, "price fell"); everything(); noneLocked()
-- buying from the pool at the market price, not par
before = cash(4); buy(1, 4, "pool"); eq(cash(4), before - 75, "market price"); eq(where(1, "pool"), 0, "pool emptied"); everything()
-- IPO shares still cost par
before = cash(4); buy(1, 4); eq(cash(4), before - 80, "par, though the market says 75")
-- presidency passes when someone has more: Blue goes to 40% against Red's 30%
buy(1, 2); eq(sh(2, 1), 3, "Blue 30%: a tie doesn't change it"); eq(presidentOf(DATA.companies[1]), "Red", "still Red"); buy(1, 2)
eq(sh(2, 1), 4, "Blue 40%"); eq(presidentOf(DATA.companies[1]), "Blue", "Blue takes over"); eq(sh(1, 1), 3, "Red keeps 30%"); everything(); noneLocked(); assert(heard("Blue becomes president"), "announced")
TWc = objs[DATA.companies[1].charter]; assert(math.abs(TWc.pos.x - DATA.seats[2].x) < DATA.seats[2].w / 2, "the charter followed"); riders = 0; for _, o in ipairs(getObjects()) do if o.hasTag("marker") and onCharter(DATA.companies[1], o.pos) then riders = riders + 1 end end; eq(riders, 4, "with its markers")
assert(isPresident(pileAt(homeP(2, 1)).name), "Blue has the president in its spot"); eq(pileAt(homeP(1, 1)), nil, "Red no longer does"); eq(#pileAt(home(1, 1)).cards, 3, "Red has three ordinary shares"); eq(#pileAt(home(2, 1)).cards, 2, "Blue has two")
-- the president's certificate can be given up: Blue sells its other shares down, then dumps
-- an ordinary share can be picked up and sold though its owner is president
sell(1, 2); choose(1)
eq(sh(2, 1), 3, "Blue down to 30%"); eq(presidentOf(DATA.companies[1]), "Blue", "a tie keeps the president")
local fallFrom = tonumber((stackOf(DATA.companies[1].token))); before = cash(2); local price = DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].value
dump(1, 2); eq(offers(), "1 for $" .. price .. " | 2 for $" .. 2 * price .. " | 3 for $" .. 3 * price, "dragging the president's certificate offers everything"); assert(ui["sd_body"]:find("Selling more than 1 makes Red president", 1, true), ui["sd_body"]); cancel(); eq(presidentOf(DATA.companies[1]), "Blue", "canceled"); eq(sh(2, 1), 3, "kept"); noneLocked()
sell(1, 2); eq(offers(), "1 for $" .. price .. " | 2 for $" .. 2 * price .. " | 3 for $" .. 3 * price, "and so does dragging an ordinary one"); choose(2)
eq(cash(2), before + 2 * price, "two shares sold"); eq(presidentOf(DATA.companies[1]), "Red", "Red takes over"); eq(sh(2, 1), 1, "Blue has 10% left"); eq(where(1, "pool"), 3, "pool 30%"); everything(); noneLocked()
-- two shares sold at once fall two spaces (the dump above sold two from $75: 70 and then 65)
eq(DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].row, DATA.cells[fallFrom].row + 2, "one space for each share")
-- limits: the pool holds at most half
sell(1, 4); choose(1); sell(1, 4); choose(1); eq(where(1, "pool"), 5, "pool 50%"); local s = sh(2, 1); sell(1, 2); assert(not open(), "refused"); assert(heard("at most 50%"), "explained"); eq(sh(2, 1), s, "sent back"); everything(); noneLocked()
-- nobody to take over
newGame(firstSeats(3)); settleTable(); eq(PAR[1], nil, "New Game forgets pars"); eq(next(STACKS), nil, "and the market"); eq(where(1, "ipo"), 10, "and puts the certificates back"); everything(); for k = 1, 3 do eq(cash(k), 800, "three players") end
drag(DATA.companies[3].ipo, seatPoint(1)); choose(1); dump(3, 1); assert(not open(), "refused"); assert(heard("Nobody else has 20%"), "explained"); eq(sh(1, 3), 2, "kept"); everything(); noneLocked()
-- selling: a certificate dropped anywhere on the shares board goes to its own company's pool
do
  newGame(firstSeats(4)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(1); buy(1, 1); buy(1, 1); FIRST_SR = false
  local before = cash(1)
  drag(certHome(1, 1, false), DATA.companies[3].ipo); assert(open(), "another company's IPO: still a sale"); choose(1)
  eq(where(1, "pool"), 1, "into its own pool"); eq(where(3, "ipo"), 10, "not the other company's"); assert(cash(1) > before, "paid")
  local b = DATA.sharesBoard
  drag(certHome(1, 1, false), { x = b.x + b.w / 2 - 0.3, z = b.z + b.d / 2 - 0.3 }); assert(open(), "a corner of the board: still a sale"); choose(1)
  eq(where(1, "pool"), 2, "into its own pool again")
end
-- a company started at a par price another company's token is already on goes under it (rule 4.2.3)
do
  newGame(firstSeats(4)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(1); settleTable()
  drag(DATA.companies[2].ipo, seatPoint(2)); choose(1); settleTable()
  local a, b = objs[DATA.companies[1].token], objs[DATA.companies[2].token]
  eq(stackOf(a.guid), stackOf(b.guid), "the same par space")
  assert(b.pos.y < a.pos.y, "the new company's token is underneath: " .. b.pos.y .. " vs " .. a.pos.y)
end
-- hovering a certificate shows what it is worth: IPO at par, everywhere else at the market price
do
  newGame(firstSeats(4)); settleTable(); setCounter("pl:Red", 3000)
  local function tip(p) local best; for _, o in ipairs(getObjects()) do if (o.type == "Card" or o.type == "Deck") and certInfo(o) and math.abs(o.pos.x - p.x) < 1 and math.abs(o.pos.z - p.z) < 1 then best = o end end onObjectHover("Red", best); return best.desc end
  eq(tip(DATA.companies[1].ipo), "Not started: no par price yet.", "before its par")
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(1); local par = PAR[1]
  assert(tip(DATA.companies[1].ipo):find("^IPO price: %$" .. par .. " a share; 8 shares here"), "IPO: par, and the pile: " .. tip(DATA.companies[1].ipo))
  local m = DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].value
  eq(tip(certHome(1, 1, true)), "Market price: $" .. m .. " a share; 2 shares here, $" .. 2 * m .. ".", "a player's: the market price")
end
-- a whole holding at once, all at one price, presidency and all
do
  newGame(firstSeats(4)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(7); for _ = 1, 3 do buy(1, 1) end; for _ = 1, 3 do buy(1, 2) end; eq(sh(1, 1) .. sh(2, 1), "53", "Red 50%, Blue 30%")
  local k = tonumber((stackOf(DATA.companies[1].token))); local a = cash(1); sell(1, 1); eq(offers(), "1 for $100 | 2 for $200 | 3 for $300 | 4 for $400 | 5 for $500", "all five"); choose(5)
  eq(cash(1), a + 500, "full value for all five"); eq(sh(1, 1), 0, "sold out"); eq(where(1, "pool"), 5, "in the pool"); eq(presidentOf(DATA.companies[1]), "Blue", "Blue is president"); eq(sh(2, 1), 3, "with 30%"); eq(DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].row, DATA.cells[k].row + 5, "down five spaces, afterward"); everything(); noneLocked()
  sell(1, 2); assert(not open(), "pool full"); assert(heard("at most 50%"), "explained"); eq(sh(2, 1), 3, "kept")
  -- dragging the pile itself sells the pile, no more and no less
  buy(1, 3, "pool"); buy(1, 3, "pool"); buy(1, 3, "pool"); local pl = pileAt(home(3, 1)); eq(#pl.cards, 3, "a pile of three"); a = cash(3); local price = DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].value
  onObjectPickUp("Green", pl); pl.pos = { x = DATA.companies[1].pool.x, y = 3, z = DATA.companies[1].pool.z }; onObjectDrop("Green", pl); settleTable(); eq(offers(), "3 for $" .. 3 * price, "the pile"); choose(1); eq(cash(3), a + 3 * price, "sold together"); eq(sh(3, 1), 0, "all gone"); eq(where(1, "pool"), 5, "pool"); everything(); noneLocked()
  -- room in the pool is the limit
  buy(1, 3, "pool"); buy(1, 4, "pool"); buy(1, 4, "pool"); a = cash(2); sell(1, 2); eq(offers():gsub("%$%d+", "$"), "1 for $ | 2 for $ | 3 for $", "Blue has three and there is room for three, Yellow being able to take over"); cancel(); buy(1, 3, "pool"); buy(1, 3, "ipo"); sell(1, 3); eq(offers():gsub("%$%d+", "$"), "1 for $ | 2 for $ | 3 for $", "Green's own three"); cancel(); everything(); noneLocked()
end
do -- more shares than the pool has room for; and the president's certificate dragged to sell an ordinary share
  newGame(firstSeats(3)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(7); for _ = 1, 4 do buy(1, 1) end; for _ = 1, 2 do buy(1, 2) end; sell(1, 1); choose(3); eq(sh(1, 1) .. where(1, "pool"), "33", "Red 30%, pool 30%")
  sell(1, 1); eq((offers():gsub("%$%d+", "$")), "1 for $ | 2 for $", "three held, room for two"); cancel()
  dump(1, 1); eq((offers():gsub("%$%d+", "$")), "1 for $ | 2 for $", "the same from the president's certificate"); choose(1); eq(presidentOf(DATA.companies[1]), "Red", "an ordinary share was sold"); eq(sh(1, 1), 2, "and 20% kept"); eq(where(1, "pool"), 4, "pool 40%"); assert(isPresident(pileAt(homeP(1, 1)).name), "the certificate is back in its place"); everything(); noneLocked()
end
newGame(firstSeats(3)); settleTable(); drag(DATA.companies[3].ipo, seatPoint(1)); choose(1); said = {}
-- things that aren't allowed
drag(homeP(1, 3), seatPoint(2)); assert(heard("can't trade certificates"), "no trading between players"); eq(sh(1, 3), 2, "sent back")
said = {}; drag(homeP(1, 3), DATA.companies[3].ipo); assert(heard("Nobody else has 20%"), "its IPO is a sale (refused: nobody to take the presidency)"); eq(sh(1, 3), 2, "sent back")
said = {}; drag(homeP(1, 3), DATA.companies[4].pool); assert(heard("Nobody else has 20%"), "another company's pool is a sale too"); eq(sh(1, 3), 2, "sent back")
drag(homeP(1, 3), { x = 0, z = 3 }); eq(sh(1, 3), 2, "dropped on the island: sent back")
drag(DATA.companies[3].ipo, DATA.companies[3].pool); eq(where(3, "ipo"), 8, "IPO to pool refused"); noneLocked(); everything()
drag(homeP(1, 3), { x = seatPoint(1).x + 1, z = seatPoint(1).z - 2 }); assert(not open(), "moved within the area"); eq(sh(1, 3), 2, "still there"); assert(pileAt(homeP(1, 3)), "tidied home")
-- a second drop while a question is open
drag(DATA.companies[3].ipo, seatPoint(2)); assert(open(), "asked"); local waiting = PEND.o; drag(DATA.companies[3].ipo, seatPoint(3)); eq(PEND.o, waiting, "the first question stands"); eq(sh(3, 3), 0, "the second was sent back"); choose(1); eq(sh(2, 3), 1, "and the first goes through"); everything(); noneLocked()
-- can't afford it
setCounter("pl:Green", 30); drag(DATA.companies[3].ipo, seatPoint(3)); eq(ui["sd_opt_1.interactable"], "false", "can't afford"); choose(1); eq(sh(3, 3), 1, "it is only lying there, held"); cancel(); eq(sh(3, 3), 0, "sent back"); eq(cash(3), 30, "not charged")
drag(DATA.companies[4].ipo, seatPoint(3)); for k = 1, #DATA.pars do eq(ui["sd_opt_" .. k .. ".interactable"], "false", "no par is affordable") end; choose(1); eq(PAR[4], nil, "refused"); cancel(); everything(); noneLocked()
-- several companies in one area keep clear of each other; certificates too
newGame(firstSeats(4)); settleTable(); for _, k in ipairs({ 1, 2, 3, 4 }) do setCounter("pl:Red", 600); drag(DATA.companies[k].ipo, seatPoint(1)); choose(1) end
for a = 1, 4 do for b = a + 1, 4 do
  local p, q = objs[DATA.companies[a].charter].pos, objs[DATA.companies[b].charter].pos; assert(math.abs(p.x - q.x) >= DATA.charterW or math.abs(p.z - q.z) >= DATA.charterD, "charters overlap")
  local r, t = homeP(1, a), homeP(1, b); assert(math.abs(r.z - t.z) > DATA.certD + 0.1, "certificate piles overlap") end
  local p = objs[DATA.companies[a].charter].pos; assert(homeP(1, a).x - DATA.certW / 2 > p.x + DATA.charterW / 2, "a certificate lies on a charter"); assert(home(1, a).x - homeP(1, a).x > DATA.certW, "president and shares overlap"); eq(placeAt(home(1, a)).s, 1, "shares are inside the area") end
eq(#STACKS[(stackOf(DATA.companies[1].token))], 4, "four tokens share the $60 space"); eq(STACKS[(stackOf(DATA.companies[1].token))][1], DATA.companies[1].token, "first parred is on top")
-- every company's piles fit in a player's area, above the row of private cards
for s = 1, #DATA.seats do local seat, low = DATA.seats[s], DATA.seats[s].z - 0.5 * DATA.seats[s].d + 0.95 + 1.75 + 1.63 / 2
  for ci = 1, #DATA.companies do for _, p in ipairs({ home(s, ci), homeP(s, ci) }) do
    assert(p.z - DATA.certD / 2 > low, "company " .. ci .. "'s pile lies on the privates"); assert(p.z + DATA.certD / 2 < seat.z + 0.5 * seat.d - 1.6, "or on the cash plate"); assert(math.abs(p.x - seat.x) + DATA.certW / 2 < 0.5 * seat.w, "or out of the area") end end end
-- yellow-zone companies don't count toward the limit; privates do
local n = certCount(1); eq(n, 4, "four certificates"); local y; for i, c in ipairs(DATA.cells) do if c.yellow then y = i end end
STACKS[(stackOf(DATA.companies[1].token))][1] = DATA.companies[1].token; removeFromStack(DATA.companies[1].token); STACKS[tostring(y)] = { DATA.companies[1].token }; eq(certCount(1), 3, "yellow is free")
for _, q in ipairs(getObjects()) do if q.type == "Card" and q.name:find("^Importer") then q.pos = { x = seatPoint(1).x, y = 1, z = seatPoint(1).z }; break end end; eq(certCount(1), 4, "a private counts"); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[5].x, y = 1, z = DATA.phaseSpots[5].z }; eq(certCount(1), 4, "and still in phase 5: privates count until closed"); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[1].x, y = 1, z = DATA.phaseSpots[1].z }
-- saved and loaded
local kept; JSON.encode = function(x) kept = x; return "x" end; onSave(); local par = {}; for k, x in pairs(kept.par) do par[tostring(k)] = x end
local was = cash(1); JSON.decode = function() return { money = kept.money, par = par, floated = {}, players = 4, stock = kept.stock, goods = {}, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank } end
MONEY, PAR = {}, {}; onLoad("x"); settleTable(); eq(cash(1), was, "money loaded"); eq(PAR[2], 65, "pars loaded, though JSON made the keys text")
-- New Game on a messy table: settlements gone, strays home, a deleted piece and a merged private replaced
do
  local want = {}; for _, s in ipairs(START) do if not s.deck then want[s.guid] = s end end
  spawn({ GUID = "town01", Name = "Custom_Model", Nickname = "Town", Tags = { "site" }, Transform = { posX = 0, posY = 2, posZ = 3, rotX = 0, rotY = 0, rotZ = 0, scaleX = 1, scaleY = 1, scaleZ = 1 } })
  local mark = getObjectsWithTag("marker")[1]; mark.pos = { x = 1, y = 2, z = 3 }; mark.rot = { x = 0, y = 40, z = 180 }; local lost = getObjectsWithTag("marker")[2]; objs[lost.guid] = nil
  local pr = {}; for _, q in ipairs(getObjects()) do if q.name:find("pays $", 1, true) then pr[#pr + 1] = q end end; pr[1].putObject(pr[2])
  spawned = 0; newGame(firstSeats(5)); settleTable()
  eq(spawned, #DATA.companies + #DATA.harvesters + 3, "the decks, the lost marker and two privates"); eq(#getObjects(), count, "piece for piece"); eq(objs.town01, nil, "settlement removed")
  for g, s in pairs(want) do local q = assert(objs[g], "missing " .. g); assert(g == DATA.priority or math.abs(q.pos.x - s.x) + math.abs(q.pos.z - s.z) < 0.01 and q.rot.z == 0, "not home: " .. q.name); eq(q.locked, s.lock, "lock of " .. q.name) end
  for _, g in ipairs(DATA.priceTokens) do eq(objs[g].menu, 3, "menu items don't pile up") end
  everything(); for k = 1, 5 do eq(cash(k), 480, "five players") end
end
-- priority: a random player at first, then whoever follows the last to buy or sell, among those playing
local function holder() local p = objs[DATA.priority].pos; for s, q in ipairs(DATA.seats) do if math.abs(p.x - q.priority.x) + math.abs(p.z - q.priority.z) < 0.01 then return s end end end
do
  local seen = {}; for _ = 1, 40 do newGame(firstSeats(3)); settleTable(); seen[holder()] = true end
  assert(seen[1] and seen[2] and seen[3] and not seen[4] and not seen[5], "first priority goes to one of the three players")
  local before = holder(); endRound(); settleTable(); eq(roundIndex(), 2, "OR 1"); eq(holder(), before, "nobody acted: it stays")
  local function toSR() while roundIndex() ~= 1 do endRound(); settleTable() end end
  toSR(); drag(DATA.companies[1].ipo, seatPoint(1)); choose(1); endRound(); settleTable(); eq(holder(), 2, "Red acted last: Blue")
  toSR(); buy(1, 3); endRound(); settleTable(); eq(holder(), 1, "Green acted last of three players: round to Red")
  toSR(); buy(1, 2); drag(DATA.companies[1].ipo, seatPoint(3)); cancel(); endRound(); settleTable(); eq(holder(), 3, "a canceled purchase isn't acting: Blue was last")
  toSR(); sell(1, 3); choose(1); endRound(); settleTable(); eq(holder(), 1, "selling is acting")
  local o = objs[DATA.priority]; o.pos = { x = DATA.seats[2].x, y = 3, z = -14 }; onObjectDrop("Red", o); settleTable(); eq(holder(), 2, "moved by hand: beside Blue's money")
end
-- nothing is sold in the first stock round, however the sale is tried; afterward it is, also when loaded from a save
do
  NO_FIRST_SALES = true; newGame(firstSeats(3)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end; beginTurns()
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(5); for _ = 1, 4 do buy(1, 1) end; for _ = 1, 2 do buy(1, 2) end; local a = cash(1)
  for _, try in ipairs({ sell, dump }) do said = {}; try(1, 1); assert(not open(), "asked"); assert(heard("in the first stock round"), "explained"); eq(sh(1, 1), 6, "kept") end
  local pl = pileAt(home(1, 1)); said = {}; onObjectPickUp("Red", pl); pl.pos = { x = DATA.companies[1].pool.x, y = 3, z = DATA.companies[1].pool.z }; onObjectDrop("Red", pl); settleTable(); assert(heard("in the first stock round"), "nor a pile"); eq(sh(1, 1), 6, "kept"); eq(where(1, "pool"), 0, "nothing in the pool"); eq(cash(1), a, "no money"); everything(); noneLocked()
  local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); eq(kept.firstSR, true, "saved"); JSON.decode = function() return { money = kept.money, par = { ["1"] = 80 }, floated = { ["1"] = true }, players = 3, stock = kept.stock, goods = {}, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = 1, firstSR = kept.firstSR } end
  FIRST_SR = false; onLoad("x"); settleTable(); JSON.encode, JSON.decode = oE, oD; sell(1, 1); assert(not open(), "still refused after loading")
  endRound(); settleTable(); while roundIndex() ~= 1 do endRound(); settleTable() end; sell(1, 1); assert(open(), "the second stock round allows it"); choose(1); eq(where(1, "pool"), 1, "sold")
  newGame(firstSeats(3)); settleTable(); eq(FIRST_SR, true, "a new game starts over"); NO_FIRST_SALES = false
end
-- the bank breaks: the set is finished, and the game is over
do
  local function near(s) return math.abs(objs[DATA.roundMarker].pos.x - DATA.roundSpots[s].x) < 0.1 end
  newGame(firstSeats(3)); settleTable(); beginTurns(); drag(DATA.companies[1].ipo, seatPoint(1)); choose(1); buy(1, 1); eq(BROKE, false, "whole")
  addMoney(DATA.seats[2].counter, bankValue() - 1); settleTable(); eq(BROKE, false, "a dollar left"); addMoney("pl:" .. DATA.seats[1].color, 1); addMoney("pl:" .. DATA.seats[1].color, -1); settleTable(); eq(BROKE, false, "a payment made in two halves doesn't break it")
  said = {}; addMoney(DATA.seats[1].counter, 1); settleTable(); eq(BROKE, true, "empty"); assert(heard("the next set of operating rounds"), "announced in a stock round"); transfer(DATA.seats[2].counter, "bank", 500); settleTable(); eq(BROKE, true, "it stays broken")
  said = {}; endRound(); settleTable(); eq(OVER, false, "the set is played"); eq(roundIndex(), 2, "OR 1"); SET_ORS = 2; endRound(); settleTable(); eq(OVER, false, "all of it"); eq(roundIndex(), 3, "OR 2"); local _, label = nextRound(); assert(label:find("the game ends"), label)
  local kept; local oE, oD = JSON.encode, JSON.decode; said = {}; endRound(); settleTable(); eq(OVER, true, "and it is over"); eq(roundIndex(), 3, "there is no stock round"); assert(heard("the game is over"), "said"); local w = cash(1) + 3 * DATA.cells[tonumber((stackOf(DATA.companies[1].token)))].value; eq(worth(1), w, "cash and shares at market price"); assert(heard(": $" .. w), "scores"); do local ns = {}; for _, m in ipairs(said) do local n = m:match("^%S+: %$(%d+)$"); if n ~= nil then ns[#ns + 1] = tonumber(n) end end; eq(#ns, 3, "three scores"); assert(ns[1] > ns[2] and ns[2] >= ns[3] and worth(2) == ns[1], "the winner first: " .. table.concat(ns, " ")) end
  said = {}; endRound(); settleTable(); eq(roundIndex(), 3, "nothing more"); assert(not heard("in stock"), "and no exports"); PEND = { kind = "x" }; local t = TURN; said = {}; tbClick(); settleTable(); PEND = nil; eq(TURN, t, "no turns"); eq(#said, 0, "nothing at all"); assert((ui["tb_text"] or ""):find("game is over"), ui["tb_text"]); local _, l2 = nextRound(); eq(l2, "The game is over", "the button says so")
  JSON.encode = function(x) kept = x; return "x" end; onSave(); JSON.encode = oE; eq(kept.over, true, "saved"); JSON.decode = function() return { money = kept.money, par = {}, floated = {}, players = 3, stock = kept.stock, goods = {}, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = 1, broke = kept.broke, over = kept.over } end; OVER, BROKE = false, false; onLoad("x"); settleTable(); JSON.decode = oD; eq(OVER, true, "loaded"); eq(BROKE, true, "both")
  newGame(firstSeats(3)); settleTable(); eq(OVER, false, "a new game starts over"); eq(BROKE, false, "with a whole bank"); drag(DATA.companies[1].ipo, seatPoint(1)); cancel(); endRound(); settleTable(); said = {}; addMoney(DATA.seats[1].counter, bankValue()); settleTable(); assert(heard("this set of operating rounds"), "in an operating round"); SET_ORS = 1; endRound(); settleTable(); eq(OVER, true, "ends with its set")
  newGame(firstSeats(3)); settleTable()
end
-- price caps read the real pieces: a marker counts at the best piece it stands on, on the island only
do
  newGame(firstSeats(3)); settleTable()
  local n, d = 0, math.sqrt((DATA.spots[1].x - DATA.spots[2].x) ^ 2 + (DATA.spots[1].z - DATA.spots[2].z) ^ 2) / math.sqrt(3)
  local function corner(k) local s = DATA.spots[k]; return { x = s.x, z = s.z + d } end
  local made = {}
  local function site(name, at) n = n + 1; local o = spawn({ GUID = "cap" .. n, Name = "Custom_Model", Nickname = name, Tags = { "site" }, Transform = { posX = 0, posY = 2, posZ = 3, rotX = 0, rotY = 0, rotZ = 0, scaleX = 1, scaleY = 1, scaleZ = 1 } }); o.pos = { x = at.x, y = 1, z = at.z }; made[#made + 1] = o; return o end
  local ms = {}; for _, o in ipairs(getObjectsWithTag("marker")) do if o.getName():sub(1, #DATA.companies[1].name) == DATA.companies[1].name then ms[#ms + 1] = o end end; eq(#ms, 4, "four markers")
  local other; for _, o in ipairs(getObjectsWithTag("marker")) do if o.getName():sub(1, #DATA.companies[2].name) == DATA.companies[2].name then other = o end end
  local function put(m, at, off) m.pos = { x = at.x + (off or 0), y = 1.3, z = at.z } end
  local function levels() local l = markerLevels(1); table.sort(l); return table.concat(l, ",") end
  eq(levels(), "", "on the charter: none"); local home = corner(1); put(ms[1], home, 0.15 * d); eq(levels(), "", "on no piece"); local v = site("Village", home); eq(levels(), "0", "a village")
  local t = site("Town", home); eq(levels(), "1", "the best piece there"); put(other, corner(2)); site("City", corner(2)); eq(levels(), "1", "another company's marker isn't its own"); put(ms[2], corner(2), -0.2 * d); eq(levels(), "1,2", "in anyone's city")
  eq(priceCap(1).from, 200, "city and town"); site("City", { x = 15, z = 2 }); put(ms[3], { x = 15, z = 2 }); eq(levels(), "1,2", "beside the island doesn't count"); local c2 = corner(2); put(ms[3], { x = c2.x, z = c2.z - 0.9 * d }); eq(levels(), "1,2", "nor beside the piece")
  for _, o in ipairs(made) do objs[o.getGUID()] = nil end
  newGame(firstSeats(3)); settleTable()
end
-- fully colonized: the set is finished, then one stock round and one last set
do
  local made = 0
  local function piece(name, at) made = made + 1; local o = spawn({ GUID = "pc" .. made, Name = "Custom_Model", Nickname = name, Tags = { "site" }, Transform = { posX = 0, posY = 2, posZ = 3, rotX = 0, rotY = 0, rotZ = 0, scaleX = 1, scaleY = 1, scaleZ = 1 } }); o.pos = { x = at.x, y = 1, z = at.z }; onObjectDrop("Red", o); settleTable(); return o end
  local function corner(k) local s = DATA.spots[k]; local d = math.sqrt((DATA.spots[1].x - DATA.spots[2].x) ^ 2 + (DATA.spots[1].z - DATA.spots[2].z) ^ 2) / math.sqrt(3); return { x = s.x, z = s.z + d } end
  newGame(firstSeats(3)); settleTable(); beginTurns(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 1000) end; drag(DATA.companies[1].ipo, seatPoint(1)); choose(5); for _ = 1, 4 do buy(1, 1) end; endRound(); settleTable(); SET_ORS = 2; eq(COLONY, nil, "not yet")
  said = {}; local last; for k = 1, 6 do last = piece("Town", corner(k)) end; for k = 7, 8 do piece("City", corner(k)) end; eq(onIsland("Town"), 6, "six towns"); eq(COLONY, nil, "a city short"); local lying = piece("City", { x = 15, z = 2 }); eq(COLONY, nil, "one lying beside the island doesn't count"); piece("Village", corner(10)); eq(COLONY, nil, "nor a village")
  local third = piece("City", corner(9)); eq(COLONY, "set", "the third city"); assert(heard("fully colonized"), "announced"); said = {}; piece("Town", corner(11)); eq(#said, 0, "once")
  third.pos = { x = 15, y = 1, z = 4 }; onObjectDrop("Red", third); settleTable(); eq(COLONY, nil, "taken back: it was a mistake"); assert(heard("no longer"), "said"); third.pos = { x = corner(9).x, y = 1, z = corner(9).z }; onObjectDrop("Red", third); settleTable(); eq(COLONY, "set", "and again")
  local off = {}; for _, o in ipairs(getObjectsWithTag("site")) do if o.getName() == "Town" and #off < 2 and o.getGUID():find("^pc") then off[#off + 1] = { o = o, x = o.pos.x, z = o.pos.z } end end
  for _, q in ipairs(off) do q.o.pos = { x = 15, y = 1, z = 6 }; onObjectDrop("Red", q.o); settleTable() end; eq(onIsland("Town"), 5, "a town short"); eq(COLONY, nil, "with all the cities it still isn't"); for _, q in ipairs(off) do q.o.pos = { x = q.x, y = 1, z = q.z }; onObjectDrop("Red", q.o); settleTable() end; eq(COLONY, "set", "and back")
  endRound(); settleTable(); eq(roundIndex(), 3, "the set goes on"); eq(OVER, false, "to its end"); local _, label = nextRound(); assert(label:find("stock round"), label); said = {}; endRound(); settleTable(); eq(roundIndex(), 1, "then a stock round"); eq(COLONY, "last", "the last"); assert(heard("The last stock round"), "said")
  third.pos = { x = 15, y = 1, z = 4 }; onObjectDrop("Red", third); settleTable(); eq(COLONY, "last", "now it can't be taken back")
  local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); JSON.encode = oE; eq(kept.colony, "last", "saved"); COLONY = nil; JSON.decode = function() return { money = kept.money, par = { ["1"] = 80 }, floated = { ["1"] = true }, players = 3, stock = kept.stock, goods = {}, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = 1, colony = kept.colony } end; onLoad("x"); settleTable(); JSON.decode = oD; eq(COLONY, "last", "loaded")
  endRound(); settleTable(); SET_ORS = 3; eq(roundIndex(), 2, "and a set"); endRound(); settleTable(); endRound(); settleTable(); eq(roundIndex(), 4, "of three"); eq(OVER, false, "all of them"); _, label = nextRound(); assert(label:find("the game ends"), label); said = {}; endRound(); settleTable(); eq(OVER, true, "and it is over"); assert(heard("fully colonized and the last set is finished"), "why")
  newGame(firstSeats(3)); settleTable(); eq(COLONY, nil, "a new game starts over"); for _, o in ipairs(getObjectsWithTag("site")) do if o.getGUID():find("^pc") then objs[o.getGUID()] = nil end end
end
-- a company sold in a stock round can't be bought back in it: by the seller, in that round
do
  NO_REBUY = true; newGame(firstSeats(3)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end; beginTurns()
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(5); for _ = 1, 3 do buy(1, 1) end; buy(1, 2); buy(1, 2); sell(1, 1); choose(1); eq(where(1, "pool"), 1, "sold one")
  for _, from in ipairs({ "pool", "ipo" }) do said = {}; drag(DATA.companies[1][from], seatPoint(1)); assert(not open(), "not asked"); assert(heard("can't buy it back"), "explained"); noneLocked() end; eq(sh(1, 1), 4, "kept"); buy(1, 2, "pool"); eq(sh(2, 1), 3, "others may")
  local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); JSON.encode = oE; eq(#kept.soldBy, 1, "saved"); SOLD = {}; JSON.decode = function() return { money = kept.money, par = { ["1"] = 80 }, floated = { ["1"] = true }, players = 3, stock = kept.stock, goods = {}, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = 1, soldBy = kept.soldBy } end; onLoad("x"); settleTable(); JSON.decode = oD
  said = {}; drag(DATA.companies[1].ipo, seatPoint(1)); assert(not open() and heard("can't buy it back"), "still, after loading"); beginTurns(); buy(1, 1); eq(sh(1, 1), 5, "the next stock round allows it"); everything(); noneLocked(); NO_REBUY = false
end
-- a player over the certificate limit must sell before ending the turn or buying
do
  newGame(firstSeats(3)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end; FIRST_SR = false; setTurn(1); local real = DATA.certLimit["3"]
  drag(DATA.companies[1].ipo, seatPoint(1)); choose(5); for _ = 1, 4 do buy(1, 1) end; eq(certCount(1), 5, "five certificates"); CERT_SALE = true; DATA.certLimit["3"] = 4; setTurn(1); said = {}
  tbClick(); settleTable(); eq(TURN, 1, "the turn doesn't end"); assert(heard("5 certificates and the limit is 4"), "explained"); said = {}; drag(DATA.companies[2].ipo, seatPoint(1)); assert(not open() and heard("must sell first"), "nor buy"); noneLocked()
  sell(1, 1); choose(1); eq(certCount(1), 4, "sold one"); drag(DATA.companies[2].ipo, seatPoint(1)); assert(open(), "at the limit, not over it: asked"); cancel(); tbClick(); settleTable(); eq(TURN, 2, "and it ends"); DATA.certLimit["3"] = 3; setTurn(1); FIRST_SR = true; tbClick(); settleTable(); eq(TURN, 2, "nobody can sell in the first stock round"); FIRST_SR = false
  setTurn(1); drag(DATA.companies[1].pool, seatPoint(2)); choose(1); for _ = 1, 3 do sell(1, 1); choose(1) end; DATA.certLimit["3"] = 0; setTurn(1); eq(sellableElsewhere(1, nil), nil, "the last 20% can't be sold"); tbClick(); settleTable(); eq(TURN, 2, "so it can't be demanded"); DATA.certLimit["3"] = real; CERT_SALE = false; everything(); noneLocked()
end
-- one purchase a turn, after any selling; a new turn, or somebody else, may buy
do
  ONE_PURCHASE = true; newGame(firstSeats(3)); settleTable(); for _, x in ipairs(DATA.seats) do setCounter(x.counter, 3000) end; setTurn(1)
  drag(DATA.companies[1].ipo, seatPoint(1)); cancel(); drag(DATA.companies[1].ipo, seatPoint(1)); assert(open(), "a canceled purchase isn't one"); choose(5); said = {}; drag(DATA.companies[1].ipo, seatPoint(1)); assert(not open(), "no second"); assert(heard("already bought this turn"), "explained"); eq(where(1, "ipo"), 8, "sent back"); drag(DATA.companies[2].ipo, seatPoint(1)); assert(not open(), "parring counts too"); noneLocked()
  SELL_FIRST = true
  setTurn(1); buy(1, 1); said = {}; sell(1, 1); assert(not open(), "no selling after buying"); assert(heard("selling comes first"), "explained"); eq(sh(1, 1), 3, "sent back"); noneLocked()
  said = {}; dump(1, 1); assert(not open() and heard("selling comes first"), "nor the president's certificate"); drag(DATA.companies[1].ipo, seatPoint(1)); cancel()
  setTurn(2); buy(1, 2); setTurn(1); sell(1, 1); assert(open(), "a new turn: sell"); choose(1); buy(1, 1); eq(sh(1, 1), 3, "then buy"); sell(1, 2); assert(open(), "Red having bought is no concern of Blue's"); cancel(); said = {}; sell(1, 1); assert(not open(), "and that is the end of the selling")
  setTurn(1); drag(DATA.companies[1].ipo, seatPoint(1)); cancel(); sell(1, 1); assert(open(), "a canceled purchase doesn't end it"); cancel(); everything(); noneLocked()
  ONE_PURCHASE, SELL_FIRST = false, false
end
-- turns: the seated players, whichever seats they are in
local function bar() return (ui["tb_text"] or "") .. " | " .. (ui["tb_sub"] or "") end
local function endTurnNow() tbClick(); settleTable() end
local function go(s, c, what) if what == "par" then drag(DATA.companies[c].ipo, seatPoint(s)); choose(1) else buy(c, s) end end
do
  seated = { "Red", "White" }; newGameSeated(); settleTable(); assert(heard("needs 3 to 5 players"), "one seated player isn't a game")
  seated = { "Purple", "Red", "Green", "White" }; newGameSeated(); settleTable()
  eq(table.concat(ACTIVE, ","), "1,3,5", "seat order, not the order they joined"); eq(cash(1) .. cash(2) .. cash(3) .. cash(4) .. cash(5), "80008000800", "only they get cash"); everything()
  eq(TURN, holder(), "the priority holder starts"); assert(active == nil, "no leaked global")
  eq(Turns.enable, true, "TTS turns follow when everyone is there"); eq(table.concat(Turns.order, ","), "Red,Green,Purple", "in the same order"); eq(Turns.turn_color, DATA.seats[TURN].color, "and the same player")
  eq(afterSeat(1), 3, "after Red comes Green"); eq(afterSeat(5), 1, "after Purple comes Red"); eq(afterSeat(2), 3, "a seat nobody is in")
end
-- a stock round, ended with TTS's End Turn: it moves its own turn on, then tells us
local function ttsEnd()
  local prev = Turns.turn_color; local k; for i, c in ipairs(Turns.order) do if c == prev then k = i end end
  local nxt = Turns.order[k % #Turns.order + 1]; rawset(Turns, "turn_color", nxt); onPlayerTurn({ color = nxt }, { color = prev }); settleTable()
end
do
  -- setting turn_color from the script fires the event too, as it does in TTS
  now = now + 5
  local real = { enable = Turns.enable, type = 2, order = Turns.order, turn_color = Turns.turn_color }
  local quiet = false
  Turns = setmetatable({}, { __index = real, __newindex = function(_, k, x) local old = real[k]; real[k] = x; if k == "turn_color" and x ~= old then onPlayerTurn({ color = x }, { color = old }) end end })
  ttsEnd = function() local prev = real.turn_color; local k; for i, c in ipairs(real.order) do if c == prev then k = i end end; local nxt = real.order[k % #real.order + 1]; now = now + 5; real.turn_color = nxt; onPlayerTurn({ color = nxt }, { color = prev }); settleTable() end
  givePriority(1); settleTable(); beginTurns(); eq(TURN, 1, "Red starts"); eq(real.turn_color, "Red", "TTS agrees")
  assert(bar():find("Red's turn"), bar()); eq(ui["tb_end.text"], "Pass", "nothing done: Pass")
  go(1, 1, "par"); assert(bar():find("Red has acted"), bar()); eq(ui["tb_end.text"], "End turn", "acted: End turn")
  ttsEnd(); eq(TURN, 3, "Green next"); eq(real.turn_color, "Green", "in step"); eq(PASSES, 0, "acting isn't passing")
  ttsEnd(); eq(PASSES, 1, "Green passed"); eq(TURN, 5, "Purple"); ttsEnd(); eq(PASSES, 2, "Purple passed"); eq(TURN, 1, "Red")
  for _ = 1, 3 do buy(1, 1) end; eq(PASSES, 0, "acting clears the passes"); buy(1, 1); ttsEnd(); buy(1, 3); ttsEnd(); eq(roundIndex(), 1, "still the stock round"); eq(FLOATED[1], true, "floated")
  said = {}; ttsEnd(); assert(heard("Purple passes"), "said"); eq(PASSES, 1, "one pass"); ttsEnd(); eq(PASSES, 2, "two"); eq(TURN, 3, "Green")
  -- out of turn is pointed out, and clears the passes
  said = {}; buy(1, 5); assert(heard("Out of turn"), "pointed out"); eq(PASSES, 0, "cleared"); eq(ACTED, false, "but it isn't Green who acted")
  -- a question on screen stops the turn from ending
  drag(DATA.companies[2].ipo, seatPoint(3)); ttsEnd(); eq(TURN, 3, "not while a question is open"); eq(real.turn_color, "Green", "and TTS is put back")
  said = {}; sdClick({ color = "Red" }, "-1", "sd_cancel"); assert(PEND ~= nil and heard("for Green to answer"), "Red can't answer Green's question"); cancel()
  said = {}; tbClick({ color = "Red" }); eq(TURN, 3, "nor end Green's turn"); assert(heard("It is Green's turn"), "and is told")
  for _ = 1, 3 do ttsEnd() end
  eq(roundIndex(), 2, "all three passed in a row: OR 1"); eq(holder(), 1, "priority to the player after Purple, the last to act")
  eq(NOW, 1, "Tidewater operates"); eq(TURN, 1, "its president's turn"); eq(OP.c, 1, "its panel is open"); eq(real.turn_color, "Red", "TTS agrees"); assert(bar():find("Red operates Tidewater"), bar())
  -- an operating turn can't end before the dividend
  said = {}; ttsEnd(); eq(TURN, 1, "not yet"); eq(roundIndex(), 2, "still OR 1"); eq(real.turn_color, "Red", "TTS put back"); assert(heard("hasn't paid a dividend yet"), "explained")
  opClick({ color = "Red" }, "-1", "op_pay"); settleTable(); ttsEnd(); eq(roundIndex(), 1, "the only company is done, phase 1 has one OR: stock round"); eq(TURN, 1, "the priority holder starts it"); eq(PASSES, 0, "fresh passes")
end
-- several companies: the turn goes to presidents in operating order, even to the same player twice running
do
  newGame({ 1, 3, 5 }); settleTable(); givePriority(1); settleTable(); beginTurns(); for s = 1, 5, 2 do setCounter("pl:" .. DATA.seats[s].color, 2000) end
  local function start(c, s, par) drag(DATA.companies[c].ipo, seatPoint(s)); choose(par); for _ = 1, 4 do buy(c, s) end end
  start(1, 1, 5); start(2, 3, 7); start(3, 1, 4)
  for _ = 1, 4 do endTurnNow() end; eq(roundIndex(), 2, "OR 1")
  eq(NOW, 2, "$100 first"); eq(TURN, 3, "Green presides"); opClick({}, "-1", "op_pay"); settleTable(); endTurnNow()
  eq(NOW, 1, "$80 next"); eq(TURN, 1, "Red"); opClick({}, "-1", "op_pay"); settleTable(); endTurnNow()
  eq(NOW, 3, "$75 last"); eq(TURN, 1, "Red again"); eq(OP.c, 3, "the right panel"); opClick({}, "-1", "op_pay"); settleTable(); endTurnNow()
  eq(roundIndex(), 1, "stock round")
end
-- a TTS that is noisier than its documentation: turning turns on, or setting the order or the type, restarts the
-- order and announces it, and every announcement arrives a moment late. Nobody presses anything, so nobody passes.
do
  local real = { enable = false, type = 1, order = {}, turn_color = "" }
  local function announce(to) local from = real.turn_color; real.turn_color = to; Wait.time(function() if real.enable then onPlayerTurn({ color = to }, { color = from }) end end, 0.15) end
  Turns = setmetatable({}, { __index = real, __newindex = function(_, k, x)
    local was = real[k]; real[k] = x
    if k == "turn_color" then real.turn_color = was; if x ~= was then announce(x) end
    elseif (k == "enable" and x) or k == "order" or k == "type" then if real.order[1] then announce(real.order[1]) end end
  end })
  seated = { "Red", "Blue", "Green", "Yellow" }
  for first = 1, 4 do
    said = {}; newGameSeated(); settleTable(); givePriority(first); settleTable(); beginTurns(); settleTable()
    eq(TURN, first, "priority holder starts"); eq(PASSES, 0, "nobody has passed"); assert(not heard("passes"), "nobody passed by themselves"); eq(real.turn_color, DATA.seats[first].color, "and TTS ends up on the right player")
  end
  ttsEnd = function() local k; for i, c in ipairs(real.order) do if c == real.turn_color then k = i end end; announce(real.order[k % #real.order + 1]); settleTable() end
  now = now + 5; local t0 = TURN; said = {}; ttsEnd(); eq(TURN, afterSeat(t0), "a real End Turn moves on one player"); eq(PASSES, 1, "and is one pass"); eq(real.turn_color, DATA.seats[TURN].color, "in step")
  now = now + 5; ttsEnd(); eq(PASSES, 2, "the next is the second pass")
  now = now + 5; onPlayerChangeColor(); settleTable(); eq(PASSES, 2, "someone changing seats isn't a pass")
end
-- each change of turn is announced once. TTS's turn_color lags a moment behind what it announces.
do
  local real, shown, announced = { enable = false, order = {} }, "", 0
  local function announce(to) local from = shown; shown = to; announced = announced + 1; Wait.time(function() onPlayerTurn({ color = to }, { color = from }) end, 0.02); Wait.time(function() real.turn_color = to end, 0.2) end
  Turns = setmetatable({}, { __index = real, __newindex = function(_, k, x) if k == "turn_color" then announce(x) else real[k] = x end end })
  now = now + 5; seated = { "Red", "Blue", "Green", "Yellow" }; newGameSeated(); settleTable(); now = now + 5
  local function ttsButton() local k; for i, c in ipairs(real.order) do if c == shown then k = i end end; announce(real.order[k % #real.order + 1]); settleTable(); now = now + 5 end
  for _ = 1, 2 do announced = 0; local t = TURN; ttsButton(); eq(announced, 1, "TTS's button: announced once"); eq(TURN, afterSeat(t), "and the turn moved") end
  announced = 0; local t = TURN; endTurnNow(); now = now + 5; eq(announced, 1, "our button: announced once"); eq(TURN, afterSeat(t), "and the turn moved"); eq(shown, DATA.seats[TURN].color, "in step")
end
-- a seat flickering away and back isn't news, and doesn't announce anything again
do
  local touched, real = 0, { enable = true, turn_color = Turns.turn_color, order = {} }
  Turns = setmetatable({}, { __index = real, __newindex = function(_, k, x) touched = touched + 1; real[k] = x end })
  local all = seated; seated = { "Red", "Blue", "Green" }; onPlayerChangeColor(); now = now + 0.5; seated = all; onPlayerChangeColor(); settleTable()
  eq(touched, 0, "flicker ignored"); eq(USE_TTS, true, "still using TTS's turns")
  seated = { "Red", "Blue", "Green" }; onPlayerDisconnect(); settleTable(); eq(real.enable, false, "someone really left: TTS's turns go off"); seated = all; onPlayerChangeColor(); settleTable(); eq(USE_TTS, true, "and back on when they return")
end
-- hotseat: one person in every seat. The bar runs it; TTS is never told about turns
do
  local touched, real = {}, { enable = true, turn_color = "Red", order = {} }
  Turns = setmetatable({}, { __index = real, __newindex = function(_, k, x) touched[#touched + 1] = k; real[k] = x end })
  for _, c in ipairs(seated) do steam[c] = "me" end
  assert(isHotseat(), "recognized"); said = {}; newGameSeated(); settleTable(); assert(heard("Hotseat"), "said so"); eq(real.enable, false, "TTS's turns off")
  touched = {}; for _ = 1, 3 do endTurnNow(); onPlayerChangeColor(); settleTable() end; eq(#touched, 0, "and never touched again: " .. table.concat(touched, ",")); eq(PASSES, 3, "the bar passes")
  steam = {}; assert(not isHotseat(), "different people aren't hotseat")
end
now = now + 5; newGameSeated(); settleTable()
-- a TTS that won't follow at all: give up on its display rather than fight it
do
  local real = { enable = true, turn_color = "Red" }
  Turns = setmetatable({}, { __index = real, __newindex = function(_, k, x) if k ~= "turn_color" then real[k] = x end end })
  TTS_AT = nil; said = {}; now = now + 5; setTurn(3); settleTable(); eq(real.enable, false, "turned off"); assert(heard("Use the End turn button"), "and said so"); eq(TURN, 3, "the game's turn is unaffected")
end
Turns = { enable = false }
-- testing alone: TTS's turns are off, and the bar's button does it all
do
  seated = { "Red" }; newGame(firstSeats(4)); settleTable(); eq(Turns.enable, false, "off"); local first = TURN
  for _ = 1, 3 do endTurnNow() end; eq(PASSES, 3, "three passes"); eq(roundIndex(), 1, "not over"); endTurnNow(); eq(roundIndex(), 2, "everyone passed"); eq(NOW, nil, "nothing has floated"); eq(ui["tb_end.text"], "End OR", "so the OR can just be ended")
  endTurnNow(); eq(roundIndex(), 1, "and the stock round follows"); eq(TURN, first, "nobody acted, so priority stayed")
end
do
  local reads, old = 0, getObjects; getObjects = function() reads = reads + 1; return old() end
  newGame(firstSeats(4)); settleTable(); for _, s in ipairs(DATA.seats) do setCounter(s.counter, 3000) end
  for k = 1, 4 do drag(DATA.companies[k].ipo, seatPoint(k)); choose(1); for _ = 1, 4 do buy(k, k) end end
  openOperate(1); reads = 0; refreshPanels(); print("   table reads per panel refresh, four companies: " .. reads); assert(reads < 8, "one refresh read the table " .. reads .. " times"); getObjects = old
  local ok = pcall(function() readingOnce(function() error("x") end) end); assert(not ok, "errors get through")
  local before = where(1, "ipo"); drag(DATA.companies[1].ipo, seatPoint(1)); cancel(); eq(where(1, "ipo"), before, "nothing stale is left behind after an error")
end
-- ------------------------------------------------------------ the auction
seated = {}; SKIP_AUCTION = false
local function au(id) auClick({ color = TURN and DATA.seats[TURN].color or "Red" }, "-1", id); settleTable() end
local function go(i) au("au_go") end
local function pass() au("au_pass") end
local function start(n, first) newGame(firstSeats(n)); settleTable(); givePriority(first); settleTable(); beginAuction(first); settleTable() end
local function owner(i) local nm = DATA.privates[i].name .. ","; for _, o in ipairs(getObjects()) do if o.name:sub(1, #nm) == nm then for s, q in ipairs(DATA.seats) do if inSeat(q)(o.pos) then return s end end end end end
do -- New Game starts it, with the priority holder
  newGame(firstSeats(4)); settleTable(); assert(AUC, "auction"); eq(TURN, holder(), "priority holder first"); eq(ui["au.active"], "true", "panel up"); assert(bar():find("Private auction"), bar())
  said = {}; drag(DATA.companies[3].ipo, seatPoint(1)); assert(heard("when the auction is over"), "no shares yet"); eq(where(3, "ipo"), 10, "sent back"); noneLocked()
  endRound(); settleTable(); eq(roundIndex(), 1, "the round can't be ended during it")
end
do -- one private at a time: bidding goes round, a pass is out of this one, the last left pays its bid
  start(4, 1); eq(ui["au_go.text"], "Bid $15", "at its price"); eq(ui["au_bids_1"], "on sale now", "the lot on sale"); eq(ui["au_lot_name"], "P0 · Windfall", "named in its box")
  eq(ui["au_lot_state"]:sub(1, 12), "No bid yet. ", "nobody yet"); eq(ui["au_bids_2"], "first bid: " .. shortName("Blue"), "each opener is named")
  go(1); eq(AUC.high.n, 15, "Red bids"); eq(TURN, 2, "Blue"); eq(ui["au_go.text"], "Bid $20", "at least $5 more"); au("au_up"); eq(ui["au_go.text"], "Bid $25", "raised"); go(1); eq(AUC.high.s, 2, "Blue bids $25")
  pass(); pass(); eq(TURN, 1, "Green and Yellow are out"); eq(cash(1), 600, "no money moves until it is sold"); go(1); eq(TURN, 2, "Red raises: Blue"); go(1); eq(TURN, 1, "Blue raises: Green and Yellow are skipped"); pass(); eq(cash(2), 565, "Blue wins at $35"); setCounter("pl:Blue", 575); settleTable()
  eq(owner(1), 2, "Blue, the last one left, gets it"); eq(AUC.lot, 2, "the next"); eq(TURN, 2, "Blue opens the second"); eq(#AUC.out, 0, "everyone is back in"); everything()
  -- nobody bids: $5 cheaper, from the same opener; at $0 the opener takes it
  for _ = 1, 4 do pass() end; eq(AUC.price[2], 25, "$25"); eq(TURN, 2, "Blue again"); assert(heard("now costs $25"), "said")
  for _ = 1, 20 do pass() end; eq(owner(2), 2, "at $0 its opener takes it"); eq(cash(2), 575, "for nothing"); eq(TURN, 3, "Green opens the third")
  -- the rest: each opener bids and the others pass
  for k = 3, 7 do local o = TURN; go(k); pass(); pass(); pass(); eq(owner(k), o, DATA.privates[k].name .. " to its opener") end
  eq(AUC, nil, "over"); eq(ui["au.active"], "false", "panel closed"); local least = ACTIVE[1]; for _, s in ipairs(ACTIVE) do assert(cash(s) >= cash(least), "turn order by cash, least first") end
  for i = 2, #ACTIVE do assert(cash(ACTIVE[i]) >= cash(ACTIVE[i - 1]), "each no richer than the next") end
  eq(holder(), least, "priority: the least cash"); eq(TURN, least, "who starts the stock round"); assert(heard("New turn order"), "the new order is announced"); everything(); noneLocked()
end
do -- only the bidder may bid or pass: the panel is shared, so anyone else's click is refused
  local all = seated; seated = { "Red", "Blue", "Green", "Yellow" }; start(4, 1); said = {}
  local who = TURN; auClick({ color = DATA.seats[who % 4 + 1].color }, "-1", "au_pass"); settleTable()
  eq(TURN, who, "someone else's pass is refused"); assert(heard("turn to bid"), "and they are told"); seated = all
end
do -- a bid needs the money; the last one in may take it alone
  start(3, 1); setCounter("pl:Red", 10); settleTable(); refreshAuction(); eq(ui["au_go.interactable"], "false", "Red can't pay $15"); go(1); eq(AUC.high, nil, "refused"); pass(); pass()
  eq(TURN, 3, "Green, the last one in"); go(1); eq(owner(1), 3, "takes it at once, alone"); eq(cash(3), 785, "for $15")
end
do -- the turn bar's Pass does the same, and skipping
  start(3, 1); tbClick(); settleTable(); eq(TURN, 2, "passed"); eq(AUC.out[1], 1, "and out")
  au("au_skip"); eq(AUC, nil, "skipped"); eq(roundIndex(), 1, "stock round"); eq(TURN, holder(), "priority holder"); for i = 1, #DATA.privates do eq(owner(i), nil, "nothing sold") end
end
do -- privates pay their owners at the start of an operating round, until phase 5; companies can't take them
  start(3, 1); for _, c in ipairs({ "pl:Red", "pl:Blue", "pl:Green" }) do setCounter(c, 2000) end
  for k = 1, 7 do go(k); pass(); pass() end
  local a, b, c = cash(1), cash(2), cash(3); endRound(); settleTable(); eq(roundIndex(), 2, "OR 1")
  eq(cash(1) - a, 5 + 15 + 30, "Red's pay"); eq(cash(2) - b, 10 + 20, "Blue's"); eq(cash(3) - c, 10 + 25, "Green's")
  objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[4].x, y = 1, z = DATA.phaseSpots[4].z }; a = cash(1); payPrivates(); eq(cash(1) - a, 5 + 15 + 30, "still in phase 4")
  objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[5].x, y = 1, z = DATA.phaseSpots[5].z }; a = cash(1); payPrivates(); eq(cash(1), a, "none from phase 5"); assert(privateCard(1), "but the cards stay")
end
do -- no two privates on the same spot, or off the area
  start(3, 1); setCounter("pl:Red", 3000)
  while AUC do if TURN == 1 then go(AUC.lot) else pass() end end
  local ps = {}; for _, o in ipairs(getObjects()) do if o.name:find(", pays %$") then ps[#ps + 1] = o.pos end end; eq(#ps, 7, "seven")
  for a = 1, 7 do assert(inSeat(DATA.seats[1])(ps[a]), "outside the area"); for b = a + 1, 7 do assert(math.abs(ps[a].x - ps[b].x) > 2.44 or math.abs(ps[a].z - ps[b].z) > 1.62, "privates overlap") end end
  local s = DATA.seats[1]; for _, p in ipairs(ps) do assert(p.x - 1.23 > s.x - s.w / 2 and p.x + 1.23 < s.x + s.w / 2, "sticks out of the area") end
end
do -- saved and loaded in the middle of it
  start(3, 1); go(1); pass(); local kept; local oldD, oldE = JSON.decode, JSON.encode; JSON.encode = function(x) kept = x; return "x" end; onSave(); local a = kept.auction
  JSON.decode = function() return { money = kept.money, par = {}, floated = {}, players = 3, stock = kept.stock, goods = {}, stacks = {}, rank = {}, nextRank = 1, active = kept.active, turn = kept.turn, passes = 0, auction = a } end
  AUC, TURN = nil, nil; ui["au.active"] = "false"; onLoad("x"); settleTable(); eq(AUC.high.n, 15, "the bid loaded"); eq(AUC.out[1], 2, "who is out"); eq(TURN, 3, "turn loaded"); eq(ui["au.active"], "true", "panel back"); JSON.decode, JSON.encode = oldD, oldE
  pass(); eq(owner(1), 1, "and it goes on")
end
-- the bandit variant: off by default; bribes set aside, the highest spent at the end of the stock round, the rest returned
do
  local function rb(id) rbClick({ color = DATA.seats[TURN].color }, "-1", id); settleTable() end
  newGame(firstSeats(3)); settleTable(); AUC = nil; UI.setAttribute("au", "active", "false")
  eq(ROBBER_ON, false, "off by default"); local r = objs[DATA.robber]; eq(r.pos.z, DATA.robberAway.z, "and put away")
  toggleRobber(); settleTable(); eq(ROBBER_ON, true, "switched on"); eq(r.pos.x, DATA.robberHome.x, "beside the island")
  for _, x in ipairs(DATA.seats) do setCounter(x.counter, 500) end
  FIRST_SR = true; setTurn(1); refreshRobber(); eq(ui["rb.active"], "false", "no bribing in the first stock round")
  FIRST_SR = false; setTurn(1); refreshRobber(); eq(ui["rb.active"], "true", "from the second"); eq(ui["rb_go.text"], "Bribe $5", "at least $5")
  rb("rb_up"); rb("rb_up"); eq(ui["rb_go.text"], "Bribe $15", "raised by the player"); rb("rb_go"); eq(cash(1), 485, "set aside"); eq(bribeOf(1), 15, "and recorded")
  setTurn(2); refreshRobber(); eq(ui["rb_go.text"], "Bribe $20", "the next must beat it by $5"); rb("rb_up"); rb("rb_go"); eq(bribeOf(2), 25, "Blue $25"); eq(cash(2), 475, "set aside")
  setTurn(1); refreshRobber(); eq(ui["rb_go.text"], "Raise to $30", "a raise"); rb("rb_go"); eq(cash(1), 470, "only the difference is set aside")
  setTurn(3); refreshRobber(); rb("rb_go"); eq(bribeOf(3), 35, "Green $35")
  eq((ACTED and PASSES == 0), true, "a bribe is an action, not a pass")
  drag(DATA.companies[1].ipo, seatPoint(3)); eq(open(), false, "and the last action of the turn: no buying after it")
  local bank = bankValue(); said = {}; endRound(); settleTable()
  eq(cash(3), 465, "the highest is spent"); eq(cash(1), 500, "Red's comes back"); eq(cash(2), 500, "Blue's too"); eq(bankValue(), bank - 30 - 25, "the bank pays back only the others")
  assert(heard("wins the bandit for $35"), "announced"); eq(#BRIBES, 0, "and cleared")
  -- a tie goes to whoever reached it first
  place(DATA.roundMarker, DATA.roundSpots[1]); FIRST_SR = false; setTurn(1); BRIBE_PICK = 0; rb("rb_go"); setTurn(2); refreshRobber()
  BRIBES[#BRIBES + 1] = { s = 2, n = 5, t = 999 }; transfer(DATA.seats[2].counter, "bank", 5); said = {}; endRound(); settleTable(); assert(heard(seatName(1) .. " wins the bandit for $5"), "the first to reach it")
  -- the hex it stands on produces nothing: said in the operating panel
  local h = objs[DATA.hexes[3]]; r.pos = { x = h.pos.x, y = 1.4, z = h.pos.z }; local i, name = robberHex(); eq(i, 3, "found on its hex"); eq(name, h.name, "with its good")
  assert(robberNote():find(h.name:lower(), 1, true), robberNote()); r.pos = { x = DATA.robberHome.x, y = 1.4, z = DATA.robberHome.z }; eq(robberHex(), nil, "beside the island: on no hex")
  -- saved and loaded, and switched off: bribes back, piece away
  setTurn(2); place(DATA.roundMarker, DATA.roundSpots[1]); FIRST_SR = false; BRIBE_PICK = 0; rbClick({}, "-1", "rb_go"); local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); JSON.encode = oE
  eq(kept.robberOn, true, "saved on"); eq(kept.bribes[1].n, 5, "with the bribe")
  local c2 = cash(2); toggleRobber(); settleTable(); eq(cash(2), c2 + 5, "switched off: the bribe comes back"); eq(r.pos.z, DATA.robberAway.z, "and the piece goes away"); eq(ui["rb.active"], "false", "no panel")
  newGame(firstSeats(3)); settleTable(); eq(ROBBER_ON, false, "a new game keeps the switch as it was"); eq(#BRIBES, 0, "and no bribes")
end
-- names: people are called by their names everywhere, and colors are only for telling apart
do
  local function plate(s) return objs[DATA.seats[s].plate].buttons[1].label end
  names = { Red = "Merlin", Blue = "Sam", Green = "Sam", Yellow = "Bartholomew the Great", White = "Watcher" }
  seated = { "Red", "Blue", "Green", "Yellow", "White" }; newGameSeated(); settleTable(); givePriority(1); settleTable(); beginAuction(1); settleTable()
  eq(playerName("Red"), "Merlin", "by name"); eq(playerName("Blue"), "Blue", "two Sams go by color"); eq(playerName("Green"), "Green", "both of them"); eq(playerName("Purple"), "Purple", "an empty seat"); eq(shortName("Yellow"), "Bartholomew.", "shortened"); eq(NAMES.White, nil, "spectators don't count")
  eq(plate(1), "Merlin\n$600", "on the plate"); eq(plate(5), "Purple\n$0", "empty seat's plate"); assert(bar():find("Merlin's turn"), bar()); assert(ui["au_who.text"]:find("^Merlin bids"), ui["au_who.text"]); assert(ui["au_pl_1.text"]:find("Merlin $600", 1, true), ui["au_pl_1.text"]); local all = ""; for k = 1, 5 do all = all .. (ui["au_pl_" .. k .. ".text"] or "") .. "|" end; assert(all:find("Bartholomew. $600", 1, true), all)
  said = {}; go(1); assert(heard("Merlin bids $15"), "bids"); eq(ui["au_bids_1"], "Merlin $15", "in the panel"); pass(); assert(heard("Blue passes on Windfall"), "passes"); pass(); pass(); pass(); assert(heard("Merlin gets Windfall"), "sales")
  au("au_skip"); givePriority(4); settleTable(); beginTurns(); drag(DATA.companies[1].ipo, seatPoint(4)); assert(ui["sd_title"]:find("^Bartholomew the Great starts"), ui["sd_title"]); choose(1); assert(heard("Bartholomew the Great starts Tidewater"), "par")
  drag(DATA.companies[1].ipo, seatPoint(1)); assert(ui["sd_title"]:find("^Merlin buys"), ui["sd_title"]); said = {}; choose(1); assert(heard("Merlin buys"), "buy"); assert(heard("it is Bartholomew the Great's turn"), "out of turn")
  openMoney("pl:Red"); assert(ui["mp_title"]:find("from Merlin"), ui["mp_title"]); eq(ui["mp_to_5.text"], "Bartholomew.", "on the buttons"); mp("mp_step_p10"); said = {}; mp("mp_to_5"); mp("mp_go"); assert(heard("Merlin gives $10 to Bartholomew the Great"), "transfer")
  openOperate(1); assert(ui["op_sub"]:find("President: Bartholomew the Great"), ui["op_sub"]); local d = dividendSplit(DATA.companies[1], 100); eq(d.seats[1].color, "Red", "money still goes by color")
  -- renamed, left, replaced
  seated = { "Red", "Blue", "Green", "White" }; onPlayerDisconnect(); settleTable(); eq(playerName("Yellow"), "Bartholomew the Great", "kept after leaving")
  names.Yellow = "Kim"; seated = { "Red", "Blue", "Green", "Yellow" }; onPlayerChangeColor(); settleTable(); eq(playerName("Yellow"), "Kim", "someone took over the seat"); assert(plate(4):find("^Kim"), plate(4)); assert(bar():find("Kim"), bar())
  names.Blue = "Alex"; onPlayerChangeColor(); settleTable(); eq(playerName("Green"), "Sam", "now the only Sam"); assert(plate(3):find("^Sam"), "and the plate follows")
  names.Red = "ABCDEFGHIJéKLM"; onPlayerChangeColor(); settleTable(); local short = shortName("Red"); assert(utf8.len(short), "a name isn't cut in the middle of a letter: " .. short)
  local kept; local oE = JSON.encode; JSON.encode = function(x) kept = x; return "x" end; onSave(); JSON.encode = oE; eq(kept.names.Yellow, "Kim", "saved")
  names = {}; newGame(firstSeats(3)); settleTable(); eq(playerName("Yellow"), "Yellow", "a new game forgets the old names")
end
SKIP_AUCTION = true
seated = {}; newGame(firstSeats(4)); settleTable(); for _ = 1, 1 do setCounter("pl:Red", 600) end
-- a reload with a question open lets go of the certificate
drag(DATA.companies[2].ipo, seatPoint(2)); local o = objs[PEND.o]; assert(o.locked, "held"); onLoad("x"); settleTable(); assert(not o.locked, "released on load")
-- the bank shows what it holds
bankShown = nil; showBank(); assert(objs[DATA.bankPlate].buttons[1] and objs[DATA.bankPlate].buttons[1].label:find("%$" .. bankValue()), "the bank plate shows the bank")
-- certificates are full size on the shares board and small in a player's area
eq(certScaleAt(DATA.companies[1].ipo), DATA.boardCert, "full size in the IPO"); eq(certScaleAt(DATA.companies[1].pool), DATA.boardCert, "and in the pool")
eq(certScaleAt(certHome(1, 1, true)), DATA.seatCert, "small in a player's area"); assert(DATA.boardCert > 2 * DATA.seatCert, "the board's are much bigger")
-- taking back stock round actions: a checkpoint round-trips through onSave, so encode for real here
do
  local function enc(x)
    local k = type(x)
    if k == "nil" then return "null" elseif k == "boolean" or k == "number" then return tostring(x)
    elseif k == "string" then return '"' .. x:gsub("\\", "\\\\"):gsub('"', '\\"'):gsub("\n", "\\n") .. '"' end
    local n, arr = 0, true
    for key in pairs(x) do n = n + 1; if type(key) ~= "number" then arr = false end end
    if n == 0 then return "[]" end
    if arr and n == #x then local r = {}; for i = 1, #x do r[i] = enc(x[i]) end return "[" .. table.concat(r, ",") .. "]" end
    local r = {}
    for key, y in pairs(x) do if type(y) ~= "function" then r[#r + 1] = enc(tostring(key)) .. ":" .. enc(y) end end
    return "{" .. table.concat(r, ",") .. "}"
  end
  local plain, plainDecode = JSON.encode, JSON.decode
  JSON.encode, JSON.decode = enc, decode
  seated = {}; newGame(firstSeats(4)); settleTable()
  local TW = DATA.companies[1]
  local charterAt = objs[TW.charter].pos
  local before = { cash = cash(1), bank = bankValue() }
  -- a par, taken back: the money, the certificate, the charter, the token and the par disc all go back
  drag(TW.ipo, seatPoint(1)); choose(1)
  assert(PAR[1] ~= nil and cash(1) < before.cash and stackOf(TW.token) ~= nil and parDiscAt(1) ~= nil, "started")
  eq(ui["tb_undo.interactable"] ~= "false", true, "Undo is offered")
  undoClick(); settleTable()
  eq(PAR[1], nil, "par taken back"); eq(cash(1), before.cash, "and the money"); eq(bankValue(), before.bank, "the bank too")
  eq(where(1, "ipo"), 10, "the president is back in the IPO"); eq(stackOf(TW.token), nil, "the token is off the market")
  eq(parDiscAt(1), nil, "the par disc is back in the supply")
  eq(objs[TW.charter].pos.x, charterAt.x, "the charter is back on the shelf"); eq(objs[TW.charter].pos.z, charterAt.z, "in depth too")
  assert(heard("Took back: Red starting"), "says so")
  everything(); noneLocked()
  -- a par at another price, then purchases and a sale; taking back the sale restores the price and the holdings
  drag(TW.ipo, seatPoint(1)); choose(3); buy(1, 2); buy(1, 2); buy(1, 3)
  local price, stack, c2, held = DATA.cells[tonumber((stackOf(TW.token)))].value, stackOf(TW.token), cash(2), sh(2, 1)
  sell(1, 2); choose(1)
  assert(sh(2, 1) == held - 1 and DATA.cells[tonumber((stackOf(TW.token)))].value < price, "sold, and the price fell")
  undoClick(); settleTable()
  eq(sh(2, 1), held, "the share is back"); eq(where(1, "pool"), 0, "the pool is empty"); eq(cash(2), c2, "the money is back")
  eq(stackOf(TW.token), stack, "the price is back"); eq(DATA.cells[tonumber((stackOf(TW.token)))].value, price, "at the same value")
  -- and the purchase before it
  local c3 = cash(3)
  undoClick(); settleTable()
  eq(sh(3, 1), 0, "the purchase is taken back"); eq(cash(3), c3 + PAR[1], "with its money"); everything(); noneLocked()
  -- a pass, taken back
  local turn = TURN
  tbClick(); settleTable(); assert(TURN ~= turn, "passed")
  undoClick(); settleTable(); eq(TURN, turn, "the turn is back"); eq(PASSES, 0, "and the pass")
  -- fix mode: a certificate goes where it is put, with no question and no money; leaving it reads the par disc
  local CC, c4 = DATA.companies[2], cash(4)
  fixClick(); assert(bar():find("FIX MODE"), "the bar says so")
  drag(CC.ipo, seatPoint(4)); eq(open(), false, "no question"); eq(cash(4), c4, "no money"); eq(sh(4, 2), 2, "the president is with Yellow")
  placeParDisc(2, 70); settleTable()
  fixClick(); settleTable(); eq(PAR[2], 70, "par read from the disc"); assert(not bar():find("FIX MODE"), "fix mode is off")
  everything(); noneLocked()
  JSON.encode, JSON.decode = plain, plainDecode
end
print("stock round ok: New Game, money, par, floating, buying, selling, presidency, dumping, refusals, charters, save, sizes, undo, fix mode")
