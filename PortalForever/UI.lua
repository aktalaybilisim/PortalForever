local ADDON, ns = ...

-- Windows: the action bar (one-key button, spell buttons, advert button) and the main window, a Blizzard portrait
-- frame with tabs: Sales, Portals, Advert, History, Settings, Messages.
local UI = {}
ns.UI = UI

local Core, db
local bar, main
local actionButtons = {}  -- the bar's and the Sales page's one-key buttons (same attributes)
local rows, checks, edits = {}, {}, {}
local currentAction
local lastTradeClick = 0
local selectTab = function() end

local ROWS = 6
local TIP_ROWS = 5
local HIST_DAYS = 14
local HIST_TIPS = 18
local WIDTH, HEIGHT = 700, 500
local INSET_X, INSET_TOP, INSET_BOTTOM, PAGE_PAD = 12, 86, 14, 10
local PAGE_W = WIDTH - 2 * INSET_X - 2 * PAGE_PAD
local WINDOW_ICON = ns.LOGO

local FONT = "Fonts\\ARIALN.TTF"
local T = ns.T
local L = ns.L

-- built when the window is built (the language is known only at login, after this file loads)
local function tabTitles()
	return { L("Satış", "Sales"), L("Portallar", "Portals"), L("Reklam", "Advert"), L("Geçmiş", "History"),
		L("Ayarlar", "Settings"), L("Mesajlar", "Messages"), L("Çubuk", "Bar") }
end

-- Every SetText of our own texts and buttons goes through ns.T (see Data.lua).
local function translit(widget)
	local setText = widget.SetText
	widget.SetText = function(self, s) return setText(self, T(s)) end
	return widget
end

local function tipLine(s, r, g, b)
	GameTooltip:AddLine(T(s), r, g, b)
end

local function makeFont(name, size, r, g, b, flags)
	local f = CreateFont(name)
	f:SetFont(FONT, size, flags or "")
	f:SetTextColor(r, g, b)
	return f
end
local F_GOLD = makeFont("PortalForeverFontGold", 13, 1, 0.82, 0)
local F_WHITE = makeFont("PortalForeverFontWhite", 13, 1, 1, 1)
local F_SMALL = makeFont("PortalForeverFontSmall", 12, 0.75, 0.75, 0.75)
local F_GRAY = makeFont("PortalForeverFontGray", 13, 0.5, 0.5, 0.5)
local F_HEAD = makeFont("PortalForeverFontHead", 14, 1, 0.82, 0)
local F_EARN = makeFont("PortalForeverFontEarn", 16, 1, 0.82, 0)
local F_COUNT = makeFont("PortalForeverFontCount", 13, 1, 1, 1, "OUTLINE")
local F_QUEUE = makeFont("PortalForeverFontQueue", 16, 0.35, 1, 0.35, "OUTLINE") -- customers waiting for a portal
-- the bar
local F_BAR_TITLE = makeFont("PortalForeverFontBarTitle", 17, 1, 0.88, 0.56)
local F_BAR_IDLE = makeFont("PortalForeverFontBarIdle", 17, 0.72, 0.72, 0.72)
local F_BAR_OK = makeFont("PortalForeverFontBarOk", 13, 0.42, 0.9, 0.42)
local F_BAR_WAIT = makeFont("PortalForeverFontBarWait", 13, 0.75, 0.75, 0.75)
local F_BAR_KEY = makeFont("PortalForeverFontBarKey", 13, 0.92, 0.96, 1)
local F_BAR_TINY = makeFont("PortalForeverFontBarTiny", 11, 0.85, 0.85, 0.85)
local F_BAR_COUNT = makeFont("PortalForeverFontBarCount", 13, 1, 1, 1, "OUTLINE")
local F_BAR_QUEUE = makeFont("PortalForeverFontBarQueue", 16, 0.35, 1, 0.35, "OUTLINE")
local F_BAR_MONEY = makeFont("PortalForeverFontBarMoney", 13, 1, 1, 1)
local F_TIMER = makeFont("PortalForeverFontTimer", 20, 0.45, 1, 0.45, "OUTLINE")

local GOLD = { 0.86, 0.68, 0.3 }
local ROUND_EDGE = "Interface\\Tooltips\\UI-Tooltip-Border"
local WHITE8 = "Interface\\Buttons\\WHITE8X8"

-- A rounded border (and an optional fill) on a frame of its own, so it draws over the owner's textures.
local function roundBorder(owner, pad, edgeSize, color, fill)
	local f = CreateFrame("Frame", nil, owner, BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetPoint("TOPLEFT", owner, "TOPLEFT", -pad, pad)
	f:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", pad, -pad)
	if f.SetBackdrop then
		f:SetBackdrop({ bgFile = fill and WHITE8 or nil, edgeFile = ROUND_EDGE, edgeSize = edgeSize,
			insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		f:SetBackdropBorderColor(color[1], color[2], color[3], color[4] or 1)
		if fill then f:SetBackdropColor(fill[1], fill[2], fill[3], fill[4] or 1) end
	end
	return f
end

-- The framed look: a soft shadow, a dark outer rim, the gold line and a faint inner hairline, from the outside in.
-- Returns the gold frame (its level is the highest of the rings: put text over the owner on it).
local function goldFrame(owner, edgeSize, opts)
	opts = opts or {}
	local base = owner:GetFrameLevel()
	local rings = {}
	if opts.shadow then
		rings[#rings + 1] = roundBorder(owner, opts.shadow, edgeSize + 4, { 0, 0, 0, 0.45 })
	end
	rings[#rings + 1] = roundBorder(owner, (opts.pad or 0) + 2, edgeSize, { 0.02, 0.02, 0.03, 1 })
	local gold = roundBorder(owner, opts.pad or 0, edgeSize, opts.color or GOLD, opts.fill)
	rings[#rings + 1] = gold
	local hair = CreateFrame("Frame", nil, owner, BackdropTemplateMixin and "BackdropTemplate" or nil)
	local inset = math.floor(edgeSize / 3) - (opts.pad or 0)
	hair:SetPoint("TOPLEFT", owner, "TOPLEFT", inset, -inset)
	hair:SetPoint("BOTTOMRIGHT", owner, "BOTTOMRIGHT", -inset, inset)
	if hair.SetBackdrop then
		hair:SetBackdrop({ edgeFile = WHITE8, edgeSize = 1 })
		hair:SetBackdropBorderColor(1, 0.86, 0.5, opts.hairAlpha or 0.22)
	end
	rings[#rings + 1] = hair
	-- the rings sit just above the owner, outermost lowest; the owner's own children (if any) go above them
	for i, f in ipairs(rings) do
		f:EnableMouse(false)
		f:SetFrameLevel(base + i)
	end
	return gold, base + #rings
end

-- A vertical gradient texture (newer and older API), a flat colour where neither exists.
local function gradient(tex, top, bottom)
	tex:SetTexture(WHITE8)
	local ok = CreateColor and pcall(tex.SetGradient, tex, "VERTICAL", CreateColor(unpack(bottom)), CreateColor(unpack(top)))
	if not ok and tex.SetGradientAlpha then
		ok = pcall(tex.SetGradientAlpha, tex, "VERTICAL", bottom[1], bottom[2], bottom[3], bottom[4], top[1], top[2], top[3], top[4])
	end
	if not ok then tex:SetColorTexture(bottom[1], bottom[2], bottom[3], bottom[4]) end
end

local function text(parent, fontObject, justify)
	local fs = parent:CreateFontString(nil, "OVERLAY")
	fs:SetFontObject(fontObject or F_WHITE)
	fs:SetJustifyH(justify or "LEFT")
	return translit(fs)
end

local function at(widget, parent, x, y)
	widget:SetPoint("TOPLEFT", parent, "TOPLEFT", x, y)
	return widget
end

local BACKDROP_THIN = {
	bgFile = "Interface\\Tooltips\\UI-Tooltip-Background",
	edgeFile = "Interface\\Tooltips\\UI-Tooltip-Border",
	tile = true, tileSize = 16, edgeSize = 16,
	insets = { left = 4, right = 4, top = 4, bottom = 4 },
}

local function savePosition(frame, key)
	local point, _, relPoint, x, y = frame:GetPoint(1)
	db.ui[key] = { point = point, relPoint = relPoint, x = x, y = y }
end

local function restorePosition(frame, key, default)
	local p = db.ui[key]
	frame:ClearAllPoints()
	if type(p) == "table" and p.point then
		frame:SetPoint(p.point, UIParent, p.relPoint or p.point, p.x or 0, p.y or 0)
	else
		frame:SetPoint(unpack(default))
	end
end

local function button(parent, label, w, h, onClick)
	local b = CreateFrame("Button", nil, parent, "UIPanelButtonTemplate")
	b:SetSize(w, h or 22)
	b:SetNormalFontObject(F_GOLD)
	b:SetHighlightFontObject(F_WHITE)
	b:SetDisabledFontObject(F_GRAY)
	translit(b)
	b:SetText(label)
	if onClick then b:SetScript("OnClick", onClick) end
	return b
end

local function setEnabled(b, on)
	if on then b:Enable() else b:Disable() end
end

local function hideTip() GameTooltip:Hide() end

-- A check box with its label. get/set default to the setting `key`.
local function check(parent, label, x, y, key, get, set)
	local c = CreateFrame("CheckButton", nil, parent, "UICheckButtonTemplate")
	c:SetSize(24, 24)
	at(c, parent, x, y)
	if c.text then c.text:SetText("") end
	if c.Text then c.Text:SetText("") end
	local t = text(c, F_WHITE)
	t:SetPoint("LEFT", c, "RIGHT", 2, 0)
	t:SetText(label)
	get = get or function() return db[key] end
	set = set or function(v) db[key] = v end
	c:SetScript("OnClick", function(self)
		set(self:GetChecked() and true or false)
		Core.changed()
	end)
	c.load = function() c:SetChecked(get() and true or false) end
	checks[#checks + 1] = c
	return c
end

-- An edit box. onChange (optional) runs on every keystroke, for live previews.
local function edit(parent, w, x, y, get, set, numeric, onChange)
	local e = CreateFrame("EditBox", nil, parent, "InputBoxTemplate")
	e:SetSize(w, 20)
	at(e, parent, x, y)
	e:SetAutoFocus(false)
	e:SetFontObject(F_WHITE)
	e:SetMaxLetters(255)
	if numeric then e:SetNumeric(true) end
	local function save(self)
		set(self:GetText())
		Core.changed()
	end
	e:SetScript("OnEnterPressed", function(self) save(self); self:ClearFocus() end)
	e:SetScript("OnEscapePressed", function(self) self:SetText(tostring(get() or "")); self:ClearFocus() end)
	e:SetScript("OnEditFocusLost", save)
	if onChange then
		e:SetScript("OnTextChanged", function(self, user) if user then onChange(self:GetText()) end end)
	end
	e.load = function()
		if e:HasFocus() then return end
		e:SetText(tostring(get() or ""))
		e:SetCursorPosition(0)
	end
	edits[#edits + 1] = e
	return e
end

-- A box with a text that is sent: several versions fit, and the tooltip lists what goes out in turn (Core.versions).
function UI.versionBox(e, key, name, hint)
	e:SetMaxLetters(1000)
	e:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		tipLine(name)
		if hint then GameTooltip:AddLine(T(hint), 0.8, 0.8, 0.8, true) end
		local list = Core.versions(key)
		if #list > 1 then
			tipLine(L("Her seferinde bunlardan biri gider:", "Each time one of these is sent:"))
			for _, v in ipairs(list) do GameTooltip:AddLine("- " .. v, 1, 1, 1, true) end
		elseif db.varyText and #list == 1 then
			GameTooltip:AddLine(T(L("Hep bu gider. Başka söyleyiş eklemek için araya \" // \" yaz.", "Always this one. Add other versions with \" // \" between them.")), 0.5, 1, 0.5, true)
		end
		GameTooltip:Show()
	end)
	e:SetScript("OnLeave", hideTip)
end

local function label(parent, s, x, y, fontObject)
	local fs = text(parent, fontObject or F_WHITE)
	at(fs, parent, x, y)
	fs:SetText(s)
	return fs
end

-- "label [ 2 ]" for a whole-number setting.
local function numberSetting(parent, s, key, x, y, min, max, boxX)
	label(parent, s, x, y - 3)
	edit(parent, 40, x + (boxX or 190), y, function() return db[key] end, function(v)
		local n = tonumber(v)
		if n then db[key] = math.max(min, math.min(max, math.floor(n))) end
	end, true)
end

-- "[-] value [+]" for a number changed in steps. set(v) returns false when the change was refused (combat).
-- show(v) gives the text. Reloaded with the check boxes.
local function stepper(parent, x, y, get, set, step, min, max, show)
	local minus = button(parent, "-", 26, 22)
	at(minus, parent, x, y)
	local value = text(parent, F_WHITE, "CENTER")
	value:SetPoint("LEFT", minus, "RIGHT", 0, 0)
	value:SetWidth(54)
	local plus = button(parent, "+", 26, 22)
	plus:SetPoint("LEFT", value, "RIGHT", 0, 0)
	local holder = {}
	holder.load = function()
		local v = get()
		value:SetText(show and show(v) or tostring(v))
		setEnabled(minus, v > min)
		setEnabled(plus, v < max)
	end
	local function change(d)
		set(math.max(min, math.min(max, get() + d)))
		holder.load()
	end
	minus:SetScript("OnClick", function() change(-step) end)
	plus:SetScript("OnClick", function() change(step) end)
	checks[#checks + 1] = holder
	return holder
end

-- A small list that opens under a button. options() = { { label, value } }.
local function dropdown(parent, w, x, y, options, get, set)
	local b = button(parent, "", w, 22)
	at(b, parent, x, y)
	local menu = CreateFrame("Frame", nil, b, BackdropTemplateMixin and "BackdropTemplate" or nil)
	menu:SetFrameStrata("DIALOG")
	menu:SetPoint("TOPLEFT", b, "BOTTOMLEFT", 0, -2)
	if menu.SetBackdrop then menu:SetBackdrop(BACKDROP_THIN); menu:SetBackdropColor(0, 0, 0, 0.95) end
	menu:EnableMouse(true)
	menu:Hide()
	menu.items = {}
	local function labelOf(v)
		for _, o in ipairs(options()) do if o.value == v then return o.label end end
		return tostring(v or "")
	end
	b.load = function() b:SetText(labelOf(get())) end
	b:SetScript("OnClick", function()
		if menu:IsShown() then menu:Hide() return end
		local opts = options()
		for i, o in ipairs(opts) do
			local it = menu.items[i]
			if not it then
				it = CreateFrame("Button", nil, menu)
				it:SetSize(w - 12, 20)
				it:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 20)
				local hl = it:CreateTexture(nil, "HIGHLIGHT")
				hl:SetAllPoints()
				hl:SetColorTexture(1, 1, 1, 0.15)
				it.label = text(it, F_WHITE)
				it.label:SetPoint("LEFT", it, "LEFT", 4, 0)
				menu.items[i] = it
			end
			it.label:SetText(o.label)
			it:SetScript("OnClick", function()
				set(o.value)
				menu:Hide()
				b.load()
				Core.changed()
			end)
			it:Show()
		end
		for i = #opts + 1, #menu.items do menu.items[i]:Hide() end
		menu:SetSize(w, 12 + #opts * 20)
		menu:Show()
	end)
	edits[#edits + 1] = b
	return b
end

-- ---------------------------------------------------------------------------------------------
-- Spell buttons: the faction's three portals (left click: Portal for the group, right click: Teleport for yourself),
-- Conjure Water and Conjure Food (the highest rank known).

local spellButtons = {}
local RUNE_PORTALS, RUNE_TELEPORT = 17032, 17031

local function itemCount(id)
	local fn = (C_Item and C_Item.GetItemCount) or GetItemCount
	if not fn then return 0 end
	local ok, n = pcall(fn, id)
	return ok and tonumber(n) or 0
end

local function spellSlots()
	local faction
	if UnitFactionGroup then
		local ok, f = pcall(UnitFactionGroup, "player")
		if ok then faction = f end
	end
	local list = {}
	for _, code in ipairs(ns.DEST_ORDER) do
		local d = ns.DEST[code]
		if not (faction == "Alliance" or faction == "Horde") or d.faction == faction then
			list[#list + 1] = { kind = "portal", code = code }
		end
	end
	list[#list + 1] = { kind = "water" }
	list[#list + 1] = { kind = "food" }
	return list
end

local function slotIcon(slot)
	if slot.kind == "portal" then return ns.DEST[slot.code].icon end
	return slot.kind == "water" and ns.ICON_WATER or ns.ICON_FOOD
end

local function slotName(slot)
	if slot.kind == "portal" then return ns.DEST[slot.code].name end
	return slot.kind == "water" and L("Su", "Water") or L("Yemek", "Food")
end

local function spellTooltip(self)
	local s = self.slot
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	if s.kind == "portal" then
		local d = ns.DEST[s.code]
		tipLine(d.name)
		if self.here then
			tipLine(L("Şu an bu şehirdesin: buton pasif.", "You are in this city: button off."), 1, 0.5, 0.3)
			GameTooltip:Show()
			return
		end
		tipLine(Core.spellKnown(d.portal) and L("Tıkla: Portal (grup için)", "Click: Portal (for the group)")
			or L("Portal büyüsü bilinmiyor", "Portal spell not known"), 1, 1, 1)
		local _, names = Core.portalWaiting()
		if names[s.code] then
			tipLine(string.format(L("Grupta bekleyen: %d (%s)", "Waiting in the group: %d (%s)"), #names[s.code],
				table.concat(names[s.code], ", ")), 0.35, 1, 0.35)
		end
		local runes = itemCount(RUNE_PORTALS)
		tipLine(string.format("Rune of Portals: %d", runes) .. ((runes == 0 and Core.reagentFree())
			and L(" (gerekmiyor: Reagent Economy)", " (not needed: Reagent Economy)") or ""), 0.8, 0.8, 0.8)
	else
		local water = s.kind == "water"
		local id = Core.knownRank(water and ns.CONJURE_WATER or ns.CONJURE_FOOD)
		tipLine(water and L("Su yap", "Conjure water") or L("Yemek yap", "Conjure food"))
		tipLine(id and ((Core.spellName(id) or "") .. L(" (en yüksek rank)", " (highest rank)")) or L("Büyü bilinmiyor", "Spell not known"), 1, 1, 1)
		tipLine(L("Çantada: ", "In bags: ") .. Core.countItems(water and ns.WATER_ITEMS or ns.FOOD_ITEMS), 0.8, 0.8, 0.8)
	end
	GameTooltip:Show()
end

-- An icon button: dark tile, cropped icon, rounded gold frame, count in the corner.
local function iconFrame(b)
	local bg = b:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(0.02, 0.04, 0.07, 1)
	local icon = b:CreateTexture(nil, "ARTWORK")
	icon:SetPoint("TOPLEFT", b, "TOPLEFT", 2, -2)
	icon:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -2, 2)
	icon:SetTexCoord(0.08, 0.92, 0.08, 0.92)
	b.icon = icon
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetPoint("TOPLEFT", icon, "TOPLEFT")
	hl:SetPoint("BOTTOMRIGHT", icon, "BOTTOMRIGHT")
	hl:SetColorTexture(1, 0.9, 0.6, 0.18)
	b.border = goldFrame(b, 12, { pad = 3, hairAlpha = 0.14 })
	b.count = text(b.border, F_COUNT, "RIGHT")
	b.count:SetPoint("BOTTOMRIGHT", b, "BOTTOMRIGHT", -3, 3)
	-- portal buttons: how many customers in the group wait for this city (green, top left; empty when none)
	b.wait = text(b.border, F_QUEUE, "LEFT")
	b.wait:SetPoint("TOPLEFT", b, "TOPLEFT", 3, -3)
end

-- A row of spell buttons on `parent` from (x, y) to the right; returns how many. withLabels: a name under each.
-- place (optional) takes the list of buttons and positions them itself (the bar, with its own rows and alignment).
local function buildSpellRow(parent, x, y, size, gap, withLabels, place)
	local slots = spellSlots()
	local row = {}
	for i, slot in ipairs(slots) do
		local b = CreateFrame("Button", nil, parent, "SecureActionButtonTemplate")
		b:SetSize(size, size)
		if not place then at(b, parent, x + (i - 1) * (size + gap), y) end
		row[i] = b
		b:RegisterForClicks("LeftButtonUp", "LeftButtonDown") -- right click does nothing
		b.slot = slot
		iconFrame(b)
		b.icon:SetTexture(slotIcon(slot))
		if withLabels then
			local l = text(parent, F_SMALL, "CENTER")
			l:SetPoint("TOP", b, "BOTTOM", 0, -3)
			l:SetWidth(size + gap)
			l:SetWordWrap(false)
			l:SetText(slotName(slot))
		end
		b:SetScript("OnEnter", spellTooltip)
		b:SetScript("OnLeave", hideTip)
		spellButtons[#spellButtons + 1] = b
	end
	if place then place(row) end
	return #slots
end

local portalKeys = {} -- city code -> hidden secure button for that city's key binding

-- What a secure button does, for the log, when it changes after login. Every login wrote some 16 such lines, and the
-- 400 the log keeps held nothing else.
local function logChange(button, text)
	if button.logged and button.logged ~= text then Core.log(text) end
	button.logged = text
end

-- Counts and greying every refresh; the spells themselves only out of combat and only when they change.
local function refreshSpells(tick)
	local combat = InCombatLockdown()
	local runes = itemCount(RUNE_PORTALS)
	local free = runes == 0 and Core.reagentFree() -- the portals need no rune (Legacy talent Reagent Economy)
	if not (tick and UI.bagCounts and GetTime() < UI.bagCounts.till) then
		UI.bagCounts = { water = Core.countItems(ns.WATER_ITEMS), food = Core.countItems(ns.FOOD_ITEMS), till = GetTime() + 10 }
	end
	local water, food = UI.bagCounts.water, UI.bagCounts.food
	local here = Core.currentCity()
	local waiting = Core.portalWaiting()
	for _, b in ipairs(spellButtons) do
		local s = b.slot
		local left, right
		b.here = s.kind == "portal" and s.code == here
		if s.kind == "portal" then
			local d = ns.DEST[s.code]
			local pk = Core.spellKnown(d.portal)
			-- only the portal, never the self teleport (one wrong click sent the mage away); the city we stand in:
			-- nothing, so its portal cannot be opened by mistake
			if not b.here then left = pk and d.portal or nil end
			local n = not b.here and waiting[s.code] or 0
			b.wait:SetText(n > 0 and tostring(n) or "")
			b.count:SetText((pk and not b.here and not free) and tostring(runes) or "")
			-- few runes left: the count turns red
			if runes <= ns.RUNE_WARN then b.count:SetTextColor(1, 0.25, 0.25) else b.count:SetTextColor(1, 1, 1) end
		else
			left = Core.knownRank(s.kind == "water" and ns.CONJURE_WATER or ns.CONJURE_FOOD)
			b.count:SetText(tostring(s.kind == "water" and water or food))
		end
		b.icon:SetDesaturated(left == nil)
		-- only when it changes: the buttons are secure, and in combat the game may refuse calls on them
		local alpha = b.here and 0.35 or 1
		if b.alpha ~= alpha then b.alpha = alpha; b:SetAlpha(alpha) end
		local sig = tostring(left) .. ":" .. tostring(right)
		if not combat and b.sig ~= sig then
			local leftName, rightName = left and Core.spellName(left), right and Core.spellName(right)
			logChange(b, L("Büyü butonu ayarı: ", "Spell button set: ") .. tostring(s.code or s.kind) .. " -> " .. tostring(leftName or "-"))
			b:SetAttribute("type1", leftName and "spell" or nil)
			b:SetAttribute("spell1", leftName)
			b:SetAttribute("type2", rightName and "spell" or nil)
			b:SetAttribute("spell2", rightName)
			b.sig = sig
		end
	end
	-- the small bar while the service is off: left click conjures water, Shift + left click food (retail: Conjure
	-- Refreshment on the left click). With the service on nothing is cast: a click opens the bar.
	local mini = bar and bar.mini
	if mini and not combat then
		local w = not db.enabled and Core.knownRank(ns.CONJURE_WATER) or nil
		local f = not db.enabled and Core.knownRank(ns.CONJURE_FOOD) or nil
		local wn, fn = w and Core.spellName(w) or nil, f and Core.spellName(f) or nil
		local left, shift = wn or fn, wn and fn or nil
		local sig = tostring(left) .. ":" .. tostring(shift)
		if mini.sig ~= sig then
			mini.sig = sig
			logChange(mini, L("Simge büyüsü: ", "Icon spells: ") .. tostring(left or "-") .. " / " .. tostring(shift or "-"))
			mini:SetAttribute("type1", left and "spell" or nil)
			mini:SetAttribute("spell1", left)
			mini:SetAttribute("shift-type1", shift and "spell" or nil)
			mini:SetAttribute("shift-spell1", shift)
		end
	end
	-- the key binding of each city (hidden buttons): the portal when known, nothing for the city we stand in
	for code, b in pairs(portalKeys) do
		local d = ns.DEST[code]
		local name = code ~= here and Core.spellKnown(d.portal) and Core.spellName(d.portal) or nil
		if not combat and b:GetAttribute("spell") ~= name then
			logChange(b, L("Şehir tuşu ayarı: ", "City key set: ") .. code .. " -> " .. tostring(name or "-"))
			b:SetAttribute("type", name and "spell" or nil)
			b:SetAttribute("spell", name)
		end
	end
end

-- One hidden button per city, PortalForeverPortal_SW and so on, for Esc > Key Bindings > Portal Forever
-- (Bindings.xml). A key press is a click, so the portal is still cast only by the player's press.
local function buildPortalKeys()
	for _, code in ipairs(ns.DEST_ORDER) do
		local b = CreateFrame("Button", "PortalForeverPortal_" .. code, UIParent, "SecureActionButtonTemplate")
		b:RegisterForClicks("AnyUp", "AnyDown") -- works with either "cast on key down" setting
		b:Hide()
		portalKeys[code] = b
	end
end

-- ---------------------------------------------------------------------------------------------
-- Advert buttons (plain buttons: a click sends the advert). The corner shows minutes since the last advert, or a red
-- "!" when the reminder time has passed.

local adButtons = {}
local AD_ICON = "Interface\\Icons\\INV_Misc_Horn_01"
local AD_WAIT = 30

local function adDue()
	local every = tonumber(db.adRemind) or 0
	if every <= 0 or not db.enabled then return false end
	local ago = Core.lastAdAgo()
	return ago == nil or ago >= every * 60
end

local function clock(seconds)
	seconds = math.max(0, math.ceil(seconds))
	return string.format("%d:%02d", math.floor(seconds / 60), seconds % 60)
end

-- What the advert button counts down to: ("wait", seconds) during the 30 s pause after an advert, ("next", seconds)
-- until the reminder, ("due") when it is time, ("ago", seconds) with the reminder off, or nil before the first advert.
local function adState()
	local ago = Core.lastAdAgo()
	if ago and ago < AD_WAIT then return "wait", AD_WAIT - ago end
	if adDue() then return "due" end
	local every = (tonumber(db.adRemind) or 0) * 60
	if ago and every > 0 then return "next", every - ago end
	if ago then return "ago", ago end
	return nil
end

local function adTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	tipLine(L("Reklam yap", "Advertise"))
	tipLine(L("Sıradaki kanal: ", "Next channel: ") .. tostring(Core.adTargetLabel() or L("yok", "none")), 1, 1, 1)
	tipLine(L("Sol tık: reklamı kanala gönder   Sağ tık: bağır (yell)", "Left click: send the advert to the channel   Right click: yell it"), 1, 1, 1)
	tipLine(L("Shift ile: mahsur oyuncu reklamı (sol kanal, sağ bağır)", "With Shift: the stuck player advert (left channel, right yell)"), 0.8, 0.8, 0.8)
	local ago = Core.lastAdAgo()
	tipLine(ago and string.format(L("Son reklam: %s önce", "Last advert: %s ago"), clock(ago))
		or L("Bu oturumda reklam yapılmadı", "No advert this session"), 0.8, 0.8, 0.8)
	local state, secs = adState()
	if state == "wait" then tipLine(string.format(L("Tekrar gönderebilmek için: %d sn", "Can send again in: %d s"), math.ceil(secs)), 0.8, 0.8, 0.8)
	elseif state == "next" then tipLine(L("Sonraki reklama: ", "Next advert in: ") .. clock(secs), 0.8, 0.8, 0.8)
	elseif state == "due" then tipLine(L("Reklam zamanı!", "Advert time!"), 1, 0.3, 0.3)
	elseif (tonumber(db.adRemind) or 0) <= 0 then
		tipLine(L("Hatırlatma kapalı (Reklam sekmesinden açılır).", "Reminder off (turn it on in the Advert tab)."), 0.8, 0.8, 0.8)
	end
	GameTooltip:Show()
end

local function buildAdButton(parent, x, y, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	at(b, parent, x, y)
	iconFrame(b)
	b.icon:SetTexture(AD_ICON)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:SetScript("OnClick", function(self, mouse)
		-- left: the advert channel of the settings; right: yelled. With Shift: the advert for stuck players.
		local stuck = IsShiftKeyDown and IsShiftKeyDown() and true or false
		if not stuck and Core.portalCalls() then
			-- our portal stands: call customers to it ("open for 42 more sec")
			Core.portalAdvertise(mouse == "RightButton" and "yell" or nil)
		else
			Core.advertise(stuck, mouse == "RightButton" and "yell" or nil)
		end
		adTooltip(self)
	end)
	b:SetScript("OnEnter", adTooltip)
	b:SetScript("OnLeave", hideTip)
	adButtons[#adButtons + 1] = b
	return b
end

-- The Portal chat on the bar: a chat bubble that switches the Portal window on and off. Lit while it is on, grey
-- while it is off (whispers and group chat are then in the game's chat as usual).
local CHAT_ICON = "Interface\\ChatFrame\\UI-ChatIcon-Chat-Up"
local chatButtons = {}

local function chatTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	tipLine(L("Portal sohbeti", "Portal chat"))
	tipLine(db.chatTab and L("Açık: müşteri fısıltıları ve grup sohbeti Portal penceresinde.",
		"On: customers' whispers and group chat in the Portal window.")
		or L("Kapalı: fısıltılar ve grup sohbeti oyunun sohbetinde.", "Off: whispers and group chat in the game's chat."), 1, 1, 1)
	tipLine(L("Tıkla: aç / kapat", "Click: on / off"), 0.8, 0.8, 0.8)
	GameTooltip:Show()
end

local function refreshChatButtons()
	for _, b in ipairs(chatButtons) do
		local on = db.chatTab and true or false
		b.icon:SetDesaturated(not on)
		b.icon:SetAlpha(on and 1 or 0.45)
	end
end

local function buildChatButton(parent, x, y, size)
	local b = CreateFrame("Button", nil, parent)
	b:SetSize(size, size)
	at(b, parent, x, y)
	iconFrame(b)
	b.icon:SetTexture(CHAT_ICON)
	b.icon:SetTexCoord(0, 1, 0, 1)
	b:SetScript("OnClick", function(self)
		Core.setChatTab(not db.chatTab)
		refreshChatButtons()
		Core.changed()
		chatTooltip(self)
	end)
	b:SetScript("OnEnter", chatTooltip)
	b:SetScript("OnLeave", hideTip)
	chatButtons[#chatButtons + 1] = b
	return b
end

-- The corner: grey seconds during the pause, a white m:ss countdown to the next advert, a red "!" when it is due,
-- the time since the last advert when the reminder is off. Refreshed every second.
local function refreshAdButtons()
	local state, secs = adState()
	local corner = ""
	if state == "wait" then corner = "|cffaaaaaa" .. math.ceil(secs) .. "|r"
	elseif state == "next" then corner = clock(secs)
	elseif state == "due" then corner = "|cffff3333!|r"
	elseif state == "ago" then corner = "|cffaaaaaa" .. clock(secs) .. "|r"
	end
	for _, b in ipairs(adButtons) do
		b.icon:SetDesaturated(state == "wait")
		b.count:SetText(corner)
		if b.border.SetBackdropBorderColor then
			if state == "due" then b.border:SetBackdropBorderColor(1, 0.25, 0.2) else b.border:SetBackdropBorderColor(unpack(GOLD)) end
		end
	end

	-- the bar's progress line: the advert countdown
	if not (bar and bar.progress) then return end
	local value, label, r, g, b = 0, L("Bu oturumda reklam yapılmadı", "No advert this session"), 0.5, 0.5, 0.5
	local every = (tonumber(db.adRemind) or 0) * 60
	if state == "wait" then
		value, label, r, g, b = 1 - secs / AD_WAIT, string.format(L("Reklam gönderildi  •  %d sn", "Advert sent  •  %d s"), math.ceil(secs)), 0.45, 0.6, 0.75
	elseif state == "next" then
		value, label, r, g, b = 1 - secs / every, L("Sonraki reklam  ", "Next advert  ") .. clock(secs), 0.86, 0.66, 0.24
	elseif state == "due" then
		value, label, r, g, b = 1, L("Reklam zamanı!  Borazana tıkla", "Advert time!  Click the horn"), 0.9, 0.22, 0.18
	elseif state == "ago" then
		label = L("Son reklam ", "Last advert ") .. clock(secs) .. L(" önce", " ago")
	end
	local pcode, pleft = Core.portalCalls()
	if pcode then
		value, r, g, b = pleft / (ns.PORTAL_SECONDS or 60), 0.3, 0.8, 0.4
		label = string.format(L("%s portalı açık %d sn: borazana tıkla, müşteri çağır", "Portal to %s open %d s: click the horn for customers"),
			ns.DEST[pcode].short, pleft)
	end
	bar.progress:SetValue(math.max(0, math.min(1, value)))
	bar.progress:SetStatusBarColor(r, g, b)
	bar.progressText:SetText(label)
end

-- ---------------------------------------------------------------------------------------------
-- One-key buttons: cast the next portal or conjure spell (a click or the key binding), or open the next trade.

local function actionTooltip(self)
	GameTooltip:SetOwner(self, "ANCHOR_TOP")
	tipLine("Portal Forever")
	tipLine(currentAction and currentAction.text or "", 1, 1, 1)
	if currentAction and currentAction.right and self ~= bar.panel then
		tipLine(L("Sol tık ya da tuş: su   Sağ tık: yemek", "Left click or key: water   Right click: food"), 0.5, 1, 0.5)
	end
	tipLine(" ")
	tipLine(L("Tıkla ya da atadığın tuşa bas: sıradaki portalı açar,", "Click or press your bound key: opens the next portal,"), 0.8, 0.8, 0.8)
	tipLine(L("su/yemek yapar ya da trade açar.", "conjures water/food or opens a trade."), 0.8, 0.8, 0.8)
	tipLine(L("Tuş atama: Esc > Key Bindings > Portal Forever", "Key binding: Esc > Key Bindings > Portal Forever"), 0.8, 0.8, 0.8)
	tipLine(L("Makro: /click PortalForeverActionButton LeftButton 1", "Macro: /click PortalForeverActionButton LeftButton 1"), 0.8, 0.8, 0.8)
	if self == bar.panel then
		tipLine(db.ui.barLocked and L("Konum kilitli   Sağ tık: ana pencere", "Position locked   Right click: main window")
			or L("Sürükle: taşı   Sağ tık: ana pencere", "Drag: move   Right click: main window"), 0.8, 0.8, 0.8)
		tipLine(L("Boyut, kilit, hizalama: Çubuk sekmesi", "Size, lock, alignment: Bar tab"), 0.8, 0.8, 0.8)
	end
	GameTooltip:Show()
end

-- The key bound to the one-key button, as the game writes it ("Space"), or nil.
local function boundKey()
	if not GetBindingKey then return nil end
	local ok, key = pcall(GetBindingKey, "CLICK PortalForeverActionButton:LeftButton")
	if not (ok and key) then return nil end
	if GetBindingText then
		local ok2, s = pcall(GetBindingText, key)
		if ok2 and type(s) == "string" and s ~= "" then return s end
	end
	return key
end

-- After a click on a one-key button (a key press is a click too). The trade step is not a spell: it runs here. A key
-- press clicks twice (down and up), hence the half second guard.
local lastMarkClick, lastKickClick = 0, 0
local function afterClick(b, mouse, down)
	-- Both edges of one press come here, and the action may change between them (a trade opens, a second passes): only
	-- the first edge does something. Until the second one the button keeps its spell (UI.pressOpen in applyAction).
	local since = b.pressedAt
	b.pressedAt = down and GetTime() or nil
	UI.heldAt = b.pressedAt
	if not down and since and GetTime() - since < 30 then
		UI.applyAction()
		return
	end
	local a = currentAction
	if not a then return end
	local second = mouse == "RightButton" and a.right -- its own spell, without our mark
	Core.log(L("Tuşa basıldı (", "Key pressed (") .. (down and L("aşağı", "down") or L("yukarı", "up")) .. "): " .. tostring(a.kind) .. " - " .. tostring(second and a.rightText or a.text))
	if not second and (a.kind == "mark" or a.markWith) and GetTime() - lastMarkClick > 0.5 then
		lastMarkClick = GetTime()
		Core.markClicked()
	end
	if a.kind == "invite" then
		local next = Core.nextInvite() -- they may have said no since the button was set
		if next and next.entry == a.entry then Core.invite(a.entry) end
		Core.changed()
	end
	if a.kind == "who" then ns.Ask.look(a.entry) end
	-- Arcane Intellect: a press that does not land (too low level, out of sight) is not offered forever
	if a.buff and a.entry then a.entry.intPresses = (a.entry.intPresses or 0) + 1 end
	if a.kind == "trade" and GetTime() - lastTradeClick > 0.5 then
		lastTradeClick = GetTime()
		Core.openTrade(a.entry)
	end
	-- served customers: the game allows the removal only from a click like this one
	if (a.kind == "kick" or a.kickWith) and GetTime() - lastKickClick > 0.5 then
		lastKickClick = GetTime()
		Core.kickDue(a.entry)
	end
	-- a journey's steps (Travel.lua). Each clears itself, so the second edge of the press finds nothing to do
	if a.kind == "item" and a.unit and ns.Travel then ns.Travel.pressed(a.travel, a.host) end
	if a.kind == "summon" then ns.Travel.acceptSummon() end
	if a.kind == "leave" then ns.Travel.leave() end
end

-- Before the secure click: /tm a second time could take the icon off again, so out of combat a second quick press gets
-- the macro without its /tm line (applyAction puts it back later). The release of a press keeps the line: the game runs
-- the button once per press, and for a mouse click (or with "cast on key down" off) that is at the release.
local function beforeClick(b, _, down)
	if down and UI.heldAt then -- the release of the press before never came (the mouse left the button)
		UI.heldAt = nil
		UI.applyAction()
	end
	if not down and b.pressedAt then return end
	local m = b:GetAttribute("type") == "macro" and b:GetAttribute("macrotext")
	if not m or InCombatLockdown() or GetTime() - lastMarkClick > 0.5 then return end
	local rest = m:match("^/tm[^\n]*\n(.*)$")
	Core.log(L("İkinci basış: /tm satırı çıkarıldı", "Second press: /tm line removed"))
	if rest then
		b:SetAttribute("macrotext", rest)
	elseif m:match("^/tm") then
		b:SetAttribute("type", nil)
		b:SetAttribute("macrotext", nil)
	end
end

local function buildActionButton(parent, name, size)
	local b = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
	b:SetSize(size, size)
	b:RegisterForClicks("AnyUp", "AnyDown") -- works with either "cast on key down" setting
	iconFrame(b)
	b.icon:SetTexture(ns.ICON_IDLE)
	b:SetScript("OnEnter", actionTooltip)
	b:SetScript("OnLeave", hideTip)
	b:SetScript("PreClick", beforeClick)
	b:SetScript("PostClick", afterClick)
	actionButtons[#actionButtons + 1] = b
	return b
end

-- ---------------------------------------------------------------------------------------------
-- The bar

-- A secure one-key button drawn as a key cap: "Space" (the bound key) or "Tıkla".
local KEY_EDGE = { 0.36, 0.64, 0.82 }
local function buildKeyButton(parent, name, w, h)
	local b = CreateFrame("Button", name, parent, "SecureActionButtonTemplate")
	b:SetSize(w, h)
	b:RegisterForClicks("AnyUp", "AnyDown")
	local skin = goldFrame(b, 12, { color = KEY_EDGE, fill = { 0.04, 0.1, 0.16, 0.95 }, hairAlpha = 0.12 })
	b.label = text(skin, F_BAR_KEY, "CENTER")
	b.label:SetPoint("CENTER", b, "CENTER", 0, 0)
	b:SetScript("OnEnter", function(self)
		if skin.SetBackdropBorderColor then skin:SetBackdropBorderColor(0.6, 0.85, 1) end
		actionTooltip(self)
	end)
	b:SetScript("OnLeave", function()
		if skin.SetBackdropBorderColor then skin:SetBackdropBorderColor(unpack(KEY_EDGE)) end
		hideTip()
	end)
	b:SetScript("PreClick", beforeClick)
	b:SetScript("PostClick", afterClick)
	actionButtons[#actionButtons + 1] = b
	return b
end

-- The bar: a navy panel with a gold frame (big action icon, what comes next, key cap, today's money, the advert
-- countdown), and the portal / water / food / advert buttons in a row under it.
-- The bar comes in three sizes, all in the same proportions: medium and small are the large bar times 0.87 and
-- 0.75, every part (fonts, icons, buttons, spacing) alike. Each is drawn at its own whole pixel sizes rather than
-- scaled, so the letters stay sharp; they have a dark shadow to stay readable.
local BAR_BASE = { w = 430, h = 100, icon = 54, pad = 13, textX = 80, titleY = -16, statusY = -42, textR = -132,
	ctl = 20, inset = 9, keyW = 108, keyH = 30, keyX = -12, keyY = -38, tinyY = 17, trackY = 10, moneyGap = 13,
	title = 17, status = 14, key = 14, tiny = 12, count = 14, money = 14 }
local BAR_RATIO = { large = 1, medium = 0.87, small = 0.75 }
local BAR_SIZES = {}
for name, r in pairs(BAR_RATIO) do
	local t = { ratio = r }
	for k, v in pairs(BAR_BASE) do t[k] = math.floor(v * r + 0.5) end
	BAR_SIZES[name] = t
end
local S = BAR_SIZES.large -- the size in use (applyBarSize)

-- Moving a window. The bar and the main window hold secure spell buttons, so the game blocks StartMoving and
-- StopMovingOrSizing on them in combat: a drag is not started in combat, and one still going when combat began is
-- stopped only after combat (UI.refresh runs on PLAYER_REGEN_ENABLED). Returns the start and stop handlers.
local movers = {}
local function mover(getFrame, key, after)
	local m = {}
	function m.start()
		if InCombatLockdown() or m.moving then return end
		if key == "bar" and db.ui.barLocked then return end -- locked on the Bar tab (or /pf bar lock)
		m.moving = true
		getFrame():StartMoving()
	end
	function m.stop()
		if not m.moving then return end
		if InCombatLockdown() then m.pending = true return end
		m.moving, m.pending = nil, nil
		local f = getFrame()
		f:StopMovingOrSizing()
		if after then after(f) end
		savePosition(f, key)
	end
	movers[#movers + 1] = m
	return m.start, m.stop
end
local startBarMove, stopBarMove = mover(function() return bar end, "bar", function() UI.placeChat() end)

-- Hidden in combat (setting hideInCombat). The bar and the window hold secure buttons, so only the game's secure state
-- driver may hide them in combat: both sit in this full-screen holder, which the driver hides while in combat (with
-- the Portal chat window and the portals' countdowns, which hold nothing secure and sit on the bar). The
-- driver can be set only out of combat; UI.refresh sets it when the setting and the driver differ.
local combatHolder, combatHideSet
local function getCombatHolder()
	if not combatHolder then
		combatHolder = CreateFrame("Frame", "PortalForeverCombatHolder", UIParent)
		combatHolder:SetAllPoints(UIParent)
	end
	return combatHolder
end
local function applyCombatHide()
	local want = db.hideInCombat and true or false
	if not combatHolder or combatHideSet == want or InCombatLockdown() then return end
	if not (RegisterStateDriver and UnregisterStateDriver) then return end
	if want then
		RegisterStateDriver(combatHolder, "visibility", "[combat] hide; show")
	else
		UnregisterStateDriver(combatHolder, "visibility")
		combatHolder:Show()
	end
	combatHideSet = want
end

-- The bar's look, set on the Bar tab: its size (small, medium, large), the buttons per row and how the rows and the panel line up
-- (left, center, right).
local BAR_SIZE, BAR_GAP, BAR_PER_ROW = 40, 8, 12
local BAR_DEFAULT_POS = { "CENTER", UIParent, "CENTER", 0, -180 }
local function barSizeName() return BAR_SIZES[db.ui.barSize] and db.ui.barSize or "large" end
-- the buttons under the panel, smaller with the bar
local function barBtn() return math.floor(BAR_SIZE * S.ratio + 0.5) end
local function barGap() return math.max(3, math.floor(BAR_GAP * S.ratio + 0.5)) end
local function barPerRow() return math.max(2, math.min(20, math.floor(tonumber(db.ui.barPerRow) or BAR_PER_ROW))) end
local function barAlign()
	local a = db.ui.barAlign
	return (a == "left" or a == "right") and a or "center"
end

-- Positions the spell buttons (and the advert button after them) in rows under the panel, each row and the panel
-- aligned within the bar's width, then sizes the bar. Moves secure buttons: out of combat only.
local function placeBarButtons(buttons)
	bar.rowButtons = buttons
	-- the Portal chat button first, the scroll next to it (WoW Forever: opens the Travel window), then the spells, the
	-- horn last
	local list = { bar.chatBtn }
	if bar.travelBtn then list[#list + 1] = bar.travelBtn end
	for _, b in ipairs(buttons) do list[#list + 1] = b end
	list[#list + 1] = bar.adBtn
	local per, step, total = barPerRow(), barBtn() + barGap(), #list
	local lines = math.ceil(total / per)
	bar.fullW = math.max(S.w, 6 + math.min(total, per) * step - barGap())
	bar.fullH = S.h + 8 + lines * step - barGap() + 3
	local align = barAlign()
	local function left(w, pad)
		if align == "center" then return math.floor((bar.fullW - w) / 2 + 0.5) end
		if align == "right" then return bar.fullW - w - pad end
		return pad
	end
	bar.panelX = left(S.w, 0)
	bar.panel:ClearAllPoints()
	bar.panel:SetPoint("TOPLEFT", bar, "TOPLEFT", bar.panelX, 0)
	for k, b in ipairs(list) do
		local line, col = math.floor((k - 1) / per), (k - 1) % per
		local inLine = math.min(per, total - line * per)
		b:SetSize(barBtn(), barBtn())
		if b.count then b.count:SetFontObject(F_BAR_COUNT) end
		if b.wait then b.wait:SetFontObject(F_BAR_QUEUE) end
		b:ClearAllPoints()
		at(b, bar.full, left(inLine * step - barGap(), 3) + col * step, -(S.h + 8) - line * step)
		b.rowsBelow = (lines - 1 - line) * step -- what is under it: an open portal's countdown goes below the last row
	end
	if not bar.isMini then bar:SetSize(bar.fullW, bar.fullH) end
	UI.placeChat() -- the Portal window on the bar takes its width
end

-- Lays the bar out again after a change on the Bar tab. Returns false in combat (the game blocks it).
function UI.layoutBar()
	if not (bar and bar.rowButtons) then return true end
	if InCombatLockdown() then
		ns.Print(L("Savaşta çubuk değiştirilemez, savaştan sonra tekrar dene.", "The bar cannot change in combat; try again after combat."))
		return false
	end
	placeBarButtons(bar.rowButtons)
	return true
end

-- Sets every part of the bar to the chosen size: fonts, the panel, the icon, the texts, the buttons, the icon-only
-- bar. Secure buttons move and resize: out of combat only.
-- a dark shadow under every letter: thin text stays readable on the bar's dark panel and over the world
local function setFont(f, size, flags)
	f:SetFont(FONT, size, flags or "")
	f:SetShadowColor(0, 0, 0, 1)
	f:SetShadowOffset(1, -1)
end
local function applyBarSize()
	S = BAR_SIZES[barSizeName()]
	setFont(F_BAR_TITLE, S.title); setFont(F_BAR_IDLE, S.title)
	setFont(F_BAR_OK, S.status); setFont(F_BAR_WAIT, S.status)
	setFont(F_BAR_KEY, S.key); setFont(F_BAR_TINY, S.tiny)
	setFont(F_BAR_COUNT, S.count, "OUTLINE"); setFont(F_BAR_MONEY, S.money)
	setFont(F_BAR_QUEUE, S.count + 3, "OUTLINE")
	if not (bar and bar.panel) then return end
	local p = bar.panel
	p:SetSize(S.w, S.h)
	bar.action:SetSize(S.icon, S.icon)
	bar.action:ClearAllPoints()
	at(bar.action, p, S.pad, -S.pad)
	bar.money:ClearAllPoints()
	bar.money:SetPoint("TOPRIGHT", p, "TOPRIGHT", -(S.inset + 2 * S.ctl + S.moneyGap), -(S.inset + 4))
	-- the title ends where today's money starts (its width changes), the status line where the key cap starts
	bar.title:ClearAllPoints()
	bar.title:SetPoint("TOPLEFT", p, "TOPLEFT", S.textX, S.titleY)
	bar.title:SetPoint("RIGHT", bar.money, "LEFT", -8, 0)
	bar.status:ClearAllPoints()
	bar.status:SetPoint("TOPLEFT", p, "TOPLEFT", S.textX, S.statusY)
	bar.status:SetPoint("RIGHT", p, "RIGHT", S.textR, 0)
	bar.close:SetSize(S.ctl, S.ctl)
	bar.close:ClearAllPoints()
	bar.close:SetPoint("TOPRIGHT", p, "TOPRIGHT", -S.inset, -S.inset)
	bar.shrink:SetSize(S.ctl, S.ctl)
	bar.key:SetSize(S.keyW, S.keyH)
	bar.key:ClearAllPoints()
	bar.key:SetPoint("TOPRIGHT", p, "TOPRIGHT", S.keyX, S.keyY)
	bar.progressText:ClearAllPoints()
	bar.progressText:SetPoint("BOTTOM", p, "BOTTOM", 0, S.tinyY)
	bar.track:ClearAllPoints()
	bar.track:SetPoint("BOTTOMLEFT", p, "BOTTOMLEFT", S.pad, S.trackY)
	bar.track:SetPoint("BOTTOMRIGHT", p, "BOTTOMRIGHT", -S.pad, S.trackY)
	if bar.mini then
		bar.mini:SetSize(S.icon, S.icon)
		bar.mini:ClearAllPoints()
		at(bar.mini, bar, S.pad, -S.pad)
	end
	for _, b in ipairs({ bar.action, bar.mini, bar.adBtn }) do
		if b and b.count then b.count:SetFontObject(F_BAR_COUNT) end
	end
	if bar.rowButtons then placeBarButtons(bar.rowButtons) end
	if bar.isMini then bar:SetSize(S.icon + 2 * S.pad, S.icon + 2 * S.pad) end
end

-- Small, medium or large; kept where the bar is (by its top left corner).
function UI.setBarSize(name)
	if not BAR_SIZES[name] then return false end
	if not bar then
		db.ui.barSize = name ~= "large" and name or nil
		return true
	end
	if InCombatLockdown() then
		ns.Print(L("Savaşta çubuk değiştirilemez, savaştan sonra tekrar dene.", "The bar cannot change in combat; try again after combat."))
		return false
	end
	local x, y = bar:GetLeft(), bar:GetTop()
	db.ui.barSize = name ~= "large" and name or nil
	applyBarSize()
	if x and y then
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", x, y)
		savePosition(bar, "bar")
	end
	return true
end
UI.barSizeName = function() return barSizeName() end

-- Back to the middle of the screen, a little below the centre.
function UI.resetBarPosition()
	db.ui.bar = nil
	if not bar then return true end
	if InCombatLockdown() then
		ns.Print(L("Savaşta çubuk değiştirilemez, savaştan sonra tekrar dene.", "The bar cannot change in combat; try again after combat."))
		return false
	end
	restorePosition(bar, "bar", BAR_DEFAULT_POS)
	UI.placeChat()
	return true
end

local function buildBar()
	bar = CreateFrame("Frame", "PortalForeverBar", getCombatHolder())
	bar:SetFrameStrata("LOW") -- under every window until the bar is clicked (see the end of buildBar)
	bar.parts = { [bar] = true } -- what counts as the bar for such a click: the portals' countdowns too
	bar:SetClampedToScreen(true)
	bar:SetMovable(true)
	-- before 0.5.6 the bar was scaled (50 to 150%): the nearest size takes its place, and the saved position, kept in
	-- the bar's own scaled units, becomes screen units
	local old = tonumber(db.ui.barScale)
	if old then
		db.ui.barSize = (old < 0.8 and "small") or (old < 0.95 and "medium") or nil
		local pos = db.ui.bar
		if type(pos) == "table" then pos.x, pos.y = (pos.x or 0) * old, (pos.y or 0) * old end
		db.ui.barScale = nil
	end
	S = BAR_SIZES[barSizeName()]
	restorePosition(bar, "bar", BAR_DEFAULT_POS)
	-- everything of the full bar sits in one frame, so the small bar (only the icon) can hide it at once
	local full = CreateFrame("Frame", nil, bar)
	full:SetAllPoints(bar)
	bar.full = full

	local panel = CreateFrame("Frame", nil, full, BackdropTemplateMixin and "BackdropTemplate" or nil)
	panel:SetPoint("TOPLEFT", bar, "TOPLEFT", 0, 0)
	panel:SetSize(S.w, S.h)
	if panel.SetBackdrop then
		panel:SetBackdrop({ bgFile = WHITE8, insets = { left = 3, right = 3, top = 3, bottom = 3 } })
		panel:SetBackdropColor(0.03, 0.05, 0.09, 0.96)
	end
	local shade = panel:CreateTexture(nil, "BACKGROUND", nil, 2)
	shade:SetPoint("TOPLEFT", panel, "TOPLEFT", 3, -3)
	shade:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -3, 3)
	gradient(shade, { 0.1, 0.18, 0.28, 0.75 }, { 0.02, 0.04, 0.07, 0.2 })
	-- shadow, dark rim, gold line, inner hairline
	goldFrame(panel, 16, { shadow = 6 })
	panel:EnableMouse(true)
	panel:RegisterForDrag("LeftButton")
	panel:SetScript("OnDragStart", startBarMove)
	panel:SetScript("OnDragStop", stopBarMove)
	panel:SetScript("OnMouseUp", function(_, mouse) if mouse == "RightButton" then UI.toggle() end end)
	panel:SetScript("OnEnter", actionTooltip)
	panel:SetScript("OnLeave", hideTip)
	bar.panel = panel

	local btn = buildActionButton(panel, "PortalForeverActionButton", 54)
	at(btn, panel, 13, -13)
	bar.action = btn

	bar.title = text(panel, F_BAR_TITLE)
	bar.title:SetPoint("TOPLEFT", panel, "TOPLEFT", 80, -16)
	bar.title:SetPoint("RIGHT", panel, "RIGHT", -132, 0)
	bar.title:SetWordWrap(false)
	bar.status = text(panel, F_BAR_OK)
	bar.status:SetPoint("TOPLEFT", panel, "TOPLEFT", 80, -42)
	bar.status:SetPoint("RIGHT", panel, "RIGHT", -132, 0)
	bar.status:SetWordWrap(false)

	bar.money = text(panel, F_BAR_MONEY, "RIGHT")
	bar.money:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -62, -13)

	local close = CreateFrame("Button", nil, panel)
	close:SetSize(20, 20)
	close:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -9, -9)
	bar.close = close
	local closeSkin = goldFrame(close, 10, { fill = { 0.3, 0.06, 0.04, 0.95 }, hairAlpha = 0 })
	local x = text(closeSkin, F_GOLD, "CENTER")
	x:SetPoint("CENTER", close, "CENTER", 0, 0)
	x:SetText("X")
	close:SetScript("OnClick", function()
		Core.log(L("Çubuğun X'ine tıklandı", "Bar X clicked"))
		hideTip()
		Core.setEnabled(false) -- the bar shrinks to its icon; a click on the icon starts the service again
	end)
	close:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		tipLine(L("Servisi durdur (çubuk simgeye küçülür, simgeye tıklayınca yeniden başlar)",
			"Stop the service (the bar shrinks to its icon; a click on the icon starts it again)"))
		GameTooltip:Show()
	end)
	close:SetScript("OnLeave", hideTip)

	-- minimize, left of the X: only the big icon stays, a click on it brings the bar back
	local shrink = CreateFrame("Button", nil, panel)
	shrink:SetSize(20, 20)
	shrink:SetPoint("RIGHT", close, "LEFT", -4, 0)
	bar.shrink = shrink
	local shrinkSkin = goldFrame(shrink, 10, { fill = { 0.06, 0.12, 0.2, 0.95 }, hairAlpha = 0 })
	local dash = text(shrinkSkin, F_GOLD, "CENTER")
	dash:SetPoint("CENTER", shrink, "CENTER", 0, 1)
	dash:SetText("-")
	shrink:SetScript("OnClick", function() UI.setMini(true) end)
	shrink:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		tipLine(L("Küçült: sadece simge kalır", "Minimize: only the icon stays"))
		tipLine(L("Simgeye tıkla: çubuk geri açılır", "Click the icon: the bar comes back"), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	shrink:SetScript("OnLeave", hideTip)

	bar.key = buildKeyButton(panel, "PortalForeverKeyButton", 108, 30)
	bar.key:SetPoint("TOPRIGHT", panel, "TOPRIGHT", -12, -38)

	-- the advert countdown along the bottom
	bar.progressText = text(panel, F_BAR_TINY, "CENTER")
	bar.progressText:SetPoint("BOTTOM", panel, "BOTTOM", 0, 17)
	local track = panel:CreateTexture(nil, "ARTWORK")
	track:SetPoint("BOTTOMLEFT", panel, "BOTTOMLEFT", 13, 10)
	track:SetPoint("BOTTOMRIGHT", panel, "BOTTOMRIGHT", -13, 10)
	track:SetHeight(5)
	bar.track = track
	track:SetColorTexture(0, 0, 0, 0.55)
	bar.progress = CreateFrame("StatusBar", nil, panel)
	bar.progress:SetPoint("TOPLEFT", track, "TOPLEFT", 0, 0)
	bar.progress:SetPoint("BOTTOMRIGHT", track, "BOTTOMRIGHT", 0, 0)
	bar.progress:SetStatusBarTexture("Interface\\TargetingFrame\\UI-StatusBar")
	bar.progress:SetMinMaxValues(0, 1)
	bar.progress:SetValue(0)

	-- portal / water / food buttons, then the advert button, in rows under the panel (placeBarButtons)
	bar.adBtn = buildAdButton(full, 0, 0, barBtn())
	bar.chatBtn = buildChatButton(full, 0, 0, barBtn())
	bar.travelBtn = UI.travelButton and UI.travelButton(full, barBtn()) or nil
	buildSpellRow(full, 0, 0, barBtn(), barGap(), false, placeBarButtons)

	-- the small bar: the action icon alone, where the big icon is. While the service is on, a click opens the bar
	-- again (the key binding keeps working on the hidden one-key button). While it is off the icon conjures for
	-- yourself: left click water, Shift + left click food (the spells are set in refreshSpells), and a right click
	-- starts the service, which opens the bar.
	local mini = CreateFrame("Button", nil, bar, "SecureActionButtonTemplate")
	mini:SetSize(54, 54)
	at(mini, bar, 13, -13)
	iconFrame(mini)
	mini.icon:SetTexture(ns.ICON_IDLE)
	mini:RegisterForClicks("AnyUp", "AnyDown")
	mini:SetAttribute("useOnKeyDown", false) -- on release: a drag swallows the click, so moving the icon never casts
	-- Ctrl + left click opens the Travel window (WoW Forever), with the service off too: it casts nothing
	if UI.travelToggle then mini:SetAttribute("ctrl-type1", "") end
	mini:RegisterForDrag("LeftButton")
	mini:SetScript("OnDragStart", startBarMove)
	mini:SetScript("OnDragStop", stopBarMove)
	mini:SetScript("PostClick", function(_, mouse, down)
		if down then return end
		if mouse == "LeftButton" and UI.travelToggle and IsControlKeyDown() then
			UI.travelToggle()
		elseif mouse == "RightButton" then
			if db.enabled then
				UI.toggle()
			else
				db.ui.barMini = nil
				Core.setEnabled(true)
			end
		elseif db.enabled then
			UI.setMini(false)
		end
	end)
	mini:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		tipLine("Portal Forever")
		if db.enabled then
			tipLine(currentAction and currentAction.text or "", 1, 1, 1)
			tipLine(" ")
			tipLine(L("Tıkla: çubuğu aç   Sağ tık: ana pencere", "Click: open the bar   Right click: main window"), 0.8, 0.8, 0.8)
		else
			tipLine(L("Servis kapalı", "Service off"), 1, 0.3, 0.3)
			tipLine(" ")
			local w, f = Core.knownRank(ns.CONJURE_WATER), Core.knownRank(ns.CONJURE_FOOD)
			if w then tipLine(L("Sol tık: ", "Left click: ") .. tostring(Core.spellName(w)), 0.8, 0.8, 0.8) end
			if f then
				tipLine((w and L("Shift + sol tık: ", "Shift + left click: ") or L("Sol tık: ", "Left click: "))
					.. tostring(Core.spellName(f)), 0.8, 0.8, 0.8)
			end
			tipLine(L("Sağ tık: servisi başlat (çubuk açılır)", "Right click: start the service (the bar opens)"), 0.8, 0.8, 0.8)
		end
		if UI.travelToggle then tipLine(L("Ctrl + sol tık: uzak bölgeye git", "Ctrl + left click: travel to a zone"), 0.8, 0.8, 0.8) end
		tipLine(L("Atadığın tuş sıradaki işi yapmaya devam eder.", "Your bound key still does the next action."), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	mini:SetScript("OnLeave", hideTip)
	mini:Hide()
	bar.mini = mini
	-- the saved position is the one of the shape saved with it: no shift for the panel's place at login
	bar.isMini = (db.ui.barShapeMini or (db.ui.barShapeMini == nil and db.ui.barMini)) and true or false
	bar.full:SetShown(not bar.isMini)
	mini:SetShown(bar.isMini)
	applyBarSize()
	bar:Hide()

	-- Like a window: a click on the bar brings it in front of every other window (the world map too), a click anywhere
	-- else (a vendor, the bags, the map, the world) puts it back under them. The bar holds secure buttons: its strata
	-- does not change in combat.
	local function setFront(on)
		if InCombatLockdown() then return end
		local strata = on and "HIGH" or "LOW"
		if bar:GetFrameStrata() ~= strata then bar:SetFrameStrata(strata) end
		if on then bar:Raise() end
		UI.layerChat(on)
		UI.layerPortalTimers(on)
	end
	local clicks = CreateFrame("Frame")
	bar.clicks = clicks
	if pcall(clicks.RegisterEvent, clicks, "GLOBAL_MOUSE_DOWN") then
		-- the frame under the mouse, not just the area: where the two overlap only the one on top gets the click
		local function under(parts)
			local fns = { GetMouseFoci, GetMouseFocus }
			local f
			if fns[1] then
				local ok, list = pcall(fns[1])
				f = ok and type(list) == "table" and list[1] or nil
			elseif fns[2] then
				local ok, one = pcall(fns[2])
				f = ok and one or nil
			end
			-- a forbidden frame (the game's own secure dialogs, e.g. SecureTransfer) cannot be asked for its parent from
			-- addon code: it is never part of the bar
			while f do
				if parts[f] then return true end
				local okF, forbidden = pcall(function() return f.IsForbidden and f:IsForbidden() end)
				if not okF or forbidden then return false end
				local okP, parent = pcall(function() return f.GetParent and f:GetParent() or nil end)
				f = okP and parent or nil
			end
			return false
		end
		clicks:SetScript("OnEvent", function()
			if bar:IsVisible() and under(bar.parts) then
				setFront(true)
			else
				setFront(false)
			end
		end)
	end
	if WorldMapFrame and WorldMapFrame.HookScript then
		pcall(WorldMapFrame.HookScript, WorldMapFrame, "OnShow", function() setFront(false) end)
	end
end

-- Minimize the bar to its icon (true) or bring the whole bar back (false). The full bar holds secure buttons, which
-- cannot be shown or hidden in combat: then it waits for the end of combat.
function UI.setMini(on, quiet)
	if not bar then return end
	if InCombatLockdown() then
		ns.Print(L("Savaşta çubuk değiştirilemez, savaştan sonra tekrar dene.", "The bar cannot change in combat; try again after combat."))
		return
	end
	db.ui.barMini = on and true or nil
	UI.applyShape(quiet)
	hideTip()
end

-- Puts the bar in the shape it should have: the icon when the player minimized it or the service is off, the full
-- bar otherwise. Not in combat (the Core refreshes after combat).
function UI.applyShape(quiet)
	if not bar or InCombatLockdown() then return end
	local on = (db.ui.barMini or not db.enabled) and true or false
	local was = bar.isMini and true or false
	if on == was and bar.mini:IsShown() == on then return end
	bar.isMini = on
	db.ui.barShapeMini = on
	bar.full:SetShown(not on)
	bar.mini:SetShown(on)
	-- the frame shrinks with it, so the small icon can go right to the screen edge. Pinned by its top left corner
	-- first: a resize around a centre point would move the icon. The small icon sits where the panel's icon was
	-- (the panel moves right when the bar is centred or right-aligned).
	local left, top = bar:GetLeft(), bar:GetTop()
	if left and top then
		if was ~= on then left = left + (on and 1 or -1) * (bar.panelX or 0) end
		bar:ClearAllPoints()
		bar:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		savePosition(bar, "bar")
	end
	if on then bar:SetSize(S.icon + 2 * S.pad, S.icon + 2 * S.pad) else bar:SetSize(bar.fullW, bar.fullH) end
	UI.placeChat()
	if not quiet then Core.log(on and L("Çubuk küçültüldü", "Bar minimized") or L("Çubuk açıldı", "Bar opened")) end
end

-- A one-key button is held down (its release may never come: the bar was hidden, the mouse left it).
function UI.pressOpen() return UI.heldAt ~= nil and GetTime() - UI.heldAt < 5 end

-- What the one-key button does now, for the log line of a blocked call.
function UI.actionText()
	local a = currentAction
	return a and (tostring(a.kind) .. " - " .. tostring(a.text)) or "-"
end

-- Sets the one-key buttons to the next action. Attributes cannot change in combat: then it is done after combat
-- (the Core refreshes on PLAYER_REGEN_ENABLED).
-- tick: from UI.tick, where nothing has happened: the counts of the bags are the last ones, for up to 10 s.
-- The small bar's icon: the action's. While Ctrl is held the scroll's, as Ctrl + left click opens the Travel window
-- (WoW Forever); grey when there is no scroll in the bags.
function UI.paintMini()
	local m = bar and bar.mini
	if not m then return end
	local icon, grey
	if UI.travelToggle and IsControlKeyDown() then
		icon, grey = Core.scrollIcon(), Core.scrollCount() == 0
	else
		icon, grey = m.actionIcon or ns.ICON_IDLE, m.actionGrey
	end
	m.icon:SetTexture(icon)
	m.icon:SetDesaturated(grey and true or false)
	if icon == ns.LOGO then m.icon:SetTexCoord(0, 1, 0, 1) else m.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
end

function UI.applyAction(tick)
	if not bar then return end
	UI.keysFor = nil
	local a = Core.nextAction()
	currentAction = a
	local ready = a.kind ~= "idle"
	local key = boundKey()
	local queued = #Core.queue
	bar.title:SetFontObject(ready and F_BAR_TITLE or F_BAR_IDLE)
	bar.title:SetText(a.text or "")
	bar.status:SetFontObject(ready and F_BAR_OK or F_BAR_WAIT)
	if ready then
		bar.status:SetText("|TInterface\\RaidFrame\\ReadyCheck-Ready:14|t  " .. L("Hazır", "Ready") .. "  •  "
			.. (key and string.format(L("%s tuşuna bas", "press %s"), key) or L("tıkla", "click")))
	else
		bar.status:SetText("|TInterface\\RaidFrame\\ReadyCheck-Waiting:14|t  "
			.. (queued > 0 and string.format(L("Sırada %d kişi", "%d in queue"), queued)
				or L("Servis açık  •  kanallar dinleniyor", "Service on  •  listening to channels")))
	end
	bar.money:SetText(Core.moneyIcons(Core.stats().today.gold))
	bar.key.label:SetText(key or L("Tıkla", "Click"))
	for _, b in ipairs(actionButtons) do
		if b.icon then
			local icon = a.icon or ns.ICON_IDLE
			b.icon:SetTexture(icon)
			-- a waiting spell icon goes grey; the logo keeps its colours
			b.icon:SetDesaturated(not ready and icon ~= ns.LOGO)
			-- the logo is drawn edge to edge, a game icon has a border to crop
			if icon == ns.LOGO then b.icon:SetTexCoord(0, 1, 0, 1) else b.icon:SetTexCoord(0.08, 0.92, 0.08, 0.92) end
		end
	end
	if bar.mini then -- the small bar shows the same icon: in colour when a press would do something
		-- (with the service off a click on it conjures: then not the icon of a journey's step, which the key does)
		local icon = db.enabled and a.icon or ns.ICON_IDLE
		bar.mini.actionIcon, bar.mini.actionGrey = icon, not ready and icon ~= ns.LOGO
		UI.paintMini()
	end
	refreshSpells(tick)
	refreshAdButtons()
	refreshChatButtons()
	if InCombatLockdown() or UI.pressOpen() then return end
	-- a spell (portal, conjure) or an item on a group member (the scroll to a stuck customer)
	-- or our own mark, through the secure /tm command (the client blocks a mark set by addon code)
	local kind = (a.kind == "spell" and a.spell and "spell") or (a.kind == "item" and a.item and "item")
		or (a.kind == "mark" and a.marker and "macro") or nil
	local spell = kind == "spell" and a.spell or nil
	local item = kind == "item" and a.item or nil
	local unit = (kind == "item" or kind == "spell") and a.unit or nil
	local macro = kind == "macro" and ("/tm [@player] " .. a.marker) or nil
	if a.markWith then
		-- our mark rides along: /tm first (instant), then the action itself; a trade runs in PostClick
		local line = (kind == "spell" and ("\n/cast " .. (unit and ("[@" .. unit .. "] ") or "") .. spell))
			or (kind == "item" and ("\n/use " .. (unit and ("[@" .. unit .. "] ") or "") .. item)) or ""
		kind, spell, item, unit = "macro", nil, nil, nil
		macro = "/tm [@player] " .. a.markWith .. line
	end
	local logged
	for _, b in ipairs(actionButtons) do
		if b:GetAttribute("type") ~= kind or b:GetAttribute("spell") ~= spell or b:GetAttribute("item") ~= item
			or b:GetAttribute("unit") ~= unit or b:GetAttribute("macrotext") ~= macro or b:GetAttribute("spell2") ~= a.right then
			if not logged then -- one line for both buttons (the big icon and the key cap)
				logged = true
				Core.log(L("Tuş ayarı: ", "Key set: ") .. tostring(kind) .. " "
					.. tostring(spell or item or (macro and macro:gsub("\n", " | ")) or "-") .. (unit and (" @" .. unit) or ""))
			end
			b:SetAttribute("type", kind)
			b:SetAttribute("spell", spell)
			b:SetAttribute("item", item)
			b:SetAttribute("unit", unit)
			b:SetAttribute("macrotext", macro)
			b:SetAttribute("type2", a.right and "spell" or nil) -- a right click's own spell (none: it does what the left does)
			b:SetAttribute("spell2", a.right)
		end
	end
	UI.applyShape(true)
	local show = not db.ui.barHidden
	if show and not bar:IsShown() then
		Core.log(L("Çubuk göster", "Show bar"))
		bar:Show()
	elseif not show and bar:IsShown() then
		Core.log(L("Çubuk gizle", "Hide bar"))
		bar:Hide()
	end
	UI.keysFor = Core.currentCity() or ""
end

-- ---------------------------------------------------------------------------------------------
-- Main window: frame, tabs

local function newPage(parent)
	local page = CreateFrame("Frame", nil, parent)
	page:SetPoint("TOPLEFT", parent, "TOPLEFT", PAGE_PAD, -PAGE_PAD)
	page:SetPoint("BOTTOMRIGHT", parent, "BOTTOMRIGHT", -PAGE_PAD, PAGE_PAD)
	page:SetScript("OnShow", function() UI.refresh() end) -- a tab just opened: fill it now, not at the next tick
	return page
end

local function tabsFromTemplate(host, defs)
	local tabs = CreateFrame("Frame", nil, host, "TabSystemTemplate")
	tabs.tabTemplate = "TabSystemTopButtonTemplate"
	TabSystemMixin.OnLoad(tabs)
	tabs:SetPoint("BOTTOMLEFT", host, "TOPLEFT", 18, 0)
	host.TabSystem = tabs
	Mixin(host, TabSystemOwnerMixin)
	TabSystemOwnerMixin.OnLoad(host)
	host:SetTabSystem(tabs)
	local ids = {}
	for i, d in ipairs(defs) do ids[i] = host:AddNamedTab(T(d.title), d.page) end
	host:SetTab(ids[1])
	selectTab = function(i) host:SetTab(ids[i]) end
end

-- Plain buttons when the tab template is missing.
local function tabsFallback(host, defs, parent)
	if host.TabSystem then host.TabSystem:Hide() end
	local function choose(i)
		for j, d in ipairs(defs) do
			d.page:SetShown(j == i)
			if d.button then d.button:SetAlpha(j == i and 1 or 0.65) end
		end
	end
	for i, d in ipairs(defs) do
		d.button = button(parent, d.title, 88, 22, function() choose(i) end)
		d.button:SetPoint("BOTTOMLEFT", host, "TOPLEFT", 8 + (i - 1) * 92, 3)
	end
	choose(1)
	selectTab = choose
end

local function makeChrome(frame, title)
	title = T(title or ("Portal Forever v" .. ns.VERSION))
	local ok, content = pcall(CreateFrame, "Frame", nil, frame, "PortraitFrameTemplateNoCloseButton")
	if ok and content then
		content:SetAllPoints(frame)
		if content.SetTitle then content:SetTitle(title) end
		if content.SetPortraitToAsset then pcall(content.SetPortraitToAsset, content, WINDOW_ICON) end
		return content
	end
	content = CreateFrame("Frame", nil, frame, BackdropTemplateMixin and "BackdropTemplate" or nil)
	content:SetAllPoints(frame)
	if content.SetBackdrop then
		content:SetBackdrop({ bgFile = "Interface\\DialogFrame\\UI-DialogBox-Background", edgeFile = "Interface\\DialogFrame\\UI-DialogBox-Border",
			tile = true, tileSize = 32, edgeSize = 32, insets = { left = 11, right = 12, top = 12, bottom = 11 } })
	end
	local fill = content:CreateTexture(nil, "BACKGROUND", nil, -8)
	fill:SetPoint("TOPLEFT", content, "TOPLEFT", 8, -8)
	fill:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -8, 8)
	fill:SetColorTexture(0.05, 0.05, 0.07, 0.94)
	local t = text(content, F_HEAD, "CENTER")
	t:SetPoint("TOP", content, "TOP", 0, -14)
	t:SetText(title)
	return content
end

local function makeInset(content)
	local ok, inset = pcall(CreateFrame, "Frame", nil, content, "InsetFrameTemplate")
	if not (ok and inset) then
		inset = CreateFrame("Frame", nil, content)
		local bg = inset:CreateTexture(nil, "BACKGROUND")
		bg:SetAllPoints()
		bg:SetColorTexture(0, 0, 0, 0.5)
	end
	inset:SetPoint("TOPLEFT", content, "TOPLEFT", INSET_X, -INSET_TOP)
	inset:SetPoint("BOTTOMRIGHT", content, "BOTTOMRIGHT", -INSET_X, INSET_BOTTOM)
	return inset
end

-- ---------------------------------------------------------------------------------------------
-- Sales page: earnings, next action, queue, last tips

-- (a function: the language is known only at login)
local function stateTexts()
	return {
		new = "|cffaaaaaa" .. L("Yeni", "New") .. "|r",
		invited = "|cffffff00" .. L("Davet edildi", "Invited") .. "|r",
		waiting = "|cffff8800" .. L("Sırada (grup dolu)", "Waiting (full)") .. "|r",
		grouped = "|cff00ff00" .. L("Grupta", "In group") .. "|r",
	}
end

local function stateText(e)
	if e.kickAt then return "|cff888888" .. L("Çıkarılacak", "To kick") .. "|r" end
	if e.ported and not (e.water or e.food) then return "|cff66ccff" .. L("Portal açıldı", "Portal opened") .. "|r" end
	if e.remote and e.state == "grouped" then
		if e.arrived then return "|cff00ff00" .. L("Yanındasın", "With them") .. "|r" end
		return "|cffff8800" .. L("Uzakta: ", "Away: ") .. (Core.zoneOf(e.unit) or "?") .. "|r"
	end
	if e.state == "grouped" and not e.ported and Core.isAway(e) then
		return "|cffff8800" .. L("Uzakta: ", "Away: ") .. (Core.zoneOf(e.unit) or "?") .. "|r"
	end
	if e.state == "invited" and e.joinAskedAt then return "|cffffff00" .. L("Katılma istendi", "Asked to join") .. "|r" end
	if e.state == "waiting" and e.notLeader then
		return "|cffff8800" .. L("Sırada (lider değilsin)", "Waiting (not leader)") .. "|r"
	end
	local held, city, left = nil, nil, nil
	if e.state == "new" then held, city, left = Core.held(e) end
	if held then -- not invited by itself: the Invite button does it
		local time = left and (left > 60 and string.format(L(", %d dk", ", %d min"), math.ceil(left / 60)) or string.format(L(", %d sn", ", %d s"), math.ceil(left))) or ""
		return "|cffff8800" .. (held == "declined" and L("Reddetti", "Declined") .. time
			or held == "limit" and L("2 kez davet", "Invited twice") .. time
			or held == "elsewhere" and (city and ns.DEST[city] and L("Şehri: ", "In ") .. (#ns.DEST[city].name > 14 and ns.DEST[city].short or ns.DEST[city].name)
				or e.lookedAway and L("Yeri: ", "At: ") .. e.lookedAway.name or L("Başka yerde?", "Elsewhere?"))
			or held == "ignored" and L("Yok sayılıyor", "Ignored") or L("Emin değil", "Not sure")) .. "|r"
	end
	local place = e.state == "new" and ns.Ask.stateText(e)
	if place then return (ns.Ask.isHere(e) and "|cff00ff00" or "|cffffff00") .. place .. "|r" end
	return stateTexts()[e.state] or e.state
end

-- queue columns; the buttons sit at the right edge of the page
local COLS = { name = 4, req = 150, state = 340, tip = PAGE_W - 206, inv = PAGE_W - 138, trade = PAGE_W - 84, del = PAGE_W - 30 }

local function buildRow(page, i, top)
	local row = CreateFrame("Button", nil, page)
	row:SetSize(PAGE_W, 22)
	at(row, page, 0, top - (i - 1) * 24)
	row:RegisterForClicks("RightButtonUp")
	local bg = row:CreateTexture(nil, "BACKGROUND")
	bg:SetAllPoints()
	bg:SetColorTexture(1, 1, 1, (i % 2 == 0) and 0.03 or 0.06)
	local hl = row:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints()
	hl:SetColorTexture(1, 1, 1, 0.08)
	local function cell(font, x, w)
		local fs = text(row, font)
		fs:SetPoint("LEFT", row, "LEFT", x, 0)
		fs:SetWidth(w)
		fs:SetWordWrap(false)
		return fs
	end
	row.name = cell(F_WHITE, COLS.name, 140)
	row.req = cell(F_GOLD, COLS.req, 184)
	row.state = cell(F_WHITE, COLS.state, COLS.tip - COLS.state - 6)
	row.tip = cell(F_WHITE, COLS.tip, 64)
	row.inv = button(row, L("Davet", "Invite"), 50, 20, function(self) local e = self:GetParent().entry; if e then Core.invite(e); Core.changed() end end)
	row.inv:SetPoint("LEFT", row, "LEFT", COLS.inv, 0)
	row.trade = button(row, "Trade", 50, 20, function(self) Core.openTrade(self:GetParent().entry) end)
	row.trade:SetPoint("LEFT", row, "LEFT", COLS.trade, 0)
	row.del = button(row, "X", 28, 20, function(self)
		local e = self:GetParent().entry
		if not e then return end
		if e.state == "grouped" and IsShiftKeyDown() then Core.kick(e) end
		Core.remove(e)
	end)
	row.del:SetPoint("LEFT", row, "LEFT", COLS.del, 0)
	row.del:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		tipLine(L("Sıradan sil", "Remove from queue"))
		tipLine(L("Shift+tıkla: gruptan da çıkar", "Shift+click: also kick from group"), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	row.del:SetScript("OnLeave", hideTip)
	row:SetScript("OnClick", function(self) -- right click: whisper the player
		local e = self.entry
		local tell = (ChatFrameUtil and ChatFrameUtil.SendTell) or ChatFrame_SendTell
		if e and tell then pcall(tell, e.name) end
	end)
	row:SetScript("OnEnter", function(self)
		local e = self.entry
		if not e then return end
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		tipLine(e.short)
		tipLine(L("İstek: ", "Request: ") .. ns.Parser.describe(e, not ns.isTr()), 1, 1, 1)
		tipLine(L("Nereden: ", "From: ") .. tostring(e.source or "?"), 0.8, 0.8, 0.8)
		tipLine(string.format(L("%d sn önce", "%d s ago"), math.floor(GetTime() - (e.at or GetTime()))), 0.8, 0.8, 0.8)
		tipLine(L("Sağ tık: fısılda", "Right click: whisper"), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	row:SetScript("OnLeave", hideTip)
	row:Hide()
	return row
end

local function buildSalesPage(p)
	local earnBg = p:CreateTexture(nil, "BACKGROUND")
	earnBg:SetPoint("TOPLEFT", p, "TOPLEFT", 0, 0)
	earnBg:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, 0)
	earnBg:SetHeight(48)
	earnBg:SetColorTexture(1, 0.82, 0, 0.09)
	main.earn = at(text(p, F_EARN), p, 10, -7)
	main.earn:SetWidth(PAGE_W - 160)
	main.earnSub = at(text(p, F_SMALL), p, 10, -29)
	main.earnSub:SetWidth(PAGE_W - 160)
	-- the service switch, at the right end of the earnings band
	main.service = button(p, "", 136, 28, function() Core.setEnabled(not db.enabled) end)
	at(main.service, p, PAGE_W - 144, -10)

	local act = buildActionButton(p, "PortalForeverMainActionButton", 36)
	at(act, p, 0, -58)
	main.status = at(text(p, F_SMALL), p, 44, -58)
	main.status:SetWidth(380)
	main.next = at(text(p, F_WHITE), p, 44, -76)
	main.next:SetWidth(380)
	main.next:SetWordWrap(false)
	local ad = button(p, L("Reklam Yap", "Advertise"), 104, 24, function() Core.advertise() end)
	at(ad, p, PAGE_W - 214, -62)
	local clear = button(p, L("Sırayı temizle", "Clear queue"), 104, 24, function() Core.clear() end)
	at(clear, p, PAGE_W - 104, -62)

	local queueTop = -122
	for _, h in ipairs({ { L("Oyuncu", "Player"), COLS.name }, { L("İstek", "Request"), COLS.req },
		{ L("Durum", "Status"), COLS.state }, { L("Tip", "Tip"), COLS.tip } }) do
		label(p, h[1], h[2], queueTop + 18, F_GOLD)
	end
	main.more = text(p, F_SMALL, "RIGHT")
	main.more:SetPoint("TOPRIGHT", p, "TOPRIGHT", 0, queueTop + 18)
	for i = 1, ROWS do rows[i] = buildRow(p, i, queueTop) end
	main.empty = text(p, F_GRAY, "CENTER")
	main.empty:SetPoint("TOP", p, "TOP", 0, queueTop - 50)
	main.empty:SetText(L("Sırada kimse yok. Servisi aç, şehirde bekle ya da reklam yap.",
		"Queue is empty. Turn the service on, wait in a city or advertise."))

	-- the header (title and buttons) a little higher, the rows a little lower: room between the header buttons and the
	-- Remove buttons of the first row
	local tipsTop = queueTop - ROWS * 24 - 10
	-- the bottom block shows the last tips, or the blacklist (its button switches between them)
	main.tipsTitle = label(p, L("Son tipler", "Last tips"), 0, tipsTop, F_GOLD)
	local all = button(p, L("Tüm geçmiş", "All history"), 100, 20, function() selectTab(4) end)
	at(all, p, PAGE_W - 100, tipsTop + 3)
	main.blackBtn = button(p, "", 120, 20, function()
		main.showBlack = not main.showBlack
		UI.refresh()
	end)
	at(main.blackBtn, p, PAGE_W - 228, tipsTop + 3)
	main.blackBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		tipLine(L("Kara liste", "Blacklist"))
		tipLine(L("Tip vermeden gidenler. İstekleri alınmaz; fısıldarlarsa nedeni söylenir. Trade'de tip verince listeden çıkarlar.",
			"Players who left without a tip. Their requests are not taken; when they whisper, they are told why. A tip in a trade takes them off."), 0.8, 0.8, 0.8)
		tipLine(L("Elle ekle: /pf black <isim>", "Add by hand: /pf black <name>"), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	main.blackBtn:SetScript("OnLeave", hideTip)
	main.tips = {}
	for i = 1, TIP_ROWS do
		local y = tipsTop - 22 - (i - 1) * 17
		local line = {}
		line.at = at(text(p, F_SMALL), p, 4, y); line.at:SetWidth(40)
		line.name = at(text(p, F_WHITE), p, 50, y); line.name:SetWidth(170); line.name:SetWordWrap(false)
		line.money = at(text(p, F_WHITE), p, 226, y); line.money:SetWidth(130); line.money:SetWordWrap(false)
		line.what = at(text(p, F_SMALL), p, 362, y); line.what:SetWidth(280); line.what:SetWordWrap(false)
		-- in the blacklist view: takes this player off the list
		line.remove = button(p, L("Çıkar", "Remove"), 60, 16, function(self)
			if self.key then Core.unblacklist(self.key) end
		end)
		at(line.remove, p, PAGE_W - 60, y + 1)
		line.remove:Hide()
		main.tips[i] = line
	end
	main.noTips = at(text(p, F_GRAY), p, 4, tipsTop - 22)
	main.noTips:SetText(L("Henüz tip yok.", "No tips yet."))
end

local function refreshSales()
	local s = Core.stats()
	main.earn:SetText(string.format(L("Bugün: %s      Bu oturum: %s      Toplam: %s", "Today: %s      Session: %s      Total: %s"),
		Core.moneyIcons(s.today.gold), Core.moneyIcons(Core.session.gold), Core.moneyIcons(s.gold)))
	main.earnSub:SetText(string.format(L("Bugün %d müşteri, %d portal, %d su, %d yemek   |   Toplam %d müşteri, %d portal",
		"Today %d customers, %d portals, %d water, %d food   |   Total %d customers, %d portals"),
		s.today.customers, s.today.portals, s.today.water, s.today.food, s.customers, s.portals))

	local zone = (GetRealZoneText and GetRealZoneText()) or "?"
	local ago = Core.lastAdAgo()
	main.status:SetText(string.format(L("%s (%s)   |   Son reklam: %s", "%s (%s)   |   Last advert: %s"), zone,
		Core.inCity() and ("|cff00ff00" .. L("ana şehir", "capital") .. "|r") or ("|cffff8800" .. L("şehir dışı", "out of city") .. "|r"),
		ago and (math.floor(ago / 60) .. L(" dk önce", " min ago")) or L("yok", "none")))
	main.next:SetText(L("Sıradaki: ", "Next: ") .. (currentAction and currentAction.text or "-"))

	local queue = Core.queue
	for i = 1, ROWS do
		local row, e = rows[i], queue[i]
		if e then
			row.entry = e
			row.name:SetText(e.short)
			row.req:SetText(ns.Parser.describe(e, not ns.isTr()))
			row.state:SetText(stateText(e))
			row.tip:SetText((e.tip or 0) > 0 and Core.money(e.tip) or "-")
			setEnabled(row.inv, e.state ~= "grouped" and e.state ~= "invited")
			setEnabled(row.trade, e.state == "grouped")
			row:Show()
		else
			row.entry = nil
			row:Hide()
		end
	end
	main.more:SetText(#queue > ROWS and string.format(L("+%d kişi daha", "+%d more"), #queue - ROWS) or "")
	main.empty:SetShown(#queue == 0)
	main.empty:SetText(db.enabled and L("Sırada kimse yok. İstekler dinleniyor: reklam yap ya da bekle.",
			"Queue is empty. Listening for requests: advertise or wait.")
		or L("Sırada kimse yok. Servisi aç, şehirde bekle ya da reklam yap.",
			"Queue is empty. Turn the service on, wait in a city or advertise."))

	local black = Core.blacklistList()
	main.blackBtn:SetText(main.showBlack and L("Son tipler", "Last tips")
		or (L("Kara liste", "Blacklist") .. (#black > 0 and (" (" .. #black .. ")") or "")))
	if main.showBlack then
		main.tipsTitle:SetText(L("Kara liste", "Blacklist") .. (#black > TIP_ROWS
			and string.format(L("  (+%d kişi daha: /pf black)", "  (+%d more: /pf black)"), #black - TIP_ROWS) or ""))
		for i = 1, TIP_ROWS do
			local line, b = main.tips[i], black[i]
			line.at:SetText(b and b.at > 0 and date and date("%d.%m", b.at) or "")
			line.name:SetText(b and b.name or "")
			line.money:SetText("")
			line.what:SetText(b and L("tip vermeden gitti", "left without a tip") or "")
			line.remove.key = b and b.key or nil
			line.remove:SetShown(b ~= nil)
		end
		main.noTips:SetText(L("Kara liste boş. Tip vermeden gideni sorar; /pf black <isim> ile elle eklenir.",
			"The blacklist is empty. You are asked about who leaves without a tip; /pf black <name> adds by hand."))
		main.noTips:SetShown(#black == 0)
		return
	end
	main.tipsTitle:SetText(L("Son tipler", "Last tips"))
	local log = Core.tipLog()
	for i = 1, TIP_ROWS do
		local line, t = main.tips[i], log[i]
		line.at:SetText(t and t.at or "")
		line.name:SetText(t and t.name or "")
		line.money:SetText(t and Core.moneyIcons(t.copper) or "")
		line.what:SetText(t and t.what or "")
		line.remove.key = nil
		line.remove:Hide()
	end
	main.noTips:SetText(L("Henüz tip yok.", "No tips yet."))
	main.noTips:SetShown(#log == 0)
end

-- ---------------------------------------------------------------------------------------------
-- Portals page

local function buildPortalsPage(p)
	label(p, L("Tıkla: grup için portal açar (teleport yok, yanlışlıkla gitmezsin).  Gri olanlar öğrenilmemiş.",
		"Click: opens a group portal (no teleport, so you never leave by mistake).  Grey: not learned."), 0, -2, F_SMALL)
	buildSpellRow(p, 10, -26, 48, 40, true)
	main.runes = label(p, "", 0, -104, F_SMALL)
	if UI.travelToggle then
		at(button(p, L("Uzak bölgeye git...", "Travel to a zone..."), 150, 22, function() UI.travelToggle() end), p, PAGE_W - 150, -100)
	end

	label(p, "Portal", 0, -132, F_HEAD)
	check(p, L("Portal açılınca grup sohbetine yaz:", "On portal, say in group chat:"), 0, -150, "partyAnnounce")
	check(p, L("Açık portala sonradan katılana da fısılda", "Whisper it to who joins the open portal"), 300, -150, "portalUpWhisper")
	UI.versionBox(edit(p, 570, 30, -176, function() return db.msg.portalUp end, function(v) db.msg.portalUp = v end), "portalUp", L("Portal açılınca", "When the portal is up"))
	check(p, L("Önce tip iste", "Tip before the portal"), 0, -200, "tipFirst")
	check(p, L("Sonra tip için trade aç", "Tip trade after it"), 180, -200, "tipTrade")
	check(p, L("İşi biteni gruptan çıkar", "Kick who is served"), 385, -200, "autoKick")

	label(p, L("Su ve yemek", "Water and food"), 0, -238, F_HEAD)
	numberSetting(p, L("Müşteri başına su (stack)", "Water per customer (stacks)"), "waterStacks", 0, -260, 1, 6, 200)
	numberSetting(p, L("Müşteri başına yemek (stack)", "Food per customer (stacks)"), "foodStacks", 0, -286, 0, 6, 200)
	numberSetting(p, L("Hazırda tut: su (stack)", "Keep ready: water (stacks)"), "keepWater", 320, -260, 0, 20, 200)
	numberSetting(p, L("Hazırda tut: yemek (stack)", "Keep ready: food (stacks)"), "keepFood", 320, -286, 0, 20, 200)
	-- (no "open trade by itself": the client allows a trade only from a click; the one-key button offers it)
	check(p, L("Su/yemeği trade penceresine kendisi koysun", "Put water/food in the trade window by itself"), 0, -316, "autoFillTrade")

	-- gift for a big tip: [x] En az [50] gümüş tip koyana [1] stack su + [1] stack yemek hediye
	local function num(key, min, max)
		return function() return db[key] end, function(v)
			local n = tonumber(v)
			if n then db[key] = math.max(min, math.min(max, math.floor(n))) end
		end
	end
	local bonus = check(p, "", 0, -346, "bonusOn")
	bonus:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:SetText(ns.T(L("Hediye su ve yemek", "Gift water and food")))
		GameTooltip:AddLine(ns.T(L("Trade'e bu kadar ya da daha fazla para koyan oyuncuya, almadığı su ve yemek aynı pencereye eklenir. Sen sadece kabul edersin.",
			"A player who puts this much money or more in the trade gets the water and food they did not take added to the same window. You only accept.")), 1, 1, 1, true)
		GameTooltip:Show()
	end)
	bonus:SetScript("OnLeave", hideTip)
	local function box(w, x, key, min, max)
		local get, set = num(key, min, max)
		edit(p, w, x, -346, get, set, true)
	end
	-- the smallest tip in gold, silver and copper, kept as copper (bonusMinCopper)
	label(p, L("En az", "Min"), 28, -349)
	local COIN = { 10000, 100, 1 }
	local COIN_MAX = { 9999, 99, 99 }
	local COIN_ICON = { "Interface\\MoneyFrame\\UI-GoldIcon", "Interface\\MoneyFrame\\UI-SilverIcon", "Interface\\MoneyFrame\\UI-CopperIcon" }
	local cx = 68
	for i = 1, 3 do
		local w = i == 1 and 34 or 26
		edit(p, w, cx, -346, function()
			local total = tonumber(db.bonusMinCopper) or 0
			return math.floor(total / COIN[i]) % (i == 1 and 1000000 or 100)
		end, function(v)
			local n = math.max(0, math.min(COIN_MAX[i], math.floor(tonumber(v) or 0)))
			local total = tonumber(db.bonusMinCopper) or 0
			local old = math.floor(total / COIN[i]) % (i == 1 and 1000000 or 100)
			db.bonusMinCopper = math.max(1, total + (n - old) * COIN[i])
		end, true)
		label(p, "|T" .. COIN_ICON[i] .. ":13:13|t", cx + w + 3, -349)
		cx = cx + w + 22
	end
	label(p, L("tip koyana", "tip gets"), cx, -349)
	box(30, cx + 66, "bonusWater", 0, 6)
	label(p, L("stack su +", "water +"), cx + 102, -349)
	box(30, cx + 168, "bonusFood", 0, 6)
	label(p, L("stack yemek hediye", "food stacks as a gift"), cx + 204, -349)
end

local function refreshPortals()
	local runes = itemCount(RUNE_PORTALS)
	local runeText = (runes == 0 and Core.reagentFree()) and L("0 (gerekmiyor)", "0 (not needed)") or tostring(runes)
	main.runes:SetText(string.format(L("Rune of Portals: %s     Su: %d     Yemek: %d     Liminal Passage scroll: %d",
		"Rune of Portals: %s     Water: %d     Food: %d     Liminal Passage scroll: %d"),
		runeText, Core.countItems(ns.WATER_ITEMS), Core.countItems(ns.FOOD_ITEMS), Core.scrollCount()))
end

-- ---------------------------------------------------------------------------------------------
-- Channels panel: one row per chat (say, yell and every channel we are in) with a Listen and an Advert box. The
-- advert goes to the ticked chats in turn, one per click.

local channelPanel

local function channelBox(f, x, y)
	local c = CreateFrame("CheckButton", nil, f, "UICheckButtonTemplate")
	c:SetSize(24, 24)
	at(c, f, x, y)
	if c.text then c.text:SetText("") end
	if c.Text then c.Text:SetText("") end
	return c
end

local function fillChannels()
	local f = channelPanel
	local rows = Core.channelRows()
	for i, r in ipairs(rows) do
		local row = f.rows[i]
		if not row then
			local y = -30 - (i - 1) * 22
			row = { name = at(text(f, F_WHITE), f, 12, y - 5), listen = channelBox(f, 196, y), ad = channelBox(f, 252, y) }
			row.name:SetWidth(178)
			row.name:SetWordWrap(false)
			f.rows[i] = row
		end
		row.name:SetText(r.label)
		row.listen:SetChecked(Core.listens(r.key))
		row.listen:SetScript("OnClick", function(self) Core.setListen(r.key, self:GetChecked()); Core.changed() end)
		row.ad:SetChecked(Core.advertises(r.key))
		row.ad:SetScript("OnClick", function(self)
			Core.setAdvertise(r.key, self:GetChecked())
			Core.changed()
			if UI.refreshAdvert then UI.refreshAdvert() end
		end)
		row.name:Show(); row.listen:Show(); row.ad:Show()
	end
	for i = #rows + 1, #f.rows do
		local row = f.rows[i]
		row.name:Hide(); row.listen:Hide(); row.ad:Hide()
	end
	f.note:ClearAllPoints()
	at(f.note, f, 12, -34 - #rows * 22)
	f:SetSize(320, 64 + #rows * 22)
end

function UI.toggleChannels(anchor)
	if channelPanel and channelPanel:IsShown() then channelPanel:Hide() return end
	if not channelPanel then
		local f = CreateFrame("Frame", "PortalForeverChannels", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		f:SetFrameStrata("DIALOG")
		if f.SetBackdrop then f:SetBackdrop(BACKDROP_THIN); f:SetBackdropColor(0, 0, 0, 0.95) end
		f:EnableMouse(true)
		f:SetClampedToScreen(true)
		f.rows = {}
		label(f, L("Kanallar", "Channels"), 12, -10, F_GOLD)
		label(f, L("Dinle", "Listen"), 190, -10, F_GOLD)
		label(f, L("Reklam", "Advert"), 244, -10, F_GOLD)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 2, 2)
		f.note = text(f, F_SMALL)
		f.note:SetWidth(296)
		f.note:SetText(L("Reklam: her tıklama işaretli kanalların sıradakine gider. Yeni girdiğin kanal burada çıkar.",
			"Advert: each click goes to the next ticked chat. A channel you join shows up here."))
		tinsert(UISpecialFrames, "PortalForeverChannels")
		f:Hide()
		channelPanel = f
	end
	fillChannels()
	channelPanel:ClearAllPoints()
	channelPanel:SetPoint("TOPLEFT", anchor, "BOTTOMLEFT", 0, -2)
	channelPanel:Show()
end

-- ---------------------------------------------------------------------------------------------
-- Advert page

local function buildAdvertPage(p)
	label(p, L("Reklam mesajın", "Your advert"), 0, -2, F_HEAD)
	UI.versionBox(edit(p, 520, 6, -22, function() return db.msg.ad end, function(v) db.msg.ad = v end, false,
		function(v) db.msg.ad = v; UI.refreshAdvert() end), "ad", L("Reklam mesajın", "Your advert"))
	local fillBtn = button(p, L("Otomatik doldur", "Auto-fill"), 116, 22, function()
		db.msg.ad = ns.DEFAULTS.msg.ad
		UI.loadSettings()
		UI.refreshAdvert()
	end)
	at(fillBtn, p, 540, -21)
	main.adCount = label(p, "", 6, -48, F_SMALL)
	label(p, L("{from} kanalda yön (\"UC 2\"), {dests} açabildiğin şehirler, {price} fiyat. En çok 255 karakter.",
		"{from} the direction in channels (\"UC 2\"), {dests} your cities, {price} the price. Max 255 characters."), 80, -48, F_SMALL)

	check(p, L("Şehir adlarını tıklanabilir portal linki yap ({dests})", "Make city names clickable portal links ({dests})"), 0, -70, "adLinks")

	label(p, L("Fiyat ({price})", "Price ({price})"), 4, -106)
	edit(p, 220, 130, -102, function() return db.price end, function(v) db.price = v end, false,
		function(v) db.price = v; UI.refreshAdvert() end)
	label(p, L("Kanal", "Channel"), 4, -138)
	local chanBtn = button(p, L("Kanallar...", "Channels..."), 110, 22, function(self) UI.toggleChannels(self) end)
	at(chanBtn, p, 126, -134)
	main.adNext = label(p, "", 244, -139, F_SMALL)
	main.adNext:SetWidth(140)
	main.adNext:SetWordWrap(false)
	label(p, L("Hatırlatma (dk, 0 = kapalı)", "Reminder (min, 0 = off)"), 390, -138)
	edit(p, 40, 586, -134, function() return db.adRemind end, function(v)
		local n = tonumber(v)
		if n then db.adRemind = math.max(0, math.min(120, math.floor(n))) end
	end, true)

	-- sent from the horn (or the countdown) while our portal stands
	check(p, L("Portal açıkken", "Portal open"), 0, -164, "portalAdOn")
	local portalAd = edit(p, 520, 126, -166, function() return db.msg.portalAd end, function(v) db.msg.portalAd = v end)
	UI.versionBox(portalAd, "portalAd", L("Açık portal reklamı", "Open-portal advert"),
		L("Portalın açıkken borazana ya da ekrandaki geri sayıma tıklayınca gider (sol tık kanala, sağ tık yell). {dest} portalın şehri, {secs} kalan saniye, {route} portalın yönü (kanalda \"UC 2 Orgrimmar\", yell'de \"to Orgrimmar\"). Gelen oyuncu açık portala katılır, ikinci portal açılmaz. Kutunun işareti kalkınca bu reklam gitmez, borazan normal reklamı gönderir.",
			"Sent while your portal stands, by a click on the horn or the countdown on screen (left: the channel, right: yell). {dest} the portal's city, {secs} seconds left, {route} its direction (\"UC 2 Orgrimmar\" in the channel, \"to Orgrimmar\" when yelled). Who comes joins the open portal, no second one is cast. With the box unticked this advert is not sent, and the horn sends the normal one."))

	local send = button(p, L("Kanala gönder", "Send to channel"), 160, 26, function() Core.advertise() end)
	at(send, p, 0, -196)
	send:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		tipLine(L("Reklam yalnızca senin tıklamanla gönderilir (oyun kuralı).", "The advert is sent only by your click (game rule)."), 1, 1, 1)
		tipLine(L("Çubuktaki borazan: sol tık bu reklam, sağ tık mahsur oyuncu reklamı.",
			"The horn on the bar: left click this advert, right click the stuck player advert."), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	send:SetScript("OnLeave", hideTip)
	main.adLast = label(p, "", 172, -203, F_SMALL)

	label(p, L("Nasıl görünecek", "Preview"), 0, -232, F_HEAD)
	main.adPreview = at(text(p, F_WHITE), p, 4, -250)
	main.adPreview:SetWidth(PAGE_W - 8)
	main.adPreview:SetJustifyV("TOP")

	-- the advert for stuck players: Scroll of Liminal Passage takes the mage to them, the portal opens there
	label(p, L("Mahsur oyuncu reklamı (hearthstone'u yok: scroll ile yanına gidip portal açarsın)",
		"Stuck player advert (no hearthstone: go to them with the scroll and open a portal)"), 0, -288, F_HEAD)
	UI.versionBox(edit(p, 470, 6, -306, function() return db.msg.remoteAd end, function(v) db.msg.remoteAd = v end, false,
		function(v) db.msg.remoteAd = v; UI.refreshAdvert() end), "remoteAd", L("Mahsur oyuncu reklamı", "Stuck player advert"))
	local sendRemote = button(p, L("Gönder", "Send"), 80, 22, function() Core.advertise(true) end)
	at(sendRemote, p, 486, -305)
	main.remoteCount = label(p, "", 574, -309, F_SMALL)
	check(p, L("Mahsur oyuncuya git", "Go to stuck players"), 0, -332, "remoteOn")
	label(p, L("Fiyat ({rprice})", "Price ({rprice})"), 190, -336)
	edit(p, 110, 290, -332, function() return db.remotePrice end, function(v) db.remotePrice = v end, false,
		function(v) db.remotePrice = v; UI.refreshAdvert() end)
	check(p, L("Yanına varınca portaldan önce tip iste", "On arrival, tip before the portal"), 414, -332, "remoteTipFirst")
	main.remotePreview = at(text(p, F_SMALL), p, 4, -360)
	main.remotePreview:SetWidth(PAGE_W - 8)
	main.remotePreview:SetWordWrap(false)
end

function UI.refreshAdvert()
	if not (main and main.adPreview) then return end
	local textOut, length = Core.adText()
	main.adPreview:SetText(textOut)
	local color = length > 255 and "|cffff3333" or "|cff00ff00"
	main.adCount:SetText(color .. length .. "/255|r")
	local remoteText, remoteLength = Core.adText(true)
	main.remotePreview:SetText(remoteText)
	main.remoteCount:SetText((remoteLength > 255 and "|cffff3333" or "|cff00ff00") .. remoteLength .. "/255|r")
	local ago = Core.lastAdAgo()
	local state, secs = adState()
	local nextText = (state == "next" and ("   |   " .. L("Sonraki reklama: ", "Next advert in: ") .. clock(secs)))
		or (state == "due" and ("   |   |cffff3333" .. L("Reklam zamanı!", "Advert time!") .. "|r"))
		or (state == "wait" and string.format(L("   |   %d sn bekle", "   |   wait %d s"), math.ceil(secs))) or ""
	if main.adNext then
		main.adNext:SetText(L("Sıradaki: ", "Next: ") .. tostring(Core.adTargetLabel() or L("yok", "none")))
	end
	main.adLast:SetText((ago and (L("Son reklam: ", "Last advert: ") .. clock(ago) .. L(" önce", " ago"))
		or L("Bu oturumda reklam yapılmadı", "No advert this session")) .. nextText)
end

-- ---------------------------------------------------------------------------------------------
-- History page: days on the left, tips on the right

local function buildHistoryPage(p)
	label(p, L("Günlük", "Daily"), 0, -2, F_HEAD)
	local dayCols = { { L("Tarih", "Date"), 0 }, { L("Müşteri", "Customers"), 86 }, { L("Portal", "Portals"), 146 },
		{ L("Su", "Water"), 196 }, { L("Yemek", "Food"), 236 }, { L("Kazanç", "Earned"), 290, wide = true } }
	for _, c in ipairs(dayCols) do label(p, c[1], c[2], -22, F_GOLD) end
	main.days = {}
	for i = 1, HIST_DAYS do
		local y = -40 - (i - 1) * 18
		local line = {}
		for _, c in ipairs(dayCols) do
			local fs = at(text(p, F_WHITE), p, c[2], y)
			fs:SetWidth(c.wide and 110 or 80)
			fs:SetWordWrap(false)
			line[#line + 1] = fs
		end
		main.days[i] = line
	end

	local x = 420
	label(p, L("Tipler", "Tips"), x, -2, F_HEAD)
	label(p, L("Saat", "Time"), x, -22, F_GOLD)
	label(p, L("Oyuncu", "Player"), x + 44, -22, F_GOLD)
	label(p, L("Tip", "Tip"), x + 160, -22, F_GOLD)
	main.histTips = {}
	for i = 1, HIST_TIPS do
		local y = -40 - (i - 1) * 16
		local line = {}
		line.at = at(text(p, F_SMALL), p, x, y)
		line.name = at(text(p, F_WHITE), p, x + 44, y); line.name:SetWidth(112); line.name:SetWordWrap(false)
		line.money = at(text(p, F_WHITE), p, x + 160, y); line.money:SetWidth(76); line.money:SetWordWrap(false)
		main.histTips[i] = line
	end

	main.histTotal = at(text(p, F_GOLD), p, 0, -344)
	main.histTotal:SetWidth(500)
	local reset = button(p, L("Sıfırla", "Reset"), 90, 22, function()
		if StaticPopupDialogs and StaticPopup_Show then
			StaticPopupDialogs.PORTALFOREVER_RESET = StaticPopupDialogs.PORTALFOREVER_RESET or {
				text = T(L("Portal Forever: tüm kazanç, portal sayıları ve tip geçmişi silinsin mi?",
					"Portal Forever: delete all earnings, portal counts and tip history?")),
				button1 = YES or "Yes", button2 = NO or "No",
				OnAccept = function() Core.resetStats() end,
				timeout = 0, whileDead = true, hideOnEscape = true,
			}
			StaticPopup_Show("PORTALFOREVER_RESET")
		end
	end)
	at(reset, p, PAGE_W - 90, -340)
end

local function refreshHistory()
	local days = Core.history()
	for i = 1, HIST_DAYS do
		local line, d = main.days[i], days[i]
		local values = d and { d.day, d.customers, d.portals, d.water, d.food, Core.moneyIcons(d.gold) } or { "", "", "", "", "", "" }
		for j, fs in ipairs(line) do fs:SetText(tostring(values[j])) end
	end
	local log = Core.tipLog()
	for i = 1, HIST_TIPS do
		local line, t = main.histTips[i], log[i]
		line.at:SetText(t and t.at or "")
		line.name:SetText(t and t.name or "")
		line.money:SetText(t and Core.moneyIcons(t.copper) or "")
	end
	local s = Core.stats()
	main.histTotal:SetText(string.format(L("Toplam: %s   |   %d müşteri, %d portal, %d su, %d yemek",
		"Total: %s   |   %d customers, %d portals, %d water, %d food"),
		Core.moneyIcons(s.gold), s.customers, s.portals, s.water, s.food))
end

-- After a language change: the windows are built once, so the new language shows only after a reload. A popup in the
-- new language offers it; its Yes is the player's click, which ReloadUI needs. Without the popup (or on No) chat says
-- how to do it by hand.
function UI.askReload(lang)
	local tr = lang == "tr"
	if not (StaticPopupDialogs and StaticPopup_Show and ReloadUI) then
		ns.Print(tr and T("Arayüz dili: Türkçe. Uygulamak için /reload yaz.") or "Interface language: English. Type /reload to apply.")
		return
	end
	StaticPopupDialogs.PORTALFOREVER_RELOAD = {
		text = tr and T("Portal Forever: arayüz dili Türkçe olacak. Arayüz şimdi yeniden yüklensin mi?")
			or "Portal Forever: the interface language will be English. Reload the interface now?",
		button1 = tr and T("Yeniden yükle") or "Reload",
		button2 = tr and T("Sonra") or "Later",
		OnAccept = function() ReloadUI() end,
		OnCancel = function()
			ns.Print(tr and T("Dil değişikliği bir sonraki /reload ile uygulanır.") or "The language changes at the next /reload.")
		end,
		timeout = 0, whileDead = true, hideOnEscape = true,
	}
	StaticPopup_Show("PORTALFOREVER_RELOAD")
end

-- After our portal is cast: how long it stays open, counting down under the portal's own icon on the bar. Where that
-- icon is not on screen (the small bar, a hidden bar, no room under the buttons) the countdown brings a small icon of
-- its own. Plain frames, so they show and hide in combat too; they follow the bar's size, layer and place.
local chatWin -- the Portal chat window: { frame, lines, side = "top" / "bottom" while it sits on the bar }
local portalTimers = {} -- one countdown per portal that stands: { under = its button on the bar, or false }
local COUNT_FONT = "Fonts\\FRIZQT__.TTF"
local COUNT_GAP = 5 -- between the bar's buttons and a countdown
local PILL_X, PILL_Y = 10, 4 -- how far the dark pill goes past the numbers
local timersBelow = 0 -- the room the countdowns take under the bar (the Portal window under the buttons moves down by it)
local timersLaid = {} -- where the bar was when they were placed

local function countFont() return math.max(15, math.floor(20 * S.ratio + 0.5)) end
local function countHeight() return countFont() + 2 + 2 * PILL_Y end

-- The bar's button of this city, when it is on screen with room under it for the numbers.
local function portalButton(code)
	if not (bar and bar.rowButtons and not bar.isMini and bar:IsVisible()) then return nil end
	local bottom = tonumber(bar:GetBottom() or nil)
	if bottom and bottom < COUNT_GAP + countHeight() then return nil end
	for _, b in ipairs(bar.rowButtons) do
		if b.slot and b.slot.kind == "portal" and b.slot.code == code and b:IsVisible() then return b end
	end
	return nil
end

-- A countdown's look: big seconds on a soft dark pill, as in Spell Forever (cream numbers with a thick outline), under
-- the portal's icon or right next to a small icon of its own. The frame is as big as what it shows.
local function shapePortalTimer(f, under)
	local h, pill = countHeight(), f.pillW * countFont() / 20
	f.under, f.shownText = under or false, nil
	f.box:SetShown(not under)
	f.text:ClearAllPoints()
	if under then
		f:SetSize(math.max(barBtn() + barGap(), 44), h)
		f.text:SetPoint("CENTER", f, "CENTER", 0, 0)
		f.text:SetJustifyH("CENTER")
		f:SetClampRectInsets(-PILL_X, PILL_X, 0, 0)
	else
		f.box:SetSize(h - 6, h - 6) -- its gold frame goes 3 pixels past it
		f:SetSize(h + pill, h)
		f.text:SetPoint("LEFT", f.box, "RIGHT", 3 + PILL_X, 0)
		f.text:SetJustifyH("LEFT")
		f:SetClampRectInsets(0, 0, 0, 0)
	end
end

-- The countdowns are on the bar's layer: under every window, and in front together with the bar once it is clicked.
function UI.layerPortalTimers(front)
	local strata = bar and bar:IsVisible() and bar:GetFrameStrata() or "LOW"
	for _, f in ipairs(portalTimers) do
		if f:GetFrameStrata() ~= strata then f:SetFrameStrata(strata) end
		if front then f:Raise() end
	end
end

-- Puts each countdown under its portal's icon on the bar, and the ones with an icon of their own
--   next to the small bar, at most as tall as it: on its right, or on its left when the screen ends there;
--   over the whole bar (over the Portal window when that sits on it), or under it when the screen ends there;
--   at the top of the screen when the bar is hidden.
local function layoutPortalTimers()
	local own, below = {}, 0
	for _, f in ipairs(portalTimers) do
		if f:IsShown() then
			local b = portalButton(f.code)
			shapePortalTimer(f, b)
			f:ClearAllPoints()
			if b then
				f:SetPoint("TOP", b, "BOTTOM", 0, -COUNT_GAP - (b.rowsBelow or 0))
				below = COUNT_GAP + countHeight()
			else
				own[#own + 1] = f
			end
		end
	end
	table.sort(own, function(a, b) return (a.closesAt or 0) < (b.closesAt or 0) end)
	local n = #own
	if n > 0 then
		local h, gap = countHeight(), 4
		local w = h + own[1].pillW * countFont() / 20
		local sw, sh = tonumber(UIParent:GetWidth() or nil), tonumber(UIParent:GetHeight() or nil)
		if bar and bar:IsVisible() and bar.isMini then
			local size, left = S.icon + 2 * S.pad, tonumber(bar:GetLeft() or nil)
			local rows = math.max(1, math.floor((size + gap) / (h + gap)))
			local cols = math.ceil(n / rows)
			local near = S.pad - 6 -- the icon is smaller than the bar's frame: this much of the frame is crossed
			local total = cols * (w + gap) - gap
			local onLeft = left and sw and left + size - near + total > sw and left + near - total >= 0
			for i, f in ipairs(own) do
				local col, row = math.floor((i - 1) / rows), (i - 1) % rows
				local inCol = math.min(rows, n - col * rows)
				local x, y = col * (w + gap) - near, ((inCol - 1) / 2 - row) * (h + gap)
				if onLeft then f:SetPoint("RIGHT", bar, "LEFT", -x, y) else f:SetPoint("LEFT", bar, "RIGHT", x, y) end
			end
		elseif bar and bar:IsVisible() then
			local on = chatWin and chatWin.side == "top" and chatWin.frame:IsShown() and chatWin.frame or bar
			local top = tonumber(on:GetTop() or nil)
			local over = not (top and sh) or top + COUNT_GAP + h <= sh
			local bottom = tonumber(bar:GetBottom() or nil)
			local under = not over and (on == bar or not bottom or bottom >= below + COUNT_GAP + h)
			for i, f in ipairs(own) do
				local x = (i - (n + 1) / 2) * (w + gap)
				if over then
					f:SetPoint("BOTTOM", on, "TOP", x, COUNT_GAP)
				elseif under then
					f:SetPoint("TOP", bar, "BOTTOM", x, -COUNT_GAP - below)
				else -- the bar and the Portal window fill the height of the screen: on the window's top edge
					f:SetPoint("TOP", on, "TOP", x, -COUNT_GAP)
					f:Raise()
				end
			end
			if under then below = below + COUNT_GAP + h end
		else
			for i, f in ipairs(own) do f:SetPoint("TOP", UIParent, "TOP", (i - (n + 1) / 2) * (w + gap), -150) end
		end
	end
	UI.layerPortalTimers()
	if below ~= timersBelow then
		timersBelow = below
		if chatWin and chatWin.side then UI.placeChat() end
	end
end

-- The bar was dragged, shown, hidden, made small or given another size since the countdowns were placed.
local function barChanged()
	local on = bar and bar:IsVisible() or false
	local now = { on, on and bar.isMini or false, on and bar:GetLeft() or 0, on and bar:GetBottom() or 0, S,
		UIParent:GetWidth() or 0, UIParent:GetHeight() or 0 }
	local same = true
	for i, v in ipairs(now) do same = same and timersLaid[i] == v end
	timersLaid = now
	return not same
end

local function updatePortalTimer(f)
	local left = (f.closesAt or 0) - GetTime()
	if left <= 0 then
		f:Hide()
		f.code = nil
		layoutPortalTimers()
		return
	end
	if barChanged() or (portalButton(f.code) or false) ~= f.under then layoutPortalTimers() end
	-- the last ten seconds in tenths, red and a little bigger
	local tenths, urgent = math.ceil(left * 10), left < 10
	local line = urgent and string.format("%d.%ds", math.floor(tenths / 10), tenths % 10) or string.format("%ds", math.ceil(left))
	if f.shownText == line then return end
	f.shownText = line
	f.text:SetFont(COUNT_FONT, countFont() + (urgent and 2 or 0), "THICKOUTLINE")
	f.text:SetShadowColor(0, 0, 0, 1)
	f.text:SetShadowOffset(2, -2)
	if urgent then f.text:SetTextColor(1, 0.25, 0.18) else f.text:SetTextColor(1, 0.96, 0.78) end
	f.text:SetText(line)
end

local function newPortalTimer()
	local n = #portalTimers + 1
	local f = CreateFrame("Button", "PortalForeverPortalTimer" .. (n == 1 and "" or n), getCombatHolder())
	f:SetClampedToScreen(true)
	f:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	-- calls customers to this portal
	f:SetScript("OnClick", function(self, mouse) Core.portalAdvertise(mouse == "RightButton" and "yell" or nil, self.code) end)
	f:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, self.under and "ANCHOR_BOTTOM" or "ANCHOR_TOP")
		if not db.portalAdOn then
			tipLine(string.format(L("%s portalı açık", "Portal to %s is open"), self.destName or "?"))
			tipLine(L("Açık portal reklamı kapalı (Reklam sekmesi).", "The open-portal advert is off (Advert tab)."), 0.8, 0.8, 0.8)
			GameTooltip:Show()
			return
		end
		tipLine(string.format(L("%s portalı açık: müşteri çağır", "Portal to %s is open: call customers"), self.destName or "?"))
		tipLine(L("Sol tık: açık portal reklamı reklam kanalına", "Left click: the open-portal advert to the advert channel"), 0.8, 0.8, 0.8)
		tipLine(L("Sağ tık: yell", "Right click: yell it"), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	f:SetScript("OnLeave", hideTip)
	f.box = CreateFrame("Frame", nil, f)
	f.box:SetPoint("LEFT", f, "LEFT", 3, 0)
	iconFrame(f.box)
	f.icon = f.box.icon
	f.text = text(f, F_TIMER, "LEFT")
	-- the widest the numbers get, at the large bar's size
	f.text:SetFont(COUNT_FONT, 22, "THICKOUTLINE")
	f.text:SetText("0.0s")
	f.pillW = math.max(50, math.ceil(tonumber(f.text:GetStringWidth() or nil) or 0)) + 2 * PILL_X
	f.pill = f:CreateTexture(nil, "BACKGROUND")
	f.pill:SetTexture("Interface\\AddOns\\PortalForever\\Media\\Timer_Pill")
	f.pill:SetPoint("TOPLEFT", f.text, "TOPLEFT", -PILL_X, PILL_Y)
	f.pill:SetPoint("BOTTOMRIGHT", f.text, "BOTTOMRIGHT", PILL_X, -PILL_Y)
	f.pill:SetVertexColor(1, 1, 1, 0.8)
	local acc = 0
	f:SetScript("OnUpdate", function(self, elapsed)
		acc = acc + (elapsed or 0)
		if acc < 0.1 then return end
		acc = 0
		updatePortalTimer(self)
	end)
	f:Hide()
	portalTimers[n] = f
	if bar then bar.parts[f] = true end -- a click on it is a click on the bar
	return f
end

function UI.showPortalTimer(code, seconds)
	local d = ns.DEST[code]
	if not d then return end
	-- the same city cast again restarts its line; another city gets a line of its own
	-- (a line whose portal closed is free, also before its next update hid it)
	local nowT, f = GetTime(), nil
	local function running(t) return t:IsShown() and (t.closesAt or 0) > nowT end
	for _, t in ipairs(portalTimers) do
		if running(t) and t.code == code then f = t end
	end
	if not f then
		for _, t in ipairs(portalTimers) do
			if not f and not running(t) then f = t end
		end
	end
	f = f or newPortalTimer()
	f.code, f.destName = code, d.name
	f.icon:SetTexture(d.icon)
	f.closesAt = GetTime() + (tonumber(seconds) or 60)
	f:Show()
	layoutPortalTimers()
	updatePortalTimer(f)
end

-- The Portal chat window: customers' whispers, group chat and our own lines in a window of the addon's own. It is not
-- one of the game's chat windows, so it never lands in the chat dock and making it needs no /reload. Dragged from
-- anywhere on it, sized by its corner, scrolled with the wheel (Shift: to the end); a click on a name whispers them.
-- Core shows it while the service is on (Core.openChatTab).
local CHAT_FONT_MIN, CHAT_FONT_MAX, CHAT_FONT_DEFAULT = 9, 26, 14

-- The Portal window's lines as plain text (colours, links and icons taken out), the last 500, and the box they are
-- copied from: everything selected, so Ctrl+C takes it.
local chatCopy = { lines = {} }
function chatCopy.add(msg)
	if type(msg) ~= "string" or (issecretvalue and issecretvalue(msg)) then return end
	local s = msg:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
	s = s:gsub("|T.-|t", ""):gsub("|A.-|a", ""):gsub("||", "|")
	local list = chatCopy.lines
	list[#list + 1] = s
	if #list > 500 then table.remove(list, 1) end
end

-- Empties the Portal window (and what the copy box holds).
function UI.clearChat()
	if chatWin and chatWin.lines and chatWin.lines.Clear then chatWin.lines:Clear() end
	chatCopy.lines = {}
	if chatCopy.frame and chatCopy.frame:IsShown() then
		chatCopy.frame.textNow = ""
		chatCopy.frame.edit:SetText("")
	end
end

function UI.copyText()
	return table.concat(chatCopy.lines, "\n")
end

function UI.copyChat()
	local f = chatCopy.frame
	if not f then
		f = CreateFrame("Frame", "PortalForeverCopy", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		f:SetSize(560, 340)
		f:SetPoint("CENTER", UIParent, "CENTER", 0, 60)
		f:SetFrameStrata("DIALOG")
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		f:SetMovable(true)
		f:RegisterForDrag("LeftButton")
		f:SetScript("OnDragStart", f.StartMoving)
		f:SetScript("OnDragStop", f.StopMovingOrSizing)
		if f.SetBackdrop then
			f:SetBackdrop(BACKDROP_THIN)
			f:SetBackdropColor(0, 0, 0, 0.95)
			f:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.9)
		end
		label(f, L("Portal sohbeti: hepsi seçili, Ctrl+C ile kopyala", "Portal chat: all selected, copy with Ctrl+C"), 12, -10, F_GOLD)
		local close = CreateFrame("Button", nil, f, "UIPanelCloseButton")
		close:SetPoint("TOPRIGHT", f, "TOPRIGHT", 2, 2)
		local sf = CreateFrame("ScrollFrame", nil, f, "UIPanelScrollFrameTemplate")
		sf:SetPoint("TOPLEFT", f, "TOPLEFT", 12, -32)
		sf:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -32, 12)
		local eb = CreateFrame("EditBox", nil, sf)
		eb:SetMultiLine(true)
		eb:SetAutoFocus(false)
		eb:SetMaxLetters(0)
		eb:SetFontObject(ChatFontNormal or F_WHITE)
		eb:SetWidth(510)
		eb:SetScript("OnEscapePressed", function() f:Hide() end)
		-- read only: typing puts the text back
		eb:SetScript("OnTextChanged", function(self, byUser)
			if byUser then
				self:SetText(f.textNow or "")
				self:HighlightText()
			end
		end)
		sf:SetScrollChild(eb)
		f.edit = eb
		tinsert(UISpecialFrames, "PortalForeverCopy")
		f:Hide()
		chatCopy.frame = f
	end
	f.textNow = UI.copyText()
	f.edit:SetText(f.textNow)
	f:Show()
	f.edit:SetFocus()
	f.edit:HighlightText()
end
function UI.chatWindow()
	if chatWin then return chatWin.lines end
	if not db then return nil end
	local f = CreateFrame("Frame", "PortalForeverChat", getCombatHolder(), BackdropTemplateMixin and "BackdropTemplate" or nil)
	f:SetFrameStrata("LOW")
	f:SetClampedToScreen(true)
	f:SetMovable(true)
	f:SetResizable(true)
	f:EnableMouse(true)
	local size = type(db.ui.chatSize) == "table" and db.ui.chatSize or {}
	f:SetSize(tonumber(size.w) or 430, tonumber(size.h) or 150)
	if f.SetResizeBounds then f:SetResizeBounds(240, 80, 1000, 700) elseif f.SetMinResize then f:SetMinResize(240, 80) end
	-- where it was left, or (with no bar to sit on, see UI.placeChat) above the main chat window
	local chat = DEFAULT_CHAT_FRAME or ChatFrame1
	restorePosition(f, "chat", (chat and chat.GetWidth) and { "BOTTOMLEFT", chat, "TOPLEFT", 0, 44 }
		or { "BOTTOMLEFT", UIParent, "BOTTOMLEFT", 40, 320 })
	if f.SetBackdrop then
		f:SetBackdrop(BACKDROP_THIN)
		f:SetBackdropColor(0, 0, 0, 0.6)
		f:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.8)
	end
	local title = text(f, F_GOLD, "LEFT")
	title:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -6)
	title:SetText("Portal")
	-- the tool line: the text size, smaller and bigger
	local applySize
	local baseSize = CHAT_FONT_DEFAULT -- the game's chat font size, read below
	local function sizeButton(label, step, x, tip)
		local b = button(f, label, 24, 16, function()
			db.ui.chatFont = math.max(CHAT_FONT_MIN, math.min(CHAT_FONT_MAX, (tonumber(db.ui.chatFont) or baseSize) + step))
			applySize()
		end)
		b:SetPoint("TOPRIGHT", f, "TOPRIGHT", x, -3)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			tipLine(tip .. " (" .. tostring(tonumber(db.ui.chatFont) or baseSize) .. ")")
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", hideTip)
		return b
	end
	sizeButton("A+", 1, -6, L("Yazıyı büyüt", "Bigger text"))
	sizeButton("A-", -1, -32, L("Yazıyı küçült", "Smaller text"))
	-- the chat as plain text in a box to copy from (Ctrl+C)
	local copyBtn = button(f, L("Kopyala", "Copy"), 58, 16, function() UI.copyChat() end)
	copyBtn:SetPoint("TOPRIGHT", f, "TOPRIGHT", -60, -3)
	copyBtn:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		tipLine(L("Yazışmaları kopyala", "Copy the chat"))
		tipLine(L("Açılan kutuda hepsi seçili: Ctrl+C ile kopyala.", "Everything is selected in the box: copy it with Ctrl+C."), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	copyBtn:SetScript("OnLeave", hideTip)
	-- a right click on the title line: the same choices as a small menu of our own (the game's drop-down menu is
	-- left alone: an addon using it can mark the game's own menus)
	local menu, catcher
	local function closeMenu()
		if menu then menu:Hide() end
		if catcher then catcher:Hide() end
	end
	local function openMenu()
		if not menu then
			catcher = CreateFrame("Button", nil, UIParent) -- a click anywhere else closes the menu
			catcher:SetAllPoints(UIParent)
			catcher:SetFrameStrata("DIALOG")
			catcher:RegisterForClicks("AnyUp")
			catcher:SetScript("OnClick", closeMenu)
			menu = CreateFrame("Frame", nil, catcher, BackdropTemplateMixin and "BackdropTemplate" or nil)
			menu:SetFrameStrata("DIALOG")
			menu:EnableMouse(true)
			if menu.SetBackdrop then
				menu:SetBackdrop(BACKDROP_THIN)
				menu:SetBackdropColor(0, 0, 0, 0.92)
				menu:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.9)
			end
			local items = {
				{ L("Yazışmaları kopyala", "Copy the chat"), function() UI.copyChat() end },
				{ L("Geçmiş sohbeti temizle", "Clear the chat"), function() UI.clearChat() end },
				{ L("Portal sohbetini kapat", "Switch the Portal chat off"), function()
					Core.setChatTab(false)
					ns.Print(L("Portal sohbeti KAPALI: sohbetler yine genel pencerede. Geri açmak için /pf chat ya da Ayarlar > Portal sohbeti.",
						"Portal chat OFF: the chat is back in the main window. /pf chat or Settings > Portal chat brings it back."))
					Core.changed()
				end },
			}
			for i, item in ipairs(items) do
				local b = button(menu, item[1], 200, 20, function()
					if not item[3] then closeMenu() end -- the text size stays open for more clicks
					item[2]()
				end)
				b:SetPoint("TOPLEFT", menu, "TOPLEFT", 6, -6 - (i - 1) * 22)
			end
			menu:SetSize(212, 12 + #items * 22 - 2)
		end
		local scale = UIParent:GetEffectiveScale() or 1
		local cx, cy = GetCursorPosition()
		menu:ClearAllPoints()
		menu:SetPoint("BOTTOMLEFT", UIParent, "BOTTOMLEFT", (tonumber(cx) or 0) / scale, (tonumber(cy) or 0) / scale)
		catcher:Show()
		menu:Show()
	end
	f:SetScript("OnMouseUp", function(_, mouse)
		if mouse == "RightButton" then openMenu() end
	end)

	local lines = CreateFrame("ScrollingMessageFrame", nil, f)
	lines:SetPoint("TOPLEFT", f, "TOPLEFT", 8, -22)
	lines:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -8, 8)
	lines:SetFontObject(ChatFontNormal or F_WHITE)
	-- the chat font at the size picked with the A- / A+ buttons (the game's chat font until one is picked)
	local fontFile, fontSize, fontFlags = lines:GetFont()
	if tonumber(fontSize) then baseSize = math.floor(fontSize + 0.5) end
	applySize = function()
		local size = tonumber(db.ui.chatFont)
		if size and fontFile then lines:SetFont(fontFile, size, fontFlags) end
	end
	applySize()
	lines:SetJustifyH("LEFT")
	lines:SetFading(false)
	lines:SetMaxLines(500)
	-- every line also kept as plain text, for the copy box (UI.copyChat)
	local add = lines.AddMessage
	lines.AddMessage = function(self, msg, ...)
		chatCopy.add(msg)
		return add(self, msg, ...)
	end
	lines:SetHyperlinksEnabled(true)
	lines:EnableMouse(true)
	lines:EnableMouseWheel(true)
	lines:SetScript("OnMouseWheel", function(self, delta)
		local all = IsShiftKeyDown and IsShiftKeyDown()
		if delta > 0 then
			if all then self:ScrollToTop() else self:ScrollUp() end
		elseif all then
			self:ScrollToBottom()
		else
			self:ScrollDown()
		end
	end)
	-- a name: left click whispers them, right click opens the game's menu, as in the chat
	lines:SetScript("OnHyperlinkClick", function(_, link, linkText, mouse)
		if SetItemRef then pcall(SetItemRef, link, linkText, mouse, DEFAULT_CHAT_FRAME or ChatFrame1) end
	end)

	local function saveSize()
		local w, h = f:GetWidth(), f:GetHeight()
		if tonumber(w) and tonumber(h) then db.ui.chatSize = { w = math.floor(w + 0.5), h = math.floor(h + 0.5) } end
	end
	-- Moved by hand rather than with StartMoving, so the bar can pull the window in while it is still being dragged:
	-- near the bar it jumps to its place above or under it, and comes off again when the mouse goes on.
	local drag
	local function dragTo()
		if not drag then return end
		local x, y = GetCursorPosition()
		if not (tonumber(x) and tonumber(y)) then return end
		local left, top = drag.left + x / drag.scale - drag.x, drag.top + y / drag.scale - drag.y
		local side = UI.chatSnapSide(left, top, drag.w, drag.h)
		if side then
			if side ~= drag.side then UI.dockChat(side) end
		else
			-- never off the screen
			local sw, sh = tonumber(UIParent:GetWidth() or nil), tonumber(UIParent:GetHeight() or nil)
			if sw then left = math.max(0, math.min(sw - drag.w, left)) end
			if sh then top = math.max(drag.h, math.min(sh, top)) end
			if drag.side then UI.undockChat() end
			f:SetSize(drag.w, drag.h)
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		drag.side = side
	end
	local function stopDrag()
		if not drag then return end
		local side = drag.side
		drag = nil
		f:SetScript("OnUpdate", nil)
		db.ui.chatSnap = side or false
		if not side then savePosition(f, "chat") end
		saveSize()
		if side then UI.placeChat() end -- a countdown that began or ended during the drag may have used the old side
	end
	local function startDrag()
		local scale = tonumber(f:GetEffectiveScale() or nil)
		local cx, cy = GetCursorPosition()
		local left, top, w, h = f:GetLeft(), f:GetTop(), f:GetWidth(), f:GetHeight()
		if not (scale and scale > 0 and tonumber(cx) and tonumber(cy) and tonumber(left) and tonumber(top)
			and tonumber(w) and tonumber(h)) then return end
		drag = { scale = scale, x = cx / scale, y = cy / scale, left = left, top = top, w = w, h = h, side = chatWin.side }
		f:SetScript("OnUpdate", function()
			if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return stopDrag() end -- let go outside the game window
			dragTo()
		end)
	end
	for _, part in ipairs({ f, lines }) do
		part:RegisterForDrag("LeftButton")
		part:SetScript("OnDragStart", startDrag)
		part:SetScript("OnDragStop", stopDrag)
	end

	local grip = CreateFrame("Button", nil, f)
	grip:SetSize(16, 16)
	grip:SetPoint("BOTTOMRIGHT", f, "BOTTOMRIGHT", -2, 2)
	grip:SetFrameLevel((lines:GetFrameLevel() or 1) + 2)
	grip:SetNormalTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Up")
	grip:SetHighlightTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Highlight")
	grip:SetPushedTexture("Interface\\ChatFrame\\UI-ChatIM-SizeGrabber-Down")
	-- above the bar the window's bottom is held by the bar, so its top edge sets the height instead of the corner
	local edge = CreateFrame("Button", nil, f)
	edge:SetPoint("TOPLEFT", f, "TOPLEFT", 4, 4)
	edge:SetPoint("BOTTOMRIGHT", f, "TOPRIGHT", -4, -3)
	edge:SetFrameLevel((lines:GetFrameLevel() or 1) + 2)
	edge:SetHighlightTexture(WHITE8)
	local glow = edge:GetHighlightTexture()
	if glow then glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.6) end
	edge:Hide()
	-- Sized by hand: while the button is held, the corner (or the top edge) follows the mouse and the other side stays
	-- where it is. (The game's own StartSizing made the window grow by itself on a click here.) On the bar only the
	-- height changes: the width is the bar's.
	local sizing
	local function stopSizing()
		if not sizing then return end
		local b = sizing.by
		sizing = nil
		b:SetScript("OnUpdate", nil)
		if not chatWin.side then savePosition(f, "chat") end
		saveSize()
	end
	local function startSizing(b, mouse)
		if mouse and mouse ~= "LeftButton" then return end
		local scale = f:GetEffectiveScale()
		local cx, cy = GetCursorPosition()
		local left, top = f:GetLeft(), f:GetTop()
		if not (tonumber(scale) and scale > 0 and tonumber(cx) and tonumber(cy) and tonumber(left) and tonumber(top)) then return end
		if not chatWin.side then
			f:ClearAllPoints()
			f:SetPoint("TOPLEFT", UIParent, "BOTTOMLEFT", left, top)
		end
		sizing = { by = b, x = cx / scale, y = cy / scale, w = f:GetWidth(), h = f:GetHeight() }
		b:SetScript("OnUpdate", function()
			if not sizing then return end
			if IsMouseButtonDown and not IsMouseButtonDown("LeftButton") then return stopSizing() end -- let go outside the game window
			local x, y = GetCursorPosition()
			if not (tonumber(x) and tonumber(y)) then return end
			local dx, dy = x / scale - sizing.x, y / scale - sizing.y
			local w = chatWin.side and sizing.w or (sizing.w + dx)
			local h = sizing.h + (b == edge and dy or -dy)
			f:SetSize(math.max(240, math.min(1000, w)), math.max(80, math.min(700, h)))
		end)
	end
	for _, b in ipairs({ grip, edge }) do
		b:SetScript("OnMouseDown", startSizing)
		b:SetScript("OnMouseUp", stopSizing)
	end
	f:SetScript("OnHide", function()
		closeMenu()
		stopDrag()
		stopSizing()
	end)

	f:Hide()
	chatWin = { frame = f, lines = lines, grip = grip, edge = edge }
	UI.placeChat()
	return lines
end

-- The magnet. On the bar, the Portal window is as wide as the bar's panel and sits right above it ("top") or right
-- under the buttons ("bottom"); it moves and resizes with the bar. db.ui.chatSnap keeps the side, false = free.
-- The window hangs on the bar, never the other way round: the bar holds secure buttons, and a frame they hang on
-- could not be moved in combat.
local CHAT_GAP, CHAT_PULL = 6, 24 -- pixels between the two, and how near the window must come to be pulled in

-- The side a window at this place would be pulled to, or nil: it overlaps the bar or is at most CHAT_PULL away, and
-- at least half of the narrower one is over the other.
function UI.chatSnapSide(left, top, w, h)
	if not (bar and bar:IsVisible()) then return nil end
	local bl, bt, bb = tonumber(bar:GetLeft() or nil), tonumber(bar:GetTop() or nil), tonumber(bar:GetBottom() or nil)
	if not (bl and bt and bb) then return nil end
	local bw = bar.isMini and (S.icon + 2 * S.pad) or S.w
	if not bar.isMini then bl = bl + (bar.panelX or 0) end
	local over = math.min(left + w, bl + bw) - math.max(left, bl)
	if over < math.min(w, bw) / 2 then return nil end
	if top - h > bt + CHAT_GAP + CHAT_PULL or top < bb - timersBelow - CHAT_GAP - CHAT_PULL then return nil end
	return (top - h / 2 >= (bt + bb) / 2) and "top" or "bottom"
end

-- Puts the window on the bar. With no room on that side (the bar is at the edge of the screen) the other side is used.
function UI.dockChat(side)
	if not (chatWin and bar) then return end
	local f = chatWin.frame
	local h = tonumber(f:GetHeight() or nil) or 150
	local bt, bb, sh = tonumber(bar:GetTop() or nil), tonumber(bar:GetBottom() or nil), tonumber(UIParent:GetHeight() or nil)
	if bt and bb and sh then
		local above, below = bt + CHAT_GAP + h <= sh, bb - timersBelow - CHAT_GAP - h >= 0
		if side == "top" and not above and below then side = "bottom"
		elseif side == "bottom" and not below and above then side = "top" end
	end
	local x = bar.isMini and 0 or (bar.panelX or 0)
	f:ClearAllPoints()
	f:SetSize(S.w, h)
	if side == "top" then
		f:SetPoint("BOTTOMLEFT", bar, "TOPLEFT", x, CHAT_GAP)
	else
		f:SetPoint("TOPLEFT", bar, "BOTTOMLEFT", x, -CHAT_GAP - timersBelow) -- under an open portal's countdown
	end
	chatWin.side = side
	chatWin.grip:SetShown(side ~= "top")
	chatWin.edge:SetShown(side == "top")
	bar.parts[f] = true -- a click on it is a click on the bar
	UI.layerChat()
	layoutPortalTimers()
end

function UI.undockChat()
	if not chatWin then return end
	chatWin.side = nil
	chatWin.grip:Show()
	chatWin.edge:Hide()
	if bar then bar.parts[chatWin.frame] = nil end -- its layer stays until the next click, not to drop mid-drag
	layoutPortalTimers()
end

-- On the bar the Portal window is on the bar's layer: under every window, and in front together with the bar once
-- either of them is clicked (before, the bar came in front and the window over it stayed behind the bags). Off the
-- bar it stays under every window.
function UI.layerChat(front)
	if not chatWin then return end
	local f = chatWin.frame
	local strata = chatWin.side and bar and bar:IsVisible() and bar:GetFrameStrata() or "LOW"
	if f:GetFrameStrata() ~= strata then f:SetFrameStrata(strata) end
	if front and chatWin.side then f:Raise() end
end

-- On the bar again after the bar moved, changed its size or shape, or the window was just made. Until it is moved for
-- the first time the window opens on top of the bar; one placed by hand before this existed stays where it was.
function UI.placeChat()
	if not bar then return end
	if chatWin and db.ui.chatSnap == nil then db.ui.chatSnap = type(db.ui.chat) ~= "table" and "top" end
	if chatWin and db.ui.chatSnap then UI.dockChat(db.ui.chatSnap) else layoutPortalTimers() end
end

-- A chat tab made by an addon leaves the chat box marked as touched by an addon until the next reload.
function UI.askChatReload()
	if not (StaticPopupDialogs and StaticPopup_Show and ReloadUI) then
		ns.Print(L("Portal sekmesi hazır. Sohbet kutusu sorunsuz çalışsın diye bir kez /reload yaz.",
			"The Portal tab is ready. Type /reload once so the chat box keeps working cleanly."))
		return
	end
	StaticPopupDialogs.PORTALFOREVER_CHATRELOAD = {
		text = T(L("Portal Forever: müşteri sohbetleri için \"Portal\" sekmesi açıldı.\nSohbet kutusu sorunsuz çalışsın diye arayüz bir kez yeniden yüklensin mi?",
			"Portal Forever: the \"Portal\" tab for customer chat is ready.\nReload the interface once so the chat box keeps working cleanly?")),
		button1 = T(L("Yeniden yükle", "Reload")),
		button2 = T(L("Sonra", "Later")),
		OnAccept = function() ReloadUI() end,
		timeout = 0, whileDead = true, hideOnEscape = true,
	}
	StaticPopup_Show("PORTALFOREVER_CHATRELOAD")
end

-- The message frame of the Portal window, if it was made.
function UI.chatLines() return chatWin and chatWin.lines or nil end

function UI.showChatWindow(on)
	if not chatWin then return end
	chatWin.frame:SetShown(on and true or false)
	layoutPortalTimers()
end

-- A customer left without a tip: a popup asks whether to blacklist them. More of them wait their turn, one popup
-- at a time.
local blackAsks = {}
local blackShown -- the one on screen
local function nextBlackAsk()
	if not (StaticPopupDialogs and StaticPopup_Show) then return end
	local item = table.remove(blackAsks, 1)
	blackShown = item
	if not item then return end
	StaticPopupDialogs.PORTALFOREVER_BLACKLIST = {
		text = T(L("Portal Forever: %s tip vermeden gitti.\nKara listeye alınsın mı?",
			"Portal Forever: %s left without a tip.\nPut them on the blacklist?")),
		button1 = T(L("Kara listeye al", "Blacklist")),
		button2 = T(L("Alma", "No")),
		OnAccept = function(_, data) if data then Core.addBlacklist(data.key, data.name) end end,
		OnHide = function() if C_Timer then C_Timer.After(0.2, nextBlackAsk) end end,
		timeout = 0, whileDead = true, hideOnEscape = true,
	}
	StaticPopup_Show("PORTALFOREVER_BLACKLIST", item.name, nil, item)
end

-- They paid after all: no question about them (match: key -> is it them).
function UI.dropBlackAsk(match)
	for i = #blackAsks, 1, -1 do
		if match(blackAsks[i].key) then table.remove(blackAsks, i) end
	end
	if blackShown and match(blackShown.key) then
		blackShown = nil
		if StaticPopup_Hide then StaticPopup_Hide("PORTALFOREVER_BLACKLIST") end -- the next one follows from OnHide
	end
end

function UI.askBlacklist(key, name)
	for _, item in ipairs(blackAsks) do
		if item.key == key then return end
	end
	blackAsks[#blackAsks + 1] = { key = key, name = name or key }
	local shown = StaticPopup_Visible and StaticPopup_Visible("PORTALFOREVER_BLACKLIST")
	if not shown then nextBlackAsk() end
end

-- "X declined the invite. Invite them again?" A small box next to the bar, for 20 seconds (Core.askedAgain says for
-- whom and how long). No popup of the game's and no keyboard focus: nothing the player is doing is interrupted.
local again = { w = 300, h = 66 } -- and .box once it was needed
function UI.placeAgain()
	local f = again.box
	local w, h, gap = again.w, again.h, 8
	f:ClearAllPoints()
	if not (bar and bar:IsVisible()) then
		f:SetPoint("TOP", UIParent, "TOP", 0, -200) -- under the place of the countdowns with the bar hidden
		return
	end
	-- the bar with what hangs on it: the countdowns and the Portal window
	local l, r, t, b = bar:GetLeft(), bar:GetRight(), bar:GetTop(), bar:GetBottom()
	local sw, sh = tonumber(UIParent:GetWidth() or nil), tonumber(UIParent:GetHeight() or nil)
	if not (l and r and t and b and sw and sh) then
		f:SetPoint("BOTTOM", bar, "TOP", 0, gap)
		return
	end
	local top, low, left, right = t, b, l, r
	local function with(o)
		if not o:IsShown() then return end
		local ol, oR, ot, ob = o:GetLeft(), o:GetRight(), o:GetTop(), o:GetBottom()
		if ol and oR and ot and ob then
			top, low, left, right = math.max(top, ot), math.min(low, ob), math.min(left, ol), math.max(right, oR)
		end
	end
	for _, o in ipairs(portalTimers) do with(o) end
	if chatWin and chatWin.side then with(chatWin.frame) end
	if top + gap + h <= sh then
		f:SetPoint("BOTTOM", bar, "TOP", 0, top - t + gap)
	elseif low - gap - h >= 0 then
		f:SetPoint("TOP", bar, "BOTTOM", 0, low - b - gap)
	elseif right + gap + w <= sw then
		f:SetPoint("LEFT", bar, "RIGHT", right - r + gap, 0)
	elseif left - gap - w >= 0 then
		f:SetPoint("RIGHT", bar, "LEFT", left - l - gap, 0)
	else
		f:SetPoint("TOP", UIParent, "TOP", 0, -200)
	end
end

-- From UI.refresh and UI.tick: the box is there as long as the question stands.
function UI.refreshAgain()
	local e, left = Core.askedAgain()
	if not e then
		if again.box then again.box:Hide() end
		return
	end
	if not again.box then
		local f = CreateFrame("Frame", "PortalForeverAgain", UIParent, BackdropTemplateMixin and "BackdropTemplate" or nil)
		again.box = f
		f:SetSize(again.w, again.h)
		f:SetFrameStrata("MEDIUM")
		f:SetClampedToScreen(true)
		f:EnableMouse(true)
		if f.SetBackdrop then
			f:SetBackdrop(BACKDROP_THIN)
			f:SetBackdropColor(0, 0, 0, 0.9)
			f:SetBackdropBorderColor(GOLD[1], GOLD[2], GOLD[3], 0.9)
		end
		f.text = text(f, F_WHITE, "CENTER")
		f.text:SetPoint("TOP", f, "TOP", 0, -10)
		f.text:SetWidth(284)
		if f.text.SetMaxLines then f.text:SetMaxLines(1) end
		f.yes = button(f, L("Davet et", "Invite"), 110, 22, function() Core.answerAgain(true) end)
		f.yes:SetPoint("BOTTOMRIGHT", f, "BOTTOM", -4, 10)
		f.no = button(f, L("Hayır", "No"), 110, 22, function() Core.answerAgain(false) end)
		f.no:SetPoint("BOTTOMLEFT", f, "BOTTOM", 4, 10)
		if bar then bar.parts[f] = true end -- a click on it is a click on the bar
	end
	again.box.text:SetText(string.format(L("%s daveti reddetti. Yeniden davet edelim mi?", "%s declined the invite. Invite again?"), e.short))
	again.box.no:SetText(string.format(L("Hayır (%d)", "No (%d)"), math.max(1, math.ceil(left))))
	UI.placeAgain()
	again.box:Show()
end
UI.showAgain = UI.refreshAgain

-- ---------------------------------------------------------------------------------------------
-- Settings and Messages pages

local function buildSettingsPage(p)
	label(p, L("Otomatik işler", "Automation"), 0, -2, F_HEAD)
	-- the invite: one choice of four (Ask.MODES)
	local modes = {}
	for i, item in ipairs({
		{ "now", L("Anında davet et (tuş istemez)", "Invite at once (no key needed)"),
			L("İstek görünür görünmez davet gider: hızlı olan müşteriyi alır. Başka şehirde olduğunu yazan, daveti reddeden ya da \"dur\" diyen davet edilmez.",
				"The invite goes out as soon as a request is seen, the quick mage gets the customer. Not to who says they are in another city, declined or said \"stop\".") },
		{ "ask", L("Önce fısıltıyla sor: burada mısın?", "Ask first in a whisper: are you here?"),
			L("Yerini yazmayana davetten önce bir kez \"Ben Orgrimmar'dayım, sen de burada mısın?\" diye fısıldanır. Evet diyen kendiliğinden davet edilir. 15 saniyede cevap gelmezse davet tek tuşunda çıkar. Beklerken müşteriyi başka bir mage alabilir. Başka şehirden gruba giren orada 30 saniye kalınca çıkarılır, 2 dakika değil.",
				"Who does not say where they are is whispered once before the invite: \"I'm in Orgrimmar, are you here too?\" A yes is invited by itself. Without an answer in 15 seconds the invite is on your one key. Another mage may take the customer while you wait. Who joins from another city goes after 30 seconds there, not 2 minutes.") },
		{ "who", L("Önce /who ile şehrine bak (tuş ister)", "Look them up with /who first (needs your key)"),
			L("Yerini yazmayan her müşteri için tek tuşuna bir kez basman gerekir: oyun /who aramasına yalnız tuşla, 5 saniyede bir izin verir. Aynı şehirdeyse davet kendiliğinden gider, başka yerdeyse gitmez. Bulunamazsa davet tek tuşunda çıkar. Başka şehirden gruba giren orada 30 saniye kalınca çıkarılır, 2 dakika değil.",
				"Needs one press of your key for each customer who does not say where they are: the game allows a /who search only from a key press, 5 s apart. In your city: invited by itself. Somewhere else: not. Not found: the invite is on your one key. Who joins from another city goes after 30 seconds there, not 2 minutes.") },
		{ "key", L("Her daveti tuşumla ben gönderirim", "I send every invite with my key"),
			L("Hiçbir istek kendiliğinden davet edilmez, sıradaki davet tek tuşunda çıkar. \"inv\" fısıldayan yine kendiliğinden davet edilir.",
				"No request is invited by itself, the next invite is on your one key. Who whispers you \"inv\" is still invited by itself.") },
	}) do
		local c = CreateFrame("CheckButton", nil, p, "UIRadioButtonTemplate")
		c:SetSize(16, 16)
		at(c, p, 4, -20 - (i - 1) * 15)
		c:SetHitRectInsets(0, -280, 0, 0) -- the words are part of it
		local t = text(c, F_WHITE)
		t:SetPoint("LEFT", c, "RIGHT", 6, 0)
		t:SetText(item[2])
		c.mode = item[1]
		c.load = function() c:SetChecked(ns.Ask.mode() == item[1]) end
		c:SetScript("OnClick", function()
			ns.Ask.setMode(item[1])
			Core.log(L("Davet seçimi: ", "Invite choice: ") .. item[1])
			for _, m in ipairs(modes) do m.load() end
			Core.changed()
		end)
		c:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			GameTooltip:AddLine(T(item[3]), 0.8, 0.8, 0.8, true)
			GameTooltip:Show()
		end)
		c:SetScript("OnLeave", hideTip)
		modes[i] = c
		checks[#checks + 1] = c -- refreshed with the check boxes
	end
	local left = {
		{ "autoWhisper", L("Otomatik fısıltı gönder", "Send auto whispers") },
		{ "citiesOnly", L("Genel kanalları sadece ana şehirde dinle", "Listen to public channels only in capitals") },
		{ "autoRaid", L("Grup dolunca raide çevir", "Convert to raid when the group is full") },
		{ "askDeclined", L("İlk rette bana sor: yeniden davet?", "Ask me on the first decline: invite again?") },
	}
	local hints = {
		askDeclined = L("Davetini reddeden için bir kez sorulur. Kapalıyken, \"Hayır\"da ya da cevap vermezsen aşağıdaki süre kadar davet gitmez.",
			"Asked once about who declines your invite. When off, on \"No\" or without an answer, they are not invited for the time below."),
	}
	for i, item in ipairs(left) do
		local c = check(p, item[2], 0, -78 - (i - 1) * 20, item[1])
		if hints[item[1]] then
			c:SetScript("OnEnter", function(self)
				GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
				GameTooltip:AddLine(T(hints[item[1]]), 0.8, 0.8, 0.8, true)
				GameTooltip:Show()
			end)
			c:SetScript("OnLeave", hideTip)
		end
	end
	numberSetting(p, L("Reddedeni yeniden davet: bekle (dk)", "Wait after a decline (min)"), "declineWait", 4, -160, 1, 60, 250)
	numberSetting(p, L("Gruptan çıkarma süresi (sn)", "Kick delay (s)"), "kickDelay", 4, -181, 5, 600, 250)

	label(p, L("Ne satıyorsun", "What you sell"), 0, -203, F_HEAD)
	check(p, L("Portal", "Portals"), 0, -220, "sellPortals")
	check(p, L("Su", "Water"), 100, -220, "sellWater")
	check(p, L("Yemek", "Food"), 180, -220, "sellFood")
	check(p, L("Kutu açma", "Lockboxes"), 250, -220, "sellLockbox")
	numberSetting(p, L("Açabildiğin kutu seviyesi", "Lockbox level you can open"), "lockboxSkill", 4, -246, 1, 300, 250)
	-- Arcane Intellect for customers who use mana, and the mana it leaves us
	local int = check(p, "Arcane Intellect", 355, -220, "buffInt")
	int:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(T(L("Mana kullanan müşteriye tek tuşla Arcane Intellect basılır: portal, su, trade ve davet bittikten sonra, servisi bekletmeden. Manan aşağıdaki yüzdenin altındaysa basılmaz.",
			"Your one key casts Arcane Intellect on a customer who uses mana: after the portal, water, trade and invite, so the service never waits for it. Not while your mana is below the percent below.")), 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
	end)
	int:SetScript("OnLeave", hideTip)
	numberSetting(p, L("Buff için en az mana (%)", "Min mana for the buff (%)"), "buffIntMana", 355, -246, 0, 100, 150)

	label(p, L("Görünüm", "Look"), 0, -276, F_HEAD)
	check(p, L("Tek tuş çubuğunu göster", "Show the one-key bar"), 0, -294, nil,
		function() return not db.ui.barHidden end, function(v) db.ui.barHidden = not v end)
	-- the font letters matter only for the Turkish texts: greyed out in English
	local letters = check(p, L("Türkçe harfler (ş ğ ı)", "Turkish letters (ş ğ ı)"), 0, -318, nil,
		function() return db.realLetters end, function(v) db.realLetters = v end)
	letters:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		tipLine(L("Oyun fontunda kutucuk görünüyorsa kapalı bırakın. /reload gerekir.",
			"Leave off if the game font shows boxes. Needs /reload."), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	letters:SetScript("OnLeave", hideTip)
	check(p, L("Savaşta çubuğu ve pencereleri gizle", "Hide the bar and windows in combat"), 0, -342, "hideInCombat")
	-- the minimap icon, under the language button (Shift+left click on the icon hides it too)
	check(p, L("Minimap simgesi", "Minimap icon"), 206, -318, nil,
		function() return not db.ui.minimapHidden end, function(v) UI.setMinimapShown(v) end)
	if not ns.isTr() then
		letters:Disable()
		letters:SetAlpha(0.5)
	end
	-- interface language, right of the bar check box (the right column starts at 340): the saved choice in its own
	-- language; the windows are built once, so it applies after /reload
	local lang = button(p, "", 124, 22, function(self)
		db.lang = db.lang == "tr" and "en" or "tr"
		self.load()
		UI.askReload(db.lang)
	end)
	at(lang, p, 206, -293)
	lang.load = function() lang:SetText(db.lang == "tr" and "Dil: Türkçe" or "Language: English") end
	lang:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		tipLine(L("Arayüz dili (Türkçe / English)", "Interface language (English / Türkçe)"))
		tipLine(L("Tıkla: değiştir, arayüz yeniden yüklenir.", "Click: switch, then the interface reloads."), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	lang:SetScript("OnLeave", hideTip)
	checks[#checks + 1] = lang -- refreshed with the check boxes

	local x = 340
	label(p, L("Dinlenen kanallar", "Channels to listen"), x, -2, F_HEAD)
	-- each chat on its own in the Channels panel (listen / advert); whispers here
	local chanBtn = button(p, L("Kanallar...", "Channels..."), 150, 22, function(self) UI.toggleChannels(self) end)
	at(chanBtn, p, x + 4, -24)
	check(p, L("Fısıltı (her yerde)", "Whisper (anywhere)"), x + 190, -22, "listenWhisper")
	at(button(p, L("Kendi kelimelerim...", "My own words..."), 150, 22, function() UI.wordsToggle() end), p, x + 4, -49)
	label(p, L("başka dil, kısaltma", "other languages"), x + 164, -54, F_SMALL)

	label(p, L("Yok sayılanlar ve kara liste", "Ignored and blacklist"), x, -76, F_HEAD)
	check(p, L("Tip vermeden gideni sor: kara listeye alayım mı?", "Ask about who leaves without a tip"), x, -94, "blacklistAsk")
	check(p, L("Tip vermeden gidene fısılda", "Whisper to who leaves without a tip"), x, -116, "noTipWhisper")
	main.ignored = at(text(p, F_SMALL), p, x, -147)
	main.ignored:SetWidth(PAGE_W - x)
	main.ignored:SetJustifyV("TOP")
	if main.ignored.SetMaxLines then main.ignored:SetMaxLines(2) end
	label(p, L("/pf ignore, unignore, black, unblack <isim>", "/pf ignore, unignore, black, unblack <name>"), x, -175, F_SMALL)

	check(p, L("Yeni istek ve şehir ekranın ortasında yazsın", "Show new requests and cities mid-screen"), x, -296, "screenAlert")

	label(p, L("Sohbet", "Chat"), x, -200, F_HEAD)
	-- the Portal window: customers' whispers, group chat and our lines in a window of their own
	local tab = check(p, L("Portal sohbeti", "Portal chat"), x, -218, nil, function() return db.chatTab end,
		function(v)
			Core.setChatTab(v)
			local note = Core.chatTabNote()
			if note then ns.Print(note) end
		end)
	tab:HookScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		tipLine(L("Müşteri fısıltıları, grup sohbeti ve Portal Forever satırları General'den ayrı, \"Portal\" sohbetinde.",
			"Customers' whispers, group chat and Portal Forever's lines out of General, in the \"Portal\" chat."), 1, 1, 1)
		tipLine(L("Ayrı pencere: servis açıkken görünür, servis kapanınca kapanır. Sürükleyerek taşı, köşesinden boyutla, tekerlekle kaydır.",
			"A window of its own: shown while the service is on, closed with it. Drag it to move, size it by its corner, scroll with the wheel."), 0.8, 0.8, 0.8)
		local note = Core.chatTabNote()
		if note then tipLine(note, 1, 0.5, 0.25) end
		GameTooltip:Show()
	end)
	tab:HookScript("OnLeave", hideTip)
	check(p, L("General'de de kalsın", "Also keep in General"), x + 150, -218, "chatKeep")
	check(p, L("Yeni istekte ve tipte ses çal", "Play a sound on new requests and tips"), x, -244, "sound")
	check(p, L("Sessiz fısıltı sekmesini kapat, sn:", "Close quiet whisper tabs after s:"), x, -270, "closeWhispers")
	edit(p, 40, x + 250, -270, function() return db.closeWhisperDelay end, function(v)
		local n = tonumber(v)
		if n then db.closeWhisperDelay = math.max(10, math.min(600, math.floor(n))) end
	end, true)

	-- the mark over our head: [x] Kendimi işaretle  [star][circle]...[skull]  (the right column is 316 wide)
	check(p, L("Kendimi işaretle", "Mark myself"), x, -322, "selfMark", nil, function(v)
		db.selfMark = v
		Core.changed()
	end)
	local mages = check(p, L("Başka mage'in grubuna girme", "Stay out of other mages' groups"), x, -344, "refuseMages")
	mages:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_TOP")
		GameTooltip:AddLine(T(L("Servis açıkken başka bir mage'in grup daveti reddedilir. Arkadaşın, loncan, müşterin ve az önce yazdığın oyuncu hariç. Lideri başka bir mage olan gruba ya da raide girersen hemen çıkarsın.",
			"While the service is on, a group invite from another mage is declined. Not from friends, your guild, a customer or who you just wrote to. A group or raid led by another mage is left at once.")), 1, 1, 1, true)
		GameTooltip:Show()
	end)
	mages:SetScript("OnLeave", hideTip)
	local marks = {}
	for i = 1, 8 do
		local b = CreateFrame("Button", nil, p)
		b:SetSize(18, 18)
		at(b, p, x + 140 + (i - 1) * 21, -325)
		local glow = b:CreateTexture(nil, "BACKGROUND")
		glow:SetTexture(WHITE8)
		glow:SetPoint("TOPLEFT", -2, 2)
		glow:SetPoint("BOTTOMRIGHT", 2, -2)
		glow:SetVertexColor(GOLD[1], GOLD[2], GOLD[3], 0.55)
		b.glow = glow
		local icon = b:CreateTexture(nil, "ARTWORK")
		icon:SetAllPoints()
		icon:SetTexture(ns.MARK_TEXTURE .. i)
		b.icon = icon
		b:SetScript("OnClick", function()
			db.selfMarkIcon = i
			for _, m in ipairs(marks) do m.load() end
			Core.changed()
		end)
		b:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_TOP")
			GameTooltip:SetText(ns.T(ns.markName(i)))
			GameTooltip:AddLine(ns.T(L("Servis açıkken grupta bu işaret senin başında durur; müşteriler seni kalabalıkta bulur.",
				"While the service is on, this mark stays over your head in the group; customers find you in a crowd.")), 1, 1, 1, true)
			GameTooltip:Show()
		end)
		b:SetScript("OnLeave", hideTip)
		b.load = function()
			local on = (tonumber(db.selfMarkIcon) or 1) == i
			b.glow:SetShown(on)
			b.icon:SetAlpha(on and 1 or 0.4)
		end
		marks[i] = b
		checks[#checks + 1] = b -- refreshed with the check boxes
	end

	local note = at(text(p, F_SMALL), p, 0, -366)
	note:SetWidth(PAGE_W)
	note:SetText(L("Portal ve büyüler oyun kuralı gereği senin tıklamanla (ya da tuşunla) yapılır; fısıltı, trade ve tip otomatiktir, davet yukarıdaki ayara bağlıdır.",
		"By game rule, portals and spells need your click (or key); whispers, the trade and tips are automatic, invites as set above."))
end

-- ---------------------------------------------------------------------------------------------
-- Bar page: size, position lock, how the buttons under the panel line up. Changes apply at once.

local function buildBarPage(p)
	local controls = {}
	local function reload() for _, c in ipairs(controls) do c.load() end end
	local function keep(c) controls[#controls + 1] = c return c end

	label(p, L("Tek tuş çubuğunun görünüşü. Değişiklikler hemen uygulanır (savaşta çubuk değiştirilemez).",
		"How the one-key bar looks. Changes apply at once (the bar cannot change in combat)."), 0, -2, F_SMALL)

	label(p, L("Boyut", "Size"), 0, -30, F_HEAD)
	label(p, L("Çubuğun boyutu", "Bar size"), 4, -55)
	local sizes = { { "small", L("Küçük", "Small") }, { "medium", L("Orta", "Medium") }, { "large", L("Büyük", "Large") } }
	for i, z in ipairs(sizes) do
		local b = button(p, z[2], 84, 22, function()
			UI.setBarSize(z[1])
			reload()
		end)
		at(b, p, 200 + (i - 1) * 90, -52)
		b.load = function()
			if barSizeName() == z[1] then b:LockHighlight() else b:UnlockHighlight() end
		end
		keep(b)
	end

	label(p, L("Konum", "Position"), 0, -92, F_HEAD)
	keep(check(p, L("Konumu kilitle (sürükleyince taşınmaz)", "Lock the position (dragging does not move it)"), 0, -112, nil,
		function() return db.ui.barLocked end, function(v) db.ui.barLocked = v or nil end))
	local reset = button(p, L("Ekranın ortasına al", "Move to screen center"), 170, 22, function() UI.resetBarPosition() end)
	at(reset, p, 346, -112)

	label(p, L("Alt düğmeler", "Buttons below the panel"), 0, -152, F_HEAD)
	label(p, L("Hizalama", "Alignment"), 4, -177)
	local aligns = { { "left", L("Sola", "Left") }, { "center", L("Ortaya", "Center") }, { "right", L("Sağa", "Right") } }
	for i, a in ipairs(aligns) do
		local b = button(p, a[2], 84, 22, function()
			local old = db.ui.barAlign
			db.ui.barAlign = a[1]
			if not UI.layoutBar() then db.ui.barAlign = old end
			reload()
		end)
		at(b, p, 200 + (i - 1) * 90, -174)
		b.load = function()
			if barAlign() == a[1] then b:LockHighlight() else b:UnlockHighlight() end
		end
		keep(b)
		checks[#checks + 1] = b
	end
	label(p, L("Bir sıradaki düğme sayısı", "Buttons in a row"), 4, -207)
	keep(stepper(p, 200, -204, barPerRow, function(v)
		local old = db.ui.barPerRow
		db.ui.barPerRow = v
		if not UI.layoutBar() then db.ui.barPerRow = old end
	end, 1, 2, 20))
	label(p, L("Az düğme: çubuk daralır, düğmeler alt alta dizilir.", "Fewer buttons: the bar gets narrower, the buttons wrap to more rows."),
		4, -232, F_SMALL)

	label(p, L("Küçük çubuk", "Small bar"), 0, -266, F_HEAD)
	keep(check(p, L("Sadece büyük simge kalsın (çubuktaki - düğmesi de yapar)", "Only the big icon (the bar's - button does this too)"), 0, -286, nil,
		function() return db.ui.barMini end, function(v) UI.setMini(v) end))

	label(p, L("Komutlar: /pf bar lock  |  /pf bar small  |  /pf bar center  |  /pf bar reset",
		"Commands: /pf bar lock  |  /pf bar small  |  /pf bar center  |  /pf bar reset"), 0, -330, F_SMALL)

	p:HookScript("OnShow", reload)
end

-- (a function: the language is known only at login)
local function messageList()
	-- { key, short label, explanation (tooltip, optional) }
	return {
		{ "invite", L("Davet", "Invite"), L("Davet edilen oyuncuya tek fısıltı. Sonuna \"Gruba girene yerin\" satırı eklenir; 255 harfe sığmazsa önce fiyat kısalır.",
			"The one whisper to the invited player. \"Your spot, on join\" is added to it; past 255 letters the price is shortened first.") },
		{ "askPlace", L("Burada mısın?", "Are you here?"), L("Yerini yazmayana davetten önce, bir kez. Boş = sorma, davet tek tuşunda kalır.", "Once, before the invite, to who does not say where they are. Empty = don't ask, the invite stays on your key.") },
		{ "whereTo", L("Davet, şehir belirsiz", "Invite, no city"), L("Davet, oyuncu nereye gideceğini söylemediyse.", "Invite, when the player did not say where to.") },
		{ "full", L("Grup dolu", "Group full") },
		{ "tipFirst", L("Önce tip", "Tip first"), L("Portallar sekmesinde açıksa, portaldan önce.", "When on in the Portals tab, before the portal.") },
		{ "priceAnswer", L("Fiyat sorana", "Price question"), L("\"50s?\", \"how much?\" gibi fısıltılara. Boş = cevap yok.", "To whispers like \"50s?\" or \"how much?\". Empty = no answer.") },
		{ "blacklisted", L("Kara listedeki", "Blacklisted player"), L("Kara listedeki oyuncu fısıldayınca. Boş = cevap yok.", "When a blacklisted player whispers. Empty = no answer.") },
		{ "noTip", L("Tipsiz gidene", "Left without a tip"), L("Portaldan geçip (ya da su, yemek alıp) tip vermeden gruptan çıkana, bir kez. Şehir söylemeyen oyuncuya ancak başka haritada görüldüyse gider. Ayarlar'da açılır.",
			"Once, to who took the portal (or water, food) and left the group without a tip. A player who named no city gets it only when seen on another map. Switched on in Settings.") },
		{ "joinAsked", L("Grubuna katılma", "Asking to join"), L("Müşteri başka gruptaysa grubuna katılma isteği gönderilir, ona da bu fısıldanır. Boş = istek gönderme.",
			"When the customer is in a group already, you ask to join it and they are told this. Empty = don't ask.") },
		{ "inGroup", L("Başka grupta olana", "Already in a group"), L("Davet \"zaten grupta\" diye gitmeyince ve katılma isteği de gönderilemeyince, bir kez. Boş = gönderme.", "Once, when the invite fails because they are in a group already. Empty = don't send.") },
		{ "trade", L("Trade açılırken", "Opening the trade") },
		{ "thanks", L("Tip teşekkürü", "Thanks for the tip") },
		{ "remoteInvite", L("Mahsur oyuncuya", "To a stuck player"), L("Hearthstone'u olmayan oyuncuya davet. {dests} = bütün portalların.", "Invite to a player without a hearthstone. {dests} = all your portals.") },
		{ "remoteHere", L("Mahsur, varınca", "Stuck, on arrival"), L("Mahsur oyuncunun yanına varınca.", "On arrival at a stuck player.") },
		{ "lockbox", L("Kutu açma", "Lockbox request"), L("Kutu açma isteyene.", "To a lockbox request.") },
		{ "mapPin", L("Gruba girene yerin", "Your spot, on join"), L("Davet fısıltısının sonuna eklenir (sığmazsa gruba girince gider): {pin} harita pini, {mark} başındaki işaret. Boş = gönderme.",
			"Added to the invite whisper (sent on joining when it does not fit): {pin} map pin, {mark} your head mark. Empty = don't send.") },
		{ "added", L("Gruptakinin ek isteği", "Extra request in group"), L("Gruptaki oyuncu sonradan bir şey isteyince (\"buy water\"): sorduğu yere, grup sohbetine ya da fısıltıya. Boş = cevap yok.",
			"When a player already in the group asks for more (\"buy water\"): back where they asked, group chat or whisper. Empty = no answer.") },
		{ "lowLevel", L("Seviyesi yüksek olana", "Above your level"), L("Gruba giren oyuncunun seviyesi senin yapabildiğin su/yemekten yüksekse, bir kez. {offer} = \"lvl 35 water\". Boş = gönderme.",
			"Once, when the player who joins is above the water/food level you make. {offer} = \"lvl 35 water\". Empty = don't send.") },
	}
end

local function buildMessagesPage(p)
	local MESSAGES = messageList()
	if not Core.joinFn() then -- Classic Era has no request to join
		for i = #MESSAGES, 1, -1 do if MESSAGES[i][1] == "joinAsked" then table.remove(MESSAGES, i) end end
	end
	local vary = check(p, L("Her seferinde başka söyleyiş", "Say it differently each time"), 0, 4, "varyText", nil, function(v)
		db.varyText = v
		UI.refreshAdvert()
	end)
	vary:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		GameTooltip:AddLine(T(L("Hazır metinlerin her birinin birkaç söyleyişi vardır, aynısı arka arkaya iki kez gitmez. Reklamlar için de geçerli. Kendi yazdığın metne dokunulmaz: ona da söyleyiş eklemek için araya \" // \" yaz, örneğin: Merhaba {name}! // Selam {name}! Kapalıyken hep ilk söyleyiş gider. Ne kadar mesaj gittiğini değiştirmez.",
			"Each ready text has a few versions, and the same one is never sent twice in a row. For the adverts too. A text of your own is left as it is: write \" // \" between its versions, for example: Hi {name}! // Hello {name}! Off: always the first version. It does not change how many messages go out.")), 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
	end)
	vary:SetScript("OnLeave", hideTip)
	label(p, L("Açıklama: kutunun üzerine gel", "Hover a box for details"), 250, -2, F_SMALL)
	-- one row per message: the short label on the left, the box on its right (eighteen rows of 20 px in the 380 px page)
	local LABEL_W = 150
	for i, item in ipairs(MESSAGES) do
		local key, name, hint = item[1], item[2], item[3]
		local y = -24 - (i - 1) * (#MESSAGES > 17 and 20 or 21)
		local l = label(p, name, 0, y - 3, F_GOLD)
		l:SetWidth(LABEL_W)
		l:SetJustifyH("LEFT")
		local e = edit(p, PAGE_W - LABEL_W - 12, LABEL_W + 8, y, function() return db.msg[key] end, function(v) db.msg[key] = v end)
		UI.versionBox(e, key, name, hint)
	end
	-- the header line: the {tokens} list as a tooltip, and the reset (the messages leave no room below)
	local tokens = button(p, "{ }", 44, 20, function() end)
	at(tokens, p, PAGE_W - 176, 1)
	tokens:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_BOTTOMLEFT")
		tipLine(L("Etiketler", "Tokens"))
		GameTooltip:AddLine(T(ns.tokensHelp()), 0.8, 0.8, 0.8, true)
		GameTooltip:Show()
	end)
	tokens:SetScript("OnLeave", hideTip)
	local reset = button(p, L("Varsayılana dön", "Reset to default"), 124, 20, function()
		for _, item in ipairs(MESSAGES) do db.msg[item[1]] = ns.DEFAULTS.msg[item[1]] end
		UI.loadSettings()
	end)
	at(reset, p, PAGE_W - 124, 1)
end

local function refreshSettings()
	local names = {}
	for name in pairs(db.ignore or {}) do names[#names + 1] = name end
	table.sort(names)
	local black = {}
	for key, v in pairs(db.blacklist or {}) do black[#black + 1] = type(v) == "table" and v.name or key end
	table.sort(black)
	main.ignored:SetText(L("Yok sayılan: ", "Ignored: ") .. (#names > 0 and table.concat(names, ", ") or L("kimse", "nobody"))
		.. "\n" .. L("Kara liste: ", "Blacklist: ") .. (#black > 0 and table.concat(black, ", ") or L("boş", "empty")))
end

-- ---------------------------------------------------------------------------------------------
-- Building the window

local function serviceLabel()
	return db.enabled and (L("Servis: ", "Service: ") .. "|cff00ff00" .. L("AÇIK", "ON") .. "|r")
		or (L("Servis: ", "Service: ") .. "|cffff4444" .. L("KAPALI", "OFF") .. "|r")
end

-- The highest frame level under `frame` (itself included).
local function highestLevel(frame, best)
	best = math.max(best or 0, frame:GetFrameLevel())
	for _, child in ipairs({ frame:GetChildren() }) do best = highestLevel(child, best) end
	return best
end

-- The portrait frame draws its title bar on child frames with fixed, high levels, which covered the service and
-- close buttons (they still took clicks). Puts their frame above every piece of the window.
local function raiseTitleButtons()
	if not (main and main.top and main.content) then return end
	local level = highestLevel(main.content) + 5
	main.top:SetFrameLevel(level)
	main.close:SetFrameLevel(level + 2)
end

local function buildMain()
	main = CreateFrame("Frame", "PortalForeverMain", getCombatHolder())
	main:SetSize(WIDTH, HEIGHT)
	main:SetToplevel(true)
	main:EnableMouse(true)
	main:SetMovable(true)
	main:SetClampedToScreen(true)
	main:SetFrameStrata("MEDIUM")
	main:Hide()
	restorePosition(main, "main", { "CENTER", UIParent, "CENTER", 0, 40 })

	local content = makeChrome(main)
	-- drag by the title bar
	local drag = CreateFrame("Frame", nil, main)
	drag:SetPoint("TOPLEFT", main, "TOPLEFT", 60, 0)
	drag:SetPoint("TOPRIGHT", main, "TOPRIGHT", -30, 0)
	drag:SetHeight(28)
	drag:SetFrameLevel(content:GetFrameLevel() + 5)
	drag:EnableMouse(true)
	drag:RegisterForDrag("LeftButton")
	local startMove, stopMove = mover(function() return main end, "main", function(f)
		if f.SetUserPlaced then f:SetUserPlaced(false) end
	end)
	drag:SetScript("OnDragStart", startMove)
	drag:SetScript("OnDragStop", stopMove)

	-- the service switch in the title bar, left of the close button (the six tabs fill the row below); on a raised
	-- frame, since the portrait frame's children cover the rest
	local top = CreateFrame("Frame", nil, main)
	top:SetAllPoints(main)
	top:SetFrameLevel(content:GetFrameLevel() + 6)
	-- (the service switch sits on the Sales page: the title bar is too thin for a readable button)

	-- the close button, well above the frame's border pieces (on a lower level the border covered it)
	local ok, close = pcall(CreateFrame, "Button", "PortalForeverMainClose", top, "UIPanelCloseButton")
	if not (ok and close) then
		close = button(top, "X", 24, 22)
	end
	close:SetSize(19, 19)
	close:ClearAllPoints()
	close:SetPoint("TOPRIGHT", main, "TOPRIGHT", -4, -1)
	close:SetScript("OnClick", function() main:Hide() end)
	close:Show()
	main.top, main.close, main.content = top, close, content

	local inset = makeInset(content)
	local titles = tabTitles()
	local pages = {}
	for i = 1, #titles do pages[i] = newPage(inset) end
	buildSalesPage(pages[1])
	buildPortalsPage(pages[2])
	buildAdvertPage(pages[3])
	buildHistoryPage(pages[4])
	buildSettingsPage(pages[5])
	buildMessagesPage(pages[6])
	buildBarPage(pages[7])
	main.pages = pages

	local defs = {}
	for i, page in ipairs(pages) do defs[i] = { title = titles[i], page = page } end
	local ok = TabSystemMixin and TabSystemOwnerMixin and Mixin and pcall(tabsFromTemplate, inset, defs)
	if not ok then tabsFallback(inset, defs, top) end

	raiseTitleButtons()
	main:SetScript("OnShow", function()
		raiseTitleButtons()
		UI.loadSettings()
		UI.refresh()
	end)
	tinsert(UISpecialFrames, "PortalForeverMain")
end

local function refreshMain()
	if not (main and main:IsShown()) then return end
	main.service:SetText(serviceLabel())
	local p = main.pages
	if p[1]:IsShown() then refreshSales() end
	if p[2]:IsShown() then refreshPortals() end
	if p[3]:IsShown() then UI.refreshAdvert() end
	if p[4]:IsShown() then refreshHistory() end
	if p[5]:IsShown() then refreshSettings() end
end

-- ---------------------------------------------------------------------------------------------

function UI.loadSettings()
	for _, c in ipairs(checks) do c.load() end
	for _, e in ipairs(edits) do e.load() end
end

function UI.refresh()
	if not db then return end
	if not InCombatLockdown() then
		for _, m in ipairs(movers) do if m.pending then m.stop() end end
		applyCombatHide()
	end
	UI.applyAction()
	refreshMain()
	UI.refreshAgain()
	if UI.travelRefresh then UI.travelRefresh() end
end

-- Service off, bar hidden, no window of ours open, no journey: then there is nothing to show, and what the keys do is
-- set (UI.keysFor, the city they were set in). Whatever happens comes through UI.refresh.
function UI.atRest()
	return not db.enabled and db.ui.barHidden and not (main and main:IsShown()) and UI.keysFor == (Core.currentCity() or "")
		and not (currentAction and currentAction.travel or ns.Travel and ns.Travel.step() or UI.travelBusy and UI.travelBusy())
end

-- Once a second, from the Core.
function UI.tick()
	if not db or UI.atRest() then return end
	UI.applyAction(true)
	refreshMain()
	UI.refreshAgain()
	if UI.travelRefresh then UI.travelRefresh() end
end

-- The window holds secure portal buttons: the game blocks showing or hiding it in combat. Says so then and returns true.
function UI.windowLocked()
	if not InCombatLockdown() then return false end
	ns.Print(L("Savaşta pencere açılıp kapanamaz; savaştan sonra deneyin.", "The window cannot open or close in combat; try after the fight."))
	return true
end

function UI.toggle()
	if not main or UI.windowLocked() then return end
	if main:IsShown() then main:Hide() else main:Show() end
end

function UI.showSettings()
	if not main or UI.windowLocked() then return end
	main:Show()
	selectTab(5)
end

-- The Sales tab with the blacklist in its bottom block (/pf black). Returns the shown rows' names, for the tests.
function UI.showBlacklist()
	if not main or UI.windowLocked() then return end
	main:Show()
	selectTab(1)
	main.showBlack = true
	UI.refresh()
	local names = {}
	for i = 1, TIP_ROWS do
		local t = main.tips[i] and main.tips[i].name and main.tips[i].name:GetText()
		if t and t ~= "" then names[#names + 1] = t end
	end
	return names, main.blackBtn and main.blackBtn:GetText()
end

-- A page in the game's Options > AddOns list: the logo, a few words and buttons into our own window (all the settings
-- live there). Opening a tab closes the Options window, so the two do not stack.
local optionsCategory
local function buildOptionsPanel()
	if not (Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory) and not InterfaceOptions_AddCategory then
		return
	end
	local panel = CreateFrame("Frame")
	panel.name = "Portal Forever"

	local logo = panel:CreateTexture(nil, "ARTWORK")
	logo:SetSize(96, 96)
	logo:SetPoint("TOPLEFT", 16, -16)
	logo:SetTexture(ns.LOGO)

	local title = text(panel, F_EARN)
	title:SetPoint("TOPLEFT", logo, "TOPRIGHT", 16, -8)
	title:SetText("Portal Forever  v" .. ns.VERSION)
	local about = text(panel, F_WHITE)
	about:SetPoint("TOPLEFT", title, "BOTTOMLEFT", 0, -10)
	about:SetWidth(460)
	about:SetJustifyH("LEFT")
	about:SetText(L("Şehirde portal, su, yemek ve kutu açma satar: istekleri yakalar, davet eder, trade'i doldurur, tipleri sayar. ",
			"Sells portals, water, food and lockbox opening in cities: catches requests, invites, fills the trade, counts tips. ")
		.. L("Bütün ayarlar addonun kendi penceresinde.", "All settings are in the addon's own window."))

	local function open(tab)
		if not main or UI.windowLocked() then return end
		if SettingsPanel and SettingsPanel:IsShown() then pcall(HideUIPanel, SettingsPanel) end
		if InterfaceOptionsFrame and InterfaceOptionsFrame:IsShown() then pcall(HideUIPanel, InterfaceOptionsFrame) end
		main:Show()
		selectTab(tab)
	end
	local tabs = { { L("Ayarlar", "Settings"), 5 }, { L("Satış", "Sales"), 1 }, { L("Portallar", "Portals"), 2 },
		{ L("Reklam", "Advert"), 3 }, { L("Mesajlar", "Messages"), 6 } }
	for i, t in ipairs(tabs) do
		local b = button(panel, t[1], 120, 24, function() open(t[2]) end)
		b:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", (i - 1) % 3 * 130, -24 - math.floor((i - 1) / 3) * 32)
	end

	local service = button(panel, "", 250, 24, function()
		Core.setEnabled(not db.enabled)
		Core.changed()
	end)
	service:SetPoint("TOPLEFT", logo, "BOTTOMLEFT", 0, -100)
	local function refreshService()
		service:SetText(ns.T(db.enabled and L("Servis: AÇIK (kapatmak için tıkla)", "Service: ON (click to turn off)")
			or L("Servis: KAPALI (açmak için tıkla)", "Service: OFF (click to turn on)")))
	end
	panel:SetScript("OnShow", refreshService)
	service:HookScript("OnClick", refreshService)

	local help = text(panel, F_SMALL)
	help:SetPoint("TOPLEFT", service, "BOTTOMLEFT", 0, -16)
	help:SetWidth(560)
	help:SetJustifyH("LEFT")
	help:SetText(L("Komutlar: /pf pencere, /pf on | off servis, /pf bar çubuk, /pf ad reklam, /pf help hepsi.\n",
			"Commands: /pf window, /pf on | off service, /pf bar bar, /pf ad advert, /pf help all.\n")
		.. L("Tuş atama: Esc > Key Bindings > Portal Forever.", "Key binding: Esc > Key Bindings > Portal Forever."))

	if Settings and Settings.RegisterCanvasLayoutCategory and Settings.RegisterAddOnCategory then
		local ok, category = pcall(Settings.RegisterCanvasLayoutCategory, panel, "Portal Forever")
		if ok and category then
			pcall(Settings.RegisterAddOnCategory, category)
			optionsCategory = category
		end
	else
		pcall(InterfaceOptions_AddCategory, panel)
	end
end

-- Opens the game's Options window on our page (false when the client has none).
function UI.openOptions()
	if optionsCategory and Settings and Settings.OpenToCategory then
		return pcall(Settings.OpenToCategory, optionsCategory.GetID and optionsCategory:GetID() or optionsCategory.ID)
	end
	return false
end

-- The minimap icon: left click opens/closes the window, right click the Settings tab, Shift+left click hides it
-- (Settings or /pf minimap bring it back), Ctrl+left click the Travel window (WoW Forever), drag moves it round the minimap.
local minimapButton, placeMinimapButton
do
	-- which quarters of the minimap are round, for addons that change its shape (GetMinimapShape):
	-- bottom right, bottom left, top right, top left
	local ROUND = {
		ROUND = { true, true, true, true }, SQUARE = {},
		["CORNER-TOPLEFT"] = { [4] = true }, ["CORNER-TOPRIGHT"] = { [3] = true },
		["CORNER-BOTTOMLEFT"] = { [2] = true }, ["CORNER-BOTTOMRIGHT"] = { [1] = true },
		["SIDE-LEFT"] = { [2] = true, [4] = true }, ["SIDE-RIGHT"] = { [1] = true, [3] = true },
		["SIDE-TOP"] = { [3] = true, [4] = true }, ["SIDE-BOTTOM"] = { [1] = true, [2] = true },
		["TRICORNER-TOPLEFT"] = { [2] = true, [3] = true, [4] = true }, ["TRICORNER-TOPRIGHT"] = { [1] = true, [3] = true, [4] = true },
		["TRICORNER-BOTTOMLEFT"] = { [1] = true, [2] = true, [4] = true }, ["TRICORNER-BOTTOMRIGHT"] = { [1] = true, [2] = true, [3] = true },
	}
	function placeMinimapButton()
		local angle = math.rad(tonumber(db.ui.minimapAngle) or 200)
		local x, y = math.cos(angle), math.sin(angle)
		local rx, ry = (Minimap:GetWidth() or 140) / 2 + 6, (Minimap:GetHeight() or 140) / 2 + 6
		local shape = ROUND[GetMinimapShape and GetMinimapShape() or "ROUND"] or ROUND.ROUND
		if shape[1 + (x < 0 and 1 or 0) + (y > 0 and 2 or 0)] then
			x, y = x * rx, y * ry
		else -- along the edges of a square corner
			x = math.max(-rx, math.min(x * (rx * math.sqrt(2) - 10), rx))
			y = math.max(-ry, math.min(y * (ry * math.sqrt(2) - 10), ry))
		end
		minimapButton:ClearAllPoints()
		minimapButton:SetPoint("CENTER", Minimap, "CENTER", x, y)
	end
end

function UI.setMinimapShown(on)
	db.ui.minimapHidden = (not on) and true or nil
	if minimapButton then minimapButton:SetShown(on and true or false) end
end

local function buildMinimapButton()
	if not Minimap then return end
	local b = CreateFrame("Button", "PortalForeverMinimapButton", Minimap)
	minimapButton = b
	b:SetSize(31, 31)
	b:SetFrameStrata("MEDIUM")
	b:SetFrameLevel(8)
	b:RegisterForClicks("LeftButtonUp", "RightButtonUp")
	b:RegisterForDrag("LeftButton")
	b:SetHighlightTexture("Interface\\Minimap\\UI-Minimap-ZoomButton-Highlight")
	local icon = b:CreateTexture(nil, "BACKGROUND")
	icon:SetTexture(ns.LOGO)
	icon:SetSize(21, 21)
	icon:SetPoint("CENTER")
	local ring = b:CreateTexture(nil, "OVERLAY")
	ring:SetTexture("Interface\\Minimap\\MiniMap-TrackingBorder")
	ring:SetSize(53, 53)
	ring:SetPoint("TOPLEFT")
	local function follow()
		local mx, my = Minimap:GetCenter()
		local cx, cy = GetCursorPosition()
		local scale = Minimap:GetEffectiveScale()
		db.ui.minimapAngle = math.deg(math.atan2(cy / scale - my, cx / scale - mx))
		placeMinimapButton()
	end
	b:SetScript("OnDragStart", function(self) self:SetScript("OnUpdate", follow) end)
	b:SetScript("OnDragStop", function(self) self:SetScript("OnUpdate", nil) end)
	b:SetScript("OnHide", function(self) self:SetScript("OnUpdate", nil) end) -- hidden in the middle of a drag
	b:SetScript("OnClick", function(_, mouse)
		if mouse == "LeftButton" and IsShiftKeyDown() then
			hideTip()
			UI.setMinimapShown(false)
			Core.changed()
			ns.Print(L("Minimap simgesi gizlendi. Geri getirmek için: /pf minimap ya da Ayarlar sekmesi.",
				"Minimap icon hidden. To bring it back: /pf minimap or the Settings tab."))
		elseif mouse == "LeftButton" and UI.travelToggle and IsControlKeyDown() then
			UI.travelToggle()
		elseif mouse == "RightButton" then
			UI.showSettings()
		elseif not db.enabled then
			db.ui.barHidden, db.ui.barMini = nil, nil
			Core.setEnabled(true)
		else
			UI.toggle()
		end
	end)
	b:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_LEFT")
		GameTooltip:AddLine("Portal Forever", 1, 0.82, 0)
		tipLine(db.enabled and L("Sol tık: pencereyi aç/kapat", "Left click: open/close the window")
			or L("Sol tık: servisi başlat", "Left click: start the service"), 1, 1, 1)
		tipLine(L("Sağ tık: ayarlar", "Right click: settings"), 1, 1, 1)
		if UI.travelToggle then tipLine(L("Ctrl + sol tık: uzak bölgeye git", "Ctrl + left click: travel to a zone"), 1, 1, 1) end
		tipLine(L("Shift + sol tık: simgeyi gizle", "Shift + left click: hide the icon"), 1, 1, 1)
		tipLine(L("Sürükle: simgeyi taşı", "Drag: move the icon"), 0.8, 0.8, 0.8)
		GameTooltip:Show()
	end)
	b:SetScript("OnLeave", hideTip)
	placeMinimapButton()
	b:SetShown(not db.ui.minimapHidden)
end

-- What TravelUI.lua uses of this file.
UI.kit = { text = text, at = at, label = label, button = button, setEnabled = setEnabled, iconFrame = iconFrame, tipLine = tipLine,
	hideTip = hideTip, edit = edit, mover = mover, restorePosition = restorePosition, chrome = makeChrome,
	highestLevel = highestLevel, holder = getCombatHolder, actionButton = buildActionButton, currentAction = function() return currentAction end,
	F_GOLD = F_GOLD, F_WHITE = F_WHITE, F_SMALL = F_SMALL, F_GRAY = F_GRAY, F_HEAD = F_HEAD }

function UI.init(savedDb)
	db = savedDb
	Core = ns.Core
	buildPortalKeys()
	buildBar()
	buildMain()
	if UI.travelBuild then UI.travelBuild() end
	buildOptionsPanel()
	buildMinimapButton()
	Core.on("ITEM_LOCK_CHANGED", function() UI.bagCounts = nil end) -- a stack put into a trade is not counted
	Core.on("MODIFIER_STATE_CHANGED", function(key)
		if type(key) == "string" and key:find("CTRL") then UI.paintMini() end
	end)
	applyCombatHide()
	UI.applyAction()
end

function PortalForever_Toggle() UI.toggle() end
function PortalForever_OnAddonCompartmentClick() UI.toggle() end
