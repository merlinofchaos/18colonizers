-- Money, and the stock round by dragging certificates. Included into the save after panel.lua.

-- ---------------------------------------------------------------- money
-- Balances live here and nowhere else. The bank is whatever nobody else holds, so every change is a
-- transfer and the total can't drift. Keys: "pl:Red", "co:TW", and "bank".
MONEY = {}
XFER = nil -- the money transfer panel: { from = key, amount = n }

function counterValue(key)
  if key == "bank" then return bankValue() end
  return MONEY[key] or 0
end

function setCounter(key, value)
  MONEY[key] = value
  showMoney(key)
end

function addMoney(key, n)
  if n ~= 0 and key ~= "bank" then setCounter(key, counterValue(key) + n) end
  if n > 0 and not BROKE and bankValue() <= 0 then Wait.frames(checkBank, 1) end -- when the whole payment is done
end

-- The bank breaks when it is empty, and stays broken. The set of operating rounds is finished (from a stock round, the
-- whole set that follows is played), and then the game is over.
function checkBank()
  if BROKE or bankValue() > 0 then return end
  BROKE = true
  broadcastToAll("The bank has broken. The game ends after " .. (roundIndex() == 1 and "the next set of operating rounds." or "this set of operating rounds."), { 1, 0.6, 0.5 })
end

-- cash, and shares at their market price
function worth(s)
  local n = counterValue(DATA.seats[s].counter)
  for ci, c in ipairs(DATA.companies) do
    local key = stackOf(c.token)
    if key ~= nil then n = n + (sharesWhere(c, inSeat(DATA.seats[s]))) * DATA.cells[tonumber(key)].value end
  end
  return n
end

function gameOver()
  OVER, NOW = true, nil
  local list = {}
  for _, s in ipairs(ACTIVE) do list[#list + 1] = { s = s, n = worth(s) } end
  table.sort(list, function(a, b) return a.n > b.n end)
  broadcastToAll((COLONY == "last" and "The island is fully colonized and the last set is finished" or "The bank has broken and the set is finished") .. ": the game is over.", { 1, 0.6, 0.5 })
  for _, x in ipairs(list) do broadcastToAll(playerName(DATA.seats[x.s].color) .. ": $" .. x.n, { 1, 0.95, 0.7 }) end
  UI.setAttribute("op", "active", "false")
  OP = nil
  showTurn()
end

function transfer(from, to, n)
  addMoney(from, -n)
  addMoney(to, n)
end

function bankValue()
  local held = 0
  for _, v in pairs(MONEY) do held = held + v end
  return DATA.bank - held
end

function holderName(key)
  if key == "bank" then return "the bank" end
  for _, c in ipairs(DATA.companies) do if c.counter == key then return c.name end end
  return playerName(key:sub(4))
end

MONEY_SHOWN = {}
function plateLabel(s)
  return shortName(s.color) .. "\n$" .. counterValue(s.counter)
end

function showMoney(key, renamed)
  for i, c in ipairs(DATA.companies) do
    if c.counter == key and MONEY_SHOWN[key] ~= nil and MONEY_SHOWN[key] ~= counterValue(key) then
      MONEY_SHOWN[key] = counterValue(key)
      local o = getObjectFromGUID(c.charter)
      if o ~= nil then o.editButton({ index = 6, label = "$" .. counterValue(key) }) end
    end
  end
  for _, s in ipairs(DATA.seats) do
    if s.counter == key and MONEY_SHOWN[key] ~= nil and (renamed or MONEY_SHOWN[key] ~= counterValue(key)) then
      MONEY_SHOWN[key] = counterValue(key)
      local o = getObjectFromGUID(s.plate)
      if o ~= nil then o.editButton({ index = 0, label = plateLabel(s), tooltip = playerName(s.color) .. ": click to transfer money" }) end
    end
  end
end

function buildMoneyButtons()
  for i, s in ipairs(DATA.seats) do
    local o = getObjectFromGUID(s.plate)
    if o == nil then Wait.time(buildMoneyButtons, 0.5) return end
    o.clearButtons()
    local sc = o.getScale()
    MONEY_SHOWN[s.counter] = counterValue(s.counter)
    o.createButton({
      click_function = "payFromSeat" .. i, function_owner = Global, label = plateLabel(s), tooltip = playerName(s.color) .. ": click to transfer money",
      position = { 0, 0.6, 0 }, rotation = { 0, 180, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
      width = 1250, height = 480, font_size = 210, color = { 0.1, 0.11, 0.13 }, font_color = { 0.85, 0.95, 0.85 },
    })
  end
end

-- called by buildCharterButtons, which makes the Operate button and the five goods numbers first
function addTreasuryButton(i, o, sc)
  local c = company(i)
  MONEY_SHOWN[c.counter] = counterValue(c.counter)
  o.createButton({
    click_function = "payFromCompany" .. i, function_owner = Global, label = "$" .. counterValue(c.counter), tooltip = c.name .. ": click to transfer money",
    position = { -0.25 * DATA.charterW / sc.x, 0.15, -0.2 * DATA.charterD / sc.z }, rotation = { 0, 0, 0 }, scale = { 1 / sc.x, 1, 1 / sc.z },
    width = 900, height = 330, font_size = 280, color = { 0.1, 0.11, 0.13 }, font_color = { 0.85, 0.95, 0.85 },
  })
end

for i = 1, 5 do _G["payFromSeat" .. i] = function() openMoney(DATA.seats[i].counter) end end
for i = 1, 8 do _G["payFromCompany" .. i] = function() openMoney(company(i).counter) end end
function payFromBank() openMoney("bank") end

function moneyParties()
  local list = { "bank" }
  for _, s in ipairs(DATA.seats) do list[#list + 1] = s.counter end
  for _, c in ipairs(DATA.companies) do list[#list + 1] = c.counter end
  return list
end

function openMoney(key)
  XFER = { from = key, to = nil, amount = 0 }
  UI.setAttribute("mp", "active", "true")
  refreshMoney()
end

local function moneyLabel(key)
  if key == "bank" then return "Bank" end
  if key:sub(1, 3) == "pl:" then return shortName(key:sub(4)) end
  return key:sub(4)
end

-- whose seat or company a party is, to show it only when it is in the game
local function moneyShown(key)
  if key == "bank" then return true end
  for _, s in ipairs(ACTIVE or {}) do if DATA.seats[s].counter == key then return true end end
  for _, c in ipairs(DATA.companies) do if c.counter == key then return true end end
  return false
end

function refreshMoney()
  if XFER == nil then return end
  local list, f, to, n = moneyParties(), XFER.from, XFER.to, XFER.amount
  txt("mp_title", "Move money from " .. holderName(f) .. (to ~= nil and (" to " .. holderName(to)) or ""))
  txt("mp_from_h", "From  →")
  txt("mp_to_h", "→  To")
  for k, key in ipairs(list) do
    for _, side in ipairs({ "from", "to" }) do
      local id = "mp_" .. side .. "_" .. k
      att(id, "active", moneyShown(key) and "true" or "false")
      local chosen = (side == "from" and key == f) or (side == "to" and key == to)
      btn(id, moneyLabel(key), not (side == "to" and key == f))
      if chosen then att(id, "color", "#c9a227"); att(id, "textColor", "#12171d") end
    end
  end
  local cf = counterValue(f)
  txt("mp_from_after", holderName(f) .. ": $" .. cf .. (n > 0 and (" → $" .. (cf - n)) or ""))
  txt("mp_to_after", to ~= nil and (holderName(to) .. ": $" .. counterValue(to) .. (n > 0 and (" → $" .. (counterValue(to) + n)) or "")) or "Choose who gets it.")
  txt("mp_amount", "$" .. n)
  for _, s in ipairs({ "m50", "m10", "m1" }) do btn("mp_step_" .. s, "-" .. s:sub(2), n > 0) end
  for _, s in ipairs({ "p1", "p10", "p50", "p100" }) do btn("mp_step_" .. s, "+" .. s:sub(2), n < cf) end
  local ok = to ~= nil and to ~= f and n > 0 and n <= cf
  txt("mp_what", to == nil and "What happens: choose who gets it, and how much." or n == 0 and "What happens: nothing yet. Choose the amount."
    or ("What happens: $" .. n .. " moves from " .. holderName(f) .. " to " .. holderName(to) .. "."))
  btn("mp_go", ok and ("Move $" .. n) or "Move", ok)
  btn("mp_clear", "Clear", n > 0 or to ~= nil)
end

function mpClick(player, value, id)
  if XFER == nil then return end
  if id == "mp_cancel" then
    XFER = nil
    UI.setAttribute("mp", "active", "false")
    return
  end
  local list = moneyParties()
  local sign, n = id:match("^mp_step_(%a)(%d+)$")
  if sign ~= nil then
    XFER.amount = math.max(0, math.min(counterValue(XFER.from), XFER.amount + tonumber(n) * (sign == "p" and 1 or -1)))
  end
  if id == "mp_clear" then XFER.amount, XFER.to = 0, nil end
  local k = tonumber(id:match("^mp_from_(%d+)$"))
  if k ~= nil and list[k] ~= nil then
    XFER.from = list[k]
    if XFER.to == XFER.from then XFER.to = nil end
    XFER.amount = math.min(XFER.amount, counterValue(XFER.from))
  end
  k = tonumber(id:match("^mp_to_(%d+)$"))
  if k ~= nil and list[k] ~= nil and list[k] ~= XFER.from then XFER.to = list[k] end
  if id == "mp_go" then
    local to = XFER.to
    if to ~= nil and to ~= XFER.from and XFER.amount > 0 and XFER.amount <= counterValue(XFER.from) then
      transfer(XFER.from, to, XFER.amount)
      say(holderName(XFER.from) .. " gives $" .. XFER.amount .. " to " .. holderName(to) .. ".", { 1, 0.9, 0.7 })
      XFER = nil
      UI.setAttribute("mp", "active", "false")
    end
  end
  refreshMoney()
  refreshPanels()
end

-- ---------------------------------------------------------------- where certificates are
ORIGIN = {}     -- certificate guid -> the place it was lifted from
PAR = {}        -- company index -> par price
FLOATED = {}    -- company index -> true
HELD = {}       -- certificates in the air on their way somewhere: never a pile to add to
PEND = nil      -- the trade waiting for a yes or no

-- { kind = "ipo" or "pool", c = company } or { kind = "seat", s = seat }, or nil
function placeAt(p)
  for i, c in ipairs(DATA.companies) do
    if inSlot(p, c.ipo) then return { kind = "ipo", c = i } end
    if inSlot(p, c.pool) then return { kind = "pool", c = i } end
  end
  for i, s in ipairs(DATA.seats) do
    if inSeat(s)(p) then return { kind = "seat", s = i } end
  end
  return nil
end

-- which company a card or a deck of certificates belongs to, how many shares, and whether it holds the
-- president; nil if it isn't all certificates of one company
function certInfo(o)
  local info = nil
  for _, k in ipairs(cardsIn(o)) do
    local ci = nil
    for i, c in ipairs(DATA.companies) do
      if k.name:sub(1, #c.name + 1) == c.name .. " " then ci = i end
    end
    if ci == nil or (info ~= nil and info.c ~= ci) then return nil end
    info = info or { c = ci, shares = 0, pres = false, cards = 0 }
    info.cards = info.cards + 1
    if isPresident(k.name) then info.pres, info.shares = true, info.shares + 2 else info.shares = info.shares + 1 end
  end
  return info
end

-- Each company has a row in a player's certificate area: the president's certificate on the left, the ordinary
-- shares piled on the right, so that either can be picked up and the president can be seen.
function certHome(s, ci, pres)
  local seat = DATA.seats[s]
  return { x = seat.x + (pres and DATA.presX or DATA.shareX), z = seat.z + 0.5 * seat.d - 2.8 - (ci - 1) * DATA.certRow }
end

-- put a certificate onto the pile at a spot, or start the pile
function hold(o)
  HELD[o.getGUID()] = true
  o.setLock(true)
end

function putCert(o, at)
  HELD[o.getGUID()] = nil
  o.setLock(false)
  local best = nil
  for _, q in ipairs(getObjects()) do
    if q ~= o and not HELD[q.getGUID()] and (q.type == "Card" or q.type == "Deck") and q.hasTag("cert") then
      local p = q.getPosition()
      if math.abs(p.x - at.x) < 0.9 and math.abs(p.z - at.z) < 0.7 then best = q end
    end
  end
  fitCert(o, at)
  if best ~= nil then
    best.putObject(o)
  else
    o.setRotation({ 0, 180, o.getRotation().z })
    o.setPosition({ at.x, DATA.cardY, at.z })
  end
end

-- the pile a certificate goes back to in a place
function spotOf(o, place)
  if place.kind == "seat" then
    local info = certInfo(o)
    return certHome(place.s, info ~= nil and info.c or 1, info ~= nil and info.pres and info.cards == 1)
  end
  return company(place.c)[place.kind]
end

function putBack(o, place)
  putCert(o, spotOf(o, place))
end

-- take n certificates of a company from wherever test(position) is true
function takeCerts(ci, test, n, pres)
  local got, c = {}, company(ci)
  local function want(name) return name:sub(1, #c.name + 1) == c.name .. " " and isPresident(name) == pres end
  for _, o in ipairs(getObjects()) do
    if #got < n and o.type == "Card" and test(o.getPosition()) and want(o.getName()) then got[#got + 1] = o end
  end
  for _, o in ipairs(getObjects()) do
    if #got < n and o.type == "Deck" and test(o.getPosition()) then
      local p = o.getPosition()
      local names = cardsIn(o)
      for _, k in ipairs(names) do
        if #got < n and want(k.name) then
          if o.remainder ~= nil then got[#got + 1] = o.remainder
          else got[#got + 1] = o.takeObject({ guid = k.guid, smooth = false, position = { p.x, p.y + 2 + #got * 0.3, p.z } }) end
        end
      end
    end
  end
  for _, o in ipairs(got) do
    hold(o)
    ORIGIN[o.getGUID()] = nil -- the script took it, so this is not where a player lifted it from
  end
  return got
end

-- ---------------------------------------------------------------- what a player holds
local function sharesOf(s, ci) return (sharesWhere(company(ci), inSeat(DATA.seats[s]))) end

-- certificates counted against the limit: yellow-zone companies are free, privates count until closed
function certCount(s)
  local n = 0
  for _, o in ipairs(getObjects()) do
    if (o.type == "Card" or o.type == "Deck") and inSeat(DATA.seats[s])(o.getPosition()) then
      for _, k in ipairs(cardsIn(o)) do
        for _, c in ipairs(DATA.companies) do
          if k.name:sub(1, #c.name + 1) == c.name .. " " then
            local key = stackOf(c.token)
            if key == nil or not DATA.cells[tonumber(key)].yellow then n = n + 1 end
          end
        end
        if k.name:find(", pays $", 1, true) then n = n + 1 end
      end
    end
  end
  return n
end

function presidentSeat(ci)
  for s in ipairs(DATA.seats) do
    local _, pres = sharesWhere(company(ci), inSeat(DATA.seats[s]))
    if pres then return s end
  end
  return nil
end

-- who would take over: the most shares, at least 20%; a tie goes to the next player round the table
function successor(ci, from, minimum)
  local best, bestN = nil, math.max(1, minimum)
  local s = from
  for k = 1, #ACTIVE - 1 do
    s = afterSeat(s)   -- round the table in the turn order, which the auction may have changed
    if s == from then break end
    local n = sharesOf(s, ci)
    if n > bestN then best, bestN = s, n end
  end
  return best
end

-- ---------------------------------------------------------------- charters: locked, and teleported with everything on them
function charterSlot(s)
  local seat = DATA.seats[s]
  for k = 0, 5 do
    local p = { x = seat.x - 0.5 * seat.w + 0.15 + DATA.charterW / 2, z = seat.z + 0.5 * seat.d - 4.2 - k * 4.1 }
    if k == 4 then return { x = p.x + 0.4, z = seat.z + 0.5 * seat.d - 6 } end
    local free = true
    for _, c in ipairs(DATA.companies) do
      local o = getObjectFromGUID(c.charter)
      local q = o ~= nil and o.getPosition() or nil
      if q ~= nil and math.abs(q.x - p.x) < 2 and math.abs(q.z - p.z) < 2 then free = false end
    end
    if free then return p end
  end
end

function teleportCharter(ci, to)
  local c = company(ci)
  local o = getObjectFromGUID(c.charter)
  if o == nil then return end
  local from, carry = o.getPosition(), {}
  for _, q in ipairs(getObjects()) do
    if q ~= o and (q.hasTag("marker") or q.hasTag("price") or q.hasTag("par") or q.type == "Card" or q.type == "Deck") and onCharter(c, q.getPosition()) then
      local p = q.getPosition()
      carry[#carry + 1] = { q = q, dx = p.x - from.x, dy = p.y - from.y, dz = p.z - from.z }
    end
  end
  o.setLock(true)
  o.setPosition({ to.x, DATA.charterY, to.z })
  for _, k in ipairs(carry) do k.q.setPosition({ to.x + k.dx, DATA.charterY + math.max(k.dy, 0.12), to.z + k.dz }) end
end

-- ---------------------------------------------------------------- dropping a certificate
local function refuse(o, from, why)
  putBack(o, from)
  broadcastToAll(why, { 1, 0.8, 0.5 })
end

-- after any trade, once cards have settled: floating, presidency, charter
function afterTrade(ci)
  local c = company(ci)
  if not FLOATED[ci] and PAR[ci] ~= nil and floated(c) then
    FLOATED[ci] = true
    transfer("bank", c.counter, 10 * PAR[ci])
    broadcastToAll(c.name .. " floats, with $" .. 10 * PAR[ci] .. ".", { 0.8, 1, 0.8 })
  end
  local p = presidentSeat(ci)
  if p ~= nil then
    local q = successor(ci, p, sharesOf(p, ci))
    if q ~= nil then swapPresident(ci, p, q) end
  end
  refreshPanels()
end

function swapPresident(ci, p, q)
  local c = company(ci)
  local pres = takeCerts(ci, inSeat(DATA.seats[p]), 1, true)
  local two = takeCerts(ci, inSeat(DATA.seats[q]), 2, false)
  if #pres < 1 or #two < 2 then
    for _, o in ipairs(pres) do putCert(o, certHome(p, ci, true)) end
    for _, o in ipairs(two) do putCert(o, certHome(q, ci)) end
    broadcastToAll(c.name .. "'s president should become " .. seatName(q) .. ", but the certificates couldn't be found. Please swap them by hand.", { 1, 0.6, 0.5 })
    return false
  end
  for _, o in ipairs(two) do putCert(o, certHome(p, ci)) end
  putCert(pres[1], certHome(q, ci, true))
  teleportCharter(ci, charterSlot(q))
  broadcastToAll(seatName(q) .. " becomes president of " .. c.name .. ".", { 1, 0.95, 0.7 })
  return true
end

local function marketPrice(ci)
  local cell = stackOf(company(ci).token)
  return cell ~= nil and DATA.cells[tonumber(cell)].value or nil
end

-- What a certificate or pile of them is worth, for its tooltip: IPO shares at par, any others at the market price.
function certPriceText(o)
  local info = certInfo(o)
  if info == nil then return nil end
  local at = placeAt(o.getPosition())
  local ipo = at ~= nil and at.kind == "ipo"
  local price = ipo and PAR[info.c] or marketPrice(info.c)
  if price == nil then return ipo and "Not started: no par price yet." or "Not on the market yet." end
  local each = (ipo and "IPO price: $" or "Market price: $") .. price .. " a share"
  if info.shares == 1 then return each .. "." end
  return each .. "; " .. info.shares .. " shares here, $" .. price * info.shares .. "."
end

-- prices change all the time, so a certificate's tooltip is written as the pointer reaches it
function onObjectHover(color, o)
  if o == nil or (o.type ~= "Card" and o.type ~= "Deck") then return end
  local s = certPriceText(o)
  if s ~= nil and o.getDescription() ~= s then o.setDescription(s) end
end

local function poolShares(ci)
  local c = company(ci)
  return (sharesWhere(c, function(p) return inSlot(p, c.pool) end))
end

-- companies a player holds more than 60% of while their share price is out of the yellow zone (bought while it was
-- yellow): the player must sell down before buying or ending the turn, if the pool can take a share
function overSixty(s)
  local out = {}
  for ci, c in ipairs(DATA.companies) do
    local key = stackOf(c.token)
    if key ~= nil and not DATA.cells[tonumber(key)].yellow and sharesOf(s, ci) > 6 and poolShares(ci) < 5 then out[#out + 1] = c.name end
  end
  return out
end

function ask(p, title, body, options)
  PEND = p
  p.options = options
  UI.setAttribute("sd", "active", "true")
  txt("sd_title", title)
  txt("sd_body", body)
  -- the header in the color of the player who decides
  local s = askSeat(p)
  local color = s ~= nil and DATA.seats[s].color or nil
  local co = p.ci ~= nil and company(p.ci) or nil
  att("sd_head", "color", co and co.color or color and SEAT_HEX[color] or "#33506e")
  local ink = co and co.ink or "#ffffff"
  att("sd_title", "color", ink); att("sd_for", "color", ink)
  txt("sd_for", color and ("for " .. shortName(color) .. " to answer") or "")
  for k = 1, 7 do
    local op = options[k]
    att("sd_opt_" .. k, "active", op ~= nil and "true" or "false")
    if op ~= nil then
      btn("sd_opt_" .. k, op.label, op.ok ~= false)
      if op.ok ~= false then att("sd_opt_" .. k, "color", op.dim and "#2c4634" or "#3d7a4f"); att("sd_opt_" .. k, "textColor", op.dim and "#aab8ad" or "#ffffff") end
    end
  end
  txt("sd_note", p.kind == "freepar" and "This must be answered." or "Cancel puts the card back where it came from.")
  att("sd_cancel", "active", p.kind == "freepar" and "false" or "true")
end

-- ---------------------------------------------------------------- par discs
-- Par is kept in PAR; the disc on a company's par spot shows it. Each disc carries two pars, one a face
-- (face up the first of its pair, flipped the second), so placing one means picking a free disc of the right pair and turning it.
local function nearSpot(p, s) return math.abs(p.x - s.x) < 0.3 and math.abs(p.z - s.z) < 0.3 end

function parDiscAt(ci)
  local s = company(ci).parSpot
  for _, o in ipairs(getObjectsWithTag("par")) do if nearSpot(o.getPosition(), s) then return o end end
  return nil
end

local function onAParSpot(o)
  for _, c in ipairs(DATA.companies) do if nearSpot(o.getPosition(), c.parSpot) then return true end end
  return false
end

-- the par a disc shows, read from which pair it is and which face is up
function parShown(o)
  local g = o.getGUID()
  for _, d in ipairs(DATA.parDiscs) do
    for _, x in ipairs(d.guids) do
      if x == g then return d.values[isFlipped(o) and 2 or 1] or d.values[1] end
    end
  end
  return nil
end

-- back to where New Game would put it: its pair's stack in the supply
function homeParDisc(o)
  local g = o.getGUID()
  for _, s in ipairs(START) do
    if s.guid == g then o.setRotation({ 0, s.ry, 0 }); o.setPosition({ s.x, s.y, s.z }) return end
  end
end

function placeParDisc(ci, value)
  local old = parDiscAt(ci)
  if old ~= nil then homeParDisc(old) end
  local s = company(ci).parSpot
  for _, d in ipairs(DATA.parDiscs) do
    for face, v in ipairs(d.values) do
      if v == value then
        for _, g in ipairs(d.guids) do
          local o = getObjectFromGUID(g)
          if o ~= nil and not onAParSpot(o) then
            o.setPosition({ s.x, DATA.tokenY + 0.2, s.z })
            setFace(o, face == 2)
            return o
          end
        end
      end
    end
  end
  return nil
end

-- a private brought the president's certificate: its par is chosen now, and costs nothing
function askFreePar(o, ci, s)
  local options = {}
  for _, b in ipairs(DATA.pars) do options[#options + 1] = { label = "$" .. b.value, par = b } end
  local p = o.getPosition()
  o.setPosition({ DATA.seats[s].x, p.y + 1, DATA.seats[s].z })
  ask({ kind = "freepar", o = o.getGUID(), from = { kind = "ipo", c = ci }, ci = ci, s = s }, seatName(s) .. " is president of " .. company(ci).name,
    "Choose its par price. The certificate came with a private, so it costs nothing.", options)
end

function closeAsk()
  PEND = nil
  UI.setAttribute("sd", "active", "false")
end

function handleCert(o, from)
  if FIX then fixCert(o) return end
  local to = placeAt(o.getPosition())
  local info = certInfo(o)
  if info == nil then
    if from ~= nil then putBack(o, from) end
    return
  end
  local ci, c = info.c, company(info.c)
  if from == nil then
    if to ~= nil and to.kind ~= "seat" then seatCert(o) end
    return
  end
  if PEND ~= nil then refuse(o, from, "Answer the question on screen first.") return end
  if AUC ~= nil then refuse(o, from, "The stock round starts when the auction is over.") return end
  if BRIBED and roundIndex() == 1 then refuse(o, from, "A bribe is the last action of a turn: buy and sell before bribing.") return end
  -- a player's certificate dropped anywhere on the shares board is a sale: it goes to its own company's pool
  local inPool = to ~= nil and to.kind == "pool" and to.c == ci
  local board = DATA.sharesBoard
  local p = o.getPosition()
  if from.kind == "seat" and (to ~= nil and to.kind ~= "seat" or math.abs(p.x - board.x) <= board.w / 2 and math.abs(p.z - board.z) <= board.d / 2) then
    to = { kind = "pool", c = ci }
  end
  if to == nil then refuse(o, from, "Drop a certificate in a player's area, the IPO or the bank pool.") return end
  if to.kind == from.kind and (to.kind ~= "seat" or to.s == from.s) then putBack(o, from) return end
  if to.kind ~= "seat" and to.c ~= ci then refuse(o, from, "That is not " .. c.name .. "'s space.") return end

  if to.kind == "seat" and from.kind ~= "seat" then
    if roundIndex() ~= 1 then refuse(o, from, "Shares are bought in stock rounds.") return end
    local seat = DATA.seats[to.s]
    local cash = counterValue(seat.counter)
    if info.cards > 1 then refuse(o, from, "Buy one certificate at a time.") return end
    if ONE_PURCHASE and BOUGHT and to.s == TURN then refuse(o, from, playerName(seat.color) .. " has already bought this turn.") return end
    local most = DATA.certLimit[tostring(PLAYERS)]
    if CERT_SALE and most ~= nil and certCount(to.s) - 1 > most and sellableElsewhere(to.s, nil) ~= nil then -- not counting this one
      refuse(o, from, playerName(seat.color) .. " is over the certificate limit of " .. most .. ", and must sell first.")
      return
    end
    if CERT_SALE and not FIRST_SR and #overSixty(to.s) > 0 then
      refuse(o, from, playerName(seat.color) .. " holds more than 60% of " .. table.concat(overSixty(to.s), ", ") .. ", out of the yellow zone, and must sell down first.")
      return
    end
    if info.pres and from.kind == "ipo" and PAR[ci] == nil then
      local options = {}
      -- each par says how many shares the player's cash buys at it, the president's two included; one where that is
      -- too few to float the company alone (6 shares, 60%) is dimmed, though others may buy the rest
      for _, b in ipairs(DATA.pars) do
        local n = math.min(10, math.floor(cash / b.value))
        options[#options + 1] = { label = "$" .. b.value .. " ($" .. 2 * b.value .. ")\n" .. (n >= 2 and ("up to " .. n .. " shares") or "too little cash"), par = b, ok = cash >= 2 * b.value, dim = n < 6 }
      end
      ask({ kind = "par", o = o.getGUID(), from = from, ci = ci, s = to.s }, playerName(seat.color) .. " starts " .. c.name,
        "Choose its par price; the president's certificate costs twice par. It floats when 60% (6 shares) is sold. " .. playerName(seat.color) .. " has $" .. cash .. "; at the dimmed prices that is too few shares to float it alone.", options)
      return
    end
    if NO_REBUY and SOLD[to.s .. ":" .. ci] then refuse(o, from, playerName(seat.color) .. " has sold " .. c.name .. " this stock round, and can't buy it back until the next.") return end
    local price = from.kind == "ipo" and PAR[ci] or marketPrice(ci)
    if price == nil then refuse(o, from, c.name .. " hasn't been started: its president's certificate is bought first.") return end
    local cost = price * info.shares
    local warn = {}
    local held = sharesWhere(c, function(p) return inSeat(seat)(p) end) -- includes the one just dropped
    if held > 6 then warn[#warn + 1] = "That is " .. held * 10 .. "% of the company; the usual limit is 60%." end
    local limit, n = DATA.certLimit[tostring(PLAYERS)], certCount(to.s)
    if limit ~= nil and n > limit then warn[#warn + 1] = "That is " .. n .. " certificates; the limit is " .. limit .. "." end
    if cash < cost then warn[#warn + 1] = playerName(seat.color) .. " has only $" .. cash .. "." end
    ask({ kind = "buy", o = o.getGUID(), from = from, ci = ci, s = to.s, cost = cost }, playerName(seat.color) .. " buys " .. info.shares * 10 .. "% of " .. c.name,
      "From the " .. (from.kind == "ipo" and "IPO at par" or "bank pool at the market price") .. ", for $" .. cost .. ". " .. table.concat(warn, " "),
      { { label = "Buy, $" .. cost, ok = cash >= cost } })
    return
  end

  if from.kind == "seat" and to.kind == "pool" then
    if NO_FIRST_SALES and FIRST_SR and roundIndex() == 1 then refuse(o, from, "Nothing may be sold in the first stock round.") return end
    if SELL_FIRST and BOUGHT and from.s == TURN and roundIndex() == 1 then refuse(o, from, playerName(DATA.seats[from.s].color) .. " has bought this turn, and selling comes first.") return end
    if roundIndex() ~= 1 then -- only a president forced to buy a harvester sells shares now
      local s = NOW ~= nil and presidentSeat(NOW) or nil
      if s ~= from.s or #harvestersOf(company(NOW)) > 0 then refuse(o, from, "Shares are sold in stock rounds, or by a president who must buy a harvester.") return end
      if NOW == ci then refuse(o, from, "The company's own shares can't be sold to pay for its harvester.") return end
    end
    local seat, price = DATA.seats[from.s], marketPrice(ci)
    if price == nil then refuse(o, from, c.name .. " has no share price.") return end
    local already = poolShares(ci) - (inPool and info.shares or 0) -- the dropped ones may be lying in the pool now
    local who = playerName(seat.color)
    -- what the seller has: ordinary shares and perhaps the presidency, counting what was dropped
    local inArea, presThere = sharesWhere(c, inSeat(seat))
    local pres = presThere or info.pres
    local loose = inArea + info.shares - (pres and 2 or 0)
    local q = pres and successor(ci, from.s, 1) or nil
    local most = math.min(5 - already, loose + (q ~= nil and 2 or 0))
    if already >= 5 then refuse(o, from, "The bank pool may hold at most 50% of a company; it has " .. already * 10 .. "%.") return end
    if info.pres and info.cards > 1 then refuse(o, from, "Drag the president's certificate, or ordinary shares, but not both at once: any number can be chosen.") return end
    if most < 1 then refuse(o, from, "Nobody else has 20% of " .. c.name .. " to become president.") return end
    if info.cards > 1 and info.shares > most then refuse(o, from, "The bank pool may hold at most 50% of a company; it has " .. already * 10 .. "%.") return end
    -- all of them at today's price, and only then does the price fall, a space for each. A dragged pile is sold whole.
    local options = {}
    for n = info.cards > 1 and info.shares or 1, info.cards > 1 and info.shares or most do
      options[#options + 1] = { label = n .. " for $" .. n * price, n = n }
    end
    local to_ = DATA.cells[fallTo(ci, options[#options].n)].value
    ask({ kind = "sell", o = o.getGUID(), from = from, ci = ci, s = from.s, pres = info.pres, loose = loose, q = q }, who .. " sells shares of " .. c.name,
      "At $" .. price .. " each, and then the price falls one space a share" .. (#options > 1 and (": as far as $" .. to_) or (" to $" .. to_)) .. "."
      .. (q ~= nil and most > loose and (" Selling more than " .. loose .. " makes " .. seatName(q) .. " president.") or ""), options)
    return
  end

  refuse(o, from, from.kind == "seat" and to.kind == "seat" and "Players can't trade certificates with each other." or "A certificate can't go there.")
end

-- where the share price ends after n shares are sold: one space down for each
function fallTo(ci, n)
  local at = tonumber((stackOf(company(ci).token)))
  for _ = 1, n do
    local c = DATA.cells[at]
    at = cellAtRC(c.row + 1, c.col) or at
  end
  return at
end

local function drop(ci, n)
  local c, to = company(ci), fallTo(ci, n)
  local key = stackOf(c.token)
  if tostring(to) == key then return end
  removeFromStack(c.token)
  tidy(key)
  local k = tostring(to)
  STACKS[k] = STACKS[k] or {}
  table.insert(STACKS[k], c.token)
  RANK[c.token] = newRank()
  tidy(k)
end

-- Decks are rebuilt to float a president, and for a moment the cards in them don't exist. Don't judge a
-- company until all ten shares, and its president, are somewhere.
function allThere(ci)
  local c = company(ci)
  local function known(p) return placeAt(p) ~= nil end
  local n, pres = sharesWhere(c, known)
  return n == 10 and pres
end

function whenSettled(ci, fn, tries)
  Wait.time(function()
    if allThere(ci) then fn()
    elseif (tries or 12) > 0 then whenSettled(ci, fn, (tries or 12) - 1)
    else
      broadcastToAll(company(ci).name .. "'s ten shares aren't all in players' areas, the IPO or the pool, so floating and the presidency weren't checked.", { 1, 0.6, 0.5 })
    end
  end, 0.5)
end

local function settle(ci)
  whenSettled(ci, function() afterTrade(ci) end)
end

-- the seat that answers a question: the player it names, else the president of the company it is for, else whose turn it is
function askSeat(p)
  if p == nil then return nil end
  if p.s ~= nil then return p.s end
  if p.ci ~= nil and presidentSeat then return presidentSeat(p.ci) or TURN end
  return TURN
end

function sdClick(player, value, id)
  local p = PEND
  if p == nil then return end
  if not mayActFor(player, askSeat(p)) then
    broadcastToAll("This is for " .. seatName(askSeat(p)) .. " to answer.", { 1, 0.8, 0.5 })
    return
  end
  local o = getObjectFromGUID(p.o)
  if p.kind == "freepar" and id == "sd_cancel" then return end -- it must be answered
  if (id == "sd_cancel" or o == nil) and cardCanceled(p, o) then
    closeAsk()
    return
  end
  if id == "sd_cancel" or o == nil then
    if o ~= nil then putBack(o, p.from) end
    closeAsk()
    return
  end
  local op = p.options[tonumber(id:match("^sd_opt_(%d)$"))]
  if op == nil or op.ok == false then return end
  if cardAnswer(p, op, o) then return end
  if p.kind == "par" or p.kind == "buy" or p.kind == "sell" then
    local c0 = company(p.ci)
    checkpoint(seatName(p.s) .. (p.kind == "par" and (" starting " .. c0.name) or p.kind == "buy" and (" buying " .. c0.name) or (" selling " .. c0.name)), p.o, spotOf(o, p.from))
  end
  if (p.kind == "par" or p.kind == "buy") and p.s == TURN then BOUGHT = true end
  if p.kind ~= "freepar" then
    if roundIndex() == 1 then LAST_SEAT = p.s end -- a forced sale in an operating round doesn't touch priority
    acted(p.s)
  end
  local c, ci, seat = company(p.ci), p.ci, DATA.seats[p.s]
  local cash = counterValue(seat.counter)
  if p.kind == "par" or p.kind == "freepar" then
    local cost = p.kind == "par" and 2 * op.par.value or 0
    if cash < cost then return end
    PAR[ci] = op.par.value
    transfer(seat.counter, "bank", cost)
    putCert(o, certHome(p.s, ci, true))
    teleportCharter(ci, charterSlot(p.s)) -- first, so the tokens leave from wherever it lands
    local price = getObjectFromGUID(c.token)
    placeParDisc(ci, PAR[ci])
    for i, cell in ipairs(DATA.cells) do
      if cell.par and cell.value == PAR[ci] then
        local k = tostring(i)
        if price ~= nil then
          setFace(price, false)
          removeFromStack(c.token)
          STACKS[k] = STACKS[k] or {}
          table.insert(STACKS[k], c.token)
          RANK[c.token] = newRank()
          tidy(k)
        end
      end
    end
    say(playerName(seat.color) .. " starts " .. c.name .. " at $" .. PAR[ci] .. (cost > 0 and (" and pays $" .. cost) or "") .. ".")
  elseif p.kind == "buy" then
    if cash < p.cost then return end
    transfer(seat.counter, "bank", p.cost)
    putCert(o, certHome(p.s, ci))
    say(playerName(seat.color) .. " buys " .. c.name .. " for $" .. p.cost .. ".")
  elseif p.kind == "sell" then
    local n, money = op.n, marketPrice(ci) * op.n
    local function sold()
      if roundIndex() == 1 then SOLD[p.s .. ":" .. ci] = true end
      transfer("bank", seat.counter, money)
      drop(ci, n)
      say(playerName(seat.color) .. " sells " .. n * 10 .. "% of " .. c.name .. " for $" .. money .. ".")
      settle(ci)
    end
    closeAsk()
    if n > p.loose then -- includes the presidency: exchange it for two shares first
      putBack(o, p.from)
      whenSettled(ci, function()
        if not swapPresident(ci, p.s, p.q) then return end
        whenSettled(ci, function()
          for _, k in ipairs(takeCerts(ci, inSeat(seat), n, false)) do putCert(k, c.pool) end
          sold()
        end)
      end)
      return
    end
    local rest = n
    if p.pres then putBack(o, p.from) else
      local info = certInfo(o)
      rest = n - info.shares
      putCert(o, c.pool)
    end
    if rest > 0 then
      for _, k in ipairs(takeCerts(ci, inSeat(seat), rest, false)) do putCert(k, c.pool) end
    end
    sold()
    return
  end
  closeAsk()
  settle(ci)
  if p.kind == "freepar" then auctionContinue() end
end

-- ---------------------------------------------------------------- priority deal
LAST_SEAT = nil -- the last player to buy or sell this stock round

function givePriority(s)
  local o = getObjectFromGUID(DATA.priority)
  if o == nil then return end
  local at = DATA.seats[s].priority
  o.setRotation({ 0, 0, 0 })
  o.setPositionSmooth({ at.x, DATA.cardY + 0.15, at.z }, false, true)
end

function priorityHolder()
  local o = getObjectFromGUID(DATA.priority)
  if o == nil then return nil end
  for s, seat in ipairs(DATA.seats) do
    if inSeat(seat)(o.getPosition()) then return s end
  end
  return nil
end

-- dropped in a player's area: beside their money
function seatPriority(o)
  for s, seat in ipairs(DATA.seats) do
    if inSeat(seat)(o.getPosition()) then givePriority(s) end
  end
end

-- at the end of a stock round it goes to the player after the last one to buy or sell; if nobody did, it stays
function passPriority()
  if LAST_SEAT == nil then return end
  local s = afterSeat(LAST_SEAT)
  LAST_SEAT = nil
  givePriority(s)
  broadcastToAll(seatName(s) .. " has priority.", { 1, 0.95, 0.7 })
end

-- a card leaves a deck before it is picked up, so its place is the deck's
function onObjectLeaveContainer(container, o)
  cardLifted(o, container)
  if container.type ~= "Deck" or not o.hasTag("cert") then return end
  ORIGIN[o.getGUID()] = placeAt(container.getPosition())
end

function onObjectPickUp(color, o)
  if o.getGUID() == DATA.robber then ROBBER_FROM = robberHex() ~= nil and o.getPosition() or nil end
  cardLifted(o, nil)
  if not isCertCard(o) then return end
  local guid = o.getGUID()
  if ORIGIN[guid] == nil then ORIGIN[guid] = placeAt(o.getPosition()) end
end

-- ---------------------------------------------------------------- New Game: every piece back where it began
-- Loose pieces are moved home. Decks are replaced, since their cards are scattered, and so is anything missing.
-- What the game added (settlements, roads) is removed.
PLAYERS = 4

function resetTable(done)
  local keep, spawnList = {}, {}
  for _, g in ipairs(DATA.fixed) do keep[g] = true end
  for _, s in ipairs(START) do
    local o = not s.deck and getObjectFromGUID(s.guid) or nil
    if o ~= nil then keep[s.guid] = o end
  end
  for _, o in ipairs(getObjects()) do
    if not keep[o.getGUID()] and o.type ~= "Hand" then destroyObject(o) end
  end
  STACKS, RANK, NEXT_RANK = {}, {}, 1
  HARV_FROM, OPS, HOME = {}, {}, {}
  ORIGIN, PAR, FLOATED, HELD, PEND, XFER, OP, TR, LAST_SEAT, AUC = {}, {}, {}, {}, nil, nil, nil, nil, nil, nil
  for _, id in ipairs({ "op", "tr", "sd", "mp", "au" }) do UI.setAttribute(id, "active", "false") end
  for _, s in ipairs(START) do
    local o = keep[s.guid]
    if o ~= nil then
      o.setLock(s.lock)
      if o.hasTag("private") then o.setScale({ DATA.fullCard, 1, DATA.fullCard }) end
      o.setRotation({ 0, s.ry, 0 })
      o.setPosition({ s.x, s.y, s.z })
    else
      spawnList[#spawnList + 1] = s
    end
  end
  -- carry on as soon as the last piece exists, and in any case before long
  local left, finished = #spawnList, false
  local function ready()
    if finished then return end
    finished = true
    done()
  end
  Wait.frames(function() -- deleted pieces go at the end of the frame, and free their GUIDs
    for _, s in ipairs(spawnList) do
      spawnObjectJSON({ json = s.json, callback_function = function()
        left = left - 1
        if left == 0 then ready() end
      end })
    end
    if left == 0 then ready() end
  end, 2)
  Wait.time(ready, 6)
end
