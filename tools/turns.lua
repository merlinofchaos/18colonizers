-- Whose turn it is. Included into the save after stock.lua.
-- The script keeps the turn. When every player is at the table TTS's own turn banner follows it, and its End Turn
-- button does the same as ours.
ACTIVE = { 1, 2, 3, 4 } -- the seats playing, in order round the table
TURN = nil              -- the seat whose turn it is
ACTED = false           -- has that player bought or sold this turn
BOUGHT = false          -- and have they bought
BRIBED = false          -- and have they bribed the bandit: the last action of a turn
NO_REBUY = true         -- a company sold in a stock round can't be bought back in it
SOLD = {}               -- "seat:company" for each, this stock round
CERT_SALE = true        -- a player over the certificate limit must sell on their turn of a stock round
ONE_PURCHASE = true     -- a player buys one certificate a turn
FIRST_SR = false        -- the first stock round, when nothing may be sold
NO_FIRST_SALES = true
SELL_FIRST = true       -- a turn is sell, then buy; buying ends the selling
PASSES = 0              -- consecutive passes in this stock round
NOW = nil               -- the company operating

local function active(s)
  for k, a in ipairs(ACTIVE) do if a == s then return k end end
  return nil
end

function afterSeat(s)
  local k = active(s)
  if k ~= nil then return ACTIVE[k % #ACTIVE + 1] end
  for _, a in ipairs(ACTIVE) do if a > s then return a end end
  return ACTIVE[1]
end

-- ---------------------------------------------------------------- what players are called
-- Color -> the name of whoever sits there. Kept when they leave, so a game in progress still reads properly.
-- Everything shown to people uses these; everything that compares uses colors.
NAMES = {}

function refreshNames()
  pcall(function()
    for _, p in ipairs(Player.getPlayers()) do
      if seatOfPlayer(p.color) ~= nil and p.steam_name ~= nil and p.steam_name ~= "" then NAMES[p.color] = p.steam_name end
    end
  end)
  for _, s in ipairs(DATA.seats) do showMoney(s.counter, true) end
end

-- two people with the same name are told apart by color, and so is a seat nobody has sat in
function playerName(color)
  local n = NAMES[color]
  if n == nil then return color end
  for c, other in pairs(NAMES) do if c ~= color and other == n then return color end end
  return n
end

-- for tight places
function shortName(color)
  local n = playerName(color)
  if #n <= 12 then return n end
  local cut = 11
  while cut > 1 and (n:byte(cut + 1) or 0) >= 128 and (n:byte(cut + 1) or 0) < 192 do cut = cut - 1 end -- not inside a character
  return n:sub(1, cut) .. "."
end

function seatName(s) return playerName(DATA.seats[s].color) end

-- the seats with somebody in them
function seatedSeats()
  local list = {}
  for s, seat in ipairs(DATA.seats) do
    for _, color in ipairs(getSeatedPlayers()) do
      if color == seat.color then list[#list + 1] = s end
    end
  end
  return list
end

function seatOfPlayer(color)
  for s, seat in ipairs(DATA.seats) do if seat.color == color then return s end end
  return nil
end

-- Hotseat: several seats, one person. They share a Steam account.
-- May this player act for this seat? The one sitting there may; anyone may when nobody sits there, or when one
-- person plays every seat. A click from the script itself (no player) always may.
SEAT_HEX = { White = "#E6E6E6", Brown = "#713B17", Red = "#DA1918", Orange = "#F4641D", Yellow = "#E7E52C", Green = "#31B32B", Teal = "#21B19B", Blue = "#1F87FF", Purple = "#A020F0", Pink = "#F570CE" }
function mayActFor(player, s)
  if player == nil or player.color == nil or s == nil then return true end
  local c = DATA.seats[s].color
  if player.color == c or isHotseat() then return true end
  local sitting = false
  pcall(function() for _, p in ipairs(Player.getPlayers()) do if p.color == c then sitting = true end end end)
  return not sitting
end

function isHotseat()
  local ok, result = pcall(function()
    local seen = {}
    for _, p in ipairs(Player.getPlayers()) do
      if seatOfPlayer(p.color) ~= nil and p.steam_id ~= nil and p.steam_id ~= "" then
        if seen[p.steam_id] then return true end
        seen[p.steam_id] = true
      end
    end
    return false
  end)
  return ok and result
end

-- Whether TTS's turns are used: every active player is there, and they are different people. Decided when a game
-- starts or loads and when the players really change, never in passing: seats flicker while TTS switches them.
USE_TTS = false
function decideTurns()
  local here, all = {}, true
  for _, s in ipairs(seatedSeats()) do here[s] = true end
  for _, s in ipairs(ACTIVE) do all = all and here[s] == true end
  USE_TTS = all and not isHotseat()
  ORDER_SET = nil
end

function syncTurns()
  if TURN == nil then return end
  if not USE_TTS then
    TTS_AT = nil
    if Turns.enable then Turns.enable = false end
    return
  end
  local order = activeColors()
  local key, want = table.concat(order, ","), DATA.seats[TURN].color
  -- Setting the type or order, or turning turns on, makes TTS restart the order and announce it, late. So do it
  -- only when something changed, and don't listen for a moment afterward.
  local touched = false
  if ORDER_SET ~= key or not Turns.enable then
    ORDER_SET, touched = key, true
    Turns.type, Turns.order = 2, order
    if not Turns.enable then Turns.enable = true end
  end
  -- TTS's own value can lag behind what it has just announced, so go by what we last heard or said
  if touched or TTS_AT ~= want then
    Turns.turn_color = want
    TTS_AT, touched = want, true
  end
  if touched then
    QUIET = Time.time + 1
    CHECKS = CHECKS + 1
    local mine = CHECKS
    Wait.time(function() if mine == CHECKS then checkTurns(0) end end, 1.1)
  end
end

ORDER_SET = nil -- the order TTS was last given
QUIET = 0       -- announcements before this time are echoes of our own changes
CHECKS = 0
TTS_AT = nil  -- the player TTS is on, as far as we have heard

-- once TTS has settled, make sure it ended up on the right player; if it won't, do without it
function checkTurns(tries)
  if TURN == nil or not Turns.enable or Turns.turn_color == DATA.seats[TURN].color then return end
  if tries >= 3 then
    Turns.enable = false
    broadcastToAll("TTS's turn display isn't following the game, so it is off. Use the End turn button at the top.", { 1, 0.8, 0.5 })
    return
  end
  QUIET = Time.time + 1
  TTS_AT = DATA.seats[TURN].color
  Turns.turn_color = DATA.seats[TURN].color
  local mine = CHECKS
  Wait.time(function() if mine == CHECKS then checkTurns(tries + 1) end end, 1.1)
end

function setTurn(s)
  TURN, ACTED, BOUGHT, BRIBED = s, false, false, false
  syncTurns()
  showTurn()
end

function showTurn()
  if TURN == nil then
    att("tb", "active", "false")
    return
  end
  att("tb", "active", "true")
  if refreshRobber then refreshRobber() end
  local color, r = seatName(TURN), roundIndex()
  local hex = SEAT_HEX[DATA.seats[TURN].color] or "#33506e"
  att("tb_sw", "text", "")
  att("tb_sw", "color", hex); att("tb_sw", "colors", hex .. "|" .. hex .. "|" .. hex .. "|" .. hex)
  local s, sub
  if AUC ~= nil then
    s = "Private auction · " .. color .. "'s turn"
    sub = "Bidding on " .. DATA.privates[AUC.lot].name .. ". Bid or pass in the auction panel."
    btn("tb_end", "Pass", true)
  elseif r == 1 then
    s = "Stock round · " .. color .. "'s turn"
    local p = priorityHolder()
    sub = color .. (ACTED and " has acted." or " has not acted yet.") .. " Passed in a row: " .. PASSES .. " of " .. #ACTIVE .. "." .. (p ~= nil and (" Priority: " .. seatName(p) .. ".") or "")
    btn("tb_end", ACTED and "End turn" or "Pass", true)
  else
    s = OVER and "The game is over" or "OR " .. ((r or 2) - 1) .. " · " .. (NOW ~= nil and (color .. " operates " .. company(NOW).name) or "no company to operate")
    sub = NOW ~= nil and "End the turn when its dividend is paid; the panel shows each step." or "Every company has operated."
    btn("tb_end", NOW ~= nil and "End turn" or "End OR", true)
  end
  if FIX then s, sub = "FIX MODE", "Move certificates, harvesters and privates freely; click a balance to move money. Press Done fixing when the table is right." end
  txt("tb_text", s)
  txt("tb_sub", sub)
  local u = UNDO_SR[#UNDO_SR]
  btn("tb_undo", u ~= nil and ("Undo: " .. u.what) or "Undo", u ~= nil)
  btn("tb_fix", FIX and "Done fixing" or "Fix", true)
end

-- called when a round begins: who goes first
function beginTurns()
  PASSES, NOW, OPS, SOLD = 0, nil, {}, {}
  if roundIndex() == 1 then
    setTurn(priorityHolder() or ACTIVE[1])
  else
    nextCompany()
  end
end

-- the next company to operate, its president's turn, and its panel; false if there is none
function nextCompany()
  local i = nextToOperate()
  NOW = i
  if i == nil then
    if TURN == nil then TURN = ACTIVE[1] end
    showTurn()
    return false
  end
  local p = presidentSeat(i)
  setTurn(p or TURN or ACTIVE[1])
  if p == nil then broadcastToAll(company(i).name .. " has no president in a player's area.", { 1, 0.6, 0.5 }) end
  openOperate(i)
  return true
end

function acted(s)
  if s ~= TURN and TURN ~= nil then
    broadcastToAll("Out of turn: it is " .. seatName(TURN) .. "'s turn.", { 1, 0.8, 0.5 })
  end
  PASSES = 0
  if s == TURN then ACTED = true end
  showTurn()
end

function endTurn()
  if TURN == nil or OVER then return end
  if PEND ~= nil then
    broadcastToAll("Answer the question on screen first.", { 1, 0.8, 0.5 })
    syncTurns()
    return
  end
  local color = seatName(TURN)
  if AUC ~= nil then
    auctionPass()
    syncTurns()
    return
  end
  if roundIndex() == 1 then
    local most = DATA.certLimit[tostring(PLAYERS)]
    if CERT_SALE and not FIRST_SR and not BOUGHT and most ~= nil and certCount(TURN) > most and sellableElsewhere(TURN, nil) ~= nil then
      broadcastToAll(playerName(color) .. " has " .. certCount(TURN) .. " certificates and the limit is " .. most .. ": some must be sold.", { 1, 0.8, 0.5 })
      syncTurns()
      return
    end
    if CERT_SALE and not FIRST_SR and not BOUGHT and #overSixty(TURN) > 0 then
      broadcastToAll(playerName(color) .. " holds more than 60% of " .. table.concat(overSixty(TURN), ", ") .. ", out of the yellow zone: some must be sold.", { 1, 0.8, 0.5 })
      syncTurns()
      return
    end
    if not ACTED then
      PASSES = PASSES + 1
      say(color .. " passes.")
    end
    if PASSES >= #ACTIVE then
      broadcastToAll("Everyone has passed.", { 1, 1, 1 })
      endRound()
      return
    end
    setTurn(afterSeat(TURN))
    return
  end
  if NOW ~= nil then
    local t = getObjectFromGUID(company(NOW).token)
    local key = stackOf(company(NOW).token)
    local gone = key == nil or DATA.cells[tonumber(key)].bankrupt
    if not gone and t ~= nil and not isFlipped(t) then
      broadcastToAll(company(NOW).name .. " hasn't paid a dividend yet, or paid nothing. Use Pay in its panel.", { 1, 0.8, 0.5 })
      syncTurns() -- TTS has already moved on, so bring it back
      return
    end
  end
  if NOW ~= nil and stackOf(company(NOW).token) ~= nil then
    local why = turnProblem(NOW)
    if why ~= nil then
      broadcastToAll(why, { 1, 0.8, 0.5 })
      syncTurns()
      return
    end
  end
  afterCompany()
end

function afterCompany()
  if not nextCompany() then endRound() end
end

-- ends the turn, and says so if our own part of it was slow
function timedEndTurn()
  local t0 = os.clock()
  endTurn()
  local took = os.clock() - t0
  if took > 0.25 then say(string.format("(Ending the turn took the script %.1f seconds.)", took), { 0.6, 0.6, 0.6 }) end
end

function tbClick(player)
  -- the panel is shared: only the player whose turn it is may end it (the script may always)
  if player ~= nil and not mayActFor(player, TURN) then
    broadcastToAll("It is " .. seatName(TURN) .. "'s turn.", { 1, 0.8, 0.5 })
    return
  end
  if AUC == nil and TURN ~= nil and PEND == nil and roundIndex() == 1 then
    local turn, passes = TURN, PASSES
    checkpoint(seatName(TURN) .. (ACTED and " ending the turn" or " passing"))
    timedEndTurn()
    if TURN == turn and PASSES == passes and roundIndex() == 1 then dropCheckpoint() end -- refused
    return
  end
  if AUC == nil and roundIndex() ~= 1 then clearUndo() end
  timedEndTurn()
end

-- TTS announced a turn. It is someone pressing End Turn only if it goes from the player whose turn it is to the
-- next one, and isn't an echo of something we did.
function onPlayerTurn(player, previous)
  if player ~= nil and Time.time >= QUIET then TTS_AT = player.color end
  if TURN == nil or player == nil or previous == nil or Time.time < QUIET then return end
  if previous.color == DATA.seats[TURN].color and player.color == DATA.seats[afterSeat(TURN)].color then
    timedEndTurn()
  end
  syncTurns()
end

-- people coming and going: look again once it has been quiet for a while
ROSTER = 0
function rosterChanged()
  if TURN == nil then return end
  ROSTER = ROSTER + 1
  local mine = ROSTER
  Wait.time(function()
    if mine ~= ROSTER then return end
    local before = USE_TTS
    decideTurns()
    if USE_TTS == before then ORDER_SET = table.concat(activeColors(), ",") else syncTurns() end
  end, 3)
end

function activeColors()
  local list = {}
  for _, s in ipairs(ACTIVE) do list[#list + 1] = DATA.seats[s].color end
  return list
end

function onPlayerChangeColor()
  Wait.time(function()
    refreshNames()
    showTurn()
  end, 1)
  rosterChanged()
end
function onPlayerDisconnect() rosterChanged() end
