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
local function itemIdByName(name)
	if itemIds[name] then return itemIds[name] end
	if db and type(db.items) == "table" and tonumber(db.items[name]) then
		itemIds[name] = tonumber(db.items[name])
		return itemIds[name]
	end
	local getInfo = (C_Item and C_Item.GetItemInfo) or GetItemInfo
	if not (numSlots and itemIdAt and getInfo) then return nil end
	local want = name:lower()
	for bag = 0, NUM_BAGS do
		local ok, n = pcall(numSlots, bag)
		for slot = 1, (ok and n or 0) do
			local ok2, id = pcall(itemIdAt, bag, slot)
			if ok2 and id then
				local ok3, found = pcall(getInfo, id)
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
	sendNow(item.text, item.kind, item.target)
	C_Timer.After(0.6, pump)
end

local function queueChat(text, kind, target)
	if type(text) ~= "string" or text == "" then return end
	outbox[#outbox + 1] = { text = text:sub(1, 255), kind = kind, target = target }
	if not pumping then
		pumping = true
		pump()
	end
end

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

-- Fills {tokens} of a message template.
function Core.fill(template, e, extra)
	local name = e and e.short and (e.short:match("^%S+") or e.short) or ""
	local values = {
		name = name,
		dest = e and e.dest and ns.DEST[e.dest] and ns.DEST[e.dest].name or "your city",
		dests = extra and extra.dests or Core.destList(),
		service = extra and extra.service or e and P.describe(Core.offer(e), true) or "",
		price = db.price or "",
		rprice = db.remotePrice or "",
		city = Core.placeName(),
		conj = Core.conjText(),
		lockbox = Core.lockboxOn() and string.format(" + lockbox opening (up to %d)", tonumber(db.lockboxSkill) or 125) or "",
		gold = extra and extra.gold or "",
		secs = extra and extra.secs or "",
		-- "UC 2 Orgrimmar" in a chat channel (Core.adFrom), "to Orgrimmar" anywhere else
		route = extra and extra.route or ("to " .. (e and e.dest and ns.DEST[e.dest] and ns.DEST[e.dest].name or "your city")),
		pin = extra and extra.pin or "",
		offer = extra and extra.offer or "",
		mark = (db.selfMark and string.format(" - look for the %s over my head!", ns.MARKS_EN[Core.markIcon()])) or "",
	}
	return (tostring(template or ""):gsub("{(%a+)}", function(k) return values[k] end))
end

local function whisperT(e, key, extra)
	if not db.autoWhisper or not e or not e.name then return end
	local template = db.msg[key]
	if type(template) ~= "string" or template == "" then return end
	queueChat(Core.fill(template, e, extra), "WHISPER", e.name)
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

local function takePaidAhead(e)
	local p = e and e.key and paidAhead[e.key]
	if not p then return end
	paidAhead[e.key] = nil
	if GetTime() - p.at > PAID_AHEAD_KEEP then return end
	e.tip = (e.tip or 0) + p.copper
	log(L("Önceden verilen tip sayıldı: ", "Tip paid ahead counted: ") .. tostring(e.short) .. " (" .. Core.money(p.copper) .. ")")
end

local function reportUnpaid(e)
	takePaidAhead(e)
	if not db.blacklistAsk or not e or not e.key or (e.tip or 0) > 0 or not (e.ported or e.served) then return end
	if Core.isBlacklisted(e.key) then return end
	-- The whisper goes only to who got something for certain: water, food or a box in a trade, or a portal they
	-- were seen going through (with us first, then on another map). Removed by us before that, gone when the
	-- group broke up, or never at the portal: we are told, they are not. Nor is a group member who never asked us
	-- for anything (a friend we handed water to, the party of who invited us).
	local sure = not e.unasked and (e.served or e.gone)
	log(L("Tip vermeden gitti: ", "Left without a tip: ") .. tostring(e.short)
		.. (sure and "" or L(" (portaldan geçtiği görülmedi: fısıltı yok)", " (not seen going through the portal: no whisper)")))
	if sure then
		local got = { dest = e.gone and e.dest or nil, water = e.gotWater, food = e.gotFood, lockbox = e.gotBox }
		whisperT(e, "noTip", { service = P.describe(got, true) })
	end
	Print("|cffff4040" .. string.format(L("%s tip vermeden gitti. Kara listeye almak için: /pf black %s",
		"%s left without a tip. To blacklist them: /pf black %s"), tostring(e.short), tostring(e.short)) .. "|r")
	if ns.UI and ns.UI.askBlacklist then ns.UI.askBlacklist(e.key, e.short) end
end

local function tellBlacklisted(sender, key)
	if not db.autoWhisper then return end
	if blackTold[key] and now() - blackTold[key] < 600 then return end
	local template = db.msg.blacklisted
	if type(template) ~= "string" or template == "" then return end
	blackTold[key] = now()
	log(L("Kara listedeki istek yaptı, cevap: ", "Blacklisted player asked, answered: ") .. tostring(sender))
	queueChat(Core.fill(template, { short = firstOf(plain(sender)) }), "WHISPER", sender)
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

local INVITE_WHISPER_WAIT = 1.5 -- seconds between an invite and its whisper
local function invite(e, quiet)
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
		if db.autoRaid and inGroup() and not inRaid() and ConvertToRaid then
			log(L("Raide çevir: ConvertToRaid", "Convert to raid: ConvertToRaid"))
			pcall(ConvertToRaid)
		end
		if e.state ~= "waiting" then
			e.state = "waiting"
			whisperT(e, "full")
		end
		return false
	end
	local fn = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
	log(L("Davet: InviteUnit ", "Invite: InviteUnit ") .. tostring(e.name))
	if not (fn and pcall(fn, e.name)) then
		if not quiet then Print(L("Davet gönderilemedi: ", "Invite could not be sent: ") .. tostring(e.short)) end
		return false
	end
	e.state, e.invitedAt = "invited", now()
	lastInvite[e.key] = now()
	local lockboxOnly = not e.remote and e.lockbox and not (e.dest or e.portal or e.water or e.food)
	if lockboxOnly then e.lockboxTold = true end
	-- the whisper waits a moment: the game answers a refused invite ("already in a group") within it, and "Inviting
	-- you..." followed by "I can't invite you" were two whispers that said the opposite
	local at = e.invitedAt
	C_Timer.After(INVITE_WHISPER_WAIT, function()
		if e.inviteSaid == at or e.invitedAt ~= at or Core.findByName(e.name) ~= e then return end
		if (e.refusedAt and e.refusedAt >= at) or (e.state ~= "invited" and e.state ~= "grouped") then return end
		e.inviteSaid = at
		if e.remote then
			whisperT(e, "remoteInvite", { dests = Core.destList(false, true) })
		elseif lockboxOnly then
			whisperT(e, "lockbox")
		elseif not (e.dest or e.water or e.food) then
			whisperT(e, "whereTo")
		else
			whisperT(e, "invite")
		end
	end)
	return true
end
Core.invite = function(e) return invite(e, false) end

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
	if not (InitiateTrade and pcall(InitiateTrade, unit)) then return false end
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

local function onJoined(e)
	-- our portal to their city still stands (they answered the open-portal advert): no second portal, they walk in
	local openCode
	if e.dest then
		openCode = (Core.openPortal(e.dest))
	elseif inviteOnly(e) and not Core.isAway(e) then
		openCode = (Core.openPortal())
	end
	if openCode and not e.ported and not e.remote then
		if not e.dest then e.dest, e.assumed = openCode, true end -- no city named: taken to want the open one
		e.ported, e.seenHere = true, Core.isNear(e) or nil
		countCustomer(e)
		scheduleKick(e) -- the one-key button offers the trade for the tip
		whisperT(e, "portalUp")
		log(L("Açık portala katıldı: ", "Joined for the open portal: ") .. tostring(e.short) .. " (" .. openCode .. ")")
	end
	Core.foodOnly(e)
	if e.remote then return end -- far away: the scroll step comes first, the tip is asked on arrival
	if db.tipFirst and (e.dest or e.portal) and not e.ported and (e.tip or 0) == 0 then whisperT(e, "tipFirst") end
	-- their level is known only now: water or food below it is said once (when they named a level, the invite said it)
	if (e.water or e.food) and not e.level and not e.lowTold then
		local offer = Core.lowOffer(e)
		if offer then
			e.lowTold = true
			whisperT(e, "lowLevel", { offer = offer })
		end
	end
	-- where we stand, as a map pin they can click (unless they are already next to us)
	if not inTradeRange(e) then
		local pin = Core.mapPinLink()
		if pin then whisperT(e, "mapPin", { pin = pin }) end
	end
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
-- group = it came from our group chat (an answer goes back there).
function Core.handleRequest(sender, req, source, direct, group)
	if not db.enabled then return end
	if Core.isAfk() then
		log(L("AFK: istek alınmadı: ", "AFK: request not taken: ") .. tostring(sender))
		return
	end
	local key = keyOf(sender)
	if not key or isMe(sender) then return end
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

	local e = Core.findByName(sender)
	if e then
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
			if not standing then e.ported, e.gone = false, nil end
		end
		if req.portal then e.portal = true end
		if req.remote and not e.ported then e.remote = true end
		if req.lockbox then e.lockbox = true end
		if req.water then e.water = true end
		if req.food then e.food = true end
		if req.stacks then e.stacks = req.stacks end
		if req.level then e.level = req.level end
		e.kickAt, e.kickDue = nil, nil
		if standing then scheduleKick(e) end
		-- already with us and asking for something new: say it was heard, where they asked
		if e.state == "grouped" and direct and newKind then
			local text = db.autoWhisper and db.msg.added
			if type(text) == "string" and text ~= "" then
				text = Core.fill(text, e)
				if group then groupSay(text) else queueChat(text, "WHISPER", e.name) end
			end
		end
		if e.state == "new" and db.autoInvite then
			invite(e, true)
		elseif e.state == "invited" and direct and req.invite and now() - (e.invitedAt or 0) > 15 then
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
	if #queue >= 25 then
		log(L("Sıra dolu (25), istek alınmadı: ", "Queue full (25), request not taken: ") .. tostring(sender))
		return
	end

	e = {
		key = key, first = firstOf(key), name = sender, short = plain(sender) or sender,
		dest = req.dest, portal = req.portal or false, water = req.water or false, food = req.food or false,
		stacks = req.stacks, level = req.level, state = "new", at = now(), tip = 0, source = source, remote = req.remote or nil, lockbox = req.lockbox or nil,
	}
	queue[#queue + 1] = e
	takePaidAhead(e)
	playSound()
	local link = "|cff66ccff|Hplayer:" .. sender .. "|h[" .. e.short .. "]|h|r"
	Print(string.format("%s: %s (%s)", link, P.describe(e, not ns.isTr()), source or "?"))
	if e.portal and not e.dest then
		alert(string.format(L("%s: portal istiyor, şehir soruluyor", "%s: wants a portal, asking which city"), e.short))
	else
		alert(string.format("%s:  %s", e.short, P.describe(e, not ns.isTr())))
	end

	local unit = Core.unitFor(e)
	if unit then
		e.state, e.unit, e.joinedAt = "grouped", unit, now()
		-- already in our group, so no invite whisper: ask the city here
		if e.portal and not e.dest and not e.remote then whisperT(e, "whereTo") end
		onJoined(e)
	elseif db.autoInvite then
		invite(e, false)
	end
	changed()
end

function Core.remove(e)
	removeEntry(e)
	changed()
end

function Core.clear()
	for i = #queue, 1, -1 do queue[i] = nil end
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
function Core.kickDueList(except)
	local list = {}
	for _, e in ipairs(queue) do
		if e ~= except and e.kickDue and e.state == "grouped" and (e.awayOut or not pending(e))
			and not (trade and not trade.done and trade.entry == e) then
			list[#list + 1] = e
		end
	end
	return list
end

function Core.kickDue(except)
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
-- secret value here, which is never nil, so only "nil or not" is read. Setting the icon we already have would take
-- it off. In a raid only the leader and assistants may set icons.
local markTried -- the step was clicked in this group: not offered again until we leave it

function Core.markIcon() return math.max(1, math.min(8, math.floor(tonumber(db.selfMarkIcon) or 1))) end

function Core.needsMark()
	if markTried or not (db and db.enabled and db.selfMark and inGroup()) then return false end
	if IsInRaid and IsInRaid() and not (UnitIsGroupLeader("player") or (UnitIsGroupAssistant and UnitIsGroupAssistant("player"))) then
		return false
	end
	if not GetRaidTargetIndex then return false end
	local ok, index = pcall(GetRaidTargetIndex, "player")
	return ok and index == nil
end

function Core.markClicked()
	log(L("İşaret: /tm tıklandı", "Mark: /tm clicked"))
	markTried = true
	C_Timer.After(0.3, changed)
end

local lastGroupSize
function Core.onRoster()
	local size = inGroup() and groupSize() or 0
	if size ~= lastGroupSize then
		log(L("Grup: ", "Group: ") .. (size == 0 and L("yok", "none") or (size .. L(" kişi", " players"))))
		lastGroupSize = size
	end
	if not inGroup() then markTried = nil end -- the next group gets the mark again
	local units = groupUnits()
	for i = #queue, 1, -1 do
		local e = queue[i]
		local unit = Core.unitFor(e, units)
		if unit then
			e.unit = unit
			if e.state ~= "grouped" then
				e.state, e.joinedAt = "grouped", now()
				onJoined(e)
			end
		else
			e.unit = nil
			if e.state == "grouped" then -- left (or was removed): done
				reportUnpaid(e)
				table.remove(queue, i)
			end
		end
	end
	if db.enabled and db.autoInvite and not Core.isAfk() then
		for _, e in ipairs(queue) do
			if e.state == "waiting" and roomLeft() > 0 and canInvite() then invite(e, true) end
		end
	end
	changed()
end

local function systemPattern(fmt)
	if type(fmt) ~= "string" then return nil end
	fmt = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%s", "(.+)")
	return "^" .. fmt .. "$"
end
local DROP_PATTERNS -- built at login, when the game's strings are loaded

local function onSystem(text)
	if type(text) ~= "string" then return end
	for _, drop in ipairs(DROP_PATTERNS or {}) do
		local who = text:match(drop.pattern)
		if who then
			local e = Core.findByName(who)
			if e and e.state ~= "grouped" then
				e.refusedAt = now() -- the invite whisper waiting for this invite is not sent
				if drop.keep then
					-- already in a group: often their own, and they invite us. The request stays, so once we are in
					-- their group the button offers the trade as usual (an unanswered invite still times out)
					log(L("Zaten grupta, davetini bekliyor: ", "Already in a group, waiting for their invite: ") .. tostring(e.short))
					-- they do not know why no invite came: said once
					if not e.groupTold then
						e.groupTold = true
						whisperT(e, "inGroup")
					end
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
function Core.portalOpened(code)
	portalUntil = now() + 65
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

function Core.addPortalMembers(code)
	if not (db.enabled and inGroup()) or inRaid() then return end
	for _, u in ipairs(groupUnits()) do
		local ok, first, second = pcall(UnitName, u)
		local readable = ok and not (issecretvalue and (issecretvalue(first) or issecretvalue(second)))
		local name = readable and fullName(first, second) or nil
		local key = name and keyOf(name)
		if key and not isMe(name) and not Core.findByName(name) and #queue < 25 then
			local e = { key = key, first = firstOf(key), name = name, short = plain(name) or name, state = "grouped",
				dest = code, portal = true, ported = true, assumed = true, unasked = true, water = false, food = false, at = now(), joinedAt = now(),
				tip = 0, source = L("Grup", "Group"), unit = u }
			queue[#queue + 1] = e
			takePaidAhead(e)
			countCustomer(e)
			scheduleKick(e)
			log(L("Satırı olmayan grup üyesi portalı kullanıyor: ", "A group member with no row takes the portal: ") .. e.short)
		end
	end
end

local PORTAL_SPELLS, CONJURE_SPELLS = {}, {}
for code, d in pairs(ns.DEST) do PORTAL_SPELLS[d.portal] = code end
for _, id in ipairs(ns.CONJURE_WATER) do CONJURE_SPELLS[id] = true end
for _, id in ipairs(ns.CONJURE_FOOD) do CONJURE_SPELLS[id] = true end

local function onSpell(unit, _, spellId)
	if unit ~= "player" then return end
	local code = PORTAL_SPELLS[spellId]
	if code or CONJURE_SPELLS[spellId] then log(L("Büyü: ", "Spell: ") ..tostring(Core.spellName(spellId) or spellId)) end
	if code then
		Core.portalOpened(code)
		addStat("portals", 1)
		for _, e in ipairs(queue) do
			-- who named no city and is in another city (Trade chat is shared) is not here for this portal
			local unnamed = not e.dest and (e.portal or inviteOnly(e)) and not Core.isAway(e)
			if e.state == "grouped" and (e.dest == code or unnamed) and not e.ported then
				-- no city named ("inv" alone, as the advert asks): taken to want this one. Before, such a customer
				-- was never marked, so no trade for the tip was offered and leaving without one was not reported
				if not e.dest then e.assumed = true end
				e.ported, e.dest, e.seenHere = true, code, Core.isNear(e) or nil
				countCustomer(e)
				scheduleKick(e) -- the one-key button now offers the trade for the tip (step 3b)
			end
		end
		Core.addPortalMembers(code)
		-- how long it stays open, counting down on screen
		if ns.UI and ns.UI.showPortalTimer then ns.UI.showPortalTimer(code, ns.PORTAL_SECONDS) end
		if db.partyAnnounce then groupSay(Core.fill(db.msg.portalUp, { dest = code })) end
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
	if e then e.tipTraded = true end
	if e and db.autoFillTrade and (e.water or e.food) then C_Timer.After(0.4, Core.fillTrade) end
	changed()
end

-- A trade ended. Called a second after "Trade complete." or after the window closed, so our gold is up to date:
-- the tip is the gold we gained during the trade (the offered gold is the fallback). A trade that was cancelled
-- (no "Trade complete." and no gold gained) counts nothing.
local function finishTrade(t)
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
	if e or t.member or db.enabled then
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
		if money > 0 then whisperT(e, "thanks", { gold = Core.money(money) }) end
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
	if money > 0 and t.name then unblacklist(keyOf(t.name), true) end
	if money > 0 and (e or t.member or db.enabled) then
		local who = e and e.short or t.name
		logTip(who, money, e and P.describe(e, not ns.isTr()) or nil)
		Print(string.format(L("%s tip verdi: %s", "%s tipped %s"), tostring(who), Core.money(money)))
		playSound()
	end
	changed()
end

local function onTradeDone()
	local t = trade
	if not t or t.done then return end
	t.completed = true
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

local computeAction

-- Our mark and the removal of served customers ride along with the next click (portal, conjure, trade, scroll): the
-- game allows both only from a click. The mark is a /tm line before the action in the button's macro, the removal
-- runs in PostClick. Only when there is nothing else to click is either a step of its own.
function Core.nextAction()
	local a = computeAction()
	if a and a.kind == "idle" and db and db.enabled and Core.isAfk() then
		a.text = L("AFK: yeni istekler duraklatıldı (hareket edince devam eder)", "AFK: new requests paused (goes on when you move)")
	end
	-- never the customer this very click is for (a trade for their tip)
	local due = a and db and db.enabled and Core.kickDueList(a.entry) or {}
	if #due > 0 then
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
		if a.kind == "spell" or a.kind == "item" or a.kind == "trade" or a.kind == "kick" then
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
					text = string.format(L("Scroll için han ya da şehre gir (%s, %s)", "Go into an inn or a city for the scroll (%s, %s)"), e.short, zone) }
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
	if not (TradeFrame and TradeFrame:IsShown()) then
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

	-- 4. keep some stock ready
	if db.sellWater and waterSpell and haveW < (tonumber(db.keepWater) or 0) * ns.STACK_SIZE then
		return { kind = "spell", spell = Core.spellName(waterSpell), icon = ns.ICON_WATER, text = string.format(L("Stok için su yap (%d)", "Conjure water for stock (%d)"), haveW) }
	end
	if db.sellFood and foodSpell and haveF < (tonumber(db.keepFood) or 0) * ns.STACK_SIZE then
		return { kind = "spell", spell = Core.spellName(foodSpell), icon = ns.ICON_FOOD, text = string.format(L("Stok için yemek yap (%d)", "Conjure food for stock (%d)"), haveF) }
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
	return { kind = "idle", icon = ns.ICON_IDLE, text = #queue > 0 and L("Müşteri gruba bekleniyor...", "Waiting for the customer to join...")
		or L("Hazır, istek bekleniyor", "Ready, waiting for requests") }
end

-- ---------------------------------------------------------------------------------------------
-- Advert (only from a click or a typed command: the game sends public lines only then)

-- A chat channel's settings key: "2. Trade - City" and "Trade - Orgrimmar" are both "trade", "Trade (Services) - City"
-- is "trade (services)". Say and yell are "say" and "yell".
function Core.channelKey(name)
	local s = tostring(name or ""):lower():gsub("^%d+%.%s*", "")
	s = s:gsub("%s+%-%s+.*$", "")
	return s
end

-- The number of the channel with this key (or, for settings saved before 0.5.10, a part of its name), or nil.
local function channelId(word)
	if not GetChannelName then return nil end
	word = tostring(word or ""):lower()
	local loose
	for i = 1, 20 do
		local id, name = GetChannelName(i)
		if type(id) == "number" and id > 0 and type(name) == "string" then
			if Core.channelKey(name) == word then return id end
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
			local key = Core.channelKey(name)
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
	local template = remote and db.msg.remoteAd or db.msg.ad
	if remote then
		local s = Core.fill(template, nil, { dests = Core.destList(true, true) })
		if #s > 255 then s = Core.fill(template, nil, { dests = Core.destList(false, true) }) end
		return s, #s
	end
	-- the links already read "Portal: ...", so the plain form carries the word itself
	local from = Core.adFrom(kind)
	local word = from ~= "" and ("portals " .. from) or "portals to "
	local plain = Core.fill(template, nil, { dests = word .. Core.destList(true) })
	if #plain > 255 then plain = Core.fill(template, nil, { dests = word .. Core.destList() }) end
	if db.adLinks then
		local links = {}
		for _, code in ipairs(Core.offerDests()) do
			local link = spellLink(ns.DEST[code].portal)
			if link then links[#links + 1] = link end
		end
		if #links > 0 then
			local linked = Core.fill(template, nil, { dests = from .. table.concat(links, " ") })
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
	end
	changed()
end

-- While our portal stands: "Portal to Undercity is open for 42 more sec! Want in?" to the advert channel, or yelled
-- (kind = "yell"). Only from a click (the horn, or the portal countdown): the game sends public lines only then.
function Core.portalAdvertise(kind, which)
	local code, left = Core.openPortal(which)
	if not code then
		Print(L("Açık portal yok.", "No portal is open."))
		return
	end
	local template = db.msg.portalAd
	if type(template) ~= "string" or template == "" then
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

local function onPublic(text, sender, source)
	if not db.enabled then return end
	local here = Core.currentCity()
	local req = P.parse(text, false, parseKnown(), here)
	if not req and here then
		-- a portal to the city we stand in: said in the log, so the missed line can be traced
		local all = P.parse(text, false, (Core.knownDests()), here)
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
-- that stayed quiet for db.closeWhisperDelay seconds are closed. Not the one being typed in or under the mouse.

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
		elseif f and f.isTemporary and (f.chatType == "WHISPER" or f.chatType == "BN_WHISPER") and f:IsShown() then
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
	local template = db.msg.priceAnswer
	if type(template) ~= "string" or template == "" then return end
	priceAnswered[key] = now()
	log(L("Fiyat sorusu, cevap: ", "Price question, answered: ") .. tostring(sender))
	queueChat(Core.fill(template, { short = firstOf(plain(sender)) }), "WHISPER", sender)
end

local function onDirect(text, sender, source, group)
	if not db.enabled then return end
	local req = P.parse(text, true, parseKnown(), Core.currentCity())
	if req then
		Core.handleRequest(sender, req, source, true, group)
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

local function start()
	PortalForeverDB = type(PortalForeverDB) == "table" and PortalForeverDB or {}
	db = PortalForeverDB
	-- interface language: settings saved before 0.4.0 (the addon was Turkish only) keep Turkish, a new install is English
	if db.lang ~= "en" and db.lang ~= "tr" then db.lang = next(db) and "tr" or "en" end
	ns.lang = db.lang
	ns.setBindingNames()
	-- before 0.3.1 the gift threshold was in silver only
	if db.bonusMinCopper == nil and tonumber(db.bonusMin) then db.bonusMinCopper = math.floor(db.bonusMin * 100) end
	db.bonusMin = nil
	-- before 0.5.10 say and yell shared one check box
	if db.listenYell == nil and db.listenSay ~= nil then db.listenYell = db.listenSay end
	copyDefaults(db, ns.DEFAULTS)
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
	db.blacklistOn = nil -- 0.4.3 test builds: blacklisted by themselves; now blacklistAsk only asks
	for _, old in ipairs(ns.OLD_DEFAULTS.priceAnswer) do
		if db.msg.priceAnswer == old then db.msg.priceAnswer = ns.DEFAULTS.msg.priceAnswer end
	end
	for _, old in ipairs(ns.OLD_DEFAULTS.price) do
		if db.price == old then db.price = ns.DEFAULTS.price end
	end
	for _, key in ipairs({ "invite", "whereTo", "portalAd", "noTip" }) do
		for _, old in ipairs(ns.OLD_DEFAULTS[key] or {}) do
			if db.msg[key] == old then db.msg[key] = ns.DEFAULTS.msg[key] end
		end
	end
	ns.realLetters = db.realLetters and true or false
	-- the bar is on screen unless switched off in the settings (before 0.5.4 the X hid it until the next login)
	if not db.ui.barSetting then db.ui.barHidden, db.ui.barSetting = nil, 1 end
	if type(db.stats) ~= "table" then db.stats = {} end
	copyDefaults(db.stats, STATS_DEFAULT)
	stats()

	DROP_PATTERNS = {}
	for _, g in ipairs({ "ERR_DECLINE_GROUP_S", "ERR_ALREADY_IN_GROUP_S", "ERR_BAD_PLAYER_NAME_S", "ERR_INVITE_PLAYER_REFUSED_S" }) do
		local p = systemPattern(_G[g])
		if p then DROP_PATTERNS[#DROP_PATTERNS + 1] = { pattern = p, keep = g == "ERR_ALREADY_IN_GROUP_S" } end
	end

	on("CHAT_MSG_CHANNEL", function(text, sender, _, channelName, _, _, _, _, baseName)
		local name = (baseName and baseName ~= "") and baseName or channelName
		local key, kind = Core.channelKey(name), channelKind(name)
		if key:find("magetaxi", 1, true) or not Core.listens(key) then return end
		onPublic(text, sender, (kind == "trade" and "Trade") or (kind == "general" and "General") or tostring(name))
	end)
	-- /say and /yell: a line from our customer (in the queue or in our group) is read as if whispered, so "uc"
	-- alone names the city; anyone else's is a public line
	local function nearby(text, sender, source, listen)
		local key = not isMe(sender) and keyOf(sender)
		if key and (Core.findByName(sender) or Core.unitFor({ key = key, first = firstOf(key) })) then
			onDirect(text, sender, source)
		elseif listen then
			onPublic(text, sender, source)
		end
	end
	on("CHAT_MSG_SAY", function(text, sender) nearby(text, sender, "Say", db.listenSay) end)
	on("CHAT_MSG_YELL", function(text, sender) nearby(text, sender, "Yell", db.listenYell) end)
	on("CHAT_MSG_WHISPER", function(text, sender, ...)
		noteWhisper(sender)
		-- the Portal window's line first: the filter already took it out of the game's chat
		chatWhisper("CHAT_MSG_WHISPER", text, sender, (select(9, ...)))
		if db.listenWhisper then onDirect(text, sender, L("Fısıltı", "Whisper")) end
	end)
	on("CHAT_MSG_WHISPER_INFORM", function(text, target, ...)
		noteWhisper(target)
		chatWhisper("CHAT_MSG_WHISPER_INFORM", text, target, (select(9, ...)))
	end)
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
		if t then C_Timer.After(1.5, function() finishTrade(t) end) end
	end)
	on("TRADE_REQUEST", function(name)
		if type(name) == "string" and not (issecretvalue and issecretvalue(name)) then
			log(L("Trade isteği geldi: ", "Trade request from: ") .. name)
		end
	end)
	on("TRADE_REQUEST_CANCEL", function() log(L("Trade isteği iptal oldu", "Trade request cancelled")) end)
	-- The game's trade errors go to the log. "You are already trading" with no trade window on screen is a trade that
	-- hung (a request nobody answered, a window gone without closing): it is cancelled, so the next press works.
	local lastUnstick = -100
	on("UI_ERROR_MESSAGE", function(a, b)
		local msg = type(b) == "string" and b or a
		if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
		local low = msg:lower()
		local busy = (ERR_ALREADY_TRADING and msg == ERR_ALREADY_TRADING) or low:find("^you are already trading")
			or low:find("^you're already trading")
		if not busy and not low:find("trad", 1, true) then return end
		log(L("Oyun (trade): ", "Game (trade): ") .. msg)
		if busy and not (TradeFrame and TradeFrame:IsShown()) and now() - lastUnstick > 3 then
			lastUnstick = now()
			if CancelTrade then pcall(CancelTrade) end
			if CloseTrade then pcall(CloseTrade) end
			log(L("Askıda kalan trade iptal edildi: CancelTrade", "Hung trade cancelled: CancelTrade"))
			Print(L("Askıda kalan bir trade vardı, iptal edildi. Trade'i yeniden aç.",
				"A trade was hanging; it is cancelled. Open the trade again."))
		end
	end)
	on("PLAYER_MONEY", changed)
	on("UI_INFO_MESSAGE", function(a, b)
		local msg = type(b) == "string" and b or a
		if msg == (ERR_TRADE_COMPLETE or "Trade complete.") then onTradeDone() end
	end)
	on("BAG_UPDATE_DELAYED", function() Core.checkRunes(); changed() end)
	on("SPELLS_CHANGED", function() Core.checkRunes(); changed() end)
	-- Reagent Economy stops working after a death (until a relog): look again once alive
	on("PLAYER_ALIVE", function() Core.checkRunes(); changed() end)
	on("PLAYER_UNGHOST", function() Core.checkRunes(); changed() end)
	on("ZONE_CHANGED_NEW_AREA", changed)
	on("PLAYER_UPDATE_RESTING", changed)
	on("PLAYER_REGEN_ENABLED", changed)

	-- once a second: invites that were never answered, removals after a portal, the button
	C_Timer.NewTicker(1, function()
		local t, dirty = now(), false
		for i = #queue, 1, -1 do
			local e = queue[i]
			-- their portal is open and the game shows them on another map: they went through (Core.portalWaiting)
			-- (only who was seen with us first: a customer who answered from another city was never here)
			if e.ported and not e.gone and Core.atPortal() then
				if not Core.isAway(e) then
					if not e.seenHere and Core.isNear(e) then e.seenHere = true end
				elseif e.seenHere then
					e.gone = true; dirty = true
				end
			end
			-- invited from Trade chat (heard in every capital) and still in another city after AWAY_LIMIT seconds: out
			-- with the next key press, so nobody stays in the group for a portal they do not come to
		if e.state == "grouped" and not e.remote and not e.ported and pending(e) and Core.isAway(e) then
				e.awaySince = e.awaySince or t
				if db.sameCityOnly and not e.sameCityHandled then
					e.sameCityHandled = true
					e.awayOut, e.kickDue, e.awayTold = true, true, true
					local zone = Core.zoneOf(e.unit) or "another zone"
					if db.autoWhisper and e.name then
						queueChat(string.format("Hi %s! I'm in %s, looks like you're in %s — removing you from group so you can grab a port there :)",
							e.short or "", Core.placeName(), zone), "WHISPER", e.name)
					end
					log("Wrong zone detected (" .. zone .. "), queued for fast kick: " .. tostring(e.short))
					dirty = true
				elseif not e.awayOut and t - e.awaySince >= AWAY_LIMIT then
					e.awayOut, e.kickDue = true, true
					log(L("Başka şehirde kaldı, çıkarılacak: ", "Stayed in another city, to be removed: ") .. tostring(e.short))
					Print(string.format(L("%s %d sn'dir başka şehirde: sonraki tuşla gruptan çıkar.",
						"%s has been in another city for %d s: removed with your next key press."), e.short, AWAY_LIMIT))
					dirty = true
				end
			elseif e.awaySince then
				-- here now (or served): no removal for being away
				if e.awayOut then e.kickDue = nil end
				e.awaySince, e.awayOut = nil, nil
				dirty = true
			end
			if e.state == "invited" and t - (e.invitedAt or t) > 90 then
				table.remove(queue, i); dirty = true
			elseif (e.state == "new" or e.state == "waiting") and t - e.at > 600 then
				table.remove(queue, i); dirty = true
			elseif e.kickAt and t >= e.kickAt then
				if trade and not trade.done and trade.entry == e then
					-- still trading with us (the tip): the removal waits for the window to close
				elseif e.state == "grouped" and not pending(e) then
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
		if dirty then changed() elseif ns.UI and ns.UI.tick then ns.UI.tick() end
		closeQuietWhispers()
	end)

	log(L("Giriş: Portal Forever ", "Login: Portal Forever ") .. tostring(ns.VERSION) .. (db.enabled and L(", servis açık", ", service on") or ""))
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
	return {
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
		L("/pf minimap  minimap simgesini gizle / göster (Ctrl + sol tık da gizler)",
			"/pf minimap  hide / show the minimap icon (Ctrl + left click hides it too)"),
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
		L("Tek tuş: Esc > Key Bindings > Portal Forever, ya da makro: /click PortalForeverActionButton",
			"One key: Esc > Key Bindings > Portal Forever, or a macro: /click PortalForeverActionButton"),
	}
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
