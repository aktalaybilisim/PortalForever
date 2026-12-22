local ADDON, ns = ...
local L = ns.L
local UI, Core, Words = ns.UI, ns.Core, ns.Words

-- The "My own words" window, opened from the Settings page. On the left the lists (portal, water, ... and the cities), on
-- the right the words of the one picked, as a pool: each word on its own, a click on it to change it, its X to take it
-- out, and a box below to add more. Then the ready lists, and a line to try a chat message on. Trying sends nothing.
-- The words are kept as before, one text per list with commas in between (db.words).
local K = UI.kit
local win
-- the retail build's kit has fewer fonts: the game's own then
local F_WHITE = K.F_WHITE or GameFontHighlight
local F_GOLD = K.F_GOLD or GameFontNormal
local sel = "portal" -- the list shown: a key of Words.LISTS, or "city:" and a city code
local editing        -- the place of the word being changed, or nil
local top = 0        -- the first row of the pool shown (the mouse wheel moves it)
local W, H = 620, 500
local LIST_X, LIST_W = 16, 150
local POOL_X, POOL_W = 180, 420
local ROWS, COLS = 11, 2
local CELL_W = POOL_W / COLS
local POOL_Y = -130

local function names()
	return {
		portal = { L("Portal", "Portal"), L("Portal isteyen kelimeler.", "Words for a portal.") },
		water = { L("Su", "Water"), L("Su isteyen kelimeler.", "Words for water.") },
		food = { L("Yemek", "Food"), L("Yemek isteyen kelimeler.", "Words for food.") },
		ask = { L("İstek", "Asking"), L("\"wtb\", \"need\" gibi: genel kanalda satırın istek olduğunu gösterir.",
			"Like \"wtb\" or \"need\": shows that a public line asks for something.") },
		invite = { L("Davet", "Invite"), L("\"inv\" gibi: fısıldayan listeye girer, davet senin tuşunda kalır.",
			"Like \"inv\": who whispers it goes on the list, the invite stays on your key.") },
		stop = { L("Hayır / dur", "No / stop"), L("\"stop\" gibi: 30 dakika davet ve fısıltı gitmez, seyahatte bir daha sorulmaz.",
			"Like \"stop\": no invite or whisper for 30 minutes, and never asked again when you travel.") },
		ignore = { L("Yok say", "Skip"), L("Satıcı kelimeleri, \"wts\" gibi: bu kelime geçen genel satır istek sayılmaz.",
			"Sellers' words, like \"wts\": a public line with one is no request.") },
	}
end

-- The cities of this mage: the portals they know, else all.
local function cities()
	local known, out = Core.knownDests(), {}
	for _, c in ipairs(ns.DEST_ORDER) do if known and known[c] then out[#out + 1] = c end end
	if #out == 0 then for _, c in ipairs(ns.DEST_ORDER) do out[#out + 1] = c end end
	return out
end

-- What the addon makes of a line, in words.
function UI.wordsTry(text)
	if not (type(text) == "string" and text:find("%S")) then return "" end
	local found = {}
	local req = Words.parse(text, false, nil, nil, found)
	local said = {}
	for _, k in ipairs({ "portal", "city", "water", "food", "ask" }) do if found[k] then said[#said + 1] = found[k] end end
	local own = #said > 0 and "  |cffaaaaaa(" .. table.concat(said, ", ") .. ")|r" or ""
	if found.ignore then return L("Atlanır: ", "Skipped: ") .. found.ignore end
	if not req then return L("İstek sayılmaz.", "No request.") .. own end
	local how
	if req.ownWord then
		how = L("listeye girer, davet senin tuşunda", "goes on the list, the invite is on your key")
	elseif req.unsure then
		how = L("emin değil: listeye girer, davet yalnız düğmeyle", "not sure: goes on the list, invited with the button only")
	else
		how = L("eklentinin kendi tanıdığı istek", "a request the addon knows by itself")
	end
	return ns.Parser.describe(req, not ns.isTr()) .. ": " .. how .. own
end

-- ---------------------------------------------------------------------------------------------
-- The saved text of the list shown

local function cityOf(s) return type(s) == "string" and s:match("^city:(%u+)$") end
local function raw(s)
	local w, c = Words.saved(), cityOf(s)
	if c then return w.cities[c] or "" end
	return w[s] or ""
end
local function store(s, parts)
	local w, c = Words.saved(), cityOf(s)
	local text = Words.join(parts)
	if text == "" then text = nil end
	if c then w.cities[c] = text else w[s] = text end
	Words.changed()
end

local function titleOf(s)
	local c = cityOf(s)
	if c then return ns.DEST[c].name, L("Bu şehrin adı: isteyenin yazdığı gibi, kendi dilinde ya da kısaltmasıyla.",
		"The city's name as players write it: in their language, or short.") end
	local n = names()[s]
	return n[1], n[2]
end

local refresh

-- Adds what is typed (several words with commas in between), or puts it in place of the word being changed. A word
-- already there is not added twice.
local function commit(text)
	local parts = Words.parts(raw(sel))
	local have = {}
	for i, p in ipairs(parts) do if i ~= editing then have[Words.key(p)] = true end end
	local new = {}
	for _, p in ipairs(Words.parts(text)) do
		local k = Words.key(p)
		if k ~= "" and not have[k] then have[k] = true; new[#new + 1] = p end
	end
	if editing and parts[editing] then
		table.remove(parts, editing)
		for i = #new, 1, -1 do table.insert(parts, editing, new[i]) end
	else
		for _, p in ipairs(new) do parts[#parts + 1] = p end
		local rows = math.ceil(#parts / COLS)
		top = math.max(0, rows - ROWS) -- the new words in sight
	end
	store(sel, parts)
	editing = nil
	refresh()
end

local function remove(i)
	local parts = Words.parts(raw(sel))
	if not parts[i] then return end
	table.remove(parts, i)
	store(sel, parts)
	if editing == i then editing = nil elseif editing and editing > i then editing = editing - 1 end
	refresh()
end

local function pick(s)
	if win.add then win.add:ClearFocus() end
	sel, editing, top = s, nil, 0
	if win.add then win.add:SetText("") end
	refresh()
end

-- ---------------------------------------------------------------------------------------------
-- Showing it

refresh = function()
	if not (win and win.frame:IsShown()) then return end
	for _, b in ipairs(win.lists) do
		local n = #Words.parts(raw(b.sel))
		b.text:SetText(b.name .. (n > 0 and ("  |cffaaaaaa(" .. n .. ")|r") or ""))
		b.mark:SetShown(b.sel == sel)
	end
	local title, hint = titleOf(sel)
	win.title:SetText(title)
	win.hint:SetText(hint)

	local parts = Words.parts(raw(sel))
	local dropped = {}
	for _, d in ipairs((select(2, Words.split(raw(sel))))) do dropped[d] = true end
	local rows = math.ceil(#parts / COLS)
	top = math.max(0, math.min(top, rows - ROWS))
	for n, cell in ipairs(win.cells) do
		local i = top * COLS + n
		local p = parts[i]
		cell.index = i
		if p then
			local off = dropped[Words.key(p)]
			cell.text:SetText((i == editing and "|cffffd200> " or "") .. p)
			cell.text:SetTextColor(off and 0.5 or 1, off and 0.5 or 1, off and 0.5 or 1)
			cell.off = off
			cell:Show()
		else
			cell:Hide()
		end
	end
	win.empty:SetShown(#parts == 0)
	win.more:SetText(rows > ROWS and string.format(L("%d-%d / %d  (fare tekerleği)", "%d-%d / %d  (mouse wheel)"),
		top * COLS + 1, math.min(#parts, (top + ROWS) * COLS), #parts) or "")
	win.addBtn:SetText(editing and L("Kaydet", "Save") or L("Ekle", "Add"))
	win.result:SetText(UI.wordsTry(win.try:GetText()))
end
UI.wordsRefresh = refresh

-- A line on the left: one list, or one city.
local function listButton(s, name, y)
	local b = CreateFrame("Button", nil, win)
	b:SetSize(LIST_W, 20)
	K.at(b, win, LIST_X, y)
	b.sel, b.name = s, name
	b.text = b:CreateFontString(nil, "OVERLAY")
	if F_WHITE then b.text:SetFontObject(F_WHITE) end
	b.text:SetPoint("LEFT", b, "LEFT", 6, 0)
	b.text:SetWidth(LIST_W - 8)
	b.text:SetJustifyH("LEFT")
	if b.text.SetWordWrap then b.text:SetWordWrap(false) end
	b.mark = b:CreateTexture(nil, "BACKGROUND")
	b.mark:SetAllPoints(b)
	b.mark:SetColorTexture(1, 0.82, 0, 0.18)
	local hl = b:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(b)
	hl:SetColorTexture(1, 1, 1, 0.08)
	b:SetScript("OnClick", function() pick(s) end)
	win.lists[#win.lists + 1] = b
	return b
end

-- One word of the pool: a click changes it, its X takes it out.
local function cell(n)
	local c = CreateFrame("Button", nil, win)
	c:SetSize(CELL_W - 6, 20)
	K.at(c, win, POOL_X + ((n - 1) % COLS) * CELL_W, POOL_Y - math.floor((n - 1) / COLS) * 20)
	c.text = c:CreateFontString(nil, "OVERLAY")
	if ChatFontNormal or F_WHITE then c.text:SetFontObject(ChatFontNormal or F_WHITE) end -- the chat's font has every language's letters
	c.text:SetPoint("LEFT", c, "LEFT", 4, 0)
	c.text:SetWidth(CELL_W - 30)
	c.text:SetJustifyH("LEFT")
	if c.text.SetWordWrap then c.text:SetWordWrap(false) end
	local hl = c:CreateTexture(nil, "HIGHLIGHT")
	hl:SetAllPoints(c)
	hl:SetColorTexture(1, 1, 1, 0.08)
	c:SetScript("OnClick", function(self)
		local p = Words.parts(raw(sel))[self.index]
		if not p then return end
		editing = self.index
		win.add:SetText(p)
		win.add:SetFocus()
		refresh()
	end)
	c:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		K.tipLine(L("Tıkla: düzelt", "Click: change it"), 1, 1, 1)
		if self.off then
			K.tipLine(L("Kullanılmıyor: çok kısa, çok sık geçen ya da 40'tan sonrası.", "Not used: too short, too common, or past the 40th."), 1, 0.5, 0.5)
		end
		GameTooltip:Show()
	end)
	c:SetScript("OnLeave", K.hideTip)
	c.del = CreateFrame("Button", nil, c)
	c.del:SetSize(14, 14)
	c.del:SetPoint("RIGHT", c, "RIGHT", -2, 0)
	c.del:SetNormalTexture("Interface\\Buttons\\UI-StopButton")
	c.del:SetHighlightTexture("Interface\\Buttons\\UI-StopButton", "ADD")
	c.del:SetScript("OnClick", function() remove(c.index) end)
	c.del:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		K.tipLine(L("Sil", "Remove"), 1, 1, 1)
		GameTooltip:Show()
	end)
	c.del:SetScript("OnLeave", K.hideTip)
	c:Hide()
	win.cells[n] = c
	return c
end

local function build()
	local back = CreateFrame("Frame", "PortalForeverWords", K.holder())
	back:SetSize(W, H)
	back:SetToplevel(true)
	back:EnableMouse(true)
	back:SetMovable(true)
	back:SetClampedToScreen(true)
	back:SetFrameStrata("HIGH")
	back:Hide()
	K.restorePosition(back, "words", { "CENTER", UIParent, "CENTER", 0, 20 })
	local chrome = K.chrome(back, L("Kendi kelimelerim", "My own words"))
	win = CreateFrame("Frame", nil, back)
	win:SetAllPoints(back)
	win:SetFrameLevel(K.highestLevel(chrome) + 5)
	win.lists, win.cells, win.frame = {}, {}, back

	local drag = CreateFrame("Frame", nil, win)
	drag:SetPoint("TOPLEFT", back, "TOPLEFT", 60, 0)
	drag:SetPoint("TOPRIGHT", back, "TOPRIGHT", -30, 0)
	drag:SetHeight(28)
	drag:EnableMouse(true)
	drag:RegisterForDrag("LeftButton")
	local startMove, stopMove = K.mover(function() return back end, "words", function(f)
		if f.SetUserPlaced then f:SetUserPlaced(false) end
	end)
	drag:SetScript("OnDragStart", startMove)
	drag:SetScript("OnDragStop", stopMove)
	local ok, close = pcall(CreateFrame, "Button", nil, win, "UIPanelCloseButton")
	if not (ok and close) then close = K.button(win, "X", 24, 22) end
	close:SetSize(19, 19)
	close:ClearAllPoints()
	close:SetPoint("TOPRIGHT", back, "TOPRIGHT", -4, -1)
	close:SetScript("OnClick", function() back:Hide() end)

	local intro = K.label(win, L("Başka dilde ya da kendi kısaltmalarınla yazılan istekler için. Soldan bir liste seç, kelimeyi alttaki kutuya yazıp Enter'a bas. Yalnız bu kelimelerle tanınan istek listeye girer; kendiliğinden davet ya da fısıltı gitmez.",
		"For requests in another language or in short forms of your own. Pick a list on the left, type a word in the box below and press Enter. A request known only by these words goes on the list; no invite or whisper goes out by itself."), 70, -32, K.F_SMALL)
	intro:SetWidth(W - 96)
	intro:SetJustifyH("LEFT")

	-- the lists, then the cities
	local y = -84
	local words = names()
	for _, k in ipairs(Words.LISTS) do
		listButton(k, words[k][1], y)
		y = y - 21
	end
	K.label(win, L("Şehirler", "Cities"), LIST_X + 6, y - 6, F_GOLD)
	y = y - 24
	for _, c in ipairs(cities()) do
		listButton("city:" .. c, ns.DEST[c].name, y)
		y = y - 21
	end

	-- the pool of the list picked
	win.title = K.label(win, "", POOL_X, -84, F_GOLD)
	win.hint = K.label(win, "", POOL_X, -102, K.F_SMALL)
	win.hint:SetWidth(POOL_W)
	win.hint:SetJustifyH("LEFT")
	for n = 1, ROWS * COLS do cell(n) end
	win.empty = K.label(win, L("Henüz kelime yok: alttaki kutuya yaz.", "No words yet: type one in the box below."), POOL_X + 4, POOL_Y - 4, K.F_SMALL)
	win:EnableMouseWheel(true)
	win:SetScript("OnMouseWheel", function(_, delta) top = top - delta; refresh() end)

	local addY = POOL_Y - ROWS * 20 - 8
	local add = CreateFrame("EditBox", nil, win, "InputBoxTemplate")
	add:SetSize(POOL_W - 104, 20)
	K.at(add, win, POOL_X + 6, addY)
	add:SetAutoFocus(false)
	add:SetMaxLetters(1000)
	if ChatFontNormal or F_WHITE then add:SetFontObject(ChatFontNormal or F_WHITE) end
	add:SetScript("OnEnterPressed", function(self)
		local text = self:GetText()
		self:SetText("")
		commit(text)
	end)
	add:SetScript("OnEscapePressed", function(self)
		self:SetText("")
		self:ClearFocus()
		editing = nil
		refresh()
	end)
	add:SetScript("OnEnter", function(self)
		GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
		K.tipLine(L("Kelimeyi yaz, Enter: ekle. Virgülle birkaç kelime birden eklenir. Esc: vazgeç.",
			"Type a word, Enter: add it. Several at once with commas in between. Esc: never mind."), 1, 1, 1)
		GameTooltip:Show()
	end)
	add:SetScript("OnLeave", K.hideTip)
	win.add = add
	win.addBtn = K.button(win, L("Ekle", "Add"), 90, 22, function()
		local text = add:GetText()
		add:SetText("")
		add:ClearFocus()
		commit(text)
	end)
	K.at(win.addBtn, win, POOL_X + POOL_W - 92, addY + 1)
	win.more = K.label(win, "", POOL_X + 4, addY - 22, K.F_SMALL)

	-- the ready lists, and a line to try
	y = addY - 44
	K.label(win, L("Hazır liste ekle:", "Add a ready list:"), 20, y - 4)
	for i, pack in ipairs(Words.PACKS) do
		K.at(K.button(win, pack.name, 84, 20, function()
			editing = nil
			Words.addPack(pack)
			refresh()
		end), win, POOL_X - 6 + (i - 1) * 88, y)
	end
	y = y - 22
	K.label(win, L("Yazdıkların silinmez. Hazır listeleri ana dili olan biri denetlemedi.",
		"What you wrote stays. No native speaker has checked the ready lists yet."), POOL_X - 4, y, K.F_SMALL)
	y = y - 22
	K.label(win, L("Dene:", "Try a line:"), 20, y - 4)
	win.try = K.edit(win, POOL_W, POOL_X, y, function() return win.tried or "" end, function(v) win.tried = v end, nil, function(s)
		win.tried = s
		win.result:SetText(UI.wordsTry(s))
	end)
	if ChatFontNormal then win.try:SetFontObject(ChatFontNormal) end
	win.result = K.label(win, "", POOL_X - 4, y - 25, ChatFontNormal)
	win.result:SetWidth(POOL_W)
	win.result:SetJustifyH("LEFT")
	tinsert(UISpecialFrames, "PortalForeverWords")
	UI.wordsWin = win
end

-- Not while a fight goes on: the window hangs on the frame that hides in combat.
function UI.wordsToggle()
	if InCombatLockdown and InCombatLockdown() then return end
	if not win then build() end
	win.frame:SetShown(not win.frame:IsShown())
	refresh()
end
