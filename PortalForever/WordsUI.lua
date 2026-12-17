local ADDON, ns = ...
local L = ns.L
local UI, Core, Words = ns.UI, ns.Core, ns.Words

-- The "My own words" window, opened from the Settings page: one line per list, a line for the words of a city, the ready
-- lists, and a line to try a chat message on. Trying sends nothing.
local K = UI.kit
local win
local city -- the city whose words are shown
local W, H = 620, 470
local BOX_X, BOX_W = 150, 430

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

local function refresh()
	if not (win and win.frame:IsShown()) then return end
	for _, b in ipairs(win.boxes) do b.load() end
	local d = ns.DEST[city]
	win.cityName:SetText(#d.name > 12 and d.short or d.name) -- a long name does not fit between the arrows
	win.result:SetText(UI.wordsTry(win.try:GetText()))
	local dropped, w = {}, Words.saved()
	local function add(s) for _, d in ipairs((select(2, Words.split(s)))) do dropped[#dropped + 1] = d end end
	for _, k in ipairs(Words.LISTS) do add(w[k]) end
	for _, c in ipairs(ns.DEST_ORDER) do add(w.cities[c]) end
	win.note:SetText(#dropped > 0 and L("Kullanılmıyor (çok kısa, çok sık geçen ya da 40'tan sonrası): ", "Not used (too short, too common, or past the 40th): ")
		.. table.concat(dropped, ", ") or "")
end
UI.wordsRefresh = refresh

local function box(y, get, set)
	local e = K.edit(win, BOX_W, BOX_X, y, get, function(v) set(v); Words.changed(); refresh() end)
	e:SetMaxLetters(1000)
	if ChatFontNormal then e:SetFontObject(ChatFontNormal) end -- the chat's font has the letters of every language
	win.boxes[#win.boxes + 1] = e
	return e
end

-- Saves what is being typed, before the line shows something else.
local function leaveBoxes()
	for _, b in ipairs(win.boxes) do b:ClearFocus() end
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
	win.boxes, win.frame = {}, back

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

	local intro = K.label(win, L("Başka dilde ya da kendi kısaltmalarınla yazılan istekler için. Kelimeleri virgülle ayır. Yalnız bu kelimelerle tanınan istek listeye girer; kendiliğinden davet ya da fısıltı gitmez.",
		"For requests in another language or in short forms of your own. Separate the words with commas. A request known only by these words goes on the list; no invite or whisper goes out by itself."), 70, -32, K.F_SMALL)
	intro:SetWidth(W - 96)
	intro:SetJustifyH("LEFT")

	local y = -84
	local words = names()
	for _, k in ipairs(Words.LISTS) do
		K.label(win, words[k][1], 20, y - 4)
		local e = box(y, function() return Words.saved()[k] or "" end, function(v) Words.saved()[k] = v end)
		e:SetScript("OnEnter", function(self)
			GameTooltip:SetOwner(self, "ANCHOR_RIGHT")
			K.tipLine(words[k][2], 1, 1, 1)
			GameTooltip:Show()
		end)
		e:SetScript("OnLeave", K.hideTip)
		y = y - 25
	end

	-- one line for the cities: the arrows go through them
	city = cities()[1]
	local function turn(by)
		leaveBoxes()
		local list, i = cities(), 1
		for n, c in ipairs(list) do if c == city then i = n end end
		city = list[(i - 1 + by) % #list + 1]
		refresh()
	end
	K.at(K.button(win, "<", 22, 20, function() turn(-1) end), win, 16, y)
	win.cityName = K.label(win, "", 42, y - 4)
	win.cityName:SetWidth(76)
	win.cityName:SetWordWrap(false)
	K.at(K.button(win, ">", 22, 20, function() turn(1) end), win, 120, y)
	box(y, function() return Words.saved().cities[city] or "" end, function(v) Words.saved().cities[city] = v end)
	y = y - 32

	K.label(win, L("Hazır liste ekle:", "Add a ready list:"), 20, y - 4)
	for i, pack in ipairs(Words.PACKS) do
		K.at(K.button(win, pack.name, 84, 20, function()
			leaveBoxes()
			Words.addPack(pack)
			refresh()
		end), win, BOX_X - 6 + (i - 1) * 88, y)
	end
	y = y - 24
	K.label(win, L("Yazdıkların silinmez. Hazır listeleri ana dili olan biri denetlemedi.",
		"What you wrote stays. No native speaker has checked the ready lists yet."), BOX_X - 4, y, K.F_SMALL)
	y = y - 26

	K.label(win, L("Dene:", "Try a line:"), 20, y - 4)
	win.try = K.edit(win, BOX_W, BOX_X, y, function() return win.tried or "" end, function(v) win.tried = v end, nil, function(s)
		win.tried = s
		win.result:SetText(UI.wordsTry(s))
	end)
	if ChatFontNormal then win.try:SetFontObject(ChatFontNormal) end
	win.result = K.label(win, "", BOX_X - 4, y - 25, ChatFontNormal)
	win.result:SetWidth(BOX_W)
	win.result:SetJustifyH("LEFT")
	win.note = K.label(win, "", 20, y - 62, K.F_SMALL)
	win.note:SetWidth(W - 40)
	win.note:SetJustifyH("LEFT")
	if win.note.SetMaxLines then win.note:SetMaxLines(2) end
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
