local dir = "%DIR%"
local ns = {}
assert(loadfile(dir .. "/Data.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Parser.lua"))("PortalForever", ns)
local P = ns.Parser

-- the portals of a max level Alliance mage
local ALLIANCE = { SMC = true, DOR = true, VAL = true, ORI = true, DAL = true, DLN = true, CRA = true, SW = true,
	IF = true, DN = true, EXO = true, BOR = true, SHA = true, SSH = true, VEA = true, TBA = true, THE = true }

-- { message, direct, expected (nil = not a request, or a string from describe) }
local cases = {
	{ "WTB port to SW", false, "Portal Stormwind" },
	{ "LF mage port to Ironforge pls", false, "Portal Ironforge" },
	{ "anyone port to if?", false, "Portal Ironforge" },
	{ "need a portal to darn", false, "Portal Darnassus" },
	{ "any mage for SW port?", false, "Portal Stormwind" },
	{ "LF mage port", false, "Portal ?" },
	{ "LF mage port to Dornogal", false, "Portal Dornogal" },
	{ "wtb portal to valdrakken", false, "Portal Valdrakken" },
	{ "need port to silvermoon pls", false, "Portal Silvermoon City" },
	{ "LF port to oribos", false, "Portal Oribos" },
	{ "any mage port to boralus?", false, "Portal Boralus" },
	{ "port to dalaran northrend pls", false, "Portal Dalaran (Northrend)" },
	{ "need port to exodar", false, "Portal Exodar" },
	{ "wtb mage water", false, "Mana Bun" },
	{ "WTB mana buns", false, "Mana Bun" },
	{ "LF mage table", false, "Mana Bun" },
	{ "WTB 2 stacks of water and food", false, "Mana Bun x2" },
	{ "LF mage food and water pls", false, "Mana Bun" },
	{ "water?", false, "Mana Bun" },                     -- a short line of water words asks without "wtb"
	{ "water 55", false, "Mana Bun" },
	{ "water and food", false, "Mana Bun" },
	{ "can i get water", false, "Mana Bun" },
	{ "i hate water", false, nil },
	{ "food and water for sale", false, nil },
	{ "LF mage port to Org", false, nil },                 -- Horde city, Alliance mage
	{ "LF port to dazar'alor", false, nil },               -- Horde city
	{ "WTS portals to SW IF Darn, whisper me", false, nil }, -- an advert
	{ "LFM DM need tank and mage", false, nil },
	{ "what if we go to the bank", false, nil },
	{ "I will report you", false, nil },
	{ "Selling water 5g", false, nil },
	{ "wtb [Portal: Stormwind] pls", false, "Portal Stormwind" },
	{ "WTB SW protal 50s", false, "Portal Stormwind" },        -- typos of "portal"
	{ "need potal to darn", false, "Portal Darnassus" },
	{ "any prot warrior in SW?", false, nil },                 -- "prot" is a tank, not a portal
	{ "inv", true, "?" },
	{ "inv pls sw", true, "Portal Stormwind" },
	{ "if", true, "Portal Ironforge" },
	{ "port pls", true, "Portal ?" },
	{ "water pls", true, "Mana Bun" },
	{ "buns pls", true, "Mana Bun" },
	{ "40 water", true, "Mana Bun x2" },
	{ "ty!", true, nil },
	{ "port to org", true, nil },
	{ "stuck in tanaris, hs on cd, any mage port to sw?", false, "Portal Stormwind" }, -- no "go to them" in retail
	{ "stuck in the quest, help", false, nil },
	{ "anyone can open my lockbox?", false, nil },             -- no lockbox service in retail
	{ "box pls", true, nil },
	{ "port to sw and open my lockbox", true, "Portal Stormwind" },
}

local bad = 0
for _, c in ipairs(cases) do
	local req = P.parse(c[1], c[2], ALLIANCE)
	local got = req and P.describe(req, false) or nil
	local ok = got == c[3]
	if not ok then bad = bad + 1 end
	print(string.format("%s %-7s %-45s -> %s%s", ok and "ok  " or "FAIL", c[2] and "direct" or "public", c[1], tostring(got),
		ok and "" or ("   (expected " .. tostring(c[3]) .. ")")))
end
-- price questions (answered with the price message), and lines that are not one
local priceCases = {
	{ "50s?", true }, { "50s", true }, { "1g?", true }, { "how much?", true }, { "price pls", true },
	{ "is it free?", true }, { "tip?", true }, { "ne kadar", true }, { "50 silver?", true },
	{ "ty", false }, { "ok", false }, { "omw", false }, { "where are you?", false }, { "i gave you 50s thx", false },
}
for _, c in ipairs(priceCases) do
	local got = P.askingPrice(c[1])
	local ok = got == c[2]
	if not ok then bad = bad + 1 end
	print(string.format("%s price   %-45s -> %s", ok and "ok  " or "FAIL", c[1], tostring(got)))
end
-- "to UC from Org": the city they are in does not count when another one is named, nor the one we stand in
local HORDE = { OG = true, UC = true, TB = true }
local originCases = {
	{ "WTB port to uc from org", nil, "UC" },
	{ "WTB port to uc from org", "OG", "UC" },
	{ "lf port to tb, im in org", nil, "TB" },
	{ "wtb port org to uc", "OG", "UC" },        -- no "from", but we stand in Org
	{ "wtb port to org", "OG", "OG" },           -- only one city named: kept
	{ "wtb port from org", nil, "OG" },          -- only the origin named: kept
	{ "need port to undercity", "OG", "UC" },
	{ "wtb UC  port", "OG", "UC" },
	{ "port uc", "OG", "UC" },                   -- no asking word: a short line with a portal word and one city
	{ "poratl uc", "OG", "UC" },                 -- typo of "portal"
	{ "uc portal", "OG", "UC" },
	{ "portal to tb", "OG", "TB" },
	{ "portals uc og tb", "OG", nil },           -- several cities: an advert, not a request
	{ "i just took a port to uc yesterday lol", "OG", nil }, -- a long line still needs an asking word
}
for _, c in ipairs(originCases) do
	local req = P.parse(c[1], false, HORDE, c[2])
	local got = req and req.dest
	local ok = got == c[3]
	if not ok then bad = bad + 1 end
	print(string.format("%s origin  %-30s here=%-3s -> %s%s", ok and "ok  " or "FAIL", c[1], tostring(c[2]), tostring(got),
		ok and "" or ("   (expected " .. tostring(c[3]) .. ")")))
end
-- the level the player says: kept, and not read as an amount of water
local levelCases = {
	{ "WTB lvl 45 water", 45, nil },
	{ "wtb water level 30 pls", 30, nil },
	{ "lf mage food, im lv52", 52, nil },
	{ "WTB 2 stacks food, 45 lvl", 45, 2 },
	{ "WTB 40 water", nil, 2 },
	{ "WTB lvl 90 water", nil, nil },
}
for _, c in ipairs(levelCases) do
	local req = P.parse(c[1], false, HORDE)
	local ok = req ~= nil and req.level == c[2] and req.stacks == c[3]
	if not ok then bad = bad + 1 end
	print(string.format("%s level   %-30s -> level=%s stacks=%s%s", ok and "ok  " or "FAIL", c[1], tostring(req and req.level),
		tostring(req and req.stacks), ok and "" or ("   (expected " .. tostring(c[2]) .. "/" .. tostring(c[3]) .. ")")))
end
-- where the player says they are: { line, whisper, our city, their city, elsewhere (or maybe), here, the city they want }
local whereCases = {
	{ "WTB port to TB, im in org", false, "UC", "OG", true, false, "TB" },
	{ "im in org, i want a port to TB", true, "UC", "OG", true, false, "TB" },
	{ "port to tb from org pls", true, "UC", "OG", true, false, "TB" },
	{ "any mage in org for a port to tb?", false, "UC", "OG", true, false, "TB" },
	{ "im at org need port to tb", true, "UC", "OG", true, false, "TB" },
	{ "im in org", true, "UC", "OG", true, false, nil },                       -- no word of where to
	{ "wtb port from org", false, "UC", "OG", true, false, nil },
	{ "im in org but can come to uc, port to tb", true, "UC", "OG", true, false, "TB" },
	{ "im in org, i want a port to TB", true, nil, "OG", true, false, "TB" },  -- we stand in no city
	{ "WTB port to uc from org", false, "OG", nil, false, true, "UC" },        -- our own city
	{ "lf port to tb, im in uc", false, "UC", nil, false, true, "TB" },
	{ "lf port to tb, im in the undercity", false, "UC", nil, false, true, "TB" },
	{ "wtb port to org", false, "UC", nil, false, false, "OG" },
	{ "wtb port org to uc", false, "OG", nil, false, false, "UC" },
	{ "org", true, "UC", nil, false, false, "OG" },
	{ "port to tb, not in org", true, "UC", nil, false, false, "TB" },
	{ "port to org or tb pls", true, "UC", nil, false, false, "OG" },
	{ "port to tb pls im in a hurry", true, "UC", nil, false, false, "TB" },
	{ "can i get a port to tb from you", true, "UC", nil, false, false, "TB" },
	{ "port to tb, im in front of you", true, "UC", nil, false, true, "TB" },
	{ "port to tb pls, im at the bank", true, "UC", nil, false, false, "TB" },
	-- not clear: no invite by itself
	{ "port in org", true, "UC", nil, true, false, "OG" },
	{ "wtb port org to tb", false, "UC", "OG", true, false, "TB" },
	{ "port to tb, not in uc yet", true, "UC", nil, true, false, "TB" },
	{ "wtb port to tb, im in gadgetzan", false, "UC", nil, true, false, "TB" },
	{ "im in thunder bluff", true, "UC", "TB", true, false, nil },
	{ "wtb port to tb from the barrens", false, "UC", nil, true, false, "TB" },
	{ "im in uc, from org, port to tb", true, "UC", nil, true, false, "TB" },
	-- our city named, and they are not in it, or do not say so
	{ "are you in uc?", true, "UC", nil, false, false, nil },
	{ "are you still in uc", true, "UC", nil, false, false, nil },
	{ "ok so u are in uc", true, "UC", nil, false, false, nil },
	{ "im not even in uc", true, "UC", nil, true, false, nil },
	{ "im not yet in uc, port to tb", true, "UC", nil, true, false, "TB" },
	{ "im not in the undercity, port to tb", true, "UC", nil, true, false, "TB" },
	{ "omw, will be in uc in 10 min, port to tb", true, "UC", nil, true, false, "TB" },
	{ "port to tb, ill be in uc in 5 min", true, "UC", nil, true, false, "TB" },
	{ "port to tb when im in uc", true, "UC", nil, true, false, "TB" },
	{ "im here now, port to tb", true, "UC", nil, false, true, "TB" },
	{ "ok im in uc now", true, "UC", nil, false, true, nil },
	-- from a city to ours
	{ "WTB port UC to Org", false, "OG", "UC", true, false, nil },
	{ "wtb port uc -> org", false, "OG", "UC", true, false, nil },
	{ "LF mage port UC>OG 1g", false, "OG", "UC", true, false, nil },
	{ "uc to org pls", true, "OG", "UC", true, false, nil },
	{ "wtb port uc to tb", false, "UC", nil, false, false, "TB" },
	{ "WTB port org to tb and water pls", false, "UC", "OG", true, false, "TB" },
	-- two wishes
	{ "WTB port to Org/TB", false, "UC", nil, false, false, "OG" },
	{ "WTB portal Org & TB", false, "UC", nil, false, false, "OG" },
	-- other places, and no place
	{ "WTB port to TB, in STV", false, "UC", nil, true, false, "TB" },
	{ "port to tb, currently at crossroads", true, "UC", nil, true, false, "TB" },
	{ "port to tb im standing in brill", true, "UC", nil, true, false, "TB" },
	{ "wrong city sorry, port to tb", true, "UC", nil, true, false, "TB" },
	{ "im in desperate need of a port to tb", true, "UC", nil, false, false, "TB" },
	{ "port to tb, im in the war quarter", true, "UC", nil, false, false, "TB" },
	{ "port to tb im in no hurry", true, "UC", nil, false, false, "TB" },
}
for _, c in ipairs(whereCases) do
	local known = { OG = c[3] ~= "OG" or nil, UC = c[3] ~= "UC" or nil, TB = true }
	local req = P.parse(c[1], c[2], known, c[3]) or {}
	local from, away, here = P.whereabouts(c[1], c[3])
	local ok = from == c[4] and away == c[5] and here == c[6] and (req.dest == c[7] or c[3] == nil)
	if not ok then bad = bad + 1 end
	print(string.format("%s where   %-42s here=%-3s -> from=%s elsewhere=%s here=%s dest=%s", ok and "ok  " or "FAIL", c[1], tostring(c[3]),
		tostring(from), tostring(away), tostring(here), tostring(req.dest)))
end
do -- "if" is Ironforge, or the word: either way no invite by itself
	local a = P.whereabouts("port to sw pls, im in if", "DN")
	local b, away = P.whereabouts("port to sw, im in if you can now", "DN")
	local _, gone, here = P.whereabouts("port to sw, im in if", "IF")
	local c = P.whereabouts("LF port to darn, in IF", "SW")
	local d = P.whereabouts("WTB port IF > Darn", "SW")
	local same = true
	for _, line in ipairs({ "LF port to SW, im in IF!", "im in IF, 1g", "WTB port to Darn from IF, tipping 1g", "WTB port from IF -> Darnassus" }) do
		local f, g = P.whereabouts(line, "IF")
		if f or g then same = false; print("FAIL where in Ironforge: " .. line) end
	end
	if a ~= "IF" or b ~= nil or not away or gone or not here or c ~= "IF" or d ~= "IF" or not same then bad = bad + 1; print("FAIL where: im in if") end
end
-- { line, asks for an invite in so many words, wants none }
for _, c in ipairs({
	{ "inv", true, false }, { "inv pls", true, false }, { "invite me pls", true, false }, { "can you inv me", true, false },
	{ "inv tb pls", true, false }, { "sorry, inv pls", true, false }, { "hi can u invite me for a port to tb", true, false },
	{ "dont invite me", false, true }, { "don't inv", false, true }, { "stop invite", false, true }, { "stop", false, true },
	{ "why did you invite me", false, true }, { "no", false, true }, { "no thx", false, true }, { "nvm got one", false, true },
	{ "are you a bot?", false, true }, { "reported", false, true }, { "wtf im in org", false, true },
	{ "you inv me again", false, false }, { "u inv me", false, false }, { "what is this invite", false, false },
	{ "got your inv", false, false }, { "ty for inv", false, false }, { "port to tb pls", false, false },
	{ "no.", false, true }, { "no!", false, true }, { "nope", false, true }, { "lol no", false, true }, { "no im good", false, true },
	{ "quit inviting me", false, true }, { "why are you inviting me", false, true }, { "pls dont send invites", false, true },
	{ "not inviting me again pls", false, true }, { "i didnt want an invite", false, true }, { "why inv", false, true },
	{ "go away", false, true }, { "nty", false, true }, { "found one ty", false, true }, { "got a port already ty", false, true },
	{ "ty got portal", false, true }, { "already there ty", false, true }, { "is this an addon?", false, true },
	{ "port to tb pls dont need water", false, false }, { "port to tb, no need for food", false, false },
	{ "i already have water, port to tb pls", false, false }, { "port to tb, got one gold", false, false },
	{ "hi u got one for tb? port", false, false }, { "got a port to tb?", false, false }, { "no hs, port to tb", false, false },
	{ "dont need port to tb anymore", false, true }, { "already got tb port", false, true }, { "no problem", false, false },
	{ "didnt get the invite", false, false }, { "no inv yet", false, false },
	{ "can i get an inv", true, false }, { "send inv pls", true, false }, { "inv ty", true, false }, { "inv asap", true, false },
	{ "inv when you can", true, false }, { "inv 1", true, false }, { "hey can u inv me real quick", true, false },
	{ "sorry was afk, can you inv again", true, false }, { "inv me again pls", true, false },
	{ "can i inv you?", false, false }, { "invite?", false, false },
}) do
	local t = c[1]
	local ok = P.wantsInvite(t) == c[2] and P.refuses(t) == c[3]
	-- a first "inv" in other words is invited; a question about the invite is not
	local doubt = ({ ["what is this invite"] = true, ["you inv me again"] = true, ["u inv me"] = true, ["got your inv"] = true,
		["ty for inv"] = true, ["can i inv you?"] = true })[t]
	if doubt and not P.doubtsInvite(t) then ok = false end
	if not ok then bad = bad + 1 end
	print(string.format("%s invite  %-36s -> wants=%s refuses=%s", ok and "ok  " or "FAIL", c[1], tostring(P.wantsInvite(t)), tostring(P.refuses(t))))
end
local tr = ns.T("Tıkla ya da atadığın tuşa bas, İŞĞ çöü")
print("T(): " .. tr)
if tr ~= "Tikla ya da atadigin tusa bas, ISG çöü" then bad = bad + 1; print("FAIL transliteration") end
ns.realLetters = true
if ns.T("ış") ~= "ış" then bad = bad + 1; print("FAIL realLetters") end
ns.realLetters = nil
print(bad == 0 and "ALL PARSER CASES PASS" or (bad .. " PARSER CASE(S) FAILED"))
if bad > 0 then error("parser cases failed") end

-- Lines of the second check: where the player is, a no, an ask for the invite, a doubt, and thanks for what they got
do
	local bad = 0
	local function check(what, text, got, want)
		if (got and true or false) ~= want then bad = bad + 1; print(string.format("FAIL %-9s %-45s got %s", what, text, tostring(got))) end
	end
	for _, c in ipairs({
		{ "port to tb, im in uc coming to you now", "UC", false, true },
		{ "im in uc running to bank", "UC", false, true },
		{ "WTB port to TB im in uc going to raid", "UC", false, true },
		{ "port to tb im in uc in a hurry", "UC", false, true },
		{ "im in uc in a min", "UC", true, false },
		{ "coming to uc, port to tb", "UC", true, false },
		{ "you here now?", "UC", false, false },
		{ "u here now", "UC", false, false },
		{ "anyone here now", "UC", false, false },
		{ "is the mage here now", "UC", false, false },
		{ "almost here now", "UC", false, false },
		{ "when im here", "UC", false, false },
		{ "ill whisper when im here", "UC", false, false },
		{ "im near you? no", "UC", false, false },
		{ "port to tb im here in grom gol", "UC", true, false },
		{ "im here in uc", "UC", false, true },
		{ "im here in org", "UC", true, false },
		{ "im in uc tomorrow", "UC", false, false },
		{ "im uc tomorrow", "UC", false, false },
		{ "im in uc around 8", "UC", false, false },
		{ "im in uc next", "UC", false, false },
		{ "i thought im in uc lol", "UC", false, false },
		{ "so im in uc?", "UC", false, false },
		{ "im in uc next to bank", "UC", false, true },
		{ "port to tb, omw", "UC", true, false },
		{ "just left org, heading to you", "UC", true, false },
		{ "not in the city yet", "UC", true, false },
		{ "just got here, port to tb pls", "UC", false, false },
		{ "im on my way", "UC", true, false },
		{ "be there in 5", "UC", true, false },
		{ "ill be there in 10 min", "UC", true, false },
		{ "almost there", "UC", true, false },
		{ "almost at uc", "UC", true, false },
		{ "taking the zep to uc", "UC", true, false },
		{ "i need to get to uc first", "UC", true, false },
		{ "port to tb, omw to you", "UC", false, false },
		{ "im in a dungeon", "UC", true, false },
		{ "im in raid rn", "UC", true, false },
		{ "im in uc where r u?", "UC", false, true },
		{ "im in uc, are you at the bank?", "UC", false, true },
		{ "im here where r u", "UC", false, true },
		{ "im back in uc", "UC", false, true },
		{ "im at the bank in uc", "UC", false, true },
		{ "in uc now", "UC", false, true },
		{ "back in uc", "UC", false, true },
		{ "arrived in uc", "UC", false, true },
		{ "made it to uc", "UC", false, true },
		{ "i got to uc", "UC", false, true },
		{ "havent made it to uc", "UC", false, false },
		{ "at uc bank", "UC", false, true },
		{ "port to tb, uc bank", "UC", false, false },
		{ "port tb uc bank", "UC", false, false },
		{ "port to tb - uc", "UC", false, false },
		{ "wtb port uc - org", "OG", true, false },
		{ "wtb port uc 2 org", "OG", true, false },
		{ "WTB PORT UC ORG", "OG", true, false },
		{ "wtb port org - uc", "OG", false, false },
		{ "wtb port to uc", "OG", false, false },
		{ "WTB port to IF, im in SW", "SW", false, true },
		{ "WTB port to IF. Im in SW", "SW", false, true },
		{ "WTB port to IF, im at SW bank", "SW", false, true },
		{ "WTB port to darn, im IF", "SW", true, false },
		{ "WTB port to darn, IF bank", "SW", true, false },
		{ "port to darn if you can", "SW", false, false },
		{ "port to darn, im in sw if you can come", "SW", false, true },
	}) do
		local _, away, here = P.whereabouts(c[1], c[2])
		check("elsewhere", c[1], away, c[3]); check("here", c[1], here, c[4])
	end
	for text, want in pairs({
		["can i have a port to tb"] = false,
		["can i have a port to tb?"] = false,
		["could i have a portal to org?"] = false,
		["can i have a port?"] = false,
		["may i have a port to tb ty"] = false,
		["hey got a port to tb?"] = false,
		["hi got port to org?"] = false,
		["any1 have a port to tb?"] = false,
		["any mages have a portal to org?"] = false,
		["you guys got a portal to org?"] = false,
		["water not needed, port to tb"] = false,
		["not looking for water, port to tb"] = false,
		["is 1g enough"] = false,
		["lf port to tb, not going to wait long"] = false,
		["hi i got a port ty"] = true,
		["i have a port already ty"] = true,
		["no port needed"] = true,
		["port not needed"] = true,
		["got my port ty"] = true,
		["im not looking for port anymore"] = true,
		["i took a port from someone else"] = true,
		["i dont want to go to tb"] = true,
		["fu"] = true,
		["changed my mind"] = true,
		["someone else ported me"] = true,
		["what is this, why do i get invites"] = true,
		["fk off"] = true,
		["screw off"] = true,
		["shut up"] = true,
		["uninvite me"] = true,
		["thats enough"] = true,
		["blocked"] = true,
		["thats 3 invites"] = true,
		["3rd invite now"] = true,
		["nooo"] = true,
		["ive said no 3 times"] = true,
	}) do check("refuses", text, (P.refuses(text)), want) end
	for text, want in pairs({
		["wrong invite"] = false,
		["wrong inv mate"] = false,
		["bad inv"] = false,
		["invite declined"] = false,
		["it was an inv"] = false,
		["can i inv"] = false,
		["i can inv"] = false,
		["i will inv"] = false,
		["inv me in 5"] = false,
		["inv back in 10"] = false,
		["wrong button inv again"] = true,
		["sorry declined inv again"] = true,
		["can i get an inv"] = true,
	}) do check("wants", text, (P.wantsInvite(text)), want) end
	for text, want in pairs({
		["saw ur ad, inv pls"] = false,
		["saw your msg, inv pls"] = false,
		["got your message, inv me"] = false,
		["hey got room? inv me"] = false,
		["whats up, inv pls"] = false,
		["inv pls got gold"] = false,
		["who inv me"] = true,
		["whats this inv"] = true,
		["can i inv"] = true,
	}) do check("doubt", text, (P.doubtsInvite(text)), want) end
	for _, text in ipairs({ "ty for the port", "thanks for port", "thx for the quick port!", "great port ty", "tyvm for portal", "ty for the water" }) do check("thanks", text, P.parse(text, true, nil, "UC"), false) end
	for _, text in ipairs({ "ty for the port, can i get one to tb too", "port to tb pls ty", "port pls, thanks", "thanks, port to tb" }) do check("a request", text, P.parse(text, true, nil, "UC"), true) end
	if bad > 0 then error(bad .. " lines of the second check failed") end
	print("OK the lines of the second check")
end
