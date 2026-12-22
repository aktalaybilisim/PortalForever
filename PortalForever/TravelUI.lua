local ADDON, ns = ...
local L = ns.L
local UI, Core, Travel = ns.UI, ns.Core, ns.Travel

-- The Travel window (WoW Forever only), a mage's travel book: an arcane band with the next step over it all, the
-- destinations on a parchment page on the left, and on the right the chosen zone (its own map as the header) with the
-- players found there. The whisper's text is in a drawer. Opened from the scroll on the bar, the Portals tab, Ctrl +
-- left click on the minimap icon or /pf go. Built at login from the pieces of UI.lua (UI.kit).
-- It only shows what Travel.lua knows: who may be asked, when and why not is decided there.
if not Travel.available() then return end

local K = UI.kit
local win
local barButtons = {} -- the scroll on the bar and the one beside the small bar
local offset = 0 -- the first line shown (mouse wheel, scroll bar)
local reopen     -- when a fight closed it: opened again after the fight
local tab        -- the continent whose zones are shown: "K" or "E"
local tabZone    -- the zone the tab was last turned for
local invitedBy = {} -- key of a player we asked -> when their invite came
local travelRefresh

local W, H = 790, 600
local BAND = 104      -- where the band ends, from the top
local PAGE_W = 254    -- the left page
local ZONE_ROWS = 15
local RX, RW = 266, 512 -- the right side
local LIST_Y, ROW_H, ROWS = -216, 27, 11
local ROW_W = RW - 16
local INVITE_KEEP = 120 -- the game's invite popup stands this long at most

-- Continent (K: Kalimdor, E: Eastern Kingdoms, both: an island of its own) and levels of each zone, by its map. The
-- levels are those of Navigator Forever; a zone not in here asks the game (C_Map).
local ZONES = {
	[1411] = { "K", 1, 10 }, [1412] = { "K", 1, 10 }, [1438] = { "K", 1, 10 }, [1439] = { "K", 10, 20 },
	[1413] = { "K", 10, 25 }, [1442] = { "K", 15, 27 }, [1440] = { "K", 18, 30 }, [1441] = { "K", 25, 35 },
	[1443] = { "K", 30, 40 }, [1445] = { "K", 35, 45 }, [2652] = { "K", 38, 45 }, [1444] = { "K", 40, 50 },
	[1446] = { "K", 40, 50 }, [1447] = { "K", 45, 55 }, [1452] = { "K", 53, 60 }, [1451] = { "K", 55, 60 },
	[2482] = { "K", 55, 60 },
	[1429] = { "E", 1, 10 }, [1426] = { "E", 1, 10 }, [1420] = { "E", 1, 10 }, [1436] = { "E", 10, 20 },
	[1432] = { "E", 10, 20 }, [1421] = { "E", 10, 20 }, [1433] = { "E", 15, 25 }, [1431] = { "E", 18, 30 },
	[1437] = { "E", 20, 30 }, [1424] = { "E", 20, 30 }, [1416] = { "E", 30, 40 }, [1417] = { "E", 30, 40 },
	[1434] = { "E", 30, 45 }, [1418] = { "E", 35, 45 }, [1435] = { "E", 35, 45 }, [2548] = { "E", 35, 45 },
	[1425] = { "E", 40, 50 }, [1423] = { "E", 53, 60 },
	[2521] = { "both", 1, 12 },
}
local AZEROTH = 947 -- the world map: the header before a zone is chosen
local EASTERN_KINGDOMS = 1415

-- ---------------------------------------------------------------------------------------------
-- The game's own art. Forever's version of a piece ends in "-c60"; a piece this client does not have gives its place
-- to a plain shade, never to a green square.

local found = {}
local function atlasInfo(name)
	if found[name] == nil then
		found[name] = false
		local get = C_Texture and C_Texture.GetAtlasInfo
		for _, n in ipairs({ name .. "-c60", name }) do
			local ok, info = pcall(get or function() end, n)
			if ok and type(info) == "table" then found[name] = { name = n, info = info } break end
		end
	end
	return found[name]
end

-- Puts a piece of art on a texture. slice: the corners (in the art's pixels) that are not stretched.
local function art(tex, name, fallback, slice)
	local a = atlasInfo(name)
	if a and pcall(tex.SetAtlas, tex, a.name) then
		if slice and tex.SetTextureSliceMargins then tex:SetTextureSliceMargins(slice, slice, slice, slice) end
		return true
	end
	if fallback then tex:SetColorTexture(unpack(fallback)) else tex:SetTexture(nil) end
	return false
end

-- A part of a piece of art: x1 ... y2 from 0 to 1, so a large painting is cropped, not squeezed.
local function artPart(tex, name, fallback, x1, x2, y1, y2)
	local a = atlasInfo(name)
	local i = a and a.info
	local file = i and (i.file or i.filename)
	if file and i.leftTexCoord then
		local w, h = i.rightTexCoord - i.leftTexCoord, i.bottomTexCoord - i.topTexCoord
		tex:SetTexture(file)
		tex:SetTexCoord(i.leftTexCoord + w * x1, i.leftTexCoord + w * x2, i.topTexCoord + h * y1, i.topTexCoord + h * y2)
		return true
	end
	if fallback then tex:SetColorTexture(unpack(fallback)) else tex:SetTexture(nil) end
	return false
end

-- A shade that runs out: dark at one end, nothing at the other. dir: "HORIZONTAL" (left to right), "VERTICAL" (up).
local function shade(tex, dir, from, to)
	tex:SetTexture("Interface\\Buttons\\WHITE8X8")
	if not (CreateColor and pcall(tex.SetGradient, tex, dir, CreateColor(unpack(from)), CreateColor(unpack(to)))) then
		tex:SetColorTexture(from[1], from[2], from[3], from[4] * 0.6)
	end
end

local function texture(parent, layer, x, y, w, h, sub)
	local t = parent:CreateTexture(nil, layer, nil, sub)
	t:SetSize(w, h)
	K.at(t, parent, x, y)
	return t
end

-- The tooltip's rounded edge in bronze, as on the bar and the addon's other panels.
local function edge(parent, pad, r, g, b)
	local f = CreateFrame("Frame", nil, parent, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetPoint("TOPLEFT", parent, "TOPLEFT", -pad, pad)
	f:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", pad, -pad)
	if f.SetBackdrop then
		f:SetBackdrop({ edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border", edgeSize = 12 })
		f:SetBackdropBorderColor(r or 0.86, g or 0.68, b or 0.3, 1)
	end
	f:EnableMouse(false)
	return f
end

-- ---------------------------------------------------------------------------------------------
-- Words

local FONT = "Fonts\\ARIALN.TTF"
local function makeFont(name, size, r, g, b, file)
	local f = CreateFont("PortalForeverTravel" .. name)
	f:SetFont(FONT, size, "")
	if file then pcall(f.SetFont, f, file, size, "") end
	f:SetTextColor(r, g, b)
	return f
end
-- The zone's name in the letters of the game's quests and maps, where those letters have the name's language.
local LATIN = { enUS = true, enGB = true, deDE = true, frFR = true, esES = true, esMX = true, itIT = true, ptBR = true }
local STORY = (not GetLocale or LATIN[GetLocale()]) and "Fonts\\MORPHEUS.TTF" or nil

local F_STEP = makeFont("Step", 17, 1, 0.88, 0.56)
local F_BIG = makeFont("Big", 18, 1, 0.82, 0)
local F_ZONE = makeFont("Zone", 25, 1, 0.86, 0.5, STORY)
local F_TEXT = makeFont("Text", 13, 0.93, 0.9, 0.84)
local F_NOTE = makeFont("Note", 12, 0.8, 0.77, 0.7)
local F_INK = makeFont("Ink", 14, 0.2, 0.1, 0.03)
local F_INK_SMALL = makeFont("InkSmall", 11, 0.32, 0.16, 0.05)
local F_INK_HEAD = makeFont("InkHead", 15, 0.28, 0.12, 0.03)

local GOLD = { 1, 0.82, 0.2 }
local ARCANE = { 0.72, 0.62, 1 }
local GREEN = { 0.5, 1, 0.5 }
local DIM = { 0.62, 0.59, 0.54 }

local function wide(s, w)
	s:SetWidth(w)
	s:SetWordWrap(false)
	return s
end

local function words(parent, font, x, y, w, justify)
	return wide(K.at(K.text(parent, font, justify), parent, x, y), w)
end

local function shadow(s)
	if s.SetShadowColor then s:SetShadowColor(0, 0, 0, 1); s:SetShadowOffset(1, -1) end
end

local function classColor(row)
	local c = row.classFile and RAID_CLASS_COLORS and RAID_CLASS_COLORS[row.classFile]
	if not c then return 1, 1, 1 end
	return c.r, c.g, c.b
end

local function levels(zone)
	local z = zone and zone.map and ZONES[zone.map]
	if z then return z[2], z[3] end
	if not (zone and zone.map and C_Map and C_Map.GetMapLevels) then return nil end
	local ok, low, high = pcall(C_Map.GetMapLevels, zone.map)
	if ok and type(low) == "number" and low > 0 and type(high) == "number" then return low, high end
end

-- "K", "E" or "both"
local function continent(zone)
	local z = ZONES[zone.map]
	if z then return z[1] end
	local ok, info = pcall(C_Map and C_Map.GetMapInfo or function() end, zone.map)
	return ok and type(info) == "table" and info.parentMapID == EASTERN_KINGDOMS and "E" or "K"
end

-- The inn towns of a zone, without the inns that have a name of their own (those are for the search only).
local function towns(zone)
	local list = {}
	for _, p in ipairs(zone.places or {}) do
		if not (p:find("Inn$") or p:find("Tavern$") or p:find("Distillery$") or p:find("^City of") or Travel.placeOff(zone.name, p)) then
			list[#list + 1] = p
		end
	end
	return table.concat(list, ", ")
end

-- ---------------------------------------------------------------------------------------------
-- The scroll on the bar

function UI.travelButton(parent, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	K.iconFrame(b)
	b:SetScript("OnClick", function() UI.travelToggle() end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		K.tipLine(L("Uzak bölgeye git", "Travel to a far zone"))
		K.tipLine(L("Bölgeyi seç, oradaki oyuncudan davet iste, scroll ile yanına ışınlan.",
			"Pick a zone, ask a player there for an invite, teleport to them with the scroll."), 1, 1, 1)
		K.tipLine("Scroll of Liminal Passage: " .. Core.scrollCount(), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", K.hideTip)
	barButtons[#barButtons + 1] = b
	return b
end

-- ---------------------------------------------------------------------------------------------
-- What to show

-- Does the invite of a player we asked still stand? Nothing is told when it is declined, but its popup is gone then.
local function inviteStands(key)
	local at = invitedBy[key]
	local ago = at and GetTime() - at
	if not ago or ago >= INVITE_KEEP then return false end
	if ago > 1 and StaticPopup_Visible then
		local ok, open = pcall(StaticPopup_Visible, "PARTY_INVITE")
		local ok2, role = pcall(function() return LFGInvitePopup and LFGInvitePopup:IsShown() end) -- an invite that asks for a role
		if ok and not open and not (ok2 and role) then return false end
	end
	return true
end

-- Where things stand with a player found: "ask", "asked" (second value: minutes ago), "waiting" (asked, may still
-- invite us), "invite" / "invited" (they answered: the answer), "incoming" (their invite stands), "group".
local function stateOf(r)
	local a = Travel.findAsked(r.key)
	if a and a.unit then return "group" end
	if a and inviteStands(a.key) then return "incoming" end
	local state, extra = Travel.rowState(r)
	if state == "asked" and a then state = "waiting" end
	return state, extra
end

-- The step we are at: 1 zone, 2 ask, 3 their invite, 4 the scroll, 5 there. Then the player it is about, their state.
local function currentStep()
	local a = K.currentAction()
	if a and a.travel then return a.kind == "leave" and 5 or 4 end
	local who, what
	for _, r in ipairs(Travel.rows) do
		local state = stateOf(r)
		if state == "incoming" or state == "group" then return 3, r, state end
		if state == "invite" and what ~= "invite" or not who and (state == "waiting" or state == "invited") then who, what = r, state end
	end
	if who then return 3, who, what end
	if Travel.zone and #Travel.rows > 0 then return 2 end
	return 1
end

-- Why nobody can be asked now, whoever it is (no scroll, in a group, a pause, a limit), or nil.
local function blocked() return Travel.whyNot({ key = "", short = "" }) end

-- The lines of the list: the players in an inn town (the only ones listed) under a heading.
local function lines()
	local list = {}
	if #Travel.rows > 0 then
		list[1] = { head = string.format(L("Handa olabilir (%d)", "May be in the inn (%d)"), #Travel.rows), inn = true }
	end
	for _, r in ipairs(Travel.rows) do list[#list + 1] = r end
	return list
end

-- ---------------------------------------------------------------------------------------------
-- Pieces

-- The game's own red button, as in the addon's other windows. strong: lit, for what waits for this player.
local function redButton(parent, w, h, onClick)
	local b = K.button(parent, "", w, h, onClick)
	function b.look(strong)
		if strong and b:IsEnabled() then b:LockHighlight() else b:UnlockHighlight() end
	end
	-- a click may switch it off under the mouse: it still has to hear that the mouse has left
	if b.SetMotionScriptsWhileDisabled then b:SetMotionScriptsWhileDisabled(true) end
	b:SetScript("OnEnter", function(self) if self.tip then self.tip(self) end end)
	b:SetScript("OnLeave", K.hideTip)
	return b
end

local function buildBand(chrome)
	-- the portrait frame's own stone, darker towards the bottom, with a bronze line where the pages begin
	local dark = texture(chrome, "ARTWORK", 3, -21, W - 6, BAND - 21, 1)
	shade(dark, "VERTICAL", { 0, 0, 0, 0.6 }, { 0, 0, 0, 0.25 })
	local line = texture(chrome, "ARTWORK", 3, -BAND + 1, W - 6, 2, 3)
	line:SetColorTexture(0.62, 0.46, 0.2, 0.9)

	local act = K.actionButton(win, "PortalForeverTravelActionButton", 46)
	K.at(act, win, 72, -40)
	win.next = words(win, F_STEP, 132, -34, 474)

	-- the four steps: done ones are ticked, the current one is lit
	local names = { L("Bölge seç", "Pick a zone"), L("Davet iste", "Ask"), L("Daveti kabul et", "Accept the invite"), L("Tuşa bas", "Press the key") }
	local x = 132
	win.steps = {}
	for i, w in ipairs({ 104, 102, 136, 106 }) do
		local s = {}
		s.lit = texture(win, "ARTWORK", x, -89, w - 8, 2) -- a line under the words: a box would look like a button
		shade(s.lit, "HORIZONTAL", { 1, 0.82, 0.2, 0.95 }, { 1, 0.82, 0.2, 0 })
		s.mark = texture(win, "OVERLAY", x, -67, 20, 20)
		s.number = words(win, F_TEXT, x, -70, 20, "CENTER")
		s.number:SetText(tostring(i))
		s.label = words(win, F_TEXT, x + 22, -70, w - 28)
		s.label:SetText(names[i])
		win.steps[i] = s
		x = x + w + 8
	end

	-- what the journey needs: scrolls and a place to rest
	win.scrollIcon = texture(win, "ARTWORK", W - 162, -34, 26, 26)
	win.scrollIcon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	win.scrolls = words(win, F_STEP, W - 130, -38, 116)
	win.restIcon = texture(win, "ARTWORK", W - 163, -65, 28, 27)
	win.restIcon:SetTexture("Interface\\CharacterFrame\\UI-StateIcon")
	win.restIcon:SetTexCoord(0, 0.5, 0, 0.421875)
	win.rest = words(win, F_TEXT, W - 130, -70, 118)
	local hint = CreateFrame("Frame", nil, win)
	hint:SetSize(150, 62)
	K.at(hint, win, W - 164, -32)
	hint:EnableMouse(true)
	hint:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOM")
		K.tipLine("Scroll of Liminal Passage: " .. Core.scrollCount())
		GameTooltip:AddLine(ns.T(L("Scroll için ikiniz de hancısı olan bir handa olmalısınız. Çadır, kamp ateşi ve uyku tulumu sayılmaz.",
			"For the scroll both of you must be in an inn with an innkeeper. A tent, a campfire or the sleeping bag does not count.")), 1, 1, 1, true)
		GameTooltip:Show()
	end)
	hint:SetScript("OnLeave", K.hideTip)
end

-- ---------------------------------------------------------------------------------------------
-- The left page: the destinations

local function zoneRow(i, top, h)
	local b = CreateFrame("Button", nil, win)
	b:SetSize(PAGE_W - 24, h)
	K.at(b, win, 14, top - (i - 1) * h)
	b.under = b:CreateTexture(nil, "BACKGROUND") -- the chosen zone: a band of dark leather
	b.under:SetAllPoints()
	shade(b.under, "HORIZONTAL", { 0.24, 0.1, 0.03, 0.95 }, { 0.24, 0.1, 0.03, 0.75 })
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	shade(hl, "HORIZONTAL", { 0.35, 0.16, 0.02, 0.3 }, { 0.35, 0.16, 0.02, 0 })
	b.name = words(b, F_INK, 8, -1, 168)
	b.level = words(b, F_INK_SMALL, PAGE_W - 24 - 56, -3, 48, "RIGHT")
	b.inn = texture(b, "ARTWORK", 8, -16, 11, 11)
	art(b.inn, "crosshair_innkeeper_32")
	b.town = words(b, F_INK_SMALL, 22, -16, PAGE_W - 24 - 30)
	b:SetScript("OnClick", function(self) offset = 0; Travel.search(self.zone) end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		K.tipLine(self.zone.name)
		local low, high = levels(self.zone)
		if low then K.tipLine(string.format(L("Seviye %d-%d", "Level %d-%d"), low, high), 1, 1, 1) end
		local t = towns(self.zone)
		if t ~= "" then K.tipLine(L("Han: ", "Inn: ") .. t, 1, 1, 1) end
		if continent(self.zone) == "both" then K.tipLine(L("Kıtalardan ayrı bir ada", "An island off both continents"), 0.8, 0.8, 0.8) end
		K.tipLine(L("Tıkla: bu bölgedeki oyuncuları ara", "Click: search the players in this zone"), 0.5, 1, 0.5)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", K.hideTip)
	return b
end

local function buildPage(chrome)
	-- the left page of the game's own spellbook
	local page = texture(chrome, "ARTWORK", 3, -BAND, PAGE_W, H - BAND - 4)
	artPart(page, "spellbook-page-left", { 0.72, 0.56, 0.34, 1 }, 0.03, 0.62, 0.1, 0.97)
	local fold = texture(chrome, "ARTWORK", PAGE_W - 30, -BAND, 33, H - BAND - 4, 1)
	shade(fold, "HORIZONTAL", { 0.1, 0.05, 0.01, 0 }, { 0.1, 0.05, 0.01, 0.6 })

	win.tabs = {}
	for i, t in ipairs({ { "K", "Kalimdor" }, { "E", "Eastern Kingdoms" } }) do
		local w = i == 1 and 92 or 130
		local b = redButton(win, w, 22, function(self) tab = self.key; travelRefresh() end)
		K.at(b, win, i == 1 and 14 or 110, -BAND - 9)
		b.key = t[1]
		b:SetText(t[2])
		win.tabs[i] = b
	end
	win.zones = {}
	for i = 1, ZONE_ROWS do win.zones[i] = zoneRow(i, -BAND - 38, 29.5) end
end

-- ---------------------------------------------------------------------------------------------
-- The right side: the chosen zone and its players

-- A zone's map as the header's picture: the game's own tiles, the empty parchment map where nothing is explored.
local function showMap(map)
	local f = win.map
	if f.shown == map then return end
	f.shown = map
	for _, t in ipairs(f.tiles) do t:Hide() end
	local ok, layers = pcall(C_Map and C_Map.GetMapArtLayers or function() end, map)
	local ok2, files = pcall(C_Map and C_Map.GetMapArtLayerTextures or function() end, map, 1)
	local info = ok and type(layers) == "table" and layers[1]
	if not (info and ok2 and type(files) == "table" and (tonumber(info.layerWidth) or 0) > 0 and (tonumber(info.tileWidth) or 0) > 0) then return end
	local cols, rows = math.ceil(info.layerWidth / info.tileWidth), math.ceil(info.layerHeight / info.tileHeight)
	if cols * rows > 48 then return end -- a map of many small tiles: the plain shade does
	local scale = f.w / info.layerWidth
	local up = math.max(0, info.layerHeight * scale - f.h) * 0.45 -- the middle of the map, a little above
	for i = 1, cols * rows do
		local t = f.tiles[i]
		if not t then
			t = f.paper:CreateTexture(nil, "BACKGROUND")
			f.tiles[i] = t
		end
		t:SetTexture(files[i])
		t:SetSize(info.tileWidth * scale, info.tileHeight * scale)
		t:ClearAllPoints()
		t:SetPoint("TOPLEFT", f, "TOPLEFT", (i - 1) % cols * info.tileWidth * scale, up - math.floor((i - 1) / cols) * info.tileHeight * scale)
		t:Show()
	end
end

local function buildHeader()
	local f = CreateFrame("Frame", nil, win)
	f.w, f.h, f.tiles = RW, 94, {}
	f:SetSize(f.w, f.h)
	K.at(f, win, RX, -BAND - 12)
	if f.SetClipsChildren then f:SetClipsChildren(true) end
	local bg = f:CreateTexture(nil, "BACKGROUND", nil, -8)
	bg:SetAllPoints()
	bg:SetColorTexture(0.16, 0.11, 0.06, 1)
	-- the map hangs on a frame inside it: what is cut off at the edges is the children
	f.paper = CreateFrame("Frame", nil, f)
	f.paper:SetAllPoints()
	win.map = f
	-- the words stand on a shade over the map, inside an edge that is not cut off
	local top = CreateFrame("Frame", nil, win)
	top:SetAllPoints(f)
	top:SetFrameLevel((f.paper:GetFrameLevel() or 0) + 1)
	local dark = top:CreateTexture(nil, "BACKGROUND")
	dark:SetAllPoints()
	shade(dark, "HORIZONTAL", { 0.05, 0.03, 0.06, 0.93 }, { 0.05, 0.03, 0.06, 0.12 })
	local face = edge(top, 3)
	win.title = words(face, F_ZONE, 18, -13, RW - 30)
	win.about = words(face, F_TEXT, 19, -46, RW - 34)
	win.foundText = words(face, F_TEXT, 19, -67, RW - 146)
	for _, s in ipairs({ win.title, win.about, win.foundText }) do shadow(s) end
	win.again = redButton(face, 104, 22, function()
		if Travel.zone then offset = 0; Travel.search(Travel.zone) end
	end)
	K.at(win.again, face, RW - 110, -68)
	win.again:SetText(L("Yeniden ara", "Search again"))
end

local function playerTip(self)
	local r = self.row
	if not r then return end
	GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
	K.tipLine(r.short, classColor(r))
	K.tipLine(string.format("%s %s %s", r.level or "?", r.race or "", r.class or ""), 1, 1, 1)
	if r.guild then K.tipLine("<" .. r.guild .. ">", 0.8, 0.8, 0.8) end
	if r.area then K.tipLine(r.area .. (r.inn and L(" (han var)", " (has an inn)") or ""), 0.8, 0.8, 0.8) end
	local state, extra = stateOf(r)
	if state == "invite" or state == "invited" then GameTooltip:AddLine(ns.T(L("Cevabı: ", "Answer: ")) .. extra, 0.5, 1, 0.5, true) end
	local why = state == "ask" and Travel.whyNot(r)
	if why then GameTooltip:AddLine(ns.T(why), 1, 0.6, 0.3, true) end
	K.tipLine(L("Sağ tık: fısılda", "Right click: whisper"), 0.8, 0.8, 0.8)
	GameTooltip:Show()
end

local function playerRow(i)
	local row = CreateFrame("Button", nil, win)
	row:SetSize(ROW_W, ROW_H - 2)
	K.at(row, win, RX, LIST_Y - (i - 1) * ROW_H)
	row:RegisterForClicks("RightButtonUp")
	row.bg = row:CreateTexture(nil, "BACKGROUND")
	row.bg:SetAllPoints()
	art(row.bg, "common-button-list-small", { 0.04, 0.03, 0.02, 0.7 }, 8)
	-- what is going on with this player, as a light from the right (the name keeps its dark ground)
	row.light = row:CreateTexture(nil, "BORDER")
	row.light:SetPoint("TOPLEFT", row, "TOPLEFT", 3, -3)
	row.light:SetPoint("BOTTOMRIGHT", row, "BOTTOMRIGHT", -3, 3)
	local hl = row:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetTexture("Interface\\QuestFrame\\UI-QuestTitleHighlight")
	hl:SetBlendMode("ADD")
	hl:SetAlpha(0.35)
	row.icon = texture(row, "ARTWORK", 5, -2, 21, 21)
	row.name = words(row, F_TEXT, 32, -6, 152)
	row.level = words(row, F_TEXT, 184, -6, 24, "RIGHT")
	row.inn = texture(row, "ARTWORK", 220, -5, 15, 15)
	art(row.inn, "crosshair_innkeeper_32")
	row.area = words(row, F_TEXT, 239, -6, 150)
	row.tick = texture(row, "ARTWORK", ROW_W - 112, -5, 15, 15)
	art(row.tick, "ui-questtracker-tracker-check")
	row.state = words(row, F_TEXT, ROW_W - 104, -6, 96, "RIGHT")
	row.go = redButton(row, 92, 20, function()
		local r = row.row
		if not r then return end
		if Travel.rowState(r) == "invite" then Travel.invite(r.key) else Travel.ask(r) end
	end)
	K.at(row.go, row, ROW_W - 98, -2)
	row.go.tip = function() playerTip(row) end
	row:SetScript("OnClick", function(self)
		local tell = (ChatFrameUtil and ChatFrameUtil.SendTell) or ChatFrame_SendTell
		if self.row and tell then pcall(tell, self.row.name) end
	end)
	row:SetScript("OnEnter", playerTip)
	row:SetScript("OnLeave", K.hideTip)
	row:Hide()

	-- the same place as a heading of the list
	local head = CreateFrame("Frame", nil, win)
	head:SetSize(ROW_W, ROW_H - 2)
	K.at(head, win, RX, LIST_Y - (i - 1) * ROW_H)
	head.inn = texture(head, "ARTWORK", 4, -4, 18, 18)
	art(head.inn, "crosshair_innkeeper_32")
	head.label = K.text(head, K.F_HEAD)
	head.line = head:CreateTexture(nil, "ARTWORK")
	head.line:SetHeight(1)
	head.line:SetPoint("LEFT", head.label, "RIGHT", 10, -1)
	head.line:SetPoint("RIGHT", head, "RIGHT", -6, -1)
	head:Hide()
	row.head = head
	return row
end

local function buildList(chrome)
	local back = texture(chrome, "ARTWORK", PAGE_W + 3, -BAND, W - PAGE_W - 6, H - BAND - 4)
	back:SetColorTexture(0, 0, 0, 0.45) -- the frame's own stone shows through
	win.rows = {}
	for i = 1, ROWS do win.rows[i] = playerRow(i) end

	-- the scroll bar: the game's thin one
	local bar = CreateFrame("Slider", nil, win)
	bar:SetOrientation("VERTICAL")
	bar:SetSize(10, ROWS * ROW_H - 2)
	K.at(bar, win, RX + RW - 9, LIST_Y)
	local track = bar:CreateTexture(nil, "BACKGROUND")
	track:SetPoint("TOP", bar, "TOP", 0, 0)
	track:SetPoint("BOTTOM", bar, "BOTTOM", 0, 0)
	track:SetWidth(4)
	track:SetColorTexture(0, 0, 0, 0.5)
	local thumb = bar:CreateTexture(nil, "ARTWORK")
	thumb:SetSize(8, 44)
	artPart(thumb, "minimal-scrollbar-small-thumb-middle", { 0.5, 0.33, 0.14, 1 }, 0, 1, 0, 0.1)
	bar:SetThumbTexture(thumb)
	bar:SetMinMaxValues(0, 0)
	if bar.SetObeyStepOnDrag then bar:SetValueStep(1); bar:SetObeyStepOnDrag(true) end
	bar:SetScript("OnValueChanged", function(self, v)
		if self.setting then return end -- moved by refreshList, not by the mouse
		v = math.floor((tonumber(v) or 0) + 0.5)
		if v ~= offset then offset = v; travelRefresh() end
	end)
	win.bar = bar
	win:EnableMouseWheel(true)
	win:SetScript("OnMouseWheel", function(_, d) offset = math.max(0, offset - d * 3); travelRefresh() end)

	-- nothing to list: what to do, over the mages' seal
	win.seal = texture(win, "ARTWORK", RX + RW / 2 - 95, LIST_Y - 2, 190, 190)
	art(win.seal, "artifacts-magearcane-bg-rune")
	win.seal:SetDesaturated(true)
	win.seal:SetVertexColor(0.85, 0.65, 0.36)
	win.seal:SetAlpha(0.4)
	win.emptyTitle = words(win, F_BIG, RX + 10, LIST_Y - 198, RW - 20, "CENTER")
	win.empty = K.at(K.text(win, F_TEXT, "CENTER"), win, RX + 50, LIST_Y - 224)
	win.empty:SetWidth(RW - 100)
	-- while a search is on its way a golden light runs over the seal
	win.light = texture(win, "ARTWORK", RX + 60, LIST_Y - 62, RW - 120, 70, 1)
	if art(win.light, "artifacts-magearcane-header") then
		win.light:SetBlendMode("ADD")
		win.light:SetDesaturated(true)
		win.light:SetVertexColor(1, 0.8, 0.35)
	end
	win.light:Hide()
	local pulse = win.light.CreateAnimationGroup and win.light:CreateAnimationGroup()
	local a = pulse and pulse:CreateAnimation("Alpha")
	if a then
		a:SetFromAlpha(0.25)
		a:SetToAlpha(1)
		a:SetDuration(0.7)
		pulse:SetLooping("BOUNCE")
		win.pulse = pulse
	end

	-- what just happened, and under it why nobody can be asked now
	win.note = K.at(K.text(win, F_NOTE), win, RX + 4, LIST_Y - ROWS * ROW_H - 4)
	win.note:SetWidth(RW - 8)
	win.note:SetHeight(42)
	if win.note.SetJustifyV then win.note:SetJustifyV("TOP") end
end

-- ---------------------------------------------------------------------------------------------
-- The whisper: a sheet of parchment that opens over the list

local function buildWhisper()
	local db = Core.db()
	win.writing = redButton(win, 150, 20, function() win.sheet:SetShown(not win.sheet:IsShown()); travelRefresh() end)
	K.at(win.writing, win, RX + 2, -H + 32)
	win.writing:SetText(L("Fısıltı metni...", "Whisper text..."))

	local h = 250
	local f = CreateFrame("Frame", nil, win)
	win.sheet = f
	f:SetSize(RW, h)
	K.at(f, win, RX, -H + 10 + h)
	f:EnableMouse(true)
	f:EnableMouseWheel(true)
	f:SetScript("OnMouseWheel", function() end) -- the list behind it stays where it is
	local paper = f:CreateTexture(nil, "BACKGROUND")
	paper:SetAllPoints()
	artPart(paper, "spellbook-page-right", { 0.76, 0.6, 0.38, 1 }, 0.05, 0.9, 0.35, 0.95)
	local face = edge(f, 3)
	words(face, F_INK_HEAD, 16, -14, 300):SetText(L("Fısıltı metni", "Whisper text"))
	win.count = words(face, F_INK, RW - 130, -15, 110, "RIGHT")

	local field = CreateFrame("Frame", nil, f)
	field:SetSize(RW - 28, 76) -- four lines: the whole 255 letters
	K.at(field, f, 14, -36)
	local light = field:CreateTexture(nil, "BACKGROUND")
	light:SetAllPoints()
	light:SetColorTexture(1, 0.94, 0.78, 0.45)
	edge(field, 2, 0.45, 0.26, 0.1)
	local e = CreateFrame("EditBox", nil, field)
	e:SetPoint("TOPLEFT", field, "TOPLEFT", 8, -7)
	e:SetPoint("BOTTOMRIGHT", field, "BOTTOMRIGHT", -8, 5)
	e:SetMultiLine(true)
	e:SetAutoFocus(false)
	e:SetMaxLetters(255)
	e:SetFontObject(F_INK)
	local function typed() return (tostring(e:GetText() or ""):gsub("%s*[\r\n]+%s*", " ")) end -- a whisper is one line
	function e.load()
		if e:HasFocus() then return end
		e:SetText(tostring(db.msg.travelAsk or ""))
		e:SetCursorPosition(0)
	end
	e:SetScript("OnEnterPressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEscapePressed", function(self) self:ClearFocus() end)
	e:SetScript("OnEditFocusLost", function() db.msg.travelAsk = typed(); Core.changed() end)
	e:SetScript("OnTextChanged", function(_, user) if user then db.msg.travelAsk = typed(); travelRefresh() end end)
	field:EnableMouse(true)
	field:SetScript("OnMouseDown", function() e:SetFocus() end)
	win.edit = e

	words(face, F_INK_SMALL, 19, -120, RW - 40):SetText(L("{name}: oyuncunun adı     {place}: bulunduğu yer     {zone}: bölge",
		"{name}: the player's name     {place}: where they are     {zone}: the zone"))
	win.sample = K.at(K.text(face, F_INK), face, 19, -140)
	win.sample:SetWidth(RW - 38)
	win.sample:SetHeight(68)
	if win.sample.SetJustifyV then win.sample:SetJustifyV("TOP") end
	local default = redButton(f, 104, 22, function()
		e:ClearFocus()
		db.msg.travelAsk = ns.DEFAULTS.msg.travelAsk
		e:SetText(db.msg.travelAsk)
		travelRefresh()
	end)
	K.at(default, f, 16, -h + 34)
	default:SetText(L("Varsayılan", "Default"))
	win.default = default
	local close = redButton(f, 104, 22, function() e:ClearFocus(); f:Hide(); travelRefresh() end)
	K.at(close, f, RW - 120, -h + 34)
	close:SetText(L("Tamam", "Done"))
	f:SetScript("OnShow", e.load)
	f:Hide()
end

-- ---------------------------------------------------------------------------------------------
-- The window

function UI.travelBuild()
	local back = CreateFrame("Frame", "PortalForeverTravel", K.holder())
	back:SetSize(W, H)
	back:SetToplevel(true)
	back:EnableMouse(true)
	back:SetMovable(true)
	back:SetClampedToScreen(true)
	back:SetFrameStrata("MEDIUM")
	back:Hide()
	K.restorePosition(back, "travel", { "CENTER", UIParent, "CENTER", 40, 20 })
	-- the paintings lie on the portrait frame itself, under its metal; every other piece hangs on a layer over it
	local chrome = K.chrome(back, L("Uzak bölgeye git", "Travel to a far zone"))
	win = CreateFrame("Frame", nil, back)
	win:SetAllPoints(back)
	win.frame, back.content = back, win
	local function raise()
		win:SetFrameLevel(K.highestLevel(chrome) + 5)
		if win.sheet then win.sheet:SetFrameLevel(K.highestLevel(win.rows[1]) + 10) end
	end
	raise()

	local drag = CreateFrame("Frame", nil, win)
	drag:SetPoint("TOPLEFT", back, "TOPLEFT", 60, 0)
	drag:SetPoint("TOPRIGHT", back, "TOPRIGHT", -30, 0)
	drag:SetHeight(28)
	drag:EnableMouse(true)
	drag:RegisterForDrag("LeftButton")
	local startMove, stopMove = K.mover(function() return back end, "travel", function(f)
		if f.SetUserPlaced then f:SetUserPlaced(false) end
	end)
	drag:SetScript("OnDragStart", startMove)
	drag:SetScript("OnDragStop", stopMove)
	local ok, close = pcall(CreateFrame, "Button", nil, win, "UIPanelCloseButton")
	if not (ok and close) then close = K.button(win, "X", 24, 22) end
	close:SetSize(19, 19)
	close:ClearAllPoints()
	close:SetPoint("TOPRIGHT", back, "TOPRIGHT", -4, -1)
	close:SetScript("OnClick", function() UI.travelToggle() end)

	buildBand(chrome)
	buildPage(chrome)
	buildList(chrome)
	buildHeader()
	buildWhisper()
	raise()

	-- whose invite stands, for the player's line. A frame of its own: Travel.lua has the addon's one handler for it
	local ear = CreateFrame("Frame", nil, win)
	win.ear = ear
	pcall(ear.RegisterEvent, ear, "PARTY_INVITE_REQUEST")
	pcall(ear.RegisterEvent, ear, "PARTY_INVITE_CANCEL")
	ear:SetScript("OnEvent", function(_, event, name)
		invitedBy = {}
		if event == "PARTY_INVITE_REQUEST" and not (issecretvalue and issecretvalue(name)) and type(name) == "string" then
			local a = Travel.findAsked(name)
			if a then invitedBy[a.key] = GetTime() end
		end
		travelRefresh()
	end)

	back:SetScript("OnShow", function() raise(); win.edit.load(); UI.refresh() end)
	tinsert(UISpecialFrames, "PortalForeverTravel")
	-- it holds a secure button, so it cannot close during a fight, and Esc would try it on each press. This event comes
	-- right before the game locks such frames.
	Core.on("PLAYER_REGEN_DISABLED", function()
		if not back:IsShown() or InCombatLockdown() then return end
		back:Hide() -- first: closing it can refresh (the whisper box loses its focus), and that must not open it again
		reopen = GetTime()
	end)
end

local function refreshBand(zone)
	local scrolls = Core.scrollCount()
	local step, r, state = currentStep()
	local a = K.currentAction()
	local say
	if step >= 4 then say = a.text
	elseif step == 3 then
		say = string.format(state == "incoming" and L("%s seni davet etti: daveti kabul et", "%s invited you: accept the invite")
			or state == "invite" and L("%s cevap verdi", "%s answered")
			or L("%s oyuncusundan davet bekleniyor", "Waiting for an invite from %s"), r.short)
	elseif Travel.searching() then say = string.format(L("%s aranıyor...", "Searching %s..."), zone and zone.name or "")
	elseif scrolls == 0 then say = L("Önce bir Scroll of Liminal Passage gerek", "First you need a Scroll of Liminal Passage")
	elseif step == 2 then say = (Travel.inns or 0) > 0 and L("Handaki bir oyuncudan davet iste", "Ask a player in the inn for an invite")
		or L("Handa kimse görünmüyor: yine de sorabilirsin", "Nobody seems to be in an inn: you can still ask")
	else say = L("Nereye gitmek istersin?", "Where do you want to go?") end
	win.next:SetText(say)
	for i, s in ipairs(win.steps) do
		local now, done = i == step, i < step
		s.lit:SetShown(now)
		art(s.mark, done and "ui-questtracker-tracker-check" or "profession-ring-frame")
		s.number:SetText(done and "" or tostring(i))
		s.mark:SetAlpha((now or done) and 1 or 0.6)
		local c = now and GOLD or done and { 0.75, 0.85, 0.7 } or DIM
		s.number:SetTextColor(unpack(c))
		s.label:SetTextColor(unpack(c))
	end
	win.scrollIcon:SetTexture(Core.scrollIcon())
	win.scrollIcon:SetDesaturated(scrolls == 0)
	win.scrolls:SetText(scrolls > 0 and (scrolls .. L(" scroll", scrolls == 1 and " scroll" or " scrolls")) or L("Scroll yok", "No scroll"))
	win.scrolls:SetTextColor(unpack(scrolls > 0 and { 1, 0.88, 0.56 } or { 1, 0.35, 0.3 }))
	local resting = Core.resting()
	win.restIcon:SetDesaturated(not resting)
	win.restIcon:SetAlpha(resting and 1 or 0.5)
	win.rest:SetText(resting and L("Dinleniyorsun", "You are resting") or L("Handa değilsin", "Not in an inn"))
	win.rest:SetTextColor(unpack(resting and GREEN or { 1, 0.6, 0.25 }))
end

local function refreshPage(zone)
	-- the page turns to the chosen zone once, then the player turns it
	if zone and zone ~= tabZone and zone.map then
		tabZone = zone
		local c = continent(zone)
		if c ~= "both" then tab = c end
	end
	if not tab then tab = UnitFactionGroup and UnitFactionGroup("player") == "Alliance" and "E" or "K" end
	for _, b in ipairs(win.tabs) do
		local on = b.key == tab
		b.on = on
		b:SetAlpha(on and 1 or 0.65) -- as the tabs of the addon's main window
	end
	local i = 0
	for _, part in ipairs({ tab, "both" }) do
		for _, z in ipairs(Travel.zones()) do
			local b = continent(z) == part and win.zones[i + 1]
			if b then
				i = i + 1
				b.zone = z
				local on = zone ~= nil and z.name == zone.name
				local low, high = levels(z)
				local t = towns(z)
				b.name:SetText(z.name)
				b.level:SetText(low and (low .. "-" .. high) or "")
				b.town:SetText(t ~= "" and t or L("hanı var, yeri bilinmiyor", "has an inn, town unknown"))
				b.under:SetShown(on)
				b.name:SetTextColor(unpack(on and GOLD or { 0.2, 0.1, 0.03 }))
				b.level:SetTextColor(unpack(on and { 1, 0.95, 0.8 } or { 0.32, 0.16, 0.05 }))
				b.town:SetTextColor(unpack(on and { 0.92, 0.84, 0.68 } or { 0.32, 0.16, 0.05 }))
				b:Show()
			end
		end
	end
	for k = i + 1, ZONE_ROWS do win.zones[k]:Hide() end
end

local function refreshHeader(zone)
	showMap(zone and zone.map or AZEROTH)
	win.title:SetText(zone and zone.name or "Azeroth")
	local about = {}
	local low, high = levels(zone)
	if low then about[1] = string.format(L("Seviye %d-%d", "Level %d-%d"), low, high) end
	local t = zone and towns(zone) or ""
	if t ~= "" then about[#about + 1] = L("Han: ", "Inn: ") .. t end
	win.about:SetText(zone and table.concat(about, "   •   ") or L("Soldaki sayfadan bir bölge seç.", "Pick a zone on the left page."))
	local n = #Travel.rows
	local all = n + (Travel.away or 0)
	win.foundText:SetText(zone and Travel.total and all > 0 and (string.format(L("%d oyuncu, %d tanesi han kasabasında", "%d players, %d in an inn town"), all, n)
		.. (Travel.capped and L("  (oyun en çok 50 gösterir)", "  (the game shows 50 at most)") or "")) or "")
	win.again:SetShown(zone ~= nil)
	K.setEnabled(win.again, not Travel.searching() and Travel.searchWait() == 0)
	win.again.look()
end

local STATE_LIGHT = { waiting = { 0.3, 0.2, 0.75, 0.6 }, invite = { 0.12, 0.5, 0.15, 0.6 }, invited = { 0.12, 0.5, 0.15, 0.45 },
	incoming = { 0.62, 0.4, 0.04, 0.75 }, group = { 0.12, 0.5, 0.15, 0.6 } }

local function refreshRow(row, r, why)
	local state, extra = stateOf(r)
	row.row = r
	if not (r.classFile and art(row.icon, "groupfinder-icon-class-" .. r.classFile:lower())) then
		row.icon:SetTexture("Interface\\Icons\\INV_Misc_QuestionMark")
		row.icon:SetTexCoord(0, 1, 0, 1)
	end
	row.name:SetText(r.short)
	local cr, cg, cb = classColor(r)
	row.name:SetTextColor(cr + (1 - cr) * 0.15, cg + (1 - cg) * 0.15, cb + (1 - cb) * 0.15) -- the shaman's blue is too dark here
	row.level:SetText(r.level and tostring(r.level) or "")
	local answered = state == "invite" or state == "invited"
	row.area:SetText(answered and ("\"" .. extra:gsub("|", "||") .. "\"") or r.area or "?")
	row.area:SetTextColor(unpack((answered or r.inn) and GREEN or DIM))
	row.inn:SetShown(r.inn and not answered)
	-- who cannot be in the inn steps back, unless something is going on with them
	local quiet = not r.inn and state == "ask"
	for _, part in ipairs({ row.icon, row.name, row.level, row.area }) do part:SetAlpha(quiet and 0.6 or 1) end
	row.go:SetAlpha(quiet and 0.7 or 1)

	local light = STATE_LIGHT[state]
	row.light:SetShown(light ~= nil)
	if light then shade(row.light, "HORIZONTAL", { light[1], light[2], light[3], 0 }, light) end
	local button = state == "ask" or state == "invite"
	row.go:SetShown(button)
	row.state:SetShown(not button)
	row.tick:SetShown(state == "group" or state == "invited")
	if button then
		row.go:SetText(state == "invite" and L("Davet et", "Invite") or L("Davet iste", "Ask"))
		K.setEnabled(row.go, state == "invite" or not why)
		row.go.look(state == "invite")
	else
		row.state:SetText(state == "group" and L("Gruptasın", "In their group")
			or state == "incoming" and L("Seni davet etti!", "Invited you!")
			or state == "invited" and L("Davet edildi", "Invited")
			or state == "waiting" and ((extra or 0) < 1 and L("Bekleniyor", "Waiting") or string.format(L("Bekleniyor, %d dk", "Waiting, %d min"), extra))
			or string.format(L("Soruldu, %d dk", "Asked, %d min"), extra or 0))
		row.state:SetTextColor(unpack(state == "incoming" and GOLD or state == "waiting" and ARCANE or state == "asked" and DIM or GREEN))
	end
end

local function refreshList(zone, why)
	local list = lines()
	local last = math.max(0, #list - ROWS)
	offset = math.max(0, math.min(offset, last))
	win.bar:SetShown(last > 0)
	win.bar.setting = true
	win.bar:SetMinMaxValues(0, last)
	win.bar:SetValue(offset)
	win.bar.setting = nil
	for i = 1, ROWS do
		local row, r = win.rows[i], list[i + offset]
		local head = r and r.head
		row:SetShown(r ~= nil and not head)
		row.head:SetShown(head ~= nil)
		row.row = nil
		if head then
			row.head.label:SetText(head)
			row.head.label:SetTextColor(unpack(r.inn and GOLD or DIM))
			row.head.label:ClearAllPoints()
			row.head.label:SetPoint("LEFT", row.head, "LEFT", r.inn and 28 or 6, 0)
			row.head.inn:SetShown(r.inn == true)
			row.head.line:SetColorTexture(unpack(r.inn and { 0.86, 0.68, 0.3, 0.45 } or { 0.6, 0.55, 0.45, 0.25 }))
		elseif r then
			refreshRow(row, r, why)
		end
	end

	local empty, searching = #list == 0, Travel.searching()
	local title, say
	if searching then
		title = string.format(L("%s aranıyor...", "Searching %s..."), zone and zone.name or "")
		say = L("Oyunun cevabı bekleniyor.", "Waiting for the game's answer.")
	elseif zone and Travel.total and (Travel.away or 0) > 0 then
		title = L("Han kasabasında kimse yok", "Nobody in an inn town")
		say = string.format(L("%d oyuncu bölgenin başka yerlerinde: scroll onlara götürmez. Biraz sonra yeniden ara ya da başka bir bölgeyi dene.",
			"%d players are elsewhere in the zone: the scroll does not take you to them. Search again in a while, or try another zone."), Travel.away)
	elseif zone and Travel.total then
		title = L("Bu bölgede kimse yok", "Nobody in this zone")
		say = L("Biraz sonra yeniden ara ya da yakındaki başka bir bölgeyi dene.", "Search again in a while, or try another zone nearby.")
	elseif zone then
		title = L("Cevap gelmedi", "No answer came")
		say = L("Oyun bu aramaya cevap vermedi. Birkaç saniye sonra \"Yeniden ara\"ya bas.", "The game did not answer this search. Press \"Search again\" in a few seconds.")
	elseif Core.scrollCount() == 0 then
		title = L("Çantanda scroll yok", "No scroll in your bags")
		say = L("Yolculuk için Scroll of Liminal Passage gerekir. Bölgelere yine de bakabilirsin.",
			"The journey takes a Scroll of Liminal Passage. You can look at the zones all the same.")
	else
		title = L("Soldan bir bölge seç", "Pick a zone on the left")
		say = L("O bölgenin han kasabalarındaki oyuncular burada listelenir: scroll yalnız handaki oyuncuya götürür.",
			"The players in that zone's inn towns are listed here: the scroll only takes you to a player in an inn.")
	end
	win.seal:SetShown(empty)
	win.emptyTitle:SetShown(empty)
	win.empty:SetShown(empty)
	win.emptyTitle:SetText(title)
	win.empty:SetText(say)
	win.light:SetShown(empty and searching)
	if win.pulse then
		if not (empty and searching) then win.pulse:Stop() elseif not win.pulse:IsPlaying() then win.pulse:Play() end
	end
end

function travelRefresh()
	local n = Core.scrollCount()
	for _, b in ipairs(barButtons) do
		b.icon:SetTexture(Core.scrollIcon())
		b.icon:SetDesaturated(n == 0)
		b.count:SetText(n > 0 and tostring(n) or "")
	end
	-- a later frame than the one it closed in: the game locks the window only at the end of that one
	if win and reopen and GetTime() > reopen and not InCombatLockdown() then
		reopen = nil
		win.frame:Show()
	end
	if not (win and win.frame:IsShown()) then return end
	local zone, why = Travel.zone, blocked()
	refreshBand(zone)
	refreshPage(zone)
	refreshHeader(zone)
	refreshList(zone, why)

	-- in their group the reason ("you are in a group") is the plan itself
	local a = K.currentAction()
	local note = Travel.note
	if (a and a.travel) or note == why then why = nil end
	win.note:SetText((note and ("|cffffd100" .. note .. "|r") or "") .. (note and why and "\n" or "") .. (why and ("|cffff9a4d" .. why .. "|r") or ""))

	-- the whisper with the first player's name and place in it
	local text = Travel.askText(Travel.rows[1] or { short = "Name", zone = zone and zone.name or "Feralas" })
	win.count:SetText(#text .. " / 255")
	win.count:SetTextColor(unpack(#text > 255 and { 0.75, 0.05, 0.02 } or { 0.15, 0.35, 0.08 }))
	win.sample:SetText(L("Giden hali: ", "As sent: ") .. text)
	win.writing.look(win.sheet:IsShown())
end
UI.travelRefresh = travelRefresh

-- The window is open, or a fight closed it and it opens again after it.
function UI.travelBusy() return (reopen or win and win.frame:IsShown()) and true or false end

-- Holds a secure button: the game blocks showing or hiding it in combat.
function UI.travelToggle(show)
	if not win then return end
	if InCombatLockdown() then
		ns.Print(L("Savaşta pencere açılıp kapanamaz; savaştan sonra deneyin.", "The window cannot open or close in combat; try after the fight."))
		return
	end
	if win.frame:IsShown() and not show then win.frame:Hide() else win.frame:Show() end
end

-- /pf go [zone]
function UI.travelGo(text)
	if text == "" then return UI.travelToggle() end
	UI.travelToggle(true)
	offset = 0
	Travel.search(Travel.findZone(text) or { name = text:gsub('"', ""), places = {} })
end
