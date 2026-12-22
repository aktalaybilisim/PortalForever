local ADDON, ns = ...
local L = ns.L
local Core = ns.Core
local lib = Core.lib

-- Travel (WoW Forever only): the mage goes to a far zone. A zone is searched with the game's player search (/who), a
-- player found there is whispered (one per click) with the request for a short group invite, and once they are in our
-- group the one-key button uses Scroll of Liminal Passage on them. How the game behaves here: docs/travel.md.
local Travel = {}
ns.Travel = Travel

local ASK_PAUSE = 5        -- seconds between two of our whispers to strangers
local ASK_AGAIN = 3600     -- the same player is not asked again for an hour (kept over a logout)
local HOUR_MAX = 10         -- the most players asked within an hour, whoever they are (kept over a logout too)
local ASK_KEEP = 900       -- how long an invite, or an answer, is still taken as one to our whisper
local INVITE_AGAIN = 60    -- seconds before our invite may be sent to the same player again
local LEAVE_FOR = 120      -- how long the "leave the group" step is offered after we arrived
local WHO_CAP = 50         -- the most players one search gives

Travel.rows = {}           -- players found: { name, key, first, short, level, class, classFile, race, guild, area, inn }
local active = {}          -- players asked who may still invite us: { key, first, name, short, zone, at, reply, unit }
local here                 -- who we went to: { key, first, short, at }
local pending              -- our search (Who.lua) we wait for
local lastAsk = -1000
local SETTLE = 3           -- seconds after the cast in which the game still says what came of it
-- our last cast of the scroll, the last press that used it; until when its "accept the summon" question stands
local castAt, pressAt, summon = -1000, -1000, nil
local aimed                -- the player we asked whom the last press used the scroll on (an entry of active)
-- the last scroll was for a journey (not for a stuck customer); when we said yes; when its loading screen ended
local journey, accepted, landed
-- A key press clicks twice (down and up). After a press that ended a step the button does nothing for a moment, or the
-- second click would do the next one: a second scroll while the teleport is on its way.
local holdUntil, holdText = 0, ""
local function hold(seconds, text) holdUntil, holdText = GetTime() + seconds, text end

local function secret(v) return issecretvalue and issecretvalue(v) or false end
local function plainText(v) return not secret(v) and type(v) == "string" and v ~= "" and v or nil end
local function clock() return (time and time()) or 0 end
local function store()
	local db = Core.db()
	if type(db.travel) ~= "table" then db.travel = {} end
	if type(db.travel.asked) ~= "table" then db.travel.asked = {} end
	if type(db.travel.places) ~= "table" then db.travel.places = {} end
	return db.travel
end

-- What the scroll taught us about an inn town (PortalForeverDB.travel.places): { fail = { [player] = true }, ok = true }.
-- Our list of inn towns is not checked in the game everywhere. When the scroll did not reach two players there and
-- never reached one, the town is taken out: its players are not listed, and a zone left with no town goes too.
local PLACE_FAILS = 2
local function placeKey(zone, place) return tostring(zone or "?"):lower() .. "/" .. tostring(place or "?"):lower() end
function Travel.placeOff(zone, place)
	if not Core.db() then return false end
	local p = store().places[placeKey(zone, place)]
	if type(p) ~= "table" or p.ok or type(p.fail) ~= "table" then return false end
	local n = 0
	for _ in pairs(p.fail) do n = n + 1 end
	return n >= PLACE_FAILS
end

-- After the scroll on a player in an inn town: reached them or not. Returns true when the town has just been taken out.
local function learn(a, reached)
	if not (a and a.inn and a.area and a.zone and a.key) then return false end
	local all = store().places
	local k = placeKey(a.zone, a.area)
	local p = type(all[k]) == "table" and all[k] or {}
	all[k] = p
	if reached then
		p.ok, p.fail = true, nil
		return false
	end
	local was = Travel.placeOff(a.zone, a.area)
	if type(p.fail) ~= "table" then p.fail = {} end
	p.fail[a.key] = true
	return not was and Travel.placeOff(a.zone, a.area)
end

-- The scroll exists in WoW Forever (1.60.x) only: nothing of this is shown on Classic Era.
local available
function Travel.available()
	if available == nil then
		local ok, _, _, _, build = pcall(GetBuildInfo or function() end)
		build = ok and tonumber(build) or 0
		available = build >= 16000 and build < 20000
	end
	return available
end

-- ---------------------------------------------------------------------------------------------
-- Zones

-- The zones with an inn for our faction, lowest level first: { map, name, places }. places: the inn towns, as the
-- player search names them.
-- The zones that still have an inn town to go to.
local function withInn(list)
	local out = {}
	for _, z in ipairs(list) do
		for _, p in ipairs(z.places) do
			if not Travel.placeOff(z.name, p) then out[#out + 1] = z break end
		end
	end
	return out
end

local zones
function Travel.zones()
	if zones then return withInn(zones) end
	local ok, faction = pcall(UnitFactionGroup or function() end, "player")
	local side = ok and faction == "Alliance" and "A" or "H"
	local list = {}
	for _, z in ipairs(ns.TRAVEL_ZONES) do
		if z[side] then
			local name = z.name
			-- the name in the game's language: the search compares with that one
			if C_Map and C_Map.GetMapInfo then
				local ok2, info = pcall(C_Map.GetMapInfo, z.map)
				name = ok2 and type(info) == "table" and plainText(info.name) or name
			end
			list[#list + 1] = { map = z.map, name = name, places = z[side] }
		end
	end
	-- the side is not known for a moment at login: asked again then
	if ok and faction then zones = list end
	return withInn(list)
end

-- A zone by what the player typed: the whole name, else the start of one, else any part of it.
function Travel.findZone(text)
	local want = tostring(text or ""):lower():match("^%s*(.-)%s*$")
	if want == "" then return nil end
	local starts, part
	for _, z in ipairs(Travel.zones()) do
		local name = z.name:lower()
		if name == want then return z end
		local at = name:find(want, 1, true)
		if at == 1 then starts = starts or z elseif at then part = part or z end
		for _, p in ipairs(z.places) do
			if p:lower():find(want, 1, true) == 1 then starts = starts or z end
		end
	end
	return starts or part
end

-- ---------------------------------------------------------------------------------------------
-- The search

-- Seconds until the next search may go out (0: now).
function Travel.searchWait() return ns.Who.wait() end
function Travel.searching() return ns.Who.is(pending) end

-- Searches one zone. Called from a click or a typed command only: the game lets an addon search only then.
-- zone: an entry of Travel.zones(), or { name = } for one typed by hand.
function Travel.search(zone)
	if not (Travel.available() and zone and zone.name) then return false end
	if not ns.Who.available() then return false end
	if ns.Who.busy() or Travel.searchWait() > 0 then
		Travel.note = string.format(L("Yeni arama için %d sn bekle.", "Wait %d s before the next search."), math.max(1, Travel.searchWait()))
		Core.changed()
		return false
	end
	Travel.zone, Travel.rows, Travel.total, Travel.note, Travel.away = zone, {}, nil, nil, nil
	store().zone = zone.name
	local function say(text) Travel.note = text; Core.changed() end
	pending = { zone = zone, text = (plainText(WHO_TAG_ZONE) or "z-") .. '"' .. zone.name .. '"', map = zone.map, done = Travel.onWho,
		onLate = function() say(L("Oyundan cevap gelmedi. Biraz sonra yeniden dene.", "The game gave no answer. Try again in a moment.")) end,
		dropped = function() say(L("Başka bir oyuncu araması yapıldı, bu arama bırakıldı.", "Another player search was made, this one was dropped.")) end,
		cooldown = function(secs) say(string.format(L("Yeni arama için %d sn bekle.", "Wait %d s before the next search."), secs)) end }
	local ok, err = ns.Who.start(pending)
	if not ok then
		say(L("Arama gönderilemedi: ", "The search could not be sent: ") .. tostring(err))
		return false
	end
	Core.changed()
	return true
end

-- On the game's own ignore list: not shown and not whispered.
local function gameIgnores(name)
	local fn = C_FriendList and C_FriendList.IsIgnored or IsIgnored
	if not (fn and name) then return false end
	local ok, yes = pcall(fn, name)
	return ok and not secret(yes) and yes == true
end

-- Off the list of players found, for good: they said no (Core.saidNo knows them from then on).
local function drop(key)
	for i = #Travel.rows, 1, -1 do
		if Travel.rows[i].key == key then
			if Travel.rows[i].inn and Travel.inns then Travel.inns = Travel.inns - 1 end
			table.remove(Travel.rows, i)
		end
	end
	for i = #active, 1, -1 do if active[i].key == key then table.remove(active, i) end end
end

-- The answer to our search.
function Travel.onWho(found, total, n)
	local p = pending
	local db = Core.db()
	local inns = {}
	for _, place in ipairs(p.zone.places or {}) do
		if not Travel.placeOff(p.zone.name, place) then inns[place:lower()] = true end
	end
	local inTown, others, seen = {}, {}, {}
	for _, info in ipairs(found) do
		local name = plainText(info.fullName)
		local key = name and lib.keyOf(name)
		if key and not seen[key] and not lib.isMe(name) and not db.ignore[key] and not Core.isBlacklisted(key)
			and not Core.saidNo(key) and not gameIgnores(name) then
			seen[key] = true
			local area = plainText(info.area)
			local row = { name = name, key = key, first = lib.firstOf(key), short = lib.plain(name) or name,
				level = not secret(info.level) and tonumber(info.level) or nil, class = plainText(info.classStr),
				classFile = plainText(info.filename), race = plainText(info.raceStr), guild = plainText(info.fullGuildName),
				area = area, inn = area ~= nil and inns[area:lower()] or false, zone = p.zone.name }
			local list = row.inn and inTown or others
			list[#list + 1] = row
		end
	end
	Travel.zone, Travel.inns, Travel.total = p.zone, #inTown, total
	Travel.capped = n >= WHO_CAP - 1
	-- only a player in an inn town is listed: the scroll does not reach the others, they are only counted
	Travel.away = #others
	Travel.rows, Travel.note = inTown, nil
	Core.log(string.format(L("Arama cevabı: %s, %d oyuncu, %d tanesi han olan yerde", "Search answer: %s, %d players, %d in an inn town"),
		p.zone.name, #inTown + #others, Travel.inns))
	Core.changed()
end

-- ---------------------------------------------------------------------------------------------
-- The whisper

-- Where the player is, for {place}: "Camp Mojache in Feralas", or "an inn in Feralas" when they are not in a town we
-- know an inn of.
function Travel.placeOf(row)
	local zone = row.zone or (Travel.zone and Travel.zone.name) or "?"
	if row.inn and row.area then return row.area .. " in " .. zone end
	return "an inn in " .. zone
end

function Travel.askText(row)
	return Core.fill(Core.text("travelAsk"), row, { place = Travel.placeOf(row), zone = row.zone })
end

local function findAsked(name)
	local key = lib.keyOf(name)
	if not key then return nil end
	for _, a in ipairs(active) do if a.key == key then return a end end
	local first = lib.firstOf(key)
	for _, a in ipairs(active) do
		-- the first name alone, where the game leaves the surname or the realm out
		if a.first == first and (key == first or a.key == first) then return a end
	end
	return nil
end
Travel.findAsked = findAsked

local function prune()
	for i = #active, 1, -1 do
		local a = active[i]
		if not a.unit and GetTime() - a.at > ASK_KEEP then table.remove(active, i) end
	end
end

-- Minutes until this player may be asked again, or nil when they may be asked now.
function Travel.askedAgo(key)
	local at = tonumber(store().asked[key])
	if not at then return nil end
	local ago = clock() - at
	if ago < 0 or ago >= ASK_AGAIN then return nil end
	return math.ceil((ASK_AGAIN - ago) / 60), math.floor(ago / 60)
end

-- How many players were asked within the last hour, and the minutes until the first of them is an hour ago.
function Travel.askedInHour()
	local n, first = 0, nil
	for _, at in pairs(store().asked) do
		local ago = tonumber(at) and clock() - at
		if ago and ago >= 0 and ago < ASK_AGAIN then
			n = n + 1
			first = math.max(first or 0, ago)
		end
	end
	return n, first and math.ceil((ASK_AGAIN - first) / 60) or 0
end

-- Why this player cannot be asked now, or nil.
function Travel.whyNot(row)
	if Core.scrollCount() == 0 then return string.format(L("Çantada %s yok.", "No %s in the bags."), ns.SCROLL_NAME) end
	if lib.inGroup() then
		return L("Bir gruptasın: seni davet edemezler. Önce gruptan çık.", "You are in a group, so nobody can invite you. Leave it first.")
	end
	if row.key ~= "" and (Core.saidNo(row.key) or gameIgnores(row.name)) then
		return string.format(L("%s istemediğini söyledi, yeniden sorulmaz.", "%s does not want it and is not asked again."), row.short)
	end
	local left = Travel.askedAgo(row.key)
	if left then return string.format(L("%s zaten soruldu. %d dk sonra yeniden sorulabilir.", "%s was asked already. You can ask again in %d min."), row.short, left) end
	local n, wait = Travel.askedInHour()
	if n >= HOUR_MAX then
		return string.format(L("Bir saatte en çok %d oyuncuya sorulur. Sıradaki %d dk sonra.", "At most %d players are asked in an hour. The next one in %d min."), HOUR_MAX, wait)
	end
	local pause = math.ceil(ASK_PAUSE - (GetTime() - lastAsk))
	if pause > 0 then return string.format(L("Sonraki fısıltı için %d sn bekle.", "Wait %d s before the next whisper."), pause) end
	if lib.chatLocked() then return L("Oyun şu an eklentilerin fısıltı atmasına izin vermiyor.", "The game does not let addons whisper right now.") end
	return nil
end

-- One click, one whisper, to one player.
function Travel.ask(row)
	if not (row and row.key) then return false end
	local why = Travel.whyNot(row)
	local text = not why and Travel.askText(row) or nil
	if text == "" then why = L("Fısıltı metni boş.", "The whisper text is empty.") end
	if why then
		Travel.note = why
		Core.changed()
		return false
	end
	lastAsk = GetTime()
	store().asked[row.key] = clock()
	prune()
	active[#active + 1] = { key = row.key, first = row.first, name = row.name, short = row.short, zone = row.zone, area = row.area,
		inn = row.inn, at = GetTime() }
	here = nil
	Core.log(L("Davet istendi: ", "Asked for an invite: ") .. row.short .. " (" .. tostring(row.area or row.zone) .. ")")
	lib.queueChat(text, "WHISPER", row.name, true)
	Core.nextText("travelAsk")
	Travel.note = string.format(L("%s oyuncusuna soruldu. Davet gelince kabul et, sonra tuşa bas.",
		"%s was asked. Accept the invite when it comes, then press your key."), row.short)
	Core.changed()
	return true
end

-- Who we asked a short while ago: what they whisper back is an answer ("sure, inv"), not a request of a customer.
function Travel.expects(name)
	if #active == 0 then return false end
	prune()
	return findAsked(name) ~= nil
end

-- A no to our whisper: "stop" and the like (the parser's list), and how one turns down a favour. A soft one ("sorry")
-- counts unless the line agrees to something too ("sorry was afk, inv sent"); "i dont know how" is no no.
local NO_HARD = { "cant", "can't", "can t", "cannot", "can not", "wont", "won't", "nty", "no thanks", "no thx", "no ty", "no thank you", "not interested", "rather not", "leave me", "reported", "reporting",
	"dont want", "don't want", "dont whisper", "don't whisper", "dont message", "don't message", "dont msg", "don't msg", "dont pm", "don't pm", "hayir", "istemiyorum" }
local NO_SOFT = { "sorry", "srry", "sry", "busy", "not now", "not really", "pass", "no", "nah", "nope", "yok" }
local YES = { "inv sent", "invite sent", "sent inv", "sent invite", "invited", "inviting", "sure", "yes", "yeah", "yep", "np", "no problem", "no prob", "no worries", "coming" }
-- These agree only in a line that is no plain no: not "no im ok", "nvm ok", "ok no", "not going to inv". Unsure is a no.
local MAYBE = { "inv", "invite", "sec" }
local function maybe(t, any)
	local first, last = t:match("^ (%S+)"), t:match("(%S+) $")
	for _, w in ipairs({ "no", "nah", "nope", "nvm", "nevermind" }) do if first == w or last == w then return false end end
	if t:find(" not .*inv") or t:find(" no inv") then return false end
	return first == "ok" or first == "okay" or first == "k" or any(MAYBE)
end
local function saysNo(text)
	local no, angry = ns.Parser.refuses(text)
	if angry then return true end
	local t = " " .. text:lower():gsub("ı", "i"):gsub("İ", "i"):gsub("[^%w']+", " ") .. " "
	t = t:gsub(" not sure ", " not "):gsub(" not coming ", " not "):gsub("^ +", " "):gsub(" +$", " ")
	-- "busy, invited my friend already": not us
	t = t:gsub(" invit%a+ (%a+)", function(w) return (w == "my" or w == "a" or w == "another" or w == "someone" or w == "somebody") and " " or nil end)
	local function any(list)
		for _, w in ipairs(list) do if t:find(" " .. w .. " ", 1, true) then return true end end
		return false
	end
	if any(NO_HARD) then return not (t:find(" inv me ", 1, true) or t:find(" invite me ", 1, true)) end
	return (no or any(NO_SOFT)) and not any(YES) and not maybe(t, any)
end

function Travel.onWhisper(text, sender)
	if type(text) ~= "string" or secret(text) then return end
	-- asked within the hour counts too: the answer may come late, or after a /reload
	local key = lib.keyOf(sender)
	if #active == 0 and not (key and Travel.askedAgo(key)) then return end
	prune()
	local a = findAsked(sender)
	if saysNo(text) and not (a and a.unit) and (a or key and Travel.askedAgo(key)) then
		key = a and a.key or key
		Core.hold(key, "refused")
		drop(key)
		Travel.note = string.format(L("%s istemiyor, yeniden sorulmaz.", "%s does not want it and is not asked again."), a and a.short or lib.plain(sender) or key)
		Core.changed()
		return
	end
	if not a then return end
	a.reply = text
	Core.alert(a.short .. ": " .. text:sub(1, 80))
	Core.changed()
end

-- They said yes but do not know how to invite, or are too busy to: we invite them. Only after an answer, so nobody
-- gets an invite out of the blue.
function Travel.invite(key)
	local a = findAsked(key)
	local fn = (C_PartyInfo and C_PartyInfo.InviteUnit) or InviteUnit
	if not (a and a.reply and fn) or (a.invitedAt and GetTime() - a.invitedAt < INVITE_AGAIN) then return false end
	Core.log(L("Davet: InviteUnit ", "Invite: InviteUnit ") .. tostring(a.name))
	a.at = GetTime()
	a.invitedAt = a.at
	local ok = pcall(fn, a.name)
	Core.changed()
	return ok
end

-- Our invite (Travel.invite) was declined: nothing more goes to them.
function Travel.onDeclined(who)
	local a = findAsked(who)
	if a and a.invitedAt then drop(a.key) end
end

function Travel.onInvite(name)
	if #active == 0 or type(name) ~= "string" then return end
	local a = findAsked(name)
	if not a then return end
	a.at = GetTime()
	local line = string.format(L("%s seni davet etti: kabul et, sonra tuşa bas", "%s invited you: accept, then press your key"), a.short)
	Core.alert(line)
	ns.Print(line)
	Travel.note = line
	Core.changed()
end

local notFound
function Travel.onSystem(text)
	if #active == 0 then return end
	notFound = notFound or Core.systemPattern(ERR_CHAT_PLAYER_NOT_FOUND_S or "No player named '%s' is currently playing.")
	local who = notFound and text:match(notFound)
	local a = who and findAsked(who)
	if not a then return end
	for i = #active, 1, -1 do if active[i] == a then table.remove(active, i) end end
	Travel.note = string.format(L("%s çevrimiçi değil, başka birine sor.", "%s is not online, ask someone else."), a.short)
	Core.changed()
end

-- ---------------------------------------------------------------------------------------------
-- The scroll. It does not move us by itself: its cast asks "accept the summon?" (CONFIRM_SUMMON), and the trip starts
-- with the yes. The one-key button gives that yes too, for a stuck customer as well as for a journey. A target who is
-- not resting: the cast ends as usual, "Invalid target" comes, and the scroll stays in the bags.

function Travel.onSpell(spellId)
	if secret(spellId) or spellId ~= ns.SCROLL_SPELL then return end
	castAt = GetTime()
	Core.changed()
	C_Timer.After(SETTLE + 0.1, Core.changed)
end

-- From the click on the one-key button, when it used the scroll on a player (own: for a journey of ours).
-- host: the key of the player we asked, for a journey of ours.
function Travel.pressed(own, host)
	pressAt, journey, aimed = GetTime(), own and true or false, nil
	for _, a in ipairs(active) do if host and a.key == host then aimed = a end end
end

-- The game's own popup greys its Accept button out then: a yes is lost, and the summon with it.
local function cannotTeleport()
	if InCombatLockdown and InCombatLockdown() then return true end
	if not PlayerCanTeleport then return false end
	local ok, can = pcall(PlayerCanTeleport)
	return ok and not secret(can) and can == false
end

function Travel.onSummon()
	-- a warlock's is the player's to answer. The press counts too: the question may come before the cast's own event
	if GetTime() - castAt > 10 and GetTime() - pressAt > 10 then return end
	local left
	if C_SummonInfo and C_SummonInfo.GetSummonConfirmTimeLeft then
		local ok, secs = pcall(C_SummonInfo.GetSummonConfirmTimeLeft)
		left = ok and not secret(secs) and tonumber(secs) or nil
	end
	summon = GetTime() + ((left and left > 0) and left or 120)
	Core.changed()
end

function Travel.onSummonOver()
	summon = nil
	Core.changed()
end

-- From the click on the one-key button.
function Travel.acceptSummon()
	if not summon or cannotTeleport() then return end
	summon, landed, accepted = nil, nil, GetTime()
	hold(5, L("Işınlanıyorsun...", "Teleporting..."))
	local fn = C_SummonInfo and C_SummonInfo.ConfirmSummon
	Core.log(L("Işınlanmayı kabul et: ConfirmSummon", "Accept the teleport: ConfirmSummon"))
	if fn and pcall(fn) and StaticPopup_Hide then pcall(StaticPopup_Hide, "CONFIRM_SUMMON") end
	Core.changed()
end

-- The loading screen of the trip is over. A yes given in the game's own popup is told by nothing else.
function Travel.onLanded()
	if journey and (summon or accepted and GetTime() - accepted < 60) then landed = GetTime() end
	summon, accepted, holdUntil = nil, nil, 0
	Core.changed()
end

-- A red line of the game: the target does not rest.
function Travel.onError(text)
	if GetTime() - castAt > SETTLE then return end
	if text ~= plainText(SPELL_FAILED_BAD_TARGETS) and not text:lower():find("invalid target", 1, true) then return end
	castAt = -1000
	Travel.note = L("Scroll çalışmadı: karşıdaki oyuncu hanın içinde durmalı. Scroll harcanmadı.",
		"The scroll did not work: the other player has to stand inside the inn. No scroll was used.")
	ns.Print(Travel.note)
	local a = journey and aimed
	aimed = nil
	if learn(a, false) then
		Travel.note = string.format(L("Scroll %s içinde iki oyuncuya ulaşmadı: orada sayılan bir han yok gibi. Oradaki oyuncular artık listelenmiyor.",
			"The scroll did not reach two players in %s: it seems to have no inn that counts. Its players are not listed any more."), a.area)
		Core.log(Travel.note)
		ns.Print(Travel.note)
	end
	Core.changed()
end

-- The Cozy Sleeping Bag counts as resting, but the scroll is refused on it.
local function inSleepingBag()
	local fn = C_UnitAuras and C_UnitAuras.GetPlayerAuraBySpellID
	local ok, aura = pcall(fn or function() end, ns.SLEEPING_BAG_AURA)
	return ok and aura ~= nil
end

-- ---------------------------------------------------------------------------------------------
-- The one-key button's step while we are in a group with a player we asked

-- Is this group member the one we asked, or went to? Not a customer of our portals unless they ask for one.
function Travel.isHost(key)
	if here and here.key == key then return true end
	for _, a in ipairs(active) do if a.key == key then return true end end
	return false
end

-- The group member we asked. Forever's names have a surname, and a customer may share the first name: the first name
-- alone counts only where the game gives no second one.
local function unitOf(a)
	local u = Core.unitFor({ key = a.key, first = false })
	if u then return u end
	u = Core.unitFor(a)
	if not u then return nil end
	local ok, _, second = pcall(UnitName, u)
	return not (ok and plainText(second)) and u or nil
end

-- Are we with them? In the same zone is not enough: from Ratchet to the Crossroads the scroll still saves the walk.
-- After the scroll's loading screen the zone is enough (they may stand on another layer, out of sight).
local function with(a)
	if landed and GetTime() - landed < 60 and Core.isNear(a) then return true end
	if not UnitIsVisible then return Core.isNear(a) end
	local ok, seen = pcall(UnitIsVisible, a.unit)
	return ok and not secret(seen) and seen and true or false
end

-- Somebody in the queue is a customer now, whatever we asked them before.
local function isCustomer(key)
	for _, e in ipairs(Core.queue) do if e.key == key then return true end end
	return false
end

local function arrived(a)
	landed = nil
	learn(a, true) -- the town has an inn the scroll counts
	here = { key = a.key, first = a.first, short = a.short, name = a.name, at = GetTime() }
	active = {} -- a later invite from another one is not needed any more
	Core.log(L("Yanına varıldı: ", "Arrived at: ") .. a.short)
	Travel.note = string.format(L("%s oyuncusunun yanındasın.", "You are with %s."), a.short)
	local thanks = Core.takeText("travelThanks")
	if thanks ~= "" then lib.queueChat(Core.fill(thanks, a), "WHISPER", a.name, true) end
end

-- The next action (see Core.nextAction), or nil when there is nothing to do for a journey.
function Travel.step()
	if not Travel.available() then return nil end
	if summon and GetTime() >= summon then summon = nil end
	if summon and cannotTeleport() then
		return { kind = "idle", travel = true, icon = Core.scrollIcon(), text = L("Işınlanma bekliyor: şu an kabul edilemez", "The teleport waits: it cannot be accepted right now") }
	end
	if summon then
		return { kind = "summon", travel = true, icon = Core.scrollIcon(), text = L("Işınlanmayı kabul et", "Accept the teleport") }
	end
	if GetTime() < holdUntil then return { kind = "idle", travel = true, icon = Core.scrollIcon(), text = holdText } end
	-- the cast is done and its question (or its refusal) is on the way: a press now would use a second scroll
	if GetTime() - castAt < SETTLE then
		return { kind = "idle", travel = true, icon = Core.scrollIcon(), text = L("Scroll kullanıldı, oyunun cevabı bekleniyor", "Scroll used, waiting for the game's answer") }
	end
	if #active == 0 and not here then return nil end
	if not lib.inGroup() then
		here = nil
		for _, a in ipairs(active) do a.unit = nil end
		return nil
	end
	prune()
	for _, a in ipairs(active) do
		a.unit = not isCustomer(a.key) and unitOf(a) or nil
		if a.unit then
			if with(a) then arrived(a) break end
			local zone = Core.zoneOf(a.unit)
			zone = plainText(zone) or a.zone or "?"
			local count = Core.scrollCount()
			if count == 0 then
				return { kind = "idle", travel = true, icon = ns.ICON_SCROLL,
					text = string.format(L("Çantada %s yok (%s, %s)", "No %s in the bags (%s, %s)"), ns.SCROLL_NAME, a.short, zone) }
			elseif not Core.resting() then
				return { kind = "idle", travel = true, icon = ns.ICON_SCROLL,
					text = string.format(L("Scroll için hana gir (%s, %s)", "Go into an inn for the scroll (%s, %s)"), a.short, zone) }
			end
			if inSleepingBag() then
				return { kind = "idle", travel = true, icon = ns.ICON_SCROLL,
					text = L("Scroll için uyku tulumundan kalk, hana gir", "Leave the sleeping bag and go into an inn for the scroll") }
			end
			return { kind = "item", travel = true, host = a.key, item = lib.namedItem(ns.SCROLL_NAME), unit = a.unit, icon = Core.scrollIcon(),
				text = string.format(L("Yanına git: %s (%s)  [scroll %d]", "Go to: %s (%s)  [scroll %d]"), a.short, zone, count) }
		end
	end
	-- we are there: the invite was for a moment, so the next press leaves their group. Not while a customer is in it.
	if here and GetTime() - here.at < LEAVE_FOR and unitOf(here) then
		for _, e in ipairs(Core.queue) do if e.state == "grouped" then return nil end end
		return { kind = "leave", travel = true, icon = ns.ICON_KICK, text = L("Gruptan çık: ", "Leave the group: ") .. here.short }
	end
	return nil
end

-- From the click on the one-key button.
function Travel.leave()
	if not here then return end
	hold(1, L("Gruptan çıkıldı", "Left the group"))
	local fn = (C_PartyInfo and C_PartyInfo.LeaveParty) or LeaveParty
	Core.log(L("Gruptan çık: LeaveParty", "Leave the group: LeaveParty"))
	here = nil
	if fn then pcall(fn) end
	Core.changed()
end

-- What the row's button does now: "ask", "invite" (they answered), or "asked" (nothing to do but wait).
function Travel.rowState(row)
	local a = findAsked(row.key)
	if a and a.reply then
		return a.invitedAt and GetTime() - a.invitedAt < INVITE_AGAIN and "invited" or "invite", a.reply
	end
	local left, ago = Travel.askedAgo(row.key)
	if left then return "asked", ago end
	return "ask"
end

-- At login: names asked more than an hour ago are forgotten.
function Travel.init()
	if not Travel.available() then
		Core.db().refused = nil -- who said no is kept for journeys only (Core.hold): until 0.5.13 here too, for nothing
		return
	end
	-- the item by its ID: its name is another one on a client in another language
	local db = Core.db()
	if type(db.items) ~= "table" then db.items = {} end
	if not tonumber(db.items[ns.SCROLL_NAME]) then db.items[ns.SCROLL_NAME] = ns.SCROLL_ITEM end
	local asked = store().asked
	for key, at in pairs(asked) do
		if not tonumber(at) or clock() - at >= ASK_AGAIN or at > clock() then asked[key] = nil end
	end
end

if Travel.available() then
	Core.on("CONFIRM_SUMMON", Travel.onSummon)
	Core.on("CANCEL_SUMMON", Travel.onSummonOver)
	Core.on("LOADING_SCREEN_DISABLED", Travel.onLanded)
end
