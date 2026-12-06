-- Offline test of harvesters, phases, forced purchases, failing and privates: lua tools/test-harvest.lua
-- It runs on the simulated table of test-stock.lua, whose beginning it borrows.
local head = assert(io.open("tools/test-stock.lua")):read("a")
head = head:sub(1, head:find("-- New Game: everything comes back, once", 1, true) - 1)
local body = [==[
turnProblem = REAL_TURN_PROBLEM
-- the sums here are written for 1s at $80 and six of them; the real ones are checked first
assert(DATA.harvesters[1].price == 40, "the 1s cost $40"); assert(supplyCount(1) == 0 or supplyCount(1) == 8, "and there are eight"); DATA.harvesters[1].price = 80
-- these tests open a company's panel by hand to act for it: that makes it the operating company (the lock on
-- other companies' panels has its own test in test-panel.lua)
do local real = openOperate; openOperate = function(i) NOW = i; real(i) end end
local function bar() return (ui["tb_text"] or "") .. " | " .. (ui["tb_sub"] or "") end
local function co(i) return counterValue(DATA.companies[i].counter) end
local function endTurnNow() tbClick(); settleTable() end
local function hs(ci) local r = {}; for _, h in ipairs(harvestersOf(DATA.companies[ci])) do r[#r + 1] = h.phase end; table.sort(r); return table.concat(r, ",") end
local function onC(ci) local p = charterPoint(DATA.companies[ci], 0.6, 0.6, 1); return { x = p[1], z = p[3] } end
local function cardAt(p, tag) local best; for _, o in ipairs(getObjects()) do if (o.type == "Card" or o.type == "Deck") and (tag == "harv" and isHarvester(o) or tag ~= "harv" and o.hasTag(tag)) and not HELD[o.guid] and math.abs(o.pos.x - p.x) < 1.2 and math.abs(o.pos.z - p.z) < 0.8 then best = o end end return best end
local function lift(o) if o.type == "Deck" then o = o.takeObject({ guid = o.getObjects()[#o.cards].guid }) end onObjectPickUp("Red", o); return o end
local function letgo(o, p) o.pos = { x = p.x, y = 3, z = p.z }; onObjectDrop("Red", o); settleTable(); return o end
-- harvesters are bought on the company's own turn, after its dividend; `raw` tries it without arranging that
local function tryBuy(i, ci, raw) if not raw and roundIndex() ~= 1 and FLOATED[ci] then NOW = ci; setFace(objs[DATA.companies[ci].token], true) end return letgo(lift(assert(cardAt(DATA.harvesters[i], "harv"), "pile " .. i .. " is empty")), onC(ci)) end
local function buyH(i, ci, face) tryBuy(i, ci); assert(open(), "not asked: " .. tostring(said[#said])); choose(face or 1) end
local function sentBack(why) assert(not open(), "should not have asked"); assert(heard(why), "expected '" .. why .. "', heard: " .. tostring(said[#said])); noneLocked(); said = {} end
local function supply() local r = {}; for i in ipairs(DATA.harvesters) do r[i] = supplyCount(i) - (i == 1 and supplyCount(1) > 0 and 2 or 0) end return table.concat(r, ",") end
local function found(ci, s, par) setCounter("pl:" .. DATA.seats[s].color, 3000); drag(DATA.companies[ci].ipo, seatPoint(s)); choose(par or 5); for _ = 1, 4 do buy(ci, s) end end
local function toOR() endRound(); settleTable() end
local function pay() opClick({}, "-1", "op_pay"); settleTable() end
local function drain(i) for _, o in ipairs(getObjects()) do if isHarvester(o) and math.abs(o.pos.x - DATA.harvesters[i].x) < 1 and math.abs(o.pos.z - DATA.harvesters[i].z) < 0.8 then objs[o.guid] = nil end end end
local function fresh(n) newGame(firstSeats(n or 3)); settleTable(); givePriority(1); settleTable(); beginTurns(); said = {}; for _, g in ipairs(DATA.goods) do place(g.marker, g.steps[3]) end; STOCK = { 5, 5, 5, 5, 5 }; showStock() end -- goods at $20 each with 5 in stock, so the sums here are simple
local function phase() return DATA.phaseNumbers[phaseNow()] end

-- buying: only in operating rounds, by floated companies, in order, for cash
fresh(); eq(supplyCount(1), 8, "eight 1s"); eq(supply(), "6,4,4,2,3,2,12", "supply (less two)"); found(1, 1); found(2, 2, 7); noneLocked()
tryBuy(1, 1); sentBack("bought in operating rounds"); eq(supply(), "6,4,4,2,3,2,12", "back on its pile")
toOR(); eq(NOW, 2, "Cinder Cape at $100 operates first"); tryBuy(1, 3); sentBack("hasn't floated")
tryBuy(2, 2); sentBack("bought in order: the 1 comes first"); eq(supply(), "6,4,4,2,3,2,12", "all back")
tryBuy(1, 2); assert(open(), "asked"); assert(ui["sd_title"]:find("$80", 1, true), ui["sd_title"]); cancel(); eq(hs(2), "", "canceled"); eq(co(2), 1000, "free"); eq(supply(), "6,4,4,2,3,2,12", "back"); noneLocked()
buyH(1, 2); eq(hs(2), "1", "has it"); eq(co(2), 920, "paid"); eq(supply(), "5,4,4,2,3,2,12", "taken"); eq(phase(), 1, "still phase 1"); everything(); noneLocked()
-- only on its own turn, after its dividend; the turn can't end without a harvester
tryBuy(1, 1, true); sentBack("on its own turn: it is Cinder Cape Company's"); setFace(objs[DATA.companies[2].token], false); tryBuy(1, 2, true); sentBack("after paying its dividend"); openOperate(2); pay(); tryBuy(1, 2, true); assert(open(), "now it may"); cancel()
pay(); endTurnNow(); eq(NOW, 1, "next"); pay(); said = {}; endTurnNow(); eq(NOW, 1, "not without a harvester"); sentBack("must buy a harvester: drag the 1 ($80)")
buyH(1, 1); buyH(1, 1); buyH(1, 1); buyH(1, 1); eq(hs(1), "1,1,1,1", "four"); tryBuy(1, 1); sentBack("at its limit of 4"); eq(supply(), "1,4,4,2,3,2,12", "back")
-- too many goods also holds the turn up, by the limit in force when it ends
addGoods(1, 2, 4); said = {}; endTurnNow(); eq(NOW, 1, "over its storage"); sentBack("may keep 3 goods and has 4: give up 1"); openOperate(1); opClick({}, "-1", "op_sell_2"); settleTable(); eq(goodsOf(1, 2), 3, "gave one up"); eq(turnProblem(1), nil, "now it may end"); addGoods(1, 2, 2); assert(turnProblem(1), "five is too many in yellow"); objs[DATA.phaseMarker].pos.z = DATA.phaseSpots[2].z; assert(turnProblem(1), "nor in phase 2, which is yellow"); objs[DATA.phaseMarker].pos.z = DATA.phaseSpots[3].z; eq(turnProblem(1), nil, "but not if its purchase began green"); objs[DATA.phaseMarker].pos.z = DATA.phaseSpots[1].z
addGoods(1, 2, -5); addGoods(2, 3, 9); eq(turnProblem(1), nil, "another company's goods don't matter on this turn"); addGoods(2, 3, -9)
-- they lie apart on the charter, small, and travel with it
local function cardsOn(ci) local r = {}; for _, o in ipairs(getObjects()) do if o.type == "Card" and o.hasTag("harv") and onCharter(DATA.companies[ci], o.pos) then r[#r + 1] = o end end return r end
local on = cardsOn(1); eq(#on, 4, "four cards"); for a = 1, 4 do eq(on[a].getScale().x, DATA.smallCard, "small"); for b = a + 1, 4 do assert(math.abs(on[a].pos.x - on[b].pos.x) > 1.2 or math.abs(on[a].pos.z - on[b].pos.z) > 0.79, "harvesters overlap") end end
teleportCharter(1, { x = 0, z = -20 }); eq(hs(1), "1,1,1,1", "they go where the charter goes"); teleportCharter(1, charterSlot(1))
endTurnNow(); eq(roundIndex(), 1, "stock round")

-- two-sided: the side chosen; the first 2 starts phase 2
toOR(); eq(NOW, 2, "Cinder Cape"); drain(1); local oldco = co(2); tryBuy(2, 2); assert(ui["sd_body"]:find("starts phase 2"), ui["sd_body"]); eq(ui["sd_opt_1.text"], "Buy the 2, $" .. DATA.harvesters[2].price, "one side: just bought"); said = {}; choose(1)
eq(co(2), oldco - DATA.harvesters[2].price, "paid"); eq(phase(), 2, "phase 2"); assert(heard("Phase 2 begins: limit 4, 1 OR a set"), "announced"); assert(not heard("towns may be built"), "the 2s are yellow"); local two; for _, o in ipairs(cardsOn(2)) do if o.name:find("^2:") then two = o end end; eq(two.rot.z, 0, "face up"); eq(SET_ORS, 1, "this set still has one OR")
buyH(2, 2); local up = 0; for _, o in ipairs(cardsOn(2)) do if o.name:find("^2:") and o.rot.z == 0 then up = up + 1 end end; eq(up, 2, "both face up: a card has one side"); eq(hs(2), "1,2,2", "holdings")
letgo(lift(two), { x = onC(2).x, z = onC(2).z }); eq(hs(2), "1,2,2", "moved about on its charter"); eq(two.rot.z, 0, "still face up"); noneLocked()
letgo(lift(two), onC(1)); sentBack("with the Deal button"); letgo(lift(two), { x = 0, z = 3 }); sentBack("only be discarded when"); eq(hs(2), "1,2,2", "still there"); eq(two.rot.z, 0, "still face up")
-- rusting: the first 3 takes every 1, everywhere
setCounter("co:TW", 3000); setCounter("co:CC", 3000); drain(2); said = {}; buyH(3, 2); eq(phase(), 3, "phase 3"); assert(heard("towns may be built"), "green begins"); eq(hs(2), "2,2,3", "Cinder Cape lost its 1"); eq(hs(1), "", "Tidewater lost all four"); assert(heard("1s rust (TW, TW, TW, TW, CC)"), said[#said - 1] or ""); eq(co(1), 3000, "no refund"); noneLocked()
-- the limit falls in phase 4, 2s rust, and the buyer may be left over it
buyH(3, 2); eq(hs(2), "2,2,3,3", "four"); pay(); endTurnNow(); eq(NOW, 1, "Tidewater"); buyH(3, 1); drain(3); pay(); eq(supplyCount(3), 0, "3s gone (one put aside: there are four)")
endTurnNow(); toOR(); said = {}; eq(NOW, 2, "Cinder Cape"); tryBuy(4, 2); sentBack("at its limit of 4"); eq(phase(), 3, "unchanged")
NOW = 1; buyH(4, 1); eq(phase(), 4, "phase 4"); eq(hs(2), "3,3", "2s rusted"); eq(hs(1), "3,4", "Tidewater"); eq(#overLimit(), 0, "nobody over"); NOW = 2
-- 5: limit 2, privates stop paying but stay, 3s stay (they rust at 6)
local pr = {}; for i in ipairs(DATA.privates) do pr[i] = privateCard(i); end; letgo(lift(pr[1]), { x = 0, z = 3 })
for i, o in ipairs(pr) do o.pos = { x = DATA.seats[3].x - 3 + i, y = 1, z = DATA.seats[3].z - 8 } end
buyH(4, 2); eq(hs(2), "3,3,4", "Cinder Cape at the limit of 3"); drain(4); tryBuy(5, 1); assert(open(), "asked"); assert(ui["sd_body"]:find("privates stop paying"), ui["sd_body"]); said = {}; choose(1)
eq(phase(), 5, "phase 5"); eq(hs(1), "3,4,5", "3s don't rust yet"); for i in ipairs(DATA.privates) do assert(privateCard(i), "private " .. i .. " stays") end; assert(heard("privates stop paying"), "said")
eq(#overLimit(), 2, "both over the limit of 2"); assert(heard("Cinder Cape Company has 3 harvesters and the limit is 2"), "told"); tryBuy(5, 2); sentBack("at its limit of 2")
pay(); said = {}; endTurnNow(); eq(NOW, 2, "can't end the turn"); sentBack("over its harvester limit"); local three; for _, o in ipairs(cardsOn(2)) do if o.name:find("^3:") then three = o end end
letgo(lift(three), { x = 0, z = 3 }); assert(open(), "asked to discard"); cancel(); eq(hs(2), "3,3,4", "canceled"); letgo(lift(three), { x = 0, z = 3 }); choose(1); eq(hs(2), "3,4", "discarded"); noneLocked()
letgo(lift(cardsOn(2)[1]), { x = 0, z = 3 }); sentBack("only be discarded when"); setFace(objs[DATA.companies[1].token], false); endTurnNow(); eq(NOW, 2, "Tidewater must discard too, and at once"); sentBack("Tidewater Company is over its harvester limit"); for _, o in ipairs(cardsOn(1)) do if o.name:find("^3:") then letgo(lift(o), { x = 0, z = 3 }); choose(1) break end end; eq(#overLimit(), 0, "both have"); endTurnNow(); eq(NOW, 1, "now it can end")
-- 6 rusts the 3s; 8 the 4s; permanents stay
for _, o in ipairs(cardsOn(1)) do if o.name:find("^3:") then letgo(lift(o), { x = 0, z = 3 }); choose(1) end end; eq(hs(1), "4,5", "Tidewater down to two")
drain(5); local f; for _, o in ipairs(cardsOn(1)) do if o.name:find("^4:") then f = o end end; objs[f.guid] = nil; buyH(6, 1); eq(phase(), 6, "phase 6"); eq(hs(1), "5,6", "Tidewater"); eq(hs(2), "4", "3s rusted at 6")
drain(6); setCounter("co:CC", 2000); do local real = overLimit; overLimit = function() return { { c = 1, n = 3 } } end; said = {}; tryBuy(7, 2); sentBack("Tidewater Company must discard down to its limit first"); overLimit = real end; buyH(7, 2); eq(phase(), 8, "phase 8"); eq(hs(2), "8", "4s rusted"); eq(hs(1), "5,6", "permanent"); buyH(7, 2); eq(hs(2), "8,8", "8s are unlimited"); everything(); noneLocked()

-- buying earlier doesn't stop a president being forced to sell in an operating round
-- forced purchases. Goods first, then the president's cash
fresh(); found(1, 1); found(2, 2, 7); toOR(); NOW = 1; openOperate(1); setCounter("co:TW", 30); setCounter("pl:Red", 500); addGoods(1, 1, 1); addGoods(1, 5, 1); settleTable()
tryBuy(1, 1); assert(ui["sd_title"]:find("must buy a harvester"), ui["sd_title"]); assert(ui["sd_body"]:find("worth $40, are sold first", 1, true), ui["sd_body"]); eq(ui["sd_opt_1.text"], "Sell goods", "goods first"); eq(ui["sd_opt_2.active"], "false", "nothing else offered"); local st = STOCK[1]; choose(1)
eq(co(1), 70, "goods sold at the market price"); eq(STOCK[1], st + 1, "to the market"); eq(goodsOf(1, 1), 0, "gone"); assert(open(), "then the president"); assert(ui["sd_body"]:find("Red pays the other $10"), ui["sd_body"]); choose(1); eq(hs(1), "1", "bought"); eq(co(1), 0, "treasury emptied"); eq(cash(1), 490, "Red paid 10"); everything(); noneLocked()
-- goods alone are enough: an ordinary purchase
for _, o in ipairs(cardsOn(1)) do objs[o.guid] = nil end; setCounter("co:TW", 30); addGoods(1, 2, 3); tryBuy(1, 1); choose(1); assert(open(), "asks normally now"); eq(ui["sd_title"], "Tidewater Company buys a harvester, $80", "an ordinary purchase"); choose(1); eq(hs(1), "1", "bought"); eq(co(1), 10, "no help needed"); eq(cash(1), 490, "Red pays nothing"); everything()
-- with a harvester already, it may not be forced
setCounter("co:TW", 30); tryBuy(1, 1); sentBack("has only $30")
-- the president must sell shares of other companies, but not of this one
for _, o in ipairs(cardsOn(1)) do objs[o.guid] = nil end; said = {}
toOR(); if roundIndex() ~= 1 then toOR() end; setCounter("pl:Red", 3000); buy(2, 1); buy(2, 1); toOR(); NOW = 1; openOperate(1); TURN = 1; setCounter("co:TW", 10); setCounter("pl:Red", 5); tryBuy(1, 1)
assert(ui["sd_body"]:find("$65 short", 1, true) and ui["sd_body"]:find("must be sold"), ui["sd_body"]); eq(ui["sd_opt_1.active"], "false", "no way round it"); cancel(); eq(hs(1), "", "not bought"); local pri = LAST_SEAT
said = {}; sell(1, 1); sentBack("own shares can't be sold"); eq(sh(1, 1), 6, "kept"); local a = DATA.cells[tonumber((stackOf(DATA.companies[2].token)))].value; SELL_FIRST, BOUGHT = true, true; sell(2, 1); assert(open(), "may sell the other, whatever was bought before"); choose(1); SELL_FIRST = false; eq(cash(1), 5 + a, "sold"); eq(LAST_SEAT, pri, "which doesn't touch priority")
tryBuy(1, 1); assert(ui["sd_body"]:find("Red pays the other $70"), ui["sd_body"]); choose(1); eq(hs(1), "1", "bought"); eq(cash(1), 5 + a - 70, "paid"); everything(); noneLocked()
-- nobody else may deal in shares during an operating round
said = {}; sell(2, 2); sentBack("sold in stock rounds"); drag(DATA.companies[1].ipo, seatPoint(2)); sentBack("bought in stock rounds")
-- a company fails: the president keeps the cash, everything else goes, and it can start again
for _, o in ipairs(cardsOn(1)) do objs[o.guid] = nil end; for k = 1, 4 do local m; for _, o in ipairs(getObjectsWithTag("marker")) do if o.name:find("^Tidewater") and onCharter(DATA.companies[1], o.pos) then m = o end end; if m and k <= 2 then m.pos = { x = DATA.spots[k].x, y = 1.5, z = DATA.spots[k].z } end end
for _, o in ipairs(getObjects()) do if o.hasTag("cert") and inSeat(DATA.seats[1])(o.pos) then local inf = certInfo(o); if inf and inf.c == 2 then objs[o.guid] = nil; o.pos = { x = DATA.seats[2].x + 3.9, y = 1, z = DATA.seats[2].z - 9.5 }; objs[o.guid] = o end end end
setCounter("co:TW", 25); setCounter("pl:Red", 40); tryBuy(1, 1); assert(ui["sd_body"]:find("nothing left that can be sold"), ui["sd_body"]); eq(ui["sd_opt_1.text"], "It closes", "offered"); local bank = bankValue(); said = {}; choose(1)
eq(cash(1), 40, "the president keeps the cash"); eq(co(1), 0, "treasury to the bank"); eq(bankValue(), bank + 25, "to the bank"); assert(heard(" closes. Its markers come off"), "announced"); eq(FLOATED[1], nil, "unfloated"); eq(PAR[1], nil, "no par"); eq(stackOf(DATA.companies[1].token), nil, "off the market"); eq(where(1, "ipo"), 10, "all ten shares back in the IPO"); eq(sh(1, 1), 0, "worthless and gone"); everything(); noneLocked()
local onch = 0; for _, o in ipairs(getObjectsWithTag("marker")) do if o.name:find("^Tidewater") then onch = onch + (onCharter(DATA.companies[1], o.pos) and 1 or 0) end end; eq(onch, 4, "all four markers back on its charter"); assert(objs[DATA.companies[1].charter].pos.z > 27, "back on the shelf"); assert(onCharter(DATA.companies[1], objs[DATA.companies[1].token].pos), "token too"); eq(parDiscAt(1), nil, "its par disc went home"); eq(OP, nil, "panel closed"); eq(NOW, nil, "no longer operating"); eq(supplyCount(1), 5, "the unbought harvester is back")
endTurnNow(); while roundIndex() ~= 1 do if NOW then pay(); if hs(NOW) == "" then setCounter("co:" .. DATA.companies[NOW].id, 500); buyH(1, NOW) end end; endTurnNow() end
found(1, 3, 3); eq(FLOATED[1], true, "started again by someone else"); eq(PAR[1], 70, "at a new par"); eq(parShown(parDiscAt(1)), 70, "and a disc showing it"); eq(presidentOf(DATA.companies[1]), "Green", "Green presides"); eq(co(1), 700, "with a new treasury"); everything()
-- walking into the bankrupt zone fails a company as well
toOR(); local at; for i, x in ipairs(DATA.cells) do if x.row == 7 and x.col == 0 then at = i end end; removeFromStack(DATA.companies[1].token); STACKS[tostring(at)] = { DATA.companies[1].token }; openOperate(1); NOW = 1; assert(ui["op_div"]:find("CLOSES"), ui["op_div"]); pay(); eq(FLOATED[1], nil, "failed"); eq(where(1, "ipo"), 10, "shares back"); everything(); endTurnNow(); assert(NOW ~= 1, "the round goes on")

-- privates: they stay with their owner, whose abilities any company may use in its turn
local function giveP(i, s) local o = privateCard(i); local p = privateHome(s or 1, o); o.pos = { x = p.x, y = 1, z = p.z } end
local function toPhase(i) objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[i].x, y = 1, z = DATA.phaseSpots[i].z } end
local function eff(k) opClick({}, "-1", "op_eff_" .. k); settleTable() end
fresh(); found(1, 1); found(2, 2, 7); for i in ipairs(DATA.privates) do giveP(i) end
said = {}; letgo(lift(privateCard(2)), onC(1)); sentBack("stays with its owner"); assert(privateOwner(2) == 1, "back with Red"); said = {}; letgo(lift(privateCard(2)), { x = DATA.seats[2].x, z = DATA.seats[2].z }); sentBack("stays with its owner"); eq(privateOwner(2), 1, "not handed to Blue")
do local o = privateCard(3); local c = onC(2); o.pos = { x = c.x, y = 1, z = c.z }; letgo(lift(o), onC(2)); eq(privateOwner(3), presidentSeat(2), "a private found on a charter goes to its president, never into a slot"); giveP(3) end
toOR(); NOW = 1; openOperate(1); local R = " (" .. shortName("Red") .. ")"
eq(ui["op_eff_1.text"], "Windfall" .. R, "Red's, named"); eq(ui["op_eff_2.text"], "Highway Team" .. R, "in yellow:"); eq(ui["op_eff_3.text"], "Settlers" .. R, "three"); eq(ui["op_eff_4.active"], "false", "no more")
-- Windfall: one good from the market's stock
local s5 = STOCK[5]; eff(1); local s2 = STOCK[2]; STOCK[2] = 0; opClick({}, "-1", "op_harv_2"); settleTable(); eq(goodsOf(1, 2), 0, "none from an empty stock"); STOCK[2] = s2; eq(privateCard(1), nil, "closed"); eq(ui["op_harv_5.text"], "From stock", "the goods buttons take from stock"); assert(ui["op_free"]:find("Windfall"), ui["op_free"])
opClick({}, "-1", "op_harv_5"); settleTable(); eq(goodsOf(1, 5), 1, "one iron"); eq(STOCK[5], s5 - 1, "from the stock"); eq(ui["op_harv_5.text"], "Harvest +1", "and that's all"); eq(ui["op_div_5.interactable"], "false", "not harvested, so not for the dividend")
-- green: the Importer, from outside the market, and Unexpected Demand, out of it
toPhase(3); refreshPanels(); eq(ui["op_eff_1.text"], "Importer" .. R, "green opens more"); eq(ui["op_eff_5.text"], "Migration" .. R, "five now")
local s1 = STOCK[1]; eff(1); eq(ui["op_harv_1.text"], "Take 1", "take"); opClick({}, "-1", "op_harv_1"); opClick({}, "-1", "op_harv_1"); settleTable(); eq(goodsOf(1, 1), 2, "two brick"); eq(STOCK[1], s1, "the market's untouched"); eq(OP.mode, nil, "done after two")
eff(1); eq(ui["op_harv_1.text"], "Remove 1", "Unexpected Demand"); for _ = 1, 3 do opClick({}, "-1", "op_harv_1") end; settleTable(); eq(STOCK[1], s1 - 3, "three removed"); eq(goodsOf(1, 1), 2, "to nobody")
eq(ui["op_eff_1.text"], "Done (Unexpected Demand)", "it may stop short of ten"); eq(ui["op_eff_2.active"], "false", "nothing else meanwhile"); eff(1); eq(OP.mode, nil, "stopped"); eq(ui["op_harv_1.text"], "Harvest +1", "back to harvesting"); eq(privateCard(3), nil, "closed")
-- roads beside the build, then the build itself, and only one build
eq(ui["op_eff_1.text"], "Highway Team" .. R, "next"); eff(1); eq(privateCard(4), nil, "closed"); eq(OP.built or false, false, "not the build")
eq(ui["op_eff_1.text"], "Settlers" .. R, "next"); eff(1); eq(privateCard(5), nil, "closed"); eq(OP.built, true, "the build")
eq(ui["op_eff_1.interactable"], "false", "Migration is a build too, and one has been made"); eff(1); assert(privateCard(6), "refused")
-- brown: Population Explosion; another president's company is offered none of Red's privates, and phase 5 stops the pay but not the use
toPhase(5); OPS = {}; openOperate(2); eq(ui["op_eff_1.active"], "false", "only a private's owner may use it")
OPS = {}; openOperate(1); eq(ui["op_eff_1.text"], "Migration" .. R, "still usable in brown"); eq(ui["op_eff_2.text"], "Population Explosion" .. R, "and now this"); eff(2); eq(privateCard(7), nil, "used"); eq(OP.built, true, "as its build")
everything(); noneLocked()
toPhase(1); OPS = {}; setCounter("co:TW", 500); setCounter("co:CC", 500); NOW = 1; buyH(1, 1); NOW = 2; buyH(1, 2)
-- deals move harvesters to their places, with their side; a reload lets go; New Game restores everything
drain(1); buyH(2, 2); NOW = 1; setFace(objs[DATA.companies[1].token], true); OPS = {}; openOperate(1); opClick({}, "-1", "op_transfer"); trPick({}, "-1", "tr_pick_1"); trClick({}, "-1", "tr_step_h2_m1"); trClick({}, "-1", "tr_step_c_p1"); do local real = overLimit; overLimit = function() return { { c = 2, n = 5 } } end; assert((dealProblem() or ""):find("must discard down"), "discards come first"); overLimit = real end; trClick({}, "-1", "tr_confirm"); settleTable(); eq(hs(1) .. "/" .. hs(2), "1,2/1", "dealt"); for _, o in ipairs(cardsOn(1)) do if o.name:find("^2:") then eq(o.rot.z, 0, "face up after the deal") end end; noneLocked()
tryBuy(2, 1); local o = objs[PEND.o]; assert(o.locked, "held"); JSON.decode = function() return { money = MONEY, stacks = STACKS, rank = RANK, nextRank = NEXT_RANK, goods = {}, stock = STOCK, par = {}, floated = {}, players = 3 } end; PEND = nil; onLoad("x"); settleTable(); assert(not o.locked, "released on load"); JSON.decode = decode
fresh(4); eq(supply(), "6,4,4,2,3,2,12", "New Game restores the supply"); eq(phase(), 1, "phase 1"); for i in ipairs(DATA.privates) do local q = privateCard(i); assert(q, "private " .. i); eq(q.getScale().x, DATA.fullCard, "full size") end; for i = 1, 8 do eq(hs(i), "", "no harvesters") end; everything(); noneLocked()
-- doing nothing isn't punished: a company with a harvester may pay nothing and end its turn, at one press
do
  fresh(); found(1, 1); found(2, 2, 7); toOR(); eq(NOW, 2, "Cinder Cape first"); openOperate(2); assert(not ui["op_div"]:find("CLOSES"), "no warning"); opClick({}, "-1", "op_pay"); settleTable(); eq(OP.paid, true, "paid nothing at one press"); buyH(1, 2); endTurnNow(); openOperate(1); pay(); buyH(1, 1); endTurnNow()
  toOR(); eq(NOW, 2, "Cinder Cape again"); openOperate(2); pay(); endTurnNow(); assert(not open(), "not asked"); eq(FLOATED[2], true, "it lives"); eq(NOW, 1, "and the round goes on"); openOperate(1); pay(); endTurnNow(); eq(roundIndex(), 1, "the round is over")
  do -- a save in the middle of it, with the panel closed, remembers what was done
    toOR(); setFace(objs[DATA.companies[2].token], true); NOW = 1; OPS = {}; openOperate(1); opClick({}, "-1", "op_harv_1"); opClick({}, "-1", "op_harv_1"); opClick({}, "-1", "op_close"); local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); eq(kept.op, nil, "panel closed"); eq(#kept.ops, 1, "but its turn is saved")
    JSON.decode = function() return { money = kept.money, par = { ["1"] = 80 }, floated = { ["1"] = true }, players = 3, stock = kept.stock, goods = { ["1"] = kept.goods[1] }, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = kept.turn, now = kept.now, ops = kept.ops } end
    OPS, OP = {}, nil; onLoad("x"); settleTable(); JSON.encode, JSON.decode = oE, oD; openOperate(1); eq(OP.got[1], 2, "two brick"); eq(ui["op_buy_1.interactable"], "false", "and its trading is over"); pay(); endTurnNow()
  end
  -- the Roads and Builder privates are builds, one a turn; the Importer isn't
  toOR(); toPhase(3); for _, i in ipairs({ 2, 4, 5 }) do giveP(i) end; OPS = {}; openOperate(1); eff(1); eff(1); eq(OP.built or false, false, "the Importer builds nothing"); eff(1); eq(privateCard(4), nil, "Highway Team used"); eq(OP.built or false, false, "and isn't the build"); eff(1); eq(privateCard(5), nil, "so Settlers may be used as well"); eq(OP.built, true, "which is")
  do -- Roads after the build is fine, the Builder isn't; neither once it has harvested or paid
    fresh(); found(1, 1); toOR(); toPhase(3); for _, i in ipairs({ 4, 5 }) do giveP(i) end; OPS = {}; openOperate(1); opClick({}, "-1", "op_slot_village"); eq(OP.built, true, "built"); eq(ui["op_eff_1.interactable"], "true", "Highway Team still offered"); eq(ui["op_eff_2.interactable"], "false", "Settlers isn't"); eff(2); assert(privateCard(5), "and is refused"); opClick({}, "-1", "op_harv_1"); eq(ui["op_eff_1.interactable"], "false", "not after harvesting"); eff(1); assert(privateCard(4), "refused"); opClick({}, "-1", "op_undo"); eff(1); eq(privateCard(4), nil, "before it, yes"); eq(OP.built, true, "and the build is still made")
  end
end
-- a new company builds its home before anything else
HOME_RULE = true
do
  fresh(); found(1, 1); found(2, 2, 7); toOR(); eq(NOW, 2, "Cinder Cape"); openOperate(2); assert(ui["op_now"]:find("build the home: a village on the coast ($78", 1, true), ui["op_turn"])
  opClick({}, "-1", "op_pay"); eq(OP.paid, false, "it can't just pay nothing"); sentBack("must build its home first"); opClick({}, "-1", "op_harv_1"); eq(goodsOf(2, 1), 0, "nor harvest"); opClick({}, "-1", "op_buy_1"); opClick({}, "-1", "op_buy_2"); eq(ui["op_need_road"], "its home comes first", "nor lay a road"); eq(ui["op_build_road.interactable"], "false", "shown"); opClick({}, "-1", "op_build_road"); eq(goodsOf(2, 1), 1, "refused"); eq(HOME[2], nil, "still none")
  for _, k in ipairs({ 1, 3, 4 }) do opClick({}, "-1", "op_buy_" .. k) end; opClick({}, "-1", "op_build_village"); eq(HOME[2], true, "a village is a home"); opClick({}, "-1", "op_undo"); eq(HOME[2], nil, "taken back"); opClick({}, "-1", "op_slot_village"); eq(HOME[2], true, "so is an open slot"); opClick({}, "-1", "op_undo"); eq(HOME[2], nil, "taken back"); opClick({}, "-1", "op_build_village"); pay(); eq(OP.paid, true, "and now it may go on"); buyH(1, 2); endTurnNow()
  eq(NOW, 1, "Tidewater"); eq(needsHome(1), true, "has none of its own"); openOperate(1); opClick({}, "-1", "op_slot_village"); pay(); buyH(1, 1); endTurnNow()
  toOR(); eq(NOW, 2, "Cinder Cape again"); openOperate(2); eq(goodsOf(2, 1), 1, "its brick"); opClick({}, "-1", "op_build_road"); eq(goodsOf(2, 1), 0, "now it may lay roads"); opClick({}, "-1", "op_undo"); eq(HOME[2], true, "taking back a road leaves the home")
  local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); local function reload(home) JSON.decode = function() return { money = kept.money, par = {}, floated = { ["1"] = true, ["2"] = true }, players = 3, stock = kept.stock, goods = {}, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = kept.turn, now = kept.now, home = home } end; HOME = {}; onLoad("x"); settleTable() end
  table.sort(kept.home); eq(table.concat(kept.home, ","), "1,2", "saved"); reload({ 2 }); eq(HOME[2], true, "loaded"); eq(HOME[1], nil, "exactly"); reload(nil); eq(HOME[1], true, "an older save: companies that had floated have homes"); JSON.encode, JSON.decode = oE, oD
  do -- a company without a home is nobody to deal with, and may not spend its home's money on anything else
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true }; NOW = 1; OPS = {}; openOperate(1); opClick({}, "-1", "op_transfer"); eq(#dealPartners(), 0, "Cinder Cape can't be dealt with"); assert(dealProblem():find("built its home"), dealProblem()); HOME[2] = true; eq(#dealPartners(), 1, "until it has one"); trClick({}, "-1", "tr_cancel")
    HOME = { [1] = true }; opClick({}, "-1", "op_harv_1"); opClick({}, "-1", "op_transfer"); eq(#dealPartners(), 0, "nor sold the harvest"); trClick({}, "-1", "tr_cancel"); setFace(objs[DATA.companies[1].token], true); OPS = {}; openOperate(1); opClick({}, "-1", "op_transfer"); eq(#dealPartners(), 0, "nor bought from"); trClick({}, "-1", "tr_cancel"); setFace(objs[DATA.companies[1].token], false)
    NOW = 2; OPS = {}; openOperate(2); -- on its own turn it may deal, if it can still build its home afterward
    eq(ui["op_transfer.interactable"], "true", "on its own turn it may deal"); local function deal(n, cash) opClick({}, "-1", "op_transfer"); TR.b, TR.n, TR.cash = 1, n, cash; local p = dealProblem(); return p end
    addGoods(1, 4, 2); addGoods(1, 5, 1); setCounter("co:CC", 110)
    local p = deal({ 0, 0, 0, -1, 0 }, 59); assert(p and p:find("couldn't pay for its home"), p); trClick({}, "-1", "tr_confirm"); eq(co(2), 110, "iron for $59 leaves 51, and the rest costs 52"); trClick({}, "-1", "tr_cancel")
    eq(deal({ 0, 0, 0, -1, 0 }, 58), nil, "for $58 it leaves 52, just enough"); trClick({}, "-1", "tr_cancel")
    eq(deal({ 0, 0, 0, 0, -1 }, 32), nil, "a gold for $32 leaves 78"); trClick({}, "-1", "tr_cancel"); p = deal({ 0, 0, 0, 0, -1 }, 33); assert(p and p:find("its home"), p); trClick({}, "-1", "tr_cancel")
    p = deal({ 0, 0, 0, -2, 0 }, 59); assert(p and p:find("its home"), "a second iron is no help"); trClick({}, "-1", "tr_cancel")
    setCounter("co:CC", 84); addGoods(2, 4, 1); p = deal({ 0, 0, 0, 1, 0 }, 10); eq(p and p:find("its home") ~= nil, false, "it may sell one, if it can pay for another"); trClick({}, "-1", "tr_cancel"); setCounter("co:CC", 60); p = deal({ 0, 0, 0, 1, 0 }, -10); assert(p and p:find("its home"), "but not if it can't"); trClick({}, "-1", "tr_cancel"); addGoods(2, 4, -1)
    STOCK[4] = 0; showStock(); setCounter("co:CC", 112); eq(deal({ 0, 0, 0, -1, 0 }, 60), nil, "with none in the market, a hoarder can ask up to what an import costs"); trClick({}, "-1", "tr_confirm"); settleTable(); eq(co(2), 52, "paid"); eq(goodsOf(2, 4), 1, "its iron"); if TR ~= nil then trClick({}, "-1", "tr_cancel") end
    addGoods(2, 4, -1); addGoods(1, 4, -1); addGoods(1, 5, -1); setCounter("co:TW", co(1) - 60); STOCK = { 5, 5, 5, 5, 5 }; showStock(); OPS = {}; openOperate(2)
    setCounter("co:CC", 110); refreshPanels(); eq(ui["op_buy_5.interactable"], "true", "gold at 26 still leaves 84 for a village at 78"); opClick({}, "-1", "op_buy_5"); eq(co(2), 84, "bought"); eq(ui["op_buy_2.interactable"], "false", "lumber would leave 58"); said = {}; opClick({}, "-1", "op_buy_2"); eq(co(2), 84, "refused"); sentBack("couldn't pay for its home")
    opClick({}, "-1", "op_buy_4"); eq(co(2), 58, "iron is for the home, so it may be bought"); opClick({}, "-1", "op_buy_4"); eq(co(2), 58, "but a second iron isn't"); eq(goodsOf(2, 4), 1, "refused"); opClick({}, "-1", "op_sell_4"); eq(goodsOf(2, 4), 0, "selling it back for 20 leaves 78, which is just enough"); opClick({}, "-1", "op_undo"); setCounter("co:CC", 57); opClick({}, "-1", "op_sell_4"); eq(goodsOf(2, 4), 1, "but not if it leaves 77"); eq(ui["op_sell_4.interactable"], "false", "shown"); setCounter("co:CC", 58)
    for _, k in ipairs({ 1, 3 }) do opClick({}, "-1", "op_buy_" .. k) end; eq(co(2), 6, "brick and bread"); opClick({}, "-1", "op_build_village"); eq(HOME[2], true, "and the home is built"); eq(goodsOf(2, 5), 1, "its gold left over")
    -- buying the last of a good it needs two ways: the market runs out, so the rest would be imports
    HOME, OPS = { [1] = true }, {}; openOperate(2); for gi = 1, 5 do addGoods(2, gi, -goodsOf(2, gi)) end; STOCK = { 5, 5, 5, 1, 5 }; showStock(); setCounter("co:CC", 110); opClick({}, "-1", "op_buy_4"); eq(co(2), 84, "the only iron, which it needs"); opClick({}, "-1", "op_undo"); STOCK = { 1, 5, 1, 0, 5 }; showStock(); setCounter("co:CC", 112); eq(villageCost(2), 112, "iron must be imported"); opClick({}, "-1", "op_buy_5"); eq(co(2), 112, "not a cent to spare")
    STOCK = { 5, 5, 5, 1, 5 }; showStock(); setCounter("co:CC", 84); opClick({}, "-1", "op_buy_4"); eq(STOCK[4], 0, "took the last iron"); opClick({}, "-1", "op_sell_4"); eq(goodsOf(2, 4), 0, "which it may sell back, since it can buy it again"); eq(STOCK[4], 1, "back in the market"); STOCK = { 1, 5, 1, 0, 5 }; showStock()
    -- one that couldn't pay for a village anyway isn't held back
    setCounter("co:CC", 60); opClick({}, "-1", "op_buy_5"); eq(co(2), 34, "free to spend what can't help"); opClick({}, "-1", "op_undo"); STOCK = { 5, 5, 5, 5, 5 }; showStock();
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true, [2] = true }
  end
  do -- no trading once it has built, until the harvest is sold; taking the build back opens it again
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true, [2] = true }; NOW = 2; OPS = {}; openOperate(2); TRADE_FIRST = true; addGoods(2, 1, 3); addGoods(2, 2, 1); eq(ui["op_buy_5.interactable"], "true", "trading is open")
    opClick({}, "-1", "op_build_road"); local m = co(2); eq(ui["op_buy_5.interactable"], "false", "built: shown"); eq(ui["op_sell_1.interactable"], "false", "both ways"); opClick({}, "-1", "op_buy_5"); opClick({}, "-1", "op_sell_1"); eq(co(2), m, "refused"); opClick({}, "-1", "op_transfer"); TR.b, TR.n, TR.cash = 1, { 1, 0, 0, 0, 0 }, -5; assert(dealProblem(), "no deals either"); trClick({}, "-1", "tr_cancel")
    opClick({}, "-1", "op_harv_4"); opClick({}, "-1", "op_div_4"); assert(OP.sold > 0, "but its harvest may be sold"); for _ = 1, 3 do opClick({}, "-1", "op_undo") end; eq(OP.built, false, "all taken back"); opClick({}, "-1", "op_sell_1"); assert(co(2) > m, "and it may trade"); TRADE_FIRST = false
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true, [2] = true }
  end
  failCompany(2); settleTable(); eq(HOME[2], nil, "a company started again needs a new one"); HOME[1] = nil; OPS = {}; setFace(objs[DATA.companies[1].token], false); setCounter("co:TW", 20); openOperate(1); eq(mustBuildHome(1), false, "one that can't pay for a village isn't held up"); fresh(); eq(next(HOME), nil, "New Game forgets them")
  found(1, 1); toOR(); toPhase(3); for _, i in ipairs({ 4, 5 }) do giveP(i) end; openOperate(1); eff(1); assert(privateCard(4), "no free roads before a home"); eff(2); eq(HOME[1], true, "Settlers may build the home")
end
do -- fix mode: a missed purchase is put right by hand, with no checks and no money
  fresh(); found(1, 1); toOR(); local cash = co(1)
  fixClick(); local o = letgo(lift(assert(cardAt(DATA.harvesters[1], "harv"))), onC(1))
  assert(not open(), "no question asked"); eq(hs(1), "1", "it lands on the charter, though it is not the company's turn"); eq(co(1), cash, "and no money moves")
  o = letgo(lift(assert(cardAt(DATA.harvesters[1], "harv"))), onC(1)); o = letgo(lift(o), DATA.harvesters[1])
  eq(hs(1), "1", "taken back off the charter"); eq(supplyCount(1) > 0, true, "onto its pile")
  fixClick(); settleTable(); eq(hs(1), "1", "kept when fix mode ends")
end
print("harvesters ok: buying, sides, phases, rusting, limits, discards, forced purchases, failing, restarting, privates, effects, deals, fix mode")
]==]
assert(load(head .. "\n" .. body, "=test"))()
