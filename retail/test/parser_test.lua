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
local tr = ns.T("Tıkla ya da atadığın tuşa bas, İŞĞ çöü")
print("T(): " .. tr)
if tr ~= "Tikla ya da atadigin tusa bas, ISG çöü" then bad = bad + 1; print("FAIL transliteration") end
ns.realLetters = true
if ns.T("ış") ~= "ış" then bad = bad + 1; print("FAIL realLetters") end
ns.realLetters = nil
print(bad == 0 and "ALL PARSER CASES PASS" or (bad .. " PARSER CASE(S) FAILED"))
if bad > 0 then error("parser cases failed") end
