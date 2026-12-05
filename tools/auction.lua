-- The opening auction of the privates, as 1880 does it. Included into the save after turns.lua.
--   After the last one, the turn order becomes the order of cash, least first, and the least cash has priority.
--   One private at a time, in order. The first bid on the first private is the priority holder's, on the second the
--   next player's, and so on round the table. Bidding goes round: each bid at least the price, each raise at least $5,
--   and a pass puts that player out of this private. The last one left gets it. If everyone passes before anyone has
--   bid, it gets $5 cheaper and goes round again from its opener; at $0 the opener takes it.
AUC = nil          -- { lot =, first = seat, price = {}, sold = {}, high = {s=,n=} for this lot or nil, out = { seats }, pick = 0 }: plain lists, for the save
SKIP_AUCTION = false

-- ---------------------------------------------------------------- private cards
function privateCard(i)
  for _, o in ipairs(getObjects()) do
    if o.type == "Card" and o.getName():sub(1, #DATA.privates[i].name + 1) == DATA.privates[i].name .. "," then return o end
  end
  return nil
end

-- private cards lie along the bottom of their owner's area
function privateHome(s, o)
  local seat = DATA.seats[s]
  for k = 0, 7 do
    local p = { x = seat.x - 0.5 * seat.w + 1.35 + (k % 4) * 2.5, z = seat.z - 0.5 * seat.d + 0.95 + math.floor(k / 4) * 1.75 }
    local free = true
    for _, q in ipairs(getObjects()) do
      if q ~= o and q.type == "Card" then
        local at = q.getPosition()
        if math.abs(at.x - p.x) < 1 and math.abs(at.z - p.z) < 0.8 then free = false end
      end
    end
    if free then return p end
  end
  return { x = seat.x, z = seat.z }
end

-- the seat whose area a private lies in, or nil
function privateOwner(i)
  local o = privateCard(i)
  if o == nil then return nil end
  local p = o.getPosition()
  for s, seat in ipairs(DATA.seats) do if inSeat(seat)(p) then return s end end
  return nil
end

-- Every private in a player's area pays them, until phase 5.
function payPrivates()
  if DATA.phaseNumbers[phaseNow()] >= 5 then return end
  local paid = {}
  for i, pr in ipairs(DATA.privates) do
    local s = privateOwner(i)
    if s ~= nil then
      transfer("bank", DATA.seats[s].counter, pr.pays)
      paid[#paid + 1] = holderName(DATA.seats[s].counter) .. " $" .. pr.pays .. " (" .. pr.name .. ")"
    end
  end
  if #paid > 0 then say("Privates pay: " .. table.concat(paid, ", ") .. ".", { 1, 0.95, 0.7 }) end
end

function companyById(id)
  for i, c in ipairs(DATA.companies) do if c.id == id then return i end end
  return nil
end

-- After the auction players change seats into order of cash, least first (rule 2.8.12). Here the seats stay put and
-- the turn order changes: ACTIVE, the order round the table, is sorted by cash; equal cash keeps the order they sat in,
-- counting from the first bidder on the first private.
function reseatByCash()
  local start = 1
  for i, s in ipairs(ACTIVE) do if s == AUC.first then start = i end end
  local order, pos = {}, {}
  for j = 0, #ACTIVE - 1 do order[#order + 1] = ACTIVE[(start - 1 + j) % #ACTIVE + 1] end
  for i, s in ipairs(order) do pos[s] = i end
  local cash = function(s) return counterValue(DATA.seats[s].counter) end
  table.sort(order, function(a, b) if cash(a) ~= cash(b) then return cash(a) < cash(b) end return pos[a] < pos[b] end)
  ACTIVE = order
  local names = {}
  for _, s in ipairs(ACTIVE) do names[#names + 1] = seatName(s) .. " ($" .. cash(s) .. ")" end
  broadcastToAll("New turn order, by cash, least first: " .. table.concat(names, ", ") .. ".", { 1, 0.95, 0.7 })
end

-- ---------------------------------------------------------------- running it
-- who has the first bid on private i
function opener(i)
  local s = AUC.first
  for _ = 2, i do s = afterSeat(s) end
  return s
end

local function isOut(s)
  for _, x in ipairs(AUC.out) do if x == s then return true end end
  return false
end

local function outCount() return #AUC.out end

local function nextIn(s)
  for _ = 1, #ACTIVE do
    s = afterSeat(s)
    if not isOut(s) then return s end
  end
  return s
end

function minBid(i)
  return AUC.high ~= nil and AUC.high.n + 5 or AUC.price[i]
end

function beginAuction(first)
  AUC = { lot = 1, first = first, price = {}, sold = {}, high = nil, out = {}, pick = 0 }
  for i, p in ipairs(DATA.privates) do AUC.price[i], AUC.sold[i] = p.face, false end
  UI.setAttribute("au", "active", "true")
  setTurn(first)
  refreshAuction()
end

function endAuction()
  AUC = nil
  UI.setAttribute("au", "active", "false")
  broadcastToAll("The auction is over.", { 1, 1, 1 })
  passPriority()
  beginTurns()
end

local function sellPrivate(i, s, n)
  local pr, seat = DATA.privates[i], DATA.seats[s]
  AUC.sold[i] = true
  transfer(seat.counter, "bank", n)
  broadcastToAll(playerName(seat.color) .. " gets " .. pr.name .. " for $" .. n .. ".", { 1, 0.95, 0.7 })
  local o = privateCard(i)
  if o ~= nil then
    local at = privateHome(s, o)
    o.setRotation({ 0, 180, 0 })
    o.setPosition({ at.x, DATA.cardY, at.z })
  end
  AUC.lot, AUC.out, AUC.pick, AUC.high = i + 1, {}, 0, nil
  if AUC.lot > #DATA.privates then
    reseatByCash()
    LAST_SEAT = ACTIVE[#ACTIVE] -- so the player now first in the order, the one with the least cash, takes priority
    endAuction()
  else
    setTurn(opener(AUC.lot))
  end
end

function auctionBid()
  local i, s = AUC.lot, TURN
  local n = minBid(i) + AUC.pick
  if n > counterValue(DATA.seats[s].counter) then return end
  AUC.high, AUC.pick = { s = s, n = n }, 0
  say(seatName(s) .. " bids $" .. n .. " for " .. DATA.privates[i].name .. ".")
  if outCount() == #ACTIVE - 1 then sellPrivate(i, s, n) else setTurn(nextIn(s)) end
  refreshAuction()
end

function auctionPass()
  local i, s = AUC.lot, TURN
  if not isOut(s) then AUC.out[#AUC.out + 1] = s end
  AUC.pick = 0
  say(seatName(s) .. " passes on " .. DATA.privates[i].name .. ".")
  local h = AUC.high
  if h ~= nil and outCount() == #ACTIVE - 1 then
    sellPrivate(i, h.s, h.n)
  elseif h == nil and outCount() == #ACTIVE then
    AUC.out = {}
    AUC.price[i] = AUC.price[i] - 5
    if AUC.price[i] <= 0 then
      sellPrivate(i, opener(i), 0)
    else
      broadcastToAll("Nobody bid: " .. DATA.privates[i].name .. " now costs $" .. AUC.price[i] .. ".", { 1, 1, 1 })
      setTurn(opener(i))
    end
  else
    setTurn(nextIn(s))
  end
  refreshAuction()
end

-- a question answered during the auction (none come with the privates any more)
function auctionContinue()
  if AUC ~= nil then refreshAuction() end
end

-- ---------------------------------------------------------------- the panel
function refreshAuction()
  if AUC == nil then return end
  local i = AUC.lot
  local room = counterValue(DATA.seats[TURN].counter)
  AUC.pick = math.max(0, math.min(AUC.pick, room - minBid(i)))
  AUC.pick = AUC.pick - AUC.pick % 5
  txt("au_title", seatName(TURN) .. ": bid on " .. DATA.privates[i].name .. ", or pass (out of this one)")
  for k, p in ipairs(DATA.privates) do
    txt("au_name_" .. k, p.name .. "  $" .. AUC.price[k] .. "  pays $" .. p.pays)
    local h, o = AUC.high, privateOwner(k)
    txt("au_bids_" .. k, AUC.sold[k] and (o ~= nil and ("sold to " .. shortName(DATA.seats[o].color)) or "sold")
      or k == i and (h ~= nil and (shortName(DATA.seats[h.s].color) .. " $" .. h.n) or "no bid yet")
      or ("first bid: " .. shortName(DATA.seats[opener(k)].color)))
    local now = k == i
    local n = minBid(i) + AUC.pick
    btn("au_go_" .. k, AUC.sold[k] and "-" or now and ("Bid $" .. n) or "later", now and n <= room)
    btn("au_up_" .. k, "+5", now and n + 5 <= room)
    btn("au_dn_" .. k, "-5", now and AUC.pick > 0)
  end
  btn("au_pass", "Pass", true)
  local out = {}
  for _, s in ipairs(AUC.out) do out[#out + 1] = shortName(DATA.seats[s].color) end
  local cash = {}
  for _, s in ipairs(ACTIVE) do cash[#cash + 1] = shortName(DATA.seats[s].color) .. " $" .. counterValue(DATA.seats[s].counter) end
  txt("au_cash", "Cash: " .. table.concat(cash, ", ") .. (#out > 0 and ("    Out of this one: " .. table.concat(out, ", ")) or ""))
end

function auClick(player, value, id)
  if AUC == nil then return end
  local what, n = id:match("^au_(%a+)_?(%d*)$")
  local i = tonumber(n)
  if what == "skip" then -- for trying things out: straight to the stock round, with no privates sold
    AUC = nil
    UI.setAttribute("au", "active", "false")
    broadcastToAll("The auction was skipped.", { 1, 1, 1 })
    beginTurns()
    return
  elseif what == "pass" then auctionPass()
  elseif what == "go" and i == AUC.lot then auctionBid()
  elseif what == "up" and i == AUC.lot then AUC.pick = AUC.pick + 5
  elseif what == "dn" and i == AUC.lot then AUC.pick = math.max(0, AUC.pick - 5) end
  refreshAuction()
  refreshMoney()
end
