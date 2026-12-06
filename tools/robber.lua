-- The bandit, a variant (rules section 13). Included into the save after harvest.lua.
--   On a player's stock round turn (not the first stock round) they may bribe the bandit, or raise their bribe,
--   to any higher total; the money is set aside with the bank. At the end of the stock round the highest bribe
--   is spent, the others are paid back (a tie goes to whoever reached it first), and the winner moves the piece by
--   hand. The hex under it produces nothing: harvesting is by hand, so the panels only say which hex that is.
ROBBER_ON = false
BRIBES = {}   -- { { s = seat, n = total, t = order } }: plain lists, for the save
BRIBE_PICK = 0
local ORDER = 0

function bribeOf(s)
  for _, b in ipairs(BRIBES) do if b.s == s then return b.n end end
  return 0
end

local function highest()
  local best = nil
  for _, b in ipairs(BRIBES) do
    if best == nil or b.n > best.n or (b.n == best.n and b.t < best.t) then best = b end
  end
  return best
end

-- may the player whose turn it is bribe now?
function bribingOpen()
  return ROBBER_ON and AUC == nil and not OVER and TURN ~= nil and roundIndex() == 1 and not FIRST_SR
end

-- the hex the bandit stands on: its index in the deal, and its good; nil when it is off the island
function robberHex()
  local r = getObjectFromGUID(DATA.robber)
  if r == nil then return nil end
  local p, a, b = r.getPosition(), DATA.spots[1], DATA.spots[2]
  local d = (a.x - b.x) ^ 2 + (a.z - b.z) ^ 2
  for i, guid in ipairs(DATA.hexes) do
    local o = getObjectFromGUID(guid)
    if o ~= nil then
      local q = o.getPosition()
      if (p.x - q.x) ^ 2 + (p.z - q.z) ^ 2 < d * 0.2 then return i, o.getName() end
    end
  end
  return nil
end

function robberNote()
  if not ROBBER_ON then return "" end
  local i, name = robberHex()
  return i ~= nil and ("The bandit is on a " .. name:lower() .. " hex: it produces nothing.") or ""
end

function bribe()
  if not bribingOpen() then return end
  local s, seat = TURN, DATA.seats[TURN]
  local mine = bribeOf(s)
  local top = highest()
  local total = math.max(mine + 1, top and top.n + 5 or 5) + BRIBE_PICK
  if total - mine > counterValue(seat.counter) then return end
  checkpoint(seatName(s) .. " bribing the bandit")
  transfer(seat.counter, "bank", total - mine)
  ORDER = ORDER + 1
  local kept = {}
  for _, b in ipairs(BRIBES) do if b.s ~= s then kept[#kept + 1] = b end end
  kept[#kept + 1] = { s = s, n = total, t = ORDER }
  BRIBES, BRIBE_PICK = kept, 0
  LAST_SEAT = s -- a bribe is an action: priority goes to the player after the last to buy, sell or bribe
  BRIBED = true -- and the last of the turn: no buying or selling after it
  acted(s)      -- nor is ending the turn after it a pass
  say(seatName(s) .. (mine > 0 and (" raises their bribe for the bandit from $" .. mine .. " to $") or " bribes the bandit: $") .. total .. ".", { 0.85, 0.85, 0.95 })
  refreshRobber()
  refreshMoney()
end

-- the end of a stock round: the highest bribe is spent, the others come back
function settleBribes()
  local win = highest()
  if win == nil then return end
  local back = {}
  for _, b in ipairs(BRIBES) do
    if b ~= win then
      transfer("bank", DATA.seats[b.s].counter, b.n)
      back[#back + 1] = seatName(b.s) .. "'s $" .. b.n
    end
  end
  BRIBES, BRIBE_PICK = {}, 0
  broadcastToAll(seatName(win.s) .. " wins the bandit for $" .. win.n .. (#back > 0 and ("; " .. table.concat(back, " and ") .. " come back") or ", unopposed")
    .. ". " .. seatName(win.s) .. ": move the bandit to any hex, or leave it; then take one good of your choice from a company with a marker in a settlement touching that hex, if any holds goods, and give it to any started company: your own, or anyone's but the one robbed (use the two charters' goods buttons).", { 0.85, 0.85, 0.95 })
  refreshRobber()
end

function refreshRobber()
  local open = bribingOpen()
  UI.setAttribute("rb", "active", open and "true" or "false")
  if not open then return end
  local s, top = TURN, highest()
  local mine = bribeOf(s)
  local least = math.max(mine + 1, top and top.n + 5 or 5)
  local room = counterValue(DATA.seats[s].counter) + mine
  BRIBE_PICK = math.max(0, math.min(BRIBE_PICK, room - least))
  BRIBE_PICK = BRIBE_PICK - BRIBE_PICK % 5
  local list = {}
  for _, b in ipairs(BRIBES) do list[#list + 1] = shortName(DATA.seats[b.s].color) .. " $" .. b.n end
  txt("rb_title", "Bandit (variant)")
  txt("rb_help", "At the end of this stock round the highest bribe moves the bandit; the others are returned. A bribe ends your turn.")
  table.sort(BRIBES, function(x, y) return x.n > y.n end)
  for k = 1, 5 do
    local b = BRIBES[k]
    att("rb_bid_" .. k, "active", (b ~= nil or k == 1) and "true" or "false")
    att("rb_bid_" .. k, "text", b ~= nil and (shortName(DATA.seats[b.s].color) .. " $" .. b.n .. (k == 1 and " · highest" or "")) or "no bribe yet")
    att("rb_bid_" .. k, "textColor", b ~= nil and k == 1 and "#dce8f6" or "#8fa3b8")
  end
  txt("rb_where", robberNote() ~= "" and robberNote() or "The bandit is off the island.")
  txt("rb_cash", seatName(s) .. " has $" .. counterValue(DATA.seats[s].counter) .. (mine > 0 and (", and $" .. mine .. " set aside") or ""))
  btn("rb_go", (mine > 0 and "Raise to $" or "Bribe $") .. (least + BRIBE_PICK), least + BRIBE_PICK <= room)
  btn("rb_up", "+5", least + BRIBE_PICK + 5 <= room)
  btn("rb_dn", "-5", BRIBE_PICK > 0)
end

function rbClick(player, value, id)
  if not mayActFor(player, TURN) then broadcastToAll("It is " .. seatName(TURN) .. "'s turn.", { 1, 0.8, 0.5 }) return end
  if id == "rb_go" then bribe()
  elseif id == "rb_up" then BRIBE_PICK = BRIBE_PICK + 5
  elseif id == "rb_dn" then BRIBE_PICK = math.max(0, BRIBE_PICK - 5) end
  refreshRobber()
end

-- the variant, switched on the New Game plate: the piece comes out, or goes away
function toggleRobber()
  ROBBER_ON = not ROBBER_ON
  if not ROBBER_ON and #BRIBES > 0 then
    for _, b in ipairs(BRIBES) do transfer("bank", DATA.seats[b.s].counter, b.n) end
    BRIBES = {}
  end
  placeRobber()
  broadcastToAll("The bandit variant is " .. (ROBBER_ON and "on" or "off") .. ".", { 0.85, 0.85, 0.95 })
  buildButtons()
  refreshRobber()
end

function placeRobber()
  local r = getObjectFromGUID(DATA.robber)
  if r == nil then return end
  local at = ROBBER_ON and DATA.robberHome or DATA.robberAway
  r.setPosition({ at.x, at.y, at.z })
  r.setRotation({ 0, 0, 0 })
end
