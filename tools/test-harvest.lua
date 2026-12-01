-- Offline test of harvesters, phases, forced purchases, failing and privates: lua tools/test-harvest.lua
-- It runs on the simulated table of test-stock.lua, whose beginning it borrows.
local head = assert(io.open("tools/test-stock.lua")):read("a")
head = head:sub(1, head:find("-- New Game: everything comes back, once", 1, true) - 1)
local body = [==[
turnProblem = REAL_TURN_PROBLEM
local function bar() return ui["tb_text"] or "" end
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
local function supply() local r = {}; for i in ipairs(DATA.harvesters) do r[i] = supplyCount(i) end return table.concat(r, ",") end
local function found(ci, s, par) setCounter("pl:" .. DATA.seats[s].color, 3000); drag(DATA.companies[ci].ipo, seatPoint(s)); choose(par or 5); for _ = 1, 4 do buy(ci, s) end end
local function toOR() endRound(); settleTable() end
local function pay() opClick({}, "-1", "op_pay"); settleTable() end
local function drain(i) for _, o in ipairs(getObjects()) do if isHarvester(o) and math.abs(o.pos.x - DATA.harvesters[i].x) < 1 and math.abs(o.pos.z - DATA.harvesters[i].z) < 0.8 then objs[o.guid] = nil end end end
local function fresh(n) newGame(firstSeats(n or 3)); settleTable(); givePriority(1); settleTable(); beginTurns(); said = {}; for _, g in ipairs(DATA.goods) do place(g.marker, g.steps[3]) end; STOCK = { 5, 5, 5, 5, 5 }; showStock() end -- goods at $20 each with 5 in stock, so the sums here are simple
local function phase() return DATA.phaseNumbers[phaseNow()] end

-- buying: only in operating rounds, by floated companies, in order, for cash
fresh(); eq(supply(), "6,4,3,2,3,2,12", "supply"); found(1, 1); found(2, 2, 7); noneLocked()
tryBuy(1, 1); sentBack("bought in operating rounds"); eq(supply(), "6,4,3,2,3,2,12", "back on its pile")
toOR(); eq(NOW, 2, "Cinder Cape at $100 operates first"); tryBuy(1, 3); sentBack("hasn't floated")
tryBuy(2, 2); sentBack("bought in order: the 1 comes first"); eq(supply(), "6,4,3,2,3,2,12", "all back")
tryBuy(1, 2); assert(open(), "asked"); assert(ui["sd_title"]:find("$80", 1, true), ui["sd_title"]); cancel(); eq(hs(2), "", "cancelled"); eq(co(2), 1000, "free"); eq(supply(), "6,4,3,2,3,2,12", "back"); noneLocked()
buyH(1, 2); eq(hs(2), "1", "has it"); eq(co(2), 920, "paid"); eq(supply(), "5,4,3,2,3,2,12", "taken"); eq(phase(), 1, "still phase 1"); everything(); noneLocked()
-- only on its own turn, after its dividend; the turn can't end without a harvester
tryBuy(1, 1, true); sentBack("on its own turn: it is Cinder Cape Company's"); setFace(objs[DATA.companies[2].token], false); tryBuy(1, 2, true); sentBack("after paying its dividend"); openOperate(2); pay(); tryBuy(1, 2, true); assert(open(), "now it may"); cancel()
pay(); endTurnNow(); eq(NOW, 1, "next"); pay(); said = {}; endTurnNow(); eq(NOW, 1, "not without a harvester"); sentBack("must buy a harvester: drag the 1 ($80)")
buyH(1, 1); buyH(1, 1); buyH(1, 1); buyH(1, 1); eq(hs(1), "1,1,1,1", "four"); tryBuy(1, 1); sentBack("at its limit of 4"); eq(supply(), "1,4,3,2,3,2,12", "back")
-- too many goods also holds the turn up, by the limit in force when it ends
addGoods(1, 2, 4); said = {}; endTurnNow(); eq(NOW, 1, "over its storage"); sentBack("may keep 3 goods and has 4: give up 1"); openOperate(1); opClick({}, "-1", "op_sell_2"); settleTable(); eq(goodsOf(1, 2), 3, "gave one up"); eq(turnProblem(1), nil, "now it may end"); addGoods(1, 2, 2); assert(turnProblem(1), "five is too many in yellow"); objs[DATA.phaseMarker].pos.z = DATA.phaseSpots[2].z; eq(turnProblem(1), nil, "but not if its purchase began green"); objs[DATA.phaseMarker].pos.z = DATA.phaseSpots[1].z
addGoods(1, 2, -5); addGoods(2, 3, 9); eq(turnProblem(1), nil, "another company's goods don't matter on this turn"); addGoods(2, 3, -9)
-- they lie apart on the charter, small, and travel with it
local function cardsOn(ci) local r = {}; for _, o in ipairs(getObjects()) do if o.type == "Card" and o.hasTag("harv") and onCharter(DATA.companies[ci], o.pos) then r[#r + 1] = o end end return r end
local on = cardsOn(1); eq(#on, 4, "four cards"); for a = 1, 4 do eq(on[a].getScale().x, DATA.smallCard, "small"); for b = a + 1, 4 do assert(math.abs(on[a].pos.x - on[b].pos.x) > 1.2 or math.abs(on[a].pos.z - on[b].pos.z) > 0.79, "harvesters overlap") end end
teleportCharter(1, { x = 0, z = -20 }); eq(hs(1), "1,1,1,1", "they go where the charter goes"); teleportCharter(1, charterSlot(1))
endTurnNow(); eq(roundIndex(), 1, "stock round")

-- two-sided: the side chosen; the first 2 starts phase 2
toOR(); eq(NOW, 2, "Cinder Cape"); drain(1); local oldco = co(2); tryBuy(2, 2); assert(ui["sd_body"]:find("starts phase 2"), ui["sd_body"]); eq(ui["sd_opt_1.text"], "2", "one side"); eq(ui["sd_opt_2.text"], "1+1", "the other"); said = {}; choose(2)
eq(co(2), oldco - 150, "paid"); eq(phase(), 2, "phase 2"); assert(heard("Phase 2 begins: limit 4, 2 ORs"), "announced"); local two; for _, o in ipairs(cardsOn(2)) do if o.name:find("^2:") then two = o end end; eq(two.rot.z, 180, "1+1 side up"); eq(SET_ORS, 1, "this set still has one OR")
buyH(2, 2, 1); local up = 0; for _, o in ipairs(cardsOn(2)) do if o.name:find("^2:") and o.rot.z == 0 then up = up + 1 end end; eq(up, 1, "2 side up"); eq(hs(2), "1,2,2", "holdings")
letgo(lift(two), { x = onC(2).x, z = onC(2).z }); eq(hs(2), "1,2,2", "moved about on its charter"); eq(two.rot.z, 180, "side kept"); noneLocked()
letgo(lift(two), onC(1)); sentBack("with the Deal button"); letgo(lift(two), { x = 0, z = 3 }); sentBack("only be discarded when"); eq(hs(2), "1,2,2", "still there"); eq(two.rot.z, 180, "side kept")
-- rusting: the first 3 takes every 1, everywhere
setCounter("co:TW", 3000); setCounter("co:CC", 3000); drain(2); said = {}; buyH(3, 2); eq(phase(), 3, "phase 3"); eq(hs(2), "2,2,3", "Cinder Cape lost its 1"); eq(hs(1), "", "Tidewater lost all four"); assert(heard("1s rust (TW, TW, TW, TW, CC)"), said[#said - 1] or ""); eq(co(1), 3000, "no refund"); noneLocked()
-- the limit falls in phase 4, 2s rust, and the buyer may be left over it
buyH(3, 2); eq(hs(2), "2,2,3,3", "four"); pay(); endTurnNow(); eq(NOW, 1, "Tidewater"); buyH(3, 1); pay(); eq(supplyCount(3), 0, "3s sold out")
endTurnNow(); toOR(); said = {}; eq(NOW, 2, "Cinder Cape"); tryBuy(4, 2); sentBack("at its limit of 4"); eq(phase(), 3, "unchanged")
NOW = 1; buyH(4, 1, 2); eq(phase(), 4, "phase 4"); eq(hs(2), "3,3", "2s rusted"); eq(hs(1), "3,4", "Tidewater"); eq(#overLimit(), 0, "nobody over"); NOW = 2
-- 5: limit 2, privates close, 3s stay (they rust at 6)
local pr = {}; for i in ipairs(DATA.privates) do pr[i] = privateCard(i); end; letgo(lift(pr[1]), { x = 0, z = 3 })
for i, o in ipairs(pr) do o.pos = { x = DATA.seats[3].x - 3 + i, y = 1, z = DATA.seats[3].z - 8 } end
buyH(4, 2, 1); eq(hs(2), "3,3,4", "Cinder Cape at the limit of 3"); tryBuy(5, 1); assert(open(), "asked"); assert(ui["sd_body"]:find("privates close"), ui["sd_body"]); said = {}; choose(1)
eq(phase(), 5, "phase 5"); eq(hs(1), "3,4,5", "3s don't rust yet"); for i in ipairs(DATA.privates) do eq(privateCard(i), nil, "private " .. i .. " closed") end
eq(#overLimit(), 2, "both over the limit of 2"); assert(heard("Cinder Cape Company has 3 harvesters and the limit is 2"), "told"); tryBuy(5, 2); sentBack("at its limit of 2")
pay(); said = {}; endTurnNow(); eq(NOW, 2, "can't end the turn"); sentBack("over its harvester limit"); local three; for _, o in ipairs(cardsOn(2)) do if o.name:find("^3:") then three = o end end
letgo(lift(three), { x = 0, z = 3 }); assert(open(), "asked to discard"); cancel(); eq(hs(2), "3,3,4", "cancelled"); letgo(lift(three), { x = 0, z = 3 }); choose(1); eq(hs(2), "3,4", "discarded"); noneLocked()
letgo(lift(cardsOn(2)[1]), { x = 0, z = 3 }); sentBack("only be discarded when"); setFace(objs[DATA.companies[1].token], false); endTurnNow(); eq(NOW, 2, "Tidewater must discard too, and at once"); sentBack("Tidewater Company is over its harvester limit"); for _, o in ipairs(cardsOn(1)) do if o.name:find("^3:") then letgo(lift(o), { x = 0, z = 3 }); choose(1) break end end; eq(#overLimit(), 0, "both have"); endTurnNow(); eq(NOW, 1, "now it can end")
-- 6 rusts the 3s; 8 the 4s; permanents stay
for _, o in ipairs(cardsOn(1)) do if o.name:find("^3:") then letgo(lift(o), { x = 0, z = 3 }); choose(1) end end; eq(hs(1), "4,5", "Tidewater down to two")
drain(5); local f; for _, o in ipairs(cardsOn(1)) do if o.name:find("^4:") then f = o end end; objs[f.guid] = nil; buyH(6, 1, 1); eq(phase(), 6, "phase 6"); eq(hs(1), "5,6", "Tidewater"); eq(hs(2), "4", "3s rusted at 6")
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
setCounter("co:TW", 25); setCounter("pl:Red", 40); tryBuy(1, 1); assert(ui["sd_body"]:find("nothing left that can be sold"), ui["sd_body"]); eq(ui["sd_opt_1.text"], "It fails", "offered"); local bank = bankValue(); said = {}; choose(1)
eq(cash(1), 40, "the president keeps the cash"); eq(co(1), 0, "treasury to the bank"); eq(bankValue(), bank + 25, "to the bank"); assert(heard("is bankrupt"), "announced"); eq(FLOATED[1], nil, "unfloated"); eq(PAR[1], nil, "no par"); eq(stackOf(DATA.companies[1].token), nil, "off the market"); eq(where(1, "ipo"), 10, "all ten shares back in the IPO"); eq(sh(1, 1), 0, "worthless and gone"); everything(); noneLocked()
local onch = 0; for _, o in ipairs(getObjectsWithTag("marker")) do if o.name:find("^Tidewater") then onch = onch + (onCharter(DATA.companies[1], o.pos) and 1 or 0) end end; eq(onch, 4, "all four markers back on its charter"); assert(objs[DATA.companies[1].charter].pos.z > 27, "back on the shelf"); assert(onCharter(DATA.companies[1], objs[DATA.companies[1].token].pos) and onCharter(DATA.companies[1], objs[DATA.companies[1].parToken].pos), "tokens too"); eq(OP, nil, "panel closed"); eq(NOW, nil, "no longer operating"); eq(supplyCount(1), 3, "the unbought harvester is back")
endTurnNow(); while roundIndex() ~= 1 do if NOW then pay(); if hs(NOW) == "" then setCounter("co:" .. DATA.companies[NOW].id, 500); buyH(1, NOW) end end; endTurnNow() end
found(1, 3, 3); eq(FLOATED[1], true, "started again by someone else"); eq(PAR[1], 70, "at a new par"); eq(presidentOf(DATA.companies[1]), "Green", "Green presides"); eq(co(1), 700, "with a new treasury"); everything()
-- walking into the bankrupt zone fails a company as well
toOR(); local at; for i, x in ipairs(DATA.cells) do if x.row == 5 and x.col == 0 then at = i end end; removeFromStack(DATA.companies[1].token); STACKS[tostring(at)] = { DATA.companies[1].token }; openOperate(1); NOW = 1; assert(ui["op_div"]:find("BANKRUPT"), ui["op_div"]); pay(); eq(FLOATED[1], nil, "failed"); eq(where(1, "ipo"), 10, "shares back"); everything(); endTurnNow(); assert(NOW ~= 1, "the round goes on")

-- privates and companies
fresh(); found(1, 1); found(2, 2, 7); for i in ipairs(DATA.privates) do local o = privateCard(i); local p = privateHome(1, o); o.pos = { x = p.x, y = 1, z = p.z } end
local function sellP(i, ci) said = {}; letgo(lift(privateCard(i)), onC(ci)) end
toOR(); sellP(2, 1); sentBack("from phase 2"); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[2].x, y = 1, z = DATA.phaseSpots[2].z }
sellP(6, 1); sentBack("can't be sold to a company"); sellP(2, 3); sentBack("hasn't floated"); letgo(lift(privateCard(2)), { x = DATA.seats[2].x, z = DATA.seats[2].z - 9 }); sentBack("sold by a player to a company")
setCounter("co:TW", 67); sellP(2, 1); local shown = {}; for k = 1, 7 do if ui["sd_opt_" .. k .. ".active"] == "true" then shown[#shown + 1] = ui["sd_opt_" .. k .. ".text"] end end; eq(table.concat(shown, " "), "$67 $60 $50 $40 $20", "half to twice face, as far as the money goes"); local before = cash(1); choose(1); eq(co(1), 0, "paid"); eq(cash(1), before + 67, "to its owner"); assert(onCharter(DATA.companies[1], privateCard(2).pos), "on the charter"); eq(privateCard(2).getScale().x, DATA.tinyCard, "small"); everything(); noneLocked()
setCounter("co:TW", 10); sellP(3, 1); sentBack("costs at least $35"); setCounter("co:TW", 180); sellP(3, 1); eq(ui["sd_opt_1.text"], "$140", "never above twice face"); cancel(); setCounter("co:TW", 900); sellP(3, 1); choose(1); eq(co(1), 760, "twice face is the most"); sellP(4, 1); choose(1); eq(co(1), 540, "Builder"); letgo(lift(privateCard(2)), { x = DATA.seats[1].x, z = DATA.seats[1].z - 9 }); sentBack("only be sold by a player"); assert(onCharter(DATA.companies[1], privateCard(2).pos), "stays"); eq(#ownedPrivates(1), 3, "three")
openOperate(1); eq(ui["op_eff_1.text"], "Importer: take 2 goods", "offered"); eq(ui["op_eff_3.active"], "true", "all three"); opClick({}, "-1", "op_eff_1"); settleTable(); eq(privateCard(2), nil, "closed"); eq(ui["op_harv_5.text"], "Take 1", "take goods"); opClick({}, "-1", "op_harv_5"); opClick({}, "-1", "op_harv_1"); settleTable(); eq(goodsOf(1, 5) .. goodsOf(1, 1), "11", "one iron, one brick"); eq(ui["op_harv_5.text"], "Harvest +1", "only two"); eq(ui["op_div_5.interactable"], "false", "not harvested, so not for the dividend")
eq(ui["op_eff_1.text"], "Roads: 2 roads free", "next"); opClick({}, "-1", "op_eff_1"); settleTable(); eq(privateCard(3), nil, "closed"); OP.built = false; opClick({}, "-1", "op_eff_1"); settleTable(); eq(privateCard(4), nil, "closed"); eq(ui["op_eff_1.active"], "false", "none left"); openOperate(2); eq(#ownedPrivates(2), 0, "another company has none")
-- private 6 closes when Cinder Cape first buys a harvester, and nobody else's purchase does it
setCounter("co:TW", 500); setCounter("co:CC", 500); NOW = 1; buyH(1, 1); assert(privateCard(6), "Tidewater's purchase doesn't close it"); NOW = 2; buyH(1, 2); eq(privateCard(6), nil, "Cinder Cape's does"); assert(privateCard(5), "the others stay")
-- deals move harvesters to their places, with their side; a reload lets go; New Game restores everything
drain(1); buyH(2, 2, 2); NOW = 1; setFace(objs[DATA.companies[1].token], true); OPS = {}; openOperate(1); opClick({}, "-1", "op_transfer"); trPick({}, "-1", "tr_pick_1"); trClick({}, "-1", "tr_step_h2_m1"); trClick({}, "-1", "tr_step_c_p1"); do local real = overLimit; overLimit = function() return { { c = 2, n = 5 } } end; assert((dealProblem() or ""):find("must discard down"), "discards come first"); overLimit = real end; trClick({}, "-1", "tr_confirm"); settleTable(); eq(OPS[1].bought, true, "a harvester from another company counts as bought"); eq(OPS[2] ~= nil and OPS[2].bought or false, false, "for the buyer only"); eq(hs(1) .. "/" .. hs(2), "1,2/1", "dealt"); for _, o in ipairs(cardsOn(1)) do if o.name:find("^2:") then eq(o.rot.z, 180, "side kept") end end; noneLocked()
tryBuy(2, 1); local o = objs[PEND.o]; assert(o.locked, "held"); JSON.decode = function() return { money = MONEY, stacks = STACKS, rank = RANK, nextRank = NEXT_RANK, goods = {}, stock = STOCK, par = {}, floated = {}, players = 3 } end; PEND = nil; onLoad("x"); settleTable(); assert(not o.locked, "released on load"); JSON.decode = decode
fresh(4); eq(supply(), "6,4,3,2,3,2,12", "New Game restores the supply"); eq(phase(), 1, "phase 1"); for i in ipairs(DATA.privates) do local q = privateCard(i); assert(q, "private " .. i); eq(q.getScale().x, DATA.fullCard, "full size") end; for i = 1, 8 do eq(hs(i), "", "no harvesters") end; everything(); noneLocked()
-- a company that neither builds, harvests nor buys a harvester goes bankrupt, after being warned
IDLE_FAILS = true
do
  fresh(); found(1, 1); found(2, 2, 7); toOR(); eq(NOW, 2, "Cinder Cape first"); openOperate(2); assert(ui["op_div"]:find("unless it buys a harvester, it will go BANKRUPT"), ui["op_div"]); opClick({}, "-1", "op_pay"); settleTable(); eq(OP.paid, false, "the first press warns"); sentBack("neither built nor harvested"); opClick({}, "-1", "op_pay"); settleTable(); eq(OP.paid, true, "the second means it"); eq(idle(2), true, "idle so far"); buyH(1, 2); eq(idle(2), false, "buying a harvester is enough"); OPS[2].bought = nil -- as if it had owned this one already
  endTurnNow(); assert(open() and NOW == 2, "asked"); assert(ui["sd_title"]:find("neither built, harvested nor bought a harvester"), ui["sd_title"]); cancel(); eq(NOW, 2, "cancelled"); eq(FLOATED[2], true, "nothing yet"); local at = objs[DATA.companies[2].token].pos; assert(math.abs(at.x - DATA.cells[tonumber((stackOf(DATA.companies[2].token)))].x) < 0.01, "its token wasn't moved")
  endTurnNow(); choose(1); eq(FLOATED[2], nil, "failed"); eq(where(2, "ipo"), 10, "shares back"); eq(hs(2), "", "harvester gone"); eq(NOW, 1, "and the round goes on"); everything(); noneLocked()
  -- building is enough
  openOperate(1); opClick({}, "-1", "op_buy_1"); opClick({}, "-1", "op_buy_2"); opClick({}, "-1", "op_build_road"); assert(not ui["op_div"]:find("BANKRUPT"), "no warning"); pay(); buyH(1, 1); endTurnNow(); assert(not open(), "not asked"); eq(FLOATED[1], true, "lives"); eq(roundIndex(), 1, "the round is over")
  -- harvesting is enough; a build taken back isn't; last round's doesn't count
  toOR(); eq(NOW, 1, "Tidewater"); eq(idle(1), true, "a new round starts from nothing"); openOperate(1); opClick({}, "-1", "op_harv_1"); eq(idle(1), false, "harvested"); opClick({}, "-1", "op_undo"); eq(idle(1), true, "taken back"); opClick({}, "-1", "op_slot_village"); eq(idle(1), false, "a slot is a build"); opClick({}, "-1", "op_undo"); eq(idle(1), true, "taken back too"); opClick({}, "-1", "op_harv_1"); pay(); endTurnNow(); assert(not open(), "fine"); eq(FLOATED[1], true, "lives")
  do -- a save in the middle of it, with the panel closed, remembers what was done
    toOR(); eq(NOW, 1, "Tidewater"); openOperate(1); opClick({}, "-1", "op_harv_1"); opClick({}, "-1", "op_harv_1"); opClick({}, "-1", "op_close"); local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); eq(kept.op, nil, "panel closed"); eq(#kept.ops, 1, "but its turn is saved")
    JSON.decode = function() return { money = kept.money, par = { ["1"] = 80 }, floated = { ["1"] = true }, players = 3, stock = kept.stock, goods = { ["1"] = kept.goods[1] }, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = kept.turn, now = kept.now, ops = kept.ops } end
    OPS, OP = {}, nil; onLoad("x"); settleTable(); JSON.encode, JSON.decode = oE, oD; eq(idle(1), false, "it harvested"); openOperate(1); eq(OP.got[1], 2, "two brick"); eq(ui["op_buy_1.interactable"], "false", "and its trading is over"); OPS[1] = nil; eq(idle(1), false, "nor is a company failed for want of a record"); pay(); endTurnNow()
  end
  -- the Roads and Builder privates are builds, one a turn; the Importer isn't
  toOR(); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[2].x, y = 1, z = DATA.phaseSpots[2].z }; for _, i in ipairs({ 2, 3, 4 }) do placePrivate(1, privateCard(i)) end; OPS = {}; openOperate(1); opClick({}, "-1", "op_eff_1"); settleTable(); eq(idle(1), true, "the Importer builds nothing"); opClick({}, "-1", "op_eff_1"); settleTable(); eq(privateCard(3), nil, "Roads used"); eq(idle(1), false, "and is a build"); opClick({}, "-1", "op_eff_1"); settleTable(); assert(privateCard(4), "the Builder must wait for another turn"); eq(ui["op_eff_1.interactable"], "false", "and shows it")
end
-- a new company builds its home before anything else
HOME_RULE = true
do
  fresh(); found(1, 1); found(2, 2, 7); toOR(); eq(NOW, 2, "Cinder Cape"); openOperate(2); assert(ui["op_turn"]:find("must build its home: a village ($78", 1, true), ui["op_turn"])
  opClick({}, "-1", "op_pay"); eq(OP.paid, false, "it can't just pay nothing"); sentBack("must build its home first"); opClick({}, "-1", "op_harv_1"); eq(goodsOf(2, 1), 0, "nor harvest"); opClick({}, "-1", "op_buy_1"); opClick({}, "-1", "op_buy_2"); eq(ui["op_need_road"], "its home comes first", "nor lay a road"); eq(ui["op_build_road.interactable"], "false", "shown"); opClick({}, "-1", "op_build_road"); eq(goodsOf(2, 1), 1, "refused"); eq(HOME[2], nil, "still none")
  for _, k in ipairs({ 3, 4, 5 }) do opClick({}, "-1", "op_buy_" .. k) end; opClick({}, "-1", "op_build_village"); eq(HOME[2], true, "a village is a home"); opClick({}, "-1", "op_undo"); eq(HOME[2], nil, "taken back"); opClick({}, "-1", "op_slot_village"); eq(HOME[2], true, "so is an open slot"); opClick({}, "-1", "op_undo"); eq(HOME[2], nil, "taken back"); opClick({}, "-1", "op_build_village"); pay(); eq(OP.paid, true, "and now it may go on"); buyH(1, 2); eq(idle(2), false, "the home is a build"); endTurnNow(); eq(FLOATED[2], true, "so it isn't idle")
  eq(NOW, 1, "Tidewater"); eq(needsHome(1), true, "has none of its own"); openOperate(1); opClick({}, "-1", "op_slot_village"); pay(); buyH(1, 1); endTurnNow()
  toOR(); eq(NOW, 2, "Cinder Cape again"); openOperate(2); eq(goodsOf(2, 1), 1, "its brick"); opClick({}, "-1", "op_build_road"); eq(goodsOf(2, 1), 0, "now it may lay roads"); opClick({}, "-1", "op_undo"); eq(HOME[2], true, "taking back a road leaves the home")
  local kept; local oE, oD = JSON.encode, JSON.decode; JSON.encode = function(x) kept = x; return "x" end; onSave(); local function reload(home) JSON.decode = function() return { money = kept.money, par = {}, floated = { ["1"] = true, ["2"] = true }, players = 3, stock = kept.stock, goods = {}, stacks = kept.stacks, rank = kept.rank, nextRank = kept.nextRank, active = kept.active, turn = kept.turn, now = kept.now, home = home } end; HOME = {}; onLoad("x"); settleTable() end
  table.sort(kept.home); eq(table.concat(kept.home, ","), "1,2", "saved"); reload({ 2 }); eq(HOME[2], true, "loaded"); eq(HOME[1], nil, "exactly"); reload(nil); eq(HOME[1], true, "an older save: companies that had floated have homes"); JSON.encode, JSON.decode = oE, oD
  do -- a company without a home is nobody to deal with, and may not spend its home's money on anything else
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true }; NOW = 1; OPS = {}; openOperate(1); opClick({}, "-1", "op_transfer"); eq(#dealPartners(), 0, "Cinder Cape can't be dealt with"); assert(dealProblem():find("built its home"), dealProblem()); HOME[2] = true; eq(#dealPartners(), 1, "until it has one"); trClick({}, "-1", "tr_cancel")
    HOME = { [1] = true }; opClick({}, "-1", "op_harv_1"); opClick({}, "-1", "op_transfer"); eq(#dealPartners(), 0, "nor sold the harvest"); trClick({}, "-1", "tr_cancel"); setFace(objs[DATA.companies[1].token], true); OPS = {}; openOperate(1); opClick({}, "-1", "op_transfer"); eq(#dealPartners(), 0, "nor bought from"); trClick({}, "-1", "tr_cancel"); setFace(objs[DATA.companies[1].token], false)
    NOW = 2; OPS = {}; openOperate(2); -- on its own turn it may deal, if it can still build its home afterwards
    eq(ui["op_transfer.interactable"], "true", "on its own turn it may deal"); local function deal(n, cash) opClick({}, "-1", "op_transfer"); TR.b, TR.n, TR.cash = 1, n, cash; local p = dealProblem(); return p end
    addGoods(1, 5, 2); addGoods(1, 1, 1); setCounter("co:CC", 110)
    local p = deal({ 0, 0, 0, 0, -1 }, 59); assert(p and p:find("couldn't pay for its home"), p); trClick({}, "-1", "tr_confirm"); eq(co(2), 110, "iron for $59 leaves 51, and the rest costs 52"); trClick({}, "-1", "tr_cancel")
    eq(deal({ 0, 0, 0, 0, -1 }, 58), nil, "for $58 it leaves 52, just enough"); trClick({}, "-1", "tr_cancel")
    eq(deal({ -1, 0, 0, 0, 0 }, 32), nil, "a brick for $32 leaves 78"); trClick({}, "-1", "tr_cancel"); p = deal({ -1, 0, 0, 0, 0 }, 33); assert(p and p:find("its home"), p); trClick({}, "-1", "tr_cancel")
    p = deal({ 0, 0, 0, 0, -2 }, 59); assert(p and p:find("its home"), "a second iron is no help"); trClick({}, "-1", "tr_cancel")
    setCounter("co:CC", 84); addGoods(2, 5, 1); p = deal({ 0, 0, 0, 0, 1 }, 10); eq(p and p:find("its home") ~= nil, false, "it may sell one, if it can pay for another"); trClick({}, "-1", "tr_cancel"); setCounter("co:CC", 60); p = deal({ 0, 0, 0, 0, 1 }, -10); assert(p and p:find("its home"), "but not if it can't"); trClick({}, "-1", "tr_cancel"); addGoods(2, 5, -1)
    STOCK[5] = 0; showStock(); setCounter("co:CC", 112); eq(deal({ 0, 0, 0, 0, -1 }, 60), nil, "with none in the market, a hoarder can ask up to what an import costs"); trClick({}, "-1", "tr_confirm"); settleTable(); eq(co(2), 52, "paid"); eq(goodsOf(2, 5), 1, "its iron"); if TR ~= nil then trClick({}, "-1", "tr_cancel") end
    addGoods(2, 5, -1); addGoods(1, 5, -1); addGoods(1, 1, -1); setCounter("co:TW", co(1) - 60); STOCK[5] = 5; showStock(); OPS = {}; openOperate(2)
    setCounter("co:CC", 110); refreshPanels(); eq(ui["op_buy_1.interactable"], "true", "brick at 26 still leaves 84 for a village at 78"); opClick({}, "-1", "op_buy_1"); eq(co(2), 84, "bought"); eq(ui["op_buy_2.interactable"], "false", "lumber would leave 58"); said = {}; opClick({}, "-1", "op_buy_2"); eq(co(2), 84, "refused"); sentBack("couldn't pay for its home")
    opClick({}, "-1", "op_buy_5"); eq(co(2), 58, "iron is for the home, so it may be bought"); opClick({}, "-1", "op_buy_5"); eq(co(2), 58, "but a second iron isn't"); eq(goodsOf(2, 5), 1, "refused"); opClick({}, "-1", "op_sell_5"); eq(goodsOf(2, 5), 0, "selling it back for 20 leaves 78, which is just enough"); opClick({}, "-1", "op_undo"); setCounter("co:CC", 57); opClick({}, "-1", "op_sell_5"); eq(goodsOf(2, 5), 1, "but not if it leaves 77"); eq(ui["op_sell_5.interactable"], "false", "shown"); setCounter("co:CC", 58)
    for _, k in ipairs({ 3, 4 }) do opClick({}, "-1", "op_buy_" .. k) end; eq(co(2), 6, "meat and bread"); opClick({}, "-1", "op_build_village"); eq(HOME[2], true, "and the home is built"); eq(goodsOf(2, 1), 1, "its brick left over")
    -- buying the last of a good it needs two ways: the market runs out, so the rest would be imports
    HOME, OPS = { [1] = true }, {}; openOperate(2); for gi = 1, 5 do addGoods(2, gi, -goodsOf(2, gi)) end; STOCK = { 5, 5, 5, 5, 1 }; showStock(); setCounter("co:CC", 110); opClick({}, "-1", "op_buy_5"); eq(co(2), 84, "the only iron, which it needs"); opClick({}, "-1", "op_undo"); STOCK = { 5, 5, 1, 1, 0 }; showStock(); setCounter("co:CC", 112); eq(villageCost(2), 112, "iron must be imported"); opClick({}, "-1", "op_buy_1"); eq(co(2), 112, "not a cent to spare")
    STOCK = { 5, 5, 5, 5, 1 }; showStock(); setCounter("co:CC", 84); opClick({}, "-1", "op_buy_5"); eq(STOCK[5], 0, "took the last iron"); opClick({}, "-1", "op_sell_5"); eq(goodsOf(2, 5), 0, "which it may sell back, since it can buy it again"); eq(STOCK[5], 1, "back in the market"); STOCK = { 5, 5, 1, 1, 0 }; showStock()
    -- one that couldn't pay for a village anyway isn't held back, and private sales leave the home's money alone
    setCounter("co:CC", 60); opClick({}, "-1", "op_buy_1"); eq(co(2), 34, "free to spend what can't help"); opClick({}, "-1", "op_undo"); STOCK = { 5, 5, 5, 5, 5 }; showStock(); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[2].x, y = 1, z = DATA.phaseSpots[2].z }; local q = privateCard(2); q.pos = { x = DATA.seats[1].x, y = 1, z = DATA.seats[1].z - 9 }; setCounter("co:CC", 128); said = {}; letgo(lift(q), onC(2)); eq(ui["sd_opt_1.text"], "$50", "50 of its 128 to spare"); cancel(); setCounter("co:CC", 90); letgo(lift(q), onC(2)); sentBack("has $12 to spare"); HOME[2] = true; letgo(lift(q), onC(2)); eq(ui["sd_opt_1.text"], "$80", "with a home it may spend it all"); cancel(); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[1].x, y = 1, z = DATA.phaseSpots[1].z }
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true, [2] = true }
  end
  do -- no trading once it has built, until the harvest is sold; taking the build back opens it again
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true, [2] = true }; NOW = 2; OPS = {}; openOperate(2); TRADE_FIRST = true; addGoods(2, 1, 3); addGoods(2, 2, 1); eq(ui["op_buy_5.interactable"], "true", "trading is open")
    opClick({}, "-1", "op_build_road"); local m = co(2); eq(ui["op_buy_5.interactable"], "false", "built: shown"); eq(ui["op_sell_1.interactable"], "false", "both ways"); opClick({}, "-1", "op_buy_5"); opClick({}, "-1", "op_sell_1"); eq(co(2), m, "refused"); opClick({}, "-1", "op_transfer"); TR.b, TR.n, TR.cash = 1, { 1, 0, 0, 0, 0 }, -5; assert(dealProblem(), "no deals either"); trClick({}, "-1", "tr_cancel")
    opClick({}, "-1", "op_harv_4"); opClick({}, "-1", "op_div_4"); assert(OP.sold > 0, "but its harvest may be sold"); for _ = 1, 3 do opClick({}, "-1", "op_undo") end; eq(OP.built, false, "all taken back"); opClick({}, "-1", "op_sell_1"); assert(co(2) > m, "and it may trade"); TRADE_FIRST = false
    fresh(); found(1, 1); found(2, 2, 7); toOR(); HOME = { [1] = true, [2] = true }
  end
  failCompany(2); settleTable(); eq(HOME[2], nil, "a company started again needs a new one"); HOME[1] = nil; OPS = {}; setFace(objs[DATA.companies[1].token], false); setCounter("co:TW", 20); openOperate(1); eq(mustBuildHome(1), false, "one that can't pay for a village isn't held up"); fresh(); eq(next(HOME), nil, "New Game forgets them")
  found(1, 1); toOR(); objs[DATA.phaseMarker].pos = { x = DATA.phaseSpots[2].x, y = 1, z = DATA.phaseSpots[2].z }; for _, i in ipairs({ 3, 4 }) do placePrivate(1, privateCard(i)) end; openOperate(1); opClick({}, "-1", "op_eff_1"); settleTable(); assert(privateCard(3), "no free roads before a home"); opClick({}, "-1", "op_eff_2"); settleTable(); eq(HOME[1], true, "a home may be an upgrade, with the Builder too")
end
print("harvesters ok: buying, sides, phases, rusting, limits, discards, forced purchases, failing, restarting, privates, effects, deals")
]==]
assert(load(head .. "\n" .. body, "=test"))()
