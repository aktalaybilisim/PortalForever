local ADDON, ns = ...
local L = ns.L
local P = ns.Parser

-- The service: chat watch, customer queue, invites, whispers, trades, tips and the next action of the big button.
local Core = {}
ns.Core = Core

local db
local queue = {}          -- customers in the order they asked
Core.queue = queue
local lastInvite = {}     -- lower-case name -> GetTime() of the last invite
local trade               -- the open trade: { entry, name, money, water, food }
local lastAd
local lastPortalAd -- the open-portal advert: its own 10 s pause
local lastYell -- the advert yelled (right click on the horn): its own 30 s pause

local STATS_DEFAULT = { portals = 0, gold = 0, customers = 0, water = 0, food = 0, day = "", today = {} }
local TODAY_DEFAULT = { portals = 0, gold = 0, customers = 0, water = 0, food = 0 }

local WATER_SET, FOOD_SET = {}, {}
for _, id in ipairs(ns.WATER_ITEMS) do WATER_SET[id] = true end
for _, id in ipairs(ns.FOOD_ITEMS) do FOOD_SET[id] = true end

-- ---------------------------------------------------------------------------------------------
-- Small helpers

-- To the Portal chat window while it is open (and the main chat too with db.chatKeep), else the main chat.
local function Print(msg)
	local line = "|cff69ccf0Portal Forever:|r " .. ns.T(tostring(msg))
	local tab = ns.chatFrame
	if tab then tab:AddMessage(line) end
	if not tab or (db and db.chatKeep) then
		local f = DEFAULT_CHAT_FRAME or ChatFrame1
		if f and f ~= tab then f:AddMessage(line) end
	end
end
ns.Print = Print

-- Action log: every call the game may restrict (invite, removal, trade, whisper, map pin, chat tabs, the secure
-- buttons), with the time. Kept in the saved settings (the last LOG_MAX lines, in
-- WTF\Account\<account>\SavedVariables\PortalForever.lua after a /reload or logout), shown with /pf log. When the game
-- blocks a call, the lines just before it say what the addon was doing.
local LOG_MAX = 400
local function log(msg)
	if not db then return end
	if type(db.log) ~= "table" then db.log = {} end
	local clock = (date and date("%H:%M:%S")) or (os and os.date and os.date("%H:%M:%S")) or "?"
	-- links, icons and colour codes as plain text: a line cut short must not break the chat window
	local text = tostring(msg):gsub("|H.-|h(.-)|h", "%1"):gsub("|A.-|a", ""):gsub("|T.-|t", "")
		:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|", "/")
	db.log[#db.log + 1] = clock .. " " .. text
	while #db.log > LOG_MAX do table.remove(db.log, 1) end
end
Core.log = log

local function copyDefaults(dst, src)
	for k, v in pairs(src) do
		if type(v) == "table" then
			if type(dst[k]) ~= "table" then dst[k] = {} end
			copyDefaults(dst[k], v)
		elseif dst[k] == nil then
			dst[k] = v
		end
	end
end

local function now() return GetTime() end

local function playSound()
	if not (db.sound and PlaySound) then return end
	pcall(PlaySound, (SOUNDKIT and SOUNDKIT.TELL_MESSAGE) or 3081)
end

-- A big line in the middle of the screen (raid warning style): a new request, or the city a player named later.
local function alert(msg)
	if not db.screenAlert then return end
	msg = ns.T(tostring(msg))
	if RaidNotice_AddMessage and RaidWarningFrame then
		local info = (ChatTypeInfo and ChatTypeInfo["RAID_WARNING"]) or { r = 1, g = 0.82, b = 0 }
		if pcall(RaidNotice_AddMessage, RaidWarningFrame, msg, info) then return end
	end
	if UIErrorsFrame then UIErrorsFrame:AddMessage(msg, 1, 0.82, 0) end
end
Core.alert = alert

function Core.money(copper)
	copper = math.floor(tonumber(copper) or 0)
	local g, s, c = math.floor(copper / 10000), math.floor(copper / 100) % 100, copper % 100
	local parts = {}
	if g > 0 then parts[#parts + 1] = g .. "g" end
	if s > 0 then parts[#parts + 1] = s .. "s" end
	if c > 0 or #parts == 0 then parts[#parts + 1] = c .. "c" end
	return table.concat(parts, " ")
end

-- ---------------------------------------------------------------------------------------------
-- Names. Chat gives "Name-Realm" (or "First Surname" on Forever); UnitName gives the surname where Classic gives the
-- realm. A customer is found by the full lower-case name first, then by the first word alone.

local function plain(name)
	if type(name) ~= "string" or name == "" then return nil end
	if Ambiguate then
		local ok, n = pcall(Ambiguate, name, "none")
		if ok and type(n) == "string" and n ~= "" then name = n end
	end
	return name
end

local function keyOf(name)
	name = plain(name)
	return name and name:lower() or nil
end

local function firstOf(key)
	if type(key) ~= "string" then return nil end
	return key:match("^[^ %-]+") or key
end

local function fullName(first, second)
	if type(first) ~= "string" or first == "" then return nil end
	local realm = GetRealmName and GetRealmName() or nil
	if type(second) == "string" and second ~= "" and second ~= realm and not second:find("-", 1, true) then
		return first .. " " .. second
	end
	return first
end

local function unitKeys(unit)
	local keys = {}
	local ok, first, second = pcall(UnitName, unit)
	if ok and type(first) == "string" and first ~= "" then
		keys[#keys + 1] = first:lower()
		local f = fullName(first, second)
		if f then keys[#keys + 1] = f:lower() end
		if type(second) == "string" and second ~= "" then keys[#keys + 1] = (first .. "-" .. second):lower() end
	end
	if GetUnitName then
		local ok2, n = pcall(GetUnitName, unit, true)
		if ok2 and type(n) == "string" then keys[#keys + 1] = n:lower() end
	end
	return keys
end

local function isMe(name)
	local key = keyOf(name)
	if not key then return false end
	for _, k in ipairs(unitKeys("player")) do
		if k == key then return true end
	end
	return false
end

-- ---------------------------------------------------------------------------------------------
-- Group

local function inGroup() return IsInGroup and IsInGroup() or false end
local function inRaid() return IsInRaid and IsInRaid() or false end
local function groupSize() return math.max((GetNumGroupMembers and GetNumGroupMembers()) or 0, 1) end

local function groupUnits()
	local list = {}
	if inRaid() then
		for i = 1, (GetNumGroupMembers and GetNumGroupMembers() or 0) do
			local u = "raid" .. i
			if UnitExists(u) and not UnitIsUnit(u, "player") then list[#list + 1] = u end
		end
	else
		for i = 1, 4 do
			local u = "party" .. i
			if UnitExists(u) then list[#list + 1] = u end
		end
	end
	return list
end

local function canInvite()
	if not inGroup() then return true end
	if UnitIsGroupLeader and UnitIsGroupLeader("player") then return true end
	if inRaid() and UnitIsGroupAssistant and UnitIsGroupAssistant("player") then return true end
	return false
end

local function pendingInvites()
	local n = 0
	for _, e in ipairs(queue) do
		if e.state == "invited" then n = n + 1 end
	end
	return n
end

local function roomLeft()
	local cap = inRaid() and 40 or 5
	return cap - groupSize() - pendingInvites()
end

-- The group unit of an entry, or nil when the player is not in our group.
function Core.unitFor(e, units)
	units = units or groupUnits()
	for _, u in ipairs(units) do
		for _, k in ipairs(unitKeys(u)) do
			if k == e.key then return u end
		end
	end
	for _, u in ipairs(units) do
		for _, k in ipairs(unitKeys(u)) do
			if firstOf(k) == e.first then return u end
		end
	end
	return nil
end

function Core.findByName(name)
	local key = keyOf(name)
	if not key then return nil end
	for _, e in ipairs(queue) do
		if e.key == key then return e end
	end
	local first = firstOf(key)
	for _, e in ipairs(queue) do
		if e.first == first then return e end
	end
	return nil
end

-- The row of who wrote a chat line. The chat gives the realm of a player from another one, so "Ali" and "Ali-Realm" are
-- two players there, and so are two surnames; only a first name alone may be short for the whole name.
function Core.rowOf(sender)
	local e, key = Core.findByName(sender), keyOf(sender)
	if not e or e.key == key then return e end
	if key:find("-", 1, true) or e.key:find("-", 1, true) or not (key == firstOf(key) or e.key == e.first) then return nil end
	return e
end

local function removeEntry(e)
	for i = #queue, 1, -1 do
		if queue[i] == e then table.remove(queue, i) end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Spells and bags

local function spellKnown(id)
	local calls = { IsSpellKnown, IsPlayerSpell, C_SpellBook and C_SpellBook.IsSpellKnown }
	for i = 1, 3 do
		local fn = calls[i]
		if fn then
			local ok, v = pcall(fn, id)
			if ok and v then return true end
		end
	end
	return false
end
Core.spellKnown = spellKnown

function Core.spellName(id)
	if C_Spell and C_Spell.GetSpellName then
		local ok, n = pcall(C_Spell.GetSpellName, id)
		if ok and type(n) == "string" then return n end
	end
	if GetSpellInfo then
		local ok, n = pcall(GetSpellInfo, id)
		if ok and type(n) == "string" then return n end
	end
	return nil
end

-- The highest known rank of a conjure spell, or nil.
function Core.knownRank(list)
	for i = #list, 1, -1 do
		if spellKnown(list[i]) then return list[i], i end
	end
	return nil
end

-- Conjured water and food have a level requirement (ns.CONJURE_LEVELS, the same for the item and the spell rank
-- that makes it): a level 45 player cannot drink level 55 water. The rank a player of this level can use (the top
-- one when the level is unknown).
function Core.levelRank(level)
	level = tonumber(level)
	if not level then return #ns.CONJURE_LEVELS end
	local rank = 1
	for r, need in ipairs(ns.CONJURE_LEVELS) do
		if need <= level then rank = r end
	end
	return rank
end

-- The items of a list (ns.WATER_ITEMS / ns.FOOD_ITEMS, best first) that a player of this level can use, best first.
-- The same table every time for the same list and rank: the trade code tells stacks apart by their list.
local usableCache = {}
-- Nothing below the best rank we conjure for their level: a level 60 player is not given level 45 water left in the
-- bags when we make level 55 (the bar conjures it instead). With no conjure spell for that level, any rank they can use.
function Core.usableItems(items, level)
	local rank = Core.levelRank(level)
	local spells = (items == ns.WATER_ITEMS and ns.CONJURE_WATER) or (items == ns.FOOD_ITEMS and ns.CONJURE_FOOD) or nil
	local floor = spells and select(2, Core.conjureFor(spells, level)) or 1
	local key = rank * 100 + floor
	usableCache[items] = usableCache[items] or {}
	local list = usableCache[items][key]
	if not list then
		list = {}
		for i, id in ipairs(items) do
			local r = #items + 1 - i
			if r <= rank and r >= floor then list[#list + 1] = id end
		end
		usableCache[items][key] = list
	end
	return list
end

-- The conjure spell for a player of this level: the highest rank we know that they can still use, or nil.
function Core.conjureFor(spells, level)
	local top = Core.levelRank(level)
	for i = math.min(top, #spells), 1, -1 do
		if spellKnown(spells[i]) then return spells[i], i end
	end
	return nil
end

-- The customer's level: what they said ("lvl 45"), else the game's when they are in our group, else nil.
function Core.levelOf(e, unit)
	if not e and not unit then return nil end
	if e and e.level then return e.level end
	unit = unit or (e and (e.unit or Core.unitFor(e)))
	if not (unit and UnitLevel) then return nil end
	local ok, level = pcall(UnitLevel, unit)
	if not ok or (issecretvalue and issecretvalue(level)) then return nil end
	level = tonumber(level)
	if level and level > 0 then return level end
	return nil
end

-- {conj}: " + lvl 55 water & food" from the highest conjure ranks known, only for what we sell ("" for neither).
function Core.conjText()
	local _, wi = Core.knownRank(ns.CONJURE_WATER)
	local _, fi = Core.knownRank(ns.CONJURE_FOOD)
	local w = db.sellWater and wi and ns.CONJURE_LEVELS[wi]
	local f = db.sellFood and fi and ns.CONJURE_LEVELS[fi]
	if w and f then
		if w == f then return string.format(" + lvl %d water & food", w) end
		return string.format(" + lvl %d water & lvl %d food", w, f)
	end
	if w then return string.format(" + lvl %d water", w) end
	if f then return string.format(" + lvl %d food", f) end
	return ""
end

-- Destinations whose portal we know: set and ordered list.
function Core.knownDests()
	local set, list = {}, {}
	for _, code in ipairs(ns.DEST_ORDER) do
		if spellKnown(ns.DEST[code].portal) then
			set[code] = true
			list[#list + 1] = code
		end
	end
	return set, list
end

-- Rune of Portals in the bags (every portal uses one).
function Core.runeCount()
	local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
	if not fn then return 0 end
	local ok, n = pcall(fn, ns.RUNE_PORTALS)
	return ok and tonumber(n) or 0
end

-- Can a portal we know be cast right now as far as reagents go? WoW Forever's Legacy talent Reagent Economy removes
-- the Rune of Portals cost, so the rune count alone is not the answer: the game's own check is (it also says no when
-- the talent stops working after a death, until a relog). "No mana" still counts as yes: that is not a reagent.
local function spellUsable(id)
	local fns = { C_Spell and C_Spell.IsSpellUsable, IsUsableSpell }
	for i = 1, 2 do
		local fn = fns[i]
		if fn then
			local ok, usable, noMana = pcall(fn, id)
			if ok and (usable ~= nil or noMana ~= nil) then return usable and true or false, noMana and true or false end
		end
	end
	return nil
end

local freeSeen -- portals were castable with no rune this session (the talent works, or worked)
function Core.reagentFree()
	if Core.runeCount() > 0 then return false end
	local _, list = Core.knownDests()
	for _, code in ipairs(list) do
		local usable, noMana = spellUsable(ns.DEST[code].portal)
		if usable or noMana then
			freeSeen = true
			return true
		end
	end
	return false
end
function Core.freeSeen() return freeSeen and true or false end

-- A portal can be opened: runes in the bags, or portals that need none.
function Core.portalReady() return Core.runeCount() > 0 or Core.reagentFree() end

-- Portals on sale right now: switched on, and a portal can be opened.
function Core.portalsOn() return db.sellPortals and Core.portalReady() end

-- What the parser may accept: our portals while portals are on sale, nothing otherwise.
-- The portals a request may ask for: the known ones, but not the city we stand in. Trade chat is shared by the
-- capitals, so "port to UC" read while we are in Undercity comes from someone in another city, and a portal here
-- takes nobody there: such a request is left alone (water or food in the same line is still taken).
local function parseKnown()
	if not Core.portalsOn() then return {} end
	local set = Core.knownDests()
	local here = Core.currentCity()
	if not (here and set[here]) then return set end
	local out = {}
	for code in pairs(set) do
		if code ~= here then out[code] = true end
	end
	return out
end

-- Few runes left: every drop to RUNE_WARN or below is said in chat and on screen, with a sound; 0 also stops the
-- portal requests, unless the portals need no rune (Legacy talent Reagent Economy). Checked when the bags change, at
-- login, and after a death (the talent stops working after one, until a relog).
local lastRunes, lastFree, runesReady
local function runeWarning(msg, screen)
	log(msg)
	Print("|cffff4040" .. msg .. "|r")
	alert(screen)
	playSound()
end
function Core.checkRunes()
	if not db or not runesReady then return end -- the bags read empty for a moment at login
	local n = Core.runeCount()
	local free = n == 0 and Core.reagentFree()
	-- a mage who knows no portal yet (below level 40) sells none: no rune warnings for them
	local selling = db.enabled and db.sellPortals and #select(2, Core.knownDests()) > 0
	if n == 0 and free then
		if lastFree ~= true and selling then
			local msg = L("Rune of Portals yok ama portallar rün istemiyor (Reagent Economy): portal satışı sürüyor.",
				"No Rune of Portals, but the portals need none (Reagent Economy): portal sales go on.")
			log(msg)
			Print("|cff40ff40" .. msg .. "|r")
		end
	elseif n == 0 and lastFree == true then
		if selling then
			runeWarning(L("Portallar yine rün istiyor! (Reagent Economy ölünce bozuluyor, relog düzeltir.) Portal istekleri alınmıyor.",
				"The portals need runes again! (Reagent Economy breaks on death; a relog fixes it.) Portal requests are not taken."),
				L("Portallar yine rün istiyor!", "The portals need runes again!"))
		end
	elseif (lastRunes == nil or n < lastRunes) and n <= ns.RUNE_WARN and selling then
		runeWarning(n == 0 and L("Rune of Portals bitti! Portal istekleri alınmıyor, reklam gönderilmiyor.",
				"Out of Rune of Portals! Portal requests are not taken, no advert is sent.")
			or string.format(L("Rune of Portals azaldı: %d kaldı.", "Rune of Portals running low: %d left."), n),
			n == 0 and L("Rune of Portals bitti!", "Out of Rune of Portals!")
			or string.format(L("Rune of Portals: %d kaldı", "Rune of Portals: %d left"), n))
	end
	lastFree = n == 0 and free or nil
	lastRunes = n
end

-- The capital we stand in (its code), or nil.
function Core.currentCity()
	if C_Map and C_Map.GetBestMapForUnit then
		local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
		if ok and id then
			for code, d in pairs(ns.DEST) do
				if d.map == id then return code end
			end
		end
	end
	local fn = GetRealZoneText or GetZoneText
	if fn then
		local ok, z = pcall(fn)
		if ok and type(z) == "string" then
			z = z:lower()
			for code, d in pairs(ns.DEST) do
				if d.name:lower() == z then return code end
			end
		end
	end
	return nil
end

-- The portals worth offering here: the known ones without the city we stand in (nobody in Undercity needs a portal
-- to Undercity). When that leaves nothing, all known ones.
-- all = every known portal (for a stuck player somewhere else).
function Core.offerDests(all)
	local _, list = Core.knownDests()
	if all then return list end
	local here = Core.currentCity()
	local out = {}
	for _, code in ipairs(list) do
		if code ~= here then out[#out + 1] = code end
	end
	if #out == 0 then return list end
	return out
end

-- "Org / TB" (full = "Orgrimmar / Thunder Bluff") for the {dests} token.
function Core.destList(full, all)
	local out = {}
	for _, code in ipairs(Core.offerDests(all)) do out[#out + 1] = full and ns.DEST[code].name or ns.DEST[code].short end
	if #out == 0 then return L("(henüz portal öğrenilmedi)", "(no portals learned yet)") end
	return table.concat(out, " / ")
end

local NUM_BAGS = NUM_BAG_SLOTS or 4
local numSlots = (C_Container and C_Container.GetContainerNumSlots) or GetContainerNumSlots
local itemIdAt = (C_Container and C_Container.GetContainerItemID) or GetContainerItemID
local pickup = (C_Container and C_Container.PickupContainerItem) or PickupContainerItem

local function slotCount(bag, slot)
	if C_Container and C_Container.GetContainerItemInfo then
		local ok, info = pcall(C_Container.GetContainerItemInfo, bag, slot)
		if ok and type(info) == "table" then return info.stackCount or 1, info.isLocked end
		return 0
	end
	if GetContainerItemInfo then
		local ok, _, count, locked = pcall(GetContainerItemInfo, bag, slot)
		if ok then return count or 0, locked end
	end
	return 0
end

-- Bag stacks of the given items: best item first, then bigger stacks first.
function Core.findStacks(ids)
	local rank = {}
	for i, id in ipairs(ids) do rank[id] = i end
	local found = {}
	if not (numSlots and itemIdAt) then return found end
	for bag = 0, NUM_BAGS do
		local ok, n = pcall(numSlots, bag)
		for slot = 1, (ok and n or 0) do
			local ok2, id = pcall(itemIdAt, bag, slot)
			if ok2 and id and rank[id] then
				local count, locked = slotCount(bag, slot)
				if not locked and count > 0 then
					found[#found + 1] = { bag = bag, slot = slot, id = id, count = count, rank = rank[id] }
				end
			end
		end
	end
	table.sort(found, function(a, b)
		if a.rank ~= b.rank then return a.rank < b.rank end
		return a.count > b.count
	end)
	return found
end

function Core.countItems(ids)
	local total = 0
	for _, s in ipairs(Core.findStacks(ids)) do total = total + s.count end
	return total
end

-- A WoW Forever item known only by name: its item ID, found in the bags and then kept (in db.items), or nil.
local itemIds = {}
Core.notInBags = {} -- name -> true: looked for and not found. Until the bags change (BAG_UPDATE_DELAYED)
local function itemIdByName(name)
	if itemIds[name] then return itemIds[name] end
	if db and type(db.items) == "table" and tonumber(db.items[name]) then
		itemIds[name] = tonumber(db.items[name])
		return itemIds[name]
	end
	local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if Core.notInBags[name] or not (numSlots and itemIdAt and getInfo) then return nil end
	local want = name:lower()
	local read, late = false, false -- the bags read empty at login, and a name comes late: neither is a "not found"
	for bag = 0, NUM_BAGS do
		local ok, n = pcall(numSlots, bag)
		for slot = 1, (ok and n or 0) do
			local ok2, id = pcall(itemIdAt, bag, slot)
			if ok2 and id then
				local ok3, found = pcall(getInfo, id)
				if ok3 and type(found) == "string" then read = true else late = true end
				if ok3 and type(found) == "string" and found:lower() == want then
					itemIds[name] = id
					if db then
						db.items = type(db.items) == "table" and db.items or {}
						db.items[name] = id
					end
					return id
				end
			end
		end
	end
	if read and not late then Core.notInBags[name] = true end
	return nil
end

local function namedCount(name)
	local id = itemIdByName(name)
	return id and Core.countItems({ id }) or 0
end

local function namedIcon(name, fallback)
	local id = itemIdByName(name)
	local fn = (C_Item and C_Item.GetItemIconByID) or GetItemIcon
	if id and fn then
		local ok, icon = pcall(fn, id)
		if ok and icon then return icon end
	end
	return fallback
end

-- For the secure button: "item:12345" once the ID is known, the name before.
local function namedItem(name)
	local id = itemIdByName(name)
	return id and ("item:" .. id) or name
end

-- Scroll of Liminal Passage (to a stuck player) and Scroll of Khadgar's Unlocking (lockboxes).
function Core.scrollCount() return namedCount(ns.SCROLL_NAME) end
function Core.scrollIcon() return namedIcon(ns.SCROLL_NAME, ns.ICON_SCROLL) end
function Core.unlockCount() return namedCount(ns.UNLOCK_NAME) end
function Core.unlockIcon() return namedIcon(ns.UNLOCK_NAME, ns.ICON_UNLOCK) end

-- Lockboxes are offered only with an unlocking scroll in the bags.
function Core.lockboxOn() return db.sellLockbox and Core.unlockCount() > 0 end

-- ---------------------------------------------------------------------------------------------
-- Where a group member is

local function unitMap(unit)
	if not (unit and C_Map and C_Map.GetBestMapForUnit) then return nil end
	local ok, id = pcall(C_Map.GetBestMapForUnit, unit)
	return ok and id or nil
end

-- The zone name of a group member, or nil.
function Core.zoneOf(unit)
	local id = unitMap(unit)
	if not (id and C_Map.GetMapInfo) then return nil end
	local ok, info = pcall(C_Map.GetMapInfo, id)
	return ok and type(info) == "table" and info.name or nil
end

-- CheckInteractDistance on a group member: the game blocks it in combat (since 10.2.0, friendly units), which shows
-- as ADDON_ACTION_BLOCKED UNKNOWN() once a second from the ticker. In combat it is not called: nil, unknown.
local function interactDistance(unit, index)
	if not (unit and CheckInteractDistance) then return nil end
	if InCombatLockdown and InCombatLockdown() then return nil end
	local ok, near = pcall(CheckInteractDistance, unit, index)
	if not ok or (issecretvalue and issecretvalue(near)) then return nil end
	return near
end

-- Is this customer next to us (within about 28 yards), or at least in our zone?
function Core.isNear(e)
	local unit = e and e.unit
	if not (unit and UnitExists and UnitExists(unit)) then return false end
	if interactDistance(unit, 4) then return true end
	local mine, theirs = unitMap("player"), unitMap(unit)
	if issecretvalue and (issecretvalue(mine) or issecretvalue(theirs)) then return false end
	return mine ~= nil and mine == theirs
end

-- A customer in our group who is somewhere else. Trade chat is shared by the capitals, so a request read in
-- Orgrimmar may come from Undercity, and a portal opened here is of no use to them (and costs a rune). Only what the
-- game tells counts: not next to us, not in sight, and on another map than ours. Unknown: not away. A stuck customer
-- we go to (remote) has steps of their own.
function Core.isAway(e)
	local unit = e and e.unit
	if not unit or e.remote or e.state ~= "grouped" then return false end
	if not (UnitExists and UnitExists(unit)) then return false end
	if interactDistance(unit, 4) then return false end
	if UnitIsVisible then
		local ok, seen = pcall(UnitIsVisible, unit)
		if ok and not (issecretvalue and issecretvalue(seen)) and seen then return false end
	end
	local mine, theirs = unitMap("player"), unitMap(unit)
	if issecretvalue and (issecretvalue(mine) or issecretvalue(theirs)) then return false end
	if type(mine) ~= "number" or type(theirs) ~= "number" then return false end
	return mine ~= theirs
end

-- A map pin link to where we stand ("[Map Pin Location]"): a click on it in chat puts the pin on the other
-- player's map. Made through the game's own user waypoint, so the link is the one the game writes; the player's own
-- pin is put back after. nil when the position cannot be read (inside an instance, or kept secret).
function Core.mapPinLink()
	if not (C_Map and C_Map.GetPlayerMapPosition and C_Map.SetUserWaypoint and C_Map.GetUserWaypointHyperlink and UiMapPoint) then
		return nil
	end
	local id = unitMap("player")
	if not id then return nil end
	local ok, pos = pcall(C_Map.GetPlayerMapPosition, id, "player")
	if not ok or not pos or not pos.GetXY then return nil end
	local ok2, x, y = pcall(pos.GetXY, pos)
	if not ok2 or (issecretvalue and (issecretvalue(x) or issecretvalue(y))) or type(x) ~= "number" or type(y) ~= "number" then
		return nil
	end
	local mine = C_Map.HasUserWaypoint and C_Map.HasUserWaypoint() and C_Map.GetUserWaypoint and C_Map.GetUserWaypoint()
	local okPoint, point = pcall(UiMapPoint.CreateFromCoordinates, id, x, y)
	log(L("Harita pini: SetUserWaypoint", "Map pin: SetUserWaypoint"))
	if not okPoint or not point or not pcall(C_Map.SetUserWaypoint, point) then return nil end
	local ok3, link = pcall(C_Map.GetUserWaypointHyperlink)
	if mine then pcall(C_Map.SetUserWaypoint, mine) elseif C_Map.ClearUserWaypoint then pcall(C_Map.ClearUserWaypoint) end
	return ok3 and type(link) == "string" and link ~= "" and link or nil
end

local function resting()
	if not IsResting then return true end
	local ok, r = pcall(IsResting)
	return not ok or r and true or false
end
Core.resting = resting

-- ---------------------------------------------------------------------------------------------
-- Chat out. Whispers and group lines go through a small queue (one every 0.6 s) so a busy minute never floods.
-- Public lines (the advert) are sent straight from the click, since the game wants a click for those.

local outbox, pumping = {}, false

local function chatLocked()
	local lock = C_ChatInfo and C_ChatInfo.InChatMessagingLockdown
	if not lock then return false end
	local ok, locked = pcall(lock)
	return ok and locked and true or false
end

local function sendNow(text, kind, target)
	if chatLocked() then return false end
	local send = (C_ChatInfo and C_ChatInfo.SendChatMessage) or SendChatMessage
	if not send then return false end
	log(L("Sohbet ", "Chat ") .. tostring(kind) .. (target and (" " .. tostring(target)) or "") .. ": "
		.. tostring(text):gsub("|H.-|h(.-)|h", "%1"):gsub("|A.-|a", ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):sub(1, 60))
	local ok, err = pcall(send, text, kind, nil, target)
	if not ok then Print(L("Mesaj gönderilemedi: ", "Message could not be sent: ") .. tostring(err)) end
	return ok
end

local function pump()
	local item = table.remove(outbox, 1)
	if not item then pumping = false return end
	if sendNow(item.text, item.kind, item.target) and item.kind == "WHISPER" then Core.noteSent(keyOf(item.target), "said") end
	C_Timer.After(0.6, pump)
end

-- Whispers still waiting their turn to a player who just declined: "Inviting you..." must not come after their no.
local function dropWhispers(target)
	local key = keyOf(target)
	for i = #outbox, 1, -1 do
		if outbox[i].kind == "WHISPER" and keyOf(outbox[i].target) == key then table.remove(outbox, i) end
	end
end

-- The service was switched off: the whispers still waiting do not go out any more (a journey's own ones do).
function Core.dropOutbox()
	for i = #outbox, 1, -1 do
		if outbox[i].kind == "WHISPER" and not outbox[i].own then table.remove(outbox, i) end
	end
end

-- The game takes 255 bytes a line. Never cut inside a letter or a link: the game refuses half a link.
function Core.cutChat(text)
	if #text <= 255 then return text end
	local s = text:sub(1, 255)
	local tail = s:match("[\192-\255][\128-\191]*$")
	if tail then
		local lead = tail:byte()
		if #tail < (lead >= 240 and 4 or lead >= 224 and 3 or 2) then s = s:sub(1, -#tail - 1) end
	end
	local link = s:match(".*()|H")
	if link and select(2, s:sub(link):gsub("|h", "")) < 2 then s = s:sub(1, link - 1) end
	local color = s:match(".*()|c%x%x%x%x%x%x%x%x")
	if color and not s:find("|r", color, true) then s = s:sub(1, color - 1) end
	return (s:gsub("|c?%x*$", "")) -- the start of a code the cut went through
end

-- own: a journey's whisper (Travel.lua), which has nothing to do with the service.
local function queueChat(text, kind, target, own)
	if type(text) ~= "string" or text == "" then return end
	if kind == "WHISPER" and not own then
		local key, n = keyOf(target), 0
		for _, item in ipairs(outbox) do if item.kind == "WHISPER" and keyOf(item.target) == key then n = n + 1 end end
		if key and n + Core.sentCount(key, "said") >= Core.WHISPER_MAX then
			log(L("Fısıltı sınırı doldu (30 dakikada 4), gönderilmedi: ", "Whisper limit reached (4 in 30 minutes), not sent: ") .. tostring(target))
			return
		end
	end
	outbox[#outbox + 1] = { text = Core.cutChat(text), kind = kind, target = target, own = own }
	if not pumping then
		pumping = true
		pump()
	end
end

-- What Travel.lua and Ask.lua use of this file (more of it below, where it is made).
Core.lib = { plain = plain, keyOf = keyOf, firstOf = firstOf, isMe = isMe, inGroup = inGroup, namedItem = namedItem,
	chatLocked = chatLocked, queueChat = queueChat, canInvite = canInvite, roomLeft = roomLeft }

-- The best rank we can give a player of this level: the highest conjure rank we know that they can use, or the best
-- usable item already in the bags. 0 = nothing.
local function bestRank(items, spells, level)
	local _, rank = Core.conjureFor(spells, level)
	rank = rank or 0
	local stack = Core.findStacks(Core.usableItems(items, level))[1]
	if stack then
		for i, id in ipairs(items) do
			if id == stack.id then rank = math.max(rank, #items + 1 - i) end
		end
	end
	return rank
end

-- What the player gets, for the whispers ({service}): the level of the water and food we can give, not the one they
-- asked for. A level 55 player asking a mage who makes level 45 water reads "water (lvl 45, the highest I can make)".
function Core.offer(e)
	if not (e.water or e.food) then return e end
	local level = Core.levelOf(e)
	local top = Core.levelRank(level)
	local give
	if e.water then give = bestRank(ns.WATER_ITEMS, ns.CONJURE_WATER, level) end
	if e.food then
		local f = bestRank(ns.FOOD_ITEMS, ns.CONJURE_FOOD, level)
		give = give and math.min(give, f) or f
	end
	if not give or give == 0 then return e end
	local d = {}
	for k, v in pairs(e) do d[k] = v end
	d.level, d.levelNote = nil, nil
	if give < top then
		d.level = ns.CONJURE_LEVELS[give]
		if level then d.levelNote = ", the highest I can make" end
	elseif e.level then
		d.level = ns.CONJURE_LEVELS[give]
	end
	return d
end

-- "lvl 35 water" / "lvl 35 water & lvl 45 food": what we can give this customer, only the kinds below their level
-- (nil when everything we give fits their level, or their level is unknown).
function Core.lowOffer(e)
	local level = e and Core.levelOf(e)
	if not level then return nil end
	local top = Core.levelRank(level)
	local parts = {}
	local kinds = { { e.water, ns.WATER_ITEMS, ns.CONJURE_WATER, "water" }, { e.food, ns.FOOD_ITEMS, ns.CONJURE_FOOD, "food" } }
	for _, k in ipairs(kinds) do
		if k[1] then
			local give = bestRank(k[2], k[3], level)
			if give > 0 and give < top then parts[#parts + 1] = "lvl " .. ns.CONJURE_LEVELS[give] .. " " .. k[4] end
		end
	end
	if #parts == 0 then return nil end
	return table.concat(parts, " & ")
end

-- Where we stand, for the whispers ({city}): the capital's name, else the zone's, so a customer who read our advert
-- or was heard in Trade chat from another city knows where to come.
function Core.placeName()
	local code = Core.currentCity()
	if code and ns.DEST[code] then return ns.DEST[code].name end
	local fn = GetRealZoneText or GetZoneText
	if fn then
		local ok, z = pcall(fn)
		if ok and type(z) == "string" and z ~= "" and not (issecretvalue and issecretvalue(z)) then return z end
	end
	return "town"
end

-- A text of the settings (db.msg) has several versions: the default one those of ns.VARIANTS, the player's own one what
-- stands between " // ". One is chosen by chance, never the one just used. With "varyText" off it is always the first.
function Core.versions(key)
	local text = db.msg[key]
	if type(text) ~= "string" or text == "" then return {} end
	local list = {}
	for part in (text .. " // "):gmatch("(.-) // ") do
		part = part:match("^%s*(.-)%s*$")
		if part ~= "" then list[#list + 1] = part end
	end
	if text == ns.DEFAULTS.msg[key] then
		for _, v in ipairs(ns.VARIANTS[key] or {}) do list[#list + 1] = v end
	end
	return db.varyText and list or { list[1] }
end
Core.version = {} -- message key -> the number of the version that goes out next
-- The text that goes out next ("" = none): the same one until Core.nextText, so a preview shows what is sent.
function Core.text(key)
	local list = Core.versions(key)
	local i = Core.version[key]
	if not (i and list[i]) then
		i = #list > 0 and math.random(#list) or nil
		Core.version[key] = i
	end
	return i and list[i] or ""
end
function Core.nextText(key)
	local n, i = #Core.versions(key), Core.version[key]
	if n < 2 then Core.version[key] = nil return end
	local new = math.random(n - 1)
	Core.version[key] = i and new >= i and new + 1 or new
end
function Core.takeText(key)
	local text = Core.text(key)
	Core.nextText(key)
	return text
end

-- Fills {tokens} of a message template.
function Core.fill(template, e, extra)
	local name = e and e.short and (e.short:match("^%S+") or e.short) or ""
	local values = {
		name = name,
		dest = e and e.dest and ns.DEST[e.dest] and ns.DEST[e.dest].name or "your city",
		dests = extra and extra.dests or Core.destList(),
		service = extra and extra.service or e and P.describe(Core.offer(e), true) or "",
		price = extra and extra.price or db.price or "",
		rprice = db.remotePrice or "",
		city = Core.placeName(),
		conj = Core.conjText(),
		lockbox = Core.lockboxOn() and string.format(" + lockbox opening (up to %d)", tonumber(db.lockboxSkill) or 125) or "",
		gold = extra and extra.gold or "",
		secs = extra and extra.secs or "",
		-- "UC 2 Orgrimmar" in a chat channel (Core.adFrom), "to Orgrimmar" anywhere else
		from = extra and extra.from or "", -- the advert only (Core.adText)
		route = extra and extra.route or ("to " .. (e and e.dest and ns.DEST[e.dest] and ns.DEST[e.dest].name or "your city")),
		pin = extra and extra.pin or "",
		offer = extra and extra.offer or "",
		-- a player far away we ask for an invite (Travel.lua): "Camp Mojache in Feralas" and "Feralas"
		place = extra and extra.place or "",
		zone = extra and extra.zone or "",
		mark = extra and extra.mark or (db.selfMark and string.format(" - look for the %s over my head!", ns.MARKS_EN[Core.markIcon()])) or "",
	}
	return (tostring(template or ""):gsub("{(%a+)}", function(k) return values[k] end))
end

-- With the service off only what answers the mage's own click or a tip still goes out.
Core.SAID_WHEN_OFF = { trade = true, lockbox = true, thanks = true }
local function whisperT(e, key, extra)
	if not (db.autoWhisper and (db.enabled or Core.SAID_WHEN_OFF[key])) or not e or not e.name then return end
	local template = Core.takeText(key)
	if template == "" then return end
	queueChat(Core.fill(template, e, extra), "WHISPER", e.name)
end

-- The invite whisper in one line: what they get, where we stand with the map pin, and the price. Before, these were up
-- to three whispers. What does not fit into 255 bytes goes in this order: the mark over our head, the rest of the price
-- after its first words, the price, the pin (which is then whispered when they join). The player's own texts are used
-- as they are: the pin's line ("Your spot, on join") follows the invite's, unless that one holds {pin} itself.
-- Returns the text, whether the pin is in it, and whether it asks for the tip first.
function Core.inviteText(e, key)
	local template = Core.takeText(key)
	if template == "" then return nil end
	local line = Core.takeText("mapPin")
	local inside, priced = template:find("{pin}", 1, true), template:find("{price}", 1, true) ~= nil
	local pin = (inside or line:find("{pin}", 1, true)) and Core.mapPinLink() or nil
	local price = tostring(db.price or "")
	local short = (price:match("^%s*([^,;.(]+)") or price):gsub("%s+$", "")
	local first = db.tipFirst and (e.dest or e.portal) and (e.tip or 0) == 0 and ", tip first please" or ""
	local tries = { { price .. first }, { price .. first, "" }, { short .. first, "" }, { "", "" } }
	for _, withPin in ipairs({ pin or false, false }) do
		for i, t in ipairs(tries) do
			local extra = { pin = withPin or "", price = t[1], mark = t[2] }
			local s = Core.fill(template, e, extra)
			if i == #tries then s = s:gsub("  +", " ") end
			if withPin and not inside then s = s .. " " .. Core.fill(line, e, extra) end
			if #s <= 255 then return s, withPin and true or false, priced and t[1] ~= "" and first ~= "" end
		end
	end
	return Core.fill(template, e), false, false
end

local function groupSay(text)
	if not inGroup() then return end
	queueChat(text, inRaid() and "RAID" or "PARTY")
end

-- ---------------------------------------------------------------------------------------------
-- Blacklist. A customer who got a portal, water, food or a lockbox opened and left the group without a tip is
-- reported, and a popup asks whether to blacklist them (never by itself). A blacklisted player's requests are not
-- taken; when they whisper us, they hear why (once every 10 minutes). A tip in a trade clears it.

local blackTold = {} -- lower-case player name -> GetTime() of our last blacklist whisper

function Core.isBlacklisted(key)
	return key ~= nil and type(db.blacklist) == "table" and db.blacklist[key] ~= nil
end

function Core.addBlacklist(key, name)
	if not key or key == "" then return end
	db.blacklist[key] = { name = name or key, at = time and time() or 0 }
	log(L("Kara listeye alındı: ", "Blacklisted: ") .. tostring(name or key))
	Print(string.format(L("%s kara listeye alındı. (/pf unblack %s)", "%s is blacklisted. (/pf unblack %s)"),
		tostring(name or key), tostring(name or key)))
	Core.changed()
end

-- Tips from players with no row yet: they paid first and joined after, or invited us to their own group, with no
-- whisper between us. lower-case key -> { copper, at }. The row made for them later takes it (for 30 minutes), so
-- they are not asked about as leaving without a tip.
local paidAhead = {}
local PAID_AHEAD_KEEP = 1800

-- The same player under two names: the trade window may give the first name alone where the chat gave it with the
-- surname or the realm. Two different surnames, or two different realms, are two players.
local function sameKey(a, b)
	if a == b then return true end
	if a:find("-", 1, true) and b:find("-", 1, true) then return false end
	local first = firstOf(a)
	return first ~= nil and first == firstOf(b) and (a == first or b == first or a:find("-", 1, true) ~= nil or b:find("-", 1, true) ~= nil)
end

local function takePaidAhead(e)
	if not (e and e.key) then return end
	local key = paidAhead[e.key] and e.key or nil
	if not key then
		for k in pairs(paidAhead) do
			if sameKey(k, e.key) then key = k; break end
		end
	end
	local p = key and paidAhead[key]
	if not p then return end
	paidAhead[key] = nil
	if GetTime() - p.at > PAID_AHEAD_KEEP then return end
	e.tip = (e.tip or 0) + p.copper
	log(L("Önceden verilen tip sayıldı: ", "Tip paid ahead counted: ") .. tostring(e.short) .. " (" .. Core.money(p.copper) .. ")")
end

local function reportUnpaid(e)
	if not e or e.reported then return end
	-- their trade is still open, or ended a moment ago and its gold is not counted yet: asked once it is (finishTrade)
	if e.trading then e.reportLater = true; return end
	takePaidAhead(e)
	if not (db.blacklistAsk or db.noTipWhisper) or not e.key or (e.tip or 0) > 0 or not (e.ported or e.served) then return end
	if Core.isBlacklisted(e.key) then return end
	e.reported = true
	-- The whisper (off unless switched on in the settings, never with the service off) goes only to who got something for
	-- certain: water, food or a box in a trade, or a portal they were seen going through (with us first, then on another
	-- map). Removed by us before that, gone when the group broke up, or never at the portal: we are told, they are not.
	-- Nor is a group member who never asked us for anything (a friend we handed water to, the party of who invited us).
	local sure = not e.unasked and (e.served or e.gone)
	log(L("Tip vermeden gitti: ", "Left without a tip: ") .. tostring(e.short)
		.. (sure and "" or L(" (portaldan geçtiği görülmedi: fısıltı yok)", " (not seen going through the portal: no whisper)")))
	if sure and db.noTipWhisper and db.enabled then
		local got = { dest = e.gone and e.dest or nil, water = e.gotWater, food = e.gotFood, lockbox = e.gotBox }
		whisperT(e, "noTip", { service = P.describe(got, true) })
	end
	if not db.blacklistAsk then return end
	Print("|cffff4040" .. string.format(L("%s tip vermeden gitti. Kara listeye almak için: /pf black %s",
		"%s left without a tip. To blacklist them: /pf black %s"), tostring(e.short), tostring(e.short)) .. "|r")
	if ns.UI and ns.UI.askBlacklist then ns.UI.askBlacklist(e.key, e.short) end
end

local function tellBlacklisted(sender, key)
	if not db.autoWhisper then return end
	if blackTold[key] and now() - blackTold[key] < 600 then return end
	local template = Core.text("blacklisted")
	if template == "" then return end
	blackTold[key] = now()
	log(L("Kara listedeki istek yaptı, cevap: ", "Blacklisted player asked, answered: ") .. tostring(sender))
	queueChat(Core.fill(template, { short = firstOf(plain(sender)) }), "WHISPER", sender)
	Core.nextText("blacklisted")
end

local function unblacklist(key, paid)
	if not Core.isBlacklisted(key) then return false end
	local name = db.blacklist[key].name or key
	db.blacklist[key] = nil
	blackTold[key] = nil
	Print(string.format(paid and L("%s tip verdi: kara listeden çıktı.", "%s tipped: off the blacklist.")
		or L("%s kara listeden çıkarıldı.", "%s is off the blacklist."), tostring(name)))
	return true
end

-- For the window: { key, name, at } newest first, and taking one off the list.
function Core.blacklistList()
	local list = {}
	for key, v in pairs(db.blacklist or {}) do
		local item = type(v) == "table" and v or {}
		list[#list + 1] = { key = key, name = item.name or key, at = tonumber(item.at) or 0 }
	end
	table.sort(list, function(a, b) if a.at ~= b.at then return a.at > b.at end return a.name < b.name end)
	return list
end

function Core.unblacklist(key)
	local ok = unblacklist(key)
	Core.changed()
	return ok
end

-- ---------------------------------------------------------------------------------------------
-- Stats

local function stats()
	local s = db.stats
	local day = date("%Y-%m-%d")
	if s.day ~= day then
		s.day = day
		s.today = {}
	end
	copyDefaults(s.today, TODAY_DEFAULT)
	return s
end
Core.stats = stats

-- Since login (not saved).
local session = { portals = 0, gold = 0, customers = 0, water = 0, food = 0, start = time and time() or 0 }
Core.session = session

-- Per-day totals for the history page: db.stats.days["2026-12-03"] = { portals, gold, customers, water, food }.
-- The last 60 days are kept.
local function addStat(key, n)
	local s = stats()
	s[key] = (s[key] or 0) + n
	s.today[key] = (s.today[key] or 0) + n
	session[key] = (session[key] or 0) + n
	s.days = type(s.days) == "table" and s.days or {}
	local d = s.days[s.day] or {}
	d[key] = (d[key] or 0) + n
	s.days[s.day] = d
	local keys = {}
	for k in pairs(s.days) do keys[#keys + 1] = k end
	if #keys > 60 then
		table.sort(keys)
		for i = 1, #keys - 60 do s.days[keys[i]] = nil end
	end
end

-- The days with any activity, newest first: { { day, portals, gold, customers, water, food } }.
function Core.history()
	local s = stats()
	local out = {}
	for day, d in pairs(type(s.days) == "table" and s.days or {}) do
		out[#out + 1] = { day = day, portals = d.portals or 0, gold = d.gold or 0, customers = d.customers or 0, water = d.water or 0, food = d.food or 0 }
	end
	table.sort(out, function(a, b) return a.day > b.day end)
	return out
end

function Core.resetStats()
	db.stats = {}
	copyDefaults(db.stats, STATS_DEFAULT)
	db.tipLog = {}
	for k in pairs(session) do if k ~= "start" then session[k] = 0 end end
	stats()
	Core.changed() -- `changed` is a local declared further down
end

-- The last tips, newest first: { name, copper, at = "HH:MM", what }.
local function logTip(name, copper, what)
	db.tipLog = type(db.tipLog) == "table" and db.tipLog or {}
	table.insert(db.tipLog, 1, { name = tostring(name or "?"), copper = copper, at = date("%H:%M"), what = what })
	for i = #db.tipLog, 31, -1 do db.tipLog[i] = nil end
end

function Core.tipLog()
	return type(db.tipLog) == "table" and db.tipLog or {}
end

-- Copper with coin icons when the game offers them, "1g 20s" otherwise.
function Core.moneyIcons(copper)
	copper = math.floor(tonumber(copper) or 0)
	if GetCoinTextureString then
		local ok, s = pcall(GetCoinTextureString, copper, 13)
		if ok and type(s) == "string" and s ~= "" then return s end
	end
	return Core.money(copper)
end

local function countCustomer(e)
	if e.counted then return end
	e.counted = true
	addStat("customers", 1)
end

function Core.statsLine()
	local s = stats()
	return string.format(L("Kazanç  Bugün: %s  |  Bu oturum: %s  |  Toplam: %s   (Bugün %d müşteri, %d portal)",
			"Earnings  Today: %s  |  This session: %s  |  Total: %s   (Today %d customers, %d portals)"),
		Core.money(s.today.gold), Core.money(session.gold), Core.money(s.gold), s.today.customers, s.today.portals)
end

-- ---------------------------------------------------------------------------------------------
-- Customers

local function changed()
	if ns.UI and ns.UI.refresh then ns.UI.refresh() end
end
Core.changed = changed

-- Does the customer still want something from us?
local function pending(e)
	if e.dest and not e.ported then return true end
	if e.portal and not e.dest and not e.ported then return true end
	if e.water or e.food or e.lockbox then return true end
	return false
end
Core.pending = pending

-- Whispered only "inv" (what the advert asks for) and named no city, water or food: such a customer is in the
-- group for the portal we open. Not one who was given water or food: a finished trade clears those too.
local function inviteOnly(e)
	return not (e.dest or e.portal or e.water or e.food or e.lockbox or e.remote or e.served)
end

local function scheduleKick(e)
	if db.autoKick and not pending(e) then e.kickAt = now() + (tonumber(db.kickDelay) or 45) end
end

-- Seen in the portal's city: nothing we could still give them there, so the removal is due sooner.
local THROUGH_KICK = 10
local function kickThrough(e)
	if not db.autoKick or e.kickDue then return end
	local at = now() + THROUGH_KICK
	if not e.kickAt or e.kickAt > at then e.kickAt = at end
end

-- Who is never invited by itself. One check, inside invite() below, so no way to an invite goes around it: a new
-- request, a row that waited for room, a row that ran out and came back, a player who left the group, the time after a
-- /reload. Their row stays in the queue with its Invite button, which is the mage's own decision (e.byHand).
-- db.holds, by lower-case name, each a time (wall clock, kept over a /reload):
--   declined  they declined our invite: held for the time set in the settings (declineWait, 5 minutes)
--   refused   they said no in words ("stop"), or ignore us: 30 minutes, whatever the setting
--   away      in another city, or may be (city: which, when they said so): 30 minutes
--   again     an "inv" of theirs ended a no: once in that wait
--   asked     the mage was asked "invite them again?": once in 30 minutes
--   question  they were asked whether they are in our city (Ask.lua): once in 30 minutes
--   invited   our last invite (their "stop" counts from then on)
--   sent, said  our invites and whispers of the last 30 minutes, for the limit per player
local HOLD_TIME = 1800
Core.INVITE_MAX, Core.WHISPER_MAX = 2, 4 -- per player in HOLD_TIME; a tip of theirs starts the count anew
local function wallClock() return time and time() or 0 end

-- Seconds left of `span` since `at`, or nil when it is over (abs: the computer's clock may be set back).
local function holdLeft(at, span)
	local ago = type(at) == "number" and math.abs(wallClock() - at)
	return ago and ago < span and span - ago or nil
end

-- How long who declined is not invited by itself, in seconds: the setting is in minutes.
function Core.declineWait()
	return math.max(1, math.min(60, math.floor(tonumber(db.declineWait) or 5))) * 60
end

-- The times of a list that are not over yet: how many, and the seconds until fewer than `max` are left.
local function recent(list, max)
	local n, left = 0, {}
	for _, at in ipairs(type(list) == "table" and list or {}) do
		local l = holdLeft(at, HOLD_TIME)
		if l then n = n + 1; left[n] = l end
	end
	table.sort(left)
	return n, max and n >= max and left[n - max + 1] or nil
end

local function pruneHolds()
	local wait = math.max(HOLD_TIME, Core.declineWait())
	for key, h in pairs(db.holds) do
		local keep = type(h) == "table" and (holdLeft(h.declined, Core.declineWait()) or holdLeft(h.refused, HOLD_TIME) or holdLeft(h.away, HOLD_TIME)
			or holdLeft(h.invited, HOLD_TIME) or holdLeft(h.question, HOLD_TIME) or holdLeft(h.again, wait) or holdLeft(h.asked, HOLD_TIME) or recent(h.sent) > 0 or recent(h.said) > 0)
		if not keep then db.holds[key] = nil end
	end
end

-- What is kept of this player, under every form of the name: the game's line may give the first name where the chat
-- gave the surname or the realm too. declined, refused, again: seconds left; sent, said: how many; sentLeft: seconds
-- until one more invite may go out by itself.
local function holdOf(key)
	local r = { sent = 0, said = 0 }
	local wait = Core.declineWait()
	local function most(name, left) if left and left > (r[name] or 0) then r[name] = left end end
	for k, h in pairs(db.holds) do
		if type(h) == "table" and sameKey(k, key) then
			most("declined", holdLeft(h.declined, wait))
			most("refused", holdLeft(h.refused, HOLD_TIME))
			most("again", holdLeft(h.again, h.refused and HOLD_TIME or wait))
			-- they named a city, and we have come to it since: not away any more
			if holdLeft(h.away, HOLD_TIME) and not (h.city and h.city == Core.currentCity()) then r.away, r.city = true, r.city or h.city end
			r.invited = r.invited or holdLeft(h.invited, HOLD_TIME)
			r.asked = r.asked or holdLeft(h.asked, HOLD_TIME)
			r.question = r.question or holdLeft(h.question, HOLD_TIME)
			local n, left = recent(h.sent, Core.INVITE_MAX)
			r.sent, r.said = r.sent + n, r.said + (recent(h.said))
			most("sentLeft", left)
		end
	end
	return r
end

-- One more invite ("sent") or whisper ("said") went to this player.
function Core.noteSent(key, kind)
	if not key or type(db.holds) ~= "table" then return end
	local h = type(db.holds[key]) == "table" and db.holds[key] or {}
	db.holds[key] = h
	local list = {}
	for _, at in ipairs(type(h[kind]) == "table" and h[kind] or {}) do
		if holdLeft(at, HOLD_TIME) then list[#list + 1] = at end
	end
	list[#list + 1] = wallClock()
	h[kind] = list
end

function Core.sentCount(key, kind) return holdOf(key)[kind] end
function Core.questioned(key) return holdOf(key).question ~= nil end
function Core.noteQuestion(key)
	if type(db.holds[key]) ~= "table" then db.holds[key] = {} end
	db.holds[key].question = wallClock()
end

-- They paid: a customer, whose next trip is not counted with this one.
function Core.forgetSent(key)
	for k, h in pairs(db.holds) do
		if type(h) == "table" and sameKey(k, key) then h.sent, h.said, h.question = nil, nil, nil end
	end
end

-- Why this customer is not invited by itself: "declined", "elsewhere" (and the city, when they said which), "unsure" (a
-- line with "invite" in it that may ask for none), "limit" (invited INVITE_MAX times already), "ignored"; nil = they
-- may be invited. Third result: the seconds it still lasts, where the row says so.
function Core.held(e)
	if db.ignore[e.key] or Core.isBlacklisted(e.key) then return "ignored" end
	local h = holdOf(e.key)
	if h.refused or h.declined then return "declined", nil, math.max(h.refused or 0, h.declined or 0) end
	if h.away and not (e.remote and e.stuck) then return "elsewhere", h.city end
	local found = not (e.remote and e.stuck) and ns.Ask.elsewhere(e)
	if found then return "elsewhere", found.city end
	if e.withMage and not e.askedAt then return "mage" end -- until they ask again
	if e.unsure then return "unsure" end
	if h.sent >= Core.INVITE_MAX then return "limit", nil, h.sentLeft end
	return nil
end

function Core.heldText(why, city)
	return why == "declined" and L("daveti reddetti", "declined the invite")
		or why == "elsewhere" and (city and ns.DEST[city] and string.format(L("%s şehrinde", "is in %s"), ns.DEST[city].name)
			or L("başka bir yerde olabilir", "may be in another city"))
		or why == "ignored" and L("yok sayılıyor", "is ignored")
		or why == "mage" and L("başka bir mage'in grubunda", "is in another mage's group")
		or why == "limit" and L("30 dakika içinde 2 kez davet edildi", "was invited twice in the last 30 minutes")
		or L("davet isteyip istemediği belli değil", "may not want an invite")
end

-- kind = "declined", "refused" or "away". A new word of theirs counts over an earlier click on Invite.
local function hold(key, kind, city)
	pruneHolds()
	local h = db.holds[key] or {}
	db.holds[key] = h
	h[kind] = wallClock()
	if kind == "away" then h.city = city end
	-- who said no is never asked for a journey either (Travel.lua): kept for good, as the store page promises
	if kind == "refused" and ns.Travel and ns.Travel.available() then
		if type(db.refused) ~= "table" then db.refused = {} end
		db.refused[key] = wallClock()
	end
	for _, e in ipairs(queue) do
		if e.state ~= "grouped" and sameKey(e.key, key) then
			e.byHand, e.auto = nil, nil
			if e.state == "waiting" then e.state, e.notLeader = "new", nil end -- no place in the group is kept for them
			if kind ~= "away" or not e.stuck then dropWhispers(e.name) end -- an "Inviting you..." still in the queue
		end
	end
	if kind ~= "away" and not Core.unitFor({ key = key, first = firstOf(key) }) then dropWhispers(key) end
	log((kind ~= "away" and L("Davet istemiyor, kendiliğinden davet edilmeyecek: ", "Wants no invite, not invited by itself: ")
		or L("Başka yerde, kendiliğinden davet edilmeyecek: ", "In another place, not invited by itself: "))
		.. key .. (city and (" (" .. ns.DEST[city].name .. ")") or ""))
	changed() -- the one-key button may be offering their invite this very moment
end
Core.hold = hold

-- Did this player ever say no to us, or is one of their declines still fresh? They are not asked for a journey.
function Core.saidNo(key)
	for k in pairs(type(db.refused) == "table" and db.refused or {}) do
		if sameKey(k, key) then return true end
	end
	local h = holdOf(key)
	return (h.refused or h.declined) and true or false
end

-- kind = "declined" (their "inv" ended a no, of either sort) or "away"; nil = all, they joined. What was sent to them
-- still counts.
local function release(key, kind)
	for k, h in pairs(db.holds) do
		-- by a word of theirs: not for a player of that name from another realm
		local other = kind and k ~= key and (k:find("-", 1, true) or key:find("-", 1, true))
		if not other and sameKey(k, key) then
			if kind == "declined" and (h.declined or h.refused) then h.again = wallClock() elseif not kind then h.again, h.asked = nil, nil end
			if kind ~= "away" then h.declined, h.refused = nil, nil end
			if kind ~= "declined" then h.away, h.city = nil, nil end
		end
	end
	pruneHolds()
end

-- Who declined our invite for the first time: the mage is asked whether to invite them again. One question at a time,
-- never in combat; "yes" is the mage's own click, anything else leaves them alone for declineWait. UI.showAgain draws it.
local ASK_TIME = 20
local question
function Core.askedAgain()
	local q = question
	if not q then return nil end
	local left, e = q.till - now(), q.e
	local there = false
	for _, o in ipairs(queue) do there = there or o == e end
	local h = there and holdOf(e.key)
	if left <= 0 or not there or e.state ~= "new" or not db.enabled or not h.declined or h.refused or (InCombatLockdown and InCombatLockdown()) then
		question = nil
		return nil
	end
	return e, left
end

local function askAgain(e)
	local h = holdOf(e.key)
	if not (db.askDeclined and db.enabled) or h.asked or h.refused then return end
	db.holds[e.key] = db.holds[e.key] or {}
	db.holds[e.key].asked = wallClock() -- also when it cannot be shown now: the second no is not asked about
	if Core.askedAgain() or Core.isAfk() or (InCombatLockdown and InCombatLockdown()) or not (ns.UI and ns.UI.showAgain) then return end
	question = { e = e, till = now() + ASK_TIME }
	ns.UI.showAgain()
end

function Core.answerAgain(yes)
	local e = Core.askedAgain()
	question = nil
	if e and yes then Core.invite(e) end
	changed()
end

-- What a line says about inviting its sender, before it is read as a request (req = what it was read as, or nil). Only
-- of players who asked us for something or were invited by us: the rest of the chat is nobody's business. With the
-- service off too: it may be switched on again within the time.
-- whispered: said to us. Only then "inv" ends a no: in Trade, /say or /yell it is a line for every mage, often a macro.
-- It ends one no in that wait; who declines once more is invited with the Invite button only.
local function learn(sender, text, req, whispered)
	local key = keyOf(sender)
	if not key or isMe(sender) or type(text) ~= "string" then return end
	local e = Core.rowOf(sender)
	local h = holdOf(key)
	if not (req or e or h.invited or h.refused or h.declined or h.away) then return end
	local refuses, angry = P.refuses(text)
	local from, elsewhere, here = P.whereabouts(text, Core.currentCity())
	if Core.unitFor(e or { key = key, first = firstOf(key) }) then
		-- in our group: "no thanks" may be about the water, an angry no is for the next invite too. Where they are counts
		-- when they leave without having been served (Core.onRoster)
		if angry then hold(key, "refused") end
		if e and elsewhere then e.saidAway, e.saidCity = true, from elseif e and here then e.saidAway, e.saidCity = nil, nil end
		return
	end
	if refuses then
		hold(key, "refused")
	elseif whispered and P.wantsInvite(text) then
		if (h.refused or h.declined) and not h.again then release(key, "declined") end
		if not elsewhere then release(key, "away") end
		if e then e.unsure = nil end
	end
	if elsewhere then hold(key, "away", from) elseif here then release(key, "away") end
end

local INVITE_WHISPER_WAIT = 1.5 -- seconds between an invite and its whisper
local function invite(e, quiet)
	local why, city = Core.held(e)
	if why and not e.byHand then
		if e.state == "waiting" then e.state, e.notLeader = "new", nil end
		e.auto = nil
		log(L("Kendiliğinden davet edilmedi: ", "Not invited by itself: ") .. tostring(e.short) .. " (" .. Core.heldText(why, city) .. ")")
		return false
	end
	-- by itself only when that is switched on, or for who whispered us "inv": else the mage presses the key. With one of
	-- the questions about their place switched on (Ask.lua), not before it is answered
	if not (e.byHand or e.auto or not e.ownWord and db.autoInvite and not ns.Ask.unknownPlace(e)) then return false end
	-- in someone else's group: the request waits in the queue, and the next roster change that lets us invite (their
	-- group ends, or we become the leader) sends the invite. Before, it stayed "new" and nothing invited it again.
	if not canInvite() then
		if not e.notLeader then
			e.state, e.notLeader = "waiting", true
			log(L("Grup lideri değilsin, davet sonraya kaldı: ", "Not the group leader, invite held: ") .. tostring(e.short))
			if not quiet then
				Print(L("Grup lideri değilsin: ", "You are not the group leader: ") .. tostring(e.short)
					.. L(" sırada bekliyor, grup bitince davet edilecek.", " waits in the queue, invited once the group ends."))
			end
		end
		return false
	end
	e.notLeader = nil
	if roomLeft() <= 0 then
		local toRaid = (C_PartyInfo and C_PartyInfo.ConvertToRaid) or ConvertToRaid
		if e.byHand and db.autoRaid and inGroup() and not inRaid() and toRaid then -- the game may want a click for it
			log(L("Raide çevir: ConvertToRaid", "Convert to raid: ConvertToRaid"))
			pcall(toRaid)
			Core.raidAsked = now() -- it is ours once it stands (Core.onRoster)
		elseif e.state ~= "waiting" then
			whisperT(e, "full")
		end
		e.state = "waiting"
		return false
	end
	local fn = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
	log(L("Davet: InviteUnit ", "Invite: InviteUnit ") .. tostring(e.name))
	if not (fn and pcall(fn, e.name)) then
		if not quiet then Print(L("Davet gönderilemedi: ", "Invite could not be sent: ") .. tostring(e.short)) end
		e.byHand = nil
		return false
	end
	e.state, e.invitedAt, e.auto = "invited", now(), nil
	Core.noteSent(e.key, "sent")
	lastInvite[e.key] = now()
	pruneHolds()
	db.holds[e.key] = db.holds[e.key] or {}
	db.holds[e.key].invited = wallClock() -- their "stop" counts after a /reload too
	local lockboxOnly = not e.remote and e.lockbox and not (e.dest or e.portal or e.water or e.food)
	if lockboxOnly then e.lockboxTold = true end
	-- the whisper waits a moment: the game answers a refused invite ("already in a group") within it, and "Inviting
	-- you..." followed by "I can't invite you" were two whispers that said the opposite
	local at = e.invitedAt
	e.inviteDue = at -- who joins before it is told all in one whisper then (onJoined leaves it to this one)
	C_Timer.After(INVITE_WHISPER_WAIT, function()
		if e.inviteDue == at then e.inviteDue = nil end
		local byHand = e.byHand
		if e.invitedAt == at then e.byHand = nil end -- one click, one invite
		if e.inviteSaid == at or e.invitedAt ~= at or Core.findByName(e.name) ~= e then return end
		if (e.refusedAt and e.refusedAt >= at) or (e.state ~= "invited" and e.state ~= "grouped") then return end
		if not db.enabled then return end -- the service was switched off meanwhile
		local why = e.state == "invited" and Core.held(e)
		if why and why ~= "limit" and not byHand then return end -- they said no meanwhile
		local kind = lockboxOnly and "lockbox" or not (e.dest or e.water or e.food) and "whereTo" or "invite"
		if e.remote then
			e.inviteSaid = at
			whisperT(e, "remoteInvite", { dests = Core.destList(false, true) })
		elseif e.state == "grouped" and kind == "invite" then -- in our group already: no "Inviting you"
			e.pinSaid, e.priceSaid = nil, nil
			Core.tellJoined(e)
			e.inviteSaid = at
		else
			e.inviteSaid = at
			if not db.autoWhisper then return end
			local text, pinned, priced = Core.inviteText(e, kind)
			e.pinSaid, e.priceSaid = pinned, priced
			queueChat(text, "WHISPER", e.name)
			if e.state == "grouped" then Core.tellJoined(e) end -- what did not fit
		end
	end)
	return true
end
Core.lib.invite, Core.lib.whisperT = invite, whisperT
-- The Invite button: the mage's own decision, which a hold does not stop.
Core.invite = function(e)
	e.byHand = true
	return invite(e, false)
end

-- A trade we asked for, until its window opens. Left hanging (they took the portal, or never answered) it makes the
-- game say "You are already trading" for everyone after, and nobody can trade with us: it is taken back after TRADE_WAIT,
-- or once the customer is gone (Core.checkTrade). The window opens within a second where it opens at all (14 of 14 in a
-- real log), so 5 seconds are plenty; one opened by hand too. Never with a window open or another player's "Trade with
-- ...?" on screen. Core.tradeAsk = { at, e = the customer (nil: opened by hand) }
local TRADE_WAIT, TRADE_TRIES = 5, 3
do -- Classic Era's interface can ask them "Trade with ...?" first: time to answer
	local ok, _, _, _, build = pcall(GetBuildInfo or function() end)
	if ok and tonumber(build) and tonumber(build) < 16000 then TRADE_WAIT = 15 end
end
local function tradeQuestion()
	local ok, open = pcall(StaticPopup_Visible or function() end, "TRADE")
	return ok and open and true or false
end
-- (the game's event counts too: another addon may show a window of its own)
function Core.tradeShown() return Core.tradeOpen or TradeFrame and TradeFrame:IsShown() or tradeQuestion() or false end
-- Is a request still with the other player, or theirs with us? No other trade is offered on the key meanwhile.
function Core.tradePending()
	local ask = Core.tradeAsk
	if ask and now() - ask.at < TRADE_WAIT and not (ask.e and not Core.unitFor(ask.e)) then return true end
	return tradeQuestion()
end
function Core.dropTrade()
	Core.tradeDropped = now()
	if CancelTrade then pcall(CancelTrade) end
end
-- It came to nothing: the button may offer it again, a moment later. declined: by the other player, once more at most.
function Core.tradeFailed(declined)
	local ask = Core.tradeAsk
	Core.tradeAsk = nil
	local e = ask and ask.e
	if not e then return end
	e.tradeTries = (e.tradeTries or 0) + (declined and 2 or 1)
	if e.tradeTries >= TRADE_TRIES then return end
	local function again()
		if e.trading or Core.tradeAsk and Core.tradeAsk.e == e then return end
		if Core.tradePending() then C_Timer.After(2, again) return end
		e.tipTraded = nil
		changed()
	end
	C_Timer.After(2, again)
end
function Core.noteTrade(e)
	if Core.tradeAsk and Core.tradeAsk.at == now() then return end -- our own, seen by the hook
	local ask = { at = now(), e = e }
	Core.tradeAsk = ask
	if not e then log(L("Trade elle açıldı", "Trade opened by hand")) end
	local function late()
		if Core.tradeAsk ~= ask then return end
		if Core.tradeShown() then C_Timer.After(5, late) return end
		log(L("Trade isteğine cevap yok, geri alındı", "No answer to the trade request, taken back"))
		Core.dropTrade()
		Core.tradeFailed()
	end
	C_Timer.After(TRADE_WAIT, late)
end

-- Once a second: the customer we asked left the group or went through the portal, no answer will come.
function Core.checkTrade()
	local ask = Core.tradeAsk
	local e = ask and ask.e
	if not e or Core.tradeShown() or now() - ask.at < 1 then return end
	if Core.unitFor(e) and not (e.through or e.gone) then return end
	log(L("Trade isteği geri alındı, müşteri gitti: ", "Trade request taken back, the customer is gone: ") .. tostring(e.short))
	Core.tradeAsk = nil
	Core.dropTrade()
end

-- quiet: an automatic try, which says nothing when the player is not in reach.
function Core.openTrade(e, quiet)
	if not e then return false end
	local unit = e.unit or Core.unitFor(e)
	if not unit or not UnitExists(unit) then
		if not quiet then Print(tostring(e.short) .. L(" grupta değil, trade açılamadı.", " is not in the group, trade not opened.")) end
		return false
	end
	do
		local near = interactDistance(unit, 2)
		if near == false then
			if not quiet then Print(tostring(e.short) .. L(" trade için çok uzakta.", " is too far away to trade.")) end
			return false
		end
	end
	log(L("Trade aç: InitiateTrade ", "Open trade: InitiateTrade ") .. tostring(e.short) .. " (" .. tostring(unit) .. ")")
	if Core.tradeAsk and Core.tradeAsk.e == e and Core.tradePending() then return true end -- still with them
	if Core.tradeAsk and not Core.tradeShown() then Core.dropTrade(); Core.tradeFailed() end
	Core.tradeAsk = nil
	Core.noteTrade(e)
	if not (InitiateTrade and pcall(InitiateTrade, unit)) then Core.tradeAsk = nil; return false end
	e.tipTraded = true -- the tip trade was offered: the button does not offer it again
	if e.lockbox and not e.lockboxTold then
		e.lockboxTold, e.tradeWhispered = true, true
		whisperT(e, "lockbox") -- where to put the box
	elseif not e.tradeWhispered and (e.water or e.food) then -- a tip trade needs no explanation
		e.tradeWhispered = true
		whisperT(e, "trade")
	end
	return true
end

-- Enough conjured stock for this customer?
local function stockFor(e)
	local needW = e.water and (e.stacks or db.waterStacks) * ns.STACK_SIZE or 0
	local needF = e.food and ((not e.water and e.stacks) or db.foodStacks) * ns.STACK_SIZE or 0
	local level = Core.levelOf(e)
	local okW = needW == 0 or Core.countItems(Core.usableItems(ns.WATER_ITEMS, level)) >= math.min(needW, ns.STACK_SIZE)
	local okF = needF == 0 or Core.countItems(Core.usableItems(ns.FOOD_ITEMS, level)) >= math.min(needF, ns.STACK_SIZE)
	return okW and okF
end

-- Close enough to trade (about 11 yards)? Unknown counts as close.
local function inTradeRange(e)
	local unit = e.unit or Core.unitFor(e)
	local near = interactDistance(unit, 2)
	if near == nil then return true end
	return near and true or false
end
Core.inTradeRange = inTradeRange

-- The trade window is never opened by itself: the Forever client blocks InitiateTrade outside a click ("blocked from
-- an action only available to the Blizzard UI"). The one-key button offers the trade once the player is in reach.
-- Warriors and rogues have no mana: water is no use to them. true / false by the unit's class, nil when unknown.
local NO_MANA = { WARRIOR = true, ROGUE = true }
function Core.usesMana(unit)
	if not (unit and UnitClass) then return nil end
	local ok, _, class = pcall(UnitClass, unit)
	if not ok or (issecretvalue and issecretvalue(class)) or type(class) ~= "string" then return nil end
	return not NO_MANA[class]
end

-- A customer whose class uses no mana gets food in place of water (said once in chat, for us).
function Core.foodOnly(e, unit)
	if not (e and e.water) then return false end
	if Core.usesMana(unit or e.unit or Core.unitFor(e)) ~= false then return false end
	e.water, e.food = false, true
	log(L("Mana kullanmıyor, su yerine yemek: ", "Uses no mana, food in place of water: ") .. tostring(e.short))
	Print(string.format(L("%s mana kullanmıyor: sadece yemek verilecek.", "%s uses no mana: food only."), tostring(e.short)))
	return true
end

-- What who joins us still has to hear, in one whisper: the tip first (unless the invite said it), and where we stand, as
-- a map pin they can click (unless the invite had it, or they are next to us). Who was in our group before the invite's
-- whisper went out never gets that one: the price it would have named is said here.
function Core.tellJoined(e)
	if not (db.autoWhisper and db.enabled) then return end
	local tip, price = "", ""
	if db.tipFirst and (e.dest or e.portal) and not e.ported and (e.tip or 0) == 0
		and not (e.priceSaid and db.msg.tipFirst == ns.DEFAULTS.msg.tipFirst) then
		tip = Core.fill(Core.takeText("tipFirst"), e)
	elseif e.invitedAt and e.inviteSaid ~= e.invitedAt and not e.ported and tostring(db.price or "") ~= ""
		and (Core.versions("invite")[1] or ""):find("{price}", 1, true) then
		price = tostring(db.price) .. " :)"
	end
	local pin = not e.pinSaid and not inTradeRange(e) and Core.mapPinLink() or nil
	local line = pin and Core.takeText("mapPin") or ""
	if line == "" then
		queueChat(tip .. price, "WHISPER", e.name)
		return
	end
	e.pinSaid = true
	for _, mark in ipairs({ false, "" }) do -- too long: without the mark over our head
		local s = ((tip ~= "" and tip .. " " or "") .. Core.fill(line, e, { pin = pin, mark = mark or nil }) .. (price ~= "" and " " .. price or ""))
		if #s <= 255 then return queueChat(s, "WHISPER", e.name) end
	end
	queueChat(tip .. price, "WHISPER", e.name)
	queueChat(Core.fill(line, e, { pin = pin }), "WHISPER", e.name)
end

local function onJoined(e)
	-- our portal to their city still stands (they answered the open-portal advert): no second portal, they walk in
	local openCode
	if e.dest then
		openCode = (Core.openPortal(e.dest))
	elseif inviteOnly(e) and not Core.isAway(e) then
		openCode = (Core.openPortal())
	end
	if openCode and not e.ported and not e.remote and Core.atPortal() then -- not once we went through it ourselves
		if not e.dest then e.dest, e.assumed = openCode, true end -- no city named: taken to want the open one
		e.ported, e.seenHere = true, Core.seenAt(e)
		countCustomer(e)
		scheduleKick(e) -- the one-key button offers the trade for the tip
		if db.portalUpWhisper then whisperT(e, "portalUp") end
		log(L("Açık portala katıldı: ", "Joined for the open portal: ") .. tostring(e.short) .. " (" .. openCode .. ")")
	end
	Core.foodOnly(e)
	if e.remote then return end -- far away: the scroll step comes first, the tip is asked on arrival
	-- their level is known only now: water or food below it is said once (when they named a level, the invite said it)
	if (e.water or e.food) and not e.level and not e.lowTold then
		local offer = Core.lowOffer(e)
		if offer then
			e.lowTold = true
			whisperT(e, "lowLevel", { offer = offer })
		end
	end
	local at = e.invitedAt
	if at and e.inviteDue == at and not (e.refusedAt and e.refusedAt >= at) then return end -- the whisper after the invite says it
	Core.tellJoined(e)
end

-- Away from the keyboard (the game's AFK flag: /afk, or five minutes without input): the service pauses. Nobody
-- is invited (nobody would cast their portal) and new requests are not taken; it goes on once the flag is gone.
function Core.isAfk()
	if not UnitIsAFK then return false end
	local ok, afk = pcall(UnitIsAFK, "player")
	if not ok or (issecretvalue and issecretvalue(afk)) then return false end
	return afk == true
end

-- Takes one request from chat. source = where it was seen; direct = whisper or our group chat.
-- group = it came from our group chat (an answer goes back there). whispered = said to us in a whisper: only "inv" in so
-- many words there is invited without the mage's key press (unless autoInvite is on).
function Core.handleRequest(sender, req, source, direct, group, whispered)
	if not db.enabled then return end
	if Core.isAfk() then
		log(L("AFK: istek alınmadı: ", "AFK: request not taken: ") .. tostring(sender))
		return
	end
	local key = keyOf(sender)
	if not key or isMe(sender) then return end
	if group or Core.unitFor({ key = key, first = firstOf(key) }) then
		local mage, certain = Core.mageGroup()
		if certain then
			log(L("Başka mage'in grubu, istek alınmadı: ", "Another mage's group, request not taken: ") .. tostring(sender))
			return
		end
	end
	-- every request left alone says why in the log (/pf log), so a missed one can be traced
	if db.ignore[key] then
		log(L("Yok sayılan oyuncu, istek alınmadı: ", "Ignored player, request not taken: ") .. tostring(sender))
		return
	end
	if Core.isBlacklisted(key) then
		log(L("Kara listede, istek alınmadı: ", "Blacklisted, request not taken: ") .. tostring(sender))
		if direct then tellBlacklisted(sender, key) end
		return
	end
	if not Core.portalsOn() then
		if req.portal and db.sellPortals then log(L("Rune yok: portal isteği alınmadı: ", "No runes: portal request not taken: ") .. tostring(sender)) end
		req.portal, req.dest = false, nil
	end
	if not db.sellWater then req.water = false end
	if not db.sellFood then req.food = false end
	-- "WTB water lvl 55" in public from a mage who makes level 45: not for us (a whisper is answered, and the whisper
	-- says the level we give)
	if not direct and req.level then
		local top = Core.levelRank(req.level)
		if req.water and bestRank(ns.WATER_ITEMS, ns.CONJURE_WATER, req.level) < top then
			req.water = false
			log(L("Su seviyesi yetmiyor (lvl ", "Water level too low (lvl ") .. req.level .. "): " .. tostring(sender))
		end
		if req.food and bestRank(ns.FOOD_ITEMS, ns.CONJURE_FOOD, req.level) < top then
			req.food = false
			log(L("Yemek seviyesi yetmiyor (lvl ", "Food level too low (lvl ") .. req.level .. "): " .. tostring(sender))
		end
	end
	if not db.remoteOn or not req.portal then req.remote = nil end
	-- no scroll in the bags: such a request is not for us
	if req.remote and Core.scrollCount() == 0 then return end
	if req.lockbox and not Core.lockboxOn() then req.lockbox = false end
	if not (req.portal or req.water or req.food or req.lockbox or (direct and req.invite)) then return end

	local e = Core.rowOf(sender)
	if e then
		if req.here then
			e.here, e.lookedAway = Core.placeName(), nil
		elseif whispered and req.wants then
			e.lookedAway = nil -- they ask for the invite themselves; a city in the line is held by learn()
		end
		local newKind = (req.water and not e.water) or (req.food and not e.food) or (req.lockbox and not e.lockbox) or false
		if req.dest and req.dest ~= e.dest then
			alert(string.format("%s  >>  %s", e.short, ns.DEST[req.dest].name))
			Print(string.format(L("%s şehrini söyledi: %s", "%s named the city: %s"), e.short, ns.DEST[req.dest].name))
		end
		local standing
		if req.dest then
			-- naming the city of the portal that stands now changes nothing: they walk in
			standing = e.ported and e.dest == req.dest and Core.openPortal(req.dest) ~= nil
			e.dest, e.portal, e.assumed = req.dest, true, nil
			if not standing then e.ported, e.gone, e.through, e.reported = false, nil, nil, nil end -- a new trip
		end
		if req.portal then e.portal = true end
		if req.remote and not e.ported then e.remote, e.stuck = true, e.stuck or req.stuck end
		if direct then e.public = nil end
		e.askedAt = now()
		if whispered and req.wants then e.auto = true end
		if req.lockbox then e.lockbox = true end
		if req.water then e.water = true end
		if req.food then e.food = true end
		if req.stacks then e.stacks = req.stacks end
		if req.level then e.level = req.level end
		e.kickAt, e.kickDue = nil, nil
		if standing then scheduleKick(e) end
		-- already with us and asking for something new: say it was heard, where they asked
		if e.state == "grouped" and direct and newKind then
			local text = db.autoWhisper and Core.takeText("added") or ""
			if text ~= "" then
				text = Core.fill(text, e)
				if group then groupSay(text) else queueChat(text, "WHISPER", e.name) end
			end
		end
		if not req.unsure and not req.ownWord and (req.wants or req.portal or req.water or req.food or req.lockbox) then e.unsure = nil end
		if not req.ownWord then e.ownWord = nil end
		if (e.state == "new" or e.state == "waiting") and (db.autoInvite or e.auto) then
			invite(e, true)
		elseif e.state == "invited" and direct and (db.autoInvite or e.auto) and req.wants and now() - (e.invitedAt or 0) > 15 then
			invite(e, true)
		elseif e.state == "grouped" and (req.water or req.food or req.lockbox) then
			onJoined(e)
		end
		changed()
		return
	end

	-- the same player asking again in public right after being served: leave them alone for a while
	if not direct and lastInvite[key] and now() - lastInvite[key] < (tonumber(db.inviteCooldown) or 120) then
		log(L("Az önce hizmet verildi, genel istek bir süre alınmıyor: ", "Served a moment ago, public request not taken for a while: ")
			.. tostring(sender))
		return
	end
	-- a full queue: a request too old for the key gives its place, then a held row, then (to who asks us directly) the
	-- oldest one from a public channel; never the one the mage is being asked about
	for _, gives in ipairs({ function(o) return not o.askedAt or now() - o.askedAt > Core.REQUEST_FRESH end, Core.held,
		function(o) return direct and o.public end }) do
		if #queue < 25 then break end
		for i, o in ipairs(queue) do
			if o.state == "new" and not (question and question.e == o) and gives(o) then table.remove(queue, i); break end
		end
	end
	if #queue >= 25 then
		log(L("Sıra dolu (25), istek alınmadı: ", "Queue full (25), request not taken: ") .. tostring(sender))
		return
	end

	e = {
		key = key, first = firstOf(key), name = sender, short = plain(sender) or sender,
		dest = req.dest, portal = req.portal or false, water = req.water or false, food = req.food or false,
		stacks = req.stacks, level = req.level, state = "new", at = now(), tip = 0, source = source, remote = req.remote or nil, lockbox = req.lockbox or nil,
		stuck = req.stuck, public = not direct or nil, askedAt = now(),
		auto = whispered and req.wants or nil, here = req.here and Core.placeName() or nil, ownWord = req.ownWord,
	}
	queue[#queue + 1] = e
	local unit = Core.unitFor(e)
	-- only the word "invite", in a line that may as well ask what our invite was
	-- (or "uc > og" with no word that asks: it may be a mage's advert)
	e.unsure = req.unsure or req.doubt and not (e.portal or e.water or e.food or e.lockbox) or nil
	takePaidAhead(e)
	playSound()
	local link = "|cff66ccff|Hplayer:" .. sender .. "|h[" .. e.short .. "]|h|r"
	Print(string.format("%s: %s (%s)", link, P.describe(e, not ns.isTr()), source or "?"))
	local held, city = Core.held(e)
	local byItself = e.auto or not e.ownWord and db.autoInvite and not ns.Ask.unknownPlace(e)
	if held and not unit then
		local why = Core.heldText(held, city)
		Print(string.format(L("%s %s: kendiliğinden davet edilmedi. Sıra listesindeki Davet düğmesi davet eder.",
			"%s %s: not invited by itself. The Invite button in the queue does it."), e.short, why))
		alert(string.format("%s:  %s (%s)", e.short, P.describe(e, not ns.isTr()), why))
	elseif e.portal and not e.dest and not (byItself or unit) then
		alert(string.format(L("%s: portal istiyor, şehir söylemedi", "%s: wants a portal, named no city"), e.short))
	elseif e.portal and not e.dest then
		alert(string.format(L("%s: portal istiyor, şehir soruluyor", "%s: wants a portal, asking which city"), e.short))
	else
		alert(string.format("%s:  %s", e.short, P.describe(e, not ns.isTr())))
	end

	if unit then
		e.state, e.unit, e.joinedAt = "grouped", unit, now()
		-- already in our group, so no invite whisper: ask the city here
		if e.portal and not e.dest and not e.remote then whisperT(e, "whereTo") end
		onJoined(e)
	elseif byItself then
		invite(e, false)
	else
		e.placeWait = db.autoInvite and ns.Ask.unknownPlace(e) or nil
		ns.Ask.tick()
	end
	changed()
end

local dismissed = {} -- group members whose row was taken off by hand: an open portal gives them no new one
function Core.remove(e)
	if e and e.key and e.state == "grouped" then dismissed[e.key] = true end
	removeEntry(e)
	changed()
end

function Core.clear()
	for i = #queue, 1, -1 do
		if queue[i].state == "grouped" then dismissed[queue[i].key] = true end
		queue[i] = nil
	end
	changed()
end

function Core.kick(e)
	local fn = (C_PartyInfo and C_PartyInfo.UninviteUnit) or UninviteUnit
	log(L("Gruptan çıkar: UninviteUnit ", "Remove from group: UninviteUnit ") .. tostring(e.name))
	if fn then
		if not pcall(fn, e.name) and e.unit then pcall(fn, e.unit) end
	end
	e.kickAt, e.kickDue = nil, nil
end

-- Served customers whose removal time has come. The Forever client blocks UninviteUnit from a timer, so the ticker
-- only marks them (kickDue) and the next click of the one-key button removes them (Core.kickDue, from PostClick).
local AWAY_LIMIT = 120 -- seconds a grouped customer may stay in another city before the next key press removes them
-- ... when the invite choice asks for customers in our city ("Ask first" or "/who first"): who joins from another city
-- has 30 s to come (idea from LootFever, GitHub PR 4)
local AWAY_LIMIT_SAME = 30
function Core.awayLimit()
	local mode = ns.Ask and ns.Ask.mode()
	return (mode == "ask" or mode == "who") and AWAY_LIMIT_SAME or AWAY_LIMIT
end
function Core.kickDueList(except)
	local list = {}
	for _, e in ipairs(queue) do
		if e ~= except and e.kickDue and e.state == "grouped" and (e.awayOut or e.through or not pending(e))
			and not (trade and not trade.done and trade.entry == e) then
			list[#list + 1] = e
		end
	end
	return list
end

function Core.kickDue(except)
	if not canInvite() then -- their group: nobody can be removed, we leave it
		local done = not except and Core.doneInTheirs(true)
		if done then Core.leaveNow(done) end
		return done and 1 or 0
	end
	local list = Core.kickDueList(except)
	for _, e in ipairs(list) do Core.kick(e) end
	if #list > 0 then C_Timer.After(0.3, changed) end
	return #list
end

-- ---------------------------------------------------------------------------------------------
-- Group changes and system messages

-- Our own raid target icon (star by default) while the service is on and we are in a group, so customers spot us in
-- the crowd. The Forever client lets addon code set an icon only from a click (a call from an event or a timer is
-- blocked with the "only available to the Blizzard UI" window), so the one-key button does it with a secure /tm
-- macro line, added to the next click (see Core.nextAction). It is offered once per group, and only while we have no icon: GetRaidTargetIndex may be a
-- secret value here, which addon code may not compare: only its type is asked, which is allowed. Setting the icon we
-- already have would take it off. In a raid only the leader and assistants may set icons.
local markTried -- the step was clicked in this group: not offered again until we leave it

function Core.markIcon() return math.max(1, math.min(8, math.floor(tonumber(db.selfMarkIcon) or 1))) end

function Core.needsMark()
	if markTried or not (db and db.enabled and db.selfMark and inGroup()) then return false end
	if IsInRaid and IsInRaid() and not (UnitIsGroupLeader("player") or (UnitIsGroupAssistant and UnitIsGroupAssistant("player"))) then
		return false
	end
	if not GetRaidTargetIndex then return false end
	local ok, none = pcall(function() return type(GetRaidTargetIndex("player")) == "nil" end)
	return ok and none
end

function Core.markClicked()
	log(L("İşaret: /tm tıklandı", "Mark: /tm clicked"))
	markTried = true
	C_Timer.After(0.3, changed)
end

local lastGroupSize
function Core.onRoster()
	local size = inGroup() and groupSize() or 0
	if size == 0 then Core.freshGroup = nil elseif (lastGroupSize or 0) == 0 then Core.freshGroup = db.enabled end
	if size ~= lastGroupSize then
		log(L("Grup: ", "Group: ") .. (size == 0 and L("yok", "none") or (size .. L(" kişi", " players"))))
		lastGroupSize = size
	end
	if not inGroup() then Core.leaveAt, Core.leftTheirs = nil, nil end
	if not inGroup() then markTried, dismissed, Core.ourRaid = nil, {}, nil end -- the next group gets the mark again
	if inRaid() and Core.raidAsked and now() - Core.raidAsked < 10 then Core.ourRaid = true end -- until the group ends
	local units = groupUnits()
	local mage, certain = Core.mageGroup()
	Core.mageWait = mage and not certain or nil
	for i = #queue, 1, -1 do
		local e = queue[i]
		local unit = Core.unitFor(e, units)
		if unit and mage and e.state ~= "grouped" then
			if certain then Core.leaveToMage(e) end
		elseif unit then
			e.unit = unit
			if e.state ~= "grouped" then
				e.state, e.joinedAt = "grouped", now()
				e.byHand, e.unsure, e.saidAway, e.saidCity = nil, nil, nil, nil
				release(e.key) -- they took an invite: an earlier no is over
				onJoined(e)
			end
		else
			e.unit = nil
			if e.state == "grouped" then -- left (or was removed): done
				reportUnpaid(e)
				-- seen in another city until they left, or they said so: the next request is not an invite at once either
				if (e.awaySince or e.saidAway) and not (e.ported or e.served) then hold(e.key, "away", e.saidCity) end
				table.remove(queue, i)
			end
		end
	end
	if db.enabled and not Core.isAfk() then
		for _, e in ipairs(queue) do -- pressed for already, or invited by itself; the others wait for the key (Core.nextInvite)
			-- who asked in Trade is not invited from out in the world (after a journey with the scroll)
			local far = e.public and db.citiesOnly and not Core.inCity()
			if e.state == "waiting" and not far and roomLeft() > 0 and canInvite() and (e.byHand or e.auto or db.autoInvite) then invite(e, true) end
		end
	end
	changed()
	if certain then Core.atMage(mage, units) end
end

-- The request the one-key button invites next, or nil: the oldest one of the last 5 minutes that nothing holds back,
-- with room in our group. An older one was most likely served by someone else.
Core.REQUEST_FRESH = 300
function Core.nextInvite()
	if not canInvite() then return nil end
	local room = roomLeft() > 0
	local raid = db.autoRaid and inGroup() and not inRaid()
	if not (room or raid) then return nil end
	for _, e in ipairs(queue) do
		if (e.state == "new" or e.state == "waiting") and e.askedAt and now() - e.askedAt <= Core.REQUEST_FRESH and not (e.byHand and not room)
			and not (e.public and db.citiesOnly and not Core.inCity()) and not Core.held(e) then
			local step = ns.Ask.step(e) -- their city first: a look with /who, or the answer to our question
			if step then return step end
			if step == nil then return { kind = "invite", entry = e, icon = ns.ICON_INVITE,
				text = L("Davet et: ", "Invite: ") .. e.short .. "  (" .. P.describe(e, not ns.isTr()) .. ")" } end
		end
	end
	return nil
end

local function systemPattern(fmt)
	if type(fmt) ~= "string" then return nil end
	fmt = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)")
	return "^" .. fmt .. "$"
end
Core.systemPattern = systemPattern
local DROP_PATTERNS -- built at login, when the game's strings are loaded

-- ---------------------------------------------------------------------------------------------
-- Another mage's group. Some take us into their raid and sell their own portals there, to people who then hear our
-- prices too. With the service on we stay out of it (db.refuseMages): their invite is declined, nobody in their group is
-- taken for a customer, and their group or raid is left at once, however we got in. Not where the mage wants to be there:
-- a friend, the guild, who we wrote to or asked for a layer (Core.known); there we stay and serve nobody.

Core.mageMet = {} -- key = when we saw them in another mage's group: we do not ask to join them for 30 minutes
function Core.metWithMage(e)
	for key, at in pairs(Core.mageMet) do
		if now() - at > 1800 then Core.mageMet[key] = nil elseif sameKey(key, e.key) then return true end
	end
	return false
end

-- The mage whose group we are in, and true once that is certain; nil in our own group, a customer's, or the one we
-- travelled to. What was found holds until somebody else leads: a customer's row goes when they are served.
function Core.mageGroup()
	if not inGroup() then Core.mageLead = nil return nil end
	if not db.enabled or db.refuseMages == false or not UnitIsGroupLeader or UnitIsGroupLeader("player") then return nil end
	for _, u in ipairs(groupUnits()) do
		local ok, leads = pcall(UnitIsGroupLeader, u)
		if ok and not (issecretvalue and issecretvalue(leads)) and leads then
			local named, first, second = pcall(UnitName, u)
			if not named or (issecretvalue and (issecretvalue(first) or issecretvalue(second))) then return nil end
			local name = fullName(first, second)
			local key = name and keyOf(name)
			if not key then return nil end
			local lead = Core.mageLead
			if not lead or lead.key ~= key then
				local has, guid = pcall(UnitGUID, u)
				lead = { key = key, name = plain(name) or name, at = now(), guid = has and not (issecretvalue and issecretvalue(guid)) and guid or nil }
				Core.mageLead = lead
			end
			if lead.mage == nil then
				local _, class
				ok, _, class = pcall(UnitClass, u)
				if Core.rowOf(name) or ns.Travel and ns.Travel.isHost(key) then
					lead.mage = false
				elseif ok and type(class) == "string" and not (issecretvalue and issecretvalue(class)) then
					lead.mage = class == "MAGE"
				elseif now() - lead.at > 5 then
					lead.mage = false
				end
			end
			if lead.mage == false then return nil end
			return lead.name, lead.mage == true
		end
	end
	return nil
end

-- A request of somebody in that mage's group: no invite and no whisper. The row stays, with its Invite button.
function Core.leaveToMage(e)
	if e.withMage and e.state == "new" then return end
	log(L("Başka bir mage'in grubunda, bırakıldı: ", "In another mage's group, left to them: ") .. tostring(e.short))
	e.withMage, e.state, e.invitedAt, e.askedAt = true, "new", nil, nil
	e.byHand, e.auto, e.joinAsk, e.notLeader = nil, nil, nil, nil
	dropWhispers(e.name)
end

-- Seen on a roster change, and each second while the leader's class is not known yet.
function Core.atMage(name, units)
	local lead = Core.mageLead
	for _, u in ipairs(units) do
		local ok, first, second = pcall(UnitName, u)
		if ok and not (issecretvalue and (issecretvalue(first) or issecretvalue(second))) then
			local member = fullName(first, second)
			if member and keyOf(member) then Core.mageMet[keyOf(member)] = now() end
		end
	end
	if not lead.said then
		lead.said = true
		-- (a group that stood before the service was switched on is the mage's own business)
		if Core.freshGroup and not Core.known(lead.key, lead.guid) then lead.leave = 3 end
		Print(string.format(lead.leave and L("%s bir mage, bu grupta o hizmet veriyor: gruptan çıkılıyor.",
			"%s is a mage and serves this group: leaving it.") or L("%s bir mage, bu grupta o hizmet veriyor: gruptakiler müşteri sayılmıyor.",
			"%s is a mage and serves this group: its members are not taken as customers."), name))
	end
	if (lead.leave or 0) > 0 and not (IsInInstance and IsInInstance()) then
		lead.leave = lead.leave - 1
		log(L("Başka mage'in grubu, çık: LeaveParty ", "Another mage's group, leave: LeaveParty ") .. name)
		local fn = (C_PartyInfo and C_PartyInfo.LeaveParty) or LeaveParty
		if fn then pcall(fn) end
	end
end

-- Somebody the mage groups with on purpose: a friend, a guild member, who we wrote to in the last 10 minutes, or who was
-- asked for a layer (LayerSwap asks with an addon message; see start).
Core.wroteTo = {}
function Core.known(key, guid)
	for other, at in pairs(Core.wroteTo) do
		if now() - at > 600 then Core.wroteTo[other] = nil elseif sameKey(other, key) then return true end
	end
	if not guid then return false end
	local function knows(fn)
		local ok, yes = pcall(fn, guid)
		return ok and not (issecretvalue and issecretvalue(yes)) and yes and true or false
	end
	return C_FriendList and C_FriendList.IsFriend and knows(C_FriendList.IsFriend) or IsGuildMember and knows(IsGuildMember)
		or C_BattleNet and C_BattleNet.GetAccountInfoByGUID and knows(C_BattleNet.GetAccountInfoByGUID) or false
end

-- An invite of another mage while the service is on: declined. Not of a customer, who we asked for a journey, or somebody
-- known (above). True when it is declined (or not certain yet).
function Core.refuseMage(name, ...)
	if not db.enabled or db.refuseMages == false or type(name) ~= "string" or (issecretvalue and issecretvalue(name)) then return false end
	local key, guid = keyOf(name), nil
	for i = 1, select("#", ...) do
		local v = select(i, ...)
		if not (issecretvalue and issecretvalue(v)) and type(v) == "string" and v:find("^Player%-") then guid = v end
	end
	if not (key and guid and GetPlayerInfoByGUID) or Core.rowOf(name) then return false end
	if ns.Travel and (ns.Travel.findAsked(name) or ns.Travel.isHost(key)) then return false end
	if Core.known(key, guid) then return false end
	local tries = 0
	local function look()
		local ok, _, class = pcall(GetPlayerInfoByGUID, guid)
		if not ok or (issecretvalue and issecretvalue(class)) or type(class) ~= "string" or class == "" then
			tries = tries + 1
			if tries <= 10 then -- the game asks its server for a player it has not seen
				C_Timer.After(0.2, function()
					if not inGroup() and not (StaticPopup_Visible and not StaticPopup_Visible("PARTY_INVITE")) and look() == false then Core.onInvited() end
				end)
				return true
			end
			return false
		end
		if class ~= "MAGE" then return false end
		log(L("Başka mage'in daveti reddedildi: DeclineGroup ", "Another mage's invite declined: DeclineGroup ") .. name)
		if DeclineGroup then pcall(DeclineGroup) end
		local function close() if StaticPopup_Hide then pcall(StaticPopup_Hide, "PARTY_INVITE") end end
		close()
		C_Timer.After(0, close) -- the game may open its window after us
		if now() - (Core.mageSaid and Core.mageSaid[key] or -1000) > 300 then
			Core.mageSaid = Core.mageSaid or {}
			Core.mageSaid[key] = now()
			Print(string.format(L("%s bir mage: grup daveti reddedildi (servis açık).", "%s is a mage: their group invite was declined (the service is on)."),
				plain(name) or name))
		end
		return true
	end
	return look()
end

-- The customer is in a group already: we ask to be let into it, as the game's "Request to join" does (WoW Forever and
-- retail; Classic Era has no such request). Its leader gets the question, and a yes brings us their invite. One of them
-- at a time, once per request, and not while anybody is with us. An empty text ("joinAsked") switches it off.
function Core.joinFn() return C_PartyInfo and C_PartyInfo.RequestInviteFromUnit or nil end
function Core.canAskJoin(e)
	if not (db.enabled and Core.joinFn()) or Core.text("joinAsked") == "" or Core.isAfk() then return false end
	if inRaid() or inGroup() and groupSize() > 1 or Core.metWithMage(e) then return false end
	local why = Core.held(e)
	if why and why ~= "limit" and not e.byHand then return false end
	for _, other in ipairs(queue) do
		if other ~= e and other.state ~= "grouped" and (other.joinAsk or other.joinAskedAt and now() - other.joinAskedAt < 60) then return false end
	end
	return true
end

-- Once a second. A refused invite leaves us in a group of our own for some seconds (the game's way): asked after it.
Core.JOIN_WAIT = 10
function Core.askJoin()
	for _, e in ipairs(queue) do
		if e.joinAsk then
			local why = Core.held(e)
			if e.state ~= "invited" or why and why ~= "limit" then
				e.joinAsk = nil
			elseif not inGroup() then
				e.joinAsk = nil
				log(L("Grubuna katılma isteği: RequestInviteFromUnit ", "Asked to join their group: RequestInviteFromUnit ") .. tostring(e.name))
				local told = e.groupTold
				e.groupTold = true
				if pcall(Core.joinFn(), e.name) then
					e.joinAskedAt = now()
					if not told then whisperT(e, "joinAsked") end
				elseif not told then
					whisperT(e, "inGroup")
				end
				return true
			elseif groupSize() > 1 or now() - e.joinAsk > Core.JOIN_WAIT then -- somebody joined us meanwhile
				e.joinAsk = nil
				if not e.groupTold then
					e.groupTold = true
					whisperT(e, "inGroup")
				end
			end
		end
	end
end

-- An invite comes while we wait for one: the mage accepts it in the game's own window.
function Core.onInvited()
	for _, e in ipairs(queue) do
		if e.joinAskedAt and e.state == "invited" and now() - e.joinAskedAt < 120 then
			local line = string.format(L("%s için grup daveti geldi: kabul et", "A group invite came, for %s: accept it"), e.short)
			Core.alert(line)
			Print(line)
			return
		end
	end
end

local function onSystem(text)
	if type(text) ~= "string" then return end
	if ns.Who.heard(text) then return end
	if ns.Travel then ns.Travel.onSystem(text) end
	for _, drop in ipairs(DROP_PATTERNS or {}) do
		local who = text:match(drop.pattern)
		if who then
			local e = Core.findByName(who)
			if e and not sameKey(e.key, keyOf(who)) then e = nil end -- another player of that first name
			if drop.declined and not (e and e.state == "grouped") then
				-- under the game's spelling and the row's: with no row (taken off, or before a /reload) it counts too
				if keyOf(who) then hold(keyOf(who), drop.declined) end
				if e and e.key ~= keyOf(who) then hold(e.key, drop.declined) end
				if ns.Travel and ns.Travel.onDeclined then ns.Travel.onDeclined(who) end
			end
			if e and e.state ~= "grouped" then
				e.refusedAt = now() -- the invite whisper waiting for this invite is not sent
				if drop.keep then
					-- already in a group: often their own, and they invite us. The request stays, so once we are in
					-- their group the button offers the trade as usual (an unanswered invite still times out)
					log(L("Zaten grupta, davetini bekliyor: ", "Already in a group, waiting for their invite: ") .. tostring(e.short))
					-- we ask to join theirs (Core.askJoin, in a moment); else they are told once why no invite came
					if not e.joinAskedAt or e.byHand then
						e.joinAsk = Core.canAskJoin(e) and now() or nil
					end
					if not (e.joinAsk or e.groupTold) then
						e.groupTold = true
						whisperT(e, "inGroup")
					end
				elseif drop.declined and db.enabled then -- with the service off the row goes, as the other requests did
					local ours = drop.ask and e.state == "invited"
					-- the row stays for the mage (Core.held); the one-key button offers it again after a new request only
					e.state, e.invitedAt, e.askedAt = "new", nil, nil
					if ours then askAgain(e) end
				else
					removeEntry(e)
				end
				changed()
			end
			return
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Spells cast

-- Our own portal: while the service is on, a click on it needs a second click within 3 seconds, so the mage does
-- not go through by mistake while serving. The game has no confirmation for it and an addon cannot stop a click on
-- the world, except by turning the press into a camera turn (MouselookStart), which is what is done here; the next
-- click goes through. With the service off it is not touched.

local portalUntil = 0 -- our portal stands about a minute
local armedAt, looking

-- The thing under the mouse, as the game's tooltip names it: a portal object (no unit), or nil.
local function portalUnderMouse()
	if now() > portalUntil then return false end
	if not (GameTooltip and GameTooltip:IsShown()) then return false end
	if GameTooltip.GetUnit then
		local ok, _, unit = pcall(GameTooltip.GetUnit, GameTooltip)
		if ok and unit then return false end
	end
	local line = _G.GameTooltipTextLeft1
	local ok, text = pcall(function() return line and line:GetText() end)
	if not ok or type(text) ~= "string" or (issecretvalue and issecretvalue(text)) then return false end
	return text:lower():find("portal", 1, true) ~= nil
end

-- The press is on the 3D world, not on a window.
local function onWorld()
	local f
	if GetMouseFoci then
		local ok, list = pcall(GetMouseFoci)
		f = ok and type(list) == "table" and list[1] or nil
	elseif GetMouseFocus then
		local ok, one = pcall(GetMouseFocus)
		f = ok and one or nil
	end
	return f == nil or f == WorldFrame
end

-- A mouse press: true when it was held back (the first click on our portal).
function Core.guardPortalClick(button)
	if not (db and db.enabled and db.portalConfirm) then return false end
	if button ~= "RightButton" and button ~= "LeftButton" then return false end
	if not (onWorld() and portalUnderMouse()) then return false end
	if armedAt and now() - armedAt <= 3 then
		armedAt = nil
		log(L("Kendi portalına ikinci tık: geçiliyor", "Second click on your own portal: going through"))
		return false
	end
	if not MouselookStart or InCombatLockdown() then return false end
	if not pcall(MouselookStart) then return false end
	armedAt, looking = now(), true
	log(L("Kendi portalına tık: durduruldu", "Click on your own portal: held back"))
	local msg = L("Kendi portalın! Geçmek için 3 sn içinde tekrar tıkla.", "Your own portal! Click again within 3 s to go through.")
	if UIErrorsFrame and UIErrorsFrame.AddMessage then UIErrorsFrame:AddMessage(msg, 1, 0.82, 0) else Print(msg) end
	return true
end

function Core.portalMouseUp()
	if looking then
		looking = nil
		if MouselookStop then pcall(MouselookStop) end
	end
end

-- Our portals that stand now: city code -> when it closes. Two can stand at once (Undercity, then Thunder Bluff).
local openPortals, lastPortal = {}, nil
local portalMap -- the map we stood on when we last cast a portal
local portalStood = {} -- city code -> when its portal closed or closes; kept a while longer than the portal
local PORTAL_SEEN = 60 -- seconds after it closed in which someone in that city still counts as gone through it
-- The city a group member stands in with us, true when it has no name we know, nil when they are not next to us. Nobody
-- counts as gone through a portal to the city they were already in.
function Core.seenAt(e)
	return Core.isNear(e) and (Core.currentCity() or true) or nil
end

function Core.portalOpened(code)
	portalUntil = now() + 65
	-- not one to the city we stand in: everyone here would count as gone through it
	if code ~= Core.currentCity() then portalStood[code] = now() + (ns.PORTAL_SECONDS or 60) end
	openPortals[code], lastPortal = now() + (ns.PORTAL_SECONDS or 60), code
	portalMap = unitMap("player")
end

-- Are we still on the map where our last portal was cast? Once we take the portal ourselves, everyone left
-- behind is on another map than ours, and that says nothing about them. Unknown: yes.
function Core.atPortal()
	local mine = unitMap("player")
	if issecretvalue and (issecretvalue(mine) or issecretvalue(portalMap)) then return true end
	return portalMap == nil or mine == nil or mine == portalMap
end

-- The city this group member is in, when a portal of ours to it stands or stood a moment ago: else nil.
local function portalCityOf(e)
	local unit = e and e.unit
	if not (unit and UnitExists and UnitExists(unit)) or e.remote then return nil end
	local id = unitMap(unit)
	if issecretvalue and issecretvalue(id) then return nil end
	if type(id) ~= "number" then return nil end
	-- a quarter of a city may have a map of its own: the map above it counts too
	local ok, info
	if C_Map.GetMapInfo then ok, info = pcall(C_Map.GetMapInfo, id) end
	local above = ok and type(info) == "table" and info.parentMapID or nil
	if issecretvalue and issecretvalue(above) then above = nil end
	for code, closes in pairs(portalStood) do
		local d = ns.DEST[code]
		if d and code ~= e.seenHere and now() <= closes + PORTAL_SEEN then
			if d.map and (d.map == id or d.map == above) then return code end
			local zone = Core.zoneOf(unit)
			if type(zone) == "string" and not (issecretvalue and issecretvalue(zone)) and zone:lower() == d.name:lower() then return code end
		end
	end
	return nil
end

-- A customer who stood with us is now in the city of our portal: they went through it, whatever city they had named.
-- Who did not tip is asked about at once (before, only when they left the group), and the removal is due soon.
local function wentThrough(e, code)
	if not e.ported then countCustomer(e) end
	if e.dest ~= code then e.dest, e.assumed = code, true end
	e.ported, e.gone, e.through = true, true, true
	log(L("Portaldan geçti: ", "Went through the portal: ") .. tostring(e.short) .. " (" .. code .. ", tip " .. tostring(e.tip or 0) .. ")")
	kickThrough(e)
	reportUnpaid(e)
end

-- The whole seconds the portal to this city still stands, or nil (a closed one is forgotten).
local function portalLeft(code)
	local closes = code and openPortals[code]
	if not closes then return nil end
	local left = math.floor(closes - now())
	if left < 1 then
		openPortals[code] = nil
		return nil
	end
	return left
end

-- Our portal that still stands: the one to `code` when given, else the last one cast (or another one still open).
-- Its city code and the whole seconds left, else nil.
function Core.openPortal(code)
	if code then
		local left = portalLeft(code)
		if left then return code, left end
		return nil
	end
	local left = portalLeft(lastPortal)
	if left then return lastPortal, left end
	local best, bestLeft
	for c in pairs(openPortals) do
		local l = portalLeft(c)
		if l and (not bestLeft or l > bestLeft) then best, bestLeft = c, l end
	end
	return best, bestLeft
end

-- Our portal opened in a party: a member with no row (they invited us to their group, or asked in words we did not
-- catch) gets one, as a customer of this portal, so the one-key button offers the trade for the tip and leaving
-- without one is reported, as for anyone. Not in a raid (a raid is not a customer group), only with the service on.
-- Customers in our group who still wait to go through a city's portal: city code -> how many, and city code ->
-- their names. A customer counts from joining the group until they went through the portal (e.gone: seen on
-- another map after it was opened) or left the group. The portal buttons show the number.
function Core.portalWaiting()
	local count, names = {}, {}
	for _, e in ipairs(queue) do
		if e.state == "grouped" and e.dest and not e.gone then
			count[e.dest] = (count[e.dest] or 0) + 1
			names[e.dest] = names[e.dest] or {}
			table.insert(names[e.dest], e.short)
		end
	end
	return count, names
end

-- A raid is one only when it is ours: the addon turned the party into it ("turn the party into a raid when it is
-- full") and we lead it.
-- later: the portal stands already (the ticker looks for who joined since): only members next to us, and nobody whose
-- row was taken off by hand.
function Core.addPortalMembers(code, later)
	if not (db.enabled and inGroup()) then return end
	if Core.mageGroup() then return end
	if inRaid() and not (Core.ourRaid and UnitIsGroupLeader and UnitIsGroupLeader("player")) then return end
	local added = false
	for _, u in ipairs(groupUnits()) do
		local ok, first, second = pcall(UnitName, u)
		local readable = ok and not (issecretvalue and (issecretvalue(first) or issecretvalue(second)))
		local name = readable and fullName(first, second) or nil
		local key = name and keyOf(name)
		local known = readable and name ~= nil and first ~= UNKNOWNOBJECT and first ~= "Unknown" -- still loading
		local host = key and ns.Travel and ns.Travel.isHost(key) -- who invited us to travel to them is no customer
		if key and known and not host and not isMe(name) and not Core.findByName(name) and #queue < 40
			and not (later and (dismissed[key] or not Core.isNear({ unit = u }))) then
			local e = { key = key, first = firstOf(key), name = name, short = plain(name) or name, state = "grouped",
				dest = code, portal = true, ported = true, assumed = true, unasked = true, water = false, food = false, at = now(), joinedAt = now(),
				tip = 0, source = L("Grup", "Group"), unit = u }
			queue[#queue + 1] = e
			takePaidAhead(e)
			countCustomer(e)
			scheduleKick(e)
			e.seenHere = Core.seenAt(e)
			added = true
			log(L("Satırı olmayan grup üyesi portalı kullanıyor: ", "A group member with no row takes the portal: ") .. e.short)
		end
	end
	return added
end

local PORTAL_SPELLS, CONJURE_SPELLS = {}, {}
for code, d in pairs(ns.DEST) do PORTAL_SPELLS[d.portal] = code end
for _, id in ipairs(ns.CONJURE_WATER) do CONJURE_SPELLS[id] = true end
for _, id in ipairs(ns.CONJURE_FOOD) do CONJURE_SPELLS[id] = true end

local function onSpell(unit, _, spellId)
	if unit ~= "player" then return end
	if ns.Travel then ns.Travel.onSpell(spellId) end
	local code = PORTAL_SPELLS[spellId]
	if code or CONJURE_SPELLS[spellId] then log(L("Büyü: ", "Spell: ") ..tostring(Core.spellName(spellId) or spellId)) end
	if code then
		Core.portalOpened(code)
		addStat("portals", 1)
		-- who is with us for this portal (an earlier portal's customers keep theirs: they may be on a loading screen)
		for _, e in ipairs(queue) do
			if not e.ported then e.seenHere = Core.seenAt(e) end
		end
		for _, e in ipairs(queue) do
			-- who named no city and is in another city (Trade chat is shared) is not here for this portal
			local unnamed = not e.dest and (e.portal or inviteOnly(e)) and not Core.isAway(e)
			if e.state == "grouped" and (e.dest == code or unnamed) and not e.ported then
				-- no city named ("inv" alone, as the advert asks): taken to want this one. Before, such a customer
				-- was never marked, so no trade for the tip was offered and leaving without one was not reported
				if not e.dest then e.assumed = true end
				e.ported, e.dest, e.seenHere = true, code, Core.seenAt(e)
				countCustomer(e)
				scheduleKick(e) -- the one-key button now offers the trade for the tip (step 3b)
			end
		end
		Core.addPortalMembers(code)
		-- how long it stays open, counting down on screen
		if ns.UI and ns.UI.showPortalTimer then ns.UI.showPortalTimer(code, ns.PORTAL_SECONDS) end
		if db.partyAnnounce then groupSay(Core.fill(Core.takeText("portalUp"), { dest = code })) end
		changed()
	elseif CONJURE_SPELLS[spellId] then
		C_Timer.After(0.5, changed)
	elseif trade and not trade.done then
		-- the unlocking scroll worked on the box in the trade window
		local name = (Core.spellName(spellId) or ""):lower()
		if name:find("unlock", 1, true) or name:find("khadgar", 1, true) then
			trade.unlocked = true
			addStat("boxes", 1)
			changed()
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- Trade

local function freeTradeSlot()
	for i = 1, (MAX_TRADABLE_ITEMS or 6) do
		if not GetTradePlayerItemInfo(i) then return i end
	end
	return nil
end

-- Puts stacks into the trade window, one every 0.3 s. `kinds` is a list of item lists (ns.WATER_ITEMS / ns.FOOD_ITEMS),
-- one entry per stack. The bag stack is looked up at each step: a stack already in the window is locked, so the next
-- lookup finds another one. Returns how many stacks the bags can give right now.
local function placeInTrade(t, kinds)
	t.pending = t.pending or {}
	local avail, used = 0, {}
	for _, ids in ipairs(kinds) do
		used[ids] = (used[ids] or 0) + 1
		if used[ids] <= #Core.findStacks(ids) then
			t.pending[#t.pending + 1] = ids
			avail = avail + 1
		end
	end
	if t.placing or #t.pending == 0 then return avail end
	t.placing = true
	local function step()
		local ids = table.remove(t.pending, 1)
		if not ids or trade ~= t or not (TradeFrame and TradeFrame:IsShown()) then
			t.placing = false
			return
		end
		local slot = freeTradeSlot()
		local item = Core.findStacks(ids)[1]
		if not slot then
			t.placing, t.pending = false, {}
			return
		end
		if item then
			log(L("Trade'e koy: çanta ", "Put in trade: bag ") .. tostring(item.bag) .. "/" .. tostring(item.slot)
				.. L(" -> yuva ", " -> slot ") .. tostring(slot))
			if ClearCursor then ClearCursor() end
			if pickup and pcall(pickup, item.bag, item.slot) then pcall(ClickTradeButton, slot) end
		end
		C_Timer.After(0.3, step)
	end
	step()
	return avail
end

local function stacksOf(ids, n)
	local list = {}
	for _ = 1, math.max(0, math.floor(tonumber(n) or 0)) do list[#list + 1] = ids end
	return list
end

-- Puts the customer's water and food stacks into the trade window.
function Core.fillTrade()
	local t = trade
	if not (t and t.entry) then return end
	local e = t.entry
	Core.foodOnly(e, "NPC")
	local level = Core.levelOf(e, nil) or Core.levelOf(nil, "NPC")
	local kinds = {}
	if e.water then
		t.plannedWater = true
		for _, ids in ipairs(stacksOf(Core.usableItems(ns.WATER_ITEMS, level), e.stacks or db.waterStacks)) do kinds[#kinds + 1] = ids end
	end
	if e.food then
		t.plannedFood = true
		for _, ids in ipairs(stacksOf(Core.usableItems(ns.FOOD_ITEMS, level), (not e.water and e.stacks) or db.foodStacks)) do kinds[#kinds + 1] = ids end
	end
	if placeInTrade(t, kinds) == 0 then
		Print(L("Çantada uygun su/yemek yok. Önce büyü ile yap.", "No suitable water/food in the bags. Conjure some first."))
	end
end

-- A tip of at least db.bonusMinCopper: water and food stacks as a gift, for the kinds the player is not getting yet.
local function giveBonus(t)
	if t.bonusGiven or not (db.enabled and db.bonusOn) then return end
	local min = tonumber(db.bonusMinCopper) or 0
	if min <= 0 or (t.money or 0) < min then return end
	t.bonusGiven = true
	local level = (t.entry and Core.levelOf(t.entry)) or Core.levelOf(nil, "NPC")
	local kinds = {}
	-- no water for a class that uses no mana
	if not t.plannedWater and (t.water or 0) == 0 and Core.usesMana("NPC") ~= false then
		for _, ids in ipairs(stacksOf(Core.usableItems(ns.WATER_ITEMS, level), db.bonusWater)) do kinds[#kinds + 1] = ids end
	end
	if not t.plannedFood and (t.food or 0) == 0 then
		for _, ids in ipairs(stacksOf(Core.usableItems(ns.FOOD_ITEMS, level), db.bonusFood)) do kinds[#kinds + 1] = ids end
	end
	if #kinds == 0 then return end
	local n = placeInTrade(t, kinds)
	local who = (t.entry and t.entry.short) or t.name or "?"
	if n > 0 then
		Print(string.format(L("%s %s tip koydu: hediye su/yemek trade'e ekleniyor.", "%s put in a %s tip: adding gift water/food to the trade."),
			tostring(who), Core.money(t.money)))
	else
		Print(string.format(L("%s %s tip koydu ama çantada hediye için su/yemek yok.", "%s put in a %s tip, but there is no water/food in the bags for a gift."),
			tostring(who), Core.money(t.money)))
	end
end

local function playerMoney()
	if not GetMoney then return nil end
	local ok, m = pcall(GetMoney)
	return ok and tonumber(m) or nil
end

-- What we put in the trade window right now (water and food items) and the gold the other player offers. Read only
-- while the window is open: as it closes the slots empty and would read as nothing.
local function justServed()
	for _, closes in pairs(portalStood) do
		if GetTime() <= closes + 300 then return true end
	end
	return false
end

local function snapshotTrade()
	if not trade or trade.done then return end
	if TradeFrame and not TradeFrame:IsShown() then return end
	local w, f = 0, 0
	for i = 1, (MAX_TRADABLE_ITEMS or 6) do
		local link = GetTradePlayerItemLink and GetTradePlayerItemLink(i)
		local id = type(link) == "string" and tonumber(link:match("item:(%d+)")) or nil
		if id then
			local _, _, n = GetTradePlayerItemInfo(i)
			n = tonumber(n) or 1
			if WATER_SET[id] then w = w + n elseif FOOD_SET[id] then f = f + n end
		end
	end
	trade.water, trade.food = w, f
	local ok, money = pcall(GetTargetTradeMoney)
	if ok and type(money) == "number" then trade.money = money end
	giveBonus(trade)
end

local function onTradeShow()
	Core.tradeAsk, Core.tradeOpen = nil, true
	Core.tradesShown = (Core.tradesShown or 0) + 1
	local ok, first, second = pcall(UnitName, "NPC")
	local name = ok and fullName(first, second) or nil
	trade = { name = name, entry = name and Core.findByName(name) or nil, money = 0, water = 0, food = 0, startMoney = playerMoney() }
	log(L("Trade açıldı: ", "Trade opened: ") .. tostring(name))
	if not trade.entry and db.enabled and name and inGroup() then
		-- a group member we have no row for: still count the tip
		for _, u in ipairs(groupUnits()) do
			for _, k in ipairs(unitKeys(u)) do
				if k == name:lower() then trade.member = true end
			end
		end
	end
	local e = trade.entry
	if e then e.tipTraded, e.trading = true, trade end
	if e and db.autoFillTrade and (e.water or e.food) then C_Timer.After(0.4, Core.fillTrade) end
	changed()
end

-- A trade ended. Called a second after "Trade complete." or after the window closed, so our gold is up to date:
-- the tip is the gold we gained during the trade (the offered gold is the fallback). A trade that was cancelled
-- (no "Trade complete." and no gold gained) counts nothing.
local function countTrade(t)
	if not t or t.done then return end
	local now = playerMoney()
	local gained = (now and t.startMoney) and (now - t.startMoney) or 0
	if not t.completed and gained <= 0 then
		t.done = true
		if trade == t then trade = nil end
		changed()
		return
	end
	t.done = true
	if trade == t then trade = nil end
	local money = gained > 0 and gained or (t.completed and t.money or 0)
	local e = t.entry or (t.name and Core.findByName(t.name)) or nil
	-- a group member with no row (they invited us, or asked in words we did not catch) took water or food without a
	-- tip: they get a row now, so leaving without a tip is reported like any customer's
	if not e and t.member and t.name and money <= 0 and (t.water > 0 or t.food > 0) then
		local key = keyOf(t.name)
		if key then
			e = { key = key, first = firstOf(key), name = t.name, short = plain(t.name) or t.name, state = "grouped",
				dest = nil, portal = false, water = false, food = false, at = GetTime(), joinedAt = GetTime(), tip = 0, source = "Trade",
				unasked = true }
			e.unit = Core.unitFor(e)
			queue[#queue + 1] = e
			takePaidAhead(e) -- a tip in an earlier trade
			log(L("Satırı olmayan grup üyesi tip vermeden su/yemek aldı: ", "A group member with no row took water/food without a tip: ") .. e.short)
		end
	end
	-- With the service off, gold is a tip when we just served: a portal of ours a moment ago, or water, food or a box in
	-- this very trade. Any other gold (a friend, a sale) is not counted then.
	local tipped = money > 0 and (e or t.member or db.enabled or justServed() or t.water > 0 or t.food > 0 or t.unlocked) and true or false
	if e or t.member or db.enabled or tipped then
		if money > 0 then addStat("gold", money) end
		if t.water > 0 then addStat("water", t.water) end
		if t.food > 0 then addStat("food", t.food) end
	end
	if e then
		e.tip = (e.tip or 0) + money
		if t.water > 0 then e.water = false end
		if t.food > 0 then e.food = false end
		-- a box in the bottom slot of a finished trade counts as opened even when the scroll's cast was not seen
		local opened = t.unlocked or (t.completed and t.hadBox)
		if opened then e.lockbox = false end
		if money > 0 then
			Core.forgetSent(e.key)
			whisperT(e, "thanks", { gold = Core.money(money) })
		end
		if t.water > 0 or t.food > 0 or opened then e.served = true end
		-- what they were given, kept for the no-tip whisper (the request itself is cleared once delivered)
		if t.water > 0 then e.gotWater = true end
		if t.food > 0 then e.gotFood = true end
		if opened then e.gotBox = true end
		if money > 0 or t.water > 0 or t.food > 0 or opened then countCustomer(e) end
		scheduleKick(e)
	end
	-- no row yet (they paid before joining, or we are in their group): kept for the row made for them later
	if not e and money > 0 and t.name then
		local key = keyOf(t.name)
		if key then
			local p = paidAhead[key]
			paidAhead[key] = { copper = (p and p.copper or 0) + money, at = GetTime() }
		end
	end
	if money > 0 and t.name then
		local key = keyOf(t.name)
		if key then Core.forgetSent(key) end
		for k in pairs(db.blacklist) do
			if key and sameKey(k, key) then unblacklist(k, true) end
		end
		-- they left the group first and paid after: the question about them goes
		if key and ns.UI and ns.UI.dropBlackAsk then ns.UI.dropBlackAsk(function(k) return sameKey(k, key) end) end
	end
	if tipped then
		local who = e and e.short or t.name
		if not e and not t.member then log(L("Grupta olmayan biri tip verdi: ", "A tip from someone not in the group: ") .. tostring(who) .. " (" .. Core.money(money) .. ")") end
		logTip(who, money, e and P.describe(e, not ns.isTr()) or nil)
		Print(string.format(L("%s tip verdi: %s", "%s tipped %s"), tostring(who), Core.money(money)))
		playSound()
	end
	changed()
end

local function finishTrade(t)
	local e = t and t.entry
	countTrade(t)
	if e and e.trading == t then
		e.trading = nil
		if e.reportLater then -- they went through or left while the gold was not counted yet
			e.reportLater = nil
			reportUnpaid(e)
		end
	end
end

local function onTradeDone()
	local t = trade
	if not t or t.done then return end
	t.completed, Core.tradeOpen = true, nil
	log(L("Trade tamamlandı: ", "Trade complete: ") .. tostring(t.name))
	C_Timer.After(1, function() finishTrade(t) end)
end

-- ---------------------------------------------------------------------------------------------
-- The next thing to do, for the big button: { kind = "spell"|"trade"|"idle", spell, icon, text, entry }

-- A stuck customer we went to: once they stand next to us, ask for the tip (or the city).
local function updateRemote()
	for _, e in ipairs(queue) do
		if e.remote and e.state == "grouped" and not e.arrived and not e.ported and Core.isNear(e) then
			e.arrived = true
			if e.dest then whisperT(e, "remoteHere") else whisperT(e, "whereTo", { dests = Core.destList(false, true) }) end
		end
	end
end

local function far(e) return e.remote and not e.arrived end

-- Must this customer tip before the portal?
local function tipNeeded(e)
	if (e.tip or 0) > 0 then return false end
	if e.remote then return db.remoteTipFirst and true or false end
	return db.tipFirst and true or false
end

-- Arcane Intellect ------------------------------------------------------------------------------
-- Does this unit have Arcane Intellect (or Brilliance)? true / false, nil when the game does not tell (a secret value).
function Core.hasIntBuff(unit)
	local ids, names = {}, {}
	for _, id in ipairs(ns.ARCANE_INT_AURAS) do
		ids[id] = true
		local n = Core.spellName(id)
		if n then names[n] = true end
	end
	for i = 1, 40 do
		local name, id
		if C_UnitAuras and C_UnitAuras.GetAuraDataByIndex then
			local ok, d = pcall(C_UnitAuras.GetAuraDataByIndex, unit, i, "HELPFUL")
			if not ok then return nil end
			if not d then return false end
			if issecretvalue and issecretvalue(d) then return nil end
			name, id = d.name, d.spellId
		elseif UnitBuff then
			local ok, n, _, _, _, _, _, _, _, sid = pcall(UnitBuff, unit, i)
			if not ok then return nil end
			if not n then return false end
			name, id = n, sid
		else
			return nil
		end
		if issecretvalue and (issecretvalue(name) or issecretvalue(id)) then return nil end
		if (id and ids[id]) or (name and names[name]) then return true end
	end
	return false
end

-- Our mana in percent, or nil when unknown.
function Core.manaPercent()
	if not (UnitPower and UnitPowerMax) then return nil end
	local ok, cur = pcall(UnitPower, "player", 0)
	local ok2, max = pcall(UnitPowerMax, "player", 0)
	if not (ok and ok2) or (issecretvalue and (issecretvalue(cur) or issecretvalue(max))) then return nil end
	cur, max = tonumber(cur), tonumber(max)
	if not (cur and max and max > 0) then return nil end
	return cur * 100 / max
end

-- The Arcane Intellect to cast on a player of this level: the highest rank we know that lands on them, as the name the
-- button casts ("Arcane Intellect(Rank 3)" when it is not our top rank), or nil.
function Core.intSpellFor(level)
	level = tonumber(level)
	local top = Core.knownRank(ns.ARCANE_INT)
	if not top then return nil end
	for i = #ns.ARCANE_INT, 1, -1 do
		local id = ns.ARCANE_INT[i]
		if spellKnown(id) and (not level or ns.ARCANE_INT_LEVELS[i] - 10 <= level) then
			local name = Core.spellName(id)
			if not name then return nil end
			if id == top then return name end
			local sub = (C_Spell and C_Spell.GetSpellSubtext) or GetSpellSubtext
			local ok, rank = pcall(sub or function() end, id)
			if ok and type(rank) == "string" and rank ~= "" and not (issecretvalue and issecretvalue(rank)) then
				return name .. "(" .. rank .. ")"
			end
			return nil -- no rank to name: the top one would not land on them
		end
	end
	return nil
end

-- Can our spell reach this unit? true / false, nil when unknown.
function Core.unitReady(unit)
	local function yes(fn, ...)
		if not fn then return nil end
		local ok, v = pcall(fn, ...)
		if not ok or (issecretvalue and issecretvalue(v)) then return nil end
		return v
	end
	if yes(UnitIsDeadOrGhost, unit) then return false end
	if yes(UnitIsConnected, unit) == false then return false end
	return true
end

-- The step: Arcane Intellect for a grouped customer who uses mana and has none, in reach, while our mana is at or above
-- db.buffIntMana percent. Given up after three presses that did not land (too low level, out of sight).
function Core.intBuffAction(isFar)
	if not db.buffInt then return nil end
	if not Core.knownRank(ns.ARCANE_INT) then return nil end
	local mana = Core.manaPercent()
	if not mana or mana < (tonumber(db.buffIntMana) or 20) then return nil end
	local display = Core.spellName(ns.ARCANE_INT[1]) or "Arcane Intellect"
	for _, e in ipairs(queue) do
		local unit = e.unit
		if e.state == "grouped" and unit and not isFar(e) and not e.ported and not e.kickDue and not e.awayOut
			and (e.intPresses or 0) < 3 and UnitExists and UnitExists(unit) and Core.usesMana(unit) == true
			and Core.unitReady(unit) and Core.hasIntBuff(unit) == false then
			local spell = Core.intSpellFor(Core.levelOf(e))
			local fn = (C_Spell and C_Spell.IsSpellInRange) or IsSpellInRange
			local inRange
			if spell and fn then
				local ok, r = pcall(fn, spell, unit)
				if ok and not (issecretvalue and issecretvalue(r)) then inRange = r == true or r == 1 end
			end
			if inRange == nil then inRange = interactDistance(unit, 4) end
			if spell and inRange then
				return { kind = "spell", spell = spell, unit = unit, entry = e, buff = true, icon = ns.ICON_INT,
					text = display .. ": " .. e.short }
			end
		end
	end
	return nil
end

local computeAction

-- Our mark and the removal of served customers ride along with the next click (portal, conjure, trade, scroll): the
-- game allows both only from a click. The mark is a /tm line before the action in the button's macro, the removal
-- runs in PostClick. Only when there is nothing else to click is either a step of its own.
function Core.nextAction()
	-- a journey to another zone, with the service on or off: nothing rides along, it is not our customers' group
	local go = db and ns.Travel and ns.Travel.step()
	if go then return go end
	local a = computeAction()
	if a and a.kind == "idle" and db and db.enabled and Core.isAfk() then
		a.text = L("AFK: yeni istekler duraklatıldı (hareket edince devam eder)", "AFK: new requests paused (goes on when you move)")
	end
	-- never the customer this very click is for (a trade for their tip)
	local due = a and db and db.enabled and Core.kickDueList(a.entry) or {}
	if #due > 0 and not canInvite() then -- their group: nobody can be removed there, we leave it once nobody waits
		local done = not a.entry and Core.doneInTheirs(true)
		if done and a.kind == "idle" then
			a = { kind = "kick", icon = ns.ICON_KICK, text = L("Gruptan çık: ", "Leave the group: ") .. done.short }
		elseif done then
			a.kickWith = true
			a.text = a.text .. L("  + gruptan çık: ", "  + leave the group: ") .. done.short
		end
	elseif #due > 0 then
		local names = {}
		for _, e in ipairs(due) do names[#names + 1] = e.short end
		if a.kind == "idle" then
			a = { kind = "kick", icon = ns.ICON_KICK, text = L("Gruptan çıkar: ", "Remove from group: ") .. table.concat(names, ", ") }
		else
			a.kickWith = true
			a.text = a.text .. L("  + çıkar: ", "  + remove: ") .. table.concat(names, ", ")
		end
	end
	if a and Core.needsMark() then
		local i = Core.markIcon()
		if a.kind == "spell" or a.kind == "item" or a.kind == "trade" or a.kind == "kick" or a.kind == "invite" or a.kind == "who" then
			a.markWith = i
			a.text = a.text .. L("  + işaret (", "  + mark (") .. ns.markName(i) .. ")"
		elseif a.kind == "idle" then
			return { kind = "mark", marker = i, icon = ns.MARK_TEXTURE .. i,
				text = L("Kendini işaretle: ", "Mark yourself: ") .. ns.markName(i) .. L(" (müşteriler seni bulsun)", " (so customers find you)") }
		end
	end
	return a
end

computeAction = function()
	if not db or not db.enabled then
		return { kind = "idle", icon = ns.ICON_IDLE, text = L("Servis kapalı", "Service off") }
	end
	updateRemote()
	local known = Core.knownDests()
	local here = Core.currentCity() -- never the portal to the city we stand in

	-- 0. a lockbox customer in the open trade window: the unlocking scroll, then a click on their box
	local tr = trade
	if tr and not tr.done and not tr.unlocked and tr.entry and tr.entry.lockbox and TradeFrame and TradeFrame:IsShown() then
		local link = GetTradeTargetItemLink and GetTradeTargetItemLink((MAX_TRADABLE_ITEMS or 6) + 1)
		if not link then
			return { kind = "idle", icon = Core.unlockIcon(),
				text = L("Kutuyu en alttaki yuvaya ('Will not be traded') koyması bekleniyor: ",
					"Waiting for the lockbox in the bottom slot ('Will not be traded'): ") .. tr.entry.short }
		end
		if Core.unlockCount() == 0 then
			return { kind = "idle", icon = ns.ICON_UNLOCK, text = string.format(L("Çantada %s yok", "No %s in the bags"), ns.UNLOCK_NAME) }
		end
		return { kind = "item", item = namedItem(ns.UNLOCK_NAME), icon = Core.unlockIcon(), entry = tr.entry,
			text = L("Kutuyu aç: tıkla, sonra trade'deki kutuya tıkla", "Open the lockbox: click, then click the box in the trade") }
	end

	-- 1. a portal for grouped customers (a stuck one only once we are there); none without runes (unless the portals
	-- need none: Legacy talent Reagent Economy)
	local ready = Core.portalReady()
	local noRunes, awayWait
	for _, e in ipairs(queue) do
		if not ready and e.state == "grouped" and e.dest and not e.ported then
			noRunes = noRunes or { kind = "idle", icon = ns.ICON_RUNE,
				text = L("Rune of Portals bitti! Portal açılamaz: ", "Out of Rune of Portals! Can't open a portal: ") .. e.short }
		elseif e.state == "grouped" and e.dest and e.dest ~= here and not e.ported and known[e.dest] and not far(e) and not tipNeeded(e) then
			if Core.isAway(e) then
				-- in another city or zone (heard in Trade chat): the portal waits until they are here
				local zone = Core.zoneOf(e.unit) or "?"
				awayWait = awayWait or { kind = "idle", icon = ns.DEST[e.dest].icon,
					text = string.format(L("%s uzakta (%s): gelince portal açılır", "%s is away (%s): the portal waits for them"), e.short, zone) }
				if not e.awayTold then
					e.awayTold = true
					log(L("Müşteri uzakta, portal bekliyor: ", "Customer away, the portal waits: ") .. tostring(e.short) .. " (" .. zone .. ")")
					Print(string.format(L("%s başka yerde (%s): portal, yanına gelince önerilecek.",
						"%s is somewhere else (%s): the portal is offered once they are here."), e.short, zone))
				end
			else
				local names = {}
				for _, o in ipairs(queue) do
					if o.state == "grouped" and o.dest == e.dest and not o.ported and not far(o) and not Core.isAway(o) then
						names[#names + 1] = o.short
					end
				end
				local d = ns.DEST[e.dest]
				return { kind = "spell", spell = Core.spellName(d.portal) or ("Portal: " .. d.name), icon = d.icon,
					text = "Portal: " .. d.name .. "  (" .. table.concat(names, ", ") .. ")" }
			end
		end
	end

	-- 1b. a stuck customer far away: go to them with Scroll of Liminal Passage (both of us must be resting)
	local remoteWait
	for _, e in ipairs(queue) do
		if e.state == "grouped" and far(e) and not e.ported then
			local zone = Core.zoneOf(e.unit) or "?"
			local count = Core.scrollCount()
			if count == 0 then
				remoteWait = remoteWait or { kind = "idle", icon = ns.ICON_SCROLL,
					text = string.format(L("Çantada %s yok (%s, %s)", "No %s in the bags (%s, %s)"), ns.SCROLL_NAME, e.short, zone) }
			elseif not resting() then
				remoteWait = remoteWait or { kind = "idle", icon = ns.ICON_SCROLL,
					text = string.format(L("Scroll için hana gir (%s, %s)", "Go into an inn for the scroll (%s, %s)"), e.short, zone) }
			else
				return { kind = "item", item = namedItem(ns.SCROLL_NAME), unit = e.unit, entry = e,
					icon = Core.scrollIcon(), text = string.format(L("Yanına git: %s (%s)  [scroll %d]", "Go to: %s (%s)  [scroll %d]"), e.short, zone, count) }
			end
		end
	end

	-- 2. water / food the grouped customers need and we do not have yet. A customer can use the items of their level
	-- and below (the best ones go first), so from the lowest level up: the customers up to this level need no more
	-- than the items up to this level; where they do, the rank for that level is conjured.
	local needW, needF = {}, {}
	for _, e in ipairs(queue) do
		if e.state == "grouped" and (e.water or e.food) then
			local r = Core.levelRank(Core.levelOf(e))
			if e.water then needW[r] = (needW[r] or 0) + (e.stacks or db.waterStacks) * ns.STACK_SIZE end
			if e.food then needF[r] = (needF[r] or 0) + ((not e.water and e.stacks) or db.foodStacks) * ns.STACK_SIZE end
		end
	end
	local haveW, haveF = Core.countItems(ns.WATER_ITEMS), Core.countItems(ns.FOOD_ITEMS)
	local waterSpell, foodSpell = Core.knownRank(ns.CONJURE_WATER), Core.knownRank(ns.CONJURE_FOOD)
	-- A customer gets the rank we conjure for their level (nothing lower), so the needs are counted by that rank;
	-- levels above our best spell share it.
	local function shortfall(need, items, spells)
		local groups, order = {}, {}
		for r = 1, #ns.CONJURE_LEVELS do
			if need[r] then
				local level = ns.CONJURE_LEVELS[r]
				local spell, g = Core.conjureFor(spells, level)
				g = g or r
				if not groups[g] then
					groups[g] = { need = 0, level = level, spell = spell }
					order[#order + 1] = g
				end
				groups[g].need = groups[g].need + need[r]
			end
		end
		for _, g in ipairs(order) do
			local b = groups[g]
			local have = Core.countItems(Core.usableItems(items, b.level))
			if b.need > have and b.spell then
				local tag = g < #ns.CONJURE_LEVELS and string.format(" (lvl %d)", ns.CONJURE_LEVELS[g]) or ""
				return b.spell, tag, have, b.need
			end
		end
	end
	local spell, tag, have, total = shortfall(needW, ns.WATER_ITEMS, ns.CONJURE_WATER)
	if spell then
		return { kind = "spell", spell = Core.spellName(spell), icon = ns.ICON_WATER, text = string.format(L("Su yap%s (%d / %d)", "Conjure water%s (%d / %d)"), tag, have, total) }
	end
	spell, tag, have, total = shortfall(needF, ns.FOOD_ITEMS, ns.CONJURE_FOOD)
	if spell then
		return { kind = "spell", spell = Core.spellName(spell), icon = ns.ICON_FOOD, text = string.format(L("Yemek yap%s (%d / %d)", "Conjure food%s (%d / %d)"), tag, have, total) }
	end

	-- 3. trade to a grouped customer who wants water, food or a box opened, once they stand next to us (a trade sent
	-- to a player out of reach only fails); 3b. the same for the tip of a portal customer: before the portal when
	-- they tip first, after it otherwise
	local tradeWait
	if not (TradeFrame and TradeFrame:IsShown()) and not Core.tradePending() then
		for pass = 1, 2 do
			for _, e in ipairs(queue) do
				local wants
				if e.state == "grouped" and not far(e) then
					if pass == 1 then
						wants = ((e.water or e.food) and stockFor(e)) or e.lockbox
					else
						wants = db.tipTrade and (e.dest or e.portal) and (e.tip or 0) == 0 and not e.tipTraded
							and (e.ported or tipNeeded(e))
					end
				end
				if wants then
					local label = pass == 1 and L("Trade aç: ", "Open trade: ") or L("Tip için trade aç: ", "Open trade for the tip: ")
					if inTradeRange(e) then
						-- the game opens a trade only from a click or key press: said once in big letters that the key
						-- is waited for
						if not e.nearTold and interactDistance(e.unit, 2) == true then
							e.nearTold = true
							alert(string.format(L("%s yanında: trade için tuşa bas", "%s is next to you: press the key to trade"), e.short))
						end
						return { kind = "trade", entry = e, icon = ns.ICON_TRADE, text = label .. e.short }
					end
					tradeWait = tradeWait or { kind = "idle", icon = ns.ICON_TRADE,
						text = L("Trade için yanına gelmesi bekleniyor: ", "Waiting to come close for the trade: ") .. e.short }
				end
			end
		end
	end

	if Core.tradePending() and Core.tradeAsk and Core.tradeAsk.e then
		tradeWait = { kind = "idle", icon = ns.ICON_TRADE, text = L("Trade'i kabul etmesi bekleniyor: ", "Waiting for a yes to the trade: ") .. Core.tradeAsk.e.short }
	end

	-- 3c. invite the next request: after everything the customers in the group wait for, before the stock
	local nextUp = Core.nextInvite()
	if nextUp then return nextUp end

	-- 3d. Arcane Intellect for a customer who uses mana: only once nothing they wait for is on the key, so it never
	-- holds up a portal, water, a trade or the next invite
	local buff = Core.intBuffAction(far)
	if buff then return buff end

	-- 4. keep some stock ready: the key and a left click make the water, a right click the food meanwhile
	if db.sellWater and waterSpell and haveW < (tonumber(db.keepWater) or 0) * ns.STACK_SIZE then
		local food = db.sellFood and foodSpell and Core.spellName(foodSpell) or nil
		return { kind = "spell", spell = Core.spellName(waterSpell), icon = ns.ICON_WATER,
			text = food and string.format(L("Sol su (%d), sağ yemek (%d)", "Left water (%d), right food (%d)"), haveW, haveF)
				or string.format(L("Stok için su yap (%d)", "Conjure water for stock (%d)"), haveW),
			right = food, rightText = food and string.format(L("Stok için yemek yap (%d)", "Conjure food for stock (%d)"), haveF) }
	end
	if db.sellFood and foodSpell and haveF < (tonumber(db.keepFood) or 0) * ns.STACK_SIZE then
		-- the water is there (as much as the Portals tab keeps ready): said, or the change looks like a mistake
		local full = db.sellWater and waterSpell and (tonumber(db.keepWater) or 0) > 0
		return { kind = "spell", spell = Core.spellName(foodSpell), icon = ns.ICON_FOOD,
			text = full and string.format(L("Su tamam (%d), yemek yap (%d)", "Water full (%d), make food (%d)"), haveW, haveF)
				or string.format(L("Stok için yemek yap (%d)", "Conjure food for stock (%d)"), haveF) }
	end

	-- 5. waiting on someone
	if noRunes then return noRunes end
	if remoteWait then return remoteWait end
	if tradeWait then return tradeWait end
	if awayWait then return awayWait end
	for _, e in ipairs(queue) do
		if e.state == "grouped" and e.dest and e.dest == here and not e.ported then
			return { kind = "idle", icon = ns.DEST[e.dest].icon,
				text = string.format(L("%s %s istiyor: zaten bu şehirdesin", "%s wants %s: you are already in this city"), e.short, ns.DEST[e.dest].name) }
		end
		if e.state == "grouped" and e.dest and not e.ported and not far(e) and tipNeeded(e) then
			return { kind = "idle", icon = ns.ICON_TRADE, text = L("Tip bekleniyor: ", "Waiting for the tip: ") .. e.short }
		end
		if e.state == "grouped" and e.portal and not e.dest and not e.ported then
			return { kind = "idle", icon = ns.ICON_IDLE, text = L("Hedef bekleniyor: ", "Waiting for the city: ") .. e.short }
		end
	end
	return { kind = "idle", icon = ns.ICON_IDLE, text = ns.Ask.waitText() or #queue > 0 and L("Müşteri gruba bekleniyor...", "Waiting for the customer to join...")
		or L("Hazır, istek bekleniyor", "Ready, waiting for requests") }
end

-- ---------------------------------------------------------------------------------------------
-- Advert (only from a click or a typed command: the game sends public lines only then)

-- The game's own channels by their number (ChatChannels, the same in every language): the settings key they have in the
-- English game, so nothing saved there changes and Trade is found in every other language too.
local ZONE_KEYS = { [1] = "general", [2] = "trade", [22] = "localdefense", [23] = "worlddefense", [24] = "lookingforgroup", [25] = "guildrecruitment",
	[26] = "lookingforgroup", [42] = "trade (services)", [44] = "hardcoredeaths", [45] = "services", [46] = "trade (local)", [47] = "ooc" }

-- That number for a channel we are in, or nil (a channel of the players' own has 0).
local function zoneOf(name)
	local fn = C_ChatInfo and C_ChatInfo.GetChannelInfoFromIdentifier
	local ok, info = pcall(fn or function() end, name)
	local zone = ok and type(info) == "table" and info.zoneChannelID or nil
	return not (issecretvalue and issecretvalue(zone)) and zone or nil
end

-- A chat channel's settings key: "2. Trade - City" and "Trade - Orgrimmar" are both "trade", "Trade (Services) - City"
-- is "trade (services)". zone = the channel's number, when it is known. Say and yell are "say" and "yell".
function Core.channelKey(name, zone)
	if type(zone) == "number" and not (issecretvalue and issecretvalue(zone)) and ZONE_KEYS[zone] then return ZONE_KEYS[zone] end
	local s = tostring(name or ""):lower():gsub("^%d+%.%s*", "")
	s = s:gsub("%s+%-%s+.*$", "")
	return s
end

-- Until 0.5.12 the key came from the name in the player's language ("торговля: штормград", one per city). The first such
-- setting met is carried over to the channel's key, once; the others are dropped.
function Core.carryChannel(name, key)
	local old = Core.channelKey(name)
	if old == key then return end
	local listen, ad = db.chanListen[old], db.adChannels[old]
	if listen == nil and ad == nil then return end
	db.chanMoved = type(db.chanMoved) == "table" and db.chanMoved or {}
	if not db.chanMoved[key] then
		db.chanMoved[key] = true
		if listen ~= nil and db.chanListen[key] == nil then db.chanListen[key] = listen end
		if ad ~= nil then db.adChannels[key] = ad end
	end
	db.chanListen[old], db.adChannels[old] = nil, nil
end

-- The number of the channel with this key (or, for settings saved before 0.5.10, a part of its name), or nil.
local function channelId(word)
	if not GetChannelName then return nil end
	word = tostring(word or ""):lower()
	local loose
	for i = 1, 20 do
		local id, name = GetChannelName(i)
		if type(id) == "number" and id > 0 and type(name) == "string" then
			if Core.channelKey(name, zoneOf(name)) == word then return id end
			if not loose and name:lower():find(word, 1, true) then loose = id end
		end
	end
	return loose
end

-- The rows of the Channels panel: say, yell and every chat channel we are in, in the game's order.
function Core.channelRows()
	local rows = { { key = "say", label = "Say" }, { key = "yell", label = "Yell" } }
	if not GetChannelName then return rows end
	local seen = {}
	for i = 1, 20 do
		local id, name = GetChannelName(i)
		if type(id) == "number" and id > 0 and type(name) == "string" and name ~= "" then
			local key = Core.channelKey(name, zoneOf(name))
			Core.carryChannel(name, key)
			if key ~= "" and not key:find("magetaxi", 1, true) and not seen[key] then
				seen[key] = true
				rows[#rows + 1] = { key = key, label = id .. ". " .. name }
			end
		end
	end
	return rows
end

function Core.advertises(key) return db.adChannels[key] == true end
function Core.setAdvertise(key, on) db.adChannels[key] = on and true or false end

-- The chat the next advert goes to: the channels ticked for adverts take turns, one per click (the game sends a
-- public line only from a click). With none of them joined here, the first ticked one, so the advert can say it is
-- not found; nil with none ticked. kind = "yell": yelled.
local adTurn = 0
function Core.adTarget(kind)
	if kind == "yell" then return "yell" end
	local list = {}
	for _, r in ipairs(Core.channelRows()) do
		if db.adChannels[r.key] then list[#list + 1] = r.key end
	end
	if #list > 0 then return list[adTurn % #list + 1] end
	local keys = {}
	for key, on in pairs(db.adChannels) do if on then keys[#keys + 1] = key end end
	table.sort(keys)
	return keys[1]
end

-- "2. Trade - City" for the next advert's chat, or nil.
function Core.adTargetLabel(kind)
	local ch = Core.adTarget(kind)
	if not ch then return nil end
	for _, r in ipairs(Core.channelRows()) do if r.key == ch then return r.label end end
	return ch
end

-- Sends an advert line to Core.adTarget(kind); the turn moves on once it went out.
local function sendAd(text, kind)
	local ch = Core.adTarget(kind)
	if not ch then
		Print(L("Reklam kanalı seçili değil: Kanallar'da en az bir kanala Reklam işareti koy.",
			"No advert channel: tick Advert for at least one chat in Channels."))
		return false
	end
	local ok
	if ch == "say" or ch == "yell" then
		ok = sendNow(text, ch:upper())
	else
		local id = channelId(ch)
		if not id then
			Print(L("Kanal bulunamadı: ", "Channel not found: ") .. ch
				.. L(" (şehirde misin? Kanallar'dan değiştirebilirsin).", " (are you in a city? You can change it in Channels)."))
			return false
		end
		ok = sendNow(text, "CHANNEL", id)
	end
	if ok and kind ~= "yell" then adTurn = adTurn + 1 end
	return ok
end

-- The chat channels we are in, for the advert's channel list: { { label, value } }, Say and Yell first.
function Core.channelOptions()
	local out = { { label = "Say", value = "say" }, { label = "Yell", value = "yell" } }
	if not GetChannelName then return out end
	for i = 1, 20 do
		local id, name = GetChannelName(i)
		if type(id) == "number" and id > 0 and type(name) == "string" and name ~= "" and not name:lower():find("magetaxi", 1, true) then
			out[#out + 1] = { label = id .. ". " .. name, value = name:lower() }
		end
	end
	return out
end

-- A clickable spell link of a portal, or nil.
local function spellLink(id)
	local fn = (C_Spell and C_Spell.GetSpellLink) or GetSpellLink
	if not fn then return nil end
	local ok, link = pcall(fn, id)
	if ok and type(link) == "string" and link:find("|Hspell:", 1, true) then return link end
	return nil
end

-- "UC 2 " for a line that goes to a chat channel: Trade chat is shared by the capitals, so the reader has to know
-- where the portal starts ("UC 2 Orgrimmar"). Say and yell are heard only around us and carry no direction:
-- there, and outside a city we know, it is "". kind = "yell" for a yelled line.
function Core.adFrom(kind)
	local ch = Core.adTarget(kind)
	if not ch or ch == "say" or ch == "yell" then return "" end
	local here = Core.currentCity()
	local d = here and ns.DEST[here]
	return d and (d.short .. " 2 ") or ""
end

-- The advert as it will be sent: {dests} as portal links when that is on and the line still fits in 255 characters.
-- Returns the text and its length as the game counts it (a link counts in full).
-- remote = the advert for stuck players: every known portal, written as city names (the template reads "a portal to").
function Core.adText(remote, kind)
	local template = Core.text(remote and "remoteAd" or "ad")
	if remote then
		local s = Core.fill(template, nil, { dests = Core.destList(true, true) })
		if #s > 255 then s = Core.fill(template, nil, { dests = Core.destList(false, true) }) end
		return s, #s
	end
	-- {from}: "UC 2 " in a chat channel (Core.adFrom). The links already read "Portal: ...", so the plain form carries the
	-- word itself: "portals UC 2 Org / TB" for {from}{dests}, "portals to Org / TB" where {from} is elsewhere or left out
	local from = Core.adFrom(kind)
	local glued = from ~= "" and template:find("{from}{dests}", 1, true)
	local word = glued and ("portals " .. from) or "portals to "
	local plainT = glued and template:gsub("{from}{dests}", "{dests}") or template
	local plain = Core.fill(plainT, nil, { from = from, dests = word .. Core.destList(true) })
	if #plain > 255 then plain = Core.fill(plainT, nil, { from = from, dests = word .. Core.destList() }) end
	if db.adLinks then
		local links = {}
		for _, code in ipairs(Core.offerDests()) do
			local link = spellLink(ns.DEST[code].portal)
			if link then links[#links + 1] = link end
		end
		if #links > 0 then
			local linked = Core.fill(template, nil, { from = from, dests = table.concat(links, " ") })
			if #linked <= 255 then return linked, #linked end
		end
	end
	return plain, #plain
end

-- remote = the advert for stuck players; kind = "yell" to yell it instead of the advert channel of the settings.
function Core.advertise(remote, kind)
	local yell = kind == "yell"
	local last = yell and lastYell or lastAd
	if last and now() - last < 30 then
		Print(string.format(L("Reklamı tekrar yapmak için %d sn bekle.", "Wait %d s before sending the advert again."), 30 - math.floor(now() - last)))
		return
	end
	if db.sellPortals and not Core.portalReady() and #select(2, Core.knownDests()) > 0 then
		Print("|cffff4040" .. L("Rune of Portals bitti: reklam gönderilmedi (portal satıyor). Rune al ya da Ayarlar'da Portal'ı kapat.",
			"Out of Rune of Portals: advert not sent (it sells portals). Buy runes or turn Portal off in Settings.") .. "|r")
		return
	end
	local text = Core.adText(remote, kind)
	if #text > 255 then
		Print(L("Reklam 255 karakterden uzun, Reklam sekmesinden kısalt.", "The advert is longer than 255 characters, shorten it on the Advert tab."))
		return
	end
	if sendAd(text, kind) then
		if yell then lastYell = now() else lastAd = now() end
		Core.nextText(remote and "remoteAd" or "ad")
	end
	changed()
end

-- While our portal stands: "Portal to Undercity is open for 42 more sec! Want in?" to the advert channel, or yelled
-- (kind = "yell"). Only from a click (the horn, or the portal countdown): the game sends public lines only then.
-- With "Portal open" unticked on the Advert tab: nothing, and the horn sends the normal advert (Core.portalCalls).
function Core.portalCalls(which)
	if db.portalAdOn then return Core.openPortal(which) end
end
function Core.portalAdvertise(kind, which)
	if not db.portalAdOn then return end
	local code, left = Core.openPortal(which)
	if not code then
		Print(L("Açık portal yok.", "No portal is open."))
		return
	end
	local template = Core.text("portalAd")
	if template == "" then
		Print(L("Açık portal reklamı boş (Reklam sekmesi).", "The open-portal advert is empty (Advert tab)."))
		return
	end
	if lastPortalAd and now() - lastPortalAd < 10 then
		Print(string.format(L("Tekrar göndermek için %d sn bekle.", "Wait %d s before sending it again."), 10 - math.floor(now() - lastPortalAd)))
		return
	end
	local from = Core.adFrom(kind)
	local text = Core.fill(template, { dest = code },
		{ secs = tostring(left), route = from ~= "" and (from .. ns.DEST[code].name) or nil })
	if #text > 255 then
		Print(L("Açık portal reklamı 255 karakterden uzun, Reklam sekmesinden kısalt.", "The open-portal advert is longer than 255 characters, shorten it on the Advert tab."))
		return
	end
	if sendAd(text, kind) then
		lastPortalAd = now()
		Core.nextText("portalAd")
		log(L("Açık portal reklamı: ", "Open-portal advert: ") .. text)
	end
	changed()
end

function Core.lastAdAgo()
	return lastAd and (now() - lastAd) or nil
end

-- ---------------------------------------------------------------------------------------------
-- Chat in

local function channelKind(name)
	name = tostring(name or ""):lower()
	if name:find("magetaxi", 1, true) then return nil end
	if name:find("trade", 1, true) then return "trade" end
	if name:find("general", 1, true) then return "general" end
	if name:find("services", 1, true) or name:find("lookingforgroup", 1, true) or name:find("looking for group", 1, true)
		or name:find("world", 1, true) or name:find("lfg", 1, true) then return "other" end
	return nil
end

-- Is this chat listened to (Channels panel)? A channel never set there follows the old Trade / General / Services
-- check boxes (settings saved before 0.5.10); other channels are not listened to until ticked.
function Core.listens(key)
	if key == "say" then return db.listenSay and true or false end
	if key == "yell" then return db.listenYell and true or false end
	local v = db.chanListen[key]
	if v ~= nil then return v and true or false end
	local kind = channelKind(key)
	return (kind == "trade" and db.listenTrade) or (kind == "general" and db.listenGeneral)
		or (kind == "other" and db.listenOther) or false
end

function Core.setListen(key, on)
	on = on and true or false
	if key == "say" then db.listenSay = on
	elseif key == "yell" then db.listenYell = on
	else db.chanListen[key] = on end
end

function Core.inCity()
	if C_Map and C_Map.GetBestMapForUnit then
		local ok, id = pcall(C_Map.GetBestMapForUnit, "player")
		if ok and id and ns.CITY_MAPS[id] then return true end
	end
	local fn = GetRealZoneText or GetZoneText
	if fn then
		local ok, z = pcall(fn)
		if ok and type(z) == "string" and ns.CITY_NAMES[z:lower()] then return true end
	end
	return false
end

-- Does a line speak of what we sell: a portal, a mage, water, food, an invite, or one of the cities?
local SERVICE_WORDS = { "port", "mage", "inv", "water", "food", "drink", "tele", "summon" }
local function speaksOfService(text)
	local low = text:lower()
	for _, w in ipairs(SERVICE_WORDS) do
		if low:find(w, 1, true) then return true end
	end
	for _, d in pairs(ns.DEST) do
		if low:find(d.name:lower(), 1, true) then return true end
		local short = d.short:lower():gsub("%p", "%%%0")
		if low:find("%f[%a]" .. short .. "%f[%A]") then return true end
	end
	return false
end

-- A public line that speaks of a portal or a mage and was not taken as a request: one per player every five
-- minutes goes to the log, so a request the addon missed can be found there (/pf log). Sellers' lines are left out.
local missedAt = {}
local function logMissed(text, sender)
	if type(text) ~= "string" or (issecretvalue and (issecretvalue(text) or issecretvalue(sender))) or isMe(sender) then return end
	local low = text:lower()
	if not (low:find("port", 1, true) or low:find("mage", 1, true)) then return end
	if low:find("wts", 1, true) or low:find("selling", 1, true) or low:find("/w me", 1, true) then return end
	local key = keyOf(sender)
	if not key or (missedAt[key] and now() - missedAt[key] < 300) then return end
	missedAt[key] = now()
	log(L("Genel satır istek sayılmadı: ", "Public line not taken as a request: ") .. tostring(sender) .. ": " .. text:sub(1, 90))
end

-- near: said or yelled, so they are where we are
local function onPublic(text, sender, source, near)
	if not db.enabled then return learn(sender, text) end
	local here = Core.currentCity()
	local req = P.parse(text, false, parseKnown(), here)
	if req and near then req.here = true end
	learn(sender, text, req)
	if not req and here then
		-- a portal to the city we stand in: said in the log, so the missed line can be traced
		local can = Core.knownDests()
		local all = can[here] and P.names(text, here) and P.parse(text, false, can, here)
		if all and all.dest == here then
			log(L("Bulunduğun şehre portal istiyor, alınmadı: ", "Wants a portal to the city you are in, not taken: ")
				.. tostring(sender) .. " (" .. tostring(ns.DEST[here] and ns.DEST[here].short or here) .. ")")
		else
			logMissed(text, sender)
		end
	elseif not req then
		logMissed(text, sender)
	end
	if req and db.citiesOnly and not Core.inCity() then
		log(L("Şehirde değilsin, istek alınmadı: ", "Not in a city, request not taken: ") .. tostring(sender))
		return
	end
	if req then Core.handleRequest(sender, req, source, false) end
end

-- ---------------------------------------------------------------------------------------------
-- Whisper tabs (Social option "New Whispers: New Tab") pile up while selling: while the service is on, the ones
-- that stayed quiet for db.closeWhisperDelay seconds are closed. Not the one being typed in or under the mouse, and
-- never a Battle.net friend's: no customer writes there, and we do not hear when they do.

local lastWhisper = {}   -- lower-case player name -> GetTime() of the last whisper in or out
local tabSeen = {}       -- chat frame -> GetTime() it was first seen

local function noteWhisper(name)
	if type(name) == "string" and name ~= "" then lastWhisper[name:lower()] = now() end
end

local function closeQuietWhispers()
	if not (db.enabled and db.closeWhispers and CHAT_FRAMES and FCF_Close) then return end
	local delay = tonumber(db.closeWhisperDelay) or 45
	local t = now()
	local typing = ((ChatFrameUtil and ChatFrameUtil.GetActiveWindow) or ChatEdit_GetActiveWindow or function() end)()
	for _, frameName in ipairs(CHAT_FRAMES) do
		local f = _G[frameName]
		local secret = f and issecretvalue and (issecretvalue(f.chatType) or issecretvalue(f.chatTarget))
		if secret then
			-- chat lockdown: the tab cannot be read now; it is looked at again after it
		elseif f and f.isTemporary and f.chatType == "WHISPER" and f:IsShown() then
			tabSeen[f] = tabSeen[f] or t
			local target = type(f.chatTarget) == "string" and f.chatTarget:lower() or ""
			local last = math.max(lastWhisper[target] or 0, tabSeen[f])
			local busy = (typing and typing.chatFrame == f) or (f.IsMouseOver and f:IsMouseOver())
			if t - last >= delay and not busy then
				tabSeen[f] = nil
				log(L("Fısıltı sekmesi kapat: FCF_Close ", "Close whisper tab: FCF_Close ") .. target)
				pcall(FCF_Close, f)
			end
		elseif f and not secret then
			tabSeen[f] = nil
		end
	end
end

-- ---------------------------------------------------------------------------------------------
-- The Portal chat window. Customers' whispers (in and out), group chat while the service is on and our own lines go
-- to a window of the addon's own (UI.chatWindow), shown while the service is on; the game's chat windows stop showing
-- them, unless db.chatKeep. Other whispers stay where they were. While the window is closed, nothing is moved.
-- - Every line is written into the window here, in the game's look (chatWhisper, chatGroup), and a message filter
--   hides it in the game's chat windows.
-- - With "New whispers: new tab" (whisperMode popout) the game opens a tab per whisper partner: a customer's is
--   closed again, as the line is in the Portal window.
-- - A line the game keeps from addons (a secret value, in chat lockdown on retail) never reaches the filter: the game
--   shows it as usual, and it is not written into the window.

local CHAT_NAME = "Portal" -- the game chat tab of versions before 0.5.8
local CHAT_EVENTS = { "CHAT_MSG_WHISPER", "CHAT_MSG_WHISPER_INFORM", "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER",
	"CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER" }
local CHAT_RECENT = 600 -- a customer's whispers stay in the tab this long after their last one
local chatTab = {
	frame = nil,         -- where the Portal chat is written while the service is on: our window's message frame or the tab
	recent = {},         -- player key -> GetTime() of their last whisper in the tab
	line = nil, mine = nil, -- the last line decided (every chat window asks about the same line)
	closeSoon = {},      -- whisper tabs the game opened for a customer, closed on the next frame
	game = nil,          -- the "Portal" tab in the game's chat, while the Portal chat is docked there
	ready = false,       -- the game has its chat windows back (a few seconds after login)
}

local function secret(v) return issecretvalue and issecretvalue(v) end

-- A chat addon that takes over the chat (Chattynator) hides the game's chat windows and shows every line in its own:
-- a Portal window made here would never be seen, and the filter below would take our lines out of its windows too
-- (it runs the game's message filters). While one is loaded there is no Portal window: customers' chat and our own lines
-- stay in the usual chat. The setting is kept, so the tab is back once that addon is off.
local CHAT_REPLACERS = { "Chattynator" }
function Core.chatReplacer()
	local loaded = (C_AddOns and C_AddOns.IsAddOnLoaded) or IsAddOnLoaded
	if type(loaded) ~= "function" then return nil end
	for _, name in ipairs(CHAT_REPLACERS) do
		local ok, yes = pcall(loaded, name)
		if ok and yes then return name end
	end
	return nil
end

-- What to say when the Portal window is switched on but is not shown, or nil.
function Core.chatTabNote()
	local other = db and db.chatTab and Core.chatReplacer()
	if not other then return nil end
	return string.format(L("%s açıkken Portal sohbeti açılmaz: müşteri sohbetleri ve Portal Forever satırları %s pencerelerinde kalır.",
		"No Portal chat while %s is on: customers' chat and Portal Forever's lines stay in %s's windows."), other, other)
end

local function maxChatWindows()
	return (Constants and Constants.ChatFrameConstants and Constants.ChatFrameConstants.MaxChatWindows)
		or NUM_CHAT_WINDOWS or 10
end

-- Is this whisper partner one of ours: in the queue, in the tab a short while ago, or asking for something now.
local function chatCustomer(name, text)
	if Core.findByName(name) then return true end
	local key = keyOf(name)
	if key and chatTab.recent[key] and now() - chatTab.recent[key] < CHAT_RECENT then return true end
	if text and db.enabled and db.listenWhisper then
		if P.parse(text, true, parseKnown(), Core.currentCity()) or P.askingPrice(text) then return true end
	end
	return false
end

-- true: the line belongs in the Portal window; false: elsewhere; nil: unreadable now (left where the game puts it).
local function chatMine(event, msg, author, lineID)
	if secret(msg) or secret(author) or secret(lineID) then return nil end
	if lineID and lineID == chatTab.line then return chatTab.mine end
	local r
	if event == "CHAT_MSG_WHISPER" then
		r = chatCustomer(author, msg)
	elseif event == "CHAT_MSG_WHISPER_INFORM" then
		r = chatCustomer(author)
	else
		r = db.enabled and true or false -- group chat: while the service is on
	end
	if r and event:find("WHISPER", 1, true) then
		local key = keyOf(author)
		if key then chatTab.recent[key] = now() end
	end
	chatTab.line, chatTab.mine = lineID, r
	return r
end

-- A whisper tab the game opened for a customer: closed on the next frame, unless it is being typed in.
local function closeWhisperTab(f)
	if chatTab.closeSoon[f] or not FCF_Close then return end
	chatTab.closeSoon[f] = true
	C_Timer.After(0, function()
		chatTab.closeSoon[f] = nil
		if not f.isTemporary or f == chatTab.frame then return end
		local typing = ((ChatFrameUtil and ChatFrameUtil.GetActiveWindow) or ChatEdit_GetActiveWindow or function() end)()
		if typing and typing.chatFrame == f then return end
		log(L("Müşteri fısıltı sekmesi kapat (Portal penceresinde): ", "Close customer whisper tab (in the Portal window): ")
			.. (secret(f.chatTarget) and "?" or tostring(f.chatTarget)))
		pcall(FCF_Close, f)
	end)
end

-- The message filter, called once per chat window that would show the line: true hides it there. Our lines are
-- written into the Portal window by us (chatWhisper, chatGroup), so the game's windows drop them. While the window
-- is closed (the service is off), nothing is hidden.
local function chatFilter(self, event, msg, author, ...)
	if not (db and db.chatTab and chatTab.frame) then return false end
	local mine = chatMine(event, msg, author, (select(9, ...)))
	if not mine then return false end
	-- the Portal window is hidden in combat: the line is in the game's chat too, so no customer goes unseen
	if db.hideInCombat and InCombatLockdown() and chatTab.frame ~= chatTab.game then return false end
	-- a customer's whisper tab the game opened: closed while the Portal window is open, also with db.chatKeep (the
	-- line stays in the other chat windows then, but a tab per customer piled up in the chat)
	if self and self.isTemporary then
		closeWhisperTab(self)
		return true
	end
	return not db.chatKeep
end

-- A chat line the way the game writes it: the time stamp of the chat settings in front.
local function stamped(line)
	local stamp = GetCVar and GetCVar("showTimestamps")
	if type(stamp) == "string" and stamp ~= "none" and stamp ~= "" and date then
		local ok, s = pcall(date, stamp)
		if ok and s then return s .. line end
	end
	return line
end

local function playerLink(author, lineID)
	return "|Hplayer:" .. author .. (lineID and (":" .. tostring(lineID)) or "") .. "|h[" .. (plain(author) or author) .. "]|h"
end

-- A customer's whisper, in or out, written into the window the way the game writes whispers.
local function chatWhisper(event, msg, author, lineID)
	local f = chatTab.frame
	if not (db.chatTab and f) or type(msg) ~= "string" or type(author) ~= "string" then return end
	if not chatMine(event, msg, author, lineID) then return end
	local info = ChatTypeInfo and ChatTypeInfo.WHISPER
	local fmt = event == "CHAT_MSG_WHISPER" and (CHAT_WHISPER_GET or "%s whispers: ") or (CHAT_WHISPER_INFORM_GET or "To %s: ")
	f:AddMessage(stamped(fmt:format(playerLink(author, lineID)) .. msg), info and info.r or 1, info and info.g or 0.5, info and info.b or 1)
end

-- Group chat while the service is on, written the same way ("[Party] [Name]: text").
local GROUP_LINES = {
	CHAT_MSG_PARTY = { "CHAT_PARTY_GET", "[Party] %s: ", "PARTY" },
	CHAT_MSG_PARTY_LEADER = { "CHAT_PARTY_LEADER_GET", "[Party Leader] %s: ", "PARTY_LEADER" },
	CHAT_MSG_RAID = { "CHAT_RAID_GET", "[Raid] %s: ", "RAID" },
	CHAT_MSG_RAID_LEADER = { "CHAT_RAID_LEADER_GET", "[Raid Leader] %s: ", "RAID_LEADER" },
}
local function chatGroup(event, msg, author, lineID)
	local f, how = chatTab.frame, GROUP_LINES[event]
	if not (db.chatTab and f and how) or type(msg) ~= "string" or type(author) ~= "string" then return end
	if not chatMine(event, msg, author, lineID) then return end
	local fmt = _G[how[1]]
	if type(fmt) ~= "string" then fmt = how[2] end
	local info = ChatTypeInfo and ChatTypeInfo[how[3]]
	f:AddMessage(stamped(fmt:format(playerLink(author, lineID)) .. msg), info and info.r or 0.67, info and info.g or 0.67, info and info.b or 1)
end

-- The "Portal" tab that versions before 0.5.8 made among the game's chat windows, if it is still there.
local function findChatTab()
	if not GetChatWindowInfo then return nil end
	for i = 1, maxChatWindows() do
		local ok, name, _, _, _, _, _, shown, _, docked = pcall(GetChatWindowInfo, i)
		if ok and name == CHAT_NAME and (shown or docked) then
			local f = _G["ChatFrame" .. i]
			if f then return f end
		end
	end
	return nil
end

-- The Portal chat has two places, picked in Settings (db.chatDock):
--   a window of the addon's own (UI.chatWindow, the default): on screen while the service is on, closed with it;
--   a tab in the game's chat (a game chat window named "Portal"): docked next to General, and dragged out by its tab
--   like any chat tab. A chat window made by an addon leaves the chat box marked as touched by an addon until the
--   next reload, so the tab is made once (a reload is offered) and stays while the setting is on: it is not closed
--   and made again with the service.
-- Either way the lines are written in by us (chatWhisper, chatGroup, Print) and the filter hides them in the other
-- chat windows; while the service is off every line stays where the game puts it.

-- A free chat window slot (Classic Era's FCF_OpenNewWindow would write over the last window when all are in use).
local function freeChatSlot()
	if not GetChatWindowInfo then return false end
	for i = 3, maxChatWindows() do
		local ok, _, _, _, _, _, _, shown, _, docked = pcall(GetChatWindowInfo, i)
		if ok and not shown and not docked then return true end
	end
	return false
end

-- A chat frame call: the frame's own method (every client has them), else the old global.
local function frameCall(f, method, ...)
	if type(f[method]) == "function" then return pcall(f[method], f, ...) end
	local g = _G["ChatFrame_" .. method]
	if type(g) == "function" then return pcall(g, f, ...) end
	return false
end

-- The tab shows nothing of the game's own: our lines are written in. (A new chat window listens to say, whispers
-- and party chat; a tab of a version before 0.5.8 listened to the group.)
local function clearChatGroups(f)
	frameCall(f, "RemoveAllMessageGroups")
	frameCall(f, "RemoveAllChannels")
end

-- The tab in the game's chat: the one we have, the one the chat settings kept, or (make) a new one.
local function gameChatTab(make)
	local f = chatTab.game
	if not f then
		local ok, found = pcall(findChatTab)
		f = ok and found or nil
		if f and type(f.messageTypeList) == "table" and #f.messageTypeList > 0 then clearChatGroups(f) end
	end
	if not f and make and FCF_OpenNewWindow then
		if not freeChatSlot() then
			Print(L("Portal sekmesi açılamadı: tüm sohbet pencereleri dolu. Portal sohbeti kendi penceresinde kalıyor.",
				"The Portal tab could not be made: every chat window is in use. The Portal chat stays in its own window."))
			return nil, true
		end
		local ok, made = pcall(FCF_OpenNewWindow, CHAT_NAME)
		f = ok and made or findChatTab()
		if not f then
			log(L("Portal sohbet sekmesi açılamadı", "Portal chat tab could not be made"))
			return nil, true
		end
		clearChatGroups(f)
		log(L("Portal sohbet sekmesi açıldı", "Portal chat tab made"))
		chatTab.made = true
	end
	chatTab.game = f
	return f
end

-- Closes the tab in the game's chat (ours, or one by our name).
local function closeGameChatTab()
	local f = chatTab.game
	if not f then
		local ok, found = pcall(findChatTab)
		f = ok and found or nil
	end
	chatTab.game = nil
	if not (f and FCF_Close) then return false end
	chatTab.closing = true
	pcall(FCF_Close, f)
	chatTab.closing = false
	return true
end

-- Puts the Portal chat where the settings say. migrate: the login call, once the game has its chat windows back;
-- before it nothing is made or closed (the chat windows are not there yet).
function Core.openChatTab(migrate)
	if migrate then chatTab.ready = true end
	local me = unitKeys("player")[1]
	if type(db.chatMoved) ~= "table" then db.chatMoved = {} end
	-- No more Portal tab in the game's chat (0.5.9): a game chat window docked next to General kept the game's own
	-- whisper tabs ("New whispers: new tab") from opening, and the window is the game's, so it did so with the addon
	-- off too. A tab of 0.5.8 is closed once per character; the Portal chat is the window of our own.
	db.chatDock = false
	if type(db.chatUndocked) ~= "table" then db.chatUndocked = {} end
	if chatTab.ready and me and not db.chatUndocked[me] then
		db.chatUndocked[me], db.chatMoved[me] = true, true
		local ok, old = pcall(findChatTab)
		if ok and old and FCF_Close then
			chatTab.game = nil
			chatTab.closing = true
			pcall(FCF_Close, old)
			chatTab.closing = false
			log(L("Portal sohbet sekmesi kapatıldı (fısıltı sekmelerini bozuyordu)", "Portal chat tab closed (it broke the whisper tabs)"))
			Print(L("Portal sekmesi sohbetten kaldırıldı: oyunun yeni fısıltı sekmelerinin açılmasını engelliyordu. Portal sohbeti artık kendi penceresinde.",
				"The Portal tab is gone from the chat: it kept the game's new whisper tabs from opening. The Portal chat is in its own window now."))
		end
	end
	local on = db.chatTab and true or false
	local other = on and Core.chatReplacer() or nil
	if other and not chatTab.told then
		chatTab.told = true
		log(L("Portal sohbeti açılmadı, sohbeti bu eklenti gösteriyor: ", "No Portal chat, the chat is shown by: ") .. other)
	end
	local f
	if on and not other and db.chatDock then
		local tab, failed = gameChatTab(chatTab.ready)
		if failed then db.chatDock = false end -- no tab to be had: the window of our own instead
		if tab then
			if me then db.chatMoved[me] = true end
			if db.enabled then f = tab end
		end
	end
	if chatTab.ready and not (on and db.chatDock) and not other then
		if chatTab.game then
			closeGameChatTab() -- switched from the tab to the window, or off
		elseif me and not db.chatMoved[me] then
			-- the tab of a version before 0.5.8, once per character (the game keeps chat windows per character); a
			-- "Portal" tab found after that is the player's own and is left alone
			local ok, old = pcall(findChatTab)
			if ok and old and FCF_Close then
				db.chatMoved[me] = true
				log(L("Eski Portal sohbet sekmesi kapatıldı (artık ayrı pencere)", "The old Portal chat tab was closed (a window of its own now)"))
				pcall(FCF_Close, old)
			end
		end
	end
	if on and not other and not db.chatDock and db.enabled then
		f = ns.UI and ns.UI.chatWindow and ns.UI.chatWindow() or nil
	end
	chatTab.frame, ns.chatFrame = f, f
	if ns.UI and ns.UI.showChatWindow then ns.UI.showChatWindow(f ~= nil and f ~= chatTab.game) end
	if chatTab.made then
		chatTab.made = nil
		Print(L("Portal sohbeti artık sohbetteki \"Portal\" sekmesinde. Sekmesinden sürükleyerek dışarı alabilirsin; ayrı pencere için Ayarlar > Sohbet sekmesi olarak.",
			"The Portal chat is now the \"Portal\" tab in the chat. Drag it out by its tab if you like; Settings > As a chat tab switches back to the window."))
		if ns.UI and ns.UI.askChatReload then ns.UI.askChatReload() end
	end
end

-- The setting: on shows the Portal chat, off closes it and everything stays in the usual chat.
function Core.setChatTab(on)
	db.chatTab = on and true or false
	Core.openChatTab()
end

-- Where the Portal chat is: true a tab in the game's chat, false a window of the addon's own.
-- (0.5.9: always the window; the tab in the game's chat broke the game's whisper tabs)
function Core.setChatDock()
	db.chatDock = false
	Core.openChatTab()
end

local function hookChatTab()
	local add = (ChatFrameUtil and ChatFrameUtil.AddMessageEventFilter) or ChatFrame_AddMessageEventFilter
	if type(add) ~= "function" then return end
	for _, event in ipairs(CHAT_EVENTS) do pcall(add, event, chatFilter) end
	-- the player closed the tab: the Portal chat goes back to its own window. Decided on the next frame: /resetchat
	-- closes every window too, and then the tab comes back instead (the reset hook below runs after the close).
	if FCF_Close and hooksecurefunc then
		hooksecurefunc("FCF_Close", function(f)
			if f and f == chatTab.game and not chatTab.closing then
				chatTab.game = nil
				if chatTab.frame == f then chatTab.frame, ns.chatFrame = nil, nil end
				C_Timer.After(0, function()
					if chatTab.reset or not db.chatDock then return end
					db.chatDock = false
					pcall(Core.openChatTab)
					Print(L("Portal sekmesi kapatıldı: Portal sohbeti yine kendi penceresinde.",
						"Portal tab closed: the Portal chat is back in its own window."))
					changed()
				end)
			end
		end)
	end
	-- /resetchat (or the game's chat reset): the tab is made again once the windows are back to the defaults
	if FCF_ResetChatWindows and hooksecurefunc then
		hooksecurefunc("FCF_ResetChatWindows", function()
			if not (db.chatTab and db.chatDock) then return end
			chatTab.reset = true
			log(L("Sohbet pencereleri sıfırlandı: Portal sekmesi yeniden açılacak", "Chat windows reset: the Portal tab comes back"))
			C_Timer.After(1, function()
				chatTab.reset = false
				chatTab.game = nil
				if chatTab.frame and chatTab.frame ~= (ns.UI and ns.UI.chatLines and ns.UI.chatLines()) then chatTab.frame, ns.chatFrame = nil, nil end
				pcall(Core.openChatTab)
			end)
		end)
	end
end

-- "50s?", "how much?": the price message, once a minute per player at most, never while AFK.
local priceAnswered = {} -- lower-case player name -> GetTime() of our last price answer
local function answerPrice(sender)
	if not db.autoWhisper or Core.isAfk() then return end
	local key = keyOf(sender)
	if not key or isMe(sender) or db.ignore[key] then return end
	if Core.isBlacklisted(key) then return tellBlacklisted(sender, key) end
	if priceAnswered[key] and now() - priceAnswered[key] < 60 then return end
	local template = Core.text("priceAnswer")
	if template == "" then return end
	priceAnswered[key] = now()
	log(L("Fiyat sorusu, cevap: ", "Price question, answered: ") .. tostring(sender))
	queueChat(Core.fill(template, { short = firstOf(plain(sender)) }), "WHISPER", sender)
	Core.nextText("priceAnswer")
end

-- loud: heard in /say or /yell, from somebody with a row or in our group.
local function onDirect(text, sender, source, group, loud)
	if not db.enabled then return learn(sender, text, nil, not loud) end
	if ns.Travel and ns.Travel.expects(sender) then return end -- an answer to our own whisper ("sure, inv")
	local req = P.parse(text, true, parseKnown(), Core.currentCity())
	-- an answer to "are you here too?" (Ask.lua)
	local e = not group and not loud and ns.Ask.waiting(sender)
	local said, city
	if e then said, city = ns.Ask.reads(e, text) end
	if said == "no" then return ns.Ask.no(e, city) end
	learn(sender, text, req, not loud)
	if said == "yes" and not Core.held(e) and ns.Ask.yes(e) and not req then
		if not Core.isAfk() then invite(e, true) end
		return changed()
	end
	if req then
		Core.handleRequest(sender, req, source, true, group, not loud and not group)
	elseif P.askingPrice(text) then
		answerPrice(sender)
	elseif not group and type(text) == "string" and not (issecretvalue and issecretvalue(text)) and not isMe(sender)
		and not Core.findByName(sender) and speaksOfService(text) then
		-- a whisper that speaks of a portal, water, food or a city and still is no request: kept in the log, so a
		-- request the addon did not understand can be found there (/pf log). Other whispers are not written down.
		log(L("Fısıltı istek sayılmadı: ", "Whisper not taken as a request: ") .. tostring(sender) .. ": " .. text:sub(1, 90))
	end
end

-- ---------------------------------------------------------------------------------------------
-- Settings and on/off

function Core.db() return db end

function Core.setEnabled(on)
	db.enabled = on and true or false
	pcall(Core.openChatTab) -- the Portal chat window opens and closes with the service
	log(db.enabled and L("Servis açık", "Service on") or L("Servis kapalı", "Service off"))
	if db.enabled then
		local _, list = Core.knownDests()
		if #list == 0 and not Core.knownRank(ns.CONJURE_WATER) then
			Print(L("Uyarı: bu karakter portal ya da su büyüsü bilmiyor.", "Warning: this character knows no portal or water spell."))
		end
		if db.citiesOnly and not Core.inCity() then
			Print(L("Servis açık. Genel kanallar yalnızca ana şehirlerde dinlenir (fısıltılar her yerde).",
				"Service on. Public channels are only watched in capital cities (whispers everywhere)."))
		else
			Print(L("Servis AÇIK. İstekler dinleniyor.", "Service ON. Listening for requests."))
		end
		local runes = Core.runeCount()
		if db.sellPortals and runes == 0 and Core.reagentFree() then
			Print("|cff40ff40" .. L("Rune of Portals yok ama portallar rün istemiyor (Reagent Economy).",
				"No Rune of Portals, but the portals need none (Reagent Economy).") .. "|r")
		elseif db.sellPortals and runes <= ns.RUNE_WARN then
			Print("|cffff4040" .. (runes == 0 and L("Rune of Portals yok: portal istekleri alınmayacak.", "No Rune of Portals: portal requests will not be taken.")
				or string.format(L("Rune of Portals az: %d kaldı.", "Rune of Portals low: %d left."), runes)) .. "|r")
		end
		Core.onRoster()
	else
		-- nothing of this stretch goes out any more, also not once the service is on again
		Core.dropOutbox()
		for i = #queue, 1, -1 do
			if queue[i].state == "new" or queue[i].state == "waiting" then table.remove(queue, i) end
		end
		question = nil
		Print(L("Servis KAPALI.", "Service OFF."))
	end
	changed()
end

-- ---------------------------------------------------------------------------------------------
-- Events

local frame = CreateFrame("Frame")
local handlers = {}

local function on(event, fn)
	handlers[event] = fn
	pcall(frame.RegisterEvent, frame, event)
end
Core.on = on

-- WoW Forever hides chat from addons in combat and in instances: the text and the sender come as secret values, which
-- cannot be compared, matched or indexed (an error each time). Nothing can be read from such an event: it is skipped.
local function hasSecret(...)
	if not issecretvalue then return false end
	for i = 1, select("#", ...) do
		if issecretvalue((select(i, ...))) then return true end
	end
	return false
end

frame:SetScript("OnEvent", function(_, event, ...)
	local fn = handlers[event]
	if not fn or hasSecret(...) then return end
	local ok, err = pcall(fn, ...)
	if not ok then Print(L("Hata (", "Error (") .. event .. "): " .. tostring(err)) end
end)

-- A customer took us into their own group: we do not lead it, so nobody can be removed there. Once they tipped and went
-- through the portal we leave it by ourselves (LeaveParty needs no click), and the requests that waited are invited.
-- Stays: without a tip, while anybody in it still waits for something of ours or may still take the open portal, during
-- a trade or a fight, in a raid or an instance, and with "Kick who is served" off. Returns who paid, or nil.
-- Who we asked to let us in and only took water or food is done when their removal would be due.
-- byKey: the one-key button asks: also without a tip.
Core.LEAVE_AFTER = 5 -- seconds after both were seen
function Core.doneInTheirs(byKey)
	if not (db.enabled and db.autoKick and inGroup()) or inRaid() or Core.leftTheirs and not byKey then return nil end
	if not UnitIsGroupLeader or UnitIsGroupLeader("player") or (InCombatLockdown and InCombatLockdown()) then return nil end
	if IsInInstance and IsInInstance() or trade and not trade.done then return nil end
	for _, u in ipairs(groupUnits()) do -- who we travelled to is no customer: that group is left with the key (Travel.lua)
		local ok, first, second = pcall(UnitName, u)
		if not ok or (issecretvalue and (issecretvalue(first) or issecretvalue(second))) then return nil end
		local name = fullName(first, second)
		if name and ns.Travel and ns.Travel.isHost(keyOf(name)) then return nil end
	end
	local paid
	local standing = Core.openPortal()
	for _, e in ipairs(queue) do
		if e.state == "grouped" then
			if e.through or e.gone or e.kickDue and not e.awayOut and not pending(e) and (byKey or e.joinAskedAt and not e.ported) then
				if byKey or (e.tip or 0) > 0 then paid = e end
			elseif not e.awayOut and (pending(e) or e.ported and standing) then
				return nil
			end
		end
	end
	return paid
end

function Core.leaveTheirs()
	local e = Core.doneInTheirs()
	if not e then Core.leaveAt = nil return end
	Core.leaveAt = Core.leaveAt or now() + Core.LEAVE_AFTER
	if now() < Core.leaveAt then return end
	Print(string.format(L("%s tip verdi, işi bitti: gruptan çıkılıyor.", "%s tipped and is served: leaving the group."), e.short))
	Core.leaveNow(e)
end

function Core.leaveNow(e)
	Core.leaveAt, Core.leftTheirs = nil, true -- by itself once per group, whatever the game answers
	local fn = (C_PartyInfo and C_PartyInfo.LeaveParty) or LeaveParty
	log(L("İş bitti, gruptan çık: LeaveParty ", "Done, leave the group: LeaveParty ") .. tostring(e.short))
	if fn then pcall(fn) end
end

local function start()
	-- updated while the game was open: it lists an addon's files only when it starts, so the new ones are missing
	if not (ns.Who and ns.Ask and ns.Words) then
		print("|cff69ccf0Portal Forever|r: new files were added. Close the game completely and start it again. / Yeni dosyalar eklendi: oyunu tamamen kapatip yeniden ac.")
		return
	end
	PortalForeverDB = type(PortalForeverDB) == "table" and PortalForeverDB or {}
	db = PortalForeverDB
	-- interface language: settings saved before 0.4.0 (the addon was Turkish only) keep Turkish, a new install is English
	if db.lang ~= "en" and db.lang ~= "tr" then db.lang = next(db) and "tr" or "en" end
	ns.lang = db.lang
	ns.setBindingNames()
	-- test builds of 0.5.13 switched the invites without a key press off for everybody: back on, once
	if db.inviteByKey then db.autoInvite, db.inviteByKey = true, nil end
	-- before 0.3.1 the gift threshold was in silver only
	if db.bonusMinCopper == nil and tonumber(db.bonusMin) then db.bonusMinCopper = math.floor(db.bonusMin * 100) end
	db.bonusMin = nil
	-- before 0.5.10 say and yell shared one check box
	if db.listenYell == nil and db.listenSay ~= nil then db.listenYell = db.listenSay end
	copyDefaults(db, ns.DEFAULTS)
	ns.Ask.setMode(ns.Ask.mode()) -- test builds of 0.5.13 had two check boxes for what is one choice now
	-- before 0.5.10 the advert had one channel (a part of its name): now the Channels panel ticks any number of them
	if db.adChannel ~= nil then
		local old = tostring(db.adChannel):lower()
		local key = (old == "services" and "trade (services)") or Core.channelKey(old)
		db.adChannels = {}
		for k in pairs(ns.DEFAULTS.adChannels) do db.adChannels[k] = false end
		db.adChannels[key] = true
		db.adChannel = nil
	end
	for _, old in ipairs(ns.OLD_DEFAULTS.ad) do
		if db.msg.ad == old then db.msg.ad = ns.DEFAULTS.msg.ad end
	end
	-- until 0.5.12 {dests} carried the direction ("UC 2 ") itself. Once: a saved text keeps sending the same line, and who
	-- does not want it takes {from} out (so the text of that time must not go into OLD_DEFAULTS)
	if not db.fromWord and type(db.msg.ad) == "string" and not db.msg.ad:find("{from}", 1, true) then
		db.msg.ad = db.msg.ad:gsub("{dests}", "{from}{dests}")
	end
	db.fromWord = true
	db.blacklistOn = nil -- 0.4.3 test builds: blacklisted by themselves; now blacklistAsk only asks
	for _, old in ipairs(ns.OLD_DEFAULTS.priceAnswer) do
		if db.msg.priceAnswer == old then db.msg.priceAnswer = ns.DEFAULTS.msg.priceAnswer end
	end
	for _, old in ipairs(ns.OLD_DEFAULTS.price) do
		if db.price == old then db.price = ns.DEFAULTS.price end
	end
	for _, key in ipairs({ "invite", "whereTo", "portalAd", "noTip", "remoteInvite" }) do
		for _, old in ipairs(ns.OLD_DEFAULTS[key] or {}) do
			if db.msg[key] == old then db.msg[key] = ns.DEFAULTS.msg[key] end
		end
	end
	ns.realLetters = db.realLetters and true or false
	-- the bar is on screen unless switched off in the settings (before 0.5.4 the X hid it until the next login)
	if not db.ui.barSetting then db.ui.barHidden, db.ui.barSetting = nil, 1 end
	if type(db.holds) ~= "table" then db.holds = {} end
	pruneHolds()
	if type(db.stats) ~= "table" then db.stats = {} end
	copyDefaults(db.stats, STATS_DEFAULT)
	stats()

	DROP_PATTERNS = {}
	for _, g in ipairs({ "ERR_DECLINE_GROUP_S", "ERR_ALREADY_IN_GROUP_S", "ERR_BAD_PLAYER_NAME_S", "ERR_INVITE_PLAYER_REFUSED_S",
		"ERR_IGNORING_YOU_S" }) do
		local p = systemPattern(_G[g])
		if p then DROP_PATTERNS[#DROP_PATTERNS + 1] = { pattern = p, keep = g == "ERR_ALREADY_IN_GROUP_S",
			-- how they are held: an ignore says no like a "stop" does. Only who declined may be asked about
			declined = (g == "ERR_DECLINE_GROUP_S" or g == "ERR_INVITE_PLAYER_REFUSED_S") and "declined" or g == "ERR_IGNORING_YOU_S" and "refused" or nil,
			ask = g == "ERR_DECLINE_GROUP_S" } end
	end

	on("CHAT_MSG_CHANNEL", function(text, sender, _, channelName, _, _, zone, _, baseName)
		local name = (baseName and baseName ~= "") and baseName or channelName
		local key = Core.channelKey(name, zone)
		local kind = channelKind(key)
		Core.carryChannel(name, key)
		if key:find("magetaxi", 1, true) or not Core.listens(key) then return end
		onPublic(text, sender, (kind == "trade" and "Trade") or (kind == "general" and "General") or tostring(name))
	end)
	-- /say and /yell: a line from our customer (in the queue or in our group) is read as if whispered, so "uc"
	-- alone names the city; anyone else's is a public line
	local function nearby(text, sender, source, listen)
		local key = not isMe(sender) and keyOf(sender)
		if key and (Core.rowOf(sender) or Core.unitFor({ key = key, first = firstOf(key) })) then
			onDirect(text, sender, source, nil, true)
		elseif listen then
			onPublic(text, sender, source, true)
		else
			learn(sender, text)
		end
	end
	on("CHAT_MSG_SAY", function(text, sender) nearby(text, sender, "Say", db.listenSay) end)
	on("CHAT_MSG_YELL", function(text, sender) nearby(text, sender, "Yell", db.listenYell) end)
	on("CHAT_MSG_WHISPER", function(text, sender, ...)
		noteWhisper(sender)
		-- the Portal window's line first: the filter already took it out of the game's chat
		chatWhisper("CHAT_MSG_WHISPER", text, sender, (select(9, ...)))
		if ns.Travel then ns.Travel.onWhisper(text, sender) end
		if db.listenWhisper and db.enabled then onDirect(text, sender, L("Fısıltı", "Whisper")) else learn(sender, text, nil, true) end
	end)
	on("CHAT_MSG_WHISPER_INFORM", function(text, target, ...)
		noteWhisper(target)
		if not (issecretvalue and issecretvalue(target)) and type(target) == "string" and keyOf(target) then Core.wroteTo[keyOf(target)] = now() end
		chatWhisper("CHAT_MSG_WHISPER_INFORM", text, target, (select(9, ...)))
	end)
	if hooksecurefunc and C_ChatInfo and C_ChatInfo.SendAddonMessage then -- who LayerSwap asks for a layer may be a mage
		hooksecurefunc(C_ChatInfo, "SendAddonMessage", function(prefix, _, kind, target)
			if prefix == "LayerSwap" and kind == "WHISPER" and type(target) == "string" and keyOf(target) then Core.wroteTo[keyOf(target)] = now() end
		end)
	end
	for _, event in ipairs({ "CHAT_MSG_PARTY", "CHAT_MSG_PARTY_LEADER", "CHAT_MSG_RAID", "CHAT_MSG_RAID_LEADER" }) do
		on(event, function(text, sender, ...)
			chatGroup(event, text, sender, (select(9, ...)))
			if not isMe(sender) then onDirect(text, sender, L("Grup", "Group"), true) end
		end)
	end
	on("CHAT_MSG_SYSTEM", onSystem)
	-- the Portal chat window: the filter that keeps its lines out of the game's chat windows
	hookChatTab()
	-- the Portal chat window opens with the service (after UI.init, below); the game tab that versions before
	-- 0.5.8 made is closed once the chat windows are set up
	C_Timer.After(3, function() pcall(Core.openChatTab, true) end)
	on("GROUP_ROSTER_UPDATE", Core.onRoster)
	-- the game stopped one of our calls: every one goes to the log with the combat state and what the one-key button
	-- was set to; chat says it at most every 30 seconds (it can repeat every second)
	local lastBlockedSay = -1000
	local function blocked(event, addon, fn)
		if addon ~= ADDON then return end
		local before = {}
		for i = math.max(1, #(db.log or {}) - 3), #(db.log or {}) do before[#before + 1] = db.log[i] end
		local combat = InCombatLockdown and InCombatLockdown()
		local action = ns.UI and ns.UI.actionText and ns.UI.actionText() or "-"
		log(L("ENGELLENDİ (", "BLOCKED (") .. event .. "): " .. tostring(fn)
			.. L(" [savaş: ", " [combat: ") .. (combat and L("evet", "yes") or L("hayır", "no"))
			.. L(", tuş: ", ", key: ") .. action .. "]")
		if debugstack then
			local ok, stack = pcall(debugstack, 2, 6, 0)
			if ok and type(stack) == "string" then log("  " .. stack:gsub("\n", " | ")) end
		end
		if combat then return end -- in combat only the log (it can repeat every second); chat says it out of combat
		if now() - lastBlockedSay < 30 then return end
		lastBlockedSay = now()
		Print(L("Oyun şu işlemi engelledi: ", "The game blocked this call: ") .. tostring(fn)
			.. L(" (bu satırların ekran görüntüsünü at; tekrarlar /pf log içinde). Hemen önce:",
				" (send a screenshot of these lines; repeats go to /pf log). Just before:"))
		for _, line in ipairs(before) do Print("  " .. line) end
	end
	on("ADDON_ACTION_FORBIDDEN", function(...) blocked("FORBIDDEN", ...) end)
	on("ADDON_ACTION_BLOCKED", function(...) blocked("BLOCKED", ...) end)
	on("RAID_TARGET_UPDATE", changed) -- our icon set (or taken off): the mark step goes (or comes back)
	-- AFK on or off: say it once, the bar shows it
	local wasAfk = Core.isAfk()
	on("PLAYER_FLAGS_CHANGED", function(unit)
		if unit ~= "player" then return end
		local afk = Core.isAfk()
		if afk == wasAfk then return end
		wasAfk = afk
		log(afk and L("AFK oldun: servis duraklatıldı", "You went AFK: service paused")
			or L("AFK bitti: servis devam ediyor", "AFK over: service goes on"))
		if db.enabled then
			Print(afk and L("AFK: yeni istekler alınmıyor, kimse davet edilmiyor. Hareket edince devam eder.",
					"AFK: no new requests taken, nobody is invited. Goes on when you move.")
				or L("Geri döndün: istekler yine dinleniyor.", "Welcome back: listening for requests again."))
		end
		changed()
	end)
	on("UNIT_SPELLCAST_SUCCEEDED", onSpell)
	on("GLOBAL_MOUSE_DOWN", function(button) Core.guardPortalClick(button) end)
	on("GLOBAL_MOUSE_UP", function() Core.portalMouseUp() end)
	on("TRADE_SHOW", onTradeShow)
	on("TRADE_MONEY_CHANGED", snapshotTrade)
	on("TRADE_ACCEPT_UPDATE", snapshotTrade)
	on("TRADE_PLAYER_ITEM_CHANGED", snapshotTrade)
	on("TRADE_TARGET_ITEM_CHANGED", function()
		if trade and not trade.done and GetTradeTargetItemLink and GetTradeTargetItemLink((MAX_TRADABLE_ITEMS or 6) + 1) then
			trade.hadBox = true
		end
		changed()
	end)
	on("TRADE_CLOSED", function()
		local t = trade
		log(L("Trade kapandı: ", "Trade closed: ") .. tostring(t and t.name))
		Core.tradeOpen = nil
		if Core.tradeAsk and now() - (Core.tradeDropped or -100) > 1 then Core.tradeFailed() end -- not the echo of our own
		if t then C_Timer.After(1.5, function() finishTrade(t) end) end
	end)
	on("TRADE_REQUEST", function(name)
		if type(name) == "string" and not (issecretvalue and issecretvalue(name)) then
			log(L("Trade isteği geldi: ", "Trade request from: ") .. name)
		end
	end)
	on("TRADE_REQUEST_CANCEL", function()
		log(L("Trade isteği iptal oldu", "Trade request cancelled"))
		if Core.tradeAsk and now() - (Core.tradeDropped or -100) > 1 then Core.tradeFailed(true) end
	end)
	if hooksecurefunc and InitiateTrade then pcall(hooksecurefunc, "InitiateTrade", function() Core.noteTrade() end) end
	-- The game's trade errors go to the log. "You are already trading" with no trade window on screen is a trade that
	-- hung (a request nobody answered, a window gone without closing): it is cancelled, so the next press works.
	local lastUnstick = -100
	on("UI_ERROR_MESSAGE", function(a, b)
		local msg = type(b) == "string" and b or a
		if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) or ns.Who.heard(msg) then return end
		if ns.Travel then ns.Travel.onError(msg) end
		local low = msg:lower()
		local busy = (ERR_ALREADY_TRADING and msg == ERR_ALREADY_TRADING) or low:find("^you are already trading")
			or low:find("^you're already trading")
		if not busy and not low:find("trad", 1, true) then return end
		log(L("Oyun (trade): ", "Game (trade): ") .. msg)
		-- not at once: the customer may have opened a trade with us in the same moment, and its window is on the way. It
		-- was cancelled as "hung" in the second it opened
		if busy and not Core.tradeShown() and now() - lastUnstick > 3 then
			lastUnstick = now()
			local shown = Core.tradesShown
			C_Timer.After(1.5, function()
				if Core.tradeShown() or Core.tradesShown ~= shown then return end
				Core.dropTrade()
				if CloseTrade then pcall(CloseTrade) end
				log(L("Askıda kalan trade iptal edildi: CancelTrade", "Hung trade cancelled: CancelTrade"))
				Print(L("Askıda kalan bir trade vardı, iptal edildi. Trade'i yeniden aç.",
					"A trade was hanging; it is cancelled. Open the trade again."))
				Core.tradeFailed()
			end)
		end
	end)
	on("PLAYER_MONEY", changed)
	on("UI_INFO_MESSAGE", function(a, b)
		local msg = type(b) == "string" and b or a
		if msg == (ERR_TRADE_COMPLETE or "Trade complete.") then onTradeDone() end
	end)
	on("BAG_UPDATE_DELAYED", function() Core.notInBags = {}; Core.checkRunes(); changed() end)
	on("SPELLS_CHANGED", function() Core.checkRunes(); changed() end)
	-- Reagent Economy stops working after a death (until a relog): look again once alive
	on("PLAYER_ALIVE", function() Core.checkRunes(); changed() end)
	on("PLAYER_UNGHOST", function() Core.checkRunes(); changed() end)
	on("ZONE_CHANGED_NEW_AREA", function() Core.tradeOpen = nil; changed() end) -- (no trade outlives a portal)
	on("PLAYER_UPDATE_RESTING", changed)
	on("PLAYER_REGEN_ENABLED", changed)
	on("PARTY_INVITE_REQUEST", function(name, ...)
		if Core.refuseMage(name, ...) then return end
		Core.onInvited()
		if ns.Travel and ns.Travel.available() then ns.Travel.onInvite(name) end
	end)

	-- once a second: invites that were never answered, removals after a portal, the button
	C_Timer.NewTicker(1, function()
		ns.Ask.tick()
		local t, dirty = now(), false
		local standing = Core.openPortal()
		if standing and Core.atPortal() and Core.addPortalMembers(standing, true) then dirty = true end
		for i = #queue, 1, -1 do
			local e = queue[i]
			if e.state == "grouped" and not e.through then
				if not e.ported and not e.seenHere and standing and Core.atPortal() then e.seenHere = Core.seenAt(e) end
				local city = e.seenHere and portalCityOf(e)
				if city then wentThrough(e, city); dirty = true end
			end
			-- their portal is open and the game shows them on another map: they went through (Core.portalWaiting)
			-- (only who was seen with us first: a customer who answered from another city was never here)
			if e.ported and not e.gone and Core.atPortal() then
				if not Core.isAway(e) then
					if not e.seenHere then e.seenHere = Core.seenAt(e) end
				elseif e.seenHere then
					e.gone = true; dirty = true
				end
			end
			-- invited from Trade chat (heard in every capital) and still in another city after Core.awayLimit() seconds: out
			-- with the next key press, so nobody stays in the group for a portal they do not come to
			if e.state == "grouped" and not e.remote and not e.ported and pending(e) and Core.isAway(e) then
				e.awaySince = e.awaySince or t
				local limit = Core.awayLimit()
				if not e.awayOut and t - e.awaySince >= limit then
					e.awayOut, e.kickDue = true, true
					log(L("Başka şehirde kaldı, çıkarılacak: ", "Stayed in another city, to be removed: ") .. tostring(e.short))
					Print(string.format(L("%s %d sn'dir başka şehirde: sonraki tuşla gruptan çıkar.",
						"%s has been in another city for %d s: removed with your next key press."), e.short, limit))
					dirty = true
				end
			elseif e.awaySince then
				-- here now (or served): no removal for being away
				if e.awayOut then e.kickDue = nil end
				e.awaySince, e.awayOut = nil, nil
				dirty = true
			end
			if e.state == "invited" and t - math.max(e.invitedAt or t, e.joinAskedAt or 0) > 90 then
				-- no answer. Who said meanwhile where they are keeps the row with its Invite button
				local why = Core.held(e)
				if why and why ~= "limit" then e.state, e.invitedAt, e.askedAt = "new", nil, nil else table.remove(queue, i) end
				dirty = true
			-- ten minutes after they last asked (who declined stays, with the Invite button, until the wait is over)
			elseif (e.state == "new" or e.state == "waiting") and t - math.max(e.at, e.askedAt or 0) > 600 and Core.held(e) ~= "declined" then
				table.remove(queue, i); dirty = true
			elseif e.kickAt and t >= e.kickAt then
				if trade and not trade.done and trade.entry == e then
					-- still trading with us (the tip): the removal waits for the window to close
				elseif e.state == "grouped" and (e.through or not pending(e)) then
					-- the game allows the removal only from a click: the next key press does it (Core.kickDue)
					if not e.kickDue then
						e.kickDue = true
						log(L("Çıkarma zamanı: ", "Time to remove: ") .. tostring(e.short)
							.. L(" (sıradaki tuş basışında)", " (on the next key press)"))
						dirty = true
					end
				else
					e.kickAt = nil
					dirty = true
				end
			elseif e.remote and e.state == "grouped" and not e.arrived and not e.ported and Core.isNear(e) then
				dirty = true -- we reached a stuck customer: the refresh marks it and asks for the tip
			end
		end
		if Core.mageWait or Core.mageLead and (Core.mageLead.leave or 0) > 0 then Core.onRoster() end
		Core.leaveTheirs()
		Core.checkTrade()
		if Core.askJoin() then dirty = true end
		if dirty then changed() elseif ns.UI and ns.UI.tick then ns.UI.tick() end
		closeQuietWhispers()
	end)

	log(L("Giriş: Portal Forever ", "Login: Portal Forever ") .. tostring(ns.VERSION) .. (db.enabled and L(", servis açık", ", service on") or ""))
	if ns.Travel then ns.Travel.init() end
	C_Timer.After(5, function() runesReady = true; Core.checkRunes() end) -- the bags read empty for a moment at login
	if ns.UI and ns.UI.init then ns.UI.init(db) end
	pcall(Core.openChatTab)
	if db.enabled then Core.onRoster() end
	Print(L("yüklendi. /pf ile pencereyi aç, /pf help komutlar.", "loaded. /pf opens the window, /pf help lists the commands.")
		.. (db.enabled and L(" Servis AÇIK.", " Service ON.") or ""))
end

on("PLAYER_LOGIN", start)

-- ---------------------------------------------------------------------------------------------
-- Slash commands

-- built when asked, so the lines are in the interface language (known only after login)
local function helpLines()
	local lines = {
		L("/pf  pencereyi aç/kapat", "/pf  open/close the window"),
		L("/pf on | off  servisi aç/kapat", "/pf on | off  turn the service on/off"),
		L("/pf confirm  servis açıkken kendi portalına çift tık onayı (aç/kapat)", "/pf confirm  service on: your own portal needs a second click (on/off)"),
		L("/pf ad  reklamı kanala gönder", "/pf ad  send the advert to the channel"),
		L("/pf ad2  mahsur oyuncu reklamını gönder (hearthstone'u olmayana scroll ile gidersin)",
			"/pf ad2  send the stuck player advert (you go to someone without a hearthstone with the scroll)"),
		L("/pf bar  tek tuş çubuğunu gizle / göster", "/pf bar  hide / show the one-key bar"),
		L("/pf chat  müşteri sohbetleri için Portal penceresi (aç/kapat)", "/pf chat  the Portal window for customer chat (on/off)"),
		L("/pf bar lock | small | medium | large | left | center | right | reset  çubuğu kilitle, boyutlandır, hizala, ortala",
			"/pf bar lock | small | medium | large | left | center | right | reset  lock, size, align or re-center the bar"),
		L("/pf minimap  minimap simgesini gizle / göster (Shift + sol tık da gizler)",
			"/pf minimap  hide / show the minimap icon (Shift + left click hides it too)"),
		L("/pf stats [reset]  kazanç ve portal sayısı", "/pf stats [reset]  earnings and portal count"),
		L("/pf config  ayarlar", "/pf config  settings"),
		L("/pf ignore <isim> | unignore <isim>", "/pf ignore <name> | unignore <name>"),
		L("/pf black [isim]  kara listeyi göster ya da birini ekle; /pf unblack <isim> çıkar",
			"/pf black [name]  show the blacklist or add someone; /pf unblack <name> removes"),
		L("/pf clear  sırayı temizle", "/pf clear  clear the queue"),
		L("/pf harf  ş ğ ı harflerini aç/kapat (kutucuk görünüyorsa kapalı kalsın)",
			"/pf harf  turn the Turkish letters ş ğ ı on/off (leave off if you see boxes)"),
		L("/pf lang en | tr  arayüz dili (İngilizce / Türkçe), yeniden yüklemeyi sorar", "/pf lang en | tr  interface language (English / Turkish), asks to reload"),
		L("/pf test <mesaj>  bir mesajın nasıl algılanacağını dene", "/pf test <message>  try how a message is understood"),
		L("/pf log [sayı | clear]  addonun son yaptıkları (davet, trade, tuş...); oyun bir işlemi engellerse buraya bak",
			"/pf log [count | clear]  what the addon did last (invite, trade, key...); look here when the game blocks a call"),
		L("Tek tuş: Esc > Key Bindings > Portal Forever, ya da makro: /click PortalForeverActionButton LeftButton 1",
			"One key: Esc > Key Bindings > Portal Forever, or a macro: /click PortalForeverActionButton LeftButton 1"),
	}
	if ns.Travel and ns.Travel.available() then
		table.insert(lines, 5, L("/pf go [bölge]  uzak bir bölgeye git: oradaki oyuncudan davet iste, scroll ile ışınlan",
			"/pf go [zone]  travel to a far zone: ask a player there for an invite, teleport with the scroll"))
	end
	return lines
end

-- /pf bar lock | unlock | small | medium | large | left | center | right | reset: the Bar tab's settings from chat
local function barCommand(rest)
	local UI = ns.UI
	local word, arg = rest:lower():match("^(%S+)%s*(.-)$")
	if word == "lock" or word == "unlock" then
		if word == "lock" then db.ui.barLocked = not db.ui.barLocked or nil else db.ui.barLocked = nil end
		Print(db.ui.barLocked and L("Çubuğun konumu kilitlendi.", "Bar position locked.")
			or L("Çubuğun kilidi açıldı, sürükleyerek taşınabilir.", "Bar unlocked: drag it to move."))
	elseif word == "small" or word == "medium" or word == "large" or word == "size" then
		local NAMES = { small = L("küçük", "small"), medium = L("orta", "medium"), large = L("büyük", "large") }
		local name = word ~= "size" and word or (arg or ""):match("%a+")
		if not NAMES[name] then
			Print(L("Kullanım: /pf bar small | medium | large (şu an ", "Usage: /pf bar small | medium | large (now ")
				.. NAMES[UI and UI.barSizeName and UI.barSizeName() or "large"] .. ")")
			return
		end
		if UI and UI.setBarSize(name) then Print(L("Çubuğun boyutu: ", "Bar size: ") .. NAMES[name]) end
	elseif word == "left" or word == "center" or word == "centre" or word == "right" then
		local old = db.ui.barAlign
		db.ui.barAlign = word == "centre" and "center" or word
		if UI and not UI.layoutBar() then db.ui.barAlign = old end
	elseif word == "reset" then
		if UI and UI.resetBarPosition() then Print(L("Çubuk ekranın ortasına alındı.", "Bar moved to the screen center.")) end
	else
		Print(L("/pf bar lock | small | medium | large | left | center | right | reset", "/pf bar lock | small | medium | large | left | center | right | reset"))
		return
	end
	changed()
end

SLASH_PORTALFOREVER1 = "/pf"
SLASH_PORTALFOREVER2 = "/portalforever"
SlashCmdList.PORTALFOREVER = function(input)
	if not db then return start() end -- not started: says why
	if not db then return end
	local cmd, rest = tostring(input or ""):match("^%s*(%S*)%s*(.-)%s*$")
	cmd = (cmd or ""):lower()
	if cmd == "" then
		if ns.UI then ns.UI.toggle() end
	elseif cmd == "on" then
		Core.setEnabled(true)
	elseif cmd == "off" then
		Core.setEnabled(false)
	elseif cmd == "ad" then
		Core.advertise()
	elseif cmd == "ad2" then
		Core.advertise(true)
	elseif cmd == "go" or cmd == "travel" then
		if not (ns.Travel and ns.Travel.available() and ns.UI and ns.UI.travelGo) then
			Print(L("Yolculuk yalnızca WoW Forever'da var (Scroll of Liminal Passage).", "Travel is for WoW Forever only (Scroll of Liminal Passage)."))
		else
			ns.UI.travelGo(rest)
		end
	elseif cmd == "bar" and rest ~= "" then
		barCommand(rest)
	elseif cmd == "bar" then
		db.ui.barHidden = not db.ui.barHidden or nil
		Print(db.ui.barHidden and L("Çubuk gizlendi (/pf bar ya da Ayarlar > Tek tuş çubuğunu göster ile geri gelir).",
			"Bar hidden (/pf bar or Settings > Show the one-key bar brings it back).") or L("Çubuk gösteriliyor.", "Bar shown."))
		changed()
	elseif cmd == "chat" and (rest:lower() == "tab" or rest:lower() == "window") then
		db.chatTab = true
		Core.setChatDock(false)
		if rest:lower() == "tab" then
			Print(L("Sohbet sekmesi seçeneği kaldırıldı: oyunun yeni fısıltı sekmelerini bozuyordu. Portal sohbeti kendi penceresinde.",
				"The chat tab option is gone: it broke the game's new whisper tabs. The Portal chat is in its own window."))
		else
			Print(Core.chatTabNote() or L("Portal sohbeti: ayrı pencere (servis açıkken görünür).", "Portal chat: a window of its own (shown while the service is on)."))
		end
		changed()
	elseif cmd == "chat" then
		Core.setChatTab(not db.chatTab)
		Print(Core.chatTabNote() or db.chatTab and L("Portal sohbet penceresi AÇIK: servis açıkken görünür.", "Portal chat window ON: shown while the service is on.")
			or L("Portal sohbet penceresi KAPALI: sohbetler yine genel pencerede.", "Portal chat window OFF: the chat is back in the main window."))
		changed()
	elseif cmd == "confirm" then
		db.portalConfirm = not db.portalConfirm
		Print(db.portalConfirm and L("Kendi portalın için onay AÇIK: servis açıkken ilk tık durdurulur, 3 sn içinde ikinci tık geçirir.",
			"Own portal check ON: while the service is on, the first click is held back and a second one within 3 s goes through.")
			or L("Kendi portalın için onay KAPALI.", "Own portal check OFF."))
	elseif cmd == "minimap" or cmd == "icon" then
		if ns.UI and ns.UI.setMinimapShown then ns.UI.setMinimapShown(db.ui.minimapHidden and true or false) end
		Print(db.ui.minimapHidden and L("Minimap simgesi gizlendi.", "Minimap icon hidden.")
			or L("Minimap simgesi gösteriliyor.", "Minimap icon shown."))
		changed()
	elseif cmd == "log" then
		if rest:lower() == "clear" then
			db.log = {}
			Print(L("Günlük temizlendi.", "Log cleared."))
		else
			local list = db.log or {}
			local n = math.max(1, math.min(tonumber(rest) or 20, #list))
			Print(string.format(L("Son %d / %d satır (hepsi: SavedVariables\\PortalForever.lua, /reload sonrası):",
				"Last %d / %d lines (all: SavedVariables\\PortalForever.lua, after /reload):"), math.min(n, #list), #list))
			for i = math.max(1, #list - n + 1), #list do Print("  " .. list[i]) end
		end
	elseif cmd == "stats" then
		if rest:lower() == "reset" then
			Core.resetStats()
			Print(L("İstatistikler sıfırlandı.", "Stats reset."))
		end
		Print(Core.statsLine())
	elseif cmd == "config" or cmd == "ayar" or cmd == "ayarlar" then
		if ns.UI then ns.UI.showSettings() end
	elseif cmd == "ignore" and rest ~= "" then
		db.ignore[rest:lower()] = true
		Print(rest .. L(" yok sayılıyor.", " is ignored."))
	elseif cmd == "black" or cmd == "blacklist" then
		if rest ~= "" then
			Core.addBlacklist(keyOf(rest) or rest:lower(), rest)
		else
			local names = {}
			for _, b in ipairs(Core.blacklistList()) do names[#names + 1] = b.name end
			Print(L("Kara liste: ", "Blacklist: ") .. (#names > 0 and table.concat(names, ", ") or L("boş", "empty")))
			if ns.UI and ns.UI.showBlacklist then ns.UI.showBlacklist() end
		end
		changed()
	elseif (cmd == "unblack" or cmd == "unblacklist") and rest ~= "" then
		if not unblacklist(keyOf(rest) or rest:lower()) then Print(rest .. L(" kara listede değil.", " is not on the blacklist.")) end
		changed()
	elseif cmd == "unignore" and rest ~= "" then
		db.ignore[rest:lower()] = nil
		Print(rest .. L(" artık yok sayılmıyor.", " is no longer ignored."))
	elseif cmd == "harf" then
		db.realLetters = not db.realLetters
		ns.realLetters = db.realLetters
		Print(db.realLetters and L("Türkçe harfler (ş ğ ı) olduğu gibi gösterilecek. Kutucuk görürsen tekrar /pf harf yaz.",
				"Turkish letters (ş ğ ı) will be shown as they are. If you see boxes, type /pf harf again.")
			or L("ş ğ ı harfleri s g i olarak gösterilecek.", "The letters ş ğ ı will be shown as s g i."))
		Print(L("Pencerelerin tamamı /reload sonrası güncellenir.", "All windows update after /reload."))
	elseif cmd == "lang" then
		local want = rest:lower()
		if want == "en" or want == "tr" then
			db.lang = want
			-- asked in the new language (ns.lang itself changes only after the reload)
			if ns.UI and ns.UI.askReload then
				ns.UI.askReload(want)
			else
				Print(want == "tr" and "Arayüz dili: Türkçe. Uygulamak için /reload yaz."
					or "Interface language: English. Type /reload to apply.")
			end
		else
			Print(L("Arayüz dili: ", "Interface language: ") .. ((db.lang == "tr") and L("Türkçe", "Turkish") or L("İngilizce", "English"))
				.. L(". Değiştirmek için: /pf lang en | tr", ". To change it: /pf lang en | tr"))
		end
	elseif cmd == "clear" then
		Core.clear()
		Print(L("Sıra temizlendi.", "Queue cleared."))
	elseif cmd == "test" then
		local pub = P.parse(rest, false, parseKnown(), Core.currentCity())
		local dir = P.parse(rest, true, parseKnown(), Core.currentCity())
		Print(L("Genel kanal: ", "Public channel: ") .. (pub and P.describe(pub, not ns.isTr()) or L("algılanmadı", "not understood"))
			.. L("  |  Fısıltı: ", "  |  Whisper: ") .. (dir and P.describe(dir, not ns.isTr()) or L("algılanmadı", "not understood")))
	else
		for _, line in ipairs(helpLines()) do Print(line) end
	end
end
