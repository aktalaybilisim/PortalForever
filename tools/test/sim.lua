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
		if k == "SetFrameStrata" then return function(self, v) self._strata = v end end
		if k == "GetFrameStrata" then return function(self) return self._strata end end
		if k == "CreateTexture" or k == "CreateFontString" then return function() return frameStub() end end
		if k == "SetText" then return function(self, s) self._text = s end end
		if k == "GetText" then return function(self) return self._text end end
		if k == "SetAttribute" then return function(self, a, v) self["@" .. a] = v end end
		if k == "GetAttribute" then return function(self, a) return self["@" .. a] end end
		if k == "GetPoint" then return function() return "CENTER", nil, "CENTER", 0, 0 end end
		if k == "SetPoint" then return function(self, ...) self._pt = { ... } end end
		if k == "SetSize" then return function(self, w, h) self._w, self._h = w, h end end
		if k == "SetAtlas" then return function(self, v) self._atlas = v end end
		if k == "SetTexture" then return function(self, v) self._texture = v end end
		if k == "SetDesaturated" then return function(self, v) self._desat = v end end
		if k == "Enable" then return function(self) self._off = nil end end
		if k == "Disable" then return function(self) self._off = true end end
		if k == "IsEnabled" then return function(self) return not self._off end end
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
local shiftDown, ctrlDown = false, false
IsShiftKeyDown = function() return shiftDown end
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
ERR_DECLINE_GROUP_S = "%s declines your group invitation."
ERR_IGNORING_YOU_S = "%s is ignoring you."
DEFAULT_CHAT_FRAME = { AddMessage = function(_, m) print("  [chat] " .. m) end }
-- chat windows: the message filters the addon adds, the windows it makes (a scenario adds FCF_OpenNewWindow)
chatFilters, chatWindows = {}, { "General", "Combat Log" }
NUM_CHAT_WINDOWS = 10
ChatFrame_AddMessageEventFilter = function(event, fn) chatFilters[event] = fn end
FCF_Close = function(f) for i, w in pairs(chatWindows) do if _G["ChatFrame" .. i] == f then chatWindows[i] = nil end end end
FCF_ResetChatWindows = function()
	for i = 3, 10 do if chatWindows[i] then FCF_Close(_G["ChatFrame" .. i]) end end
end
hooksecurefunc = function(name, fn, extra)
	local t = _G
	if type(name) == "table" then t, name, fn = name, fn, extra end
	local old = t[name]
	t[name] = function(...) local r = old(...); fn(...); return r end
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

GetBuildInfo = function() return "1.60.1", "71427", "Dec 14 2026", 16001 end -- WoW Forever: Travel is there

local ns = {}
assert(loadfile(dir .. "/Data.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Parser.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Core.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Who.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Ask.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Words.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Travel.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/UI.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/WordsUI.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/TravelUI.lua"))("PortalForever", ns)
local Core = ns.Core
handlers.frame._OnEvent(nil, "PLAYER_LOGIN")
local db = Core.db()
-- the Portal chat window has scenarios of its own; everywhere else our lines go to the main chat
db.chatTab = false
-- most scenarios walk the invites from the one-key button; the sections about invites by themselves switch them on
db.autoInvite = false
-- the scenarios look for the default texts; the other versions have one of their own
db.varyText = false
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
-- WoW Forever: Ctrl + left click on the small icon opens the Travel window and casts nothing
if bar.mini:GetAttribute("ctrl-type1") ~= "" then error("bar: Ctrl + click on the small icon should cast nothing") end
do
	local ctrl = IsControlKeyDown
	IsControlKeyDown = function() return true end
	-- holding Ctrl shows the scroll on the icon, grey without one; letting go brings the action's icon back
	local scrolls = Core.scrollCount
	local normal = bar.mini.icon._texture
	Core.scrollCount = function() return 0 end
	handlers.frame._OnEvent(nil, "MODIFIER_STATE_CHANGED", "LCTRL", 1)
	local held, heldGrey = bar.mini.icon._texture, bar.mini.icon._desat
	Core.scrollCount = function() return 2 end
	handlers.frame._OnEvent(nil, "MODIFIER_STATE_CHANGED", "LCTRL", 1)
	local withScroll = bar.mini.icon._desat
	Core.scrollCount = scrolls
	print("  icon with Ctrl: " .. tostring(held) .. " grey without a scroll " .. tostring(heldGrey) .. ", with " .. tostring(withScroll))
	if held ~= Core.scrollIcon() or not heldGrey or withScroll then error("bar: Ctrl should show the scroll, grey without one") end
	local before = ns.UI.travelBusy()
	bar.mini._PostClick(bar.mini, "LeftButton", false)
	local opened = ns.UI.travelBusy()
	ns.UI.travelToggle(false)
	IsControlKeyDown = ctrl
	handlers.frame._OnEvent(nil, "MODIFIER_STATE_CHANGED", "LCTRL", 0)
	if bar.mini.icon._texture ~= normal then error("bar: letting go of Ctrl should bring the icon back") end
	print("  icon Ctrl + click: travel window " .. tostring(before) .. " -> " .. tostring(opened) .. ", still small " .. tostring(bar.isMini))
	if before or not opened or not bar.isMini then error("bar: Ctrl + click on the small icon should open the Travel window only") end
end
bar.mini._PostClick(bar.mini, "LeftButton", false)
print("  icon click: full shown=" .. tostring(bar.full._shown) .. " icon shown=" .. tostring(bar.mini._shown) .. " saved=" .. tostring(db.ui.barMini))
InCombatLockdown = function() return true end
ns.UI.setMini(true)
print("  in combat: full shown=" .. tostring(bar.full._shown) .. " saved=" .. tostring(db.ui.barMini))
InCombatLockdown = function() return false end
-- the Bar tab: buttons centred under the panel by default, left / right, rows of N, scale, lock, all from /pf bar too
do
	local function xs()
		local out = { bar.chatBtn._pt[4], bar.travelBtn._pt[4] }
		for _, b in ipairs(bar.rowButtons) do out[#out + 1] = b._pt[4] end
		out[#out + 1] = bar.adBtn._pt[4]
		return out
	end
	local n = #bar.rowButtons + 3 -- the spells, the horn, the Portal chat button and the Travel scroll
	local rowW = n * 48 - 8
	local first = xs()[1]
	print("  bar: " .. n .. " buttons, first x=" .. first .. " width=" .. tostring(bar._w) .. " panel x=" .. bar.panelX)
	if first ~= math.floor((430 - rowW) / 2 + 0.5) then error("bar: the buttons should be centred under the panel by default") end
	-- in this order, side by side: the Portal chat button, the Travel scroll, the spells, the horn
	for i, at in ipairs(xs()) do
		if at ~= first + (i - 1) * 48 then error("bar: button " .. i .. " of the row is out of its place: " .. at) end
	end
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
-- the minimap icon: shown, a click opens the window, Shift+left click hides it, /pf minimap brings it back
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
	-- Ctrl+left click opens and closes the Travel window only
	local travelWin = _G.PortalForeverTravel
	travelWin:Hide()
	ctrlDown = true
	mb._OnClick(mb, "LeftButton")
	print("  ctrl+click: travel window shown=" .. tostring(travelWin._shown))
	if not travelWin._shown or main._shown or not mb._shown then error("minimap: Ctrl+left click should only open the Travel window") end
	mb._OnClick(mb, "LeftButton")
	ctrlDown = false
	if travelWin._shown then error("minimap: a second Ctrl+left click should close the Travel window") end
	-- the tooltip names both clicks
	local tip, gameTip = {}, GameTooltip
	GameTooltip = setmetatable({ AddLine = function(_, s) tip[#tip + 1] = s end }, { __index = function() return function() end end })
	mb._OnEnter(mb)
	GameTooltip = gameTip
	tip = table.concat(tip, "\n")
	if not (tip:find("Shift + left click: hide the icon", 1, true) or tip:find("Shift + sol tık: simgeyi gizle", 1, true))
		or not (tip:find("Ctrl + left click: travel", 1, true) or tip:find("Ctrl + sol tık: uzak", 1, true)) then
		error("minimap: the tooltip should say how to hide the icon and how to travel: " .. tip)
	end
	-- Shift+left click hides it and opens nothing, and the chat line says how to bring it back
	local said, addMessage = {}, DEFAULT_CHAT_FRAME.AddMessage
	DEFAULT_CHAT_FRAME.AddMessage = function(_, m) said[#said + 1] = m end
	shiftDown = true
	mb._OnClick(mb, "LeftButton")
	shiftDown = false
	DEFAULT_CHAT_FRAME.AddMessage = addMessage
	print("  shift+click: icon shown=" .. tostring(mb._shown) .. " saved hidden=" .. tostring(db.ui.minimapHidden) .. " said=" .. tostring(said[1]))
	if mb._shown or not db.ui.minimapHidden or main._shown or travelWin._shown then error("minimap: Shift+left click should only hide the icon") end
	if #said ~= 1 or not said[1]:find("/pf minimap", 1, true) then error("minimap: the chat should say how to bring the icon back") end
	SlashCmdList.PORTALFOREVER("minimap")
	print("  /pf minimap: icon shown=" .. tostring(mb._shown))
	if not mb._shown or db.ui.minimapHidden then error("minimap: /pf minimap should bring the icon back") end
	-- dragging moves it and its place is kept, round a square minimap too; hidden in the middle of a drag it stops following
	local cursor, atan2, angle = GetCursorPosition, math.atan2, db.ui.minimapAngle
	local cx, cy = 0, 0
	Minimap.GetCenter = function() return 500, 500 end
	Minimap.GetEffectiveScale = function() return 1 end
	Minimap.GetWidth, Minimap.GetHeight = function() return 140 end, function() return 140 end
	GetCursorPosition = function() return cx, cy end
	math.atan2 = math.atan2 or math.atan -- the game's Lua 5.1 has it
	local function drag(x, y)
		cx, cy = x, y
		mb._OnDragStart(mb); mb._OnUpdate(mb); mb._OnDragStop(mb)
		if mb._OnUpdate then error("minimap: OnUpdate should stop with the drag") end
		return mb._pt[4], mb._pt[5]
	end
	local x, y = drag(500, 900)
	print(("  dragged to the top: angle=%.0f x=%.0f y=%.0f"):format(db.ui.minimapAngle, x, y))
	if math.abs(db.ui.minimapAngle - 90) > 0.01 or math.abs(x) > 0.01 or math.abs(y - 76) > 0.01 then error("minimap: a drag should move the icon") end
	x, y = drag(900, 900)
	if math.abs(x - 76 * math.cos(math.rad(45))) > 0.01 or math.abs(x - y) > 0.01 then error("minimap: round, the icon should be on the circle") end
	GetMinimapShape = function() return "SQUARE" end
	x, y = drag(900, 900)
	print(("  square minimap, the corner: x=%.0f y=%.0f"):format(x, y))
	if x < 60 or x > 76 or math.abs(x - y) > 0.01 then error("minimap: square, the icon should be in the corner") end
	GetMinimapShape = nil
	mb._OnDragStart(mb)
	if not mb._OnUpdate then error("minimap: the icon should follow the cursor") end
	mb._OnHide(mb)
	if mb._OnUpdate then error("minimap: hidden in the middle of a drag, OnUpdate should stop") end
	GetCursorPosition, math.atan2, db.ui.minimapAngle = cursor, atan2, angle
	Minimap.GetCenter, Minimap.GetEffectiveScale, Minimap.GetWidth, Minimap.GetHeight = nil, nil, nil, nil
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
	Core.tradeOpen = nil -- (the trades above ended without the game's "closed")
	CancelTrade = function() cancelled = cancelled + 1 end
	clock = clock + 10
	local from = #timers
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 51, "You are already trading.")
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 51, "You are already trading.") -- right after: not again
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 52, "That player is already trading.")
	handlers.frame._OnEvent(nil, "UI_ERROR_MESSAGE", 53, "Out of range.")
	if cancelled ~= 0 then error("hung trade: a window may be on its way, wait a moment") end
	for i = from + 1, #timers do timers[i]() end
	local logged = 0
	for _, l in ipairs(db.log) do if l:find("trade", 1, true) or l:find("Trade", 1, true) then logged = logged + 1 end end
	print("  hung trade: cancelled=" .. cancelled .. " log lines=" .. logged)
	if cancelled ~= 1 then error("hung trade: should be cancelled once") end
	-- a request nobody answers is taken back after 5 seconds (Classic Era: 15), then the button offers it again
	do
		local open, unitFor, near, exists, after, visible = InitiateTrade, Core.unitFor, CheckInteractDistance, UnitExists, C_Timer.After, StaticPopup_Visible
		local late, here, popup, asked = {}, true, false, 0
		C_Timer.After = function(s, fn) late[#late + 1] = { clock + s, fn } end
		local function pass(s)
			for _ = 1, s do
				clock = clock + 1
				for i = #late, 1, -1 do if late[i][1] <= clock then table.remove(late, i)[2]() end end
			end
		end
		local function is(ok, what) if not ok then error("trade ask: " .. what) end end
		local function event(...) handlers.frame._OnEvent(nil, ...) end
		local function new(name) late, cancelled, Core.tradeAsk, Core.tradeDropped, here, popup = {}, 0, nil, nil, true, false; clock = clock + 10; return { short = name, name = name, key = name:lower() } end
		InitiateTrade, CheckInteractDistance, UnitExists = function() asked = asked + 1 end, function() return true end, function() return true end
		StaticPopup_Visible = function(which) return which == "TRADE" and popup and "StaticPopup1" or nil end
		Core.unitFor = function() return here and "party1" or nil end

		local a, b = new("Giden"), { short = "Sonraki", name = "Sonraki", key = "sonraki" }
		asked = 0
		is(Core.openTrade(a) and a.tipTraded and Core.tradePending(), "noted")
		pass(1); Core.openTrade(a); pass(1); Core.openTrade(a)
		is(asked == 1 and cancelled == 0, "pressing again should leave the request with them")
		here = false; is(not Core.tradePending() and cancelled == 0, "gone: the next customer's turn, nothing cancelled yet"); here = true
		pass(4); is(cancelled == 1 and not Core.tradeAsk, "no answer: taken back"); pass(3); is(not a.tipTraded, "offered again")
		a, b = new("Giden"), new("Sonraki")
		Core.openTrade(a); pass(3); Core.openTrade(b); is(cancelled == 1 and Core.tradeAsk.e == b, "the next one takes its place")
		event("TRADE_REQUEST_CANCEL"); event("TRADE_CLOSED"); is(Core.tradeAsk and Core.tradeAsk.e == b, "the old one's end is not the new one's")
		pass(40); is(not a.tipTraded and not b.tipTraded, "both offered again")
		b = new("Sonraki"); Core.openTrade(b); event("UI_ERROR_MESSAGE", 51, "You are already trading.")
		is(cancelled == 0, "refused: their own trade may be on the way"); pass(2)
		is(cancelled == 1 and b.tipTraded, "refused: cancelled, not offered at once"); pass(3); is(not b.tipTraded, "refused: offered again")
		b = new("Sonraki"); Core.openTrade(b); pass(3); event("UI_ERROR_MESSAGE", 52, "You can't trade that item."); is(Core.tradeAsk, "another error is not about it")
		event("TRADE_REQUEST_CANCEL"); pass(3); is(not b.tipTraded, "declined: once more")
		Core.openTrade(b); pass(3); event("TRADE_REQUEST_CANCEL"); pass(20); is(b.tipTraded, "declined twice: left alone")
		-- the customer opens a trade with us in the same moment: its window comes, and it is not cancelled
		b = new("Sonraki"); Core.openTrade(b); event("UI_ERROR_MESSAGE", 51, "You are already trading."); event("TRADE_SHOW"); pass(10)
		is(cancelled == 0, "their own trade, opened in the same moment, stays"); event("TRADE_CLOSED")
		b = new("Sonraki"); Core.openTrade(b); event("UI_ERROR_MESSAGE", 51, "You are already trading."); event("TRADE_SHOW"); event("TRADE_CLOSED"); pass(2)
		is(cancelled == 0, "nor when that one was closed again at once")
		-- they went through the portal or left the group: taken back at once, not after the wait
		b = new("Sonraki"); Core.openTrade(b); pass(1); Core.checkTrade(); is(cancelled == 0, "still here: it waits")
		here = false; Core.checkTrade(); is(cancelled == 1 and not Core.tradeAsk, "gone: taken back at once")
		b = new("Sonraki"); Core.openTrade(b); pass(1); b.through = true; Core.checkTrade(); is(cancelled == 1, "through the portal: taken back at once")
		-- by hand: taken back too when nobody answers. Another player's question on our screen: never answered for us
		new("x"); Core.noteTrade(); is(Core.tradePending(), "by hand: the key waits"); pass(30); is(cancelled == 1 and not Core.tradePending(), "by hand: taken back once")
		b = new("Sonraki"); Core.openTrade(b); pass(3); popup = true; pass(20); event("UI_ERROR_MESSAGE", 51, "You are already trading.")
		is(cancelled == 0 and Core.tradePending(), "another player's request should stay"); popup = false; pass(6)
		-- the window open (their gold on its way), then out of the group: never closed
		a = new("Comert"); Core.openTrade(a); event("TRADE_SHOW"); here = false; pass(30); Core.openTrade(b)
		event("UI_ERROR_MESSAGE", 51, "You are already trading."); event("UI_ERROR_MESSAGE", 51, "You are already trading.")
		is(cancelled == 0, "an open window should never be closed")
		event("TRADE_CLOSED"); event("TRADE_CLOSED"); is(not Core.tradeOpen, "the window is closed")
		new("x")
		InitiateTrade, Core.unitFor, CheckInteractDistance, UnitExists, C_Timer.After, StaticPopup_Visible = open, unitFor, near, exists, after, visible
		Core.clear()
		print("  trade ask: taken back without an answer, offered again; by hand too; theirs and an open window left alone")
	end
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

-- Arcane Intellect: a grouped customer who uses mana and has none gets it from the key, once nothing else waits, in a
-- rank that lands on their level; not below our mana limit, not on who has it, not on a warrior, not when switched off
do
	clock = clock + 400
	Core.clear()
	db.enabled = true
	local saved = { IsSpellKnown, UnitClass, UnitPower, UnitPowerMax, C_UnitAuras, IsSpellInRange, GetSpellSubtext, UnitLevel, UnitName,
		db.keepWater, db.keepFood }
	db.keepWater, db.keepFood = 0, 0
	IsSpellKnown = function(id) return id == 1459 or id == 1460 or id == 1461 or id == 10156 or id == 10157 or saved[1](id) end
	local class, mana, auras, level = "PRIEST", 50, {}, 30
	UnitName = function(u) if u == "party1" then return "Rahip" end if u == "player" then return "Mage" end end
	UnitClass = function(u) if u == "party1" then return "Priest", class end return "Mage", "MAGE" end
	UnitPower = function() return mana end
	UnitPowerMax = function() return 100 end
	C_UnitAuras = { GetAuraDataByIndex = function(_, i) return auras[i] end }
	IsSpellInRange = function() return 1 end
	GetSpellSubtext = function(id) for i, r in ipairs(ns.ARCANE_INT) do if r == id then return "Rank " .. i end end end
	UnitLevel = function(u) return u == "party1" and level or 60 end
	Core.queue[1] = { key = "rahip", first = "rahip", short = "Rahip", name = "Rahip", state = "grouped", unit = "party1" }
	local function step() local a = Core.nextAction(); return a and a.buff and a.spell or "-" end
	local low = step()
	level = 60
	local top = step()
	ns.UI.applyAction()
	local btn = _G.PortalForeverBar.action
	local onUnit = btn:GetAttribute("unit") or (btn:GetAttribute("macrotext") or ""):match("/cast %[@(%w+)%]")
	mana = 15
	local lowMana = step()
	mana = 50
	auras = { { name = GetSpellInfo(10157), spellId = 10157 } }
	local had = step()
	auras = {}
	class = "WARRIOR"
	local warrior = step()
	class = "PRIEST"
	db.buffInt = false
	local off = step()
	db.buffInt = true
	Core.queue[1].intPresses = 3
	local tried = step()
	Core.clear()
	IsSpellKnown, UnitClass, UnitPower, UnitPowerMax, C_UnitAuras, IsSpellInRange, GetSpellSubtext, UnitLevel, UnitName,
		db.keepWater, db.keepFood = unpack(saved, 1, 11)
	print("  arcane intellect: level 30 " .. low .. ", level 60 " .. top .. " @" .. tostring(onUnit) .. ", mana 15% " .. lowMana
		.. ", had " .. had .. ", warrior " .. warrior .. ", off " .. off .. ", after 3 presses " .. tried)
	if low ~= GetSpellInfo(1461) .. "(Rank 3)" then error("arcane intellect: a level 30 customer should get rank 3") end
	if top ~= GetSpellInfo(10157) or onUnit ~= "party1" then error("arcane intellect: the top rank, cast on the customer") end
	if lowMana ~= "-" then error("arcane intellect: not below the mana limit") end
	if had ~= "-" or warrior ~= "-" or off ~= "-" or tried ~= "-" then error("arcane intellect: not on who has it, a warrior, when off, or after 3 presses") end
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
	-- the invite choice asks for customers in our city ("/who first"): 30 s, not two minutes
	local mode = ns.Ask.mode()
	ns.Ask.setMode("who")
	theirMap = 1454
	handlers.tick(); clock = clock + 20; handlers.tick()
	local early30 = #Core.kickDueList()
	clock = clock + 11; handlers.tick()
	local due30 = #Core.kickDueList()
	ns.Ask.setMode(mode)
	print("  away, /who first: due at 20 s=" .. early30 .. " at 31 s=" .. due30 .. " (limit " .. Core.awayLimit() .. " s back in mode " .. mode .. ")")
	if early30 ~= 0 or due30 ~= 1 then error("away: with /who first a customer in another city goes after 30 s") end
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
	if db.noTipWhisper then error("no tip: the whisper should be off until it is switched on") end
	db.noTipWhisper = true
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
	if not (first and first:find("60") and f.destName == "Thunder Bluff") then error("portal timer: should start at 60 s") end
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
	if not (og and og._shown and og.destName == "Orgrimmar" and ogText:find("40", 1, true)) then
		error("two portals: the first portal's line should go on counting")
	end
	if not (tb and tb._shown and tb.destName == "Thunder Bluff" and tbText:find("60", 1, true)) then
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

-- the Portal window on the bar: it first opens right above the bar, as wide as it; dragged away it comes off; near
-- the bar it is pulled in, above it or under the buttons; the bar's size and the countdown lines follow
do
	Core.clear()
	db.enabled, db.chatTab = true, true
	Core.openChatTab()
	local win, bar = _G.PortalForeverChat, _G.PortalForeverBar
	if not (win and win._shown) then error("magnet: the Portal window should be open") end
	local function on() return win._pt and win._pt[2] == bar and win._pt[1] or "free" end
	-- a small screen: the bar's bottom left corner at 600, 400
	local cx, cy = 0, 0
	local parentW, parentH, cursor, mouseDown = rawget(UIParent, "GetWidth"), rawget(UIParent, "GetHeight"), GetCursorPosition, IsMouseButtonDown
	UIParent.GetWidth, UIParent.GetHeight = function() return 1600 end, function() return 900 end
	GetCursorPosition = function() return cx, cy end
	IsMouseButtonDown = function() return true end
	bar.IsVisible = function() return true end
	bar.GetLeft, bar.GetBottom = function() return 600 end, function() return 400 end
	bar.GetTop = function(self) return 400 + self._h end
	win.GetWidth, win.GetHeight = function(self) return self._w end, function(self) return self._h end
	win.GetEffectiveScale = function() return 1 end
	win.GetLeft = function(self)
		if self._pt[2] == bar then return 600 + self._pt[4] end
		return self._pt[4]
	end
	win.GetTop = function(self)
		if self._pt[2] ~= bar then return self._pt[5] end
		if self._pt[1] == "BOTTOMLEFT" then return bar:GetTop() + self._pt[5] + self._h end
		return 400 + self._pt[5]
	end
	local pos, snap = db.ui.chat, db.ui.chatSnap
	db.ui.chat, db.ui.chatSnap = nil, nil
	ns.UI.placeChat()
	if on() ~= "BOTTOMLEFT" or win._w ~= bar.panel._w or db.ui.chatSnap ~= "top" then
		error("magnet: the window should first open above the bar, as wide as it")
	end
	local function drag(dx, dy) -- one drag by that much
		win._OnDragStart(win)
		cx, cy = cx + dx, cy + dy
		win._OnUpdate(win, 0.1)
		local during = on()
		win._OnDragStop(win)
		return during
	end
	local small = drag(0, 15)
	local away = drag(30, 200)
	local freeSaved, freeSnap = db.ui.chat, db.ui.chatSnap
	local back = drag(10, -190)
	local h = win._h
	local under = drag(0, -(h + bar._h + 20))
	local bottomSnap = db.ui.chatSnap
	ns.UI.setBarSize("small")
	local smallW, smallPanel = win._w, bar.panel._w
	ns.UI.setBarSize("large")
	local far = drag(700, 0)
	print("  magnet: 15 px=" .. small .. " away=" .. away .. " back=" .. back .. " under=" .. under .. " small bar=" .. tostring(smallW)
		.. " beside=" .. far .. " snap=" .. tostring(db.ui.chatSnap))
	if small ~= "BOTTOMLEFT" then error("magnet: a small move should not take it off the bar") end
	if away ~= "free" or not freeSaved or freeSnap ~= false then error("magnet: dragged away it should come off and keep its place") end
	if back ~= "BOTTOMLEFT" then error("magnet: near the bar's top it should be pulled in above it") end
	if under ~= "TOPLEFT" or bottomSnap ~= "bottom" then error("magnet: under the buttons it should be pulled in there") end
	if smallW ~= smallPanel then error("magnet: it should take the bar's width when the bar's size changes") end
	if far ~= "free" then error("magnet: beside the bar it should stay free") end
	-- layers: on the bar the window is on the bar's layer, in front with it after a click on either of them and back
	-- under every window after a click elsewhere; off the bar it stays under every window
	local foci, pointed = GetMouseFoci, nil
	GetMouseFoci = function() return { pointed } end
	local function click(f) pointed = f; bar.clicks._OnEvent(bar.clicks, "GLOBAL_MOUSE_DOWN"); return bar._strata .. "/" .. win._strata end
	local lines = ns.UI.chatLines()
	lines.GetParent = function() return win end
	local free = click(bar)
	db.ui.chatSnap = "top"
	ns.UI.placeChat()
	local docked = bar._strata .. "/" .. win._strata
	local onWin, away, onLines, onBar = click(win), click(UIParent), click(lines), click(bar)
	drag(30, 200) -- off the bar again: its layer stays until the next click, it does not drop behind mid-drag
	local dragged = win._strata
	local freeBar, onFreeWin = click(bar), click(win)
	-- a forbidden frame of the game (the SecureTransfer dialog) throws when addon code asks for its parent
	local forbidden = setmetatable({}, { __index = function(_, k)
		if k == "IsForbidden" then return function() return true end end
		return function() error("Attempt to access forbidden object from code tainted by an AddOn") end
	end })
	local okForbidden, onForbidden = pcall(click, forbidden)
	print("  click on a forbidden frame: " .. tostring(okForbidden) .. " " .. tostring(onForbidden))
	if not okForbidden or onForbidden ~= "LOW/LOW" then error("layers: a click on a forbidden frame must not touch it") end
	lines.GetParent, GetMouseFoci = nil, foci
	print("  magnet layers: free " .. free .. " docked " .. docked .. " window " .. onWin .. " away " .. away .. " text " .. onLines
		.. " bar " .. onBar .. " dragged off " .. dragged .. " then bar " .. freeBar .. " free window " .. onFreeWin)
	if free ~= "HIGH/LOW" or freeBar ~= "HIGH/LOW" then error("magnet layers: off the bar the window stays under every window") end
	if docked ~= "HIGH/HIGH" then error("magnet layers: pulled onto a bar in front, the window comes in front with it") end
	if onWin ~= "HIGH/HIGH" or onLines ~= "HIGH/HIGH" then error("magnet layers: a click on the window on the bar brings both in front") end
	if away ~= "LOW/LOW" then error("magnet layers: a click elsewhere puts both back under every window") end
	if onBar ~= "HIGH/HIGH" then error("magnet layers: a click on the bar brings the window on it in front too") end
	if dragged ~= "HIGH" then error("magnet layers: dragged off the bar it should not drop behind mid-drag") end
	if onFreeWin ~= "LOW/LOW" then error("magnet layers: a click on the free window does not bring the bar in front") end
	-- above the bar the countdown of an open portal goes over the window, not behind it
	db.ui.chatSnap = "top"
	ns.UI.placeChat()
	ns.UI.showPortalTimer("UC", 60)
	local timer = _G.PortalForeverPortalTimer
	local over = timer._pt[2] == win
	ns.UI.showChatWindow(false)
	local onBar = timer._pt[2] == bar
	ns.UI.showChatWindow(true)
	if not (over and onBar) then error("magnet: the countdown should sit over the window, or on the bar without it") end
	clock = clock + 61
	timer._OnUpdate(timer, 0.2)
	-- no room above (the bar at the top of the screen): under the buttons
	bar.GetBottom = function(self) return 890 - self._h end
	bar.GetTop = function() return 890 end
	ns.UI.placeChat()
	if on() ~= "TOPLEFT" then error("magnet: with no room above the bar it should go under it") end
	-- in combat the window (not a secure frame) still moves; the bar is not touched
	local combat, calls = InCombatLockdown, #combatCalls
	InCombatLockdown = function() return true end
	drag(0, -300)
	drag(0, 300)
	InCombatLockdown = combat
	if #combatCalls ~= calls then error("magnet: dragging the window in combat touched a secure frame: " .. combatCalls[#combatCalls]) end
	for _, k in ipairs({ "IsVisible", "GetLeft", "GetBottom", "GetTop" }) do bar[k] = nil end
	for _, k in ipairs({ "GetWidth", "GetHeight", "GetEffectiveScale", "GetLeft", "GetTop" }) do win[k] = nil end
	UIParent.GetWidth, UIParent.GetHeight, GetCursorPosition, IsMouseButtonDown = parentW, parentH, cursor, mouseDown
	db.ui.chat, db.ui.chatSnap = pos, snap
	Core.clear()
end

-- Who went through the portal: seen in its city, they are asked about at once when they did not tip (before, only once
-- they left the group) and their removal is due 10 seconds later, also with something else still on their row. Seen
-- too: who named another city, who joined after the cast with no row. Gold counts from players outside the group.
do
	clock = clock + 900
	Core.clear()
	for _, f in ipairs(timers) do pcall(f) end
	local names, exists, dist, maps, seen, money = UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, UnitIsVisible, GetMoney
	local tipFirst, kick, ask, delay, popup, hide = db.tipFirst, db.autoKick, db.blacklistAsk, db.kickDelay, StaticPopup_Show, StaticPopup_Hide
	db.enabled, db.tipFirst, db.autoKick, db.blacklistAsk, db.kickDelay, db.blacklist = true, false, true, true, 45, {}
	local asked, hidden = {}, 0
	StaticPopup_Show = function(_, who) asked[#asked + 1] = who end
	StaticPopup_Hide = function() hidden = hidden + 1 end
	local HERE, OG = 1458, ns.DEST.OG.map
	local party = { party1 = "Tipsiz", party2 = "Tipli", party3 = "Baska" }
	local map, npc, cash, mine = { party1 = HERE, party2 = HERE, party3 = HERE }, nil, 10000, HERE
	UnitName = function(u) if u == "player" then return "Mage" end if u == "NPC" then return npc end return party[u] end
	UnitExists = function(u) return party[u] ~= nil end
	C_Map.GetBestMapForUnit = function(u) if u == "player" then return mine end return map[u] end
	CheckInteractDistance = function(u) return map[u] == mine end
	UnitIsVisible = function(u) return map[u] == mine end
	GetMoney = function() return cash end
	local function event(...) handlers.frame._OnEvent(nil, ...) end
	local function settle() for _, f in ipairs(timers) do pcall(f) end end
	local function trade(name, gold)
		npc = name
		event("TRADE_SHOW")
		cash = cash + gold
		event("UI_INFO_MESSAGE", 0, "Trade complete.")
	end
	for name, city in pairs({ Tipsiz = "og", Tipli = "og", Baska = "tb" }) do
		Core.handleRequest(name, P.parse("wtb port to " .. city, false, Core.knownDests(), Core.currentCity()), "Trade", false)
	end
	Core.onRoster()
	local a, b, c = Core.findByName("Tipsiz"), Core.findByName("Tipli"), Core.findByName("Baska")
	trade("Tipli", 5000); settle()
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417) -- Portal: Orgrimmar
	handlers.tick()
	a.water = true -- still owed water
	local before = #asked
	map.party1, map.party2, map.party3 = OG, OG, OG
	clock = clock + 3
	handlers.tick()
	print("  through: asked about " .. table.concat(asked, ",") .. " | other city: ported=" .. tostring(c.ported) .. " dest=" .. tostring(c.dest)
		.. " | removal in " .. tostring(a.kickAt and a.kickAt - clock) .. "/" .. tostring(b.kickAt and b.kickAt - clock) .. " s")
	local who = {}
	for _, n in ipairs(asked) do who[n] = (who[n] or 0) + 1 end
	if before ~= 0 or who.Tipsiz ~= 1 then error("through: who did not tip should be asked about once they are in the portal's city") end
	if who.Tipli then error("through: who tipped should not be asked about") end
	if not c.ported or c.dest ~= "OG" or who.Baska ~= 1 then error("through: who took another city's portal should be seen too") end
	if a.kickAt ~= clock + 10 or b.kickAt ~= clock + 10 then error("through: the removal should be due 10 s after") end
	clock = clock + 9; handlers.tick()
	local early = #Core.kickDueList()
	clock = clock + 1; handlers.tick()
	local due = #Core.kickDueList()
	print("  through: due after 9 s=" .. early .. " after 10 s=" .. due)
	if early ~= 0 or due ~= 3 then error("through: all three should be due after 10 s, not before") end
	local count = #asked
	party = {}
	Core.onRoster()
	if #asked ~= count then error("through: nobody should be asked about twice") end
	-- they pay after they left the group: the question about them goes, and a blacklisting too
	Core.addBlacklist("baska", "Baska")
	hidden = 0
	trade("Tipsiz", 0); settle()
	trade("Baska", 3000); settle()
	print("  paid after leaving: blacklisted=" .. tostring(Core.isBlacklisted("baska")) .. " last tip=" .. tostring(Core.tipLog()[1].name) .. " " .. Core.tipLog()[1].copper)
	if Core.isBlacklisted("baska") or Core.tipLog()[1].name ~= "Baska" then error("paid after leaving: the tip should count and clear them") end
	Core.clear()

	-- joined after the cast, no whisper between us; then takes the portal
	clock = clock + 600
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
	party, map = { party1 = "Sonradan" }, { party1 = HERE }
	clock = clock + 7
	Core.onRoster(); handlers.tick()
	local late = Core.findByName("Sonradan")
	count = #asked
	mine, map.party1 = OG, OG -- we go through it as well
	handlers.tick()
	print("  joined after the cast: row=" .. tostring(late ~= nil) .. " through=" .. tostring(late and late.through) .. " asked=" .. tostring(asked[#asked]))
	if not (late and late.through) or #asked ~= count + 1 or asked[#asked] ~= "Sonradan" then error("joined after the cast: should be tracked like any customer") end
	trade("Sonradan", 2000); settle()
	if hidden ~= 1 then error("paid after the question: the question on screen should go") end
	mine = HERE
	-- a row taken off by hand is not made again while the portal stands
	party, map = { party1 = "Silinen" }, { party1 = HERE }
	Core.onRoster(); handlers.tick()
	Core.remove(Core.findByName("Silinen"))
	handlers.tick()
	if Core.findByName("Silinen") then error("removed by hand: the open portal should not bring the row back") end
	party = {}
	Core.onRoster()
	Core.clear()

	-- tipped and gone within the second it takes to count the gold
	party, map = { party1 = "Hizli", party2 = "Cimri" }, { party1 = HERE, party2 = HERE }
	Core.handleRequest("Hizli", P.parse("wtb port to og", false, Core.knownDests(), Core.currentCity()), "Trade", false)
	Core.handleRequest("Cimri", P.parse("wtb port to og", false, Core.knownDests(), Core.currentCity()), "Trade", false)
	Core.onRoster()
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
	settle()
	count = #asked
	trade("Hizli", 4000)
	party.party1 = nil
	Core.onRoster()
	settle()
	local fast = #asked - count
	trade("Cimri", 0) -- an empty trade, and gone
	party.party2 = nil
	Core.onRoster()
	local waiting = #asked - count
	settle()
	print("  gone while the trade is counted: asked=" .. fast .. " | an empty trade: before=" .. waiting .. " after=" .. (#asked - count))
	if fast ~= 0 then error("gone while the trade is counted: their tip should count first") end
	if waiting ~= 0 or asked[#asked] ~= "Cimri" or #asked ~= count + 1 then error("an empty trade: asked once the trade is settled") end
	Core.clear()

	-- paid first under the first name alone, then whispers with the surname
	trade("Uzunad", 6000); settle()
	Core.handleRequest("Uzunad Soyad", P.parse("wtb port to og", false, Core.knownDests(), Core.currentCity()), "Trade", false)
	local full = Core.findByName("Uzunad Soyad")
	if not full or full.tip ~= 6000 then error("paid ahead: the first name alone should match the full name") end
	Core.clear()

	-- Nobody went through a portal to the city they stood in with us: we took our own portal to Orgrimmar, and serve there
	party, map = {}, {}
	Core.onRoster(); Core.clear()
	clock = clock + 900
	mine = HERE
	local realZone, mapInfo = GetRealZoneText, C_Map.GetMapInfo
	C_Map.GetMapInfo = function(id) return { name = id == OG and "Orgrimmar" or "Undercity" } end
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
	mine = OG
	GetRealZoneText = function() return "Orgrimmar" end
	party, map = { party1 = "Oradaki" }, { party1 = OG }
	local said = #sent
	Core.handleRequest("Oradaki", P.parse("wtb port to uc", false, Core.knownDests(), "OG"), "Trade", false)
	Core.onRoster(); handlers.tick()
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11418)
	count = #asked
	clock = clock + 3; handlers.tick(); settle()
	local there = Core.findByName("Oradaki")
	for i = said + 1, #sent do
		if sent[i]:find("Portal to Orgrimmar", 1, true) then error("through: no portal to the city they are in: " .. sent[i]) end
	end
	print("  same city: through=" .. tostring(there.through) .. " dest=" .. tostring(there.dest) .. " asked=" .. (#asked - count))
	if there.through or there.dest ~= "UC" or #asked ~= count then error("through: who waits in the city we came to did not go through") end
	map.party1 = HERE; clock = clock + 3; handlers.tick()
	if not there.through or #asked ~= count + 1 then error("through: their own portal should still be seen") end
	-- the same customer asks for a second city: a new trip, asked about again
	Core.handleRequest("Oradaki", P.parse("port to tb pls", true, Core.knownDests(), "OG"), "Whisper", true)
	if there.through or there.reported or there.ported then error("through: a second city is a new trip") end
	GetRealZoneText, C_Map.GetMapInfo = realZone, mapInfo
	mine = HERE
	party = {}
	Core.onRoster(); Core.clear()

	-- Clear while the portal stands: the rows stay off
	clock = clock + 900
	party, map = { party1 = "Temiz" }, { party1 = HERE }
	Core.handleRequest("Temiz", P.parse("wtb port to og", false, Core.knownDests(), Core.currentCity()), "Trade", false)
	Core.onRoster()
	trade("Temiz", 5000); settle()
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417)
	Core.clear(); handlers.tick()
	if #Core.queue ~= 0 then error("clear: the open portal should not bring the rows back") end
	party = {}
	Core.onRoster()

	-- In a customer's own group (we do not lead it): tipped and gone through, we leave it by ourselves after 5 seconds
	do
		local leader, api, party0, inst = UnitIsGroupLeader, LeaveParty, C_PartyInfo, IsInInstance
		local left, lead, inGroup = 0, false, IsInGroup
		IsInGroup = function() return next(party) ~= nil end
		UnitIsGroupLeader = function() return lead end
		C_PartyInfo = setmetatable({ LeaveParty = function() left = left + 1; party = {}; Core.onRoster() end }, { __index = party0 })
		-- who: the group. Evsahibi invited us and asks for Orgrimmar. Returns how often we left after 4 s, and after 12 s
		local function theirs(o)
			party = {}; Core.onRoster(); Core.clear(); settle()
			clock = clock + 900; left = 0
			mine, map = HERE, { party1 = HERE, party2 = HERE }
			party = { party1 = "Evsahibi", party2 = o.friend }
			Core.handleRequest("Evsahibi", P.parse("wtb port to og", false, Core.knownDests(), Core.currentCity()), "Whisper", false)
			if o.friend and o.wants then Core.handleRequest(o.friend, P.parse(o.wants, false, Core.knownDests(), Core.currentCity()), "Whisper", false) end
			Core.onRoster()
			if not o.unpaid then trade("Evsahibi", 5000) end
			settle()
			event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417); handlers.tick()
			for _ = 1, 8 do clock = clock + 1; handlers.tick() end
			if left ~= 0 then error("their group: left before they went through") end
			if not o.stays then map.party1 = OG end
			for _ = 1, 5 do handlers.tick(); clock = clock + 1 end
			local early = left
			for _ = 1, 8 do handlers.tick(); clock = clock + 1 end
			return early, left
		end
		local early, all = theirs({})
		print("  their group, tipped and through: left after 4 s=" .. early .. " after 12 s=" .. all)
		if early ~= 0 or all ~= 1 then error("their group: left once, 5 seconds after") end
		if #Core.queue ~= 0 then error("their group: the row goes with the group") end
		local function stays(what, o)
			local _, n = theirs(o)
			if n ~= 0 or Core.leftTheirs then error("their group: we should stay: " .. what) end
		end
		stays("no tip", { unpaid = true })
		stays("tipped, still next to us", { stays = true })
		stays("a friend waits for another city", { friend = "Arkadas", wants = "wtb port to tb" })
		stays("a friend next to us while the portal stands", { friend = "Arkadas" })
		for _ = 1, 60 do clock = clock + 1; handlers.tick() end
		if left ~= 1 then error("their group: the portal closed, the friend did not take it: " .. left) end
		lead = true; stays("our own group", {}); lead = false
		db.autoKick = false; stays("Kick who is served is off", {}); db.autoKick = true
		IsInInstance = function() return true, "party" end; stays("in a dungeon", {}); IsInInstance = inst
		local raid = IsInRaid; IsInRaid = function() return true end; stays("a raid", {}); IsInRaid = raid
		-- the game does not let us go: tried once in that group, not every few seconds
		C_PartyInfo.LeaveParty = function() left = left + 1 end
		local _, tries = theirs({})
		for _ = 1, 30 do clock = clock + 1; handlers.tick() end
		if tries ~= 1 or left ~= 1 then error("their group: one try per group: " .. left) end
		party = {}; Core.onRoster(); Core.clear(); settle()
		UnitIsGroupLeader, LeaveParty, C_PartyInfo, IsInInstance, IsInGroup = leader, api, party0, inst, inGroup
		mine, map = HERE, {}
	end

	-- a raid of our own making has customers, any other raid we lead has none
	clock = clock + 900
	local raid, autoRaid, raidUnits = IsInRaid, db.autoRaid, GetNumGroupMembers
	db.autoRaid = true
	IsInRaid = function() return true end
	party, map = { raid1 = "Akinci", party1 = "Akinci" }, { raid1 = HERE, party1 = HERE }
	Core.onRoster()
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", 11417); handlers.tick()
	local strangers = #Core.queue
	Core.ourRaid = true
	handlers.tick()
	print("  raid: not ours=" .. strangers .. " ours=" .. #Core.queue)
	if strangers ~= 0 then error("raid: the members of a raid we only lead are no customers") end
	if #Core.queue ~= 1 then error("raid: the raid made for customers should count") end
	IsInRaid, db.autoRaid = raid, autoRaid
	party = {}
	Core.onRoster(); Core.clear()
	Core.ourRaid = nil

	-- they pay, and come off the blacklist under the name it has; another realm's player of that name does not
	Core.addBlacklist("cifte-birinci", "Cifte-Birinci"); Core.addBlacklist("cifte-ikinci", "Cifte-Ikinci")
	trade("Cifte-Birinci", 1000); settle()
	if Core.isBlacklisted("cifte-birinci") or not Core.isBlacklisted("cifte-ikinci") then error("blacklist: the one who paid comes off, the other realm's stays") end
	db.blacklist = {}

	-- the service is off: gold from a player outside the group counts while a portal of ours stands (or just did)
	db.enabled = false
	local log = #Core.tipLog()
	trade("Yabanci", 2500); settle()
	local near = Core.tipLog()[1].name
	clock = clock + 1000
	trade("Arkadas", 90000); settle()
	print("  service off: after a portal=" .. tostring(near) .. " | long after=" .. tostring(Core.tipLog()[1].name))
	if near ~= "Yabanci" or Core.tipLog()[1].name ~= "Yabanci" then error("service off: a tip right after a portal counts, other gold does not") end
	UnitName, UnitExists, CheckInteractDistance, C_Map.GetBestMapForUnit, UnitIsVisible, GetMoney = names, exists, dist, maps, seen, money
	db.enabled, db.tipFirst, db.autoKick, db.blacklistAsk, db.kickDelay, db.blacklist = true, tipFirst, kick, ask, delay, {}
	StaticPopup_Show, StaticPopup_Hide = popup, hide
	Core.clear()
end

-- An open portal counts down under its own icon on the bar; the Portal window under the buttons makes room for it.
-- With the icon off the screen it is a line over the bar.
do
	clock = math.floor(clock) + 900 -- (halves: exact in any clock)
	Core.clear()
	local bar = _G.PortalForeverBar
	local og
	for _, b in ipairs(bar.rowButtons) do if b.slot.code == "OG" then og = b end end
	if not og then error("countdown: the bar should have an Orgrimmar button") end
	local visible, snap, tab = true, db.ui.chatSnap, db.chatTab
	bar.IsVisible, og.IsVisible = function() return visible end, function() return visible end
	db.chatTab = true
	Core.openChatTab()
	local win = _G.PortalForeverChat
	db.ui.chatSnap = "bottom"
	for i = 1, 9 do -- the closed portals of the scenarios before
		local t = _G["PortalForeverPortalTimer" .. (i == 1 and "" or i)]
		if t and t._shown then t._OnUpdate(t, 0.2) end
	end
	ns.UI.placeChat()
	local gap = win._pt[5]
	ns.UI.showPortalTimer("OG", 60)
	local f
	for i = 1, 9 do
		local t = _G["PortalForeverPortalTimer" .. (i == 1 and "" or i)]
		if t and t._shown and t.code == "OG" then f = t end
	end
	local first, under, room = f.text._text, f._pt[2] == og and f._pt[1] == "TOP", win._pt[5]
	clock = clock + 51.5
	f._OnUpdate(f, 0.2)
	local last = f.text._text
	visible = false
	f._OnUpdate(f, 0.2)
	local line, off = f.text._text, f._pt[2] ~= og and f.box._shown
	visible = true
	f._OnUpdate(f, 0.2)
	local again = f._pt[2] == og
	clock = clock + 9
	f._OnUpdate(f, 0.2)
	print("  countdown under the icon: " .. first .. " | " .. last .. " | bar hidden: " .. line .. " | window under the buttons: " .. gap .. " -> " .. room .. " -> " .. win._pt[5])
	if not under or first ~= "60s" or last ~= "8.5s" then error("countdown: it should count under the portal's icon") end
	if not (off and line == "8.5s" and again and not f.box._shown) then error("countdown: without the icon on screen it should bring its own: " .. line) end
	if room >= gap or win._pt[5] ~= gap then error("countdown: the Portal window under the buttons should make room while it counts") end
	bar.IsVisible, og.IsVisible = nil, nil
	db.ui.chatSnap, db.chatTab = snap, tab
	Core.clear()
end

-- The countdown behaves as the bar does: on its layer (under the windows; in front once the bar is clicked), next to the
-- small bar with an icon of its own, in the bar's size, and nowhere past the edge of the screen
do
	clock = clock + 900
	Core.clear()
	local bar = _G.PortalForeverBar
	local function timerOf(i) return _G["PortalForeverPortalTimer" .. (i == 1 and "" or i)] end
	for i = 1, 9 do if timerOf(i) and timerOf(i)._shown then timerOf(i)._OnUpdate(timerOf(i), 0.2) end end
	local tab, snap, shapes, foci, mini, full = db.chatTab, db.ui.chatSnap, db.ui.barMini, GetMouseFoci, bar.isMini, bar.full._shown
	local pw, ph = rawget(UIParent, "GetWidth"), rawget(UIParent, "GetHeight")
	UIParent.GetWidth, UIParent.GetHeight = function() return 1600 end, function() return 900 end
	local x, y, visible = 600, 400, true
	bar.IsVisible = function() return visible end
	bar.GetLeft, bar.GetBottom = function() return x end, function() return y end
	bar.GetTop = function(self) return y + self._h end
	for _, b in ipairs(bar.rowButtons) do b.IsVisible = function() return visible and not bar.isMini end end
	local win = _G.PortalForeverChat
	if win then win:Hide() end
	db.ui.chatSnap = false
	-- left, right, top and bottom of a countdown on the screen, from its one anchor
	local rects
	local function rect(f)
		local p = f._pt
		local point, to, rel, dx, dy = p[1], p[2], p[3], p[4], p[5]
		local l, r, b, t
		if to == bar then l, r, b, t = x, x + bar._w, y, y + bar._h
		elseif to == UIParent then l, r, b, t = 0, 1600, 0, 900
		elseif to == win then l, r, b, t = x, x + win._w, y + bar._h + 6, y + bar._h + 6 + win._h
		else -- a button of the bar, placed from the bar's top left corner
			l, t = x + to._pt[4], y + bar._h + to._pt[5]
			r, b = l + to._w, t - to._h
		end
		local ax = rel:find("LEFT") and l or rel:find("RIGHT") and r or (l + r) / 2
		local ay = rel:find("TOP") and t or rel:find("BOTTOM") and b or (t + b) / 2
		ax, ay = ax + dx, ay + dy
		local left = point:find("LEFT") and ax or point:find("RIGHT") and ax - f._w or ax - f._w / 2
		local top = point:find("TOP") and ay or point:find("BOTTOM") and ay + f._h or ay + f._h / 2
		return left, left + f._w, top, top - f._h
	end
	local function running()
		local out = {}
		for i = 1, 9 do local f = timerOf(i); if f and f._shown then out[#out + 1] = f end end
		return out
	end
	local function tick() clock = clock + 0.1; for _, f in ipairs(running()) do f._OnUpdate(f, 0.2) end end
	-- every countdown on the screen, none over another one, the small bar's icon or the Portal window
	local function check(what)
		tick()
		local list = running()
		rects = {}
		for i, f in ipairs(list) do
			local l, r, t, b = rect(f)
			if l < 0 or r > 1600 or b < 0 or t > 900 then
				error(string.format("countdown layout: %s: off the screen (%d %d %d %d)", what, l, r, t, b))
			end
			if not f.under then
				for _, o in ipairs(rects) do
					if l < o[2] and r > o[1] and b < o[3] and t > o[4] then error("countdown layout: " .. what .. ": two of them overlap") end
				end
				if bar.isMini and visible and l < x + bar._w - 13 and r > x + 13 and b < y + bar._h - 13 and t > y + 13 then
					error("countdown layout: " .. what .. ": over the small bar's icon")
				end
				if bar.isMini and visible and (t > y + bar._h + 6 or b < y - 6) then
					error("countdown layout: " .. what .. ": it would reach the Portal window on the bar")
				end
			end
			rects[#rects + 1] = { l, r, t, b }
		end
		return list[1]
	end
	local function strata() for _, f in ipairs(running()) do if f._strata ~= bar._strata then return "not the bar's" end end return running()[1]._strata end

	-- the small bar: an icon of its own and the short time, no city name
	db.enabled, db.ui.barMini = true, true
	ns.UI.applyShape(true)
	if not bar.isMini then error("countdown layout: the bar should be small") end
	ns.UI.showPortalTimer("OG", 60)
	local f = check("small bar")
	local text = f.text._text
	if not f.box._shown or f.under or not text:find("^%d+s$") then error("countdown layout: next to the small bar it is an icon and the seconds: " .. tostring(text)) end
	if f._pt[1] ~= "LEFT" or f._pt[2] ~= bar then error("countdown layout: it should be on the right of the small bar") end
	x = 0; check("small bar at the left edge")
	if f._pt[1] ~= "LEFT" then error("countdown layout: at the left edge it stays on the right of the bar") end
	x = 1600 - bar._w; check("small bar dragged to the right edge")
	if f._pt[1] ~= "RIGHT" then error("countdown layout: with no room on the right it should go to the left of the bar") end
	-- the top and the bottom edge, and more portals than fit beside it in one column
	for i, code in ipairs({ "UC", "TB", "SW", "IF" }) do
		ns.UI.showPortalTimer(code, 60)
		for _, at in ipairs({ { 0, 0 }, { 0, 900 - bar._h }, { 1600 - bar._w, 0 }, { 1600 - bar._w, 900 - bar._h }, { 700, 400 } }) do
			x, y = at[1], at[2]
			check((i + 1) .. " portals, small bar at " .. x .. "," .. y)
		end
	end
	-- the bar's sizes
	local sizes = {}
	for _, size in ipairs({ "large", "medium", "small" }) do
		ns.UI.setBarSize(size)
		x, y = 1600 - bar._w, 0; check(size .. " size")
		sizes[#sizes + 1] = f._h .. "/" .. f.box._w
	end
	ns.UI.setBarSize("large")
	if sizes[1] == sizes[2] or sizes[2] == sizes[3] then error("countdown layout: it should take the bar's size: " .. table.concat(sizes, " ")) end
	-- the last ten seconds
	x, y = 600, 400
	clock = clock + 51; tick()
	local last = f.text._text
	if not last:find("^%d%.%ds$") then error("countdown layout: the last ten seconds in tenths: " .. last) end
	clock = clock + 20; tick()
	if #running() ~= 0 then error("countdown layout: closed portals should go") end

	-- the whole bar: under the icon; with no room there, over the bar
	db.ui.barMini = nil
	ns.UI.applyShape(true)
	ns.UI.showPortalTimer("OG", 60); ns.UI.showPortalTimer("TB", 60)
	f = check("whole bar")
	if not f.under or f.box._shown then error("countdown layout: on the whole bar it counts under the icon") end
	y = 0; check("whole bar at the bottom edge")
	if f.under or f._pt[1] ~= "BOTTOM" or f._pt[2] ~= bar then error("countdown layout: with no room under the buttons it should go over the bar") end
	y = 900 - bar._h; check("whole bar at the top edge")
	if not f.under then error("countdown layout: at the top edge it counts under the icon") end

	-- layers: the bar's, also after a click on the bar, on a countdown, and elsewhere
	x, y = 600, 400; tick()
	local low = strata()
	local under = nil
	GetMouseFoci = function() return { under } end
	local function click(on) under = on; bar.clicks._OnEvent(bar.clicks, "GLOBAL_MOUSE_DOWN"); return strata() end
	local onBar, away, onTimer, again = click(bar), click(UIParent), click(f), click(UIParent)
	visible = false; tick()
	local hidden = running()[1]._strata
	check("bar hidden")
	visible = true; tick()
	print("  countdown layout: " .. text .. " ... " .. last .. " | sizes " .. table.concat(sizes, " ") .. " | layers " .. table.concat({ low, onBar, away, onTimer, again, hidden }, " "))
	if low ~= "LOW" or onBar ~= "HIGH" or away ~= "LOW" or onTimer ~= "HIGH" or again ~= "LOW" or hidden ~= "LOW" then
		error("countdown layout: it should be on the bar's layer")
	end
	clock = clock + 70; tick()
	for _, b in ipairs(bar.rowButtons) do b.IsVisible = nil end
	for _, k in ipairs({ "IsVisible", "GetLeft", "GetBottom", "GetTop" }) do bar[k] = nil end
	UIParent.GetWidth, UIParent.GetHeight, GetMouseFoci = pw, ph, foci
	db.chatTab, db.ui.chatSnap, db.ui.barMini = tab, snap, shapes
	ns.UI.applyShape(true)
	Core.clear()
end

-- In combat the Portal window and the countdowns hide with the bar; customers' whispers are in the game's chat then
do
	local holder, tab, combat, hide, keep = _G.PortalForeverCombatHolder, db.chatTab, InCombatLockdown, db.hideInCombat, db.chatKeep
	db.chatTab, db.enabled, db.hideInCombat, db.chatKeep = true, true, true, false
	Core.openChatTab()
	if _G.PortalForeverChat._parent ~= holder or _G.PortalForeverPortalTimer._parent ~= holder then
		error("combat hide: the Portal window and the countdowns should sit in the holder")
	end
	local line = 7700
	local function hidden()
		line = line + 1
		return chatFilters.CHAT_MSG_WHISPER({}, "CHAT_MSG_WHISPER", "wtb port to tb", "Savasta", nil, nil, nil, nil, nil, nil, nil, nil, line) and true or false
	end
	local calm = hidden()
	InCombatLockdown = function() return true end
	local fight = hidden()
	db.hideInCombat = false
	local shown = hidden()
	InCombatLockdown = combat
	print("  whisper kept out of the game's chat: calm=" .. tostring(calm) .. " combat=" .. tostring(fight) .. " combat with hiding off=" .. tostring(shown))
	if not calm or fight or not shown then error("combat hide: a whisper should be in the game's chat while the Portal window is hidden") end
	db.chatTab, db.hideInCombat, db.chatKeep = tab, hide, keep
	Core.openChatTab()
	Core.clear()
end

-- Travel (WoW Forever): search a zone, ask one player, get invited, use the scroll, accept the summon, arrive, leave
do
	clock = clock + 5000
	Core.clear()
	local Travel, UI = ns.Travel, ns.UI
	local event = function(...) handlers.frame._OnEvent(nil, ...) end
	local function settle() local list = timers; timers = {}; for _, f in ipairs(list) do pcall(f) end end
	local saved = { IsInGroup = IsInGroup, UnitName = UnitName, UnitExists = UnitExists, map = C_Map.GetBestMapForUnit, info = C_Map.GetMapInfo,
		dist = CheckInteractDistance, visible = UnitIsVisible, count = GetItemCount, resting = IsResting, time = time, enabled = db.enabled }
	settle()
	for i = #sent, 1, -1 do sent[i] = nil end
	local wall = 1000000
	time = function() return wall end
	local grouped, theirMap, myMap, scrolls, rest, near = false, 1444, 1454, 3, true, false
	IsInGroup = function() return grouped end
	UnitName = function(u) if u == "player" then return "Mage" end if u == "party1" and grouped then return "Yolcu", "Dost" end end
	UnitExists = function(u) return u == "party1" and grouped end
	UnitIsVisible = function() return near end
	CheckInteractDistance = function() return near end
	C_Map.GetBestMapForUnit = function(u) return u == "player" and myMap or theirMap end
	C_Map.GetMapInfo = function(id) for _, z in ipairs(ns.TRAVEL_ZONES) do if z.map == id then return { name = z.name } end end end
	IsResting = function() return rest end
	if db.items[ns.SCROLL_NAME] ~= 213548 then error("travel: the scroll should be known by its ID in every language") end
	bagItems = { 213548 }
	C_Container.GetContainerItemInfo = function() return { stackCount = scrolls } end
	GetItemCount = function(id) if id == 213548 then return scrolls end return saved.count(id) end
	db.enabled = false -- a journey works with the service off too

	-- the zone list: our side only (Horde here), and one by the start of its name or its inn town
	local names = {}
	for _, z in ipairs(Travel.zones()) do names[z.name] = true end
	if names["Elwynn Forest"] or not (names["Durotar"] and names["Feralas"]) then error("travel: the zones should be our faction's") end
	if Travel.findZone("feral").map ~= 1444 or Travel.findZone("gadget").map ~= 1446 or Travel.findZone("xyz") then error("travel: a zone by a part of its name") end

	-- the search: the zone's text and map; the game's own list does not hear the answer
	local asked, toUi, listens = {}, nil, true
	LFGWhoListFrame = { IsEventRegistered = function() return listens end, IsVisible = function() return false end,
		UnregisterEvent = function() listens = false end, RegisterEvent = function() listens = true end }
	local found = {
		{ fullName = "Uzak Biri", level = 44, classStr = "Hunter", filename = "HUNTER", raceStr = "Orc", area = "Gordunni Outpost" },
		{ fullName = "Yolcu Dost", level = 45, classStr = "Druid", filename = "DRUID", raceStr = "Tauren", area = "Camp Mojache" },
		{ fullName = "Mage", level = 60, classStr = "Mage", filename = "MAGE", raceStr = "Troll", area = "Camp Mojache" },
		{ fullName = "Diger Dost", level = 46, classStr = "Priest", filename = "PRIEST", raceStr = "Troll", area = "Camp Mojache" },
		{ fullName = "Susturulan", level = 46, classStr = "Priest", filename = "PRIEST", raceStr = "Troll", area = "Camp Mojache" },
	}
	C_FriendList = { SetWhoToUi = function(v) toUi = v end, GetNumWhoResults = function() return #found, #found end,
		GetWhoInfo = function(i) return found[i] end,
		SendWho = function(text, origin, filters) asked[#asked + 1] = { text = text, map = filters and filters.uiMapIDs[1] } end }
	db.ignore["susturulan"] = true
	SlashCmdList.PORTALFOREVER("go feralas")
	local win = _G.PortalForeverTravel
	if not win._shown then error("travel: /pf go should open the window") end
	print("  travel search: " .. tostring(asked[1] and asked[1].text) .. " map " .. tostring(asked[1] and asked[1].map) .. " | list muted=" .. tostring(not listens))
	if #asked ~= 1 or asked[1].text ~= 'z-"Feralas"' or asked[1].map ~= 1444 or listens or toUi ~= true then error("travel: the search should go out quietly") end
	Travel.search(Travel.findZone("tanaris"))
	if #asked ~= 1 then error("travel: no second search within the pause") end
	event("WHO_LIST_UPDATE")
	if listens then error("travel: the game's list should come back only on the next frame") end
	settle()
	if not listens or toUi ~= false then error("travel: the game's own list should work again") end
	local rows = Travel.rows
	print("  travel found: " .. rows[1].short .. " / " .. rows[2].short .. " | in an inn town " .. Travel.inns .. ", elsewhere " .. tostring(Travel.away))
	if #rows ~= 2 or rows[1].short ~= "Yolcu Dost" or rows[2].short ~= "Diger Dost" or Travel.inns ~= 2 or Travel.away ~= 1 then
		error("travel: only who stands in an inn town is listed; not us, nobody ignored")
	end
	-- somebody else's search is not ours
	event("WHO_LIST_UPDATE")
	if Travel.rows ~= rows then error("travel: an answer we did not ask for should be left alone") end

	-- the whisper: one per click, one per player, a pause between two
	local function whispers() local n = 0; for _, m in ipairs(sent) do if m:find("^WHISPER") then n = n + 1 end end return n end
	grouped = true
	if Travel.ask(rows[1]) then error("travel: in a group nobody can invite us") end
	grouped, scrolls = false, 0
	if Travel.ask(rows[1]) then error("travel: without a scroll nobody should be asked") end
	scrolls = 3
	Travel.ask(rows[1]); Travel.ask(rows[1]); Travel.ask(rows[2])
	settle()
	print("  travel whisper: " .. tostring(sent[#sent]))
	if whispers() ~= 1 or not sent[#sent]:find("WHISPER Yolcu Dost: Hi Yolcu! Are you resting at Camp Mojache in Feralas?", 1, true) then
		error("travel: one click, one whisper, with the place in it")
	end
	if not Travel.askText({ name = "Uzak Biri", first = "Uzak", short = "Uzak Biri", zone = "Feralas", inn = false }):find("an inn in Feralas", 1, true) then
		error("travel: outside a known inn town the whisper asks for an inn")
	end
	clock = clock + 10; wall = wall + 600
	if Travel.ask(rows[1]) or Travel.rowState(rows[1]) ~= "asked" then error("travel: the same player should not be asked again soon") end

	-- their answer is no customer's request, also with the service on; after it we may invite them
	db.enabled = true
	if Travel.invite(rows[1].key) then error("travel: no invite before an answer") end
	event("CHAT_MSG_WHISPER", "sure, inv", "Yolcu Dost")
	local row = win and Travel.rowState(rows[1])
	local queued = #Core.queue
	settle()
	print("  travel answer: queue=" .. queued .. " button=" .. row .. " whispers=" .. whispers())
	if queued ~= 0 or row ~= "invite" or whispers() ~= 1 then error("travel: an answer is not a request") end
	db.enabled = false

	-- our own invite: once a minute at most
	local invited, invite = 0, C_PartyInfo and C_PartyInfo.InviteUnit
	C_PartyInfo = C_PartyInfo or {}
	C_PartyInfo.InviteUnit = function() invited = invited + 1 end
	Travel.invite(rows[1].key); Travel.invite(rows[1].key)
	C_PartyInfo.InviteUnit = invite
	if invited ~= 1 or Travel.rowState(rows[1]) ~= "invited" then error("travel: one invite a minute at most") end

	-- in their group: rest, then the scroll on them
	event("PARTY_INVITE_REQUEST", "Yolcu Dost")
	grouped, rest = true, false
	event("GROUP_ROSTER_UPDATE")
	show("travel, not resting")
	if Core.nextAction().kind ~= "idle" then error("travel: no scroll while we do not rest") end
	rest = true
	-- the same zone is not "there": the scroll is still offered
	myMap = 1444
	if Core.nextAction().kind ~= "item" then error("travel: in the same zone, but not with them") end
	myMap = 1454
	-- a customer with the same first name is not who we asked; who we asked is a customer once in the queue
	local name = UnitName
	UnitName = function(u) if u == "party1" then return "Yolcu", "Baska" end return name(u) end
	if Travel.step() then error("travel: a namesake is not who we asked") end
	UnitName = name
	Core.queue[1] = { key = "yolcu dost", first = "yolcu", short = "Yolcu Dost", state = "grouped" }
	if Travel.step() then error("travel: a customer is served, not travelled to") end
	Core.queue[1] = nil
	UI.applyAction()
	local btn = _G.PortalForeverTravelActionButton
	print("  travel key: " .. tostring(btn["@type"]) .. " " .. tostring(btn["@item"]) .. " @" .. tostring(btn["@unit"]))
	if btn["@type"] ~= "item" or btn["@item"] ~= "item:213548" or btn["@unit"] ~= "party1" then error("travel: the key should use the scroll on them") end
	if _G.PortalForeverActionButton["@item"] ~= "item:213548" then error("travel: the bar's key should do the same") end

	-- a target who does not rest: the spell "succeeds", an error comes, no summon
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SCROLL_SPELL)
	if Core.nextAction().kind ~= "idle" then error("travel: no second scroll while the game's answer is on its way") end
	event("UI_ERROR_MESSAGE", 50, "Invalid target")
	if not Travel.note:find("inside the inn", 1, true) or Core.nextAction().kind ~= "item" then error("travel: a failed scroll should say why and be offered again") end
	-- a warlock's summon is the player's to answer
	clock = clock + 60
	event("CONFIRM_SUMMON", 0, false)
	if Core.nextAction().kind == "summon" then error("travel: not our summon") end
	-- the question may come before the cast's own event: the press is enough
	UI.applyAction()
	btn._PostClick(btn, "LeftButton", true)
	btn._PostClick(btn, "LeftButton", false)
	event("CONFIRM_SUMMON", 0, false)
	if Core.nextAction().kind ~= "summon" then error("travel: the question right after our press is ours") end
	event("CANCEL_SUMMON")
	if Core.nextAction().kind ~= "item" then error("travel: the question is gone, the scroll is offered again") end
	-- ours: the next press accepts it, and the second click of that press does not use another scroll
	local confirmed, closed = 0, nil
	C_SummonInfo = { ConfirmSummon = function() confirmed = confirmed + 1 end }
	StaticPopup_Hide = function(which) closed = which end
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SCROLL_SPELL)
	event("CONFIRM_SUMMON", 0, false)
	UI.applyAction()
	show("travel, summon")
	if Core.nextAction().kind ~= "summon" or btn["@type"] ~= nil then error("travel: the summon should be the next step") end
	-- where the game allows no teleport the yes would be lost: it waits
	PlayerCanTeleport = function() return false end
	Travel.acceptSummon()
	if confirmed ~= 0 or Core.nextAction().kind ~= "idle" then error("travel: no yes while it would be lost") end
	PlayerCanTeleport = nil
	UI.applyAction()
	btn._PostClick(btn, "LeftButton", true)
	local second = btn["@type"]
	btn._PostClick(btn, "LeftButton", false)
	print("  travel accept: confirmed " .. confirmed .. " popup " .. tostring(closed) .. " then " .. tostring(second))
	if confirmed ~= 1 or closed ~= "CONFIRM_SUMMON" or second ~= nil then error("travel: one press, one accept, no second scroll") end

	-- there: one thank-you, a portal of ours makes no customer of the host, the next press leaves the group
	clock = clock + 8
	myMap = 1444 -- not in sight: another layer
	event("LOADING_SCREEN_DISABLED")
	settle(); settle()
	print("  travel thanks: " .. tostring(sent[#sent]))
	if whispers() ~= 2 or not sent[#sent]:find("Thank you", 1, true) then error("travel: one thank-you on arrival") end
	db.enabled = true
	Core.addPortalMembers("OG")
	if #Core.queue ~= 0 then error("travel: the host is no customer") end
	local left = 0
	C_PartyInfo = C_PartyInfo or {}
	C_PartyInfo.LeaveParty = function() left = left + 1; grouped = false end
	UI.applyAction()
	show("travel, there")
	if Core.nextAction().kind ~= "leave" then error("travel: leaving the group should be offered") end
	btn._PostClick(btn, "LeftButton", true); btn._PostClick(btn, "LeftButton", false)
	clock = clock + 2
	if left ~= 1 or (Core.nextAction().travel) then error("travel: one press leaves, and the journey is over") end
	-- and now they may become a customer like anybody
	if Travel.expects("Yolcu Dost") then error("travel: after the journey their whispers are read as usual") end

	-- an hour later they may be asked again; the game's own pause between searches is kept
	wall = wall + 3600
	if Travel.rowState(rows[1]) ~= "ask" then error("travel: an hour later the player may be asked again") end
	WHO_COOLDOWN = "You must wait %d seconds before searching again."
	Travel.search(Travel.findZone("tanaris"))
	event("CHAT_MSG_SYSTEM", "You must wait 12 seconds before searching again.")
	settle()
	print("  travel pause: " .. Travel.searchWait() .. " s, searching " .. tostring(Travel.searching()) .. ", list listens " .. tostring(listens))
	if Travel.searching() or Travel.searchWait() ~= 12 or not listens then error("travel: the game's pause between searches should be kept") end
	-- not online
	clock = clock + 20
	Travel.search(Travel.findZone("feralas")); event("WHO_LIST_UPDATE"); settle()
	Travel.ask(Travel.rows[2]); settle()
	event("CHAT_MSG_SYSTEM", "No player named 'Diger Dost' is currently playing.")
	if Travel.expects("Diger Dost") or not Travel.note:find("not online", 1, true) then error("travel: an offline player should be said") end
	UI.travelRefresh()
	-- the scroll did not reach two players in an inn town and never one: the town goes, and the zone with its last town
	do
		-- the trip to Yolcu Dost above reached Camp Mojache: a town reached once keeps its inn
		local reached = db.travel.places["feralas/camp mojache"]
		if not (reached and reached.ok) then error("travel: a town the scroll reached should be marked") end
		db.travel.places = {}
		wall = wall + 7200; clock = clock + 10
		local fails, first = 0, nil
		for _, r in ipairs(Travel.rows) do
			if Travel.ask(r) then
				Travel.pressed(true, r.key)
				event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SCROLL_SPELL)
				Travel.onError("Invalid target")
				fails = fails + 1
				if fails == 1 then first = Travel.placeOff("Feralas", "Camp Mojache") end
				clock = clock + 6
			end
		end
		local listed = false
		for _, z in ipairs(Travel.zones()) do if z.name == "Feralas" then listed = true end end
		local off = Travel.placeOff("Feralas", "Camp Mojache")
		print("  travel, no inn: " .. fails .. " failed, off after one " .. tostring(first) .. ", after two " .. tostring(off)
			.. ", Feralas listed " .. tostring(listed) .. " | " .. tostring(Travel.note))
		if fails ~= 2 or first or not off or listed or not Travel.note:find("Camp Mojache", 1, true) then
			error("travel: a town the scroll did not reach twice should go")
		end
		-- a stuck customer's scroll teaches nothing about the towns of a journey
		db.travel.places = {}
		Travel.pressed(false)
		event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SCROLL_SPELL)
		Travel.onError("Invalid target")
		if next(db.travel.places) then error("travel: a customer's scroll should not mark a town") end
		clock = clock + 10
	end
	-- the player's own search while ours is on its way: the answer is theirs
	clock = clock + 20
	Travel.search(Travel.findZone("tanaris"))
	C_FriendList.SendWho("n-Ali", 1)
	settle()
	event("WHO_LIST_UPDATE")
	if Travel.searching() or #Travel.rows ~= 0 or not listens then error("travel: the player's own search should be left alone") end
	-- no answer: said, and a new search is allowed
	clock = clock + 20
	Travel.search(Travel.findZone("tanaris"))
	clock = clock + 5.9
	settle()
	if Travel.searching() or not Travel.note or not Travel.search(Travel.findZone("feralas")) then error("travel: after no answer a new search should be allowed") end
	event("WHO_LIST_UPDATE"); settle()
	if not listens then error("travel: the game's list should listen again") end
	-- a yes in the game's own popup: the loading screen ends the step
	event("UNIT_SPELLCAST_SUCCEEDED", "player", "cast", ns.SCROLL_SPELL)
	event("CONFIRM_SUMMON", 0, false)
	if Core.nextAction().kind ~= "summon" then error("travel: the summon should be offered") end
	event("LOADING_SCREEN_DISABLED")
	clock = clock + 5
	if Travel.step() then error("travel: after the trip nothing should be left to accept") end
	-- a fight closes the window, its end opens it again
	event("PLAYER_REGEN_DISABLED")
	if win._shown then error("travel: the window should close when a fight starts") end
	clock = clock + 1
	event("PLAYER_REGEN_ENABLED"); settle()
	if not win._shown then error("travel: the window should come back after the fight") end
	-- in combat the window (a secure button in it) is left alone
	local combat = InCombatLockdown
	local calls = #combatCalls
	InCombatLockdown = function() return true end
	UI.travelToggle(); UI.refresh()
	InCombatLockdown = combat
	if #combatCalls ~= calls or not win._shown then error("travel: nothing secure may move in combat: " .. tostring(combatCalls[#combatCalls])) end
	UI.travelToggle()

	-- a no is for good, and shared with the portal side; at most ten players an hour, also after a /reload
	do
		clock = clock + 100; wall = wall + 4000
		grouped, rest, scrolls = false, true, 3
		local function search(list)
			found = list
			clock = clock + 20
			Travel.search(Travel.findZone("feralas")); event("WHO_LIST_UPDATE"); settle()
		end
		local function who(name) return { fullName = name, level = 45, classStr = "Druid", filename = "DRUID", raceStr = "Tauren", area = "Camp Mojache" } end
		local function rowOf(name) for _, r in ipairs(Travel.rows) do if r.name == name then return r end end end
		local function ask(name) clock = clock + 10; local ok = Travel.ask(rowOf(name)); settle(); return ok end
		local inv, calls = C_PartyInfo.InviteUnit, 0
		C_PartyInfo.InviteUnit = function() calls = calls + 1 end
		for i, text in ipairs({ "stop", "no", "dont whisper me", "sorry im busy", "cant, in a raid", "no thanks", "are you a bot?", "hayır", "np no thanks", "nah im ok", "no im ok thx", "no its ok", "nvm ok", "nope, k bye", "no sec", "i already have one, ok?", "not going to inv", "ok no", "nah sorry im about to invite my friend" }) do
			local name = "Istemez" .. string.char(96 + i)
			db.travel.asked = {}
			search({ who(name), who("Kalan") })
			if not ask(name) then error("travel no: should be asked: " .. tostring(Travel.note)) end
			event("CHAT_MSG_WHISPER", text, name)
			if rowOf(name) or not rowOf("Kalan") then error("travel no: '" .. text .. "' leaves the list, the others stay") end
			if Travel.invite(name:lower()) or calls > 0 then error("travel no: no invite after '" .. text .. "'") end
			wall = wall + 90000 -- the next day
			search({ who(name), who("Kalan") })
			if rowOf(name) then error("travel no: '" .. text .. "' is not found again") end
			if not Travel.whyNot({ key = name:lower(), name = name, short = name }) then error("travel no: never asked again after '" .. text .. "'") end
		end
		-- what is no no
		for i, text in ipairs({ "sure, inv", "no problem", "sorry was afk, inv sent", "i dont know how, inv me", "ok sec", "all good, inv sent", "no need to pay, inv sent", "im already there, inv", "ok but no more than 5 min", "sure, im good with that", "yeah all good", "no problem, sec" }) do
			local name = "Evet" .. string.char(96 + i)
			db.travel.asked = {}
			search({ who(name) })
			ask(name)
			event("CHAT_MSG_WHISPER", text, name)
			if not rowOf(name) or Travel.rowState(rowOf(name)) ~= "invite" then error("travel no: '" .. text .. "' is no no") end
		end
		-- the answer comes late (the list of who may still invite us is over, or a /reload)
		db.travel.asked = {}
		search({ who("Gecikmis") }); ask("Gecikmis")
		clock = clock + 1000; wall = wall + 1000
		event("CHAT_MSG_WHISPER", "stop whispering me", "Gecikmis")
		if rowOf("Gecikmis") or not Core.saidNo("gecikmis") then error("travel no: a late one counts") end
		-- said to the portal side: not asked for a journey
		Core.hold("portalci", "refused"); wall = wall + 90000
		db.ignore["portalci"] = nil
		C_FriendList.IsIgnored = function(n) return n == "Oyunda" end
		search({ who("Portalci"), who("Oyunda"), who("Temiz") })
		if rowOf("Portalci") or rowOf("Oyunda") or not rowOf("Temiz") then error("travel no: who said stop to an invite, and the game's ignore list") end
		C_FriendList.IsIgnored = nil
		-- ten an hour
		db.travel.asked = {}
		local list = {}
		for i = 1, 12 do list[i] = who("Kisi" .. string.char(96 + i)) end
		search(list)
		for i = 1, 10 do
			if not ask(list[i].fullName) then error("travel limit: number " .. i .. ": " .. tostring(Travel.note)) end
			wall = wall + 60
		end
		if ask(list[11].fullName) or not Travel.note:find("At most 10 players", 1, true) or not Travel.note:find("50 min", 1, true) then error("travel limit: " .. tostring(Travel.note)) end
		UI.travelRefresh()
		Travel.init() -- a login
		if Travel.askedInHour() ~= 10 or not Travel.whyNot({ key = "", short = "" }) then error("travel limit: kept over a login") end
		wall = wall + 3000
		if not ask(list[11].fullName) then error("travel limit: free again after the hour: " .. tostring(Travel.note)) end
		if ask(list[12].fullName) then error("travel limit: one place only") end
		print("  travel: a no is for good, 10 players an hour: " .. Travel.note)
		C_PartyInfo.InviteUnit = inv
		db.travel.asked, db.refused = {}, {}
		for k in pairs(db.holds) do db.holds[k] = nil end
	end

	IsInGroup, UnitName, UnitExists, C_Map.GetBestMapForUnit, C_Map.GetMapInfo = saved.IsInGroup, saved.UnitName, saved.UnitExists, saved.map, saved.info
	CheckInteractDistance, UnitIsVisible, GetItemCount, IsResting, time = saved.dist, saved.visible, saved.count, saved.resting, saved.time
	db.enabled, bagItems, LFGWhoListFrame, db.ignore["susturulan"] = saved.enabled, nil, nil, nil
	C_PartyInfo.LeaveParty = nil
	Core.clear()
end

-- No invite after invite: who declined, or says they are in another city, is not invited by itself again (reported on
-- CurseForge: one player got three invites in a row, writing each time where they were, and took the mage for a bot).
-- Every way to InviteUnit is walked here: the check is inside Core's one invite function.
do
	local event = function(...) handlers.frame._OnEvent(nil, ...) end
	local saved = { party = C_PartyInfo, invite = InviteUnit, group = IsInGroup, exists = UnitExists, name = UnitName, map = C_Map.GetBestMapForUnit,
		zone = GetRealZoneText, auto = db.autoInvite, enabled = db.enabled, remote = db.remoteOn, leader = UnitIsGroupLeader, members = GetNumGroupMembers,
		time = time, whisper = db.autoWhisper, near = CheckInteractDistance, visible = UnitIsVisible, frame = handlers.frame, tick = handlers.tick }
	local invites, grouped, members = {}, false, {}
	C_PartyInfo = nil
	InviteUnit = function(n) invites[#invites + 1] = n end
	IsInGroup = function() return grouped end
	GetNumGroupMembers = function() return grouped and #members + 1 or 0 end
	local function member(u) return members[tonumber(tostring(u):match("^party(%d)$") or 0)] end
	UnitExists = function(u) return member(u) ~= nil end
	UnitName = function(u) if u == "player" then return "Mage" end return member(u) end
	UnitIsGroupLeader = function() return true end
	C_Map.GetBestMapForUnit = function() return nil end
	GetRealZoneText = function() return "Undercity" end
	time = function() return 5000000 + math.floor(clock) end
	db.autoInvite, db.enabled, db.autoWhisper = true, true, true
	db.declineWait = 30 -- the rules of a held player are walked with the longest wait first; the default one: 17
	if Core.currentCity() ~= "UC" then error("invites: the scenario should stand in Undercity") end
	-- every timer due: the invite whisper (1.5 s) and the whisper queue
	local function settle()
		for _ = 1, 40 do
			local due = {}
			while #timers > 0 do due[#due + 1] = table.remove(timers, 1) end
			if #due == 0 then return end
			for _, f in ipairs(due) do f() end
		end
	end
	local function reset()
		grouped, members = false, {}
		Core.clear(); settle()
		clock = clock + 4000
		invites = {}
		for i = #sent, 1, -1 do sent[i] = nil end
	end
	local function trade(text, who) event("CHAT_MSG_CHANNEL", text, who, nil, "2. Trade - City", nil, nil, 2, nil, "Trade - City") end
	local function whisper(text, who) event("CHAT_MSG_WHISPER", text, who) end
	local function decline(who) event("CHAT_MSG_SYSTEM", who .. " declines your group invitation.") end
	local function joins(...) grouped, members = true, { ... }; Core.onRoster() end
	local function groupEnds() grouped, members = false, {}; Core.onRoster() end
	local function wait(seconds) for _ = 1, seconds / 5 do clock = clock + 5; handlers.tick() end end
	local function whispers(who)
		local n = 0
		for _, s in ipairs(sent) do if s:find("WHISPER " .. who .. ":", 1, true) then n = n + 1 end end
		return n
	end
	local function logged(text)
		for i = #db.log, math.max(1, #db.log - 12), -1 do if db.log[i]:find(text, 1, true) then return true end end
		return false
	end
	-- n invites so far, and not one whisper more than invites (the invite whisper goes with an invite only)
	local function expect(n, what)
		settle()
		local w = 0
		for _, s in ipairs(sent) do if s:find("^WHISPER") then w = w + 1 end end
		print("  invites: " .. #invites .. " of " .. n .. ", whispers: " .. w .. ": " .. what)
		if #invites ~= n then error("invites: " .. what .. ": " .. #invites .. " instead of " .. n) end
		if w > n then error("invites: " .. what .. ": a whisper went out with no invite: " .. tostring(sent[#sent])) end
	end
	local function row(who, held, what)
		local e = Core.findByName(who)
		local why = e and Core.held(e)
		if not e or why ~= held then error("invites: " .. what .. ": the row should stay, held: " .. tostring(held) .. ", is " .. tostring(why)) end
		return e
	end
	-- what the first row of the queue says (the rows are a local of UI.lua)
	local function label()
		local main = _G.PortalForeverMain
		main:Show(); main.pages[1]._shown = true
		local seen = {}
		local function find(fn, depth)
			if seen[fn] or depth > 4 then return nil end
			seen[fn] = true
			for i = 1, 255 do
				local name, v = debug.getupvalue(fn, i)
				if not name then return nil end
				if name == "rows" and type(v) == "table" and type(v[1]) == "table" and rawget(v[1], "inv") then return v end
				local r = type(v) == "function" and find(v, depth + 1)
				if r then return r end
			end
		end
		ns.UI.refresh()
		local text = tostring(find(ns.UI.refresh, 1)[1].state._text)
		main:Hide()
		return text
	end
	local function says(text, what) if not label():find(text, 1, true) then error("invites: " .. what .. ": the row should say " .. text .. ", says " .. label()) end end

	-- 1. the row that is there: whispers and Trade after a decline
	reset()
	trade("WTB port to TB", "Redci")
	expect(1, "the first request")
	decline("Redci")
	row("Redci", "declined", "after a decline"); says("Declined", "after a decline")
	for _ = 1, 3 do clock = clock + 10; whisper("i want a port to TB", "Redci"); decline("Redci") end
	expect(1, "whispers after a decline")
	if not logged("Not invited by itself") or not logged("declined the invite") then error("invites: the log should say why") end
	clock = clock + 135
	trade("WTB port to TB", "Redci")
	expect(1, "Trade again after a decline")
	-- 2. every roster change, and the service switched off and on
	Core.onRoster(); joins("Baska"); groupEnds(); Core.setEnabled(false); Core.setEnabled(true)
	expect(1, "roster changes and the service switched on again")
	-- 3. the row taken off, or run out (10 minutes), and a new one
	Core.clear(); clock = clock + 130
	trade("WTB port to TB", "Redci")
	row("Redci", "declined", "a new row of who declined")
	expect(1, "a new row after a decline")
	wait(605)
	if not Core.findByName("Redci") then error("invites: who declined keeps the row with its Invite button until the wait is over") end
	whisper("port to tb pls", "Redci")
	row("Redci", "declined", "a row that stayed")
	expect(1, "a row that stayed")
	-- 4. words that are no wish for an invite
	for _, text in ipairs({ "dont invite me", "why do you invite me", "stop inv me", "you inv me again", "what is this invite", "no inv", "are you a bot? port to tb" }) do
		whisper(text, "Redci")
	end
	expect(1, "lines with 'invite' that ask for none")
	-- 5. the mage's own click goes through; a new no counts over it
	Core.invite(Core.findByName("Redci"))
	expect(2, "the Invite button")
	decline("Redci"); whisper("port to tb", "Redci"); Core.onRoster()
	expect(2, "declined after the Invite button")
	-- 6. asking for the invite in so many words
	whisper("inv pls", "Redci")
	expect(2, "asking with 'inv', after two invites")
	row("Redci", "limit", "asking with 'inv', after two invites"); says("Invited twice", "two invites")
	Core.forgetSent("redci") -- what a tip of theirs does
	whisper("inv pls", "Redci")
	expect(3, "asking with 'inv'")
	row("Redci", nil, "asking with 'inv'")
	decline("Redci"); whisper("port to tb", "Redci")
	expect(3, "declined again after 'inv'")
	clock = clock + 1801
	Core.clear()
	trade("WTB port to TB", "Redci")
	expect(4, "half an hour after the last decline")

	-- one click, one invite: no answer to it, or "already in a group", and the hold is as it was
	reset()
	trade("WTB port to TB", "Tikla"); decline("Tikla"); Core.invite(Core.findByName("Tikla"))
	expect(2, "the Invite button once more")
	whisper("port to tb", "Tikla"); clock = clock + 20; whisper("port to tb", "Tikla"); wait(95)
	trade("WTB port to TB", "Tikla"); whisper("port to tb", "Tikla"); clock = clock + 130; trade("WTB port to TB", "Tikla")
	row("Tikla", "declined", "after an unanswered click")
	expect(2, "a click on Invite with no answer, then new requests")

	-- 7. no answer for 90 seconds: the row goes; the decline that comes late, with no row, counts
	reset()
	trade("WTB port to TB", "Gec")
	wait(95)
	if Core.findByName("Gec") then error("invites: an unanswered invite should run out") end
	decline("Gec"); clock = clock + 60
	trade("WTB port to TB", "Gec"); whisper("port to tb", "Gec")
	row("Gec", "declined", "a decline with no row")
	expect(1, "a late decline, then a new request")
	-- asking what the invite was is no new request for one
	reset()
	trade("WTB port to TB", "Soran"); wait(95)
	whisper("what was that invite", "Soran")
	row("Soran", "unsure", "a question about the invite"); says("Not sure", "a question about the invite")
	expect(1, "a question about the invite")
	-- "stop" after an unanswered one, no row left
	reset()
	trade("WTB port to TB", "Kizgin"); wait(95)
	whisper("stop", "Kizgin"); clock = clock + 60
	trade("WTB port to TB", "Kizgin")
	expect(1, "'stop' with no row, then a new request")

	-- 8. waiting for room in a full group, or in someone else's group, then a no or another city
	for i, text in ipairs({ "nvm got one", "im in org", "im in gadgetzan", "not in uc yet" }) do
		reset()
		local who = "Bekleyen" .. ("abcd"):sub(i, i)
		joins("Bir", "Iki", "Uc", "Dort")
		for s = #sent, 1, -1 do sent[s] = nil end
		trade("WTB port to TB", who)
		if Core.findByName(who).state ~= "waiting" then error("invites: should wait for room") end
		settle(); for s = #sent, 1, -1 do sent[s] = nil end -- "the group is full" was said
		whisper(text, who)
		joins("Bir"); groupEnds()
		expect(0, "waiting, then '" .. text .. "'")
	end
	reset()
	UnitIsGroupLeader = function() return false end
	joins("Lider")
	trade("WTB port to TB", "Bekleyen"); whisper("im in org", "Bekleyen")
	UnitIsGroupLeader = function() return true end
	groupEnds()
	expect(0, "waiting for another's group to end, then in another city")
	reset()
	joins("Bir", "Iki", "Uc", "Dort")
	trade("WTB port to TB", "Bekleyen"); settle()
	for s = #sent, 1, -1 do sent[s] = nil end
	joins("Bir")
	expect(1, "waiting for room and still wanting it")

	-- 9. in the group, out of it, and writing again
	reset()
	trade("WTB port to TB", "Giden"); decline("Giden"); whisper("inv", "Giden"); joins("Giden")
	local left = 0
	for _, h in pairs(db.holds) do if h.declined or h.away then left = left + 1 end end
	if Core.findByName("Giden").state ~= "grouped" or left > 0 then error("invites: who joins has no hold left") end
	groupEnds(); settle(); invites = {}
	for s = #sent, 1, -1 do sent[s] = nil end
	Core.forgetSent("giden") -- they paid
	whisper("port to tb pls", "Giden")
	expect(1, "left the group and asks again")
	decline("Giden"); whisper("port to tb pls", "Giden"); clock = clock + 135; trade("WTB port to TB", "Giden")
	expect(1, "left the group, asked again and declined")
	-- seen in another city until they left
	reset()
	trade("WTB port to TB", "Uzak"); joins("Uzak")
	CheckInteractDistance = function() return false end
	UnitIsVisible = function() return false end
	C_Map.GetBestMapForUnit = function(u) return u == "player" and 1458 or 1454 end
	wait(10)
	groupEnds(); settle(); invites = {}
	for s = #sent, 1, -1 do sent[s] = nil end
	C_Map.GetBestMapForUnit = function() return nil end
	CheckInteractDistance, UnitIsVisible = saved.near, saved.visible
	whisper("port to tb pls", "Uzak")
	row("Uzak", "elsewhere", "left from another city"); says("Elsewhere?", "left from another city")
	expect(0, "left the group from another city and asks again")

	-- 10. the game's line and the chat spell the name differently
	reset()
	trade("WTB port to TB", "Uzunad-Diyar"); decline("Uzunad")
	Core.clear(); clock = clock + 130
	trade("WTB port to TB", "Uzunad-Diyar"); whisper("port to tb", "Uzunad-Diyar")
	expect(1, "a decline under the first name alone")

	-- 11. the whisper of an invite that was declined, or stopped, before it went out
	reset()
	trade("WTB port to TB", "Cabuk"); decline("Cabuk")
	settle()
	if whispers("Cabuk") ~= 0 then error("invites: no 'Inviting you' after the decline") end
	reset()
	trade("WTB port to TB", "Cabuk"); whisper("stop", "Cabuk"); settle()
	if whispers("Cabuk") ~= 0 then error("invites: no 'Inviting you' after 'stop'") end
	-- several in a row: the queue sends one every 0.6 s, so a whisper may still wait when the decline comes
	reset()
	for _, who in ipairs({ "Ilk", "Ikinci", "Ucuncu" }) do trade("WTB port to TB", who) end
	local due = {}
	while #timers > 0 do due[#due + 1] = table.remove(timers, 1) end
	for _, f in ipairs(due) do f() end
	decline("Ucuncu"); settle()
	if whispers("Ucuncu") ~= 0 or whispers("Ikinci") ~= 1 then error("invites: a waiting whisper should go with the decline") end

	-- 12. says they are in another city: the row only, whatever they write next
	reset()
	trade("WTB port to TB, im in org", "Uzakta")
	row("Uzakta", "elsewhere", "another city"); says("In Orgrimmar", "another city")
	if not logged("Orgrimmar") then error("invites: the log should say the city") end
	whisper("im in org, i want a port to TB", "Uzakta"); whisper("port to tb pls", "Uzakta"); whisper("im in org", "Uzakta")
	clock = clock + 135; trade("WTB port to TB", "Uzakta"); Core.onRoster()
	expect(0, "'im in org' while we are in Undercity")
	if Core.findByName("Uzakta").dest ~= "TB" then error("invites: 'im in org' is not where they want to go") end
	Core.clear(); trade("WTB port to TB", "Uzakta")
	expect(0, "a new row from another city")
	whisper("port to tb, im in org, inv pls", "Uzakta")
	expect(0, "'inv' and another city in one line")
	whisper("inv pls", "Uzakta")
	expect(1, "asking with 'inv' alone")
	reset()
	whisper("port to tb from org pls", "Uzakta")
	expect(0, "'from org' in a whisper")
	whisper("port to tb, im in uc now", "Uzakta")
	expect(1, "once they say they are here")
	reset()
	for i, text in ipairs({ "WTB port to TB im in gadgetzan", "WTB port org to TB", "any mage in org? port pls", "WTB port to TB from the barrens" }) do
		trade(text, "Belirsiz" .. ("abcd"):sub(i, i))
	end
	if #Core.queue ~= 4 then error("invites: unclear lines should keep their rows: " .. #Core.queue) end
	expect(0, "not clear where they are")
	-- ignored or blacklisted while waiting
	reset()
	joins("Bir", "Iki", "Uc", "Dort"); trade("WTB port to TB", "Kara"); settle()
	for s = #sent, 1, -1 do sent[s] = nil end
	db.ignore["kara"] = true; joins("Bir"); db.ignore["kara"] = nil
	expect(0, "ignored while waiting")

	-- 13. lines that stay as they were
	reset()
	trade("WTB port to TB from UC", "Burada"); trade("WTB port to org", "Gidecek"); trade("LF port to TB, im in UC", "Buradaki"); whisper("inv", "Davet")
	expect(4, "our own city, a city only wanted, and a first 'inv'")
	reset()
	GetRealZoneText = function() return "Orgrimmar" end
	trade("WTB port to uc from org", "Ayni")
	expect(1, "'port to uc from org' in Orgrimmar")
	if Core.findByName("Ayni").dest ~= "UC" then error("invites: the city should be Undercity") end
	GetRealZoneText = function() return "Undercity" end

	-- a stuck player we go to with the scroll is far away by nature: invited as before, unless they declined
	reset()
	local scrolls = Core.scrollCount
	Core.scrollCount = function() return 1 end
	db.remoteOn = true
	whisper("im in org, no hs, port to tb pls", "Mahsur")
	expect(1, "a stuck player")
	decline("Mahsur"); whisper("no hs, port to tb", "Mahsur")
	expect(1, "a stuck player who declined")
	Core.scrollCount = scrolls
	-- 14. what the review of this check found
	-- our city named with no word that they are in it: the hold stays
	for i, text in ipairs({ "are you in uc?", "ok so u are in uc", "im not even in uc", "omw, will be in uc in 10 min, port to tb", "ok i will come, port to tb" }) do
		reset()
		local who = "Soran" .. ("abcde"):sub(i, i)
		whisper("port to tb, im in org", who); whisper(text, who)
		whisper("port to tb pls", who); clock = clock + 135; trade("WTB port to TB", who)
		expect(0, "away, then '" .. text .. "'")
	end
	reset()
	whisper("port to tb, im in org", "Gelen"); whisper("im here now, port to tb", "Gelen")
	expect(1, "away, then 'im here now'")
	-- from another city to ours
	reset()
	GetRealZoneText = function() return "Orgrimmar" end
	trade("WTB port UC to Org", "Donen"); trade("wtb portal uc -> org", "Donenb"); whisper("uc to org pls", "Donenc")
	expect(0, "a port to the city we are in")
	GetRealZoneText = function() return "Undercity" end
	-- more ways to say no to an invite that went unanswered
	for i, text in ipairs({ "no.", "nope", "quit inviting me", "why are you inviting me", "pls dont send invites", "go away", "found one ty", "got a port already ty" }) do
		reset()
		local who = "Hayir" .. ("abcdefgh"):sub(i, i)
		trade("WTB port to TB", who); clock = clock + 30; whisper(text, who); wait(95); clock = clock + 60
		trade("WTB port to TB", who); whisper("port to tb", who)
		expect(1, "unanswered, then '" .. text .. "'")
	end
	-- said in our group, then left and asked again
	reset()
	trade("WTB port to TB", "Uye"); joins("Uye"); whisper("stop inviting me, bot", "Uye"); groupEnds(); settle()
	clock = clock + 135; whisper("port to tb", "Uye"); trade("WTB port to TB", "Uye")
	if #invites ~= 1 then error("invites: 'stop' said in the group should count after leaving: " .. #invites) end
	reset()
	trade("WTB port to TB", "Uye"); joins("Uye"); event("CHAT_MSG_PARTY", "im in org", "Uye"); groupEnds(); settle()
	clock = clock + 135; whisper("port to tb", "Uye"); trade("WTB port to TB", "Uye")
	if #invites ~= 1 or Core.held(Core.findByName("Uye")) ~= "elsewhere" then error("invites: 'im in org' said in the group should count after leaving") end
	print("  invites: said in the group, counts after leaving")
	-- the whisper waits in the queue when they say stop
	reset()
	for _, who in ipairs({ "Ilk", "Ikinci", "Ucuncu" }) do trade("WTB port to TB", who) end
	due = {}
	while #timers > 0 do due[#due + 1] = table.remove(timers, 1) end
	for _, f in ipairs(due) do f() end
	whisper("stop", "Ucuncu"); settle()
	if whispers("Ucuncu") ~= 0 or whispers("Ikinci") ~= 1 then error("invites: a waiting whisper should go with 'stop'") end
	-- we have come to their city
	reset()
	whisper("port to uc, im in org", "Orada"); whisper("port to uc pls", "Orada")
	GetRealZoneText = function() return "Orgrimmar" end
	whisper("port to uc pls", "Orada")
	expect(1, "they are in Orgrimmar and so are we now")
	GetRealZoneText = function() return "Undercity" end
	-- invited, then "im in org": the row stays with its button
	reset()
	trade("WTB port to TB", "Kalan"); whisper("im in org", "Kalan"); wait(95)
	row("Kalan", "elsewhere", "invited, then another city")
	if Core.findByName("Kalan").state ~= "new" then error("invites: the row should wait for the Invite button") end
	expect(1, "invited, then another city")
	-- they have us on their ignore list
	reset()
	trade("WTB port to TB", "Susturan"); event("CHAT_MSG_SYSTEM", "Susturan is ignoring you."); Core.clear(); clock = clock + 130
	trade("WTB port to TB", "Susturan")
	expect(1, "who ignores us")
	-- "stop" while the service is off
	reset()
	trade("WTB port to TB", "Kapali"); db.enabled = false; trade("stop inviting me", "Kapali"); db.enabled = true
	clock = clock + 130; trade("WTB port to TB", "Kapali")
	expect(1, "'stop' while the service was off")
	-- two realms, two players
	reset()
	trade("WTB port to TB", "Ayniad-Birinci"); decline("Ayniad-Birinci"); whisper("inv", "Ayniad-Ikinci")
	local again2 = 0
	for _, n in ipairs(invites) do if n == "Ayniad-Birinci" then again2 = again2 + 1 end end
	if again2 ~= 1 then error("invites: another realm's 'inv' is not theirs") end
	-- a queue full of them still takes a customer
	reset()
	for i = 1, 25 do whisper("port to tb, im in org", "Dolu" .. string.char(96 + i)) end
	if #Core.queue ~= 25 then error("invites: 25 rows expected, " .. #Core.queue) end
	trade("WTB port to TB", "Yeni")
	expect(1, "25 held rows and a new customer")
	-- back from a journey: Trade's waiting customers are not invited from the far zone
	reset()
	local cities, zone = db.citiesOnly, GetRealZoneText
	db.citiesOnly = true
	UnitIsGroupLeader = function() return false end
	joins("Evsahibi"); trade("WTB port to TB", "Sirada")
	UnitIsGroupLeader = function() return true end
	GetRealZoneText = function() return "Feralas" end
	local inCity = Core.inCity
	Core.inCity = function() return false end
	groupEnds()
	expect(0, "waiting from Trade, and we are in Feralas")
	Core.inCity, GetRealZoneText = inCity, zone
	Core.onRoster()
	expect(1, "waiting from Trade, back in the city")
	db.citiesOnly = cities

	-- "inv" ends a no only when it is whispered to us, and once: in Trade it is a macro for every mage
	for _, say in ipairs({ trade, function(text, who) event("CHAT_MSG_SAY", text, who) end, function(text, who) event("CHAT_MSG_YELL", text, who) end }) do
		reset()
		for _ = 1, 40 do say("port to tb inv pls", "Makro"); settle(); decline("Makro"); clock = clock + 30 end
		expect(1, "declines, and says 'port to tb inv pls' to everybody every 30 s for 20 minutes")
	end
	reset()
	for _ = 1, 60 do whisper("inv", "Israrci"); settle(); decline("Israrci"); clock = clock + 5 end
	expect(2, "whispers 'inv' and declines, 60 times in 5 minutes")
	row("Israrci", "declined", "whispers 'inv' and declines")
	Core.invite(Core.findByName("Israrci"))
	expect(3, "the Invite button after that")
	joins("Israrci"); groupEnds(); settle()
	whisper("inv", "Israrci"); decline("Israrci"); whisper("inv", "Israrci")
	if #invites ~= 3 then error("invites: joining does not start the count of two anew: " .. #invites) end

	-- the same name in our realm and in another one: their "inv" is theirs alone
	reset()
	trade("WTB port to TB", "Eshane"); decline("Eshane"); whisper("inv", "Eshane-Uzak"); wait(60); whisper("inv", "Eshane-Uzak")
	if #invites ~= 1 then error("invites: another realm's player ends no hold of ours: " .. #invites) end
	if Core.findByName("Eshane").name ~= "Eshane" or Core.held(Core.findByName("Eshane")) ~= "declined" then error("invites: our realm's player is still held") end
	-- a late decline while another player of that first name is in our group
	reset()
	trade("WTB port to TB", "Tekad Birinci"); wait(95); trade("WTB port to TB", "Tekad Ikinci"); joins("Tekad Ikinci"); decline("Tekad Birinci")
	trade("WTB port to TB", "Tekad Birinci"); clock = clock + 130; trade("WTB port to TB", "Tekad Birinci")
	local first2 = 0
	for _, n in ipairs(invites) do if n == "Tekad Birinci" then first2 = first2 + 1 end end
	if first2 ~= 1 then error("invites: a late decline counts beside another player of that name: " .. first2) end
	groupEnds()
	-- served, left, and says thanks; and asks politely
	reset()
	whisper("ty for the port", "Sagol"); whisper("great port, thanks", "Sagol")
	expect(0, "thanks for the portal")
	whisper("can i have a port to tb", "Kibar")
	expect(1, "can i have a port to tb")
	-- away, then lines that do not say they came
	for i, text in ipairs({ "you here now?", "almost here now", "ill whisper when im here", "im in uc tomorrow", "so im in uc?" }) do
		reset()
		local who = "Yolda" .. ("abcde"):sub(i, i)
		whisper("port to tb, im in org", who); whisper(text, who); whisper("port to tb pls", who)
		expect(0, "away, then '" .. text .. "'")
	end
	reset()
	whisper("port to tb, im in org", "Varan"); whisper("im in uc where r u?", "Varan"); whisper("port to tb pls", "Varan")
	expect(1, "away, then 'im in uc where r u?'")

	-- 15. who never answers and asks again every `gap` seconds for half an hour
	local function unanswered(say, text, gap, most, what)
		reset()
		for _ = 1, 1800 / gap do say(text, "Sessiz"); settle(); wait(gap) end
		print("  no answer, " .. what .. " for 30 minutes: " .. #invites .. " invites, " .. whispers("Sessiz") .. " whispers")
		if #invites > most then error("invites: too many to a player who never answers: " .. #invites) end
	end
	unanswered(trade, "WTB port to TB", 60, 2, "the same line in Trade every minute")
	unanswered(trade, "WTB port to TB", 300, 2, "the same line in Trade every 5 minutes")
	unanswered(whisper, "port to tb pls", 60, 2, "a whispered request every minute")

	-- 17. who declines: the mage is asked once, then nothing goes out for the time of the setting (5 minutes)
	local box = function() return _G.PortalForeverAgain end
	local function shown() return box() and box()._shown and true or false end
	local key = _G.PortalForeverActionButton
	local function press() ns.UI.applyAction(); key._PostClick(key, "LeftButton", true); ns.UI.applyAction(); key._PostClick(key, "LeftButton", false) end
	db.declineWait = nil
	if ns.DEFAULTS.declineWait ~= 5 or ns.DEFAULTS.askDeclined ~= true or Core.declineWait() ~= 300 then error("decline: 5 minutes and the question are the defaults") end
	reset()
	db.declineWait = 5
	trade("WTB port to TB", "Redci"); settle()
	if shown() then error("decline: no question before a decline") end
	decline("Redci")
	if not shown() or not box().text._text:find("Redci declined the invite. Invite again?", 1, true) then error("decline: the mage should be asked") end
	if not box()._pt or box()._pt[2] ~= _G.PortalForeverBar and box()._pt[2] ~= UIParent then error("decline: the question sits by the bar") end
	says("Declined, 5 min", "the wait in the row")
	box().yes._OnClick(box().yes)
	expect(2, "declined, the mage says yes")
	if shown() then error("decline: the question goes with the answer") end
	decline("Redci")
	if shown() or Core.askedAgain() then error("decline: the second decline is not asked about") end
	row("Redci", "declined", "declined twice")
	for _ = 1, 4 do wait(60); trade("WTB port to TB", "Redci"); whisper("port to tb", "Redci") end
	expect(2, "declined twice, asks on for 4 minutes")
	wait(65)
	row("Redci", "limit", "declined twice, the wait over")
	trade("WTB port to TB", "Redci"); whisper("port to tb", "Redci")
	expect(2, "declined twice, the wait over: the limit of two invites holds")
	-- "no", no answer, and a question that cannot be shown: all the same
	for i, how in ipairs({ "no", "silence", "combat" }) do
		reset()
		local who = "Hayir" .. ("abc"):sub(i, i)
		trade("WTB port to TB", who)
		local combat = InCombatLockdown
		if how == "combat" then InCombatLockdown = function() return true end end
		decline(who)
		if shown() ~= (how ~= "combat") then error("decline: asked out of combat only: " .. how) end
		if how == "no" then box().no._OnClick(box().no) elseif how == "silence" then wait(25) end
		InCombatLockdown = combat
		ns.UI.refresh()
		if shown() then error("decline: the question should be gone: " .. how) end
		for _ = 1, 4 do wait(60); trade("WTB port to TB", who); Core.onRoster() end
		expect(1, "declined, " .. how .. ", asks on for 4 minutes")
		if shown() then error("decline: not asked again") end
		wait(65)
		trade("WTB port to TB", who)
		expect(2, "declined, " .. how .. ", asks after 5 minutes")
	end
	-- in combat while it is up: gone, and the fight's clicks do nothing
	reset()
	trade("WTB port to TB", "Savas"); decline("Savas")
	local calm = InCombatLockdown
	InCombatLockdown = function() return true end
	handlers.tick()
	if shown() then error("decline: the question closes in combat") end
	Core.answerAgain(true)
	InCombatLockdown = calm
	expect(1, "a fight starts while the question is up")
	-- one question at a time; the row gone, invited by hand, "stop", the service off: no question left
	reset()
	trade("WTB port to TB", "Birinci"); trade("WTB port to TB", "Ikinci"); decline("Birinci"); decline("Ikinci")
	if Core.askedAgain().short ~= "Birinci" then error("decline: one question at a time") end
	Core.answerAgain(false)
	if Core.askedAgain() then error("decline: the second one is not kept for later") end
	for i, how in ipairs({ "stop", "are you a bot?", "row", "button", "off" }) do
		reset()
		local who = "Soru" .. ("abcde"):sub(i, i)
		trade("WTB port to TB", who); decline(who)
		if not shown() then error("decline: asked first: " .. how) end
		if how == "row" then Core.clear() elseif how == "button" then Core.invite(Core.findByName(who)) elseif how == "off" then Core.setEnabled(false) else whisper(how, who) end
		ns.UI.refresh()
		if shown() then error("decline: the question should go: " .. how) end
		Core.answerAgain(true)
		expect(how == "button" and 2 or 1, "the question is up, then " .. how)
		db.enabled = true
	end
	-- words and an ignore: no question, 30 minutes, whatever the setting says
	for i, how in ipairs({ "stop", "dont invite me", "bot?", "reported", "ignoring" }) do
		reset()
		db.declineWait = 1
		local who = "Kizan" .. ("abcde"):sub(i, i)
		trade("WTB port to TB", who)
		if how == "ignoring" then event("CHAT_MSG_SYSTEM", who .. " is ignoring you.") else whisper(how, who) end
		if shown() then error("decline: no question after '" .. how .. "'") end
		decline(who)
		if shown() then error("decline: no question after '" .. how .. "' and a decline") end
		for _ = 1, 5 do wait(300); trade("WTB port to TB", who) end
		expect(1, "'" .. how .. "', asks on for 25 minutes")
		wait(305); trade("WTB port to TB", who)
		expect(2, "'" .. how .. "', asks after 30 minutes")
	end
	-- the setting alone says how long: changed while they wait
	reset()
	db.declineWait = 10
	trade("WTB port to TB", "Ayar"); decline("Ayar"); Core.answerAgain(false); wait(360)
	trade("WTB port to TB", "Ayar")
	expect(1, "10 minutes set, asks after 6")
	says("Declined, 4 min", "10 minutes set, 6 over")
	db.declineWait = 5
	trade("WTB port to TB", "Ayar")
	expect(2, "then 5 minutes set")
	for _, v in ipairs({ { 0, 60 }, { 999, 3600 }, { "x", 300 } }) do
		db.declineWait = v[1]
		if Core.declineWait() ~= v[2] then error("decline: 1 to 60 minutes: " .. tostring(v[1])) end
	end
	db.declineWait, db.askDeclined = 5, false
	reset()
	trade("WTB port to TB", "Sorma"); decline("Sorma")
	if shown() or Core.askedAgain() then error("decline: the question can be switched off") end
	db.askDeclined = true
	-- an "inv" whispered in the wait counts once
	reset()
	trade("WTB port to TB", "Isteyen"); decline("Isteyen"); whisper("inv", "Isteyen")
	expect(2, "declined, then whispers 'inv'")
	decline("Isteyen"); whisper("inv", "Isteyen")
	expect(2, "and declines, whispers 'inv' again")
	-- the question finds its place by the bar wherever that is
	reset()
	do
		local bar = _G.PortalForeverBar
		local pw, ph, vis = rawget(UIParent, "GetWidth"), rawget(UIParent, "GetHeight"), rawget(bar, "IsVisible")
		local gl, gr, gt, gb = rawget(bar, "GetLeft"), rawget(bar, "GetRight"), rawget(bar, "GetTop"), rawget(bar, "GetBottom")
		UIParent.GetWidth, UIParent.GetHeight = function() return 1600 end, function() return 900 end
		bar.IsVisible = function() return true end
		local win, snap = _G.PortalForeverChat, db.ui.chatSnap
		if win then win:Hide() end
		trade("WTB port to TB", "Yer"); decline("Yer")
		for _, t in ipairs({ { 500, 1100, 400, 280, "BOTTOM" }, { 500, 1100, 890, 770, "TOP" }, { 100, 700, 890, 10, "LEFT" }, { 900, 1500, 890, 10, "RIGHT" }, { 10, 1590, 890, 10, "TOP" } }) do
			bar.GetLeft, bar.GetRight, bar.GetTop, bar.GetBottom = function() return t[1] end, function() return t[2] end, function() return t[3] end, function() return t[4] end
			ns.UI.placeAgain()
			if box()._pt[1] ~= t[5] then error("decline: the question's place: " .. tostring(box()._pt[1]) .. " instead of " .. t[5]) end
		end
		UIParent.GetWidth, UIParent.GetHeight, bar.IsVisible = pw, ph, vis
		bar.GetLeft, bar.GetRight, bar.GetTop, bar.GetBottom = gl, gr, gt, gb
		db.ui.chatSnap = snap
	end

	-- 18. the mage's key invites (autoInvite off)
	if ns.DEFAULTS.autoInvite ~= true or ns.DEFAULTS.askFirst ~= false or ns.DEFAULTS.sameCity ~= false or ns.DEFAULTS.noTipWhisper ~= false then error("instant invites should be the default, the questions off") end
	reset()
	db.autoInvite = false
	trade("WTB port to TB", "Kanal"); event("CHAT_MSG_SAY", "WTB port to TB", "Soyleyen"); whisper("port to tb pls", "Fisilti"); Core.onRoster(); wait(10)
	expect(0, "requests wait for the key")
	local a = Core.nextAction()
	if a.kind ~= "invite" or not a.text:find("Invite: Kanal", 1, true) then error("key invite: the oldest request is next: " .. tostring(a.kind) .. " " .. tostring(a.text)) end
	press()
	expect(1, "one press, one invite")
	if invites[1] ~= "Kanal" then error("key invite: the one the button named: " .. invites[1]) end
	clock = clock + 1; press()
	expect(2, "the next press, the next one")
	if not (Core.nextAction().text or ""):find("Fisilti", 1, true) and not (Core.nextAction().text or ""):find("Soyleyen", 1, true) then error("key invite: the rest follows") end
	reset()
	whisper("inv", "Acik")
	expect(1, "whispers 'inv': invited by itself")
	reset()
	trade("port to tb inv pls", "Makro"); event("CHAT_MSG_YELL", "port to tb inv pls", "Makro")
	expect(0, "'inv' to everybody waits for the key")
	reset()
	trade("WTB port to TB", "Eski"); wait(310)
	if Core.nextAction().kind == "invite" then error("key invite: a request of 5 minutes ago is not offered") end
	trade("WTB port to TB", "Eski")
	if Core.nextAction().kind ~= "invite" then error("key invite: asked again, offered again") end
	decline("Eski"); wait(5)
	reset()
	trade("WTB port to TB", "Redci"); press(); decline("Redci"); wait(25)
	if Core.nextAction().kind == "invite" then error("key invite: who declined is not offered") end
	wait(300)
	if Core.nextAction().kind == "invite" then error("key invite: nor once the wait is over, before they ask again") end
	trade("WTB port to TB", "Redci")
	if Core.nextAction().kind ~= "invite" then error("key invite: they asked again after the wait") end
	expect(1, "declined under the key")
	-- the customers in the group come first; a place that gets free waits for the key too
	reset()
	whisper("port to tb pls", "Gruptaki"); joins("Gruptaki"); trade("WTB port to TB", "Yeni")
	a = Core.nextAction()
	if a.kind == "invite" then error("key invite: the portal of who is in the group comes first") end
	Core.findByName("Gruptaki").ported, Core.findByName("Gruptaki").tip, Core.findByName("Gruptaki").tipTraded = true, 100, true
	a = Core.nextAction()
	if a.kind ~= "invite" or a.entry.short ~= "Yeni" then error("key invite: then the next request: " .. tostring(a.text)) end
	reset()
	joins("Bir", "Iki", "Uc", "Dort"); trade("WTB port to TB", "Sirada")
	if Core.nextAction().kind == "invite" then error("key invite: not with a full group") end
	joins("Bir", "Iki", "Uc")
	expect(0, "a place got free: nobody is invited by itself")
	if Core.nextAction().kind ~= "invite" then error("key invite: the key offers the free place") end
	reset()
	joins("Bir", "Iki", "Uc", "Dort"); trade("WTB port to TB", "Basilan"); Core.invite(Core.findByName("Basilan")); joins("Bir", "Iki", "Uc")
	if #invites ~= 1 then error("key invite: who was pressed for and waited for room is invited: " .. #invites) end
	db.autoInvite = true
	-- one whisper: city, price and the map pin in it, at most 255 bytes, no half link
	reset()
	do
		local api, price, mine, mark, pinMsg, tipFirst = C_Map, db.price, db.msg.invite, db.selfMark, db.msg.mapPin, db.tipFirst
		local link = "|cffffff00|Hworldmap:1458:6612:4401|h[|A:Waypoint-MapPin-ChatIcon:13:13:0:0|a Map Pin Location]|h|r"
		local mapPin = Core.mapPinLink
		Core.mapPinLink = function() return link end
		local function one(who)
			for s = #sent, 1, -1 do sent[s] = nil end
			whisper("port to tb pls", who); settle()
			local e = Core.findByName(who)
			joins(who); settle(); groupEnds()
			local list = {}
			for _, s in ipairs(sent) do if s:find("WHISPER " .. who .. ":", 1, true) then list[#list + 1] = s:match("^WHISPER [^:]+: (.*)$") end end
			for _, s in ipairs(list) do
				if #s > 255 then error("one whisper: " .. #s .. " bytes") end
				if s:find("|H", 1, true) and not s:find(link, 1, true) then error("one whisper: half a link: " .. s) end
			end
			Core.clear()
			return list
		end
		db.selfMark = true
		local near = CheckInteractDistance
		CheckInteractDistance = function() return false end
		local l = one("Tekfisilti")
		print("  one whisper (" .. #l .. ", " .. #(l[1] or "") .. " bytes): " .. tostring(l[1]))
		if #l ~= 1 or not (l[1]:find("Undercity", 1, true) and l[1]:find(db.price, 1, true) and l[1]:find(link, 1, true)) then error("one whisper: city, price and pin") end
		db.price = "1g per portal, " .. ("water and food are free with it, "):rep(6)
		l = one("Uzunfiyat")
		print("  a long price (" .. #l .. ", " .. #(l[1] or "") .. " bytes): " .. tostring(l[1]))
		if #l ~= 1 or not (l[1]:find("1g per portal", 1, true) and l[1]:find(link, 1, true)) then error("one whisper: the price is shortened, the pin stays") end
		db.price = price
		db.msg.invite = "Benim metnim {name}, {service}."
		l = one("Kendimetin")
		if l[1] ~= "Benim metnim Kendimetin, a portal to Thunder Bluff. " .. Core.fill(pinMsg, nil, { pin = link }) then error("one whisper: the player's own text stays: " .. tostring(l[1])) end
		db.msg.invite = ("uzun metin "):rep(21)
		l = one("Uzunmetin")
		if #l ~= 2 or l[1]:find("|H", 1, true) or not l[2]:find(link, 1, true) then error("one whisper: no room for the pin: whispered on joining") end
		db.msg.invite = ("ğüşi "):rep(60)
		l = one("Harfler")
		if #l[1] > 255 or l[1]:byte(-1) >= 192 then error("one whisper: cut inside a letter") end
		-- in our group before the invite's whisper (1.5 s): one whisper with the tip first or the price, and the pin
		db.msg.invite, db.price = mine, price
		local function quick(who, say)
			for s = #sent, 1, -1 do sent[s] = nil end
			whisper(say or "port to tb pls", who); joins(who); settle(); groupEnds()
			local list = {}
			for _, s in ipairs(sent) do if s:find("WHISPER " .. who .. ":", 1, true) then list[#list + 1] = s:match("^WHISPER [^:]+: (.*)$") end end
			for _, s in ipairs(list) do if #s > 255 or s:find("|H", 1, true) and not s:find(link, 1, true) then error("quick: " .. s) end end
			Core.clear()
			return list, #list .. ": " .. table.concat(list, " // ")
		end
		local all
		db.tipFirst = true
		l, all = quick("Hizli")
		print("  joined before the whisper: " .. all)
		if #l ~= 1 or all:find("Inviting", 1, true) or not (l[1]:find("tip first", 1, true) and l[1]:find(link, 1, true) and l[1]:find(price, 1, true)) then error("quick: " .. all) end
		db.tipFirst = false
		l, all = quick("Hizlib")
		if #l ~= 1 or all:find("Inviting", 1, true) or not (l[1]:find(price, 1, true) and l[1]:find(link, 1, true)) then error("quick, no tip first: " .. all) end
		l, all = quick("Hizlic", "inv pls")
		if #l ~= 1 or not (l[1]:find("Where do you want to go", 1, true) and l[1]:find(link, 1, true)) then error("quick, no city: " .. all) end
		db.msg.invite = "Benim metnim {name}."
		l, all = quick("Hizlid")
		if #l ~= 1 or l[1] ~= Core.fill(pinMsg, nil, { pin = link }) then error("quick, an own text without a price: " .. all) end
		db.msg.invite, db.tipFirst, db.price = mine, true, ("long price "):rep(12)
		l, all = quick("Hizlie")
		if #l ~= 2 or not l[2]:find(link, 1, true) then error("quick, too long for one: " .. all) end
		db.price = price
		db.autoWhisper = false
		l, all = quick("Hizlif")
		if #l ~= 0 then error("quick, whispers off: " .. all) end
		db.autoWhisper = true
		CheckInteractDistance = near
		Core.mapPinLink, db.price, db.msg.invite, db.selfMark, db.tipFirst = mapPin, price, mine, mark, tipFirst
		-- cutting: never inside a link
		local cut = Core.cutChat(("x"):rep(220) .. " " .. link .. " son")
		if #cut > 255 or cut:find("|", 1, true) then error("cut: half a link: " .. cut) end
		if Core.cutChat(("x"):rep(100) .. link) ~= ("x"):rep(100) .. link then error("cut: a short line stays") end
	end

	-- The customer is in a group: we ask to join it once the game has closed the group our refused invite left us in
	do
		local asks, grp = {}, "%s is already in a group."
		local function refused(who) event("CHAT_MSG_SYSTEM", grp:format(who)) end
		local function told(who, what) local n = 0 for _, s in ipairs(sent) do if s:find("WHISPER " .. who .. ":", 1, true) and s:find(what, 1, true) then n = n + 1 end end return n end
		local kickWas, instWas = db.autoKick, IsInInstance
		C_PartyInfo = { InviteUnit = InviteUnit, RequestInviteFromUnit = function(n) asks[#asks + 1] = n end }
		local function start() reset(); asks = {} end
		start()
		trade("WTB port to TB", "Gruplu"); grouped = true; refused("Gruplu") -- (a group of one: ours, for 3 seconds)
		handlers.tick(); settle()
		if #asks ~= 0 then error("ask to join: not while the refused invite's group stands") end
		grouped = false; Core.onRoster(); clock = clock + 1; handlers.tick(); settle()
		if #asks ~= 1 or asks[1] ~= "Gruplu" then error("ask to join: asked once the group closed: " .. #asks) end
		print("  ask to join: asked=" .. #asks .. " told=" .. told("Gruplu", "asked to join") .. " other whispers=" .. whispers("Gruplu") - told("Gruplu", "asked to join"))
		if told("Gruplu", "asked to join") ~= 1 or whispers("Gruplu") ~= 1 then error("ask to join: one whisper, about the request") end
		for _ = 1, 20 do clock = clock + 1; handlers.tick() end
		refused("Gruplu"); handlers.tick(); settle()
		if #asks ~= 1 or whispers("Gruplu") ~= 1 then error("ask to join: once per request") end
		-- a second one meanwhile hears the old text: one request at a time
		trade("WTB port to TB", "Ikinci"); refused("Ikinci"); handlers.tick(); settle()
		if #asks ~= 1 or told("Ikinci", "already in a group") ~= 1 then error("ask to join: one at a time") end
		-- their yes: the invite window is announced, then we are in their group
		local alerts, alert = {}, Core.alert
		Core.alert = function(s) alerts[#alerts + 1] = s end
		event("PARTY_INVITE_REQUEST", "Lider")
		Core.alert = alert
		if #alerts ~= 1 then error("ask to join: the invite should be announced") end
		UnitIsGroupLeader = function() return false end
		joins("Gruplu", "Lider"); settle()
		if Core.findByName("Gruplu").state ~= "grouped" then error("ask to join: they are our customer in their group") end
		-- served without a tip: the key leaves their group, nobody is "removed"
		local left = 0
		C_PartyInfo.LeaveParty = function() left = left + 1; groupEnds() end
		local e = Core.findByName("Gruplu")
		db.autoKick = true
		e.ported, e.gone, e.kickDue = true, true, true
		for _ = 1, 10 do clock = clock + 1; handlers.tick() end
		if left ~= 0 then error("ask to join: no leaving by itself without a tip") end
		local near, seen, mark = CheckInteractDistance, UnitIsVisible, db.selfMark
		CheckInteractDistance, UnitIsVisible, db.selfMark = function() return false end, function() return false end, false -- (they went through)
		local a = Core.nextAction()
		print("  served in their group, no tip: " .. tostring(a.text))
		if not (a.kind == "kick" or a.kickWith) or not a.text:lower():find("leave the group: gruplu", 1, true) then error("their group: the key should leave it: " .. tostring(a.text)) end
		Core.kickDue(a.entry)
		CheckInteractDistance, UnitIsVisible, db.selfMark = near, seen, mark
		if left ~= 1 then error("their group: the key press leaves") end
		UnitIsGroupLeader = function() return true end
		-- somebody is with us: no request, the old text
		start(); joins("Yolcu"); trade("WTB port to TB", "Dolu"); refused("Dolu"); handlers.tick(); settle()
		if #asks ~= 0 or told("Dolu", "already in a group") ~= 1 then error("ask to join: not with a customer in our group") end
		-- their group of one does not close, or somebody joins us first: the old text
		start(); trade("WTB port to TB", "Bekler"); grouped = true; refused("Bekler")
		for _ = 1, 12 do clock = clock + 1; handlers.tick() end settle()
		if #asks ~= 0 or told("Bekler", "already in a group") ~= 1 then error("ask to join: given up after 10 s") end
		-- "stop" before it goes out
		start(); trade("WTB port to TB", "Vazgec"); grouped = true; refused("Vazgec"); whisper("stop", "Vazgec")
		grouped = false; for _ = 1, 5 do clock = clock + 1; handlers.tick() end settle()
		if #asks ~= 0 then error("ask to join: not after a 'stop'") end
		-- whatever they write, a leader gets at most two requests in 30 minutes
		start()
		for _ = 1, 20 do trade("WTB port to TB", "Israr"); refused("Israr"); handlers.tick(); settle(); wait(60) end
		print("  ask to join: 20 minutes of requests in Trade: asked=" .. #asks)
		if #asks > 2 then error("ask to join: at most two in 30 minutes: " .. #asks) end
		-- switched off with an empty text; and where the game has no such request
		start(); local was = db.msg.joinAsked; db.msg.joinAsked = ""
		trade("WTB port to TB", "Kapali"); refused("Kapali"); handlers.tick(); settle()
		if #asks ~= 0 or told("Kapali", "already in a group") ~= 1 then error("ask to join: an empty text switches it off") end
		db.msg.joinAsked = was
		start(); C_PartyInfo.RequestInviteFromUnit = nil
		trade("WTB port to TB", "Era"); refused("Era"); handlers.tick(); settle()
		if told("Era", "already in a group") ~= 1 then error("ask to join: without the request the old text goes out") end
		-- another mage's raid: our request brings us in, and they sell their own portals there
		do
			local lead, class, left, closed, clean = nil, {}, 0, 0, { UnitClass, UnitIsGroupLeader, StaticPopup_Hide, StaticPopup_Visible, C_FriendList, GetPlayerInfoByGUID, DeclineGroup }
			UnitIsGroupLeader = function(u) return u ~= "player" and lead ~= nil and UnitName(u) == lead end
			UnitClass = function(u) local c = class[UnitName(u)]; return c, c end
			C_PartyInfo.RequestInviteFromUnit = function(n) asks[#asks + 1] = n end
			C_PartyInfo.LeaveParty = function() left = left + 1; groupEnds() end
			local function askIn(who) trade("WTB port to TB", who); refused(who); handlers.tick(); settle() end
			local function quiet() for i = #sent, 1, -1 do sent[i] = nil end end
			start(); lead, class = "Rakip", { Rakip = "MAGE", Musteri = "PRIEST", Bekleyen = "WARRIOR" }
			askIn("Musteri"); trade("WTB port to TB", "Bekleyen"); settle(); quiet()
			joins("Rakip", "Musteri", "Bekleyen"); settle(); handlers.tick(); settle()
			local e = Core.findByName("Musteri")
			print("  another mage's group: left=" .. left .. " whispers=" .. #sent .. " row=" .. tostring(e and e.state) .. " " .. tostring(e and Core.heldText(Core.held(e))))
			if left ~= 1 then error("mage's group: left at once, once: " .. left) end
			if #sent ~= 0 then error("mage's group: nobody there hears our price: " .. sent[1]) end
			if not e or e.state ~= "new" or Core.held(e) ~= "mage" then error("mage's group: the row stays, held") end
			-- they ask again: an invite may go out, but we never ask to join them again
			invites = {}; local n = #asks
			wait(60); trade("WTB port to TB", "Musteri"); settle(); refused("Musteri"); handlers.tick(); settle()
			if #asks ~= n then error("mage's group: not asked to join again") end
			-- the class comes a moment later: nothing is said until then
			start(); left, class.Rakip = 0, nil
			askIn("Baska"); class.Baska = "PRIEST"; quiet()
			joins("Rakip", "Baska"); settle()
			if #sent ~= 0 or left ~= 0 then error("mage's group: wait for the leader's class") end
			class.Rakip = "MAGE"; clock = clock + 1; handlers.tick(); settle()
			if #sent ~= 0 or left ~= 1 then error("mage's group: left once the class is known: " .. left) end
			-- it never comes: after 5 seconds they are our customer as usual
			start(); left, class.Rakip = 0, nil
			askIn("Ucuncu"); joins("Rakip", "Ucuncu")
			for _ = 1, 7 do clock = clock + 1; handlers.tick() end settle()
			if left ~= 0 or Core.findByName("Ucuncu").state ~= "grouped" then error("mage's group: an unknown class counts as a customer's group") end
			-- their raid, however we got in: left
			groupEnds(); start(); left, lead, class = 0, "Yabanci", { Yabanci = "MAGE", Uye = "ROGUE" }
			joins("Yabanci", "Uye"); settle()
			if left ~= 1 then error("mage's group: left, however we got in: " .. left) end
			-- a group from before the service was switched on is not touched
			db.enabled = false; left = 0; joins("Yabanci", "Uye"); db.enabled = true; Core.onRoster(); handlers.tick()
			if left ~= 0 then error("mage's group: not the one from before the service") end
			-- somebody we wrote to: we stay, its members are no customers
			groupEnds(); start(); left, lead, class = 0, "Dost", { Dost = "MAGE", Uye = "ROGUE" }
			event("CHAT_MSG_WHISPER_INFORM", "inv pls", "Dost")
			joins("Dost", "Uye"); event("CHAT_MSG_RAID", "port to TB pls", "Uye"); settle(); handlers.tick(); settle()
			if left ~= 0 or #sent ~= 0 or Core.findByName("Uye") then error("mage's group: with a friend we stay and serve nobody") end
			-- the leader is a mage who asked us: a customer
			groupEnds(); start(); left = 0; askIn("Dost"); joins("Dost", "Uye"); settle()
			if left ~= 0 or Core.findByName("Dost").state ~= "grouped" then error("mage's group: a mage may be a customer") end

			-- their invites
			local declined, popup, seen, friend = 0, true, "MAGE", false
			StaticPopup_Visible = function(w) return w == "PARTY_INVITE" and popup or nil end
			StaticPopup_Hide = function(w) if w == "PARTY_INVITE" then closed = closed + 1 end end
			DeclineGroup = function() declined = declined + 1 end
			GetPlayerInfoByGUID = function() return seen, seen end
			C_FriendList = { IsFriend = function() return friend end }
			local function invited(who) declined = 0; event("PARTY_INVITE_REQUEST", who, false, false, false, true, false, false, "Player-1-0000" .. who, false); return declined end
			start(); lead = nil
			if invited("Rakip") ~= 1 or closed == 0 then error("mage's invite: declined") end
			seen = "PRIEST"; if invited("Rahip") ~= 0 then error("mage's invite: another class is not declined") end
			seen = "MAGE"; friend = true; if invited("Dost") ~= 0 then error("mage's invite: not a friend's") end
			friend = false; trade("WTB port to TB", "Alici"); if invited("Alici") ~= 0 then error("mage's invite: not a customer's") end
			event("CHAT_MSG_WHISPER_INFORM", "inv pls", "Yazilan"); if invited("Yazilan") ~= 0 then error("mage's invite: not of who we wrote to") end
			clock = clock + 700; if invited("Yazilan") ~= 1 then error("mage's invite: 10 minutes later it is declined") end
			db.enabled = false; if invited("Rakip") ~= 0 then error("mage's invite: not with the service off") end
			db.enabled = true; db.refuseMages = false; if invited("Rakip") ~= 0 then error("mage's invite: switched off") end
			db.refuseMages = true; settle()
			seen = nil; if invited("Gec") ~= 0 then error("mage's invite: not before the class is known") end
			seen = "MAGE"; settle(); if declined ~= 1 then error("mage's invite: declined once the class is known") end
			print("  another mage's invite: declined; friend, customer, who we wrote to: not")
			UnitClass, UnitIsGroupLeader, StaticPopup_Hide, StaticPopup_Visible, C_FriendList, GetPlayerInfoByGUID, DeclineGroup = unpack(clean, 1, 7)
			UnitIsGroupLeader = function() return true end
		end
		C_PartyInfo, db.autoKick, IsInInstance = nil, kickWas, instWas
		reset()
	end

	-- the stock: the key and a left click make water, a right click food; every other step is the same on both
	do
		reset()
		local keep = { db.keepWater, db.keepFood, db.sellWater, db.sellFood, db.selfMark, Core.knownRank }
		local key = _G.PortalForeverActionButton
		db.sellWater, db.sellFood, db.selfMark = true, true, false
		Core.knownRank = function(list) return list == ns.CONJURE_WATER and 5504 or list == ns.CONJURE_FOOD and 587 or nil end
		local function shown(w, f) db.keepWater, db.keepFood = w, f; ns.UI.applyAction(); return Core.nextAction() end
		local a = shown(20, 0)
		print("  stock: " .. a.text .. " | " .. tostring(a.rightText) .. " | type=" .. tostring(key:GetAttribute("type")) .. " type2=" .. tostring(key:GetAttribute("type2")))
		if key:GetAttribute("spell") ~= Core.spellName(5504) or key:GetAttribute("type2") ~= "spell" or key:GetAttribute("spell2") ~= Core.spellName(587) then error("stock: left water, right food") end
		if not a.text:find("^Left water %(%d+%), right food %(%d+%)") then error("stock: the bar names both clicks: " .. a.text) end
		a = shown(0, 20)
		if not a.text:find("^Conjure food for stock") then error("stock: no water kept, only food is named: " .. a.text) end
		a = shown(0.05, 20)
		print("  stock, enough water: " .. a.text)
		if not a.text:find("^Water full %(%d+%), make food %(%d+%)") then error("stock: it says why it is food now: " .. a.text) end
		if key:GetAttribute("spell") ~= Core.spellName(587) or key:GetAttribute("type2") or key:GetAttribute("spell2") then error("stock: only food is short: both clicks make it") end
		shown(20, 0); db.sellFood = false; shown(20, 0)
		if key:GetAttribute("type2") or key:GetAttribute("spell2") then error("stock: no food sold, no food on the right click") end
		db.sellFood = true; shown(20, 0); shown(0, 0)
		if key:GetAttribute("type2") or key:GetAttribute("spell2") then error("stock: full: the right click is empty again") end
		-- our mark rides on the left click only
		joins("Yolcu"); db.selfMark = true
		local icon = GetRaidTargetIndex; GetRaidTargetIndex = function() return nil end
		local marked, was = 0, Core.markClicked
		Core.markClicked = function() marked = marked + 1 end
		a = shown(20, 0); clock = clock + 5
		if a.markWith then
			key._PostClick(key, "RightButton", true); key._PostClick(key, "RightButton", false)
			if marked ~= 0 then error("stock: a right click sets no mark") end
			clock = clock + 5
			key._PostClick(key, "LeftButton", true); key._PostClick(key, "LeftButton", false)
			if marked ~= 1 then error("stock: a left click sets the mark") end
		else error("stock: the mark should ride along") end
		Core.markClicked, GetRaidTargetIndex = was, icon
		db.keepWater, db.keepFood, db.sellWater, db.sellFood, db.selfMark, Core.knownRank = keep[1], keep[2], keep[3], keep[4], keep[5], keep[6]
		groupEnds(); reset(); ns.UI.applyAction()
	end

	-- 19. the service off: nothing of it goes out later
	reset()
	for i = 1, 20 do whisper("port to tb pls", "Yirmi" .. string.char(96 + i)) end
	for _ = 1, 1 do local due = {}; while #timers > 0 do due[#due + 1] = table.remove(timers, 1) end; for _, f in ipairs(due) do f() end end
	local before = #sent
	Core.setEnabled(false); settle()
	local late = 0
	for i = before + 1, #sent do if sent[i]:find("^WHISPER") then late = late + 1 end end
	print("  service off with whispers waiting: " .. late .. " went out after it")
	if late > 0 then error("service off: whispers went out after it: " .. late) end
	reset()
	db.enabled = true
	joins("Musteri"); whisper("port to tb", "Musteri"); joins("Musteri", "Iki", "Uc", "Dort"); trade("WTB port to TB", "Bekler"); settle()
	Core.setEnabled(false)
	if Core.findByName("Bekler") or not Core.findByName("Musteri") then error("service off: the waiting rows go, the group's stay") end
	joins("Musteri"); Core.setEnabled(true); Core.onRoster()
	settle()
	if #invites ~= 0 then error("service off: an old request was invited once it was on again") end

	-- 19b. the place of who does not say it (Ask.lua): the question, its answers, and the look with /who
	do
		local Ask, list, found = ns.Ask, C_FriendList, {}
		local searches = {}
		C_FriendList = { SetWhoToUi = function() end, GetNumWhoResults = function() return #found, #found end,
			GetWhoInfo = function(i) return found[i] end, SendWho = function(text) searches[#searches + 1] = text end }
		local function check(ok, what) if not ok then error("ask: " .. what) end end
		local function questions() local n = 0; for _, s in ipairs(sent) do if s:find("Are you in Undercity too?", 1, true) then n = n + 1 end end; return n end
		local function fresh() reset(); db.holds = {}; searches = {}; clock = clock + 100 end
		local function state(who) local e = Core.findByName(who); return e and e.state end
		db.autoInvite, db.askFirst, db.sameCity, db.citiesOnly = true, false, false, true
		local keep = { db.keepWater, db.keepFood, db.sellWater, db.sellFood }
		db.keepWater, db.keepFood = 0, 0 -- nothing to conjure: the key shows what it waits for

		-- both off: invited at once, with no question
		fresh(); trade("wtb port to tb", "Ali"); settle()
		check(#invites == 1 and questions() == 0 and state("Ali") == "invited", "with both off the invite goes at once")

		-- the question: one per player, no invite before the answer
		db.askFirst = true
		fresh(); trade("wtb port to tb", "Ali"); settle()
		check(#invites == 0 and questions() == 1, "asked first: " .. #invites .. " invites, " .. questions() .. " questions")
		check(sent[#sent]:find("WHISPER Ali", 1, true) and sent[#sent]:find("a portal to Thunder Bluff", 1, true), "what the question says")
		check(Core.nextAction().kind == "idle" and Core.nextAction().text:find("Ali", 1, true), "the key waits for the answer: " .. Core.nextAction().kind .. " " .. tostring(Core.nextAction().text))
		trade("wtb port to tb pls", "Ali"); wait(10); settle()
		check(questions() == 1 and #invites == 0, "asked once")
		whisper("yes", "Ali"); settle()
		check(#invites == 1 and state("Ali") == "invited", "a yes is invited")

		-- no answer: the key offers it, and nothing goes by itself
		fresh(); trade("wtb port to tb", "Ali"); settle(); wait(20); settle()
		check(#invites == 0 and questions() == 1 and Core.nextAction().kind == "invite", "no answer: on the key")

		-- the answers
		for text, want in pairs({ ["Yes!"] = 1, ["yep im at the bank"] = 1, ["im here"] = 1, ["y"] = 1, ["ok"] = 1, ["+"] = 1, ["да"] = 1, ["yes pls"] = 1, ["undercity"] = 1,
			["yes im in uc"] = 1, ["inv"] = 1, ["sure, tb pls"] = 1,
			["no"] = 0, ["nope sorry"] = 0, ["im in org"] = 0, ["org"] = 0, ["no im in org"] = 0, ["yes in 5 min"] = 0, ["not yet"] = 0, ["omw"] = 0, ["stop"] = 0,
			["no thanks"] = 0, ["how much?"] = 0, ["bot?"] = 0, ["yes?"] = 0, ["who are you"] = 0, ["yes but im in org"] = 0, ["ok no"] = 0 }) do
			fresh(); trade("wtb port to tb", "Ali"); settle(); whisper(text, "Ali"); settle(); wait(5); settle()
			check(#invites == want, "'" .. text .. "': " .. #invites .. " invites")
		end
		-- "no" says where they are, not that they want nothing: not kept for good
		fresh(); db.refused = {}
		trade("wtb port to tb", "Ali"); settle(); whisper("no, im in org", "Ali")
		local e = row("Ali", "elsewhere", "a no to the question")
		check(next(db.refused) == nil and select(2, Core.held(e)) == "OG", "a no to the question is a place")
		whisper("im in uc now", "Ali"); whisper("inv", "Ali"); settle()
		check(#invites == 1, "here now, and asks")

		-- no question: who says where they are, /yell, with the whispers off, AFK, in somebody's group, a held player
		fresh(); trade("im in uc wtb port to tb", "Ali"); settle(); check(#invites == 1 and questions() == 0, "said they are here")
		fresh(); event("CHAT_MSG_YELL", "wtb port to tb", "Ali"); settle(); check(#invites == 1 and questions() == 0, "yelled next to us")
		fresh(); trade("im in org wtb port to tb", "Ali"); settle(); wait(30); check(#invites == 0 and questions() == 0, "said they are elsewhere")
		fresh(); whisper("inv", "Ali"); settle(); check(#invites == 1 and questions() == 0, "a whispered inv needs no question")
		db.autoWhisper = false
		fresh(); trade("wtb port to tb", "Ali"); settle(); check(#invites == 0 and #sent == 0 and Core.nextAction().kind == "invite", "whispers off: nobody can be asked, so it is on the key")
		db.autoWhisper = true; local ask = db.msg.askPlace; db.msg.askPlace = ""
		fresh(); trade("wtb port to tb", "Ali"); settle(); check(#invites == 0 and #sent == 0 and Core.nextAction().kind == "invite", "no text: on the key")
		db.msg.askPlace = ask
		db.autoWhisper = true
		fresh(); Core.setEnabled(false); trade("wtb port to tb", "Ali"); settle(); check(#sent == 0 and #invites == 0, "service off"); Core.setEnabled(true); settle()
		UnitIsGroupLeader = function() return false end
		fresh(); joins("Veli"); trade("wtb port to tb", "Ali"); settle(); wait(10); check(questions() == 0, "not our group: nobody is asked"); groupEnds()
		UnitIsGroupLeader = function() return true end
		-- a whisper that asks for a portal is answered with the question too; after their tip the count starts anew
		fresh(); whisper("port to tb", "Ali"); settle(); check(#invites == 0 and questions() == 1, "a whispered request is asked")
		-- the questions keep their distance
		fresh(); for i = 1, 5 do trade("wtb port to tb", "Musteri" .. i) end; settle(); check(questions() == 1, "one question at a time: " .. questions())
		for _ = 1, 30 do clock = clock + 1; handlers.tick() end; settle(); check(questions() == 5, "the others follow: " .. questions())
		-- "no thanks im in org": a refusal, and the place
		fresh(); trade("wtb port to tb", "Ali"); settle(); whisper("no thanks im in org", "Ali"); settle()
		check(db.holds.ali and db.holds.ali.refused and db.holds.ali.away and #invites == 0, "a refusal with a place in it"); db.refused = {}
		-- who was next to us in another city is asked anew
		fresh(); db.autoInvite = false; event("CHAT_MSG_YELL", "wtb port to tb", "Ali"); settle(); db.autoInvite = true
		GetRealZoneText = function() return "Orgrimmar" end; trade("wtb port to tb", "Ali"); settle()
		check(#invites == 0 and not Ask.isHere(Core.findByName("Ali")), "here was the city we left"); GetRealZoneText = function() return "Undercity" end
		-- the mage left the city after the question
		fresh(); trade("wtb port to tb", "Ali"); settle(); GetRealZoneText = function() return "Tirisfal Glades" end
		whisper("yes", "Ali"); settle(); check(#invites == 0, "not once we left the city"); GetRealZoneText = function() return "Undercity" end
		-- with auto-invite off the question is still asked, and a yes is as good as "inv"
		db.autoInvite = false
		fresh(); trade("wtb port to tb", "Ali"); settle(); whisper("yes", "Ali"); settle(); check(#invites == 1 and questions() == 1, "auto-invite off, a yes")
		fresh(); event("CHAT_MSG_YELL", "wtb port to tb", "Ali"); settle(); check(#invites == 0 and questions() == 0, "auto-invite off, yelled: on the key")
		db.autoInvite = true

		-- /who: from the key only
		db.askFirst, db.sameCity = false, true
		local function person(name, area) return { fullName = name, area = area } end
		local function press()
			local a = Core.nextAction()
			if a.kind == "who" then Ask.look(a.entry) end
			return a.kind
		end
		fresh(); trade("wtb port to tb", "Ali"); settle(); wait(5); settle()
		check(#invites == 0 and #searches == 0 and Core.nextAction().kind == "who", "/who waits for the key")
		check(press() == "who" and searches[1] == 'n-"Ali"' and Core.nextAction().kind == "idle", "the search: " .. tostring(searches[1]))
		found = { person("Alicia", "Orgrimmar"), person("Ali", "Undercity") }
		event("WHO_LIST_UPDATE"); settle(); check(#invites == 1, "/who: here, invited")
		fresh(); trade("wtb port to tb", "Ali"); press(); found = { person("Ali", "Orgrimmar") }; event("WHO_LIST_UPDATE"); settle()
		e = row("Ali", "elsewhere", "/who: in Orgrimmar")
		check(#invites == 0 and e.lookedAway.city == "OG" and Core.nextAction().kind == "idle", "/who: elsewhere")
		Core.invite(e); settle(); check(#invites == 1, "the Invite button still works")
		-- nothing found, and no answer at all: not locked, the mage's key invites
		fresh(); trade("wtb port to tb", "Ali"); press(); found = {}; event("WHO_LIST_UPDATE"); settle()
		check(#invites == 0 and Core.nextAction().kind == "invite", "/who: nobody found, the key invites")
		fresh(); trade("wtb port to tb", "Ali"); press(); clock = clock + 7; settle()
		check(#invites == 0 and Core.nextAction().kind == "invite", "/who: no answer, the key invites")
		-- a second customer within five seconds: the key counts down, no search and no invite
		fresh(); trade("wtb port to tb", "Ali"); trade("wtb port to tb", "Veli"); press(); found = { person("Ali", "Undercity") }; event("WHO_LIST_UPDATE"); settle()
		check(Core.nextAction().kind == "idle" and Core.nextAction().text:find("Veli", 1, true) and #searches == 1, "the pause between two searches")
		clock = clock + 5; check(press() == "who" and #searches == 2, "then the next one")
		-- whispers "inv" after it: they ask for the invite themselves
		fresh(); trade("wtb port to tb", "Ali"); press(); found = { person("Ali", "Orgrimmar") }; event("WHO_LIST_UPDATE"); settle(); clock = clock + 60
		whisper("inv", "Ali"); settle(); check(#invites == 1, "/who: elsewhere, then whispers inv")
		-- the game refuses the search
		local send = C_FriendList.SendWho; C_FriendList.SendWho = function() error("refused") end
		fresh(); trade("wtb port to tb", "Ali"); press(); settle(); check(Core.nextAction().kind == "invite", "/who: refused, the key invites"); C_FriendList.SendWho = send
		-- the game's own pause, the player's own search, "stop" and the service switched off while we wait
		WHO_COOLDOWN = "You must wait %d seconds before searching again."
		fresh(); trade("wtb port to tb", "Ali"); press(); event("CHAT_MSG_SYSTEM", "You must wait 12 seconds before searching again.")
		check(ns.Who.wait() == 12 and Core.nextAction().kind == "idle", "the game's pause: " .. ns.Who.wait())
		clock = clock + 12; check(Core.nextAction().kind == "who", "looked up after it"); WHO_COOLDOWN = nil
		fresh(); trade("wtb port to tb", "Ali"); press(); whisper("stop", "Ali"); found = { person("Ali", "Undercity") }; event("WHO_LIST_UPDATE"); settle()
		check(#invites == 0, "stop while we look"); db.refused = {}
		fresh(); trade("wtb port to tb", "Ali"); press(); Core.setEnabled(false); event("WHO_LIST_UPDATE"); settle()
		check(#invites == 0 and #sent == 0, "service off while we look"); Core.setEnabled(true); settle()
		-- switched off while two wait: the fresh one is invited, the old one stays on the key
		fresh(); trade("wtb port to tb", "Eski"); wait(125); trade("wtb port to tb", "Ali"); settle(); check(#invites == 0, "/who: both wait")
		db.sameCity = false; wait(5); settle(); check(#invites == 1 and invites[1] == "Ali" and state("Eski") == "new", "/who switched off: " .. #invites); db.sameCity = true
		-- not out of the city, not while the answer is on its way, and the one who asked first comes first
		do
			local inCity, can, e = Core.inCity, Core.lib.invite, nil
			fresh(); trade("wtb port to tb", "Bir"); wait(2); trade("wtb port to tb", "Iki"); settle()
			e = Core.findByName("Bir"); check(e and e.placeWait, "/who off: waits")
			e.looking = {}; db.sameCity = false; Core.inCity = function() return false end; wait(5); settle(); check(#invites == 0, "/who off: not from out in the world")
			Core.inCity = inCity; wait(5); settle(); check(#invites == 0, "/who off: the look is on its way")
			e.looking = nil; wait(5); settle(); check(#invites == 1 and invites[1] == "Bir", "/who off: then decided"); db.sameCity = true
			local order = {}
			fresh(); trade("wtb port to tb", "Bir"); wait(2); trade("wtb port to tb", "Iki"); settle()
			Core.lib.invite = function(o) order[#order + 1] = o.short end; db.sameCity = false; wait(5); settle(); Core.lib.invite = can; db.sameCity = true
			check(order[1] == "Bir" and order[2] == "Iki", "/who off: first come, first served: " .. table.concat(order, " "))
		end
		-- one choice of four: each one's first step for a customer who does not say where they are
		for mode, want in pairs({ now = "1 0 idle", ask = "0 1 idle", who = "0 0 who", key = "0 0 invite" }) do
			ns.Ask.setMode(mode); fresh(); trade("wtb port to tb", "Ali"); settle()
			local a = Core.nextAction()
			local got = #invites .. " " .. questions() .. " " .. (#invites + questions() > 0 and "idle" or a.kind)
			check(ns.Ask.mode() == mode and got == want, "the choice " .. mode .. ": " .. got)
		end
		-- never more than 4 whispers and 2 invites in half an hour, whatever they answer
		ns.Ask.setMode("ask")
		fresh()
		for _ = 1, 20 do trade("wtb port to tb", "Ali"); settle(); whisper("yes", "Ali"); settle(); event("CHAT_MSG_SYSTEM", "Ali is already in a group."); settle(); wait(60); settle() end
		check(#invites <= 2 and whispers("Ali") <= 4, "the limits: " .. #invites .. " invites, " .. whispers("Ali") .. " whispers")
		print("  ask: the question, 28 answers and /who")
		db.askFirst, db.sameCity, C_FriendList = false, false, list
		db.keepWater, db.keepFood, db.sellWater, db.sellFood = keep[1], keep[2], keep[3], keep[4]
		reset(); db.holds = {}
	end

	-- 19c. channels by their number, "uc > og", the player's own words, {from} and the two "Portal open" boxes
	do
		local Words, channel, info, chat = ns.Words, GetChannelName, C_ChatInfo, {}
		local savedListen, savedAds = db.chanListen, db.adChannels
		local function check(ok, what) if not ok then error("0.5.13: " .. what) end end
		local function fresh() reset(); db.holds, db.refused = {}, {} end
		local function line(name, zone, text, who) event("CHAT_MSG_CHANNEL", text, who, nil, name, nil, nil, zone, nil, name:gsub("^%d+%. ", "")) end
		GetChannelName = function(i) local c = chat[i]; if c then return i, c[1] end return 0 end
		C_ChatInfo = { GetChannelInfoFromIdentifier = function(name) for _, c in pairs(chat) do if c[1] == name then return { zoneChannelID = c[2] } end end end }
		local function rows() local s = {}; for _, r in ipairs(Core.channelRows()) do s[#s + 1] = r.key end; return table.concat(s, ",") end

		-- the Russian game: the numbers tell, and a saved setting of the old name is carried over once
		chat = { { "Общий: Подгород", 1 }, { "Торговля: Город", 2 }, { "МагТакси", 0 }, { "ПоискСпутников", 26 } }
		db.chanMoved, db.chanListen, db.adChannels = nil, { ["Общий: Подгород"] = false, ["Общий: Город"] = true }, { trade = true, ["Торговля: Город"] = false, ["Торговля: Подгород"] = true }
		check(rows() == "say,yell,general,trade,МагТакси,lookingforgroup", "keys by number: " .. rows())
		check(db.chanListen.general == false and not Core.listens("general") and db.chanListen["Общий: Подгород"] == nil, "a saved setting moves to the channel's key")
		check(db.adChannels.trade == false and db.adChannels["Торговля: Город"] == nil, "the advert's too")
		db.adChannels.trade = true
		chat[2][1] = "Торговля: Подгород"; rows()
		check(db.adChannels.trade == true and db.adChannels["Торговля: Подгород"] == nil, "carried once only")
		db.chanListen = {}
		fresh(); line("2. Торговля: Город", 2, "wtb port to tb", "Ali"); settle()
		check(#invites == 1 and Core.findByName("Ali").source == "Trade", "Trade is read in every language")
		fresh(); line("5. Торговля: Город", 0, "wtb port to tb", "Ali"); settle()
		check(#invites == 0 and not Core.findByName("Ali"), "a channel of the players' own with such a name is not")
		-- the English game: nothing changes, with the numbers or without them
		chat = { { "General - Undercity", 1 }, { "Trade - City", 2 }, { "LocalDefense - Undercity", 22 }, { "LookingForGroup", 26 }, { "Trade (Services) - City", 42 }, { "Trade (Local) - City", 46 }, { "world", 0 } }
		local with = rows(); C_ChatInfo = nil
		check(with == rows(), "the English keys: " .. with .. " / " .. rows())
		C_ChatInfo = { GetChannelInfoFromIdentifier = function() error("no such channel") end }
		check(with == rows(), "an error of the game's")
		GetChannelName, C_ChatInfo, db.chanListen, db.adChannels, db.chanMoved = channel, info, savedListen, savedAds, nil

		-- "uc > og"
		local function reads(text, here) return ns.Parser.parse(text, false, here and nil or nil, here) end
		for _, text in ipairs({ "WTB UC > OG", "LF UC 2 OG", "wtb undercity -> orgrimmar pls", "wtb uc>og", "lf uc - og", "WTB UC > OG 50s", "need uc to og" }) do
			local r = reads(text, "UC")
			check(r and r.dest == "OG" and r.portal and r.here and not r.unsure, "a way: " .. text)
			r = reads(text, "TB")
			check(r and r.dest == "OG" and not r.here and ns.Parser.whereabouts(text, "TB") == "UC", "a way from another city: " .. text)
			check(not reads(text, "OG"), "a way to our city: " .. text)
		end
		for _, text in ipairs({ "UC > OG", "uc to og", "uc->og", "UC > OG portal" }) do
			local r = reads(text, "UC")
			check(r and r.dest == "OG", "a bare way: " .. text)
		end
		check(reads("UC > OG", "UC").unsure and reads("uc to og", "UC").unsure, "a bare way is not sure")
		for _, text in ipairs({ "UC > OG 50s", "Portals UC > OG TB 50s", "UC > OG / TB 50s each", "WTS UC > OG", "WTS uc 2 og", "running uc to og need healer", "lfg uc > og boat",
			"uc to og open", "uc > uc", "og / tb", "anyone going uc to og by zeppelin", "uc > og > tb" }) do
			check(not reads(text, "UC"), "no request: " .. text)
		end
		for _, text in ipairs({ "port to tb - uc", "lf port to tb > uc", "wtb port tb - uc" }) do check(not ns.Parser.route(text), "not a way: " .. text) end
		fresh(); trade("UC > OG", "Ali"); settle(); wait(5)
		row("Ali", "unsure", "a bare way"); check(#invites == 0 and #sent == 0, "a bare way gets nothing by itself")
		fresh(); trade("LF UC > OG", "Ali"); settle(); check(#invites == 1, "a way with a word that asks")
		fresh(); trade("LF OG > TB", "Ali"); settle(); row("Ali", "elsewhere", "a way from another city"); check(#invites == 0, "a way from another city")

		for _, text in ipairs({ "wtb portt OG", "portt og", "LF protal to og", "any mage poort og pls", "wtb portall to org" }) do -- as seen in chat
			local r = reads(text, "UC"); check(r and r.portal and r.dest == "OG", "a typing error: " .. text)
		end
		for text, want in pairs({ ["LF portal for  under"] = "UC", ["wtb port to under pls"] = "UC", ["wtb port tb under 50s"] = "TB",
			["any mage portal for under 1g to tb"] = "TB", ["LF port to tb, portal for under 50s?"] = "TB" }) do
			local r = reads(text, "OG"); check(r and r.dest == want, "under: " .. text)
		end
		for _, text in ipairs({ "wtb portal for under 1g", "need port for under a gold", "wts portal to under cost", "any port for under lvl 20" }) do
			local r = reads(text, "OG"); check(not (r and r.dest), "a price, no city: " .. text)
		end
		check(not reads("LF prot for og", "UC") and not reads("wts portt og", "UC"), "no portal: prot, a seller")
		-- own words: nothing saved, nothing changes (the parser itself is asked)
		check(ns.Parser.parse == Words.parse and not ns.Parser.parse("куплю портал", false), "no own words: not read")
		local function norm(s) return (Words.normalize(s)) end
		check(norm("КУПЛЮ Портал, в Ёлку!") == " куплю портал в елку " and norm("ÇIĞ İstanbul IŞIK") == " çiğ istanbul işik " and norm("ΑΘΗΝΑ Žluť ŻÓŁW") == " αθηνα žluť żółw ", "small letters")
		check(norm("|cff0070dd|Hspell:1|h[Портал: Подгород]|h|r?!") == " портал подгород ", "links and signs")
		check(select(2, Words.normalize("Привет")) == 6, "letters are counted, not bytes")
		local list, dropped = Words.split("портал,  ПОРТАЛ, a, и, x, 传送, the, куплю")
		check(#list == 3 and list[1].word == "портал" and list[2].word == "传送" and #dropped == 4, "short and common words are left out: " .. #list .. "/" .. #dropped)
		for _, bad in ipairs({ "x", 5, { portal = 7, cities = "no" }, { cities = { OG = true } } }) do
			db.words = bad; Words.changed(); ns.Parser.parse("wtb port to tb", false); ns.Parser.refuses("ok")
		end
		db.words = {}; Words.changed(); Words.addPack(Words.PACKS[1])
		local before = db.words.portal; Words.addPack(Words.PACKS[1]); check(db.words.portal == before, "a ready list is added once")
		db.words.portal = db.words.portal .. ", 传送"; Words.changed()
		local r = Words.parse("Куплю портал в Громовой Утёс", false, nil, "UC")
		check(r and r.portal and r.dest == "TB" and r.ownWord and not r.wants, "Russian: a portal and the city")
		r = Words.parse("wtb port Оргриммар", false, nil, "UC"); check(r and r.dest == "OG" and not r.ownWord, "an English request with an own city name")
		check(not Words.parse("продам портал Громовой Утёс", false, nil, "UC") and not Words.parse("wts портал Громовой Утес", false, nil, "UC"), "sellers")
		check(not Words.parse("куплю портал Штормград", false, { OG = true, TB = true }, "UC"), "a city we cannot open")
		check(not Words.parse("wtb port Штормград", false, { OG = true, TB = true }, "UC"), "nor with an English request")
		check(not Words.parse("куплю портал Подгород", false, nil, "UC"), "the city we stand in")
		check(not Words.parse("наша группа прошла через портал и теперь все стоят в Громовой Утёс", false, nil, "UC"), "a story with a portal in it")
		check(not Words.parse("куплю портал " .. ("ещё "):rep(40), false, nil, "UC") and Words.parse("куплю портал " .. ("ещё "):rep(30), false, nil, "UC"), "140 letters, not bytes")
		r = Words.parse("有人传送吗?", false, nil, "UC"); check(r and r.portal, "words written without spaces")
		check(not Words.parse("портальный камень где то рядом лежит", false, nil, "UC"), "whole words only")
		-- by itself nothing goes out for them, whatever the settings
		for _, s in ipairs({ { true, false, false }, { true, true, false }, { false, true, true } }) do
			db.autoInvite, db.askFirst, db.sameCity = s[1], s[2], s[3]
			fresh(); trade("куплю портал в тандер блафф", "Ali"); whisper("инв", "Veli"); settle(); wait(30); settle()
			check(#invites == 0 and #sent == 0 and state == nil, "own words: " .. #invites .. " invites, " .. #sent .. " lines")
			check(Core.findByName("Ali").dest == "TB" and Core.findByName("Veli"), "own words: they are on the list")
		end
		db.autoInvite, db.askFirst, db.sameCity = true, false, false
		Core.invite(Core.findByName("Ali")); settle(); check(#invites == 1, "own words: the button invites")
		fresh(); trade("куплю портал в тандер блафф", "Ali"); settle(); trade("wtb port to tb", "Ali"); settle(); check(#invites == 1, "asked again in English: as any request")
		fresh(); trade("wtb port to tb", "Ali"); whisper("не пиши мне", "Ali"); settle()
		check(Core.held(Core.findByName("Ali")) ~= nil and whispers("Ali") == 0, "an own word for stop"); db.refused = {}
		fresh(); trade("UC > OG", "Ali"); trade("куплю портал", "Ali"); settle(); check(#invites == 0 and #sent == 0, "own words make no unsure row sure")
		-- the window
		ns.UI.wordsToggle(); local w = ns.UI.wordsWin
		check(w and w.frame:IsShown(), "the window opens")
		check(ns.UI.wordsTry("куплю портал в Громовой Утёс"):find("Thunder Bluff", 1, true) and ns.UI.wordsTry("куплю портал в Громовой Утёс"):find("on your key", 1, true), "trying a line")
		check(ns.UI.wordsTry("продам портал"):find("Skipped", 1, true) and ns.UI.wordsTry("wtb port to tb"):find("by itself", 1, true) and ns.UI.wordsTry("hello") == "No request." and ns.UI.wordsTry("") == "", "what trying says")
		check(#sent == 0 or whispers("Ali") == 0, "trying sends nothing")
		-- the pool: pick a list on the left, add with Enter (several with commas, none twice), click a word to change it,
		-- its X to take it out; the saved text stays one line with commas
		local function listOf(s) for _, b in ipairs(w.lists) do if b.sel == s then return b end end end
		listOf("water")._OnClick(listOf("water"))
		local before = #Words.parts(Words.saved().water)
		w.add:SetText("ウォーター, 水, ВОДА"); w.add._OnEnterPressed(w.add)
		local water = Words.parts(Words.saved().water)
		check(#water == before + 2 and water[#water] == "水" and w.cells[#water]._shown, "pool: two new words, вода not twice")
		w.cells[#water]._OnClick(w.cells[#water]); check(w.add:GetText() == "水" and w.addBtn:GetText() == "Save", "pool: a click on a word puts it in the box")
		w.add:SetText("お水"); w.add._OnEnterPressed(w.add)
		water = Words.parts(Words.saved().water)
		check(water[#water] == "お水" and #water == before + 2, "pool: the word is changed in its place")
		w.cells[#water].del._OnClick(w.cells[#water].del)
		check(#Words.parts(Words.saved().water) == before + 1 and not Words.saved().water:find("お水", 1, true), "pool: X takes it out")
		check(Words.parse("ウォーター下さい", false, nil, "UC"), "pool: an added word is read at once")
		listOf("city:OG")._OnClick(listOf("city:OG"))
		check(w.title:GetText() == "Orgrimmar" and w.addBtn:GetText() == "Add", "pool: a city's words")
		w.add:SetText("オーグリマー"); w.add._OnEnterPressed(w.add)
		check(Words.saved().cities.OG:find("オーグリマー", 1, true), "pool: a city's own name")
		print("  words pool: water=" .. Words.saved().water .. " | OG=" .. Words.saved().cities.OG)
		ns.UI.wordsToggle(); check(not w.frame:IsShown(), "and closes")
		db.words = nil; Words.changed()

		-- {from} in a chat channel, and not in yell; left out by who does not want it
		local target, msgAd, links, spell = Core.adTarget, db.msg.ad, db.adLinks, C_Spell
		C_Spell = setmetatable({ GetSpellLink = function() return "|Hspell:1|h[P]|h" end }, { __index = spell })
		Core.adTarget = function(kind) return kind == "yell" and "yell" or "trade" end
		local all = Core.destList(true)
		local linked = {}; for i = 1, #Core.offerDests() do linked[i] = "|Hspell:1|h[P]|h" end; linked = table.concat(linked, " ")
		for _, c in ipairs({
			{ "WTS {from}{dests}", false, nil, "WTS portals UC 2 " .. all }, { "WTS {from}{dests}", false, "yell", "WTS portals to " .. all },
			{ "WTS {dests}", false, nil, "WTS portals to " .. all }, { "{from}mage: {dests}", false, nil, "UC 2 mage: portals to " .. all },
			{ "WTS {from}{dests}", true, nil, "WTS UC 2 " .. linked }, { "WTS {from}{dests}", true, "yell", "WTS " .. linked }, { "WTS {dests}", true, nil, "WTS " .. linked },
		}) do
			db.msg.ad, db.adLinks = c[1], c[2]
			local s = Core.adText(false, c[3])
			check(s == c[4], "{from}: " .. s .. " instead of " .. c[4])
		end
		Core.adTarget, db.msg.ad, db.adLinks, C_Spell = target, msgAd, links, spell
		-- the "Portal open" box
		local standing = Core.openPortal; Core.openPortal = function() return "TB", 30 end
		db.portalAdOn = true; check(Core.portalCalls() == "TB", "the horn calls for the open portal")
		db.portalAdOn = false; check(Core.portalCalls() == nil, "switched off it does not")
		fresh(); Core.portalAdvertise("TB"); check(#sent == 0, "nor does the countdown")
		Core.openPortal, db.portalAdOn = standing, true

		-- whisper to who joins the standing portal
		for _, on in ipairs({ true, false }) do
			db.portalUpWhisper = on
			fresh(); trade("wtb port to tb", "Ali"); settle(); joins("Ali")
			local open = Core.openPortal; Core.openPortal = function() return "TB", 30 end
			fresh(); whisper("inv tb", "Veli"); settle(); joins("Veli"); settle()
			local said = false; for _, s in ipairs(sent) do if s:find("is up, click it", 1, true) then said = true end end
			Core.openPortal = open; groupEnds()
			check(said == on, "the whisper to who joins the open portal: " .. tostring(on) .. " / " .. tostring(said))
		end
		db.portalUpWhisper = true
		print("  0.5.13: channels by number, ways, own words, the boxes")
		fresh()
	end

	-- 20. what one player gets by itself in 30 minutes: 2 invites, 4 whispers
	reset()
	for _ = 1, 8 do trade("WTB port to TB", "Giripcikan"); joins("Giripcikan"); groupEnds(); settle(); wait(130) end
	print("  joins and leaves 8 times in 20 minutes: " .. #invites .. " invites, " .. whispers("Giripcikan") .. " whispers")
	if #invites ~= 2 or whispers("Giripcikan") > 4 then error("limit: 2 invites, 4 whispers") end
	trade("WTB port to TB", "Giripcikan")
	row("Giripcikan", "limit", "the limit"); Core.invite(Core.findByName("Giripcikan"))
	if #invites ~= 3 then error("limit: the mage's own press goes through") end
	reset()
	for _ = 1, 20 do trade("WTB port to TB", "Gruplu"); settle(); event("CHAT_MSG_SYSTEM", "Gruplu is already in a group."); settle(); wait(60) end
	print("  in another group, asks every minute for 20 minutes: " .. #invites .. " invites, " .. whispers("Gruplu") .. " whispers")
	if #invites > 2 or whispers("Gruplu") > 4 then error("limit: who is in another group") end
	-- the price question is answered within the same four
	reset()
	for _ = 1, 10 do whisper("how much?", "Soran"); settle(); wait(65) end
	if whispers("Soran") > 4 then error("limit: the price answer counts: " .. whispers("Soran")) end

	-- 20b. found by the review of these rules
	do
		-- "stop" while the button already offers them: the very next press leaves them alone
		reset(); db.autoInvite = false
		trade("WTB port to TB", "Bekle"); ns.UI.applyAction(); whisper("stop", "Bekle")
		key._PostClick(key, "LeftButton", true); key._PostClick(key, "LeftButton", false)
		expect(0, "'stop' a moment before the press")
		-- one press does one thing, however long it is held and whatever comes in between
		reset()
		trade("WTB port to TB", "Uzunbir"); trade("WTB port to TB", "Uzuniki")
		ns.UI.applyAction(); key._PostClick(key, "LeftButton", true); clock = clock + 0.7; handlers.tick(); key._PostClick(key, "LeftButton", false)
		expect(1, "the key held for 0.7 s over a tick")
		key._PostClick(key, "LeftButton", true); key._PostClick(key, "LeftButton", false)
		expect(2, "and pressed again")
		reset()
		whisper("water pls", "Alici"); joins("Alici"); trade("WTB port to TB", "Sonraki"); trade("WTB port to TB", "Sonraki")
		local open, near, dist = InitiateTrade, CheckInteractDistance, Core.nextAction
		local real = Core.nextAction
		Core.nextAction = function() return { kind = "trade", entry = Core.findByName("Alici"), icon = 1, text = "trade" } end
		InitiateTrade = function() end
		ns.UI.applyAction(); key._PostClick(key, "LeftButton", true)
		Core.nextAction = real; Core.findByName("Alici").water = false; Core.findByName("Alici").served = true; Core.findByName("Alici").tipTraded = true
		ns.UI.applyAction(); clock = clock + 0.1; key._PostClick(key, "LeftButton", false)
		InitiateTrade = open
		if #invites ~= 0 then error("press: a trade opened by the press, then an invite nobody pressed for") end
		-- the spell does not change under a held key
		reset()
		ns.UI.applyAction()
		local spell, kind = key["@spell"], key["@type"]
		key._PostClick(key, "LeftButton", true)
		Core.nextAction = function() return { kind = "spell", spell = "Baska Bir Buyu", icon = 1, text = "x" } end
		ns.UI.applyAction()
		if key["@spell"] ~= spell or key["@type"] ~= kind then error("press: the spell changed under the held key") end
		key._PostClick(key, "LeftButton", false)
		if key["@spell"] ~= "Baska Bir Buyu" then error("press: after the release the button is set") end
		Core.nextAction = real; ns.UI.applyAction()
		-- 25 requests nobody pressed for: a whispered "inv" still gets its place
		reset()
		for i = 1, 25 do trade("WTB port to TB", "Dolu" .. string.char(96 + i)) end
		whisper("inv", "Wanda")
		expect(1, "a full queue, then a whispered 'inv'")
		if invites[1] ~= "Wanda" or #Core.queue ~= 25 or Core.findByName("Dolua") then error("full queue: the oldest public row gives its place") end
		trade("WTB port to TB", "Yenibiri")
		if Core.findByName("Yenibiri") then error("full queue: another public one waits for a place") end
		wait(310); trade("WTB port to TB", "Yenibiri")
		if not Core.findByName("Yenibiri") then error("full queue: requests too old for the key give their place") end
		-- a raid is made by the mage's press only
		reset()
		local raid, party, asked = db.autoRaid, C_PartyInfo, 0
		db.autoRaid = true
		C_PartyInfo = { ConvertToRaid = function() asked = asked + 1 end }
		joins("Bir", "Iki", "Uc", "Dort"); whisper("inv", "Besinci"); settle()
		if asked ~= 0 or whispers("Besinci") ~= 1 or Core.ourRaid then error("raid: not outside a press; they are told the group is full") end
		local a2 = Core.nextAction()
		if a2.kind ~= "invite" then error("raid: the key offers it: " .. tostring(a2.text)) end
		press()
		if asked ~= 1 then error("raid: the press makes it: " .. asked) end
		C_PartyInfo, db.autoRaid = party, raid
		-- the service off: whoever joins, is in another group, or was invited a moment ago hears nothing
		reset(); db.tipFirst = true
		for i, how in ipairs({ "joins", "grouped", "pressed" }) do
			reset()
			local who = "Kapan" .. ("abc"):sub(i, i)
			trade("WTB port to TB", who); Core.invite(Core.findByName(who))
			if how ~= "pressed" then settle() end
			for s = #sent, 1, -1 do sent[s] = nil end
			Core.setEnabled(false)
			if how == "joins" then joins(who) elseif how == "grouped" then event("CHAT_MSG_SYSTEM", who .. " is already in a group.") end
			settle()
			if whispers(who) ~= 0 then error("service off: a whisper after it: " .. how) end
			db.enabled = true
		end
		-- "tip first" is told once the city is known, when the invite could not say it
		reset()
		whisper("inv", "Eda"); settle(); whisper("tb", "Eda"); joins("Eda"); settle()
		local first = 0
		for _, s in ipairs(sent) do if s:lower():find("tip", 1, true) and s:find("WHISPER Eda", 1, true) and not s:find("Inviting", 1, true) then first = first + 1 end end
		if first ~= 1 then error("tip first: asked " .. first .. " times") end
		db.tipFirst = false
		groupEnds()
		-- the release that never came: the next press is right again, and a lone release (/click) works
		reset(); ns.UI.applyAction()
		key._PreClick(key, "LeftButton", true); key._PostClick(key, "LeftButton", true)
		trade("WTB port to TB", "Yeniis"); ns.UI.applyAction()
		key._PreClick(key, "LeftButton", true)
		if key["@type"] then error("press: the old spell after a lost release") end
		key._PostClick(key, "LeftButton", true)
		expect(1, "a press after a lost release")
		trade("WTB port to TB", "Yeniki"); clock = clock + 60; ns.UI.applyAction()
		key._PreClick(key, "LeftButton", false); key._PostClick(key, "LeftButton", false)
		expect(2, "/click a minute after a lost release")
		-- the service off: the mage's own trade whisper and the thanks still go out, a decline takes the row off
		reset()
		whisper("inv", "Kapali"); settle(); Core.setEnabled(false)
		event("CHAT_MSG_SYSTEM", "Kapali declines your group invitation.")
		if Core.findByName("Kapali") or Core.askedAgain() then error("service off: the declined row goes, with no question") end
		db.enabled = true
		-- a full queue never drops the one the mage is being asked about
		reset()
		whisper("inv", "Sorulan"); settle(); event("CHAT_MSG_SYSTEM", "Sorulan declines your group invitation.")
		if not Core.askedAgain() then error("full queue: the question is open") end
		for i = 1, 26 do trade("WTB port to TB", "Dolar" .. string.char(96 + i)) end
		if not (Core.askedAgain() and Core.findByName("Sorulan")) then error("full queue: the question lost its row") end
		-- our mark: the game runs the button once per press, at the release for a mouse click, at the press for a key with
		-- "cast on key down". Either way /tm runs once, alone or before a portal, and not again on a quick second press
		for _, alone in ipairs({ true, false }) do
			for _, onDown in ipairs({ true, false }) do
				reset()
				local ran, tried, markClicked = 0, false, Core.markClicked
				Core.markClicked = function() tried = true end
				Core.nextAction = function()
					if alone then return not tried and { kind = "mark", marker = 1, icon = 1, text = "mark" } or { kind = "idle", icon = 1, text = "idle" } end
					return { kind = "spell", spell = "Portal X", icon = 1, text = "portal", markWith = not tried and 1 or nil }
				end
				local function edge(down)
					key._PreClick(key, "LeftButton", down)
					if down == onDown and key["@type"] == "macro" and tostring(key["@macrotext"]):find("/tm", 1, true) then ran = ran + 1 end
					key._PostClick(key, "LeftButton", down)
				end
				ns.UI.applyAction()
				edge(true); clock = clock + 0.1; edge(false); clock = clock + 0.1; edge(true); clock = clock + 0.1; edge(false)
				Core.markClicked, Core.nextAction = markClicked, real
				if ran ~= 1 then error("mark: /tm ran " .. ran .. " times, alone " .. tostring(alone) .. ", on key down " .. tostring(onDown)) end
			end
		end
		ns.UI.applyAction()
		-- cut inside a colour code
		for n = 235, 254 do
			local cut = Core.cutChat(("x"):rep(n) .. "|cffffff00|Hworldmap:1:2:3|h[Pin]|h|r")
			if cut:find("|", 1, true) then error("cut: half a code at " .. n .. ": " .. cut:sub(-12)) end
		end
		db.autoInvite = true
	end

	-- 16. after a /reload: the saved settings alone know who declined
	reset()
	trade("WTB port to TB", "Redci"); trade("WTB port to TB, im in org", "Uzakta"); decline("Redci"); trade("WTB port to TB", "Davetli")
	whisper("inv", "Inatci"); decline("Inatci"); whisper("inv", "Inatci"); decline("Inatci")
	expect(4, "before the /reload")
	handlers.frame = nil
	local again = {}
	for _, f in ipairs({ "Data", "Parser", "Core", "Who", "Ask", "Words", "Travel", "UI", "WordsUI", "TravelUI" }) do assert(loadfile(dir .. "/" .. f .. ".lua"))("PortalForever", again) end
	event("PLAYER_LOGIN")
	again.Core.db().enabled = true
	if #again.Core.queue ~= 0 then error("invites: the queue should be empty after a /reload") end
	trade("WTB port to TB", "Redci"); whisper("port to tb pls", "Redci"); trade("WTB port to TB", "Uzakta")
	whisper("stop spam inviting me", "Davetli"); trade("WTB port to TB", "Davetli")
	whisper("inv", "Inatci"); trade("port to tb inv pls", "Inatci")
	expect(4, "after a /reload")
	if again.Core.held(again.Core.findByName("Redci")) ~= "declined" then error("invites: the decline should live through a /reload") end
	clock = clock + 1801
	handlers.frame = nil
	again = {}
	for _, f in ipairs({ "Data", "Parser", "Core", "Who", "Ask", "Words", "Travel", "UI", "WordsUI", "TravelUI" }) do assert(loadfile(dir .. "/" .. f .. ".lua"))("PortalForever", again) end
	event("PLAYER_LOGIN")
	if next(again.Core.db().holds) then error("invites: old holds should be forgotten at login") end

	-- updated while the game was open: the new files are not there
	do
		local tick, said, show, part = handlers.tick, 0, print, {}
		handlers.frame = nil
		for _, f in ipairs({ "Data", "Parser", "Core", "Travel", "UI", "TravelUI" }) do
			local chunk = loadfile(dir .. "/" .. f .. ".lua")
			if chunk then chunk("PortalForever", part) end
		end
		print = function(s) if tostring(s):find("start it again", 1, true) then said = said + 1 end end
		event("PLAYER_LOGIN"); SlashCmdList.PORTALFOREVER("")
		print = show
		if said ~= 2 or handlers.tick ~= tick then error("missing files: said " .. said .. " times") end
	end

	-- the texts: every version of every one of them, as another mage with this addon would hear it, and never twice in a row
	do
		local Core, P = ns.Core, ns.Parser
		local db = Core.db()
		local vary, msg, fill = db.varyText, db.msg, {}
		local function check(ok, what) if not ok then error("texts: " .. what) end end
		db.varyText, db.msg = true, {}
		for k, v in pairs(ns.DEFAULTS.msg) do db.msg[k] = v end
		local e = { short = "Aaaaaaaaaaaa Bbbbbbbbbbbb", name = "Aaaaaaaaaaaa Bbbbbbbbbbbb", portal = true, dest = "TB" }
		local extra = { dests = "Org / UC / TB", gold = "20s", secs = "42", pin = "[Map Pin Location]", offer = "lvl 35 water", place = "Camp Mojache in Feralas", zone = "Feralas", from = "UC 2 ", route = "UC 2 Thunder Bluff" }
		local n = 0
		for key, default in pairs(ns.DEFAULTS.msg) do
			local all = Core.versions(key)
			check(#all >= 3 and all[1] == default, key .. " has " .. #all .. " versions")
			for _, v in ipairs(all) do
				n = n + 1
				local want, got = {}, {}
				for t in default:gmatch("{%a+}") do want[t] = true end
				for t in v:gmatch("{%a+}") do got[t] = true end
				for t in pairs(want) do check(got[t], key .. " without " .. t .. ": " .. v) end
				for t in pairs(got) do check(want[t], key .. " with " .. t .. ": " .. v) end
				local s = Core.fill(v, e, extra)
				check(#s <= 255 and not s:find("[{}]"), key .. ": " .. #s .. " letters: " .. s)
				-- what is said in public is no request for another mage's addon; a whisper is none where the default is none
				local public = key == "ad" or key == "remoteAd" or key == "portalAd"
				local known = { OG = true, UC = true, TB = true }
				if P.parse(s, not public, known, "UC") and (public or not P.parse(Core.fill(default, e, extra), true, known, "UC")) then fill[#fill + 1] = key .. ": " .. s end
			end
		end
		check(P.parse("LF port to TB /w me", false, { TB = true }, "UC"), "a customer who writes /w me")
		check(#fill == 0, "read as a request:\n" .. table.concat(fill, "\n"))
		-- by chance, never the one just sent, and all of them in the end
		local seen, last, count = {}, nil, 0
		for _ = 1, 200 do
			local shown = Core.text("invite")
			check(shown == Core.text("invite"), "the preview is what goes out")
			local t = Core.takeText("invite")
			check(t == shown and t ~= last, "the same text twice in a row")
			if not seen[t] then seen[t], count = true, count + 1 end
			last = t
		end
		check(count == #Core.versions("invite"), "only " .. count .. " of them are used")
		-- the player's own: one is always that one, more with " // ", empty is not sent
		db.msg.invite = "my own {name}"; check(Core.takeText("invite") == "my own {name}" and Core.takeText("invite") == "my own {name}", "an own text stays")
		db.msg.invite = "one // two //  // /w me // "; check(table.concat(Core.versions("invite"), "|") == "one|two|/w me", "own versions: " .. table.concat(Core.versions("invite"), "|"))
		local a, b = Core.takeText("invite"), Core.takeText("invite"); check(a ~= b, "own versions in turn")
		for _, v in ipairs({ "", " // " }) do db.msg.invite = v; check(Core.takeText("invite") == "", "empty is not sent") end
		db.msg.invite = nil; check(Core.takeText("invite") == "", "no text at all")
		-- switched off: always the first
		db.varyText, db.msg.invite = false, "one // two"
		for _ = 1, 5 do check(Core.takeText("invite") == "one" and Core.takeText("thanks") == ns.DEFAULTS.msg.thanks, "switched off: the first one") end
		-- the advert: what the preview shows is sent, and the next one is another
		db.varyText = true
		local said, send, target, sell, ready, lastSent = nil, SendChatMessage, Core.adTarget, db.sellPortals, Core.portalReady, nil
		SendChatMessage = function(t) said = t end
		Core.adTarget = function() return "yell" end
		Core.portalReady = function() return true end
		for _ = 1, 6 do
			clock = clock + 40
			local shown = Core.adText()
			Core.advertise()
			check(said == shown and said ~= lastSent, "the advert: " .. tostring(said) .. " / " .. tostring(shown))
			lastSent = said
		end
		SendChatMessage, Core.adTarget, Core.portalReady, db.sellPortals = send, target, ready, sell
		db.varyText, db.msg = vary, msg
		print("  texts: " .. n .. " versions, never the same twice in a row")
	end

	-- 21. settings of 0.5.12: auto-invite stays as it was, the two questions about the place are off
	local function login(change)
		change(PortalForeverDB)
		local lines, add = {}, DEFAULT_CHAT_FRAME.AddMessage
		DEFAULT_CHAT_FRAME.AddMessage = function(_, m) lines[#lines + 1] = m end
		handlers.frame = nil
		local new = {}
		for _, f in ipairs({ "Data", "Parser", "Core", "Who", "Ask", "Words", "Travel", "UI", "WordsUI", "TravelUI" }) do
			local chunk = loadfile(dir .. "/" .. f .. ".lua")
			if chunk then chunk("PortalForever", new) end
		end
		event("PLAYER_LOGIN")
		DEFAULT_CHAT_FRAME.AddMessage = add
		local said = 0
		for _, m in ipairs(lines) do if m:find("no longer invited by themselves", 1, true) then said = said + 1 end end
		return new.Core.db(), said
	end
	local old = { inv = db.msg.invite, where = db.msg.whereTo }
	local d, said = login(function(p)
		p.autoInvite, p.inviteByKey, p.askDeclined, p.declineWait, p.noTipWhisper = true, nil, nil, nil, nil
		p.msg.invite, p.msg.whereTo = "Hi {name}! Inviting you for {service}. I'm in {city}. Tips are welcome :)", "my own {name}"
	end)
	if not d.autoInvite or d.askFirst or d.sameCity or said ~= 0 or not d.askDeclined or d.declineWait ~= 5 or d.noTipWhisper then error("update: invites stay on, no question first, 5 minutes, no 'no tip' whisper") end
	if d.msg.invite ~= ns.DEFAULTS.msg.invite or d.msg.whereTo ~= "my own {name}" then error("update: the old default text is replaced, an own one stays") end
	d = login(function(p) p.autoInvite = false end)
	if d.autoInvite then error("update: who had switched it off keeps it off") end
	d = login(function(p) p.autoInvite, p.inviteByKey = false, true end) -- a test build of 0.5.13 had switched it off
	if not d.autoInvite or d.inviteByKey ~= nil then error("update: the test build's switch-off is taken back") end
	d = login(function(p) p.autoInvite = false end)
	if d.autoInvite then error("update: taken back once only") end
	-- the invite is one choice: a new install, the test builds' two boxes, and the four buttons of the settings page
	for want, set in pairs({ now = {}, who = { true, true, true }, key = { false, true, true }, ask = { true, true, false } }) do
		d = login(function(p) p.autoInvite, p.askFirst, p.sameCity = set[1], set[2], set[3] end)
		local got = d.autoInvite and (d.sameCity and not d.askFirst and "who" or d.askFirst and "ask" or "now") or not (d.askFirst or d.sameCity) and "key"
		if got ~= want then error("update: the invite choice is " .. tostring(got) .. ", not " .. want) end
	end
	do
		local create, radios = CreateFrame, {}
		CreateFrame = function(kind, name, parent, template, ...)
			local f = create(kind, name, parent, template, ...)
			if template == "UIRadioButtonTemplate" then f.SetChecked = function(self, v) self.on = v end; radios[#radios + 1] = f end
			return f
		end
		d = login(function(p) p.autoInvite, p.askFirst, p.sameCity = true, false, false end)
		SlashCmdList.PORTALFOREVER("")
		CreateFrame = create
		if #radios ~= 4 then error("the settings page shows " .. #radios .. " invite choices") end
		local seen = {}
		for _, r in ipairs(radios) do
			r._OnClick(r)
			local on = {}
			for _, o in ipairs(radios) do if o.on then on[#on + 1] = o.mode end end
			seen[#seen + 1] = table.concat(on, "+") .. "=" .. tostring(d.autoInvite) .. "/" .. tostring(d.askFirst) .. "/" .. tostring(d.sameCity)
		end
		local all = table.concat(seen, " ")
		if all ~= "now=true/false/false ask=true/true/false who=true/false/true key=false/false/false" then error("the invite choice: " .. all) end
		print("  the invite: one choice of four")
		d = login(function(p) p.autoInvite, p.askFirst, p.sameCity = true, false, false end)
	end
	-- the advert's {from}: once put in front of a saved {dests}, never again once the player took it out
	local ad = db.msg.ad
	for text, want in pairs({ [(ns.DEFAULTS.msg.ad:gsub("{from}", ""))] = ns.DEFAULTS.msg.ad, ["my {dests} here"] = "my {from}{dests} here", ["no city word"] = "no city word",
		["{from}- {dests}"] = "{from}- {dests}" }) do
		d = login(function(p) p.fromWord, p.msg.ad = nil, text end)
		if d.msg.ad ~= want then error("update: the advert: " .. d.msg.ad) end
		d = login(function(p) p.msg.ad = "my {dests} here" end)
		if d.msg.ad ~= "my {dests} here" then error("update: who takes {from} out keeps it out: " .. d.msg.ad) end
	end
	db.msg.ad = ad
	d = login(function(p) p.portalAdOn, p.portalUpWhisper, p.words = nil, nil, nil end)
	if d.portalAdOn ~= true or d.portalUpWhisper ~= true or type(d.words) ~= "table" then error("update: the new boxes start as it was before") end
	db.msg.invite, db.msg.whereTo = old.inv, old.where
	print("  update from 0.5.12: auto-invite as it was")

	handlers.frame, handlers.tick = saved.frame, saved.tick
	C_PartyInfo, InviteUnit, IsInGroup, UnitExists, UnitName, C_Map.GetBestMapForUnit = saved.party, saved.invite, saved.group, saved.exists, saved.name, saved.map
	GetRealZoneText, UnitIsGroupLeader, GetNumGroupMembers, time = saved.zone, saved.leader, saved.members, saved.time
	db.autoInvite, db.enabled, db.remoteOn, db.autoWhisper = saved.auto, saved.enabled, saved.remote, saved.whisper
	Core.clear()
end

-- The Travel window: what it says and lights up at every step, with the game's art and on a client without any of it
for _, withArt in ipairs({ true, false }) do
	local saved = { frame = handlers.frame, tick = handlers.tick, tex = C_Texture, map = C_Map, group = IsInGroup, exists = UnitExists, name = UnitName,
		rest = IsResting, count = GetItemCount, list = C_FriendList, visible = UnitIsVisible, time = time, popup = StaticPopup_Visible, db = PortalForeverDB }
	clock = clock + 5000
	local what = withArt and "with art: " or "without art: "
	local function check(ok, text) if not ok then error("travel window, " .. what .. text) end end
	local scrolls, rest, grouped = 0, false, false
	C_Texture = withArt and { GetAtlasInfo = function(n)
		if n:find("%-c60$") and n:find("artifacts") then return nil end
		return { file = 1, width = 10, height = 10, leftTexCoord = 0, rightTexCoord = 1, topTexCoord = 0, bottomTexCoord = 1 }
	end } or nil
	C_Map = { GetBestMapForUnit = function(u) return u == "player" and 1454 or 1444 end,
		GetMapInfo = function(id) for _, z in ipairs(ns.TRAVEL_ZONES) do if z.map == id then return { name = z.name } end end end }
	if withArt then
		C_Map.GetMapArtLayers = function() return { { layerWidth = 1002, layerHeight = 668, tileWidth = 256, tileHeight = 256 } } end
		C_Map.GetMapArtLayerTextures = function(m) local t = {}; for i = 1, 12 do t[i] = m * 100 + i end return t end
	end
	IsInGroup = function() return grouped end
	UnitExists = function(u) return u == "party1" and grouped end
	UnitName = function(u) if u == "player" then return "Mage" end if u == "party1" and grouped then return "Yolcu", "Dost" end end
	UnitIsVisible = function() return false end
	IsResting = function() return rest end
	GetItemCount = function(id) return id == 213548 and scrolls or 0 end
	bagItems = {}
	local wall = 9000000
	time = function() return wall end
	StaticPopup_Visible = nil
	PortalForeverDB = { lang = "en" }
	local people = {}
	C_FriendList = { SetWhoToUi = function() end, SendWho = function() end, GetNumWhoResults = function() return #people, #people end,
		GetWhoInfo = function(i) return people[i] end }
	handlers.frame = nil
	local new = {}
	for _, f in ipairs({ "Data", "Parser", "Core", "Who", "Ask", "Words", "Travel", "UI", "WordsUI", "TravelUI" }) do assert(loadfile(dir .. "/" .. f .. ".lua"))("PortalForever", new) end
	local event = function(...) handlers.frame._OnEvent(nil, ...) end
	local function settle() local list = timers; timers = {}; for _, f in ipairs(list) do pcall(f) end end
	event("PLAYER_LOGIN"); settle()
	local Travel, UI, back = new.Travel, new.UI, _G.PortalForeverTravel
	local win = back.content
	local function see() UI.applyAction(); UI.travelRefresh() end
	-- which step is lit; every step before it is ticked off
	local function lit()
		local at
		for i, st in ipairs(win.steps) do if st.lit._shown then check(not at, "one step at a time"); at = i end end
		for i, st in ipairs(win.steps) do check((st.number._text == "") == (i < (at or 5)), "step " .. i .. " ticked or not") end
		return at or 5
	end
	local function rowOf(name) for _, row in ipairs(win.rows) do if row._shown and row.row and row.row.short == name then return row end end end
	local function heads() local t = {}; for _, row in ipairs(win.rows) do if row.head._shown then t[#t + 1] = row.head.label._text end end return table.concat(t, " / ") end

	-- first opening, no scroll: said in the band and in the empty list
	UI.travelToggle(true); see()
	check(lit() == 1 and win.empty._shown and win.emptyTitle._text:find("No scroll", 1, true) and win.scrolls._text == "No scroll", "no scroll")
	check(win.note._text:find(new.SCROLL_NAME, 1, true) and win.rest._text == "Not in an inn", "why nobody can be asked")
	scrolls, rest = 2, true
	bagItems = { 213548 }
	C_Container.GetContainerItemInfo = function() return { stackCount = scrolls } end
	see()
	check(win.emptyTitle._text:find("Pick a zone", 1, true) and win.title._text == "Azeroth" and win.rest._text == "You are resting", "first opening")
	-- the zones by continent, with levels and inn towns; the island on both pages
	local function page() local t = {}; for _, b in ipairs(win.zones) do if b._shown then t[b.name._text] = b end end return t end
	local k = page()
	check(k["Feralas"] and k["Zephras Isle"] and not k["Badlands"], "the Kalimdor page")
	check(k["Feralas"].level._text == "40-50" and k["Feralas"].town._text == "Camp Mojache", "levels and the inn town")
	win.tabs[2]._OnClick(win.tabs[2])
	local e = page()
	check(e["Badlands"] and e["Zephras Isle"] and not e["Feralas"], "the Eastern Kingdoms page")
	local n, all = 0, {}
	for name in pairs(k) do all[name] = true end
	for name in pairs(e) do all[name] = true end
	for _ in pairs(all) do n = n + 1 end
	check(n == #Travel.zones(), "every zone has its place on a page: " .. n .. " of " .. #Travel.zones())

	-- searching: the page turns to the zone, its map is the header
	people[1] = { fullName = "Yolcu Dost", level = 45, classStr = "Druid", filename = "DRUID", raceStr = "Tauren", area = "Camp Mojache" }
	people[2] = { fullName = "Diger Dost", level = 46, classStr = "Priest", filename = "PRIEST", raceStr = "Troll", area = "Camp Mojache" }
	for i = 1, 14 do people[i + 2] = { fullName = "Uzak" .. ("abcdefghijklmn"):sub(i, i), level = 40, classStr = "Hunter", filename = "HUNTER", raceStr = "Orc", area = "Camp Mojache" } end
	people[17] = { fullName = "Disarida Biri", level = 40, classStr = "Hunter", filename = "HUNTER", raceStr = "Orc", area = "Gordunni Outpost" }
	Travel.search(Travel.findZone("feralas")); see()
	check(win.tabs[1].on and win.emptyTitle._text == "Searching Feralas..." and win.light._shown and win.again._off, "searching")
	check(#win.map.tiles == (withArt and 12 or 0), "the zone's map: " .. #win.map.tiles)
	event("WHO_LIST_UPDATE"); settle(); clock = clock + 10; see()
	print("  travel window " .. what .. win.foundText._text .. " | " .. heads())
	check(lit() == 2 and not win.empty._shown and win.title._text == "Feralas" and not win.again._off, "found")
	check(heads() == "May be in the inn (16)" and win.bar._shown and win.foundText._text:find("17 players, 16 in an inn town", 1, true), "one group and a scroll bar")
	local mine = rowOf("Yolcu Dost")
	check(mine.inn._shown and mine.go._shown and not mine.go._off and mine.go._text == "Ask" and mine.level._text == "45", "a player in the inn town")
	check(not withArt or mine.icon._atlas == "groupfinder-icon-class-druid-c60", "the class icon")
	-- scrolling ends with the last player, a new search starts at the top; who is not in an inn town is never listed
	win._OnMouseWheel(win, -20); see()
	check(rowOf("Uzakn") and not rowOf("Yolcu Dost") and not rowOf("Disarida Biri"), "the end of the list")
	win._OnMouseWheel(win, 20)

	-- asked: they wait, the others are held for the pause and the reason stands below; then everybody again
	mine.go._OnClick(mine.go); see()
	check(lit() == 3 and mine.state._text == "Waiting" and not mine.go._shown and mine.light._shown, "asked")
	check(rowOf("Diger Dost").go._off and win.note._text:find("before the next whisper", 1, true), "the pause and its reason")
	settle(); clock = clock + 6; wall = wall + 180; see()
	check(mine.state._text == "Waiting, 3 min" and not rowOf("Diger Dost").go._off, "after the pause")
	-- any other reason of Travel.whyNot (a limit on whispers, say) is shown the same way
	local whyNot = Travel.whyNot
	Travel.whyNot = function() return "Enough whispers for today." end
	see()
	check(rowOf("Diger Dost").go._off and win.note._text:find("Enough whispers for today.", 1, true), "a limit and its reason")
	Travel.whyNot = whyNot
	-- they answer, invite us, we are in their group, the key
	event("CHAT_MSG_WHISPER", "sure |cffff0000inv", "Yolcu Dost"); see()
	check(mine.go._shown and mine.go._text == "Invite" and mine.area._text == '"sure ||cffff0000inv"', "an answer")
	win.ear._OnEvent(win.ear, "PARTY_INVITE_REQUEST", "Yolcu Dost"); see()
	check(lit() == 3 and mine.state._text == "Invited you!" and win.next._text:find("accept the invite", 1, true), "their invite")
	win.ear._OnEvent(win.ear, "PARTY_INVITE_CANCEL"); see()
	check(mine.go._shown, "their invite ran out")
	win.ear._OnEvent(win.ear, "PARTY_INVITE_REQUEST", "Yabanci"); see()
	check(mine.go._shown, "a stranger's invite")
	grouped = true; event("GROUP_ROSTER_UPDATE"); see()
	check(lit() == 4 and mine.state._text == "In their group" and mine.tick._shown and win.next._text:find("Go to: Yolcu Dost", 1, true), "in their group")
	check(not win.note._text:find("You are in a group", 1, true), "the group is the plan, no reason to show")
	grouped = false; event("GROUP_ROSTER_UPDATE")

	-- the whisper's sheet: the whole text, typed over several lines it is still one, and the default again
	win.writing._OnClick(win.writing); win.edit.HasFocus = function() return false end; win.edit.load()
	check(win.sheet._shown and win.edit._text == new.DEFAULTS.msg.travelAsk and win.sample._text:find("Camp Mojache in Feralas", 1, true), "the whisper text")
	win.edit._text = "Hi {name}\nare you at {place}?"
	win.edit._OnTextChanged(win.edit, true)
	check(Travel.askText(Travel.rows[1]) == "Hi Yolcu are you at Camp Mojache in Feralas?", "one line: " .. Travel.askText(Travel.rows[1]))
	win.default._OnClick(win.default)
	check(new.Core.db().msg.travelAsk == new.DEFAULTS.msg.travelAsk, "the default text")
	win.writing._OnClick(win.writing)
	check(not win.sheet._shown, "the sheet closes")

	-- a fight starts while the whisper is typed: the box losing its focus refreshes, which must not open the window again
	back.Hide = function(self) self._shown = false; win.edit._OnEditFocusLost(win.edit) end
	event("PLAYER_REGEN_DISABLED"); see()
	check(not back._shown, "closed by a fight")
	clock = clock + 1
	event("PLAYER_REGEN_ENABLED")
	check(back._shown, "open again after the fight")
	back.Hide = nil

	-- nobody there; no answer at all
	people = {}
	clock = clock + 20
	Travel.search(Travel.findZone("silithus")); event("WHO_LIST_UPDATE"); settle(); see()
	check(win.emptyTitle._text == "Nobody in this zone" and lit() == 1, "nobody found")
	clock = clock + 20
	Travel.search(Travel.findZone("tanaris")); clock = clock + 5.9; settle(); see()
	check(win.emptyTitle._text == "No answer came" and win.note._text:find("no answer", 1, true), "no answer")
	-- a zone typed by hand that is in no list
	clock = clock + 20
	UI.travelGo('Dragon "Isles'); see()
	check(win.title._text == "Dragon Isles" and win.about._text == "", "a zone of no list")
	clock = clock + 20; settle()

	handlers.frame, handlers.tick, C_Texture, C_Map, IsInGroup = saved.frame, saved.tick, saved.tex, saved.map, saved.group
	UnitExists, UnitName, IsResting, GetItemCount, C_FriendList = saved.exists, saved.name, saved.rest, saved.count, saved.list
	UnitIsVisible, time, StaticPopup_Visible, PortalForeverDB, bagItems = saved.visible, saved.time, saved.popup, saved.db, nil
end

-- Classic Era has no such scroll: no window, no scroll on the bar, /pf go only says so
do
	local build = GetBuildInfo
	GetBuildInfo = function() return "1.15.9", "71313", "Dec 14 2026", 11509 end
	local era, names = {}, { "Data", "Parser", "Core", "Who", "Ask", "Words", "Travel", "UI", "WordsUI", "TravelUI" }
	for _, f in ipairs(names) do assert(loadfile(dir .. "/" .. f .. ".lua"))("PortalForever", era) end
	GetBuildInfo = build
	print("  classic era: travel=" .. tostring(era.Travel.available()) .. " button=" .. tostring(era.UI.travelButton))
	if era.Travel.available() or era.UI.travelButton or era.UI.travelToggle or era.Travel.step() then error("travel: nothing of it on Classic Era") end
	-- and its minimap icon: Shift+left click hides it, Ctrl+left click is a plain click, the tooltip names no travel
	local savedDb, savedFrame, savedTick, savedBuild = PortalForeverDB, handlers.frame, handlers.tick, GetBuildInfo
	GetBuildInfo = function() return "1.15.9", "71313", "Dec 14 2026", 11509 end
	PortalForeverDB, handlers.frame = { lang = "en", enabled = true }, nil
	era = {}
	for _, f in ipairs(names) do assert(loadfile(dir .. "/" .. f .. ".lua"))("PortalForever", era) end
	handlers.frame._OnEvent(nil, "PLAYER_LOGIN")
	local db, mb, main = era.Core.db(), PortalForeverMinimapButton, PortalForeverMain
	main:Hide()
	local tip, gameTip = {}, GameTooltip
	GameTooltip = setmetatable({ AddLine = function(_, s) tip[#tip + 1] = s end }, { __index = function() return function() end end })
	mb._OnEnter(mb)
	GameTooltip = gameTip
	tip = table.concat(tip, "\n")
	if not tip:find("Shift + left click: hide the icon", 1, true) or tip:find("Ctrl", 1, true) then error("classic era: the minimap tooltip: " .. tip) end
	ctrlDown = true
	mb._OnClick(mb, "LeftButton")
	ctrlDown = false
	if not main._shown or not mb._shown then error("classic era: Ctrl+left click on the minimap icon should be a plain click") end
	main:Hide()
	shiftDown = true
	mb._OnClick(mb, "LeftButton")
	shiftDown = false
	print("  classic era: shift+click on the minimap icon: shown=" .. tostring(mb._shown) .. " window=" .. tostring(main._shown))
	if mb._shown or main._shown or not db.ui.minimapHidden then error("classic era: Shift+left click should only hide the icon") end
	PortalForeverDB, handlers.frame, handlers.tick, GetBuildInfo = savedDb, savedFrame, savedTick, savedBuild
end

-- The review of 0.5.13 (2026-12-18): each of these failed before its fix. A copy of its own, with settings of its own.
do
	local saved = { frame = handlers.frame, tick = handlers.tick, build = GetBuildInfo, db = PortalForeverDB, map = C_Map, group = IsInGroup, exists = UnitExists,
		name = UnitName, combat = InCombatLockdown, zone = GetRealZoneText, container = C_Container, info = GetItemInfo, settings = Settings, hidePanel = HideUIPanel,
		secret = issecretvalue, icon = GetRaidTargetIndex, frames = CHAT_FRAMES, close = FCF_Close, create = CreateFrame, time = time, friends = C_FriendList,
		player = GetPlayerInfoByGUID, decline = DeclineGroup, members = GetNumGroupMembers }
	local function check(ok, what) if not ok then error("review: " .. what) end end
	local grouped, city, combat = false, "Undercity", false
	C_Map, C_FriendList, issecretvalue, time = nil, nil, nil, function() return 9000000 end
	IsInGroup = function() return grouped end
	GetNumGroupMembers = function() return grouped and 2 or 0 end
	UnitExists = function(u) return grouped and u == "party1" end
	UnitName = function(u) if u == "player" then return "Mage" end if u == "party1" and grouped then return "Biri" end end
	GetRealZoneText = function() return city end
	InCombatLockdown = function() return combat end

	-- a login with these settings; buttons: what the Options page has, by their text
	local event, tick, buttons
	local function login(build, settings)
		GetBuildInfo = function() return "x", "1", "Dec 18 2026", build end
		settings.lang, settings.chatTab, settings.autoInvite, settings.enabled = "en", false, false, true
		PortalForeverDB, timers, buttons, handlers.frame = settings, {}, {}, nil
		Settings = { RegisterCanvasLayoutCategory = function() return {} end, RegisterAddOnCategory = function() end }
		C_Container = setmetatable({ GetContainerItemID = function(bag, slot)
			if bagItems then return bagItems[slot] end
			return saved.container.GetContainerItemID(bag, slot)
		end }, { __index = saved.container })
		CreateFrame = function(...)
			local f = saved.create(...)
			f.SetText = function(self, s) self._text = s; if s then buttons[s] = buttons[s] or {}; table.insert(buttons[s], self) end end
			return f
		end
		local new = {}
		for _, f in ipairs({ "Data", "Parser", "Core", "Who", "Ask", "Words", "Travel", "UI", "WordsUI", "TravelUI" }) do assert(loadfile(dir .. "/" .. f .. ".lua"))("PortalForever", new) end
		local frame = handlers.frame
		event = function(...) frame._OnEvent(nil, ...) end
		event("PLAYER_LOGIN")
		CreateFrame = saved.create
		tick = handlers.tick
		return new, new.Core, new.Core.db()
	end
	local ns, Core, db = login(16001, {})
	local P, UI = ns.Parser, ns.UI

	-- 1. in combat nothing opens the window (it holds secure buttons), and it is said
	do
		local main, shows, said, hidden, add = _G.PortalForeverMain, 0, 0, 0, DEFAULT_CHAT_FRAME.AddMessage
		main:Hide()
		main.Show = function(self) shows = shows + 1; self._shown = true end
		DEFAULT_CHAT_FRAME.AddMessage = function(_, m) if m:find("in combat", 1, true) then said = said + 1 end end
		SettingsPanel, HideUIPanel = { IsShown = function() return true end }, function() hidden = hidden + 1 end
		local function all()
			UI.showSettings()
			UI.showBlacklist()
			_G.PortalForeverMinimapButton._OnClick(_G.PortalForeverMinimapButton, "RightButton")
			SlashCmdList.PORTALFOREVER("config")
			for _, text in ipairs({ "Settings", "Sales", "Portals", "Advert", "Messages" }) do
				local b
				for _, f in ipairs(buttons[text] or {}) do if rawget(f, "_parent") and f._parent.name == "Portal Forever" then b = f end end
				check(b and b._OnClick, "the Options page has a button " .. text)
				b._OnClick(b)
			end
		end
		combat = true; all(); combat = false
		DEFAULT_CHAT_FRAME.AddMessage = add
		print("  review 1: opened in combat " .. shows .. " times, said " .. said .. " times")
		check(shows == 0 and hidden == 0 and said == 9, "nothing opens in combat")
		all()
		check(shows == 9 and hidden == 5, "out of combat all of them open it: " .. shows .. " " .. hidden)
		SettingsPanel, main.Show = nil, nil
		main:Hide()
	end

	-- 3. who asks again counts from then, not from the first time
	do
		Core.handleRequest("Sabirli", P.parse("port to tb pls", true, Core.knownDests()), "Trade", true)
		check(Core.rowOf("Sabirli") and Core.rowOf("Sabirli").state == "new", "a request that waits for a click")
		clock = clock + 590; tick()
		Core.handleRequest("Sabirli", P.parse("port to tb pls", true, Core.knownDests()), "Trade", true)
		clock = clock + 15; tick()
		local kept = Core.rowOf("Sabirli") ~= nil
		clock = clock + 580; tick()
		local still = Core.rowOf("Sabirli") ~= nil
		clock = clock + 10; tick()
		print("  review 3: asked again after 590 s: kept " .. tostring(kept) .. ", at 595 s " .. tostring(still) .. ", at 605 s " .. tostring(Core.rowOf("Sabirli") ~= nil))
		check(kept and still and not Core.rowOf("Sabirli"), "a request stays ten minutes after the last time they asked")
		Core.clear()
	end

	-- 2. our raid icon: an answer the game keeps from addons is never compared, only its type is asked (allowed)
	do
		local realType, answer = type, nil
		local noIcon, star = {}, {} -- secret values: what type() says of them is all an addon may know
		type = function(v) if v == noIcon then return "nil" elseif v == star then return "number" end return realType(v) end
		grouped, GetRaidTargetIndex = true, function() return answer end
		local plain = Core.needsMark()
		answer = noIcon; local secretNone = Core.needsMark()
		answer = star; local secretStar = Core.needsMark()
		answer = 1; local one = Core.needsMark()
		GetRaidTargetIndex = function() error("not now") end
		local refused = Core.needsMark()
		type = realType
		print(("  review 2: the mark is offered: no icon %s, secret no icon %s, secret star %s, star %s, an error %s")
			:format(tostring(plain), tostring(secretNone), tostring(secretStar), tostring(one), tostring(refused)))
		check(plain == true and secretNone == true, "no icon yet: offered, secret or not")
		check(secretStar == false and one == false and refused == false, "an icon is left alone, secret or not")
		grouped = false
		Core.clear()
	end
	-- 4. a Battle.net friend's whisper tab stays open, a quiet player's is closed
	do
		local closed = {}
		local function tab(name, kind)
			local f = saved.create("Frame")
			f.isTemporary, f.chatType, f.chatTarget, f._shown, f.IsMouseOver = true, kind, name, true, function() return false end
			_G[name] = f
		end
		tab("ReviewTab1", "WHISPER"); tab("ReviewTab2", "BN_WHISPER")
		CHAT_FRAMES, FCF_Close = { "ReviewTab1", "ReviewTab2" }, function(f) closed[#closed + 1] = f.chatType; f._shown = false end
		tick(); clock = clock + 60; tick(); clock = clock + 60; tick()
		print("  review 4: tabs closed: " .. table.concat(closed, ", "))
		check(#closed == 1 and closed[1] == "WHISPER", "only a player's quiet tab is closed")
		CHAT_FRAMES, FCF_Close, ReviewTab1, ReviewTab2 = saved.frames, saved.close, nil, nil
	end

	-- 7. a public line without a word of ours is not searched for places, and only one that names our city is read twice
	do
		local places, parses, whereabouts, parse = 0, 0, P.whereabouts, P.parse
		P.whereabouts = function(...) places = places + 1; return whereabouts(...) end
		P.parse = function(...) parses = parses + 1; return parse(...) end
		local function say(text)
			places, parses = 0, 0
			event("CHAT_MSG_CHANNEL", text, "Biri", "", "2. Trade - City", "", "", 2, 2, "Trade - City")
			return places, parses
		end
		local a, b = say("guild recruiting casual players for raids, whisper me for info")
		local c, d = say("anyone seen my cat in orgrimmar?")
		local _, e = say("wtb portal to dalaran northrend")
		local _, f = say("wtb portal to undercity")
		P.whereabouts, P.parse = whereabouts, parse
		print(("  review 7: places read %d and %d times, lines parsed %d, %d, %d and %d times"):format(a, c, b, d, e, f))
		check(a == 0 and b == 1 and c == 0 and d == 1, "a line that is no request is read once, its places not at all")
		check(e == 1 and f == 2, "only a line that names our city is read twice")
		check(table.concat(db.log, "\n"):find("Wants a portal to the city you are in, not taken: Biri", 1, true), "and it is in the log")
		check(#Core.queue == 0, "none of them is a customer")
		local r = P.parse("WTB UC > OG", false, { OG = true }, "UC")
		check(r and r.dest == "OG" and r.here, "a way with no word of ours is still read")
	end

	-- 8. once a second: the bags are not counted again, and at rest nothing is done at all
	do
		local counts, actions, countItems, nextAction = 0, 0, Core.countItems, Core.nextAction
		Core.countItems = function(...) counts = counts + 1; return countItems(...) end
		Core.nextAction = function(...) actions = actions + 1; return nextAction(...) end
		local function ticks() counts, actions = 0, 0; UI.tick(); UI.tick(); UI.tick(); return counts, actions end
		UI.refresh()
		local a, b = ticks()
		event("ITEM_LOCK_CHANGED", 0, 1)
		local c = ticks()
		check(b == 3 and c > 0 and a < c, ("with the service on the bags are read after a change only: %d %d %d"):format(a, b, c))
		clock = clock + 11
		check(ticks() > 0, "and once more after ten seconds, whatever the game has told us")
		db.enabled, db.ui.barHidden = false, true
		UI.refresh()
		local _, rest = ticks()
		city = "Orgrimmar"
		local _, moved = ticks()
		city = "Undercity"; UI.refresh()
		_G.PortalForeverMain:Show()
		local _, open = ticks()
		_G.PortalForeverMain:Hide()
		combat = true; UI.refresh(); combat = false -- the keys could not be set
		local _, fight = ticks()
		print(("  review 8: refreshes in three seconds: at rest %d, in another city %d, window open %d, after a fight %d"):format(rest, moved, open, fight))
		check(rest == 0 and moved == 1 and open == 3 and fight == 1, "service off and bar hidden: only where something changed")
		local step = ns.Travel.step
		UI.refresh()
		ns.Travel.step = function() return { kind = "summon", travel = true, icon = "x", text = "go" } end
		local _, journey = ticks()
		ns.Travel.step = step
		local _, over = ticks()
		UI.travelToggle(true)
		local _, book = ticks()
		UI.travelToggle()
		UI.refresh()
		check(journey == 3 and over == 1 and book == 3 and select(2, ticks()) == 0, ("a journey goes on with the service off: %d %d %d"):format(journey, over, book))
		db.enabled, db.ui.barHidden = true, nil
		UI.refresh()
		Core.countItems, Core.nextAction = countItems, nextAction
	end

	-- 9. an item that is not in the bags is looked for once, until they change
	do
		local asked, names = 0, { [1] = "Runecloth", [2] = "Linen Cloth", [3] = false }
		C_Item = nil
		GetItemInfo = function(id) asked = asked + 1; return names[id] or nil end
		bagItems = { 1, 2, 3 }
		local function look() asked = 0; return Core.unlockCount(), asked end
		event("BAG_UPDATE_DELAYED")
		local _, one = look()
		local _, two = look()
		names[3] = "Copper Bar" -- its name came from the server
		look()
		local _, three = look()
		names[3] = ns.UNLOCK_NAME
		local still = look()
		event("BAG_UPDATE_DELAYED")
		local found = look()
		print(("  review 9: names asked: %d, %d (one still unknown), then %d; found after a bag change: %d"):format(one, two, three, found))
		check(one == 3 and two == 3 and three == 0 and still == 0 and found > 0, "a miss is kept until the bags change")
		bagItems, GetItemInfo = nil, saved.info
	end

	-- 6. another mage's invite is declined on every client, and the journey's part stays with WoW Forever
	-- 10. who said no is kept where journeys are, and only there
	do
		local declined, class = 0, "MAGE"
		GetPlayerInfoByGUID = function() return class, class end
		DeclineGroup = function() declined = declined + 1 end
		local function invited(build)
			local new, core, d = login(build, { refused = { eski = 8000000 } })
			local hosts, onInvite = 0, new.Travel.onInvite
			new.Travel.onInvite = function(...) hosts = hosts + 1; return onInvite(...) end
			declined, class = 0, "MAGE"
			event("PARTY_INVITE_REQUEST", "Rakip", false, false, false, true, true, "Player-1-0001")
			class = "ROGUE"
			event("PARTY_INVITE_REQUEST", "Dost", false, false, false, true, true, "Player-1-0002")
			core.hold("yeni", "refused")
			local names = {}
			for k in pairs(d.refused or {}) do names[#names + 1] = k end
			table.sort(names)
			return declined, hosts, table.concat(names, ",")
		end
		local a, b, c = invited(16001)
		local e, f, g = invited(11509)
		print(("  review 6, 10: WoW Forever declined=%d journey=%d refused=%s, Classic Era declined=%d journey=%d refused=%s"):format(a, b, c, e, f, g))
		check(a == 1 and b == 1 and e == 1 and f == 0, "a mage's invite is declined once")
		check(c == "eski,yeni" and g == "", "who said no")
	end
	handlers.frame, handlers.tick, GetBuildInfo, PortalForeverDB, C_Map, IsInGroup = saved.frame, saved.tick, saved.build, saved.db, saved.map, saved.group
	UnitExists, UnitName, InCombatLockdown, GetRealZoneText, Settings = saved.exists, saved.name, saved.combat, saved.zone, saved.settings
	HideUIPanel, issecretvalue, GetRaidTargetIndex, time, C_FriendList = saved.hidePanel, saved.secret, saved.icon, saved.time, saved.friends
	GetPlayerInfoByGUID, DeclineGroup, GetNumGroupMembers, C_Container = saved.player, saved.decline, saved.members, saved.container
end
