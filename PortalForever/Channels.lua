local ADDON, ns = ...

-- Which chat channel a line came from, without reading its name.
--
-- The game numbers its own zone channels and puts that number into every CHAT_MSG_CHANNEL line (argument 7,
-- zoneChannelID). The number is the same in every language and does not move when a channel is joined or left, so the
-- listener never has to know that a channel is called "General", "Общий" or "Genel". The old code matched the name
-- against English words, which is why chat stayed silent on a client that is not English.
--
-- Where the numbers come from: the client itself (C_ChatInfo.GetChannelInfoFromIdentifier, keyed by the name the client
-- shows), read fresh every time, never cached across a channel join. Only General and Trade are given a meaning here;
-- every other numbered channel lands in "other", which is what the settings call "Services, LookingForGroup, World and
-- similar channels". The whole table is written to the log at login, so a build that numbers them differently is
-- visible at once (/pf channels), and /pf zone <n> <kind> pins a number by hand.
local C = {}
ns.Channels = C

local db
function C.setDB(saved) db = saved end

-- zoneChannelID -> kind. 1 (General) and 2 (Trade) are the client's own numbering (the same numbers the player types
-- as /1 and /2); db.zoneKinds overrules them, /pf zone <n> <kind> writes it.
C.kindByZone = { [1] = "general", [2] = "trade" }
local DEFAULT_ZONE = { [1] = "general", [2] = "trade" }

-- The advert target may hold one of these instead of a channel name.
C.KINDS = { general = true, trade = true }

-- Player-made channels public enough to answer in. A custom channel has no number at all (zoneChannelID is 0), so a
-- name is the only key there; the names are matched against the spelling this client uses, never a word we invented.
local CUSTOM_PUBLIC = { "services", "lookingforgroup", "looking for group", "world", "lfg" }
local CUSTOM_SKIP = { "magetaxi" } -- the mage taxi network's own channel: adverts and answers there are spam

local function maxChannels()
	local c = Constants and Constants.ChatFrameConstants
	return (c and (c.MaxChatChannels or c.MaxChatWindows)) or 20
end

-- Lower case for matching, byte-safe. string.lower folds ASCII only (in a C locale a Cyrillic name stays "Общий"),
-- so a name the player picked would silently never match itself. Folding both sides here keeps every later
-- comparison honest, in any language.
local function fold(s)
	s = tostring(s or ""):lower()
	s = s:gsub("\208([\144-\159])", function(c) return "\208" .. string.char(c:byte() + 32) end) -- А..П -> а..п
	s = s:gsub("\208([\160-\175])", function(c) return "\209" .. string.char(c:byte() - 32) end) -- Р..Я -> р..я
	s = s:gsub("\208\129", "\209\145")                                                          -- Ё -> ё
	return s
end
C.fold = fold

-- True for a channel we never read or advertise in.
function C.skipped(name)
	local n = fold(name)
	for i = 1, #CUSTOM_SKIP do
		if n:find(CUSTOM_SKIP[i], 1, true) then return true end
	end
	return false
end

-- The channels we are joined to, as the client reports them: { index, id, name, zone }.
-- id is the number SendChatMessage takes; zone is zoneChannelID (0 or nil for a player-made channel).
-- Read fresh every call: both numbers move when a channel is joined or left.
function C.list()
	local out = {}
	if not GetChannelName then return out end
	local info = C_ChatInfo and C_ChatInfo.GetChannelInfoFromIdentifier
	for i = 1, maxChannels() do
		local ok, id, name = pcall(GetChannelName, i)
		local secret = issecretvalue and (issecretvalue(id) or issecretvalue(name))
		if ok and not secret and type(id) == "number" and id > 0 and type(name) == "string" and name ~= ""
			and not C.skipped(name) then
			local zone
			if type(info) == "function" then
				local ok2, c = pcall(info, name)
				if ok2 and type(c) == "table" and type(c.zoneChannelID) == "number" then zone = c.zoneChannelID end
			end
			out[#out + 1] = { index = i, id = id, name = name, zone = zone }
		end
	end
	return out
end

-- The number -> kind table for this client and this zone.
function C.rebuild()
	local map = {}
	for zone, kind in pairs(DEFAULT_ZONE) do map[zone] = kind end
	for _, rec in ipairs(C.list()) do
		if type(rec.zone) == "number" and rec.zone > 0 and not map[rec.zone] then map[rec.zone] = "other" end
	end
	if db and type(db.zoneKinds) == "table" then
		for zone, kind in pairs(db.zoneKinds) do
			if type(zone) == "number" and type(kind) == "string" then map[zone] = kind end
		end
	end
	C.kindByZone = map
	return map
end

-- The kind of a line: "general", "trade", "other", or nil for a channel we do not answer in.
function C.kindOf(zone, name)
	if type(zone) == "number" and zone > 0 then return C.kindByZone[zone] or "other" end
	-- custom channel: no number, the name this client shows is the only key
	local n = fold(name)
	for i = 1, #CUSTOM_PUBLIC do
		if n:find(CUSTOM_PUBLIC[i], 1, true) then return "other" end
	end
	return nil
end

-- The number SendChatMessage takes for a zone channel of this kind, read from the live channel list.
function C.sendId(kind)
	for _, rec in ipairs(C.list()) do
		if C.kindOf(rec.zone, rec.name) == kind then return rec.id end
	end
	-- nothing was learned (a build without C_ChatInfo.GetChannelInfoFromIdentifier, or the channel is not joined yet):
	-- fall back to the English name, which is what this addon did before
	if C.KINDS[kind] then
		for _, rec in ipairs(C.list()) do
			if fold(rec.name):find(kind, 1, true) then return rec.id end
		end
	end
	return nil
end

-- A saved advert target: "zone:<n>" (a zone channel by its type number: survives a city change and a language
-- change), a kind ("trade"), a channel name (any language, as this client spells it) or a number.
function C.resolve(value)
	if type(value) == "number" and value > 0 then return value end
	local v = tostring(value or "")
	if v == "" then return nil end
	local zone = v:match("^zone:(%d+)$")
	if zone then
		for _, rec in ipairs(C.list()) do
			if rec.zone == tonumber(zone) then return rec.id end
		end
		return nil
	end
	if C.KINDS[v] then return C.sendId(v) end
	local want = fold(v)
	local list = C.list()
	for _, rec in ipairs(list) do if rec.name == v then return rec.id end end
	for _, rec in ipairs(list) do if fold(rec.name) == want then return rec.id end end
	for _, rec in ipairs(list) do if fold(rec.name):find(want, 1, true) then return rec.id end end
	return nil
end

-- What to show for a saved target: the channel's name when we are in it, else the setting itself.
function C.label(value)
	local zone = type(value) == "string" and value:match("^zone:(%d+)$")
	if zone then
		for _, rec in ipairs(C.list()) do
			if rec.zone == tonumber(zone) then return rec.name end
		end
	elseif C.KINDS[value] then
		local id = C.sendId(value)
		if id then
			for _, rec in ipairs(C.list()) do if rec.id == id then return rec.name end end
		end
	end
	return tostring(value)
end

-- One line per joined channel for the log and /pf channels.
function C.describe()
	local out = {}
	for _, rec in ipairs(C.list()) do
		out[#out + 1] = string.format("%d. id=%d zone=%s %s", rec.index, rec.id, tostring(rec.zone or 0), rec.name)
	end
	return out
end

-- Before 0.5.7 the advert target was the channel's name ("общий: штормград"), which changes with the city and the
-- language. A zone channel is stored by its type number now ("zone:46"), so it keeps meaning the same channel in every
-- city; a player-made channel has no number and keeps the name this client uses today.
function C.migrate()
	local v = db and db.adChannel
	if type(v) ~= "string" or v == "say" or v == "yell" or v:match("^zone:%d+$") then return end
	if C.KINDS[v] then
		local id = C.sendId(v)
		for _, rec in ipairs(C.list()) do
			if rec.id == id and type(rec.zone) == "number" and rec.zone > 0 then
				db.adChannel = "zone:" .. rec.zone
				return
			end
		end
		return
	end
	local want = fold(v)
	for _, rec in ipairs(C.list()) do
		if fold(rec.name):find(want, 1, true) then
			db.adChannel = (type(rec.zone) == "number" and rec.zone > 0) and ("zone:" .. rec.zone) or rec.name
			return
		end
	end
end
