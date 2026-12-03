local dir = "%DIR%"
local ns = {}
assert(loadfile(dir .. "/Data.lua"))("PortalForever", ns)
assert(loadfile(dir .. "/Parser.lua"))("PortalForever", ns)
local P = ns.Parser

local ALLIANCE = { SW = true, IF = true, DN = true }

-- { message, direct, expected (nil = not a request, or a string from describe) }
local cases = {
	{ "WTB port to SW", false, "Portal Stormwind" },
	{ "LF mage port to Ironforge pls", false, "Portal Ironforge" },
	{ "anyone port to if?", false, "Portal Ironforge" },
	{ "need a portal to darn", false, "Portal Darnassus" },
	{ "any mage for SW port?", false, "Portal Stormwind" },
	{ "LF mage port", false, "Portal ?" },
	{ "wtb mage water", false, "Su" },
	{ "WTB 2 stacks of water and food", false, "Su x2 + Yemek" },
	{ "LF mage food and water pls", false, "Su + Yemek" },
	{ "LF mage port to Org", false, nil },                 -- Horde city, Alliance mage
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
	{ "water pls", true, "Su" },
	{ "40 water", true, "Su x2" },
	{ "ty!", true, nil },
	{ "port to org", true, nil },
	{ "stuck in tanaris, hs on cd, any mage port to sw?", false, "Yanına git: Portal Stormwind" },
	{ "no hs, need port", false, "Yanına git: Portal ?" },
	{ "stuck in the quest, help", false, nil },
	{ "stuck no hearth need org", false, nil },             -- Horde city
	{ "can you come to me? i'm in gadgetzan inn", true, "Yanına git: Portal ?" },
	{ "come", true, "Yanına git: Portal ?" },
	{ "hs cd, ironforge pls", true, "Yanına git: Portal Ironforge" },
	{ "LF lockpick", false, "Kutu aç" },
	{ "anyone can open my lockbox?", false, "Kutu aç" },
	{ "need someone to open a lock box pls", false, "Kutu aç" },
	{ "LF lock for summon", false, nil },
	{ "WTS lockpicking, tips", false, nil },
	{ "got a lockbox", false, nil },
	{ "box pls", true, "Kutu aç" },
	{ "port to sw and open my lockbox", true, "Portal Stormwind + Kutu aç" },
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
local tr = ns.T("Tıkla ya da atadığın tuşa bas, İŞĞ çöü")
print("T(): " .. tr)
if tr ~= "Tikla ya da atadigin tusa bas, ISG çöü" then bad = bad + 1; print("FAIL transliteration") end
ns.realLetters = true
if ns.T("ış") ~= "ış" then bad = bad + 1; print("FAIL realLetters") end
ns.realLetters = nil
print(bad == 0 and "ALL PARSER CASES PASS" or (bad .. " PARSER CASE(S) FAILED"))
if bad > 0 then error("parser cases failed") end
