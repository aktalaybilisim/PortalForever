local ADDON, ns = ...

-- Pure text rules: does a chat line ask for a portal, water or food? No game calls here.
local P = {}
ns.Parser = P

P.PUBLIC_MAX = 140 -- longer public lines are adverts or group posts, not requests

-- Words that show someone is asking.
local ASK_WORDS = {
	"wtb", "lf", "lfg", "need", "needs", "needed", "buy", "buying", "any", "anyone", "anybody", "someone", "somebody",
	"pls", "plz", "please", "pliz", "can", "could", "looking", "want", "wanna", "who", "where", "mage", "mages",
}
-- Words of a sale advert or a group search: the line is not a request for us.
local REJECT_WORDS = {
	"wts", "wtt", "selling", "sell", "sells", "offering", "lfm", "lf1m", "lf2m", "lf3m", "lf4m", "tank", "healer",
	"healers", "heals", "dps", "guild", "recruit", "recruiting", "whisper", "tips", "summon", "summons", "warlock",
}
-- "lock" (a warlock) rejects the line too, unless it is about a lock box ("lock box", "pick lock").
local PORT_WORDS = { "port", "ports", "portal", "portals", "porta", "prt", "tp", "teleport", "porting",
	-- common typos seen in chat ("WTB UC protal"); "prot" is left out, it is a protection tank in group searches
	"protal", "protals", "portl", "portla", "potal", "potals", "poral", "porals", "portall", "pportal", "prtl",
	"poratl", "poratls", "poratal", "portral", "potral", "prtal", "portaal" }
local MAGE_WORDS = { "mage", "mages", "conjured", "conj", "magefood", "magewater" }
local WATER_WORDS = { "water", "waters", "watter", "wather", "drink", "drinks", "mana water" }
-- retail: Conjure Refreshment makes one item that is food and drink (the Mana Bun); a mage table ("table") too
local FOOD_WORDS = { "food", "foods", "bread", "breads", "conjured food", "mage food", "magefood", "bun", "buns", "mana bun",
	"mana buns", "manabun", "manabuns", "refreshment", "refreshments", "cookie", "cookies", "table", "mage table", "mana cake" }
local SUPPLY_ASK = { "wtb", "need", "needs", "buy", "buying", "lf", "any", "anyone", "someone", "pls", "plz", "please",
	"can", "could" }
local INVITE_WORDS = { "inv", "invite", "invit", "inva", "invi", "inve", "invte" }
-- A player far away with no way back: the mage goes to them with Scroll of Liminal Passage and opens the portal there.
local STUCK_PHRASES = {
	"no hs", "no hearth", "no hearthstone", "hs on cd", "hs is on cd", "hs cd", "hs on cooldown", "hearth on cd",
	"hearth is on cd", "hearth cd", "hearthstone on cd", "hearth on cooldown", "hearthstone on cooldown", "without hs",
	"without hearth", "without hearthstone", "lost my hs", "lost my hearth",
}
-- Lockbox opening (the mage opens it with a scroll while it sits in the trade window).
local LOCKBOX_WORDS = { "lockbox", "lockboxes", "lock box", "lock boxes", "junkbox", "junkboxes", "lockpick", "lockpicking",
	"lock pick", "pick lock", "unlock", "unlocking", "locked box", "locked chest" }
local OPEN_BOX = { "open box", "open my box", "open a box", "open boxes", "open my boxes", "box open", "box opened", "boxes opened" }
local STUCK_WORDS ={ "stuck", "stucked", "trapped" }
local COME_PHRASES = { "come to me", "come here", "come get me", "come pick me", "pick me up", "can you come", "could you come" }

-- Lower case, links reduced to their text, everything but a-z and 0-9 turned into spaces, padded with spaces so whole
-- words can be found with a plain search. Explicit ranges, never %w: %w follows the machine's locale.
function P.normalize(message)
	local t = tostring(message or "")
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	t = t:gsub("|H.-|h(.-)|h", "%1")
	t = t:lower():gsub("[^a-z0-9]", " "):gsub(" +", " ")
	return " " .. t .. " "
end

local function hasWord(t, word)
	return t:find(" " .. word .. " ", 1, true) ~= nil
end
P.hasWord = hasWord

local function hasAny(t, list)
	for i = 1, #list do
		if hasWord(t, list[i]) then return true end
	end
	return false
end

-- A guarded short word ("if") counts only beside a portal word, after "to", or as almost the whole whisper.
local function guardedHit(t, word, direct)
	for _, p in ipairs(PORT_WORDS) do
		if hasWord(t, p .. " " .. word) or hasWord(t, word .. " " .. p) or hasWord(t, p .. " to " .. word) then return true end
	end
	if hasWord(t, "to " .. word) then return true end
	if direct then
		local words = select(2, t:gsub("%S+", ""))
		if words <= 3 and hasWord(t, word) then return true end
	end
	return false
end

-- "port to UC from Org", "lf port to SW, im in IF": the city after "from" or "in" is where the player is, not where
-- they want to go.
local ORIGIN_WORDS = { "from", "in" }
local function namedAsOrigin(t, words)
	for _, w in ipairs(words) do
		for _, o in ipairs(ORIGIN_WORDS) do
			if hasWord(t, o .. " " .. w) then return true end
		end
	end
	return false
end

-- The first destination named that `known` allows (known = set of codes, nil = every code), and the first one named
-- that it does not allow (so a request for a city we cannot open is not answered). When more than one city is named,
-- the one they are in ("from Org") and the one we stand in (here) do not count.
function P.findDest(t, direct, known, here)
	local hits = {}
	for _, code in ipairs(ns.DEST_ORDER) do
		local d = ns.DEST[code]
		local words = {}
		for _, w in ipairs(d.aliases) do
			if hasWord(t, w) then words[#words + 1] = w end
		end
		for _, w in ipairs(d.guarded or {}) do
			if guardedHit(t, w, direct) then words[#words + 1] = w end
		end
		if #words > 0 then hits[#hits + 1] = { code = code, origin = namedAsOrigin(t, words) } end
	end
	local function drop(test)
		if #hits < 2 then return end
		local keep = {}
		for _, h in ipairs(hits) do
			if not test(h) then keep[#keep + 1] = h end
		end
		if #keep > 0 then hits = keep end
	end
	drop(function(h) return h.origin end)
	if here then drop(function(h) return h.code == here end) end
	local other
	for _, h in ipairs(hits) do
		if not known or known[h.code] then return h.code, other end
		other = other or h.code
	end
	return nil, other
end

-- How many different cities the line names (by their full aliases; "if" and the like do not count).
function P.citiesNamed(t)
	local n = 0
	for _, code in ipairs(ns.DEST_ORDER) do
		for _, w in ipairs(ns.DEST[code].aliases) do
			if hasWord(t, w) then n = n + 1 break end
		end
	end
	return n
end

-- "lvl 45", "level 45", "lv45", "45 lvl": the level the player says they are, 1-60, or nil.
local LEVEL_BEFORE = { "lvl", "level", "lv" }
function P.level(t)
	for _, w in ipairs(LEVEL_BEFORE) do
		local n = tonumber(t:match(" " .. w .. " ?(%d+) ") or t:match(" (%d+) ?" .. w .. " "))
		if n and n >= 1 and n <= 60 then return n end
	end
	return nil
end

-- The text without its level phrases, so "lvl 45 water" is not read as 45 waters.
local function withoutLevel(t)
	for _, w in ipairs(LEVEL_BEFORE) do
		t = t:gsub(" " .. w .. " ?%d+ ", " "):gsub(" %d+ ?" .. w .. " ", " ")
	end
	return t
end

-- "2 stacks", "2x stack", "3 stack of water" -> 2 / 2 / 3; "40 water" -> 2. Nil when no amount is given. At most 6
-- (the trade window has six slots).
function P.stacks(t)
	t = withoutLevel(t)
	local n = t:match(" (%d+) ?x? stacks? ") or t:match(" x ?(%d+) stacks? ")
	n = tonumber(n)
	if not n then
		local items = tonumber(t:match(" (%d+) ?x? waters? ") or t:match(" (%d+) ?x? foods? ") or t:match(" (%d+) ?x? drinks? "))
		if items and items >= 5 then n = math.ceil(items / ns.STACK_SIZE) end
	end
	if not n or n < 1 then return nil end
	return math.min(n, 6)
end

-- A question about the price, not a request: "50s?", "1g?", "how much", "price?", "is it free?". Only for whispers
-- and group chat (Core answers with the price message).
local PRICE_WORDS = { "how much", "how many gold", "price", "prices", "cost", "costs", "fee", "charge", "ne kadar",
	"kac para", "fiyat", "ucret" }
local PRICE_HINTS = { "free", "tip", "tips", "gold", "silver" }
function P.askingPrice(message)
	local raw = tostring(message or "")
	local t = P.normalize(raw)
	if hasAny(t, PRICE_WORDS) then return true end
	local amount = t:match(" %d+ ?[gsc] ") or t:match(" %d+ ?gold ") or t:match(" %d+ ?silver ")
	local words = select(2, t:gsub("%S+", ""))
	-- an amount or "free?" with a question mark, or a bare amount as almost the whole whisper ("50s")
	if raw:find("?", 1, true) and (amount or hasAny(t, PRICE_HINTS)) then return true end
	return amount ~= nil and words <= 2
end

-- "water?", "water 55", "water and food", "lvl 45 water pls": a short public line made only of water or food words
-- (with a level, an amount, "and" or "pls") asks for them without saying "wtb". At most four words.
local SUPPLY_FILL = { ["and"] = true, ["n"] = true, ["x"] = true, ["lvl"] = true, ["lv"] = true, ["level"] = true,
	["pls"] = true, ["plz"] = true, ["please"] = true, ["some"] = true, ["mage"] = true, ["conjured"] = true,
	["mana"] = true, ["stack"] = true, ["stacks"] = true, ["of"] = true }
local SUPPLY_SET = {}
for _, list in ipairs({ WATER_WORDS, FOOD_WORDS }) do
	for _, w in ipairs(list) do
		if not w:find(" ", 1, true) then SUPPLY_SET[w] = true end
	end
end
function P.onlySupply(t)
	local words, supply = 0, false
	for w in t:gmatch("%S+") do
		words = words + 1
		if SUPPLY_SET[w] then
			supply = true
		elseif not (SUPPLY_FILL[w] or w:match("^%d+x?$") or w:match("^x%d+$")) then
			return false
		end
	end
	return supply and words <= 4
end

-- Reads one chat line. direct = a whisper to us, or a line in our group's chat (looser rules).
-- known = set of destination codes we can open (nil = all); here = the city we stand in (nil = none).
-- Returns nil, or { dest = code or nil, portal = bool, water = bool, food = bool, stacks = n or nil, level = n or nil,
-- invite = bool }.
local function parseLine(message, direct, known, here)
	if type(message) ~= "string" or message == "" then return nil end
	if not direct and #message > P.PUBLIC_MAX then return nil end
	local t = P.normalize(message)
	local boxWord = hasAny(t, LOCKBOX_WORDS) or hasAny(t, OPEN_BOX)
	if not direct and (hasAny(t, REJECT_WORDS) or (hasWord(t, "lock") and not boxWord)) then return nil end

	local dest, other = P.findDest(t, direct, known, here)
	local portalWord = hasAny(t, PORT_WORDS)
	local req = {
		dest = dest,
		water = hasAny(t, WATER_WORDS),
		food = hasAny(t, FOOD_WORDS),
		stacks = P.stacks(t),
		level = P.level(t),
		invite = hasAny(t, INVITE_WORDS),
	}
	-- a city we cannot open, and no other city we can: no portal for this player (water or food can still be asked)
	local blocked = not dest and other ~= nil
	if blocked then req.unknownDest = other end

	local stuckPhrase = hasAny(t, STUCK_PHRASES)
	local stuckWord = hasAny(t, STUCK_WORDS)
	local comeWord = hasAny(t, COME_PHRASES)

	if direct then
		req.lockbox = boxWord or hasWord(t, "box") or hasWord(t, "boxes")
		if stuckPhrase or stuckWord or comeWord or hasWord(t, "come") then req.remote = not blocked end
		req.portal = not blocked and (req.remote or dest ~= nil or (portalWord and not req.water and not req.food and not req.lockbox))
		if blocked then req.invite = false end
		if req.portal or req.water or req.food or req.lockbox or req.invite then return req end
		return nil
	end

	local mage = hasAny(t, MAGE_WORDS)
	-- "LF lockpick", "anyone open my lockbox?": a lockbox request (a portal or supplies in the same line still count)
	if boxWord and (hasAny(t, ASK_WORDS) or message:find("?", 1, true) ~= nil) then req.lockbox = true end
	if not blocked and (stuckPhrase or (stuckWord and (dest ~= nil or portalWord or mage)) or (comeWord and (mage or portalWord))) then
		req.remote, req.portal = true, true
		if not (mage or hasAny(t, SUPPLY_ASK)) then req.water, req.food = false, false end
		return req
	end

	-- "port uc", "uc portal", "portal to uc": a short line with a portal word and one city asks without saying so
	-- (an advert names several cities, or says WTS)
	local short = portalWord and dest ~= nil and select(2, t:gsub("%S+", "")) <= 4 and P.citiesNamed(t) == 1
	local supplyOnly = (req.water or req.food) and P.onlySupply(t)
	local asks = short or supplyOnly or hasAny(t, ASK_WORDS) or message:find("?", 1, true) ~= nil
	if not asks then return nil end
	if req.lockbox and not portalWord and not req.water and not req.food then
		req.dest = nil
		return req
	end
	req.portal = not blocked and ((portalWord and (dest ~= nil or mage)) or (mage and dest ~= nil))
	local supplies = (req.water or req.food) and (mage or supplyOnly or hasAny(t, SUPPLY_ASK))
	if not supplies then req.water, req.food = false, false end
	if req.portal or req.water or req.food or req.lockbox then return req end
	return nil
end

-- Retail: water and food are one thing (Mana Buns), so a request for either is a food request; lockbox opening and
-- going to stuck players (WoW Forever scrolls) do not exist here, so those parts are dropped.
function P.parse(message, direct, known, here)
	local req = parseLine(message, direct, known, here)
	if not req then return nil end
	req.food = req.food or req.water
	req.water = false
	req.lockbox = nil
	req.remote = nil
	if req.portal or req.food or req.invite then return req end
	return nil
end

-- "portal to Stormwind + Mana Buns x2" for the window and the {service} token.
function P.describe(req, english)
	local parts = {}
	if req.dest then
		parts[#parts + 1] = (english and "a portal to " or "Portal ") .. ns.DEST[req.dest].name
	elseif req.portal then
		parts[#parts + 1] = english and "a portal" or "Portal ?"
	end
	if req.water then parts[#parts + 1] = (english and "water" or "Su") .. (req.stacks and (" x" .. req.stacks) or "") end
	if req.food then parts[#parts + 1] = (english and "Mana Buns" or "Mana Bun") .. (req.stacks and not req.water and (" x" .. req.stacks) or "") end
	if req.lockbox then parts[#parts + 1] = english and "lockbox opening" or "Kutu aç" end
	if #parts == 0 then return english and "a portal" or "?" end
	local s = table.concat(parts, english and " and " or " + ")
	if req.remote then return english and (s .. " (I come to you)") or ("Yanına git: " .. s) end
	return s
end
