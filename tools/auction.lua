-- The opening auction of the private companies, as 1830 does it. Included into the save after turns.lua.
--   In turn: buy the cheapest at its price, or bid on a later one (at least $5 over its price or the highest bid;
--   the money is committed), or pass. When the cheapest is bought, the next goes to its only bidder, or is fought
--   over by its bidders, the lowest always acting next. If everyone passes, the first private gets $5 cheaper, and
--   once it has been sold, privates pay instead.
AUC = nil          -- { price = {}, sold = {}, bids = { { {s=,n=}, ... }, ... }, passes =, war = private or nil, pick = {} }
SKIP_AUCTION = false

local function cheapest()
  for i in ipairs(DATA.privates) do if not AUC.sold[i] then return i end end
  return nil
end

local function bidOf(i, s)
  for _, b in ipairs(AUC.bids[i]) do if b.s == s then return b.n end end
  return 0
end

local function highBid(i)
  local best = nil
  for _, b in ipairs(AUC.bids[i]) do if best == nil or b.n > best then best = b.n end end
  return best
end

-- what a player can still spend on private i: cash less what is committed to the others
function spendable(s, i)
  local n = counterValue(DATA.seats[s].counter)
  for k in ipairs(DATA.privates) do if k ~= i then n = n - bidOf(k, s) end end
  return n
end

function minBid(i)
  return (highBid(i) or AUC.price[i]) + 5
end

-- ---------------------------------------------------------------- private cards
local function privateCard(i)
  for _, o in ipairs(getObjects()) do
    if o.type == "Card" and o.getName():sub(1, #DATA.privates[i].name + 1) == DATA.privates[i].name .. "," then return o end
  end
  return nil
end

-- private cards lie along the bottom of their owner's area
local function privateHome(s, o)
  local seat = DATA.seats[s]
  for k = 0, 5 do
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

-- Every private on the table pays whoever's area, or whichever company's charter, it lies on.
function payPrivates()
  local paid = {}
  for i, pr in ipairs(DATA.privates) do
    local o = privateCard(i)
    local p = o ~= nil and o.getPosition() or nil
    local to = nil
    if p ~= nil then
      for _, c in ipairs(DATA.companies) do if onCharter(c, p) then to = c.counter end end
      if to == nil then
        for _, s in ipairs(DATA.seats) do if inSeat(s)(p) then to = s.counter end end
      end
    end
    if to ~= nil then
      transfer("bank", to, pr.pays)
      paid[#paid + 1] = holderName(to) .. " $" .. pr.pays .. " (" .. pr.name .. ")"
    end
  end
  if #paid > 0 then say("Privates pay: " .. table.concat(paid, ", ") .. ".", { 1, 0.95, 0.7 }) end
end

-- ---------------------------------------------------------------- running it
function beginAuction(first)
  AUC = { price = {}, sold = {}, bids = {}, pick = {}, passes = 0, war = nil }
  for i, p in ipairs(DATA.privates) do AUC.price[i], AUC.sold[i], AUC.bids[i], AUC.pick[i] = p.face, false, {}, 0 end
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

-- a private changes hands. Two of them bring certificates; one asks for a par, and the auction waits for it.
local function sellPrivate(i, s, n)
  local pr, seat = DATA.privates[i], DATA.seats[s]
  AUC.sold[i], AUC.bids[i] = true, {}
  transfer(seat.counter, "bank", n)
  broadcastToAll(playerName(seat.color) .. " gets " .. pr.name .. " for $" .. n .. ".", { 1, 0.95, 0.7 })
  local o = privateCard(i)
  if o ~= nil then
    local at = privateHome(s, o)
    o.setRotation({ 0, 180, 0 })
    o.setPosition({ at.x, DATA.cardY, at.z })
  end
  if pr.share ~= nil then
    local ci = companyById(pr.share)
    for _, k in ipairs(takeCerts(ci, function(p) return inSlot(p, company(ci).ipo) end, 1, false)) do putCert(k, certHome(s, ci)) end
    whenSettled(ci, function() end)
  end
  if pr.president ~= nil then
    local ci = companyById(pr.president)
    local k = takeCerts(ci, function(p) return inSlot(p, company(ci).ipo) end, 1, true)[1]
    if k ~= nil then askFreePar(k, ci, s) end
  end
end

function companyById(id)
  for i, c in ipairs(DATA.companies) do if c.id == id then return i end end
  return nil
end

local function lowestBidder(i)
  local best = nil
  for _, b in ipairs(AUC.bids[i]) do if best == nil or b.n < best.n then best = b end end
  return best.s
end

-- after something is sold: later privates with bids follow at once. Returns when it is someone's turn.
local function resolve()
  AUC.war = nil
  local i = cheapest()
  while i ~= nil and #AUC.bids[i] == 1 do
    local b = AUC.bids[i][1]
    sellPrivate(i, b.s, b.n)
    i = cheapest()
  end
  if i == nil then
    if PEND == nil then endAuction() else AUC.over = true end
    return
  end
  if #AUC.bids[i] > 1 then
    if AUC.war ~= i then broadcastToAll(DATA.privates[i].name .. " goes to its bidders.", { 1, 1, 1 }) end
    AUC.war = i
    setTurn(lowestBidder(i))
  else
    setTurn(AUC.resume)
  end
end

-- the par question that came with a private has been answered
function auctionContinue()
  if AUC ~= nil and AUC.over then endAuction() elseif AUC ~= nil then refreshAuction() end
end

function auctionBuy()
  local i, s = cheapest(), TURN
  if i == nil or AUC.war ~= nil or PEND ~= nil or spendable(s, i) < AUC.price[i] then return end
  AUC.passes, AUC.resume = 0, afterSeat(s)
  LAST_SEAT = s -- priority goes by who last bought outright, not by who won a contest
  sellPrivate(i, s, AUC.price[i])
  resolve()
  refreshAuction()
end

function auctionBid(i)
  local s = TURN
  if AUC.sold[i] or PEND ~= nil then return end
  if AUC.war ~= nil and i ~= AUC.war then return end
  if AUC.war == nil and i == cheapest() then return end
  local n = minBid(i) + AUC.pick[i]
  if n > spendable(s, i) then return end
  local mine = nil
  for _, b in ipairs(AUC.bids[i]) do if b.s == s then mine = b end end
  if mine ~= nil then mine.n = n else table.insert(AUC.bids[i], { s = s, n = n }) end
  AUC.pick[i], AUC.passes = 0, 0
  say(seatName(s) .. " bids $" .. n .. " for " .. DATA.privates[i].name .. ".")
  setTurn(AUC.war ~= nil and lowestBidder(i) or afterSeat(s))
  refreshAuction()
end

function auctionPass()
  local s = TURN
  if PEND ~= nil then return end
  say(seatName(s) .. " passes.")
  if AUC.war ~= nil then
    local keep = {}
    for _, b in ipairs(AUC.bids[AUC.war]) do if b.s ~= s then keep[#keep + 1] = b end end
    AUC.bids[AUC.war] = keep
    if #keep > 1 then setTurn(lowestBidder(AUC.war)) else resolve() end
    refreshAuction()
    return
  end
  AUC.passes = AUC.passes + 1
  local nextSeat = afterSeat(s)
  if AUC.passes >= #ACTIVE then
    AUC.passes = 0
    if not AUC.sold[1] then
      AUC.price[1] = AUC.price[1] - 5
      if AUC.price[1] <= 0 then
        AUC.resume = afterSeat(nextSeat)
        LAST_SEAT = nextSeat
        sellPrivate(1, nextSeat, 0)
        resolve()
        refreshAuction()
        return
      end
      broadcastToAll("Everyone passed: " .. DATA.privates[1].name .. " now costs $" .. AUC.price[1] .. ".", { 1, 1, 1 })
    else
      broadcastToAll("Everyone passed.", { 1, 1, 1 })
      payPrivates()
    end
  end
  setTurn(nextSeat)
  refreshAuction()
end

-- ---------------------------------------------------------------- the panel
function refreshAuction()
  if AUC == nil then return end
  local color = seatName(TURN)
  txt("au_title", AUC.war ~= nil and (color .. ": raise your bid for " .. DATA.privates[AUC.war].name .. ", or pass")
    or (color .. ": buy the cheapest, bid on a later one, or pass"))
  local i0 = cheapest()
  for i, p in ipairs(DATA.privates) do
    local bids = {}
    for _, b in ipairs(AUC.bids[i]) do bids[#bids + 1] = shortName(DATA.seats[b.s].color) .. " $" .. b.n end
    txt("au_name_" .. i, p.name .. "  $" .. AUC.price[i] .. "  pays $" .. p.pays)
    txt("au_bids_" .. i, AUC.sold[i] and "sold" or #bids > 0 and table.concat(bids, ", ") or "")
    local buyable = i == i0 and AUC.war == nil
    local biddable = not AUC.sold[i] and ((AUC.war ~= nil and i == AUC.war) or (AUC.war == nil and i ~= i0))
    local room = spendable(TURN, i)
    if biddable then AUC.pick[i] = math.max(0, math.min(AUC.pick[i], room - minBid(i))) - math.max(0, math.min(AUC.pick[i], room - minBid(i))) % 5 end
    local n = buyable and AUC.price[i] or minBid(i) + AUC.pick[i]
    btn("au_go_" .. i, AUC.sold[i] and "-" or (buyable and "Buy $" or "Bid $") .. n, (buyable or biddable) and n <= room and PEND == nil)
    btn("au_up_" .. i, "+5", biddable and n + 5 <= room and PEND == nil)
    btn("au_dn_" .. i, "-5", biddable and AUC.pick[i] > 0 and PEND == nil)
  end
  btn("au_pass", "Pass", PEND == nil)
  local cash = {}
  for _, s in ipairs(ACTIVE) do cash[#cash + 1] = shortName(DATA.seats[s].color) .. " $" .. spendable(s, 0) end
  txt("au_cash", "Free to spend: " .. table.concat(cash, ", "))
end

function auClick(player, value, id)
  if AUC == nil then return end
  local what, n = id:match("^au_(%a+)_?(%d*)$")
  local i = tonumber(n)
  if what == "skip" then -- for trying things out: straight to the stock round, with no privates sold
    if PEND ~= nil then return end
    AUC = nil
    UI.setAttribute("au", "active", "false")
    broadcastToAll("The auction was skipped.", { 1, 1, 1 })
    beginTurns()
    return
  elseif what == "pass" then auctionPass()
  elseif what == "go" then if i == cheapest() and AUC.war == nil then auctionBuy() else auctionBid(i) end
  elseif what == "up" then AUC.pick[i] = AUC.pick[i] + 5
  elseif what == "dn" then AUC.pick[i] = math.max(0, AUC.pick[i] - 5) end
  refreshAuction()
  refreshMoney()
end
