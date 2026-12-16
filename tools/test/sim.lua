-- Loads Data, Parser and Core with a fake game and walks a water customer and a portal customer through.
local dir = "%DIR%"
local clock = 1000
local handlers, sent, timers = {}, {}, {}

-- What the game blocks in combat: moving, sizing, showing, hiding or changing attributes of a secure frame or any
-- frame holding one. Every such call made in combat is recorded here (combatCalls), so a scenario can check it.
local combatCalls = {}
local GUARDED = { Show = true, Hide = true, SetShown = true, SetPoint = true, ClearAllPoints = true, SetSize = true,
	SetWidth = true, SetHeight = true, SetScale = true, SetAttribute = true, SetParent = true, SetAllPoints = true,
	StartMoving = true, StopMovingOrSizing = true, EnableMouse = true, SetFrameLevel = true, SetFrameStrata = true,
	RegisterForClicks = true, SetAlpha = true }
local function guard(self, k)
	if GUARDED[k] and self._protected and InCombatLockdown and InCombatLockdown() then
		combatCalls[#combatCalls + 1] = (self._name or "frame") .. ":" .. k .. "\n" .. debug.traceback("", 3)
	end
end
local frameStub
local function method(k)
		if k == "SetScript" then return function(self, name, fn) self["_" .. name] = fn end end
		if k == "GetFrameLevel" then return function() return 1 end end
		if k == "CreateTexture" or k == "CreateFontString" then return function() return frameStub() end end
		if k == "SetText" then return function(self, s) self._text = s end end
		if k == "GetText" then return function(self) return self._text end end
		if k == "SetAttribute" then return function(self, a, v) self["@" .. a] = v end end
		if k == "GetAttribute" then return function(self, a) return self["@" .. a] end end
		if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
		if k == "SetPoint" then return function(self, ...) self._pt = { ... } end end
		if k == "SetSize" then return function(self, w, h) self._w, self._h = w, h end end
		if k == "SetScale" then return function(self, v) self._scale = v end end
		if k == "GetScale" then return function(self) return self._scale end end
		if k == "IsShown" then return function(self) return self._shown end end
		if k == "Show" then return function(self) self._shown = true end end
		if k == "Hide" then return function(self) self._shown = false end end
		if k == "SetShown" then return function(self, v) self._shown = v and true or false end end
		if k == "Text" or k == "TabSystem" then return nil end -- template fields, not methods
		if not k:match("^%u") then return nil end
		return function() end
end
frameStub = function()
	local f = {}
	return setmetatable(f, { __index = function(_, k)
		local fn = method(k)
		if type(fn) ~= "function" or not GUARDED[k] then return fn end
		return function(self, ...) guard(self, k) return fn(self, ...) end
	end })
end

GetTime = function() return clock end
local runes = 21
GetItemCount = function(id) if id == 17032 then return runes end return 0 end
time = os.time
date = os.date
CreateFont = function() return frameStub() end
UIParent = frameStub()
CreateFrame = function(_, name, parent, template)
	local f = frameStub()
	f._parent, f._name = parent, name
	if not handlers.frame then handlers.frame = f end
	if name then _G[name] = f end
	-- a secure frame and every frame that holds it are protected in combat
	if type(template) == "string" and template:find("Secure") then
		local p = f
		while p and p ~= UIParent do rawset(p, "_protected", true); p = rawget(p, "_parent") end
	end
	return f
end
local drivers = {}
RegisterStateDriver = function(f, kind, cond) drivers[#drivers + 1] = { f = f, kind = kind, cond = cond } end
UnregisterStateDriver = function(f, kind) drivers[#drivers + 1] = { f = f, kind = kind, cond = false } end
Minimap = frameStub()
local ctrlDown = false
IsControlKeyDown = function() return ctrlDown end
GameTooltip = frameStub()
UISpecialFrames = {}
tinsert = table.insert
unpack = unpack or table.unpack
InCombatLockdown = function() return false end
BackdropTemplateMixin = {}
StaticPopupDialogs = {}
UnitFactionGroup = function() return "Horde" end
C_Timer = { After = function(s, fn) timers[#timers + 1] = fn end, NewTicker = function(s, fn) handlers.tick = fn end }
ERR_ALREADY_IN_GROUP_S = "%s is already in a group."
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("  [chat] " .. m) end }
-- chat windows: the message filters the addon adds, the windows it makes (a scenario adds FCF_OpenNewWindow)
chatFilters, chatWindows = {}, { "General", "Combat Log" }
NUM_CHAT_WINDOWS = 10
ChatFrame_AddMessageEventFilter = function(event, fn) chatFilters[event] = fn end
FCF_Close = function(f) for i, w in pairs(chatWindows) do if _G["ChatFrame" .. i] == f then chatWindows[i] = nil end end end
FCF_ResetChatWindows = function()
	for i = 3, 10 do if chatWindows[i] then FCF_Close(_G["ChatFrame" .. i]) end end
end
hooksecurefunc = function(name, fn)
	local old = _G[name]
	_G[name] = function(...) local r = old(...); fn(...); return r end
end
SendChatMessage = function(msg, kind, _, target) sent[#sent + 1] = kind .. " " .. tostring(target) .. ": " .. msg end
IsInGroup = function() return true end
IsInRaid = function() return false end
GetNumGroupMembers = function() return 2 end
UnitExists = function(u) return u == "party1" end
UnitIsUnit = function() return false end
UnitName = function(u) if u == "party1" then return "Ali" end if u == "player" then return "Mage" end end
UnitIsGroupLeader = function() return true end
CheckInteractDistance = function() return true end
IsSpellKnown = function(id) return id == 11417 or id == 11418 or id == 11420 or id == 10140 or id == 28612 end
GetSpellInfo = function(id) return "Spell" .. id end
IsResting = function() return true end
NUM_BAG_SLOTS = 0
bagItems = nil -- a scenario can set the bag: slot -> item ID
C_Container = {
	GetContainerNumSlots = function(bag) return 8 end,
	GetContainerItemID = function(bag, slot) if bagItems then return bagItems[slot] end return slot <= 5 and 8079 or 22895 end,
	GetContainerItemInfo = function() return { stackCount = 20 } end,
}
GetItemInfo = function(id) return "Item" .. id end
GetMoney = function() return 0 end
GetRealZoneText = function() return "Undercity" end
SlashCmdList = {}

local ns = {}
assert(loadfile(dir .. "/Data.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Parser.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Core.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/UI.lua"))("PortalForever", ns)
local Core = ns.Core
handlers.frame._OnEvent(nil, "PLAYER_LOGIN")
local db = Core.db()
-- the Portal chat window has scenarios of its own; everywhere else our lines go to the main chat
db.chatTab = false
Core.openChatTab()
db.enabled = true

local function show(label)
	local okUI, err = pcall(ns.UI.applyAction)
	if not okUI then print("UI ERROR: " .. tostring(err)) end
	local bar = _G.PortalForeverBar
	if bar and bar.title then print("  bar title: " .. tostring(bar.title._text) .. " | status: " .. tostring(bar.status._text)) end
	local ok, a = pcall(Core.nextAction)
	print(label .. ": " .. (ok and (a.kind .. "  " .. tostring(a.text)) or ("ERROR " .. tostring(a))))
end

local P = ns.Parser
local mark
GetRaidTargetIndex = function() return mark end
show("isaretsiz grupta (isaret adimi bekleniyor)")
print("  macrotext: " .. tostring(_G.PortalForeverActionButton["@macrotext"]) .. "  type: " .. tostring(_G.PortalForeverActionButton["@type"]))
mark = 1 -- the /tm click worked
show("isaretli (isaret adimi yok)")
mark = nil
Core.markClicked() -- clicked but the icon did not come: not offered again in this group
show("tiklandi ama isaret yok (adim yok)")
show("bos")
Core.handleRequest("Ali", P.parse("wtb water pls", true, Core.knownDests()), "Fısıltı", true)
show("su isteyen grupta")
for _, e in ipairs(Core.queue) do print("  entry", e.short, e.state, "water", tostring(e.water), "remote", tostring(e.remote), "lockbox", tostring(e.lockbox)) end
Core.clear()
Core.handleRequest("Ali", P.parse("port to og pls", true, Core.knownDests()), "Fısıltı", true)
show("portal isteyen grupta")
handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
show("portal açıldı, tip yok")
db.tipFirst = true
Core.clear()
Core.handleRequest("Ali", P.parse("port to og pls", true, Core.knownDests()), "Fısıltı", true)
show("önce tip, portal isteyen grupta")
Core.clear()
db.tipFirst = false
Core.handleRequest("Ali", P.parse("inv", true, Core.knownDests()), "Fısıltı", true)
show("sadece inv")
-- a water customer who joins far from us: the map pin whisper, and the bar waits for them before the trade
Core.clear()
local here
C_Map = {
	GetBestMapForUnit = function() return 1458 end,
	GetMapInfo = function() return { name = "Undercity" } end,
	GetPlayerMapPosition = function() return { GetXY = function() return 0.6612, 0.4401 end } end,
	SetUserWaypoint = function(p) here = p end,
	GetUserWaypointHyperlink = function() return "|cffffff00|Hworldmap:" .. here.map .. ":" .. math.floor(here.x * 10000) .. ":" .. math.floor(here.y * 10000) .. "|h[Map Pin Location]|h|r" end,
	ClearUserWaypoint = function() here = nil end,
}
UiMapPoint = { CreateFromCoordinates = function(map, x, y) return { map = map, x = x, y = y } end }
CheckInteractDistance = function() return false end
Core.handleRequest("Ali", P.parse("water pls", true, Core.knownDests()), "Fısıltı", true)
show("su isteyen uzakta")
CheckInteractDistance = function() return true end
show("su isteyen yanimizda")
handlers.tick() -- the whisper queue
for _, f in ipairs(timers) do pcall(f) end
for _, s in ipairs(sent) do if s:find("here", 1, true) then print("  pin " .. s) end end
for _, s in ipairs(sent) do print("  sent " .. s) end

-- the mark rides along with the next click: a new group, no icon yet, a portal customer
clock = clock + 120 -- the earlier Orgrimmar portal is closed (one that stands is joined, not cast again)
IsInGroup = function() return false end
Core.onRoster()
IsInGroup = function() return true end
mark = nil
Core.clear()
Core.handleRequest("Ali", P.parse("port to og pls", true, Core.knownDests()), "Whisper", true)
db.tipFirst = false
show("isaretsiz, portal isteyen grupta (isaret portalla birlikte)")
print("  macrotext: " .. tostring(_G.PortalForeverActionButton["@macrotext"]):gsub("\n", " | ") .. "  type: " .. tostring(_G.PortalForeverActionButton["@type"]))
-- a key binding per city: the known portals, nothing for the city we stand in (Undercity here)
for _, code in ipairs(ns.DEST_ORDER) do
	local b = _G["PortalForeverPortal_" .. code]
	print("  key " .. code .. ": " .. (b and (tostring(b["@type"]) .. " " .. tostring(b["@spell"])) or "NO BUTTON") .. "  (" .. tostring(_G["BINDING_NAME_CLICK PortalForeverPortal_" .. code .. ":LeftButton"]) .. ")")
end
-- the action log and /pf log
handlers.frame._OnEvent(nil, "ADDON_ACTION_BLOCKED", "PortalForever", "UNKNOWN()")
print("  log lines: " .. #db.log)
SlashCmdList.PORTALFOREVER("log 6")
-- AFK: no new requests, no invites; back: taken again
Core.clear()
UnitIsAFK = function() return true end
handlers.frame._OnEvent(nil, "PLAYER_FLAGS_CHANGED", "player")
Core.handleRequest("Veli", P.parse("port to og pls", true, Core.knownDests()), "Whisper", true)
print("  afk queue: " .. #Core.queue)
show("afk, bos")
UnitIsAFK = function() return false end
handlers.frame._OnEvent(nil, "PLAYER_FLAGS_CHANGED", "player")
Core.handleRequest("Veli", P.parse("port to og pls", true, Core.knownDests()), "Whisper", true)
print("  back queue: " .. #Core.queue)
-- a served customer: the ticker only marks the removal, the next key press does it (UninviteUnit from a click)
local kicked
UninviteUnit = function(n) kicked = n end
InitiateTrade = function() end
UnitExists = function() return true end
Core.clear()
UnitIsAFK = function() return false end
db.tipFirst = false
CheckInteractDistance = function() return true end
Core.handleRequest("Ali", P.parse("port to og pls", true, Core.knownDests()), "Whisper", true)
Core.onRoster()
handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
clock = clock + 100
handlers.tick()
print("  kicked by the timer: " .. tostring(kicked))
show("cikarma zamani")
local btn = _G.PortalForeverActionButton
btn._PostClick(btn, "LeftButton", true)
print("  kicked with the tip trade click: " .. tostring(kicked))
clock = clock + 1
show("tip trade acildi, sonra")
btn._PostClick(btn, "LeftButton", true)
print("  kicked by the next click: " .. tostring(kicked))
-- Rune of Portals: a warning at 2 and 1, none taken at 0
for _, f in ipairs(timers) do pcall(f) end -- the login delay: the rune check is ready
Core.clear()
runes = 3; Core.checkRunes()
runes = 2; Core.checkRunes()
runes = 1; Core.checkRunes()
runes = 0; Core.checkRunes()
Core.handleRequest("Can", P.parse("port to og pls", true, Core.knownDests()), "Whisper", true)
print("  queue without runes: " .. #Core.queue)
Core.handleRequest("Can", P.parse("water and port to og pls", true, Core.knownDests()), "Whisper", true)
print("  water still taken: " .. #Core.queue .. " portal=" .. tostring(Core.queue[1] and Core.queue[1].portal))
Core.advertise()
runes = 21; Core.checkRunes()
-- a mage below level 40 knows no portal: 0 runes brings no warning and does not stop the advert
do
	local said = {}
	local addMessage = DEFAULT_CHAT_FRAME.AddMessage
	DEFAULT_CHAT_FRAME.AddMessage = function(self, m) said[#said + 1] = m; addMessage(self, m) end
	local knownBefore = IsSpellKnown
	IsSpellKnown = function(id) return id == 10140 or id == 28612 end -- conjure only
	runes = 0; Core.checkRunes()
	Core.advertise()
	local warned = false
	for _, m in ipairs(said) do if m:find("Rune of Portals") then warned = true end end
	print("  no portals known: rune warning=" .. tostring(warned) .. "  advert cities: " .. Core.destList())
	if warned then error("runes: no warning for a mage who knows no portal") end
	IsSpellKnown = knownBefore
	DEFAULT_CHAT_FRAME.AddMessage = addMessage
	runes = 21; Core.checkRunes()
end
-- the small bar: minimize leaves only the icon, a click on it brings the bar back, not in combat
local bar = _G.PortalForeverBar
ns.UI.setMini(true)
print("  mini: full shown=" .. tostring(bar.full._shown) .. " icon shown=" .. tostring(bar.mini._shown) .. " saved=" .. tostring(db.ui.barMini))
bar.mini._PostClick(bar.mini, "LeftButton", false)
print("  icon click: full shown=" .. tostring(bar.full._shown) .. " icon shown=" .. tostring(bar.mini._shown) .. " saved=" .. tostring(db.ui.barMini))
InCombatLockdown = function() return true end
ns.UI.setMini(true)
print("  in combat: full shown=" .. tostring(bar.full._shown) .. " saved=" .. tostring(db.ui.barMini))
InCombatLockdown = function() return false end
-- the Bar tab: buttons centred under the panel by default, left / right, rows of N, scale, lock, all from /pf bar too
do
	local function xs()
		local out = { bar.chatBtn._pt[4] }
		for _, b in ipairs(bar.rowButtons) do out[#out + 1] = b._pt[4] end
		out[#out + 1] = bar.adBtn._pt[4]
		return out
	end
	local n = #bar.rowButtons + 2 -- the spells, the horn and the Portal chat button
	local rowW = n * 48 - 8
	local first = xs()[1]
	print("  bar: " .. n .. " buttons, first x=" .. first .. " width=" .. tostring(bar._w) .. " panel x=" .. bar.panelX)
	if first ~= math.floor((430 - rowW) / 2 + 0.5) then error("bar: the buttons should be centred under the panel by default") end
	SlashCmdList.PORTALFOREVER("bar left")
	if xs()[1] ~= 3 or db.ui.barAlign ~= "left" then error("bar: /pf bar left should line the buttons up on the left") end
	SlashCmdList.PORTALFOREVER("bar right")
	local x = xs()
	print("  right: last x=" .. x[#x])
	if x[#x] + 40 ~= 430 - 3 then error("bar: right alignment should end the row at the right edge") end
	-- three in a row: more rows, a narrower bar is not below the panel width, the last row centred on its own
	db.ui.barAlign = "center"; db.ui.barPerRow = 3
	ns.UI.layoutBar()
	local rows = math.ceil(n / 3)
	print("  3 in a row: height=" .. tostring(bar._h) .. " rows=" .. rows)
	if bar._h ~= 100 + 8 + rows * 48 - 8 + 3 then error("bar: three in a row should make " .. rows .. " rows") end
	if bar.adBtn._pt[5] ~= -(108 + (rows - 1) * 48) then error("bar: the advert button should be on the last row") end
	if bar.chatBtn._pt[5] ~= -108 then error("bar: the Portal chat button should lead the first row") end
	-- in combat nothing moves and the setting stays
	InCombatLockdown = function() return true end
	SlashCmdList.PORTALFOREVER("bar left")
	InCombatLockdown = function() return false end
	if db.ui.barAlign ~= "center" then error("bar: an alignment change in combat should be refused") end
	db.ui.barPerRow = nil
	ns.UI.layoutBar()
	-- sizes: drawn at their own pixel sizes, no scaling
	SlashCmdList.PORTALFOREVER("bar small")
	print("  size small: panel=" .. tostring(bar.panel._w) .. "x" .. tostring(bar.panel._h) .. " button=" .. tostring(bar.adBtn._w)
		.. " saved " .. tostring(db.ui.barSize) .. " scale " .. tostring(bar._scale))
	if db.ui.barSize ~= "small" or bar.panel._w ~= 323 or bar.adBtn._w ~= 30 then error("bar: /pf bar small should make the small bar") end
	SlashCmdList.PORTALFOREVER("bar medium")
	if db.ui.barSize ~= "medium" or bar.panel._w ~= 374 or bar.action._w ~= 47 then error("bar: /pf bar medium should make the medium bar") end
	SlashCmdList.PORTALFOREVER("bar size huge")
	if db.ui.barSize ~= "medium" then error("bar: an unknown size should change nothing") end
	SlashCmdList.PORTALFOREVER("bar large")
	if db.ui.barSize ~= nil or bar.panel._w ~= 430 or bar.adBtn._w ~= 40 then error("bar: /pf bar large should clear the saved size") end
	if bar._scale ~= nil and bar._scale ~= 1 then error("bar: the bar should not be scaled") end
	-- lock: a drag does nothing
	SlashCmdList.PORTALFOREVER("bar lock")
	local moved = false
	bar.StartMoving = function() moved = true end
	bar.panel._OnDragStart(bar.panel); bar.panel._OnDragStop(bar.panel)
	print("  locked: moved=" .. tostring(moved))
	if moved or not db.ui.barLocked then error("bar: a locked bar should not move") end
	SlashCmdList.PORTALFOREVER("bar unlock")
	bar.panel._OnDragStart(bar.panel); bar.panel._OnDragStop(bar.panel)
	if not moved then error("bar: an unlocked bar should move") end
	bar.StartMoving = nil
	-- the Bar tab is built and its stepper changes the setting
	local main = _G.PortalForeverMain
	if not (main.pages[7]) then error("bar: the window should have a Bar tab") end
	SlashCmdList.PORTALFOREVER("bar reset")
	if db.ui.bar ~= nil then error("bar: reset should forget the saved position") end
end
-- WoW Forever in combat or an instance: chat comes as secret values, which the addon must not touch
do
	Core.clear()
	local before, printed = #sent, 0
	local realPrint = print
	local secrets = { ["how much? "] = true, ["Gizli"] = true }
	issecretvalue = function(v) return secrets[v] == true end
	local chat = DEFAULT_CHAT_FRAME and DEFAULT_CHAT_FRAME.AddMessage
	if chat then DEFAULT_CHAT_FRAME.AddMessage = function(self, s, ...) printed = printed + 1; return chat(self, s, ...) end end
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "how much? ", "Gizli")
	handlers.frame._OnEvent(nil, "CHAT_MSG_PARTY", "how much? ", "Gizli")
	handlers.frame._OnEvent(nil, "CHAT_MSG_SYSTEM", "how much? ")
	for _, f in ipairs(timers) do pcall(f) end
	if chat then DEFAULT_CHAT_FRAME.AddMessage = chat end
	issecretvalue = nil
	realPrint("  secret chat: queue " .. #Core.queue .. ", sent " .. (#sent - before) .. ", chat lines " .. printed)
	if #Core.queue ~= 0 or #sent ~= before or printed ~= 0 then
		error("secret chat: an event with a secret value should be skipped (no entry, no answer, no error line)")
	end
end

-- a whisper that only asks the price gets the price message, once a minute
Core.clear()
local before = #sent
handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "50s?", "Buhaj")
handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "how much?", "Buhaj")
for _, f in ipairs(timers) do pcall(f) end
print("  price answers: " .. (#sent - before) .. "  queue: " .. #Core.queue)
for i = before + 1, #sent do print("  sent: " .. sent[i]) end

-- {conj}: the water and food level from the highest ranks known, only what we sell
local conjCases = {
	{ { 10140, 28612 }, true, true, " + lvl 55 water & food" },
	{ { 10139, 28612 }, true, true, " + lvl 45 water & lvl 55 food" },
	{ { 10140, 28612 }, true, false, " + lvl 55 water" },
	{ { 6127 }, true, true, " + lvl 25 water" },
	{ { 10140, 28612 }, false, false, "" },
	{ {}, true, true, "" },
}
local knownBefore, sw, sf = IsSpellKnown, db.sellWater, db.sellFood
for _, c in ipairs(conjCases) do
	local set = {}
	for _, id in ipairs(c[1]) do set[id] = true end
	IsSpellKnown = function(id) return set[id] or false end
	db.sellWater, db.sellFood = c[2], c[3]
	local got = Core.fill("{conj}")
	print(string.format("  conj %-34s -> %q", table.concat(c[1], ","), got))
	if got ~= c[4] then error("conj: expected " .. c[4] .. ", got " .. got) end
end
IsSpellKnown, db.sellWater, db.sellFood = knownBefore, sw, sf
print("  ad: " .. Core.fill(db.msg.ad))
-- the blacklist: a portal customer who leaves without a tip, then whispers again; a tip in a trade clears it
Core.clear()
db.tipFirst, db.blacklistAsk = false, true
db.blacklist = {}
local popups = {}
StaticPopup_Show = function(which, a1, a2, data) popups[#popups + 1] = { which = which, name = a1, data = data } end
Core.handleRequest("Ali", P.parse("port to og pls", true, Core.knownDests()), "Whisper", true)
handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
local unitExists = UnitExists
UnitExists = function() return false end
Core.onRoster()
UnitExists = unitExists
print("  left without a tip, blacklisted: " .. tostring(Core.isBlacklisted("ali")) .. "  popups: " .. #popups
	.. (popups[1] and ("  (" .. popups[1].which .. " " .. tostring(popups[1].name) .. ")") or ""))
if Core.isBlacklisted("ali") or #popups ~= 1 then error("blacklist: expected a question, not a blacklisting") end
StaticPopupDialogs[popups[1].which].OnAccept(nil, popups[1].data) -- "Kara listeye al"
print("  after Blacklist: " .. tostring(Core.isBlacklisted("ali")))
if not Core.isBlacklisted("ali") then error("blacklist: the popup's yes should blacklist") end
-- they were not seen going through the portal (they left the group standing next to us): no whisper to them
for _, f in ipairs(timers) do pcall(f) end
do
	local told = 0
	for _, line in ipairs(sent) do
		if line:find("^WHISPER Ali") and line:find("no tip for", 1, true) then told = told + 1 end
	end
	print("  no-tip whisper to who was not seen going through: " .. told)
	if told ~= 0 then error("no tip: only who was seen going through the portal is told") end
end
local before2 = #sent
handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "inv pls sw", "Ali")
handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "inv", "Ali")
handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "50s?", "Ali")
for _, f in ipairs(timers) do pcall(f) end
print("  blacklist answers: " .. (#sent - before2) .. "  queue: " .. #Core.queue)
for i = before2 + 1, #sent do print("  sent: " .. sent[i]) end
if #sent - before2 ~= 1 or #Core.queue ~= 0 then error("blacklist: expected one answer and no queue entry") end
-- a customer who tipped leaves: not blacklisted
Core.clear()
Core.handleRequest("Veli", P.parse("water pls", true, Core.knownDests()), "Whisper", true)
Core.queue[1].tip = 5000
Core.queue[1].served = true
UnitExists = function() return false end
Core.onRoster()
UnitExists = unitExists
print("  tipped and left, blacklisted: " .. tostring(Core.isBlacklisted("veli")) .. "  popups: " .. #popups)
if Core.isBlacklisted("veli") or #popups ~= 1 then error("blacklist: a tipping customer was asked about") end
-- Ali comes back and tips in a trade: off the blacklist
local money = 0
GetMoney = function() return money end
local unitName = UnitName
UnitName = function(u) if u == "NPC" then return "Ali" end return unitName(u) end
handlers.frame._OnEvent(nil, "TRADE_SHOW")
money = 5000
handlers.frame._OnEvent(nil, "UI_INFO_MESSAGE", 0, "Trade complete.")
for _, f in ipairs(timers) do pcall(f) end
UnitName = unitName
print("  after the tip, blacklisted: " .. tostring(Core.isBlacklisted("ali")))
if Core.isBlacklisted("ali") then error("blacklist: a tip should clear it") end
-- a group member with no row (they invited us) takes water in a trade without a tip, then leaves: we are asked
Core.clear()
db.blacklist = {}
popups = {}
money = 0
UnitName = function(u) if u == "NPC" or u == "party1" then return "Demon" end return unitName(u) end
handlers.frame._OnEvent(nil, "TRADE_SHOW")
GetTradePlayerItemLink = function(i) if i == 1 then return "|Hitem:8079::|h[Crystal Water]|h" end end
GetTradePlayerItemInfo = function(i) return "Crystal Water", nil, 20 end
TradeFrame = { IsShown = function() return true end }
handlers.frame._OnEvent(nil, "TRADE_ACCEPT_UPDATE")
handlers.frame._OnEvent(nil, "UI_INFO_MESSAGE", 0, "Trade complete.")
for _, f in ipairs(timers) do pcall(f) end
print("  unlisted member got water, queue: " .. #Core.queue .. "  " .. tostring(Core.queue[1] and Core.queue[1].short))
UnitExists = function() return false end
Core.onRoster()
UnitExists = unitExists
UnitName = unitName
GetTradePlayerItemLink, TradeFrame = nil, nil
print("  left: popups " .. #popups .. (popups[1] and (" (" .. tostring(popups[1].name) .. ")") or ""))
for _, f in ipairs(timers) do pcall(f) end
for _, line in ipairs(sent) do
	if line:find("^WHISPER Demon") and line:find("no tip for", 1, true) then error("no tip: a member who asked for nothing is not whispered") end
end
if #popups ~= 1 then error("blacklist: an unlisted member who took water without a tip should be asked about") end
-- the blacklist in the window: the Sales tab's bottom block, newest first; Remove takes one off
db.blacklist = {}
Core.addBlacklist("demon skull", "Demon Skull")
db.blacklist["demon skull"].at = 100
Core.addBlacklist("buhaj", "Buhaj")
db.blacklist["buhaj"].at = 200
local shown, btn = ns.UI.showBlacklist()
print("  window blacklist: " .. table.concat(shown or {}, ", ") .. "  button: " .. tostring(btn))
if not shown or shown[1] ~= "Buhaj" or shown[2] ~= "Demon Skull" then error("blacklist view: expected Buhaj, Demon Skull") end
Core.unblacklist("buhaj")
shown = ns.UI.showBlacklist()
print("  after Remove: " .. table.concat(shown or {}, ", "))
if #shown ~= 1 then error("blacklist view: Remove did not take Buhaj off") end
-- Reagent Economy (Legacy talent): 0 runes, but the portal spell is castable, so portals go on; a death that
-- breaks the talent brings the "runes needed again" warning
do
	local said = {}
	local addMessage = DEFAULT_CHAT_FRAME.AddMessage
	DEFAULT_CHAT_FRAME.AddMessage = function(self, m) said[#said + 1] = m; addMessage(self, m) end
	Core.clear()
	runes = 0
	IsUsableSpell = function(id) return true, false end
	Core.checkRunes()
	print("  free portals: portalsOn=" .. tostring(Core.portalsOn()) .. " free=" .. tostring(Core.reagentFree()))
	if not Core.portalsOn() then error("reagent economy: portals should be on with 0 runes when the spell is usable") end
	Core.handleRequest("Can", P.parse("port to og pls", true, Core.knownDests()), "Whisper", true)
	print("  queue: " .. #Core.queue .. " portal=" .. tostring(Core.queue[1] and Core.queue[1].portal))
	if not (Core.queue[1] and Core.queue[1].portal) then error("reagent economy: a portal request should be taken") end
	local main = _G.PortalForeverMain
	main:Show(); main.pages[2]._shown = true; ns.UI.refresh()
	print("  window: " .. tostring(main.runes._text))
	if not tostring(main.runes._text):find("not needed") and not tostring(main.runes._text):find("gerekmiyor") then
		error("reagent economy: the window should say runes are not needed")
	end
	main.pages[2]._shown = false; main:Hide()
	-- the talent breaks (death): the spell needs a rune again
	local n = #said
	IsUsableSpell = function(id) return false, false end
	Core.checkRunes()
	local warned = false
	for i = n + 1, #said do if said[i]:find("again") or said[i]:find("tekrar") then warned = true end end
	print("  broken: portalsOn=" .. tostring(Core.portalsOn()) .. " warned=" .. tostring(warned))
	if Core.portalsOn() or not warned then error("reagent economy: losing it should stop portals and warn") end
	-- out of mana is still castable as far as reagents go
	IsUsableSpell = function(id) return false, true end
	if not Core.reagentFree() then error("reagent economy: noMana means the reagent is fine") end
	IsUsableSpell = nil
	DEFAULT_CHAT_FRAME.AddMessage = addMessage
	runes = 21; Core.checkRunes()
	Core.clear()
end
-- the minimap icon: shown, a click opens the window, Ctrl+left click hides it, /pf minimap brings it back
do
	local mb = _G.PortalForeverMinimapButton
	if not mb then error("minimap: no icon") end
	print("  minimap icon shown: " .. tostring(mb._shown))
	if not mb._shown then error("minimap: the icon should show by default") end
	local main = _G.PortalForeverMain
	main:Hide()
	mb._OnClick(mb, "LeftButton")
	print("  click: window shown=" .. tostring(main._shown))
	if not main._shown then error("minimap: a left click should open the window") end
	mb._OnClick(mb, "LeftButton")
	if main._shown then error("minimap: a second left click should close the window") end
	ctrlDown = true
	mb._OnClick(mb, "LeftButton")
	ctrlDown = false
	print("  ctrl+click: icon shown=" .. tostring(mb._shown) .. " saved hidden=" .. tostring(db.ui.minimapHidden))
	if mb._shown or not db.ui.minimapHidden or main._shown then error("minimap: Ctrl+left click should only hide the icon") end
	SlashCmdList.PORTALFOREVER("minimap")
	print("  /pf minimap: icon shown=" .. tostring(mb._shown))
	if not mb._shown or db.ui.minimapHidden then error("minimap: /pf minimap should bring the icon back") end
end
-- moving the bar: the game blocks StopMovingOrSizing on it in combat, so a drag that ends in combat waits for the end
-- of combat, and a drag that never started (begun in combat) stops nothing
do
	local bar = _G.PortalForeverBar
	local stops = {}
	bar.StartMoving = function() stops[#stops + 1] = "start" end
	bar.StopMovingOrSizing = function()
		if InCombatLockdown() then error("bar: StopMovingOrSizing called in combat (the game blocks it)") end
		stops[#stops + 1] = "stop"
	end
	local panelDrag = bar.mini
	InCombatLockdown = function() return true end
	panelDrag._OnDragStart(panelDrag); panelDrag._OnDragStop(panelDrag)
	print("  drag in combat: " .. table.concat(stops, ","))
	if #stops ~= 0 then error("bar: a drag in combat should do nothing") end
	InCombatLockdown = function() return false end
	panelDrag._OnDragStart(panelDrag)
	InCombatLockdown = function() return true end
	panelDrag._OnDragStop(panelDrag)
	print("  drag into combat: " .. table.concat(stops, ","))
	InCombatLockdown = function() return false end
	ns.UI.refresh() -- PLAYER_REGEN_ENABLED
	print("  after combat: " .. table.concat(stops, ","))
	if table.concat(stops, ",") ~= "start,stop" then error("bar: the drag should stop after combat") end
	bar.StartMoving, bar.StopMovingOrSizing = nil, nil
end
-- hidden in combat: the bar and the window sit in a holder that the game's state driver hides in combat
do
	local holder = _G.PortalForeverCombatHolder
	local last = drivers[#drivers]
	print("  combat driver: " .. tostring(last and last.kind) .. " " .. tostring(last and last.cond))
	if not (last and last.f == holder and last.kind == "visibility" and last.cond == "[combat] hide; show") then
		error("combat hide: the holder should get the visibility driver at login")
	end
	if _G.PortalForeverBar._parent ~= holder or _G.PortalForeverMain._parent ~= holder then
		error("combat hide: the bar and the window should sit in the holder")
	end
	local n = #drivers
	InCombatLockdown = function() return true end
	db.hideInCombat = false; ns.UI.refresh()
	if #drivers ~= n then error("combat hide: the driver cannot change in combat") end
	InCombatLockdown = function() return false end
	ns.UI.refresh()
	last = drivers[#drivers]
	print("  setting off: " .. tostring(last.cond) .. " holder shown=" .. tostring(holder._shown))
	if last.cond ~= false or not holder._shown then error("combat hide: turning it off should remove the driver") end
	db.hideInCombat = true; ns.UI.refresh()
	if drivers[#drivers].cond ~= "[combat] hide; show" then error("combat hide: turning it on again should set the driver") end
end
-- in combat nothing may move, size, show, hide or set attributes on a secure frame or a frame holding one (the
-- game blocks it: ADDON_ACTION_BLOCKED UNKNOWN()). Ticks and refreshes in combat with the bar shown, hidden by its
-- X, minimized, and with the main window open.
do
	local function round(label)
		for i = #combatCalls, 1, -1 do combatCalls[i] = nil end
		InCombatLockdown = function() return true end
		for _ = 1, 3 do handlers.tick(); ns.UI.refresh(); clock = clock + 1 end
		InCombatLockdown = function() return false end
		print("  combat (" .. label .. "): " .. #combatCalls .. " blocked calls")
		if #combatCalls > 0 then error("combat: blocked call while " .. label .. ": " .. combatCalls[1]) end
	end
	db.enabled = true
	round("bar shown")
	db.ui.barHidden = true; ns.UI.refresh()
	round("bar hidden by X")
	db.ui.barHidden = nil; ns.UI.setMini(true)
	round("bar minimized")
	ns.UI.setMini(false)
	local main = _G.PortalForeverMain
	main:Show(); for i = 1, 7 do main.pages[i]._shown = true end
	round("window open")
	for i = 1, 7 do main.pages[i]._shown = false end
	main:Hide()
end
-- chat lockdown: text and names come as secret values; an event carrying one is skipped, not read (reading one is
-- blocked by the game)
do
	local SECRET = setmetatable({}, { __index = function() error("secret value indexed") end })
	local before = issecretvalue
	issecretvalue = function(v) return v == SECRET end
	local errors = 0
	local add = DEFAULT_CHAT_FRAME.AddMessage
	DEFAULT_CHAT_FRAME.AddMessage = function(self, m) if tostring(m):find("Error") then errors = errors + 1 end return add(self, m) end
	handlers.frame._OnEvent(nil, "CHAT_MSG_SYSTEM", SECRET)
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", SECRET, SECRET)
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER_INFORM", "hi", SECRET)
	handlers.frame._OnEvent(nil, "CHAT_MSG_CHANNEL", SECRET, "Ali", "", "2. Trade - City", "", "", 0, 2, "Trade")
	DEFAULT_CHAT_FRAME.AddMessage = add
	issecretvalue = before
	print("  secret chat: errors=" .. errors)
	if errors > 0 then error("secret: an event with a secret value should be skipped") end
end
-- range checks: CheckInteractDistance on a group member is blocked in combat, so it is never called then
do
	local calls = 0
	local before = CheckInteractDistance
	CheckInteractDistance = function() calls = calls + 1 return true end
	InCombatLockdown = function() return true end
	local near = Core.isNear({ unit = "party1" })
	local trade = Core.inTradeRange({ unit = "party1" })
	for _ = 1, 3 do handlers.tick() end
	InCombatLockdown = function() return false end
	print("  range in combat: calls=" .. calls .. " trade=" .. tostring(trade))
	if calls ~= 0 then error("range: CheckInteractDistance called in combat") end
	if trade ~= true then error("range: unknown range should count as close for the trade") end
	Core.inTradeRange({ unit = "party1" })
	if calls ~= 1 then error("range: out of combat the range should be checked") end
	CheckInteractDistance = before
end
-- water and food by the customer's level: a level 45 player cannot use level 55 water, so they get level 45 water and
-- that rank is conjured for them
do
	local function eq(a, b) return table.concat(a, ",") == table.concat(b, ",") end
	if not eq(Core.usableItems(ns.WATER_ITEMS, 45), { 8078, 8077, 3772, 2136, 2288, 5350 }) then error("level: usable water for 45") end
	-- unknown level counts as the top one: only the best rank we make (level 55 here), no lower leftovers
	if not eq(Core.usableItems(ns.WATER_ITEMS, nil), { 8079 }) then error("level: unknown level should get our best water only") end
	if not eq(Core.usableItems(ns.FOOD_ITEMS, 4), { 5349 }) then error("level: usable food for 4") end
	if Core.usableItems(ns.WATER_ITEMS, 45) ~= Core.usableItems(ns.WATER_ITEMS, 46) then error("level: the list should be the same table") end
	if Core.levelRank(60) ~= 7 or Core.levelRank(54) ~= 6 or Core.levelRank(1) ~= 1 then error("level: levelRank") end

	local knownBefore, levelBefore = IsSpellKnown, UnitLevel
	IsSpellKnown = function(id) return id == 11417 or id == 10140 or id == 10139 or id == 6127 or id == 28612 end
	bagItems = { 8079, 8079, 8079 } -- only level 55 water
	Core.clear()
	Core.handleRequest("Ali", P.parse("wtb lvl 45 water pls", true, Core.knownDests()), "Whisper", true)
	Core.onRoster()
	local e = Core.queue[1]
	local a = Core.nextAction()
	print("  level 45: " .. tostring(e and e.level) .. " " .. tostring(e and e.state) .. " -> " .. a.kind .. " " .. tostring(a.spell) .. "  " .. tostring(a.text))
	if not (e and e.level == 45) then error("level: the level said should be kept") end
	if e.state == "grouped" and not (a.kind == "spell" and a.spell == "Spell10139") then error("level: rank 6 water should be conjured for level 45") end
	bagItems = { 8079, 8078, 8078 } -- two stacks they can drink
	a = Core.nextAction()
	print("  level 45 with water: " .. a.kind .. "  " .. tostring(a.text))
	if a.kind == "spell" and a.spell and a.spell:find("1013") then error("level: no more water needed for level 45") end

	-- the level from the game when they do not say it
	UnitLevel = function(u) if u == "party1" then return 30 end return 60 end
	Core.clear()
	Core.handleRequest("Ali", P.parse("water pls", true, Core.knownDests()), "Whisper", true)
	Core.onRoster()
	a = Core.nextAction()
	print("  level 30 (game): " .. a.kind .. " " .. tostring(a.spell) .. "  " .. tostring(a.text))
	if Core.queue[1].state == "grouped" and a.spell ~= "Spell6127" then error("level: rank 4 water should be conjured for level 30") end
	-- a mage who makes level 45 water: a public "lvl 55 water" is not taken; a whisper is, and the whispers say the
	-- level we give, not the one asked for
	IsSpellKnown = function(id) return id == 11417 or id == 10139 or id == 28612 end
	bagItems = {}
	UnitLevel = nil
	Core.clear()
	Core.handleRequest("Ali", P.parse("WTB MAGE WATER LVL 55", false, Core.knownDests()), "Yell", false)
	print("  public lvl 55 water, we make 45: queue " .. #Core.queue)
	if #Core.queue ~= 0 then error("level: a public request above our water level should not be taken") end
	Core.handleRequest("Ali", P.parse("water lvl 55 pls", true, Core.knownDests()), "Whisper", true)
	local svc = Core.queue[1] and Core.fill("{service}", Core.queue[1]) or "?"
	print("  whisper lvl 55 water, we make 45: " .. svc)
	if svc ~= "water (lvl 45, the highest I can make)" then error("level: the whisper should say the level we give") end
	Core.clear()
	Core.handleRequest("Ali", P.parse("water pls", true, Core.knownDests()), "Whisper", true)
	svc = Core.queue[1] and Core.fill("{service}", Core.queue[1]) or "?"
	print("  water, level unknown, we make 45: " .. svc)
	if svc ~= "water (lvl 45)" then error("level: an unknown level should still show the level we give") end
	IsSpellKnown, UnitLevel, bagItems = knownBefore, levelBefore, nil
	Core.clear()
end
-- the bar's X stops the service: the bar stays as its icon, and a click on the icon (or the minimap button) starts
-- the service again
do
	local bar = _G.PortalForeverBar
	db.ui.barHidden, db.ui.barMini = nil, nil
	Core.setEnabled(true)
	ns.UI.applyAction()
	bar.close._OnClick(bar.close, "LeftButton")
	print("  X: enabled=" .. tostring(db.enabled) .. " bar shown=" .. tostring(bar._shown) .. " icon=" .. tostring(bar.mini._shown) .. " full=" .. tostring(bar.full._shown))
	if db.enabled or not bar._shown or not bar.mini._shown or bar.full._shown then error("X: the service should stop and the bar stay as its icon") end
	-- service off: the icon conjures, left click water, Shift + left click food
	ns.UI.applyAction()
	local m = bar.mini
	print("  icon (service off): left=" .. tostring(m:GetAttribute("spell1")) .. " shift=" .. tostring(m:GetAttribute("shift-spell1")))
	if m:GetAttribute("type1") ~= "spell" or m:GetAttribute("spell1") ~= "Spell10140" then error("icon: left click should conjure water") end
	if m:GetAttribute("shift-spell1") ~= "Spell28612" then error("icon: Shift + left click should conjure food") end
	m._PostClick(m, "LeftButton", true)
	m._PostClick(m, "LeftButton", false)
	if db.enabled then error("icon: a left click conjures, it should not start the service") end
	m._PostClick(m, "RightButton", true)
	if db.enabled then error("icon: the right button's down edge should do nothing") end
	m._PostClick(m, "RightButton", false)
	ns.UI.applyAction()
	print("  icon right click: enabled=" .. tostring(db.enabled) .. " full=" .. tostring(bar.full._shown) .. " left=" .. tostring(m:GetAttribute("spell1")))
	if not db.enabled or not bar.full._shown then error("icon: a right click should start the service and open the bar") end
	if m:GetAttribute("type1") ~= nil then error("icon: with the service on the icon should cast nothing") end
	bar.close._OnClick(bar.close, "LeftButton")
	_G.PortalForeverMinimapButton._OnClick(_G.PortalForeverMinimapButton, "LeftButton")
	print("  minimap click: enabled=" .. tostring(db.enabled) .. " full=" .. tostring(bar.full._shown))
	if not db.enabled or not bar.full._shown then error("minimap: a left click should start the service") end
	db.ui.barHidden = true; ns.UI.applyAction()
	if bar._shown then error("settings: the bar switched off should not show") end
	db.ui.barHidden = nil; ns.UI.applyAction()
end
-- a level 55 player asks for water without a level; a mage who makes level 35 water says so once they join
do
	local knownBefore, levelBefore = IsSpellKnown, UnitLevel
	IsSpellKnown = function(id) return id == 11417 or id == 10138 end
	UnitLevel = function(u) if u == "party1" then return 55 end return 40 end
	bagItems = {}
	Core.clear()
	db.autoWhisper = true
	Core.handleRequest("Ali", P.parse("water pls", true, Core.knownDests()), "Whisper", true)
	Core.onRoster()
	local e = Core.queue[1]
	local offer = e and Core.lowOffer(e)
	print("  level 55 joins, we make 35: offer=" .. tostring(offer) .. " told=" .. tostring(e and e.lowTold) .. " state=" .. tostring(e and e.state))
	if offer ~= "lvl 35 water" then error("lowLevel: the offer should be lvl 35 water") end
	if e.state == "grouped" and not e.lowTold then error("lowLevel: a player above our level should be told on joining") end
	UnitLevel = function() return 30 end
	if Core.lowOffer(e) ~= nil then error("lowLevel: nothing to say when our water fits their level") end
	IsSpellKnown, UnitLevel, bagItems = knownBefore, levelBefore, nil
	Core.clear()
end
-- our own portal: with the service on the first click on it is held back (a camera turn), the second goes through;
-- with the service off nothing is held back
do
	local looks = 0
	local tipBefore = _G.GameTooltipTextLeft1
	MouselookStart = function() looks = looks + 1 end
	MouselookStop = function() end
	WorldFrame = WorldFrame or frameStub()
	GetMouseFoci = function() return { WorldFrame } end
	_G.GameTooltipTextLeft1 = { GetText = function() return "Portal to Undercity" end }
	GameTooltip:Show()
	db.enabled = true
	clock = clock + 120 -- the portals opened by earlier scenarios are gone
	local before = Core.guardPortalClick("RightButton")
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11418)
	local first = Core.guardPortalClick("RightButton")
	Core.portalMouseUp()
	local second = Core.guardPortalClick("RightButton")
	local third = Core.guardPortalClick("RightButton")
	db.enabled = false
	Core.portalMouseUp()
	local off = Core.guardPortalClick("RightButton")
	print("  own portal: before=" .. tostring(before) .. " first=" .. tostring(first) .. " second=" .. tostring(second)
		.. " third=" .. tostring(third) .. " service off=" .. tostring(off) .. " looks=" .. looks)
	if before or not first or second or not third or off then error("portal guard: wrong hold-back pattern") end
	GetMouseFoci = function() return { UIParent } end
	db.enabled = true
	Core.portalMouseUp()
	if Core.guardPortalClick("RightButton") then error("portal guard: a click on a window should not be held back") end
	GameTooltip:Hide()
	_G.GameTooltipTextLeft1, GetMouseFoci, MouselookStart, MouselookStop = tipBefore, nil, nil, nil
end
-- the horn: left click sends the advert to the channel of the settings, right click yells it (its own 30 s pause)
do
	clock = clock + 60
	db.enabled = true
	local n = #sent
	Core.advertise(false, "yell")
	local yelled = sent[#sent] or ""
	Core.advertise(false, "yell") -- within 30 s: not sent again
	local afterSecond = #sent
	print("  yell advert: " .. yelled:sub(1, 40) .. "  sent " .. (afterSecond - n))
	if not yelled:find("^YELL") then error("advert: a right click should yell the advert") end
	if afterSecond - n ~= 1 then error("advert: the yell should wait 30 s before the next one") end
end
-- a customer already in the group asks for water in group chat: the answer goes to group chat
do
	clock = clock + 60
	Core.clear()
	db.enabled, db.autoWhisper = true, true
	Core.handleRequest("Ali", P.parse("inv", true, Core.knownDests()), "Whisper", true)
	Core.onRoster()
	local e = Core.queue[1]
	local n = #sent
	handlers.frame._OnEvent(nil, "CHAT_MSG_PARTY", "buy water", "Ali")
	handlers.tick()
	for _ = 1, 5 do local t = timers; timers = {}; for _, f in ipairs(t) do pcall(f) end end
	local said
	for i = n + 1, #sent do if sent[i]:find("^PARTY") and sent[i]:find("Got it", 1, true) then said = sent[i] end end
	print("  group 'buy water': state=" .. tostring(e and e.state) .. " water=" .. tostring(e and e.water) .. "  " .. tostring(said))
	if e and e.state == "grouped" then
		if not e.water then error("group chat: buy water should add water") end
		if not said then error("group chat: the answer should go to group chat") end
	end
	Core.clear()
end

-- the Portal chat window: a window of the addon's own, open while the service is on. Customers' whispers and group
-- chat are written into it and hidden in the game's chat windows; other whispers stay in General
do
	clock = clock + 60
	Core.clear()
	-- a "Portal" tab made by a version before 0.5.8 is still among the game's chat windows: closed, once
	chatWindows[3] = "Portal"
	ChatFrame3 = {}
	GetChatWindowInfo = function(i) local n = chatWindows[i]; if n then return n, 14, 1, 1, 1, 1, true, false, true end end
	db.enabled, db.chatTab, db.chatKeep, db.chatMoved = true, true, false, nil
	Core.openChatTab(true)
	if chatWindows[3] then error("chat window: the old Portal tab should be closed") end
	local win, lines = _G.PortalForeverChat, ns.chatFrame
	if not (win and lines and win._shown) then error("chat window: it should be open while the service is on") end
	local got = {}
	local addBefore = lines.AddMessage
	lines.AddMessage = function(self, m, ...) got[#got + 1] = m; return addBefore(self, m, ...) end
	chatWindows[3] = "Portal" -- a tab by that name later on is the player's own: left alone
	Core.openChatTab(true)
	if not chatWindows[3] then error("chat window: the old tab is closed only once") end
	chatWindows[3], ChatFrame3 = nil, nil

	local general = DEFAULT_CHAT_FRAME
	local line = 500
	-- where a line shows: in the game's chat (the filter lets it through) and/or in the Portal window (written in)
	local function route(event, msg, author)
		line = line + 1
		local before = #got
		local hidden = chatFilters[event](general, event, msg, author, nil, nil, nil, nil, nil, nil, nil, nil, line)
		handlers.frame._OnEvent(nil, event, msg, author, "", "", "", "", 0, 0, "", 0, line)
		local written = false
		for i = before + 1, #got do if got[i]:find(msg, 1, true) then written = true end end
		return (hidden and "" or "general") .. (written and "portal" or "")
	end
	Core.handleRequest("Ali", P.parse("wtb water", true, Core.knownDests()), "Whisper", true)
	local r = {
		customer = route("CHAT_MSG_WHISPER", "thx", "Ali"),
		answer = route("CHAT_MSG_WHISPER_INFORM", "Got it", "Ali"),
		stranger = route("CHAT_MSG_WHISPER", "hey whats up", "Veli"),
		asking = route("CHAT_MSG_WHISPER", "wtb water", "Can"),
		party = route("CHAT_MSG_PARTY", "ty all", "Ali"),
	}
	local partyLine = got[#got] or ""
	db.chatKeep = true
	r.keep = route("CHAT_MSG_WHISPER", "thx", "Ali")
	db.chatKeep = false
	Core.clear()
	r.after = route("CHAT_MSG_WHISPER", "thanks again", "Ali") -- served a moment ago
	local before = issecretvalue
	issecretvalue = function(v) return v == "SECRET" end
	r.secret = route("CHAT_MSG_WHISPER", "SECRET", "Ali")
	issecretvalue = before
	local printed = #got
	ns.Print("test")
	local want = { customer = "portal", answer = "portal", stranger = "general", asking = "portal", party = "portal",
		keep = "generalportal", after = "portal", secret = "general" }
	local out = {}
	for k, v in pairs(want) do
		out[#out + 1] = k .. "=" .. r[k]
		if r[k] ~= v then error("chat window: " .. k .. " should show in " .. v .. ", shows in " .. r[k]) end
	end
	table.sort(out)
	print("  chat window: " .. table.concat(out, " "))
	print("  chat window, a group line: " .. partyLine)
	if #got ~= printed + 1 then error("chat window: our lines should go to the window") end
	if not (partyLine:find("Party", 1, true) and partyLine:find("|Hplayer:Ali", 1, true)) then error("chat window: a group line should read as the game writes it") end
	-- the copy box: the window's lines as plain text, no colours or links
	ns.UI.copyChat()
	local copied = ns.UI.copyText()
	print("  chat window, copy: " .. #copied .. " chars, last line: " .. (copied:match("([^\n]*)$") or ""))
	if copied == "" or copied:find("|H", 1, true) or copied:find("|c", 1, true) or not copied:find("Ali", 1, true) then
		error("chat window: the copy box should hold the lines as plain text")
	end
	-- clearing the chat empties what the copy box holds too
	ns.UI.clearChat()
	if ns.UI.copyText() ~= "" then error("chat window: clearing the chat should empty the copy box") end
	-- a whisper tab the game opens for a customer (New whispers: new tab) is closed on the next frame
	Core.handleRequest("Ali", P.parse("wtb water", true, Core.knownDests()), "Whisper", true)
	local temp = { isTemporary = true, chatTarget = "Ali" }
	local closed
	local fcfClose = FCF_Close
	FCF_Close = function(f) if f == temp then closed = true end return fcfClose(f) end
	if chatFilters.CHAT_MSG_WHISPER(temp, "CHAT_MSG_WHISPER", "one more", "Ali", nil, nil, nil, nil, nil, nil, nil, nil, 904) ~= true then
		error("chat window: a customer's whisper should be hidden in their whisper tab")
	end
	for _ = 1, 2 do local tm = timers; timers = {}; for _, fn in ipairs(tm) do pcall(fn) end end
	FCF_Close = fcfClose
	if not closed then error("chat window: the customer's whisper tab should be closed") end
	-- also with "Also keep in General": no tab per customer in the game's chat while the Portal window is open
	local keepBefore, temp2, closed2 = db.chatKeep, { isTemporary = true, chatTarget = "Ali" }, false
	db.chatKeep = true
	FCF_Close = function(f) if f == temp2 then closed2 = true end return fcfClose(f) end
	chatFilters.CHAT_MSG_WHISPER(temp2, "CHAT_MSG_WHISPER", "and food", "Ali", nil, nil, nil, nil, nil, nil, nil, nil, 905)
	for _ = 1, 2 do local tm = timers; timers = {}; for _, fn in ipairs(tm) do pcall(fn) end end
	FCF_Close, db.chatKeep = fcfClose, keepBefore
	print("  chat window, keep in General: customer tab closed=" .. tostring(closed2))
	if not closed2 then error("chat window: with keep in General the customer's whisper tab should still be closed") end

	-- the service goes off: the window closes with it and nothing is hidden or moved; back on, it opens again
	Core.setEnabled(false)
	local offShown, offFrame = win._shown, ns.chatFrame
	local offRoute = route("CHAT_MSG_WHISPER", "still there?", "Ali")
	Core.setEnabled(true)
	print("  chat window, service off: shown=" .. tostring(offShown) .. " line=" .. offRoute .. " | on again: shown=" .. tostring(win._shown))
	if offShown or offFrame then error("chat window: it should close when the service goes off") end
	if offRoute ~= "general" then error("chat window: while it is closed the game's chat keeps every line") end
	if not (win._shown and ns.chatFrame == lines) then error("chat window: it should open again with the service") end
	-- the setting off: closed, and nothing is hidden
	Core.setChatTab(false)
	if win._shown or ns.chatFrame then error("chat window: switched off, it should be closed") end
	if route("CHAT_MSG_WHISPER", "thx", "Ali") ~= "general" then error("chat window: switched off, the filter should hide nothing") end
	GetChatWindowInfo = nil
	Core.clear()
end

-- No Portal tab in the game's chat any more (0.5.9): it kept the game's whisper tabs from opening. A tab of 0.5.8
-- (chatDock on) is closed once per character and the Portal chat is the window; asking for a tab makes none
do
	clock = clock + 60
	Core.clear()
	local opened, closed = 0, 0
	GetChatWindowInfo = function(i) local n = chatWindows[i]; if n then return n, 14, 1, 1, 1, 1, true, false, true end end
	FCF_OpenNewWindow = function(name) opened = opened + 1; chatWindows[3] = name; return ChatFrame3 end
	chatWindows[3] = "Portal"
	ChatFrame3 = { messageTypeList = {}, AddMessage = function() end, RemoveAllMessageGroups = function() end, RemoveAllChannels = function() end }
	db.enabled, db.chatTab, db.chatKeep, db.chatDock, db.chatUndocked = true, true, false, true, nil
	db.chatMoved = { [Core.charKey and Core.charKey() or "x"] = true }
	Core.openChatTab(true)
	local win, lines = _G.PortalForeverChat, ns.chatFrame
	print("  no chat tab: old tab closed=" .. tostring(chatWindows[3] == nil) .. " docked=" .. tostring(db.chatDock)
		.. " window shown=" .. tostring(win and win._shown))
	if chatWindows[3] then error("no chat tab: the Portal tab of 0.5.8 should be closed") end
	if db.chatDock or not (win and win._shown) or ns.chatFrame ~= lines then error("no chat tab: the Portal chat should be the window") end
	Core.setChatDock(true)
	if opened ~= 0 or db.chatDock then error("no chat tab: no tab is made any more") end
	chatWindows[3] = "Portal" -- the player's own tab by that name later on: left alone
	Core.openChatTab(true)
	if not chatWindows[3] then error("no chat tab: the old tab is closed only once") end
	chatWindows[3], ChatFrame3 = nil, nil
	GetChatWindowInfo, FCF_OpenNewWindow = nil, nil
	Core.setChatTab(false)
	Core.clear()
end

-- "You are already trading" with no trade window: the hung trade is cancelled and the log says so
do
	local cancelled = 0
	CancelTrade = function() cancelled = cancelled + 1 end
	clock = clock + 10
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 51, "You are already trading.")
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 51, "You are already trading.") -- right after: not again
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 52, "That player is already trading.")
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 53, "Out of range.")
	local logged = 0
	for _, l in ipairs(db.log) do if l:find("trade", 1, true) or l:find("Trade", 1, true) then logged = logged + 1 end end
	print("  hung trade: cancelled=" .. cancelled .. " log lines=" .. logged)
	if cancelled ~= 1 then error("hung trade: should be cancelled once") end
	CancelTrade = nil
end

-- they invited us to their group: our invite fails with "already in a group" (the request stays), and a group member
-- with no row who takes our portal gets the tip trade
do
	clock = clock + 200
	Core.clear()
	db.enabled = true
	local fmt = ERR_ALREADY_IN_GROUP_S
	Core.handleRequest("Veli", P.parse("wtb port to uc", false, Core.knownDests()), "Trade", false)
	local kept = Core.findByName("Veli") ~= nil
	if fmt then handlers.frame._OnEvent(nil, "CHAT_MSG_SYSTEM", fmt:format("Veli")) end
	kept = Core.findByName("Veli") ~= nil
	Core.clear()
	-- a member with no row; our portal to Undercity
	local units = UnitName
	UnitName = function(u) if u == "party1" then return "Ali" end if u == "player" then return "Mage" end end
	Core.addPortalMembers("UC")
	local e = Core.findByName("Ali")
	UnitName = units
	print("  their group: request kept=" .. tostring(kept) .. " member row=" .. tostring(e and e.state) .. " ported=" .. tostring(e and e.ported))
	if fmt and not kept then error("their group: 'already in a group' should keep the request") end
	if not (e and e.ported and e.dest == "UC") then error("their group: a member with no row should get one when our portal opens") end
	Core.clear()
end

-- in someone else's group (not the leader): a request waits, and is invited once their group ends
do
	clock = clock + 300
	Core.clear()
	db.enabled, db.autoInvite = true, true
	local leader, inParty, units = UnitIsGroupLeader, IsInGroup, UnitName
	local invited = {}
	local inv = InviteUnit
	InviteUnit = function(n) invited[#invited + 1] = n end
	if C_PartyInfo then C_PartyInfo.InviteUnit = nil end
	UnitIsGroupLeader = function() return false end
	IsInGroup = function() return true end
	UnitName = function(u) if u == "party1" then return "Lider" end if u == "player" then return "Mage" end end
	Core.handleRequest("Mohd", P.parse("wtb port to uc", false, Core.knownDests()), "Yell", false)
	local e = Core.findByName("Mohd")
	local held = e and e.state
	-- their group ends
	IsInGroup = function() return false end
	UnitName = function(u) if u == "player" then return "Mage" end end
	handlers.frame._OnEvent(nil, "GROUP_ROSTER_UPDATE")
	UnitIsGroupLeader, IsInGroup, UnitName, InviteUnit = leader, inParty, units, inv
	print("  not leader: held=" .. tostring(held) .. " invites after the group=" .. #invited .. " state=" .. tostring(e and e.state))
	if held ~= "waiting" then error("not leader: the request should wait") end
	if #invited ~= 1 or invited[1] ~= "Mohd" then error("not leader: the request should be invited once the group ends") end
	Core.clear()
end

-- a warrior or rogue asking for water and food gets food only; a mana class gets both
do
	clock = clock + 400
	Core.clear()
	db.enabled = true
	local names, classes = UnitName, UnitClass
	UnitName = function(u) if u == "party1" then return "Kaan" end if u == "player" then return "Mage" end end
	UnitClass = function(u) if u == "party1" then return "Warrior", "WARRIOR" end return "Mage", "MAGE" end
	Core.handleRequest("Kaan", P.parse("wtb water and food", false, Core.knownDests()), "Trade", false)
	local w = Core.findByName("Kaan")
	local warrior = w and { water = w.water, food = w.food }
	Core.clear()
	UnitName = function(u) if u == "party1" then return "Ece" end if u == "player" then return "Mage" end end
	UnitClass = function(u) if u == "party1" then return "Priest", "PRIEST" end return "Mage", "MAGE" end
	Core.handleRequest("Ece", P.parse("wtb water and food", false, Core.knownDests()), "Trade", false)
	local m = Core.findByName("Ece")
	local priest = m and { water = m.water, food = m.food }
	UnitName, UnitClass = names, classes
	print("  no mana: warrior water=" .. tostring(warrior and warrior.water) .. " food=" .. tostring(warrior and warrior.food)
		.. ", priest water=" .. tostring(priest and priest.water) .. " food=" .. tostring(priest and priest.food))
	if not (warrior and warrior.water == false and warrior.food) then error("no mana: a warrior should get food only") end
	if not (priest and priest.water and priest.food) then error("no mana: a priest should get water and food") end
	Core.clear()
end

-- no lower rank than we conjure for their level: a level 60 player gets only level 55 water, not level 45 leftovers
do
	local known = IsSpellKnown
	local function ids(list) local t = {} for _, id in ipairs(list) do t[#t + 1] = tostring(id) end return table.concat(t, ",") end
	-- we make level 55 water (rank 7) and level 25 water (rank 4)
	IsSpellKnown = function(id) return id == 10140 or id == 6127 or known(id) end
	local top = ids(Core.usableItems(ns.WATER_ITEMS, 60))
	local mid = ids(Core.usableItems(ns.WATER_ITEMS, 30))
	-- we make only level 45 water (rank 6): the level 60 player may get 45 or (bought) 55
	IsSpellKnown = function(id) return id == 10139 end
	local only45 = ids(Core.usableItems(ns.WATER_ITEMS, 60))
	IsSpellKnown = known
	print("  no low water: lvl60=" .. top .. " lvl30=" .. mid .. " lvl60 (we make 45)=" .. only45)
	if top ~= "8079" then error("no low water: a level 60 player should get level 55 water only") end
	if mid ~= "3772" then error("no low water: a level 30 player should get level 25 water when we make it") end
	if only45 ~= "8079,8078" then error("no low water: with level 45 our best, a level 60 player may get 55 or 45 water") end
end

-- Trade chat is shared by the capitals: a customer heard there may be in another city. The invite whisper says where
-- we are, and the one-key button offers no portal (a rune for nothing) until the game shows them here.
do
	clock = clock + 300
	Core.clear()
	local names, exists, dist, maps, info, seen = UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, C_Map.GetMapInfo, UnitIsVisible
	local tipFirst, markBefore = db.tipFirst, mark
	db.enabled, db.tipFirst, mark = true, false, 1
	UnitName = function(u) if u == "party1" then return "Uzak" end if u == "player" then return "Mage" end end
	UnitExists = function(u) return u == "party1" end
	local theirMap = 1454 -- they are in Orgrimmar, we stand in Undercity
	C_Map.GetBestMapForUnit = function(u) return u == "player" and 1458 or theirMap end
	C_Map.GetMapInfo = function(id) return { name = id == 1454 and "Orgrimmar" or "Undercity" } end
	CheckInteractDistance = function() return false end
	UnitIsVisible = function() return false end
	Core.handleRequest("Uzak", P.parse("wtb port to tb", false, Core.knownDests(), Core.currentCity()), "Trade", false)
	Core.onRoster()
	local e = Core.findByName("Uzak")
	if not (e and e.state == "grouped" and e.dest == "TB") then error("away: the Trade request should be taken and grouped") end
	local invite = Core.fill(db.msg.invite, e)
	local far, away = Core.nextAction(), Core.isAway(e)
	-- in sight although the map differs (a city of several maps): here
	UnitIsVisible = function() return true end
	local inSight = Core.nextAction()
	-- the game tells nothing (no map for them): not held back
	UnitIsVisible = function() return false end
	theirMap = nil
	local unknown = Core.nextAction()
	-- they came to our city
	theirMap = 1458
	local here = Core.nextAction()
	print("  away: invite=" .. invite)
	print("  away: far=" .. far.kind .. " '" .. tostring(far.text) .. "' in sight=" .. inSight.kind .. " unknown=" .. unknown.kind
		.. " here=" .. here.kind .. " '" .. tostring(here.text) .. "'")
	if not invite:find("I'm in Undercity", 1, true) then error("away: the invite whisper should say the city we are in") end
	-- (something else may come first, like conjuring for stock; never their portal)
	if not away or tostring(far.text):find("Portal:", 1, true) then error("away: no portal for a customer in another city") end
	if far.kind == "idle" and not tostring(far.text):find("Orgrimmar", 1, true) then error("away: the bar should say where they are") end
	if inSight.kind ~= "spell" then error("away: a customer in sight is here, whatever the map") end
	if unknown.kind ~= "spell" then error("away: with no map for them the portal should not be held back") end
	if here.kind ~= "spell" or not tostring(here.text):find("Thunder Bluff", 1, true) then error("away: the portal should be offered once they are here") end
	-- still in another city after two minutes: removed with the next key press; coming back takes that back
	theirMap = 1454
	handlers.tick(); clock = clock + 60; handlers.tick()
	local early = #Core.kickDueList()
	clock = clock + 61; handlers.tick()
	local due = Core.kickDueList()
	local action = Core.nextAction()
	theirMap = 1458
	handlers.tick()
	local back = #Core.kickDueList()
	print("  away 2 min: due early=" .. early .. " after=" .. #due .. " button=" .. tostring(action and action.text) .. " back here=" .. back)
	if early ~= 0 then error("away: not removed before two minutes") end
	if #due ~= 1 or due[1] ~= e then error("away: removed with the next key press after two minutes in another city") end
	if back ~= 0 or e.awayOut then error("away: coming to our city takes the removal back") end
	UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, C_Map.GetMapInfo, UnitIsVisible = names, exists, dist, maps, info, seen
	db.tipFirst, mark = tipFirst, markBefore
	Core.clear()
end

-- "inv" alone is what the advert asks for: such a customer named no city, and still takes the portal we open. They
-- get the trade for the tip, and leaving without one is reported; the no-tip whisper goes only once the game showed
-- them on another map. A player already in a group hears why no invite came, and a customer who comes close is said
-- on screen (the game opens a trade only from a key press).
do
	clock = clock + 300
	Core.clear()
	for _, f in ipairs(timers) do pcall(f) end
	local names, exists, dist, maps, seen = UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, UnitIsVisible
	local tipFirst, markBefore, kick, ask, notice, frame = db.tipFirst, mark, db.autoKick, db.blacklistAsk, RaidNotice_AddMessage, RaidWarningFrame
	db.enabled, db.tipFirst, mark, db.autoKick, db.blacklistAsk, db.screenAlert = true, false, 1, false, true, true
	db.blacklist = {}
	local alerts = {}
	RaidWarningFrame = {}
	RaidNotice_AddMessage = function(_, msg) alerts[#alerts + 1] = msg end
	local popups = 0
	local popup = StaticPopup_Show
	StaticPopup_Show = function() popups = popups + 1 end
	local HERE, THERE = 1458, 1454
	local party = { party1 = "Sessiz", party2 = "Giden" }
	local map = { party1 = HERE, party2 = HERE }
	UnitName = function(u) if u == "player" then return "Mage" end return party[u] end
	UnitExists = function(u) return party[u] ~= nil end
	C_Map.GetBestMapForUnit = function(u) if u == "player" then return HERE end return map[u] end
	CheckInteractDistance = function(u) return map[u] == HERE end
	UnitIsVisible = function(u) return map[u] == HERE end
	local function whispers(name, part)
		for _, f in ipairs(timers) do pcall(f) end
		local n = 0
		for _, line in ipairs(sent) do
			if line:find("^WHISPER " .. name) and line:find(part, 1, true) then n = n + 1 end
		end
		return n
	end
	for _, name in ipairs({ "Sessiz", "Giden" }) do
		handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "inv", name)
	end
	Core.onRoster()
	local a, b = Core.findByName("Sessiz"), Core.findByName("Giden")
	if not (a and b and a.state == "grouped" and not a.dest and not a.portal) then error("inv: both should be in the group with no city") end
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417) -- Portal: Orgrimmar
	handlers.tick()
	local step = Core.nextAction()
	print("  inv only, portal cast: ported=" .. tostring(a.ported) .. " dest=" .. tostring(a.dest) .. " assumed=" .. tostring(a.assumed)
		.. " | key: " .. tostring(step.kind) .. " " .. tostring(step.text) .. " | alert: " .. tostring(alerts[#alerts]))
	if not (a.ported and a.dest == "OG" and a.assumed and b.ported) then error("inv: who named no city takes the portal we open") end
	if step.kind ~= "trade" then error("inv: the key should offer the trade for the tip") end
	if not (alerts[#alerts] or ""):find("press the key to trade", 1, true) then error("near: a customer in reach should be said on screen") end
	local alertsNow = #alerts
	Core.nextAction()
	if #alerts ~= alertsNow then error("near: said once per customer") end
	map.party2 = THERE -- Giden went through the portal
	handlers.tick()
	local logFrom = #db.log
	party.party1, party.party2 = nil, nil -- both left the group without a tip
	Core.onRoster()
	local quiet, told = whispers("Sessiz", "no tip for"), whispers("Giden", "no tip for a portal to Orgrimmar this time")
	local noted = false
	for i = logFrom + 1, #db.log do if db.log[i]:find("Sessiz", 1, true) and db.log[i]:find("no whisper", 1, true) then noted = true end end
	print("  left without a tip: popups=" .. popups .. " whisper to the one seen through=" .. told .. " to the other=" .. quiet .. " logged=" .. tostring(noted))
	if popups ~= 2 then error("inv: both leavers should be reported to us") end
	if told ~= 1 then error("no tip: the customer seen going through gets the whisper") end
	if quiet ~= 0 or not noted then error("no tip: who was not seen going through gets no whisper") end
	-- "inv" from another capital (Trade chat is shared): in the group, but not here for the portal we open
	party.party1, map.party1 = "Uzak", THERE
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "inv", "Uzak")
	Core.onRoster()
	local far = Core.findByName("Uzak")
	clock = clock + 120 -- the first portal is closed
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
	handlers.tick()
	print("  inv from another city, portal cast here: ported=" .. tostring(far and far.ported) .. " gone=" .. tostring(far and far.gone))
	if not far or far.ported or far.gone then error("inv: who is in another city does not take the portal we open here") end
	party.party1 = nil
	Core.onRoster()
	if whispers("Uzak", "no tip for") ~= 0 then error("no tip: who never came is not told") end
	clock = clock + 120
	-- water given in a trade, no tip, then they leave: told what they got
	party.party1, map.party1 = "Susuz", HERE
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "wtb water", "Susuz")
	Core.onRoster()
	local w = Core.findByName("Susuz")
	if not (w and w.state == "grouped") then error("water: the customer should be in the group") end
	w.water, w.served, w.gotWater = false, true, true -- as a finished trade leaves the row
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
	print("  served water, then a portal is cast for others: ported=" .. tostring(w.ported))
	if w.ported then error("water: a served customer is not taken for a portal customer") end
	party.party1 = nil
	Core.onRoster()
	local waterTold = whispers("Susuz", "no tip for water this time")
	print("  served water, left without a tip: whisper=" .. waterTold)
	if waterTold ~= 1 then error("no tip: who took water is told so, by what they got") end
	-- naming the city of the portal that stands keeps them ported (no second portal is offered)
	party.party1, map.party1 = "Soran", HERE
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "inv", "Soran")
	Core.onRoster()
	local c = Core.findByName("Soran")
	local joined = c and c.ported and c.assumed
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "org", "Soran")
	print("  inv while the portal stands: ported=" .. tostring(joined) .. ", then names it: ported=" .. tostring(c and c.ported) .. " assumed=" .. tostring(c and c.assumed))
	if not joined then error("inv: who joins with no city while our portal stands takes it") end
	if not (c.ported and not c.assumed and c.dest == "OG") then error("inv: naming the open portal's city keeps them ported") end
	if db.autoKick and not c.kickAt then error("inv: naming the open portal's city keeps the removal scheduled") end
	party.party1 = nil
	Core.clear()
	-- already in a group: one whisper says why no invite came (and no "Inviting you" before it)
	local inviteFn = InviteUnit
	InviteUnit = function() end
	Core.handleRequest("Dolu", P.parse("wtb port to og", false, Core.knownDests(), Core.currentCity()), "Trade", false)
	handlers.frame._OnEvent(nil, "CHAT_MSG_SYSTEM", ERR_ALREADY_IN_GROUP_S:format("Dolu"))
	handlers.frame._OnEvent(nil, "CHAT_MSG_SYSTEM", ERR_ALREADY_IN_GROUP_S:format("Dolu"))
	clock = clock + 2
	local grouped, inviting = whispers("Dolu", "already in a group"), whispers("Dolu", "Inviting you")
	print("  already in a group: whispers=" .. grouped .. " inviting=" .. inviting)
	if grouped ~= 1 then error("in a group: they should hear it once") end
	if inviting ~= 0 then error("in a group: no 'Inviting you' whisper before 'I can't invite you'") end
	-- an invite the game does not refuse gets its whisper, once
	Core.handleRequest("Bos", P.parse("wtb port to og", false, Core.knownDests(), Core.currentCity()), "Say", false)
	clock = clock + 2
	whispers("Bos", "")
	local said = whispers("Bos", "Inviting you")
	print("  invite whisper after the wait: " .. said)
	InviteUnit = inviteFn
	if said ~= 1 then error("invite: the whisper should go once after the wait") end
	Core.clear()
	-- lines that are no request go to the log, so a missed one can be found
	logFrom = #db.log
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "selam nasilsin", "Yabanci") -- a private whisper: not written down
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "can u do a tele for me", "Isteyen") -- speaks of our service
	handlers.frame._OnEvent(nil, "CHAT_MSG_SAY", "any mage awake here", "Soranbiri")
	handlers.frame._OnEvent(nil, "CHAT_MSG_SAY", "any mage awake here", "Soranbiri")
	handlers.frame._OnEvent(nil, "CHAT_MSG_SAY", "WTS portals /w me", "Satici")
	local missed = 0
	for i = logFrom + 1, #db.log do
		if db.log[i]:find("not taken as a request", 1, true) or db.log[i]:find("istek sayılmadı", 1, true) then missed = missed + 1 end
	end
	print("  lines not understood, logged: " .. missed)
	if missed ~= 2 then error("missed: one whisper and one public line should be in the log") end
	for i = logFrom + 1, #db.log do
		if db.log[i]:find("selam", 1, true) then error("missed: a whisper that is not about our service stays out of the log") end
	end
	UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, UnitIsVisible = names, exists, dist, maps, seen
	db.tipFirst, mark, db.autoKick, db.blacklistAsk, RaidNotice_AddMessage, RaidWarningFrame = tipFirst, markBefore, kick, ask, notice, frame
	StaticPopup_Show = popup
	db.blacklist = {}
	Core.clear()
end

-- The portal buttons count the customers in the group who wait for each city: up as they join, down as they go
-- through the portal (the game shows them on another map once it is open) or leave the group.
do
	clock = clock + 300
	Core.clear()
	local names, exists, dist, maps, seen = UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, UnitIsVisible
	local tipFirst, markBefore, kick = db.tipFirst, mark, db.autoKick
	db.enabled, db.tipFirst, mark, db.autoKick = true, false, 1, false
	local HERE, THERE = 1458, 1454 -- we stand in Undercity; Orgrimmar is behind the portal
	local party = { party1 = "Bir", party2 = "Iki", party3 = "Uc" }
	local map = { party1 = HERE, party2 = HERE, party3 = HERE }
	UnitName = function(u) if u == "player" then return "Mage" end return party[u] end
	UnitExists = function(u) return party[u] ~= nil end
	C_Map.GetBestMapForUnit = function(u) if u == "player" then return HERE end return map[u] end
	CheckInteractDistance = function(u) return map[u] == HERE end
	UnitIsVisible = function(u) return map[u] == HERE end
	local function shown(code)
		for _, b in ipairs(_G.PortalForeverBar.rowButtons) do
			if b.slot.kind == "portal" and b.slot.code == code then return tostring(b.wait._text) end
		end
		return "?"
	end
	local function both() return shown("OG") .. "/" .. shown("TB") end
	local function ask(name, city)
		Core.handleRequest(name, P.parse("wtb port to " .. city, false, Core.knownDests(), Core.currentCity()), "Trade", false)
		Core.onRoster()
	end
	local none = both()
	ask("Bir", "og")
	local one = both()
	ask("Iki", "og"); ask("Uc", "tb")
	local joined = both()
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417) -- Portal: Orgrimmar
	handlers.tick()
	local opened = both() -- open, nobody went through yet
	map.party1 = THERE -- Bir went through
	handlers.tick()
	local through = both()
	local _, who = Core.portalWaiting()
	local left = table.concat(who.OG or {}, ",")
	party.party2 = nil -- Iki left the group
	Core.onRoster()
	local gone = both()
	print("  waiting on portals (OG/TB): none=" .. none .. " one=" .. one .. " joined=" .. joined .. " opened=" .. opened
		.. " through=" .. through .. " (" .. left .. ") left=" .. gone)
	if none ~= "/" then error("waiting: no number while nobody waits") end
	if one ~= "1/" or joined ~= "2/1" then error("waiting: the number should go up as customers join the group") end
	if opened ~= "2/1" then error("waiting: opening the portal alone should not lower the number") end
	if through ~= "1/1" or left ~= "Iki" then error("waiting: a customer who went through should no longer count") end
	if gone ~= "/1" then error("waiting: a customer who left the group should no longer count") end
	UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, UnitIsVisible = names, exists, dist, maps, seen
	db.tipFirst, mark, db.autoKick = tipFirst, markBefore, kick
	Core.clear()
end

-- Chattynator shows the chat in windows of its own and runs the game's message filters with its own frame: while
-- it is loaded the Portal window is not opened, the filter hides nothing, and our lines go to the main chat
do
	local addons = C_AddOns
	db.enabled, db.chatTab, db.chatKeep = true, true, false
	C_AddOns = { IsAddOnLoaded = function(name) return name == "Chattynator" end }
	Core.openChatTab()
	local win = _G.PortalForeverChat
	local main, said = DEFAULT_CHAT_FRAME.AddMessage, 0
	DEFAULT_CHAT_FRAME.AddMessage = function(self, m) said = said + 1 return main(self, m) end
	ns.Print("with Chattynator")
	DEFAULT_CHAT_FRAME.AddMessage = main
	local theirs = {} -- Chattynator's own frame, not a chat window
	local hidden = chatFilters.CHAT_MSG_WHISPER(theirs, "CHAT_MSG_WHISPER", "port to og pls", "Ali", nil, nil, nil, nil, nil, nil, nil, nil, 990)
	local group = chatFilters.CHAT_MSG_PARTY(theirs, "CHAT_MSG_PARTY", "ty", "Ali", nil, nil, nil, nil, nil, nil, nil, nil, 991)
	local note = Core.chatTabNote()
	print("  chattynator: window=" .. tostring(ns.chatFrame ~= nil) .. " shown=" .. tostring(win and win._shown) .. " printed in main=" .. said
		.. " whisper hidden=" .. tostring(hidden) .. " group hidden=" .. tostring(group) .. " setting=" .. tostring(db.chatTab))
	if ns.chatFrame or (win and win._shown) then error("chattynator: the Portal window should not be open") end
	if said ~= 1 then error("chattynator: our lines should go to the main chat") end
	if hidden or group then error("chattynator: the filter should hide nothing") end
	if not db.chatTab then error("chattynator: the setting should be kept") end
	if not (note and note:find("Chattynator", 1, true)) then error("chattynator: switching the window on should say why there is none") end
	-- Chattynator off again: the window opens
	C_AddOns = addons
	Core.openChatTab()
	if not (ns.chatFrame and win and win._shown) then error("chattynator: without it the Portal window should open") end
	if Core.chatTabNote() then error("chattynator: no note without it") end
	Core.setChatTab(false)
end

-- we stand in Undercity: "port to uc" comes from someone in another capital (Trade chat is shared), so it is not
-- taken; a portal to another city is
do
	clock = clock + 500
	Core.clear()
	db.enabled, db.listenSay = true, true
	local before = #db.log
	handlers.frame._OnEvent(nil, "CHAT_MSG_YELL", "wtb port to uc", "Kaya")
	local here = Core.findByName("Kaya")
	local logged = false
	for i = before + 1, #db.log do if db.log[i]:find("Kaya", 1, true) then logged = true end end
	handlers.frame._OnEvent(nil, "CHAT_MSG_YELL", "wtb port to tb", "Deniz")
	local other = Core.findByName("Deniz")
	print("  portal to the city we stand in: taken=" .. tostring(here ~= nil) .. " logged=" .. tostring(logged)
		.. ", to TB: " .. tostring(other and other.dest))
	if here then error("here: a portal to the city we stand in should not be taken") end
	if not logged then error("here: the log should say why it was not taken") end
	if not (other and other.dest == "TB") then error("here: a portal to another city should be taken") end
	Core.clear()
end

-- our portal: how long it stays open counts down on screen, then the line goes
do
	clock = clock + 600
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11420)
	local f = _G.PortalForeverPortalTimer
	local first = f and f.text._text
	clock = clock + 52
	f._OnUpdate(f, 0.2)
	local late = f.text._text
	clock = clock + 9
	f._OnUpdate(f, 0.2)
	print("  portal timer: " .. tostring(first) .. " | " .. tostring(late) .. " | shown after 61 s: " .. tostring(f._shown))
	if not (first and first:find("60") and first:find("Thunder Bluff")) then error("portal timer: should start at 60 s") end
	if not late:find("8") then error("portal timer: should count down") end
	if f._shown then error("portal timer: should go once the portal is closed") end
	Core.clear()
end

-- while our portal stands, the horn calls customers to it; one who comes joins the open portal (no second cast)
do
	clock = clock + 700
	Core.clear()
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11420)
	local code, left = Core.openPortal()
	local before = #sent
	Core.portalAdvertise("yell")
	local yelled = sent[#sent] or ""
	print("  open portal: " .. tostring(code) .. " " .. tostring(left) .. " s | " .. yelled)
	if code ~= "TB" or left ~= 60 then error("portal ad: the open portal should be TB, 60 s") end
	if #sent ~= before + 1 or not yelled:find("^YELL") or not yelled:find("Thunder Bluff", 1, true) or not yelled:find("60", 1, true) then
		error("portal ad: should yell the open portal with the seconds left")
	end
	Core.portalAdvertise("yell")
	if #sent ~= before + 1 then error("portal ad: a second one within 10 s should wait") end
	-- the direction: a chat channel is read in every capital, so the line says where the portal starts
	-- ("UC 2 Thunder Bluff"); a yelled line is heard only here and reads "to Thunder Bluff"
	if not yelled:find("Portal to Thunder Bluff is open", 1, true) then error("portal ad: a yell carries no direction") end
	clock = clock + 11
	local channelName = GetChannelName
	GetChannelName = function(i) if i == 2 then return 2, "Trade - City" end return 0, nil end
	Core.portalAdvertise()
	GetChannelName = channelName
	local inChannel = sent[#sent] or ""
	print("  open portal, channel: " .. inChannel)
	if #sent ~= before + 2 or not inChannel:find("^CHANNEL") or not inChannel:find("Portal UC 2 Thunder Bluff is open for 49", 1, true) then
		error("portal ad: the channel line should read UC 2 Thunder Bluff")
	end
	do
		local channel, yell, links = Core.adText(), Core.adText(false, "yell"), db.adLinks
		db.adLinks = false
		local plain, plainYell = Core.adText(), Core.adText(false, "yell")
		local before2 = db.adChannels
		db.adChannels = { say = true }
		local said = Core.adText()
		db.adChannels, db.adLinks = before2, links
		print("  advert, channel: " .. channel:sub(1, 60) .. " | plain: " .. plain:sub(1, 40) .. " | yell: " .. plainYell:sub(1, 40))
		if not channel:find("UC 2 ", 1, true) then error("advert: the channel line should start the cities with UC 2") end
		if not plain:find("portals UC 2 ", 1, true) then error("advert: the plain channel line should read portals UC 2 ...") end
		if yell:find(" 2 ", 1, true) or not plainYell:find("portals to ", 1, true) then error("advert: a yell carries no direction") end
		if said:find(" 2 ", 1, true) then error("advert: the say channel carries no direction") end
	end
	clock = clock + 61
	if Core.openPortal() then error("portal ad: the portal should be closed after 60 s") end
	Core.clear()
end

-- Channels panel: listen and advert for each chat. The advert takes the ticked channels in turn, one per click; a
-- channel left unticked for listening is not heard; the panel builds with a row per chat.
do
	clock = clock + 300
	Core.clear()
	db.enabled = true
	local channelName, ads, listen, cities = GetChannelName, db.adChannels, db.chanListen, db.citiesOnly
	GetChannelName = function(i)
		if i == 1 then return 1, "General - Orgrimmar" elseif i == 2 then return 2, "Trade - City" elseif i == 4 then return 4, "LookingForGroup" end
		return 0, nil
	end
	db.adChannels, db.chanListen, db.citiesOnly = { trade = true, lookingforgroup = true, say = false }, {}, false
	local rows = Core.channelRows()
	local before = #sent
	Core.advertise()
	clock = clock + 31
	Core.advertise()
	clock = clock + 31
	Core.advertise()
	local a, b, c = sent[before + 1] or "", sent[before + 2] or "", sent[before + 3] or ""
	local heardDefault = Core.listens("lookingforgroup")
	Core.setListen("lookingforgroup", false)
	handlers.frame._OnEvent(nil, "CHAT_MSG_CHANNEL", "wtb port to tb", "Kanalci", "", "4. LookingForGroup", "", "", 0, 4, "LookingForGroup")
	local heard = Core.findByName("Kanalci") ~= nil
	ns.UI.toggleChannels(UIParent)
	ns.UI.toggleChannels(UIParent)
	GetChannelName, db.adChannels, db.chanListen, db.citiesOnly = channelName, ads, listen, cities
	print("  channels: rows=" .. #rows .. " adverts: " .. a:sub(1, 10) .. " / " .. b:sub(1, 10) .. " / " .. c:sub(1, 10)
		.. " | lfg heard by default=" .. tostring(heardDefault) .. " after unticking=" .. tostring(heard))
	if #rows ~= 5 then error("channels: say, yell and the three channels should be rows") end
	local ab = a:sub(1, 9) .. b:sub(1, 9)
	if not ((ab == "CHANNEL 2CHANNEL 4" or ab == "CHANNEL 4CHANNEL 2") and c:sub(1, 9) == a:sub(1, 9)) then
		error("channels: the advert should take Trade and LookingForGroup in turn")
	end
	if not heardDefault or heard then error("channels: LookingForGroup heard by default, not once unticked") end
	Core.clear()
end

-- the Portal chat button on the bar: a click switches the Portal window off (whispers stay in the game's chat), a
-- second click switches it on again
do
	local chatBar = _G.PortalForeverBar
	local before = db.chatTab
	db.chatTab = true
	Core.openChatTab()
	chatBar.chatBtn._OnClick(chatBar.chatBtn)
	local off = db.chatTab
	local hidden = chatFilters.CHAT_MSG_WHISPER
		and chatFilters.CHAT_MSG_WHISPER({}, "CHAT_MSG_WHISPER", "wtb port to tb", "Biri", nil, nil, nil, nil, nil, nil, nil, nil, 990)
	chatBar.chatBtn._OnClick(chatBar.chatBtn)
	local on = db.chatTab
	db.chatTab = before
	Core.openChatTab()
	print("  chat button: off=" .. tostring(off) .. " whisper hidden=" .. tostring(hidden) .. " on again=" .. tostring(on))
	if off ~= false or hidden then error("chat button: a click should switch the Portal chat off and leave whispers in the game's chat") end
	if on ~= true then error("chat button: a second click should switch it on") end
	Core.clear()
end

-- two portals at once (Orgrimmar, then Thunder Bluff): each has its own countdown line, both stay until they close,
-- and the second line sits above the first
do
	clock = clock + 900
	Core.clear()
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
	clock = clock + 20
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11420)
	local og, tb = _G.PortalForeverPortalTimer, _G.PortalForeverPortalTimer2
	if og then og._OnUpdate(og, 0.2) end
	local ogText, tbText = og and og.text._text or "", tb and tb.text._text or ""
	local ogOpen, tbOpen = Core.openPortal("OG"), Core.openPortal("TB")
	local last = Core.openPortal()
	print("  two portals: " .. ogText .. " | " .. tbText .. " | open: OG=" .. tostring(ogOpen) .. " TB=" .. tostring(tbOpen) .. " last=" .. tostring(last))
	if not (og and og._shown and ogText:find("Orgrimmar", 1, true) and ogText:find("40", 1, true)) then
		error("two portals: the first portal's line should go on counting")
	end
	if not (tb and tb._shown and tbText:find("Thunder Bluff", 1, true) and tbText:find("60", 1, true)) then
		error("two portals: the second portal should get a line of its own")
	end
	if ogOpen ~= "OG" or tbOpen ~= "TB" or last ~= "TB" then error("two portals: both should be open, the last one cast first") end
	clock = clock + 41
	og._OnUpdate(og, 0.2)
	tb._OnUpdate(tb, 0.2)
	if og._shown or not tb._shown or Core.openPortal("OG") or Core.openPortal() ~= "TB" then
		error("two portals: the first line goes when its portal closes, the second stays")
	end
	clock = clock + 30
	Core.clear()
end

-- a customer in our group says the city in /say ("uc" alone): read as if whispered, the city is taken. A stranger's
-- "uc" in /say is no request.
do
	clock = clock + 300
	Core.clear()
	db.enabled = true
	local units = UnitName
	UnitName = function(u) if u == "party1" then return "Sayci" end if u == "player" then return "Mage" end end
	handlers.frame._OnEvent(nil, "CHAT_MSG_WHISPER", "inv", "Sayci")
	Core.onRoster()
	local e = Core.findByName("Sayci")
	local city = Core.currentCity() == "UC" and "tb" or "uc"
	handlers.frame._OnEvent(nil, "CHAT_MSG_SAY", city, "Sayci")
	local named = e and e.dest
	handlers.frame._OnEvent(nil, "CHAT_MSG_SAY", city, "Yabanci")
	local stranger = Core.findByName("Yabanci")
	UnitName = units
	print("  say in the group: " .. tostring(e and e.state) .. " city=" .. tostring(named) .. " | stranger taken=" .. tostring(stranger ~= nil))
	if named ~= city:upper() then error("say: a customer's city in /say should be taken") end
	if stranger then error("say: a stranger's bare city in /say is no request") end
	Core.clear()
end

-- a player tips in a trade before they are in our queue (they paid first, or we are in their group), then takes our
-- portal as a group member with no row and leaves: the tip counts for them, no blacklist question
do
	clock = clock + 300
	Core.clear()
	db.enabled, db.blacklistAsk, db.blacklist = true, true, {}
	local asked = #popups
	local units, getMoney, exists = UnitName, GetMoney, UnitExists
	local cash = 10000
	GetMoney = function() return cash end
	UnitName = function(u) if u == "NPC" then return "Onceden" end if u == "player" then return "Mage" end end
	handlers.frame._OnEvent(nil, "TRADE_SHOW")
	cash = 15000
	handlers.frame._OnEvent(nil, "UI_INFO_MESSAGE", 0, "Trade complete.")
	for _, f in ipairs(timers) do pcall(f) end
	UnitName = function(u) if u == "party1" then return "Onceden" end if u == "player" then return "Mage" end end
	handlers.frame._OnEvent(nil, "UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11420)
	local e = Core.findByName("Onceden")
	local tip = e and e.tip
	if e then e.gone = true end
	UnitExists = function() return false end
	UnitName = function(u) if u == "player" then return "Mage" end end
	Core.onRoster()
	UnitExists, UnitName, GetMoney = exists, units, getMoney
	print("  paid ahead: row=" .. tostring(e ~= nil) .. " tip=" .. tostring(tip) .. " blacklist questions=" .. (#popups - asked))
	if tip ~= 5000 then error("paid ahead: the tip paid before the row should count for them") end
	if #popups ~= asked then error("paid ahead: who tipped first should not be asked about as leaving without a tip") end
	Core.clear()
end

-- portalTipSupplies: a portal-only tip gets nothing unless the Portal toggle is on
do
	local unitName, targetMoney, addMessage = UnitName, GetTargetTradeMoney, DEFAULT_CHAT_FRAME.AddMessage
	local said = {}
	DEFAULT_CHAT_FRAME.AddMessage = function(self, m) said[#said + 1] = m; addMessage(self, m) end
	GetTargetTradeMoney = function() return 5000 end
	local autoInvite, bonusOn, portalSupplies = db.autoInvite, db.bonusOn, db.portalTipSupplies
	db.autoInvite, db.bonusOn = false, true
	bagItems = { 8079, 8079, 8079, 22895, 22895, 22895 }
	local function run(name, ask)
		Core.clear()
		said = {}
		UnitName = function(u) if u == "NPC" then return name end return unitName(u) end
		Core.handleRequest(name, P.parse(ask, true, Core.knownDests()), "Whisper", true)
		handlers.frame._OnEvent(nil, "TRADE_SHOW")
		handlers.frame._OnEvent(nil, "TRADE_MONEY_CHANGED")
		UnitName = unitName
		return table.concat(said, "\n")
	end
	db.portalTipSupplies = false
	local off = run("Portaloff", "port to og pls")
	print("  portal-only tip, toggle off: " .. tostring(off:find("water/food") == nil))
	if off:find("water/food") then error("portalTipSupplies: off must not add water/food") end
	db.portalTipSupplies = true
	local on = run("Portalonto", "port to og pls")
	print("  portal-only tip, toggle on: " .. tostring(on:find("gift water/food") ~= nil))
	if not on:find("gift water/food") then error("portalTipSupplies: on should hand over the gift") end
	db.portalTipSupplies = false
	local water = run("Watertrade", "water pls")
	print("  water trade keeps the Water and food gift: " .. tostring(water:find("gift water/food") ~= nil))
	if not water:find("gift water/food") then error("portalTipSupplies: a water trade should keep the big-tip gift") end
	db.autoInvite, db.bonusOn, db.portalTipSupplies = autoInvite, bonusOn, portalSupplies
	GetTargetTradeMoney, DEFAULT_CHAT_FRAME.AddMessage, UnitName = targetMoney, addMessage, unitName
	bagItems = nil
	Core.clear()
end
