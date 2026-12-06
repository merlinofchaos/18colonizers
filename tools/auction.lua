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
  local pr, h = DATA.privates[i], AUC.high
  local who = DATA.seats[TURN].color
  txt("au_title", "Private auction · lot " .. i .. " of " .. #DATA.privates)
  att("au_who", "text", shortName(who) .. " bids")
  local hex = SEAT_HEX[who] or "#33506e"
  att("au_who", "color", hex); att("au_who", "colors", hex .. "|" .. hex .. "|" .. hex .. "|" .. hex); att("au_who", "textColor", "#ffffff")
  -- the players: cash, who bids, who holds the high bid, who is out of this one
  for k = 1, 5 do
    local s = ACTIVE[k]
    att("au_pl_" .. k, "active", s ~= nil and "true" or "false")
    if s ~= nil then
      local out = false
      for _, x in ipairs(AUC.out) do if x == s then out = true end end
      local c = DATA.seats[s].color
      local state = s == TURN and " · bids" or h ~= nil and h.s == s and " · high" or out and " · out" or ""
      att("au_pl_" .. k, "text", shortName(c) .. " $" .. counterValue(DATA.seats[s].counter) .. state)
      local bg = s == TURN and (SEAT_HEX[c] or "#33506e") or "#1a222b"
      att("au_pl_" .. k, "color", bg); att("au_pl_" .. k, "colors", bg .. "|" .. bg .. "|" .. bg .. "|" .. bg)
      att("au_pl_" .. k, "textColor", s == TURN and "#ffffff" or out and "#6b7a88" or "#dce8f6")
    end
  end
  -- the lot on sale
  txt("au_lot_name", "P" .. (i - 1) .. " · " .. pr.name)
  txt("au_lot_price", "price $" .. AUC.price[i] .. " · pays $" .. pr.pays .. " an OR")
  txt("au_lot_text", pr.ability or pr.text or "")
  local n = minBid(i) + AUC.pick
  txt("au_lot_state", (h ~= nil and ("High bid: " .. shortName(DATA.seats[h.s].color) .. " $" .. h.n .. ". ") or "No bid yet. ")
    .. shortName(who) .. " may bid $" .. minBid(i) .. " or more, or pass and be out of this one.")
  btn("au_go", "Bid $" .. n, n <= room)
  btn("au_up", "+5", n + 5 <= room)
  btn("au_dn", "-5", AUC.pick > 0)
  btn("au_pass", "Pass", true)
  -- every private
  for k, p in ipairs(DATA.privates) do
    local o = privateOwner(k)
    local now = k == i
    txt("au_num_" .. k, "P" .. (k - 1)); txt("au_name_" .. k, p.name); txt("au_price_" .. k, "$" .. AUC.price[k]); txt("au_pays_" .. k, "pays $" .. p.pays)
    txt("au_bids_" .. k, AUC.sold[k] and (o ~= nil and ("sold to " .. shortName(DATA.seats[o].color)) or "sold")
      or now and (h ~= nil and (shortName(DATA.seats[h.s].color) .. " $" .. h.n) or "on sale now")
      or ("first bid: " .. shortName(DATA.seats[opener(k)].color)))
    local col = now and "#ffe08a" or AUC.sold[k] and "#a9e0b8" or "#8fa3b8"
    for _, id in ipairs({ "au_num_", "au_bids_" }) do att(id .. k, "color", col) end
    for _, id in ipairs({ "au_name_", "au_price_" }) do att(id .. k, "color", now and "#ffe08a" or "#dce8f6") end
  end
  txt("au_note", "Only the player whose turn it is can bid or pass. After the last private, players reseat by cash, least first.")
end

function auClick(player, value, id)
  if AUC == nil then return end
  local what = id:match("^au_(%a+)")
  if what == "skip" then -- for trying things out: straight to the stock round, with no privates sold
    AUC = nil
    UI.setAttribute("au", "active", "false")
    broadcastToAll("The auction was skipped.", { 1, 1, 1 })
    beginTurns()
    return
  end
  if not mayActFor(player, TURN) then
    broadcastToAll("It is " .. seatName(TURN) .. "'s turn to bid.", { 1, 0.8, 0.5 })
    return
  end
  if what == "pass" then auctionPass()
  elseif what == "go" then auctionBid()
  elseif what == "up" then AUC.pick = AUC.pick + 5
  elseif what == "dn" then AUC.pick = math.max(0, AUC.pick - 5) end
  refreshAuction()
  refreshMoney()
end
