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
	"poratl", "poratls", "poratal", "portral", "potral", "prtal", "portaal",
	"portt", "portts", "poort", "pport", "portalls", "portel" }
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
local UNDER_THEN = { pls = true, plz = true, please = true, now = true, asap = true, thanks = true, thx = true, ty = true,
	tip = true, tips = true, tipping = true, will = true, can = true, from = true, anyone = true }
function P.normalize(message)
	local t = tostring(message or "")
	t = t:gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", "")
	t = t:gsub("|H.-|h(.-)|h", "%1")
	t = " " .. t:lower():gsub("[^a-z0-9]", " "):gsub(" +", " "):gsub("^ ", ""):gsub(" $", "") .. " "
	-- "portal to under" is Undercity, "portal for under 1g" a price: only at the end of the line or before these words
	return (t:gsub("( port%a*) (%a+) under (%w*)", function(port, to, after)
		if (to == "to" or to == "for") and (after == "" or UNDER_THEN[after]) then return port .. " " .. to .. " undercity " .. after end
	end))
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

-- What a line says about inviting its sender, for Core's one check before an invite (Core.held). Where a line is not
-- clear, it counts against the invite: a customer missed is a click on the Invite button, an invite too many gets the
-- mage reported as a bot. These take the line as written: "uc > org" and "org/tb" lose their signs in P.normalize.

local function set(words)
	local s = {}
	for w in words:gmatch("%S+") do s[w] = true end
	return s
end

local function readable(message)
	local raw = tostring(message or ""):gsub("[%-=]*>+", " to "):gsub("[/&]", " or ")
	local t = P.normalize(raw)
	return (t:gsub(" the ", " "):gsub(" the ", " ")) -- "in the undercity"
end

-- The words around each place `word` stands in the line: fn(the text before it, the text after it) until it says true.
local function around(t, word, fn)
	local start = 1
	while true do
		local a, b = t:find(" " .. word .. " ", start, true)
		if not a then return false end
		if fn(t:sub(1, a), t:sub(b)) then return true end
		start = b
	end
end

-- "im in org", "from org": where the player is. A bare "in org" says it only beside another city.
local PLAIN_AT = { "in", "at" }
local ANY_AT = { "im in", "i m in", "i am in", "iam in", "am in", "currently in", "still in", "standing in", "over in", "im at", "i m at",
	"i am at", "am at", "currently at", "still at", "standing at", "over at", "here in", "here at", "back in", "arrived in", "arrived at",
	"made it to", "just left", "from" }
local AT_PHRASES = { "im", "i m", "i am", "currently" }
for _, p in ipairs(ANY_AT) do AT_PHRASES[#AT_PHRASES + 1] = p end
-- said of the player and of nobody else: also beside "where r u"
local ME_AT = { "im", "i m", "i am", "iam", "im in", "i m in", "i am in", "iam in", "im at", "i m at", "i am at", "im here in", "im still in",
	"im back in", "im currently in", "im now in", "i arrived in", "i made it to", "i got to" }
local ARTICLES = set("a an my our")
-- "im in a hurry", "im at bank": not a place, or one in every city. Any other word there is a place that is not here.
local NO_PLACE = set("need front your ur you u ya group party hurry rush bank ah auction inn mail mailbox here there city town range "
	.. "trade chat fountain bridge gate gates entrance middle center trainer stairs fp flight queue game discord any anyone someone "
	.. "somebody mage mages this that where now me us vendor lvl level lv it no desperate urgent dire serious real big huge bit "
	.. "line combat friendly nice good great love guild bed work")
-- quarters of the cities: nobody in their own city is taken for far away
local QUARTERS = {
	SW = { "old town", "cathedral", "mage quarter", "mage tower", "park", "dwarven", "canal", "canals", "keep", "harbor", "stockade", "stocks" },
	IF = { "if", "commons", "mystic ward", "military ward", "great forge", "tinker town", "forlorn cavern", "hall of explorers", "tram" },
	DN = { "temple", "tradesmen", "warrior", "cenarion" },
	OG = { "valley", "drag", "cleft", "zep", "zeppelin" },
	UC = { "war quarter", "magic quarter", "rogues quarter", "trade quarter", "apothecarium", "sewers", "ruins" },
	TB = { "elder rise", "spirit rise", "hunter rise", "lift", "lifts" },
}
-- places named without "im": "port to tb, in stv"
local PLACES = { "stv", "stranglethorn", "booty", "bb", "gadgetzan", "gadget", "gadz", "tanaris", "crossroads", "xr", "barrens", "ratchet",
	"brill", "tirisfal", "tarren mill", "hillsbrad", "southshore", "silverpine", "everlook", "winterspring", "felwood", "feralas", "ungoro",
	"un goro", "silithus", "burning steppes", "searing gorge", "kargath", "badlands", "arathi", "hammerfall", "stonard", "swamp", "desolace",
	"thousand needles", "dustwallow", "theramore", "menethil", "wetlands", "loch modan", "westfall", "redridge", "lakeshire", "duskwood",
	"darkshire", "ashenvale", "astranaar", "auberdine", "darkshore", "teldrassil", "durotar", "razor hill", "mulgore", "hinterlands", "wpl",
	"epl", "plaguelands", "stratholme", "strat", "scholo", "scholomance", "brd", "ubrs", "lbrs", "brm", "mc", "bwl", "dire maul", "moonglade",
	"azshara", "outland", "northrend" }
local FAR = { "too far", "far away", "wrong city", "wrong zone", "another city", "other city", "different city", "another zone",
	"other zone", "different zone", "not here", "not there yet", "not close", "not in city", "on a boat", "on boat", "on a zep", "on zep", "on a zeppelin" }
local HERE = { "im here", "i m here", "i am here", "im back here", "im in front of you", "im next to you", "im near you", "im beside you",
	"standing next to you", "im in front of u", "im next to u", "im near u" }
-- "are you in uc?" says nothing of where the player is
local ASKS_YOU = { "are you", "are u", "r u", "r you", "you in", "u in", "you are in", "u are in", "ur in", "you re in", "you at", "u at",
	"you still", "u still", "you currently", "u currently", "you are still", "u are still", "you re still", "you from", "u from",
	"anyone", "any one", "anybody", "any1", "any mage", "any mages", "mage here", "is mage" }
-- "im in uc tomorrow", "i thought im in uc": no word of now
local NOT_NOW = { "tomorrow", "tonight", "tmrw", "around", "later", "thought", "soon", "almost" }
-- where a question begins: what stands before it is said, not asked ("im in uc where r u?")
local QUESTION = { "where", "wheres", "are you", "are u", "r u", "r you", "you", "u", "can", "could", "how", "what", "who", "is", "do", "any", "anyone" }
local ON_THE_WAY = { "omw", "on my way", "otw", "heading", "coming", "going", "flying", "running" }
-- not here yet, with no city named; "omw to you" is
local NOT_THERE = { "omw", "on my way", "otw", "be there", "be right there", "almost there", "almost at", "almost in", "nearly there" }
local TO_YOU = { "omw to you", "omw to u", "on my way to you", "on my way to u", "otw to you", "otw to u", "omw to bank", "omw to ah" }
local NOT = set("not isnt aint isn ain never t")
local NOT_FILL = set("yet even currently still actually really right now standing over") -- "not even in uc"
local LATER = set("when once until till if after before unless") -- "when im in uc"
-- after "if" it is the word, not Ironforge: "port if you can"
local CONDITION = set("you u i ur possible any anyone anybody there its it that they we someone somebody not needed ok no he she my your "
	.. "this can could im")
local BEFORE_GUARDED = set("to in at from currently im am")
for _, p in ipairs(PORT_WORDS) do BEFORE_GUARDED[p] = true end
local AT_BANK = set("bank ah inn auction")

local function lastWord(s) return s:match("(%S+)%s*$") end
local function firstWord(s) return s:match("^%s*(%S+)") end

-- "if" as a city in this line
local function guardedNamed(t, word)
	return around(t, word, function(before, after)
		local prev, nextWord = lastWord(before), firstWord(after)
		if nextWord and CONDITION[nextWord] then return false end
		if prev and BEFORE_GUARDED[prev] then return true end
		if nextWord and (nextWord == "to" or AT_BANK[nextWord]) then return true end
		for _, p in ipairs(PORT_WORDS) do if nextWord == p then return true end end
		return false
	end)
end

-- "not in org", "not even in uc"
local function notAt(t, word)
	for _, p in ipairs({ "in", "at", "from" }) do
		if around(t, p .. " " .. word, function(before)
			for _ = 1, 3 do
				local w = lastWord(before)
				if not w then return false end
				if NOT[w] then return true end
				if not NOT_FILL[w] then return false end
				before = before:match("^(.-)%S+%s*$")
			end
		end) then return true end
	end
	return false
end

local function saysAny(t, phrases, word)
	for _, at in ipairs(phrases) do
		if hasWord(t, at .. " " .. word) then return true end
	end
	return false
end

-- The word before `clause` ends says it is not so yet: "when im in uc". "port to if, im in sw" does not: the city.
local function conditional(clause)
	local w = clause and lastWord(clause)
	if not (w and LATER[w]) then return false end
	local prev = w == "if" and lastWord(clause:match("^(.-)%S+%s*$"))
	return not (prev and BEFORE_GUARDED[prev])
end

-- "ill be in uc in 5 min", "when im in uc", "omw to uc": not there yet
local function notYetAt(t, word)
	if hasWord(t, "be in " .. word) or hasWord(t, "be at " .. word) or hasWord(t, "to get to " .. word) or hasWord(t, "to go to " .. word)
		or hasWord(t, "zep to " .. word) or hasWord(t, "boat to " .. word) or hasWord(t, "fly to " .. word) or hasWord(t, "tram to " .. word) then
		return true
	end
	if hasAny(t, ON_THE_WAY) and (hasWord(t, "to " .. word) or not saysAny(t, ME_AT, word)) then return true end
	return around(t, word, function(before, after)
		if after:find("^ in %d") or after:find("^ in a? ?minute") or after:find("^ in a? ?min ") or after:find("^ in a? ?sec")
			or after:find("^ in a? ?few ") or after:find("^ in a? ?bit ") or after:find("^ soon ") or after:find("^ later ") then return true end
		return conditional(before:match("^(.- )i ?a?m in $") or before:match("^(.- )i ?a?m at $") or before:match("^(.- )i get to $")
			or before:match("^(.- )i get in $") or before:match("^(.- )i got to $"))
	end)
end

-- The line without its questions: "im in uc, are you at the bank?" says where the player is, "im in uc?" does not.
local function stated(message)
	local out = {}
	for part, mark in (tostring(message or "") .. "\n"):gmatch("([^.,!;?\n]*)([.,!;?\n])") do
		local t = readable(part)
		if mark == "?" then
			local cut
			for _, q in ipairs(QUESTION) do
				local a = t:find(" " .. q .. " ", 1, true)
				if a and (not cut or a < cut) then cut = a end
			end
			t = cut and t:sub(1, cut) or " "
		end
		out[#out + 1] = t
	end
	return out
end

-- Does a part of the line say they are in our city (words = its names), in so many words?
local function saysHere(message, words)
	for _, t in ipairs(stated(message)) do
		local later = hasAny(t, NOT_NOW) or t:find(" next ", 1, true) and not hasWord(t, "next to")
		if not later then
			local asksYou = hasAny(t, ASKS_YOU)
			for _, p in ipairs(HERE) do
				if around(t, p, function(before, after)
					local at, place = after:match("^ (%S+) (%S+)")
					if conditional(before) or ((at == "in" or at == "at") and not NO_PLACE[place]) then return false end
					return p:find("^i") ~= nil or not asksYou
				end) then return true end
			end
			for _, w in ipairs(words) do
				if not notAt(t, w) and not notYetAt(t, w) then
					if saysAny(t, ME_AT, w) then return true end
					if not asksYou then
						if hasWord(t, "from " .. w) then return true end
						for _, p in ipairs({ "currently in", "still in", "standing in", "back in", "arrived in", "arrived at", "made it to" }) do
							if around(t, p .. " " .. w, function(before)
								local prev = lastWord(before)
								return not (prev and (NOT[prev] or LATER[prev] or prev == "havent" or prev == "have"))
							end) then return true end
						end
						if t:find("^ in " .. w .. " ") or t:find("^ at " .. w .. " ") or t:find(" i ?m at %S+ in " .. w .. " ") then return true end
					end
				end
			end
		end
	end
	return false
end

-- "port uc - org", "port uc 2 org": from the first to ours; "port uc org": one of the two is where they are.
-- Returns "from", "near" or nil. Not "port to tb, uc bank" and not "to tb - uc".
local function beside(message, word, ours)
	local raw = (tostring(message or ""):lower():gsub("[^a-z0-9%-]", function(c) return c:find("%s") and " " or "," end))
	raw = "," .. raw .. ","
	for sep, kind in pairs({ [" *%-+ *"] = "from", [" +2 +"] = "from", [" +"] = "near" }) do
		local start = 1
		while true do
			local a, b = raw:find("[ ,]" .. word:gsub(" ", " +") .. sep .. ours:gsub(" ", " +") .. "[ ,]", start)
			if not a then break end
			local prev, nextWord = raw:sub(1, a):match("(%a+)[ ,]*$"), raw:sub(b):match("^[ ,]*(%a+)")
			if (prev ~= "to" or kind == "from" and sep:find("2", 1, true)) and not (nextWord and AT_BANK[nextWord]) then return kind end
			start = a + 1
		end
	end
	return nil
end

-- here: the city we stand in, or nil. Returns the city they say they are in (nil when not clear), whether they are, or
-- may be, somewhere else than we are, and whether they say they are here.
function P.whereabouts(message, here)
	here = here and ns.DEST[here] and here or nil
	local start = P.route(message) -- "uc > og", and nothing that says otherwise
	if start then
		if start == here then return nil, false, false end -- no word that they stand here now: it takes back no "im in org"
		return start, true, false
	end
	local t = readable(message)
	-- the cities named, each by its longest name ("dalaran northrend" is not "dalaran" too)
	local hits, seen = {}, {}
	for _, code in ipairs(ns.DEST_ORDER) do
		for _, w in ipairs(ns.DEST[code].aliases) do
			if hasWord(t, w) then hits[#hits + 1] = { code = code, w = w } end
		end
		for _, w in ipairs(ns.DEST[code].guarded or {}) do
			if guardedNamed(t, w) then hits[#hits + 1] = { code = code, w = w } end
		end
	end
	local function covered(h)
		for _, o in ipairs(hits) do
			if o.code ~= h.code and #o.w > #h.w and hasWord(" " .. o.w .. " ", h.w) then return true end
			if o.code == here and o.code ~= h.code and o.w == h.w then return true end -- two cities of one name: ours
		end
		return false
	end
	local from, away, isHere, beHere, others = nil, false, false, false, {}
	local ours = {} -- the names of our city in this line
	for _, h in ipairs(hits) do if h.code == here then ours[#ours + 1] = h.w end end
	local here2 = saysHere(message, ours)
	for _, h in ipairs(hits) do
		if h.code ~= here and not covered(h) and not seen[h.w] then
			seen[h.w] = true
			others[h.code] = others[h.code] or {} -- every name of it in the line: "thunder bluff" holds "bluff" too
			table.insert(others[h.code], h.w)
		end
	end
	local function at(code)
		if from and from ~= code then from, away = false, true elseif from == nil then from = code end
	end
	local ourName = here and P.normalize(ns.DEST[here].name) or ""
	for _, h in ipairs(hits) do
		local sure, bare = saysAny(t, AT_PHRASES, h.w), saysAny(t, PLAIN_AT, h.w)
		if h.code == here then
			if notAt(t, h.w) or (not hasWord(t, "from " .. h.w) and notYetAt(t, h.w)) then
				away = true -- "not in uc", "in uc in 10 min"
			elseif here2 then
				isHere = true
			elseif sure or bare then
				beHere = true -- "are you in uc?": no word of where they are
			end
		elseif notAt(t, h.w) then
			others[h.code] = nil -- "not in org": says nothing of the other cities
		elseif others[h.code] and not covered(h) then
			if sure or bare then
				local beside = false
				for _, o in ipairs(hits) do if o.code ~= h.code and not covered(o) then beside = true end end
				if hasWord(ourName, h.w) or not (sure or beside) then away = true else at(h.code) end
			end
		end
		-- "org to uc": they are in the first one
		if not covered(h) and not hasWord(t, "to " .. h.w) then
			for _, o in ipairs(hits) do
				if o.code ~= h.code and not covered(o) and hasWord(t, h.w .. " to " .. o.w) then
					if h.code == here then beHere = true else at(h.code) end
				end
			end
			if h.code ~= here and hasWord(t, h.w .. " to here") then at(h.code) end
		end
		if h.code ~= here and not covered(h) then
			for _, w in ipairs(ours) do
				local how = beside(message, h.w, w)
				if how == "from" then at(h.code) elseif how and not here2 then away = true end
			end
		end
	end
	for _, p in ipairs(ANY_AT) do
		around(t, p, function(_, rest)
			local word = firstWord(rest)
			if word and ARTICLES[word] then
				rest = rest:sub(#word + 2)
				word = firstWord(rest)
			end
			if not word or NO_PLACE[word] or word:find("^%d") then return false end
			for _, h in ipairs(hits) do
				if rest:sub(1, #h.w + 2) == " " .. h.w .. " " then return false end
			end
			for _, q in ipairs(here and QUARTERS[here] or {}) do
				if rest:sub(1, #q + 2) == " " .. q .. " " then return false end
			end
			away = true
			return true
		end)
	end
	local own = {}
	for _, w in ipairs(here and ns.DEST[here].aliases or {}) do own[w] = true end
	for _, place in ipairs(PLACES) do
		if not own[place] and hasWord(t, place) and (saysAny(t, PLAIN_AT, place) or saysAny(t, AT_PHRASES, place) or hasWord(t, "near " .. place)) then away = true end
	end
	if hasAny(t, FAR) then away = true end
	if here2 then
		isHere = true
	elseif hasAny(t, NOT_THERE) and not hasAny(t, TO_YOU) then
		away = true
	end
	-- "wtb port org tb" read in Undercity: one of the two may be where they are. "org or tb" is two wishes
	local named, joined = {}, false
	for _, list in pairs(others) do
		table.sort(list, function(a, b) return #a > #b end) -- one name of each city, the longest
		named[#named + 1] = list[1]
	end
	for _, a in ipairs(named) do
		for _, b in ipairs(named) do
			if a ~= b then
				local _, e = t:find(" " .. a .. " ", 1, true)
				local s = e and t:find(" " .. b .. " ", e, true)
				local between = s and t:sub(e, s)
				if between and (hasWord(between, "or") or hasWord(between, "and")) then joined = true end
			end
		end
	end
	if #named >= 2 and not (from or isHere or beHere or joined) then away = true end
	if isHere and (from ~= nil or away) then return nil, true, false end
	if from then return from, true, false end
	return nil, away, isHere
end

-- A player who wants no invite, or is angry about one.
local ANGRY = { "stop", "spam", "spamming", "spammed", "spammer", "bot", "bots", "botting", "botter", "report", "reported",
	"reporting", "wtf", "stfu", "gtfo", "leave me", "fuck off", "piss off", "go away", "quit it", "fu", "fk off", "f off", "screw off",
	"shut up", "uninvite me", "thats enough", "that s enough", "enough already", "why do i get invites", "why am i getting invites", "blocked", "blocking you" }
local REFUSE = { "nvm", "nevermind", "never mind", "cancel", "no thanks", "no thx", "no ty", "no thank", "nty", "not interested", "didnt ask",
	"didn t ask", "did not ask", "not now", "changed my mind", "someone else ported me", "got ported", "no port needed", "no portal needed", "port not needed", "portal not needed" }
-- These say no to what stands after them: in a line that asks for a portal "dont need water" is no refusal.
local REFUSE_OF = { "dont want", "don t want", "do not want", "dont need", "don t need", "do not need", "no need", "already got",
	"already have", "got one", "got a port", "got a portal", "got port", "got portal", "have a port", "have a portal", "got my port",
	"got my portal", "took a port", "took a portal", "took port", "not looking", "not going", "found one",
	"found another", "found a mage", "found mage", "found someone", "no longer", "not anymore", "no more", "already there", "already ported",
	"im good", "i m good", "i am good", "all good", "ill pass", "i ll pass", "i will pass", "addon", "auto inv", "auto invite", "auto inviter",
	"autoinvite", "automated", "macro" }
local OBJECT = set("one it needed anymore already ty thx thanks thank now lol sorry sry bro man go someone else other another friend guildie")
-- "can i have a port to tb", "hey got a port?": these four ask as often as they tell
local HAVE = { ["got a port"] = true, ["got a portal"] = true, ["got port"] = true, ["got portal"] = true, ["have a port"] = true,
	["have a portal"] = true }
local HAVE_ASKED = { "can", "could", "may", "any", "any1", "anyone", "anybody", "mage", "mages", "guys", "who", "does", "do" }
local GREETING = set("hey hi hello yo hiya sup")
local OBJECT_FILL = set("a an any my ur your that this to from with for need")
local ASKED_OTHERS = set("you u anyone anybody someone who mage ya") -- "u got one for tb?"
local INVITE_STEM = set("inv invs invite invites invited inviting invitation invitations invit inva invi inve invte invting inviter")
local NO_INVITE = set("no not never stop quit without why dont didnt doesnt keep keeps")
local NO_INVITE_FILL = set("me you u did do does are r the an a your ur send sending please pls more again keep to want wanted need any this "
	.. "that with ever have i asked ask for random auto further")
local NO_FIRST = set("no nope nah naw")
local NO_OF = set("hs hearth hearthstone problem problems prob worries rush hurry idea clue gold money mana water food port portal tip inv "
	.. "invite invites mage mages")
for _, p in ipairs(PORT_WORDS) do OBJECT[p] = true end
for w in pairs(INVITE_STEM) do OBJECT[w] = true end

-- "dont invite me", "why are you inviting me", "no invites"; not "didnt get the invite", "no inv yet"
local function refusesInvite(t)
	local list = {}
	for w in t:gmatch("%S+") do list[#list + 1] = w end
	for i, w in ipairs(list) do
		if INVITE_STEM[w] and list[i + 1] ~= "yet" then
			for j = i - 1, math.max(1, i - 4), -1 do
				local b = list[j]
				local cut = b == "t" and (list[j - 1] == "don" or list[j - 1] == "didn" or list[j - 1] == "doesn")
				if cut or NO_INVITE[b] then
					if list[j - 1] ~= "still" then return true end
					break
				end
				if not NO_INVITE_FILL[b] then break end
			end
		end
	end
	return false
end

-- Second result: an angry no, which counts from a member of our group as well.
function P.refuses(message)
	local t = P.normalize(message)
	if hasAny(t, ANGRY) or refusesInvite(t) then return true, true end
	-- "thats 3 invites", "3rd invite now", "ive said no 3 times"
	if t:find(" thats %d+ inv") or t:find(" that s %d+ inv") or t:find(" %d+[snrt][tdh] inv") or t:find(" said no ") then return true, true end
	if hasAny(t, REFUSE) then return true, false end
	local cities = {}
	for _, code in ipairs(ns.DEST_ORDER) do
		for _, w in ipairs(ns.DEST[code].aliases) do
			if hasWord(t, w) then cities[#cities + 1] = w end
		end
	end
	local request = #cities > 0 or hasAny(t, PORT_WORDS)
	local asked = tostring(message or ""):find("?", 1, true) ~= nil
	for _, phrase in ipairs(REFUSE_OF) do
		if around(t, phrase, function(before, after)
			local prev = lastWord(before)
			if prev and ASKED_OTHERS[prev] then return false end
			if HAVE[phrase] and not hasWord(t, "already") and (asked or hasAny(before, HAVE_ASKED) or (prev and GREETING[prev])) then return false end
			if not request then return true end
			if not prev and asked then return false end -- "got a port to tb?"
			for _, c in ipairs(cities) do after = after:gsub(" " .. c .. " ", " ") end
			local word = firstWord(after)
			while word and OBJECT_FILL[word] do
				after = after:sub(#word + 2)
				word = firstWord(after)
			end
			return word == nil or OBJECT[word] == true
		end) then return true, false end
	end
	if not request then
		local first, second = t:match("^ (%S+) (%S*)")
		if first and (NO_FIRST[first] or first:find("^nooo*$")) and not NO_OF[second] then return true, false end
		local n = select(2, t:gsub("%S+", ""))
		local last = lastWord(t)
		if n <= 3 and last and NO_FIRST[last] then return true, false end -- "lol no"
	end
	return false, false
end

-- "inv", "inv pls", "can you invite me": the player asks for the invite and the line holds nothing else. Only this
-- ends a hold, so "you inv me again" or "what is this invite" does not.
local WANT_WORDS = set("pls plz please pl me can could would will you u i im want need a an now yes yeah yep ya ok okay k hi hey hello yo ready "
	.. "here sorry sry mb my bad port portal mage to water food in group and for if get send ty thx thanks thank asap when ready bro mate man "
	.. "dude again real quick quickly fast rq was afk back one more time just it at bank declined misclick missclick misclicked by accident "
	.. "accidentally clicked wrong button")
local BAD_INVITE = { "wrong", "bad", "declined" }
local ASKS_AGAIN = { "again", "pls", "plz", "please", "me" }
local ME_CAN = set("can will could would ill")
for _, w in ipairs(INVITE_WORDS) do WANT_WORDS[w] = true end
local CAN = set("can could would will pls please plz")

-- "you inv me", "can i inv you", "ty for the inv": of an invite, not for one
local function ofInvite(t)
	for _, w in ipairs(INVITE_WORDS) do
		for _, you in ipairs({ "you", "u" }) do
			if hasWord(t, w .. " " .. you) then return true end
			if around(t, you .. " " .. w, function(before) return not CAN[lastWord(before) or ""] end) then return true end
		end
		-- "can i inv", "i will inv": they invite us
		if hasWord(t, "i " .. w) or around(t, w, function(before)
			local last = lastWord(before)
			return last == "ill" or (ME_CAN[last or ""] and before:match("(%S+) %S+ $") == "i")
		end) then return true end
		if hasWord(t, "for " .. w) or hasWord(t, "for the " .. w) or hasWord(t, "for an " .. w) then return true end
	end
	return false
end

function P.wantsInvite(message)
	local t = P.normalize(message)
	if not hasAny(t, INVITE_WORDS) or P.refuses(message) or ofInvite(t) then return false end
	if not hasAny(t, ASKS_AGAIN) then -- "wrong invite", "it was an inv"
		for _, w in ipairs(INVITE_WORDS) do
			for _, bad in ipairs(BAD_INVITE) do
				if hasWord(t, bad .. " " .. w) or hasWord(t, w .. " " .. bad) then return false end
			end
		end
	end
	if hasWord(t, "was an") or hasWord(t, "was a") or t:find(" in %d+ ") then return false end -- "inv me in 5"
	-- "invite?" alone may as well ask what the invite was
	if tostring(message):find("?", 1, true) and not t:find("^ %S+ %S") then return false end
	local left = t
	for _, code in ipairs(ns.DEST_ORDER) do
		for _, w in ipairs(ns.DEST[code].aliases) do left = left:gsub(" " .. w .. " ", " ") end
	end
	for w in left:gmatch("%S+") do
		if not (WANT_WORDS[w] or w:find("^%d+$")) then return false end
	end
	return true
end

-- The answer to "are you in Orgrimmar too?" (here = the city asked about, dest = the one they want to go to). Returns
-- "yes"; "no" and the city they named, if any; nil when it is neither: then nobody is invited for it.
local YES_RAW = set("+ y ya ye да ага здесь тут oui ja si sí evet buradayım burdayım sim tak")
local YES_FIRST = set("yes yeah yep yup yea yess yesss ye ya y yh sure ok okay k kk okey aye here yessir correct indeed absolutely definitely")
local NO_HERE = set("no nope nah naw negative not")
local NO_HERE_FILL = set("no nope nah naw negative not yet sorry sry im i m am there here in that the city one mate man bro but atm currently "
	.. "right now unfortunately different another other")
local NOT_YES = set("not no but when later after soon min mins minute minutes sec secs second if until till almost nearly omw otw coming going "
	.. "flying heading way where how why what which who much cost price free wait stop")
function P.answersHere(message, here, dest)
	local raw = tostring(message or ""):lower():gsub("[%s!.,:;)(]+", " "):gsub("^ ", ""):gsub(" $", "")
	if YES_RAW[raw] then return "yes" end
	local t = P.normalize(message)
	local refuses, angry = P.refuses(message)
	if angry then return nil end
	local from, away, isHere = P.whereabouts(message, here)
	if away then
		if refuses and from then return nil end -- "no thanks im in org": both are kept, as from anybody
		return "no", from
	end
	local words, n = {}, 0
	for w in t:gmatch("%S+") do n = n + 1; words[n] = w end
	if n == 0 or n > 10 or tostring(message):find("?", 1, true) then return nil end
	-- a city alone: where they are, unless it is the one they want to go to (or none is known yet)
	for _, code in ipairs(ns.DEST_ORDER) do
		for _, list in ipairs({ ns.DEST[code].aliases, ns.DEST[code].guarded or {} }) do
			for _, w in ipairs(list) do
				if t == " " .. w .. " " or t == " in " .. w .. " " then
					if code == here then return "yes" end
					if t == " in " .. w .. " " or dest and code ~= dest then return "no", code end
					return nil
				end
			end
		end
	end
	if NO_HERE[words[1]] then
		for _, w in ipairs(words) do if not NO_HERE_FILL[w] then return nil end end
		return "no"
	end
	if refuses then return nil end
	if not (YES_FIRST[words[1]] or isHere or t:find("^ i ?a?m here ") or t:find("^ i ?a?m $") or t:find("^ am ") and n <= 2) then return nil end
	for _, w in ipairs(words) do if NOT_YES[w] then return nil end end
	return "yes"
end

-- A line with "invite" in it that may ask for none: "what was that invite", "got your inv".
local DOUBT = { "what", "whats", "why", "who", "whos", "which", "that", "this", "keep", "keeps", "another", "random", "got", "your", "ur",
	"how come", "weird", "accident" }
function P.doubtsInvite(message)
	local t = P.normalize(message)
	if not hasAny(t, INVITE_WORDS) or P.wantsInvite(message) then return false end
	if ofInvite(t) then return true end
	-- "saw your msg, inv pls", "whats up, inv me" ask for one
	if t:find(" inv%a* pls ") or t:find(" inv%a* plz ") or t:find(" inv%a* please ") or t:find(" inv%a* me ") or t:find(" pl[sz] inv") then
		t = t:gsub(" whats up ", " "):gsub(" what s up ", " "):gsub(" your ", " "):gsub(" ur ", " "):gsub(" got ", " ")
	end
	return hasAny(t, DOUBT)
end

-- "ty for the port" asks for nothing: the line without it.
local THANKS = set("ty tyvm tysm thx thanks thank cheers")
local THANKS_FILL = set("you u so much a lot for the that your ur fast quick nice great good awesome free")
local PRAISE = set("great nice good fast quick awesome perfect")
local function withoutThanks(t)
	local list, out = {}, {}
	for w in t:gmatch("%S+") do list[#list + 1] = w end
	local i = 1
	while i <= #list do
		local j, forIt = i + 1, false
		if THANKS[list[i]] then
			while list[j] and THANKS_FILL[list[j]] do forIt = forIt or list[j] == "for"; j = j + 1 end
		elseif PRAISE[list[i]] then
			forIt = true -- "great port, ty"
		end
		local word = " " .. (list[j] or "") .. " "
		if forIt and (hasAny(word, PORT_WORDS) or hasAny(word, WATER_WORDS) or hasAny(word, FOOD_WORDS)) then
			i = j + 1
		else
			out[#out + 1] = list[i]
			i = i + 1
		end
	end
	return " " .. table.concat(out, " ") .. " "
end

-- The first destination named that `known` allows (known = set of codes, nil = every code), and the first one named
-- that it does not allow (so a request for a city we cannot open is not answered). When more than one city is named,
-- the one they are in ("from Org", or `from` as P.whereabouts read it) and the one we stand in (here) do not count.
function P.findDest(t, direct, known, here, from)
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
	drop(function(h) return h.origin or h.code == from end)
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

-- "WTB UC > OG", "LF UC 2 OG": from one city to another. Returns the two cities and whether the line has no word that asks
-- ("UC > OG" alone may be a mage's advert), or nil. Only with these two cities and words of a request: "OG / TB", a price
-- without a word that asks, or any other word ("boat", "healer") makes it something else.
local ROUTE_ASK = set("wtb lf need needs needed buy buying looking want wanna pls plz please pliz anyone anybody any someone somebody can could who")
local ROUTE_FILL = set("a an the for from me i im to quick fast asap now mage mages here hi hello hey - port ports portal portals porta prt tp teleport")
local routeNames -- the cities' names, the longest first
function P.route(message, known)
	if not routeNames then
		routeNames = {}
		for _, code in ipairs(ns.DEST_ORDER) do
			for _, list in ipairs({ ns.DEST[code].aliases, ns.DEST[code].guarded or {} }) do
				for _, w in ipairs(list) do routeNames[#routeNames + 1] = { w = w, code = code, at = #routeNames } end
			end
		end
		table.sort(routeNames, function(a, b) if #a.w ~= #b.w then return #a.w > #b.w end return a.at < b.at end)
	end
	local t = tostring(message or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1"):lower()
	if not (t:find("[>%-2]") or t:find("to", 1, true)) then return nil end -- no sign of a way, as in most lines
	t = t:gsub("[%-=]*>+", " > "):gsub("%-", " - "):gsub("[/&+]", " / "):gsub("[^a-z0-9>/%-]", " "):gsub("^ +", ""):gsub(" +$", "")
	t = " " .. t:gsub(" +", "  ") .. " " -- two spaces between the words, so that two names side by side are both found
	local found = {}
	for _, r in ipairs(routeNames) do
		local name = " " .. r.w:gsub(" ", "  ") .. " "
		local a, b = t:find(name, 1, true)
		while a do
			found[#found + 1] = r.w
			if #found > 2 then return nil end
			t = t:sub(1, a) .. "@" .. #found .. t:sub(b)
			a, b = t:find(name, 1, true)
		end
	end
	local one, sign, two = t:match("@(%d) +(%S+) +@(%d)")
	if #found ~= 2 or not (sign == ">" or sign == "-" or sign == "to" or sign == "2") then return nil end
	-- "port to tb - uc": a portal to Thunder Bluff, written from Undercity; with a plain dash only "wtb uc - og" is a way
	if t:find(" to +@" .. one) or sign == "-" and hasAny(P.normalize(message), PORT_WORDS) then return nil end
	local asks, price = false, false
	for w in t:gsub("@%d +%S+ +@%d", " "):gmatch("%S+") do
		if ROUTE_ASK[w] then
			asks = true
		elseif w:match("^%d+[gsc]?$") then
			price = true
		elseif not ROUTE_FILL[w] then
			return nil
		end
	end
	if price and not asks then return nil end
	local function codeOf(w, want) -- two cities may share a name: the one we can open
		local first
		for _, r in ipairs(routeNames) do
			if r.w == w then
				first = first or r.code
				if want and want[r.code] then return r.code end
			end
		end
		return first
	end
	local from, dest = codeOf(found[tonumber(one)]), codeOf(found[tonumber(two)], known)
	if from == dest then return nil end
	return from, dest, not asks
end

-- The words of a seller or of a group search: no request, whatever else the line says.
function P.sells(message) return hasAny(P.normalize(message), REJECT_WORDS) end

-- Does a line hold a word that asks, and one for a portal? (For lines that mix English with the player's own words.)
function P.asksPortal(message)
	local t = P.normalize(message)
	return hasAny(t, ASK_WORDS), hasAny(t, PORT_WORDS)
end

-- Does the line name this city at all?
function P.names(message, code)
	local t, d = P.normalize(message), ns.DEST[code]
	return d ~= nil and (hasAny(t, d.aliases) or hasAny(t, d.guarded or {}))
end

-- A way from one city to another, where nothing else says it is a portal: the request, or nil.
local function routeRequest(message, known, here)
	local from, to, bare = P.route(message, known)
	if not from or to == here or known and not known[to] then return nil end
	return { dest = to, portal = true, water = false, food = false, invite = false, wants = false, doubt = false,
		here = here and from == here or nil, unsure = bare or nil }
end

-- Reads one chat line. direct = a whisper to us, or a line in our group's chat (looser rules).
-- known = set of destination codes we can open (nil = all); here = the city we stand in (nil = none).
-- Returns nil, or { dest = code or nil, portal = bool, water = bool, food = bool, stacks = n or nil, level = n or nil,
-- invite = bool, wants = bool (the line asks for an invite in so many words), doubt = bool (it speaks of an
-- invite and may ask for none), stuck = bool (no way back to us, not only the word "come") }.
local function parseLine(message, direct, known, here)
	if type(message) ~= "string" or message == "" then return nil end
	if not direct and #message > P.PUBLIC_MAX then return nil end
	-- "/w me 'inv'": who tells the others which word to whisper is a mage (this addon's own adverts say it)
	if not direct and message:lower():find("/w%s+me%s+['\"]%a") then return nil end
	local t = P.normalize(message)
	if hasAny(t, PORT_WORDS) or hasAny(t, WATER_WORDS) or hasAny(t, FOOD_WORDS) then t = withoutThanks(t) end
	local boxWord = hasAny(t, LOCKBOX_WORDS) or hasAny(t, OPEN_BOX)
	if not direct and (hasAny(t, REJECT_WORDS) or (hasWord(t, "lock") and not boxWord)) then return nil end
	local portalWord, mage = hasAny(t, PORT_WORDS), hasAny(t, MAGE_WORDS)
	local water, food = hasAny(t, WATER_WORDS), hasAny(t, FOOD_WORDS)
	local stuckPhrase, stuckWord = hasAny(t, STUCK_PHRASES), hasAny(t, STUCK_WORDS)
	-- no word of ours, as in most of a city's chat: only "UC > OG" may still be a request. Where the player is and where
	-- they want to go takes the longest to read, so it is not read for these lines
	if not direct and not (boxWord or portalWord or mage or water or food or stuckPhrase or stuckWord) then return routeRequest(message, known, here) end

	local from, isHere, _ = nil, nil, nil
	if here then from, _, isHere = P.whereabouts(message, here) end
	local dest, other = P.findDest(t, direct, known, here, from)
	local req = {
		dest = dest,
		water = water,
		food = food,
		stacks = P.stacks(t),
		level = P.level(t),
		invite = hasAny(t, INVITE_WORDS) and not P.refuses(message),
		wants = P.wantsInvite(message),
		doubt = P.doubtsInvite(message),
		here = isHere or nil, -- they say they are in our city
	}
	-- the only city named is the one they are in: where they want to go is not said
	local onlyOrigin = dest ~= nil and dest == from
	-- a city we cannot open, and no other city we can: no portal for this player (water or food can still be asked)
	local blocked = not dest and other ~= nil
	if blocked then req.unknownDest = other end

	local comeWord = hasAny(t, COME_PHRASES)

	req.stuck = stuckPhrase or stuckWord or (comeWord and not hasWord(t, "come here")) or nil

	if direct then
		req.lockbox = boxWord or hasWord(t, "box") or hasWord(t, "boxes")
		if stuckPhrase or stuckWord or comeWord or hasWord(t, "come") then req.remote = not blocked end
		req.portal = not blocked and (req.remote or dest ~= nil or (portalWord and not req.water and not req.food and not req.lockbox))
		if onlyOrigin and not req.remote then
			req.dest = nil
			if not portalWord and (req.water or req.food or req.lockbox) then req.portal = false end
		end
		if blocked then req.invite = false end
		if req.portal or req.water or req.food or req.lockbox or req.invite then return req end
		return nil
	end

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
	local route = routeRequest(message, known, here)
	if not asks then return route end
	if onlyOrigin then req.dest = nil end
	if req.lockbox and not portalWord and not req.water and not req.food then
		req.dest = nil
		return req
	end
	req.portal = not blocked and ((portalWord and (dest ~= nil or mage)) or (mage and dest ~= nil))
	local supplies = (req.water or req.food) and (mage or supplyOnly or hasAny(t, SUPPLY_ASK))
	if not supplies then req.water, req.food = false, false end
	if req.portal or req.water or req.food or req.lockbox then return req end
	return route
end

P.ONE_FOOD = true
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
