local ADDON, ns = ...
local L = ns.L
local Core = ns.Core
local lib = Core.lib
local P = ns.Parser
local Who = ns.Who

-- Is the customer in our city? Trade is shared by the capitals, and most who ask there do not say where they are. By
-- default they are invited at once, as other mages do. Two choices find out first: db.askFirst asks in one whisper ("I'm
-- in Orgrimmar, are you here too?") and invites on a yes, db.sameCity looks them up with /who from the one-key button.
-- The settings page shows one choice of four (Ask.MODES), so never both.
-- On the row: here (the city, ours at that time, they are in), asked (GetTime() of the question), askedCity, looking (the /who under way),
-- looked ("unknown": /who could not tell; lookedIn: our city then), lookedAway ({ at, city, name }: /who found them elsewhere).
local Ask = {}
ns.Ask = Ask

local GAP = 4           -- seconds between two questions
local FRESH = 120       -- an older request is not asked about by itself
local ANSWER = 15       -- seconds the key waits for an answer before it offers the invite
local ANSWER_KEEP = 300 -- how long a "yes" is still taken as the answer
local AWAY_KEEP = 300   -- how long the place /who gave counts
local lastAsk = -1000

local function now() return GetTime() end
local function secret(v) return issecretvalue and issecretvalue(v) or false end
local function plainText(v) return not secret(v) and type(v) == "string" and v ~= "" and v or nil end

-- The invite choice: at once, after a whisper, after a look with /who (a press each), or every invite with the key.
Ask.MODES = { now = { true, false, false }, ask = { true, true, false }, who = { true, false, true }, key = { false, false, false } }
function Ask.mode()
	local db = Core.db()
	return not db.autoInvite and "key" or db.sameCity and "who" or db.askFirst and "ask" or "now"
end
function Ask.setMode(mode)
	local db, m = Core.db(), Ask.MODES[mode]
	db.autoInvite, db.askFirst, db.sameCity = m[1], m[2], m[3]
end

local function inQueue(e)
	for _, o in ipairs(Core.queue) do if o == e then return true end end
	return false
end

local function questionText() return type(Core.db().msg.askPlace) == "string" and Core.db().msg.askPlace ~= "" end

-- In our city, as far as we know: not once we went to another one.
function Ask.isHere(e) return e.here ~= nil and e.here == Core.placeName() end

-- Is their place still to be found out before an invite goes out by itself? (Never when all are invited at once.) Where they
-- cannot be asked (whispers off, no text) the invite is on the key.
function Ask.unknownPlace(e)
	local db = Core.db()
	if Ask.isHere(e) or e.remote then return false end
	return db.sameCity and Who.available() or db.askFirst or false
end
local function needsLook(e)
	return Core.db().sameCity and Who.available() and not (Ask.isHere(e) or e.remote or e.looked and e.lookedIn == Core.placeName()) or false
end

-- May this row be asked by itself? Not who said where they are, or that they are stuck, nor one the mage should decide
-- on (Core.held, a request read by the player's own words), nor twice within half an hour.
local function askable(e)
	local db = Core.db()
	return db.enabled and db.askFirst and db.autoWhisper and questionText()
		and e.state == "new" and not (Ask.isHere(e) or e.asked or e.byHand or e.auto or e.remote or e.ownWord or e.looking)
		and e.askedAt and now() - e.askedAt <= FRESH and not (e.public and db.citiesOnly and not Core.inCity())
		and not Core.isAfk() and not lib.chatLocked() and lib.canInvite() and lib.roomLeft() > 0
		and not Core.held(e) and not Core.questioned(e.key) and Core.sentCount(e.key, "said") < Core.WHISPER_MAX or false
end

-- Once a second, and when a request comes in: the next question.
function Ask.tick()
	-- switched to "at once" while some waited: invited now, as they would have been
	for _, e in ipairs(Core.queue) do
		if e.placeWait and not e.looking and Core.db().autoInvite and not Ask.unknownPlace(e) then
			e.placeWait = nil
			if Core.db().enabled and e.state == "new" and e.askedAt and now() - e.askedAt <= FRESH and not Core.isAfk() and not Core.held(e)
				and not (e.public and Core.db().citiesOnly and not Core.inCity()) and not lib.chatLocked() then
				lib.invite(e, true)
				Core.changed()
			end
		end
	end
	if now() - lastAsk < GAP then return end
	for _, e in ipairs(Core.queue) do
		if askable(e) then
			lastAsk = now()
			e.asked, e.askedCity = now(), Core.placeName()
			Core.noteQuestion(e.key)
			Core.log(L("Şehri soruldu: ", "Asked for the city: ") .. tostring(e.short))
			lib.whisperT(e, "askPlace")
			Core.changed()
			return
		end
	end
end

-- The row of who answers our question in a whisper, or nil.
function Ask.waiting(sender)
	local e = Core.rowOf(sender)
	if e and e.asked and now() - e.asked <= ANSWER_KEEP and (e.state == "new" or e.state == "waiting") then return e end
	return nil
end

-- "yes", or "no" and the city they named; nil = neither, read as any other whisper.
function Ask.reads(e, text) return P.answersHere(text, Core.currentCity(), e.dest) end

-- They are not here: no invite by itself for half an hour, as for who says so unasked. The row keeps its Invite button.
function Ask.no(e, city)
	e.asked = nil
	Core.hold(e.key, "away", city)
end

-- They are here: invited from now on as who whispers "inv" is. Not once we have left the city ourselves.
function Ask.yes(e)
	if Core.placeName() ~= e.askedCity then
		Core.log(L("Sorduktan sonra şehir değişti, davet edilmedi: ", "The city changed since the question, not invited: ") .. tostring(e.short))
		e.asked = nil
		return false
	end
	e.here, e.auto, e.asked, e.lookedAway = Core.placeName(), true, nil, nil
	Core.log(L("Aynı şehirde olduğunu söyledi: ", "Said they are in the same city: ") .. tostring(e.short))
	return true
end

-- ---------------------------------------------------------------------------------------------
-- The look with /who. The answer names the city itself for nearly every player in it; its quarters with a name of their
-- own are in ns.CITY_AREAS (WoW Forever, Classic Era). Retail's cities have too many: an unknown name there is "unknown".

local function areaNames(code)
	local list, d = {}, ns.DEST[code]
	if not d then return list end
	list[d.name:lower()] = true
	local ok, info = pcall(C_Map and C_Map.GetMapInfo or function() end, d.map)
	local name = ok and type(info) == "table" and plainText(info.name)
	if name then list[name:lower()] = true end
	for _, id in ipairs(ns.CITY_AREAS and ns.CITY_AREAS[code] or {}) do
		local ok2, area = pcall(C_Map and C_Map.GetAreaInfo or function() end, id)
		if ok2 and plainText(area) then list[area:lower()] = true end
	end
	return list
end

-- "here", or "away" and the city's code, or nil (not clear)
function Ask.placeOfArea(area)
	area = plainText(area)
	if not area then return nil end
	local low, here = area:lower(), Core.currentCity()
	if here and areaNames(here)[low] then return "here" end
	for _, fn in ipairs({ GetRealZoneText or false, GetSubZoneText or false }) do
		local ok, z = pcall(fn or function() end)
		if ok and plainText(z) and z:lower() == low then return "here" end
	end
	for _, code in ipairs(ns.DEST_ORDER) do
		if code ~= here and areaNames(code)[low] then return "away", code end
	end
	if ns.CITY_AREAS then return "away" end
	return nil
end

-- The player's line in the answer: the search finds parts of names too.
local function find(list, e)
	local same, short, n = nil, nil, 0
	for _, info in ipairs(list) do
		local key = lib.keyOf(info.fullName)
		if key == e.key then same = info end
		if key and lib.firstOf(key) == e.first and (key == e.first or e.key == e.first) then short, n = info, n + 1 end
	end
	return same or (n == 1 and short) or nil
end

-- From the click on the one-key button. Found here: invited, or with "auto-invite" off the next press does it.
function Ask.look(e)
	if not (inQueue(e) and needsLook(e)) then return end
	local city = Core.placeName()
	local job = { text = (plainText(WHO_TAG_NAME) or "n-") .. '"' .. (e.name:match("^[^%-]+") or e.name) .. '"' }
	local function over(looked)
		if e.looking == job then e.looking = nil end
		e.looked, e.lookedIn = looked, city
		Core.changed()
	end
	job.done = function(list)
		local info = find(list, e)
		local place, code
		if info and city == Core.placeName() then place, code = Ask.placeOfArea(info.area) end
		if place == "here" then
			e.here = city
			Core.log(L("/who: aynı şehirde: ", "/who: in the same city: ") .. tostring(e.short))
		elseif place == "away" then
			e.lookedAway = { at = now(), city = code, name = code and ns.DEST[code].name or info.area }
			Core.log(L("/who: başka yerde: ", "/who: somewhere else: ") .. tostring(e.short) .. " (" .. tostring(e.lookedAway.name) .. ")")
		else
			Core.log(L("/who: yeri bulunamadı: ", "/who: place not found: ") .. tostring(e.short))
		end
		over(place or "unknown")
		if place == "here" and inQueue(e) and Core.db().enabled and not Core.isAfk() and (e.state == "new" or e.state == "waiting") then
			lib.invite(e, true)
			Core.changed()
		end
	end
	job.onLate = function() over("unknown") end
	job.dropped = function() over(nil) end
	job.cooldown = function() over(nil) end
	e.looking = job
	local ok, failed = Who.start(job)
	if not ok then over(failed and "unknown" or nil) end -- the game refused: not tried again for them, the key invites
	Core.changed()
end

-- /who found them elsewhere a short while ago: Core.held takes it as said by them.
function Ask.elsewhere(e)
	local a = e.lookedAway
	if not a then return nil end
	if now() - a.at < AWAY_KEEP and a.city ~= (Core.currentCity() or false) then return a end
	e.lookedAway, e.looked = nil, nil -- looked up anew
	return nil
end

-- What the one-key button does for this row instead of the invite: an action, false (nothing now), or nil (the invite).
function Ask.step(e)
	if e.looking then return false end
	if needsLook(e) then
		if Who.busy() or Who.wait() > 0 then return false end
		return { kind = "who", entry = e, icon = ns.ICON_WHO, text = L("Şehrine bak: ", "Look up the city: ") .. e.short }
	end
	if e.asked and now() - e.asked < ANSWER then return false end
	if askable(e) then return false end
	return nil
end

-- For the bar, when nothing else is to do.
function Ask.waitText()
	for _, e in ipairs(Core.queue) do
		if e.state == "new" then
			if e.looking then return L("Şehrine bakılıyor: ", "Looking up the city: ") .. e.short end
			if e.asked and now() - e.asked < ANSWER then return L("Şehri soruldu, cevap bekleniyor: ", "Asked for the city, waiting: ") .. e.short end
			if needsLook(e) and Who.wait() > 0 and not Core.held(e) then
				return string.format(L("Şehrine bak: %s (%d sn)", "Look up the city: %s (%d s)"), e.short, Who.wait())
			end
		end
	end
	return nil
end

-- For the queue's status column, or nil.
function Ask.stateText(e)
	if e.looking then return L("Şehrine bakılıyor", "Looking up") end
	if Ask.isHere(e) then return L("Aynı şehirde", "In your city") end
	if e.asked then return now() - e.asked < ANSWER_KEEP and L("Şehri soruldu", "Asked: city?") or nil end
	if e.looked == "unknown" then return L("Yeri bilinmiyor", "Place unknown") end
	return nil
end
