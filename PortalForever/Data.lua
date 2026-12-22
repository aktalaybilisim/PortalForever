local ADDON, ns = ...

ns.VERSION = "0.5.17"
ns.PORTAL_SECONDS = 60 -- a mage portal stays open one minute

-- The game's fonts (Friz Quadrata in tooltips and buttons) have no ş, ğ, ı, Ş, Ğ, İ: they show as boxes. Every text
-- the addon shows goes through ns.T, which writes them as s, g, i (ç, ö, ü are in the fonts and stay).
-- ns.realLetters = true (/pf harf) keeps the real letters, for a font that has them.
local LETTERS = {
	["\196\177"] = "i", ["\196\176"] = "I", -- ı İ
	["\196\159"] = "g", ["\196\158"] = "G", -- ğ Ğ
	["\197\159"] = "s", ["\197\158"] = "S", -- ş Ş
}
function ns.T(s)
	if type(s) ~= "string" or ns.realLetters then return s end
	return (s:gsub("[\196\197][\128-\191]", LETTERS))
end

-- Interface language: "en" (the default) or "tr", from the saved settings (Settings tab, or /pf lang en|tr). Every
-- text the addon shows is written in both at the place it is used: ns.L("Türkçe", "English") gives the one of the
-- chosen language. The windows are built once, so a change needs a /reload. The whispers to players are English in
-- both (they are templates the player can edit).
ns.lang = "en"
function ns.L(tr, en)
	if ns.lang == "tr" or en == nil then return tr end
	return en
end
function ns.isTr() return ns.lang == "tr" end

-- Key binding labels (Esc > Key Bindings > Portal Forever). That window always uses Friz Quadrata. Set at login,
-- once the language is known; the window reads them when it opens.
BINDING_HEADER_PORTALFOREVER = "Portal Forever"
function ns.setBindingNames()
	_G["BINDING_NAME_CLICK PortalForeverActionButton:LeftButton"] =
		ns.T(ns.L("Sıradaki işlem (portal / su / yemek / trade)", "Next action (portal / water / food / trade)"))
	BINDING_NAME_PORTALFOREVER_TOGGLE = ns.T(ns.L("Pencereyi aç / kapat", "Open / close the window"))
end
ns.setBindingNames()

-- ---------------------------------------------------------------------------------------------
-- Destinations. Spell IDs and map IDs are the Classic ones, the same ones Mage Taxi uses on WoW Forever.
-- aliases: matched as whole words anywhere in the message.
-- guarded: short words that are also normal English ("if"), matched only next to a portal word or alone in a whisper.
ns.DEST = {
	SW = { name = "Stormwind", short = "SW", faction = "Alliance", portal = 10059, teleport = 3561, map = 1453,
		icon = "Interface\\Icons\\Spell_Arcane_PortalStormWind",
		aliases = { "stormwind", "storm wind", "stromwind", "stormwnd", "sw" } },
	IF = { name = "Ironforge", short = "IF", faction = "Alliance", portal = 11416, teleport = 3562, map = 1455,
		icon = "Interface\\Icons\\Spell_Arcane_PortalIronForge",
		aliases = { "ironforge", "iron forge", "ironforg", "irongforge" }, guarded = { "if" } },
	DN = { name = "Darnassus", short = "Darn", faction = "Alliance", portal = 11419, teleport = 3565, map = 1457,
		icon = "Interface\\Icons\\Spell_Arcane_PortalDarnassus",
		aliases = { "darnassus", "darnasus", "darnassuss", "darnas", "darna", "darn", "dn" } },
	OG = { name = "Orgrimmar", short = "Org", faction = "Horde", portal = 11417, teleport = 3567, map = 1454,
		icon = "Interface\\Icons\\Spell_Arcane_PortalOrgrimmar",
		aliases = { "orgrimmar", "orgrimar", "orgrimmer", "orgri", "ogri", "orgi", "org", "og" } },
	UC = { name = "Undercity", short = "UC", faction = "Horde", portal = 11418, teleport = 3563, map = 1458,
		icon = "Interface\\Icons\\Spell_Arcane_PortalUnderCity",
		aliases = { "undercity", "under city", "undercty", "uc" } },
	TB = { name = "Thunder Bluff", short = "TB", faction = "Horde", portal = 11420, teleport = 3566, map = 1456,
		icon = "Interface\\Icons\\Spell_Arcane_PortalThunderBluff",
		aliases = { "thunder bluff", "thunderbluff", "thunderbuff", "tbluff", "bluff", "tb" } },
}
ns.DEST_ORDER = { "SW", "IF", "DN", "OG", "UC", "TB" }

-- A key binding per city (Bindings.xml, the hidden buttons in UI.lua). The other faction's rows do nothing.
for _, code in ipairs(ns.DEST_ORDER) do
	_G["BINDING_NAME_CLICK PortalForeverPortal_" .. code .. ":LeftButton"] = "Portal: " .. ns.DEST[code].name
end

-- Capitals by map ID and by zone name (the name is the fallback when the map ID differs).
ns.CITY_MAPS, ns.CITY_NAMES = {}, {}
for _, d in pairs(ns.DEST) do
	ns.CITY_MAPS[d.map] = true
	ns.CITY_NAMES[d.name:lower()] = true
end

-- ---------------------------------------------------------------------------------------------
-- Conjure spells: every rank, lowest first. The button casts the spell by name, which casts the highest rank known.
ns.CONJURE_WATER = { 5504, 5505, 5506, 6127, 10138, 10139, 10140 }
ns.CONJURE_FOOD = { 587, 597, 990, 6129, 10144, 10145, 28612 }
-- The level a player needs to eat or drink what each rank conjures (Conjured Water 1 ... Crystal Water 55), for {conj}.
ns.CONJURE_LEVELS = { 1, 5, 15, 25, 35, 45, 55 }

-- Conjured items, best first (Crystal Water ... Conjured Water, Cinnamon Roll ... Muffin).
ns.WATER_ITEMS = { 8079, 8078, 8077, 3772, 2136, 2288, 5350 }
ns.FOOD_ITEMS = { 22895, 8076, 8075, 1487, 1114, 1113, 5349 }
ns.STACK_SIZE = 20

-- WoW Forever item: "Teleport to a party member. Both you and the target must be resting at an inn or city." Found in
-- the bags by name (its item ID is kept once seen).
ns.SCROLL_NAME = "Scroll of Liminal Passage"
ns.ICON_SCROLL = "Interface\\Icons\\INV_Scroll_06"
ns.SCROLL_ITEM = 213548 -- its item on WoW Forever: there it is found in any language
ns.SCROLL_SPELL = 434752 -- what the scroll casts
ns.SLEEPING_BAG_AURA = 1331671 -- Cozy Sleeping Bag: the game says "resting", the scroll does not work on it
-- Travel (WoW Forever only): the zones with an inn, lowest level first. A, H: the towns with an inn for that faction, as
-- the player search names them; a zone without the key has none. Names are English: in another language the search
-- still works, only the "in an inn town" mark is missing. An inn building with a name of its own is listed too.
ns.TRAVEL_ZONES = {
	{ map = 1429, name = "Elwynn Forest", A = { "Goldshire", "Lion's Pride Inn" } },
	{ map = 1426, name = "Dun Morogh", A = { "Kharanos", "Thunderbrew Distillery" } },
	{ map = 1438, name = "Teldrassil", A = { "Dolanaar" } },
	{ map = 1411, name = "Durotar", H = { "Razor Hill" } },
	{ map = 1412, name = "Mulgore", H = { "Bloodhoof Village" } },
	{ map = 1420, name = "Tirisfal Glades", H = { "Brill", "Gallows' End Tavern" } },
	{ map = 2521, name = "Zephras Isle", A = { "Valanaar", "Shen'dar Village" }, H = { "Valanaar", "Shen'dar Village" } },
	{ map = 1436, name = "Westfall", A = { "Sentinel Hill" } },
	{ map = 1432, name = "Loch Modan", A = { "Thelsamar", "Stoutlager Inn" } },
	{ map = 1439, name = "Darkshore", A = { "Auberdine" } },
	{ map = 1421, name = "Silverpine Forest", H = { "The Sepulcher" } },
	{ map = 1413, name = "The Barrens", A = { "Ratchet" }, H = { "The Crossroads", "Ratchet", "Camp Taurajo" } },
	{ map = 1433, name = "Redridge Mountains", A = { "Lakeshire", "Lakeshire Inn" } },
	{ map = 1442, name = "Stonetalon Mountains", A = { "Stonetalon Peak" }, H = { "Sun Rock Retreat" } },
	{ map = 1440, name = "Ashenvale", A = { "Astranaar" }, H = { "Splintertree Post" } },
	{ map = 1431, name = "Duskwood", A = { "Darkshire", "Scarlet Raven Tavern" } },
	{ map = 1424, name = "Hillsbrad Foothills", A = { "Southshore" }, H = { "Tarren Mill" } },
	{ map = 1437, name = "Wetlands", A = { "Menethil Harbor", "Deepwater Tavern" } },
	{ map = 1441, name = "Thousand Needles", H = { "Freewind Post" } },
	{ map = 1416, name = "Alterac Mountains", A = { "Dalaran", "City of Dalaran" }, H = { "Dalaran", "City of Dalaran" } },
	{ map = 1417, name = "Arathi Highlands", H = { "Hammerfall" } },
	{ map = 1443, name = "Desolace", A = { "Nijel's Point" }, H = { "Shadowprey Village" } },
	{ map = 1434, name = "Stranglethorn Vale", A = { "Booty Bay", "The Salty Sailor Tavern" },
		H = { "Booty Bay", "The Salty Sailor Tavern", "Grom'gol Base Camp" } },
	{ map = 1445, name = "Dustwallow Marsh", A = { "Theramore Isle" } },
	{ map = 1418, name = "Badlands", H = { "Kargath" } },
	{ map = 1435, name = "Swamp of Sorrows", H = { "Stonard" } },
	{ map = 2548, name = "Riverglades", A = { "Farholde Keep", "Powderfuse Port" }, H = { "Rog'mar", "Powderfuse Port" } },
	{ map = 2652, name = "Shen'dralas", A = {}, H = {} }, -- an inn for both; the town's name is not known yet
	{ map = 1425, name = "The Hinterlands", A = { "Aerie Peak" }, H = { "Revantusk Village" } },
	{ map = 1444, name = "Feralas", A = { "Feathermoon Stronghold" }, H = { "Camp Mojache" } },
	{ map = 1446, name = "Tanaris", A = { "Gadgetzan" }, H = { "Gadgetzan" } },
	{ map = 1447, name = "Azshara", A = { "Talrendis Point" } },
	{ map = 1451, name = "Silithus", A = { "Cenarion Hold" }, H = { "Cenarion Hold" } },
	{ map = 1423, name = "Eastern Plaguelands", A = { "Light's Hope Chapel" }, H = { "Light's Hope Chapel" } },
	{ map = 1452, name = "Winterspring", A = { "Everlook" }, H = { "Everlook" } },
	-- Mount Hyjal (2482) is left out: the scroll says "Invalid target" in Cradle of Tranquility and Mourning's Rest (tried
	-- in the game, December 2026), though both were on the list of innkeepers we had.
}
-- "Magically open a lock of difficulty 125 or lower." Used on the lockbox in the trade window's bottom slot.
ns.UNLOCK_NAME = "Scroll of Khadgar's Unlocking"
ns.ICON_UNLOCK = "Interface\\Icons\\INV_Scroll_06"

-- The capitals and their quarters as the player search names them (AreaTable; Ask.lua).
ns.CITY_AREAS = { SW = { 1519, 1617, 17203 }, IF = { 1537 }, DN = { 1657, 1658, 1659, 1660, 1661, 1662 }, OG = { 1637 }, UC = { 1497 },
	TB = { 1638, 1639, 1640, 1641, 2197 } }

-- Raid target icons, for the mark over our head (index = the game's raid target number).
ns.MARKS = { "Yıldız", "Daire", "Elmas", "Üçgen", "Ay", "Kare", "Çarpı", "Kurukafa" }
ns.MARKS_EN = { "star", "circle", "diamond", "triangle", "moon", "square", "cross", "skull" } -- for {mark} in whispers
-- the icon's name in the interface language ("Yıldız" / "Star")
function ns.markName(i)
	local en = ns.MARKS_EN[i] or ""
	return ns.L(ns.MARKS[i], en:sub(1, 1):upper() .. en:sub(2))
end
ns.MARK_TEXTURE = "Interface\\TargetingFrame\\UI-RaidTargetingIcon_"

ns.ICON_WATER ="Interface\\Icons\\INV_Drink_18"
ns.ICON_FOOD = "Interface\\Icons\\INV_Misc_Food_73CinnamonRoll"
ns.ICON_TRADE = "Interface\\Icons\\INV_Misc_Coin_02"
-- Rune of Portals, the portal reagent. At RUNE_WARN or fewer every drop is announced; at 0 portal requests are not
-- taken, the portal step stops and the advert is not sent.
ns.RUNE_PORTALS = 17032
ns.RUNE_WARN = 2
ns.ICON_RUNE = "Interface\\Icons\\INV_Misc_Rune_08"
ns.ICON_INVITE = "Interface\\Icons\\INV_Letter_15" -- the step that invites the next request
ns.ICON_WHO = "Interface\\Icons\\INV_Misc_Spyglass_03" -- the step that looks up the next customer's city
ns.ICON_KICK ="Interface\\Icons\\Ability_Vanish" -- the step that removes served customers from the group
-- Arcane Intellect for customers who use mana: every rank, lowest first, and the level each rank is learned at. A rank
-- lands only on a player at most 10 levels below that ("target is too low level"). Arcane Brilliance counts as had.
ns.ARCANE_INT = { 1459, 1460, 1461, 10156, 10157 }
ns.ARCANE_INT_LEVELS = { 1, 14, 28, 42, 56 }
ns.ARCANE_INT_AURAS = { 1459, 1460, 1461, 10156, 10157, 23028 }
ns.ICON_INT = "Interface\\Icons\\Spell_Holy_MagicalSentry"
-- The addon's own logo (Media\Logo.tga, drawn by tools\make_logo.py): window portrait, addon list, the bar when idle.
ns.LOGO = "Interface\\AddOns\\PortalForever\\Media\\Logo"
ns.ICON_IDLE = ns.LOGO

-- ---------------------------------------------------------------------------------------------
-- Settings. Every key missing from the saved settings is filled from here at login.
ns.DEFAULTS = {
	portalConfirm = true,   -- while the service is on, our own portal needs a second click
	enabled = false,        -- the service itself (the big ON/OFF switch)
	autoInvite = true,      -- invite a player as soon as a request is seen (other mages are quick too); false: with the one-key button
	askFirst = false,       -- who does not say where they are is asked in a whisper first, and invited on a yes (Ask.lua)
	sameCity = false,       -- ... or looked up with /who first, from the one-key button
	askDeclined = true,     -- who declines our invite for the first time: ask whether to invite them again
	refuseMages = true,     -- stay out of other mages' groups while the service is on
	declineWait = 5,        -- minutes before who declined may be invited by itself again (1-60)
	autoWhisper = true,     -- send the whisper templates below
	varyText = true,        -- each text has a few versions (ns.VARIANTS, or the player's own), never the same one twice in a row
	citiesOnly = true,      -- listen to public chat only in a capital
	sellPortals = true,
	sellWater = true,
	sellFood = true,
	sellLockbox = true,     -- open lockboxes (with the scroll, while the box sits in the trade window)
	lockboxSkill = 125,     -- the highest lockbox level we can open, shown in the advert
	closeWhispers = true,   -- while the service is on, close whisper tabs that stayed quiet this long
	closeWhisperDelay = 45, -- seconds
	chatTab = true,         -- customers' whispers, group chat and our own lines go to a "Portal" window of their own (service on)
	chatKeep = false,       -- ... and stay in the other chat windows too
	chatDock = false,       -- always false since 0.5.9 (a tab in the game's chat broke the game's whisper tabs)
	tipFirst = false,       -- arm the portal only after the player traded a tip
	autoTrade = true,       -- unused since 0.3.1: the client allows a trade only from a click, the one-key button offers it
	tipTrade = true,        -- the button offers portal customers a trade for the tip (before the portal with tipFirst, after it otherwise)
	autoFillTrade = true,   -- put the water/food stacks into the trade window
	waterStacks = 2,        -- stacks given when the player does not say how many
	foodStacks = 1,
	keepWater = 2,          -- stacks to keep ready; the button conjures when there are fewer
	keepFood = 1,
	buffInt = true,         -- Arcane Intellect on a grouped customer who uses mana, once nothing else waits on the key
	buffIntMana = 20,       -- ... not while our own mana is below this percent (0-100)
	bonusOn = true,         -- a big tip gets water and food as a gift, put into the same trade window
	bonusMinCopper = 5000,  -- the smallest tip that gets the gift, in copper (50 silver); set as gold / silver / copper
	bonusWater = 1,         -- gift stacks
	bonusFood = 1,
	remoteOn = true,        -- answer stuck players (no hearthstone): go to them with the scroll and open the portal there
	remoteTipFirst = true,  -- there: open their portal only after they traded a tip
	remotePrice = "1g+ tip", -- {rprice}
	autoKick = true,        -- remove a served customer from the group
	kickDelay = 45,         -- seconds after the portal (or the trade) before the removal
	autoRaid = false,       -- turn the party into a raid when it is full
	selfMark = true,        -- while the service is on and we are in a group: a raid target icon over our head
	selfMarkIcon = 1,       -- 1 star, 2 circle, 3 diamond, 4 triangle, 5 moon, 6 square, 7 cross, 8 skull
	sound = true,
	screenAlert = true,     -- a new request (and the city named later) in big letters in the middle of the screen
	realLetters = false,    -- true: show ş ğ ı as they are (/pf harf); false: s g i, which every game font has
	-- lang: "en" or "tr", no default here: a new install gets "en", settings saved before 0.4.0 keep "tr" (Core start)
	partyAnnounce = true,   -- one line in party chat when a portal is up
	inviteCooldown = 120,   -- seconds before the same player can be invited again
	listenTrade = true,
	listenGeneral = true,
	listenOther = true,     -- Services, LookingForGroup, World and similar channels
	listenSay = true,       -- /say
	listenYell = true,      -- /yell
	chanListen = {},        -- channel key ("trade", "lookingforgroup") -> listened to; unset: the three boxes above
	listenWhisper = true,
	-- the chats the advert goes to, in turn (one per click): "say", "yell" or a channel key ("trade", "world");
	-- unticked ones are kept as false (before 0.5.10: adChannel, one channel)
	words = { cities = {} }, -- the player's own words (Words.lua): portal, water, food, ask, invite, stop, ignore, cities
	adChannels = { trade = true },
	portalAdOn = true,      -- while our portal stands, the horn and the countdown call customers to it (msg.portalAd)
	portalUpWhisper = true, -- who joins for the open portal is told it is up (msg.portalUp)
	adLinks = true,         -- {dests} in the advert as clickable portal spell links
	adRemind = 5,           -- minutes after the last advert before the advert button asks for a new one (0 = never)
	price = "Free, tips welcome", -- shown in messages as {price}
	ignore = {},
	hideInCombat = true,    -- the bar and the window hide in combat (the game's secure state driver)
	noTipWhisper = false,   -- a whisper to who got something and left without a tip (since 0.5.13 only when switched on)
	blacklistAsk = true,    -- a customer who got something and left without a tip: say it, and ask whether to blacklist
	blacklist = {},         -- lower-case name -> { name, at }
	ui = {},
	msg = {
		-- {city}: where we stand (Trade chat is shared by the capitals: the player may be in another one)
		invite = "Hi {name}! Inviting you for {service}. I'm in {city}. {price} :)",
		-- to who asked and did not say where they are: a yes is invited (askFirst). Empty: nobody is asked
		askPlace = "Hi {name}! I'm a mage in {city} and can help with {service}. Are you in {city} too? Reply 'yes' and I'll invite you :)",
		whereTo = "Hi {name}! Inviting you, I'm in {city}. Where do you want to go? ({dests}) {price} :)",
		portalUp = "Portal to {dest} is up, click it! Safe travels :)",
		-- sent from the horn (or a click on the portal countdown) while our portal stands: {secs} seconds left,
		-- {route} "UC 2 Orgrimmar" in a chat channel and "to Orgrimmar" when said or yelled
		portalAd = "Portal {route} is open for {secs} more sec! Want in? /w me 'inv {dest}' :)",
		trade = "Opening trade for your {service}.",
		thanks = "Thank you for the {gold} tip, {name}! Have fun :)",
		full = "Group is full right now, I will invite you in a moment!",
		tipFirst = "Portal price: {price}. Please open trade and tip first, then I will open your portal.",
		-- the answer to a whisper that only asks the price ("50s?", "how much?"); empty: no answer
		priceAnswer = "Hi {name}! {price}. Portals to {dests}{conj}. /w me 'inv' :)",
		-- to a blacklisted player who whispers a request; empty: no answer
		blacklisted = "Sorry {name}, you left without a tip last time, so no service. A tip in a trade clears it.",
		-- to a customer who took the portal (or water, or food) and left the group without a tip; empty: not sent
		noTip = "Hi {name}! I got no tip for {service} this time. A small tip next time would mean a lot, it keeps the portals coming. Safe travels :)",
		-- to a player whose invite failed because they are in a group already; empty: not sent
		joinAsked = "Hi {name}! You are in a group already, so I asked to join it. Let me in for {service} :)",
		inGroup = "Hi {name}! I can't invite you: you are already in a group. Leave it and whisper me 'inv' again, or invite me :)",
		-- {dests} in the advert: "[Portal: Orgrimmar] [Portal: Undercity]" as links, or "portals to Org / UC" as text
		-- {lockbox}: " + lockbox opening (up to 125)" while lockboxes are on sale, nothing otherwise
		-- {from}: "UC 2 " in a chat channel, nothing when said or yelled
		ad = "WTS {from}{dests}{conj}{lockbox}! {price}. /w me 'inv' :)",
		lockbox = "Hi {name}! Open trade and put your lockbox in the bottom slot ('Will not be traded'), I open it for you. {price}",
		-- a stuck player: {dests} here is every portal we know, written out
		remoteAd = "Stuck somewhere without hearthstone? Wait in an inn, I come to you and open a portal to {dests}. {rprice}. /w me 'come' :)",
		remoteInvite = "Hi {name}! I can come to you with a teleport scroll. Please wait inside an inn, next to the innkeeper: it only works there. Where to? ({dests}) Price: {rprice}",
		remoteHere = "I'm here, {name}! Please trade me the tip ({rprice}), then I open your portal to {dest}.",
		-- to a customer who joins the group: {pin} a map pin link to where we stand, {mark} " - look for the star over
		-- my head" while we mark ourselves. Empty: not sent.
		mapPin = "I'm here: {pin}{mark}",
		-- a customer already in our group asks for more (water, food...): the answer goes back where they asked
		-- (group chat or whisper). Empty: no answer.
		added = "Got it, {name}: {service}. I'll open a trade in a moment.",
		-- to a customer who joins and turns out to be above the water/food level we make: {offer} "lvl 35 water".
		-- Empty: not sent.
		lowLevel = "Heads up {name}: the best I can make is {offer}, below your level. Still want it?",
		-- travel (Travel.lua): to a player found in a far zone, one per click. {place} "Camp Mojache in Feralas"
		travelAsk = "Hi {name}! Are you resting at {place}? Could you invite me briefly so I can use Scroll of Liminal Passage to teleport to you? Thank you! :)",
		-- once we stand next to them. Empty: not sent
		travelThanks = "Thank you so much, {name}! Safe travels :)",
	},
}

-- Other ways to say the default texts, so not every player reads the same line (Core.takeText; setting varyText). Each
-- says what the default says, with the same {tokens}. A text the player wrote is not touched: their own versions are
-- written into the box with " // " between them. The adverts are never longer than the default: 255 letters is all.
ns.VARIANTS = {
	invite = {
		"Hey {name}, an invite is on the way for {service}. I'm in {city}. {price} :)",
		"Hello {name}! Sending you an invite for {service}, I'm in {city}. {price}.",
		"Hi {name}, got it: {service}. Inviting you now, I'm in {city}. {price} :)",
		"Hey {name}! Inviting you, I can help with {service}. You'll find me in {city}. {price} :)",
	},
	askPlace = {
		"Hey {name}, I can help with {service}. I'm in {city}, are you here too? Say 'yes' and I'll invite you :)",
		"Hi {name}! Mage in {city} here, happy to help with {service}. Are you in {city} as well? A 'yes' is enough :)",
		"Hello {name}! I'm in {city} and can help with {service}. You too? Just answer 'yes' and I'll send an invite.",
		"Hey {name}! Are you in {city}? I'm here and can help with {service}. Whisper 'yes' for an invite :)",
	},
	whereTo = {
		"Hey {name}, an invite is on the way, I'm in {city}. Which city do you need? ({dests}) {price} :)",
		"Hello {name}! Sending you an invite, I'm in {city}. Where to? ({dests}) {price}.",
		"Hi {name}, inviting you from {city}. Which portal would you like? ({dests}) {price} :)",
		"Hey {name}! I'm in {city}, inviting you now. Where are you heading? ({dests}) {price} :)",
	},
	portalUp = {
		"The portal to {dest} is open, hop in! Have a good trip :)",
		"Your portal to {dest} is ready, just click it. Safe travels!",
		"Here is the portal to {dest}, go ahead and click it :)",
		"Portal to {dest} is open! Enjoy the trip :)",
	},
	portalAd = {
		"Open portal {route}, {secs} sec left! /w me 'inv {dest}' to join :)",
		"My portal {route} is up right now, {secs} sec to go. /w me 'inv {dest}' if you want in!",
		"Still {secs} sec on my portal {route}. /w me 'inv {dest}' and hop in :)",
		"Portal {route} closes in {secs} sec! /w me 'inv {dest}' to catch it :)",
	},
	trade = {
		"Here comes the trade for your {service}.",
		"Sending you a trade for your {service}.",
		"A trade is coming for your {service} :)",
	},
	thanks = {
		"Thanks a lot for the {gold}, {name}! Enjoy :)",
		"{name}, thanks for the {gold} tip! Have a good one :)",
		"Much appreciated, {name}! Thanks for the {gold} :)",
		"Thanks for the {gold} tip, {name}, very kind of you! Safe travels :)",
	},
	full = {
		"My group is full at the moment, I'll invite you as soon as there is room.",
		"Full group right now, you'll get an invite once a spot opens :)",
		"No free spot this second, I'll invite you in a moment :)",
	},
	tipFirst = {
		"The portal: {price}. Please trade me the tip first, then I'll open it for you.",
		"Price for the portal: {price}. Open trade and tip first please, I cast it right after.",
	},
	priceAnswer = {
		"Hey {name}, {price}. I have portals to {dests}{conj}. /w me 'inv' for an invite :)",
		"Hello {name}! {price}. I can open {dests}{conj}. Whisper 'inv' if you want one :)",
		"Hi {name}, {price}. Portals I have: {dests}{conj}. /w me 'inv' and I'll invite you.",
	},
	blacklisted = {
		"Sorry {name}, there was no tip from you last time, so no service. A tip in a trade clears it.",
		"Sorry {name}, I skip who left without a tip last time. A tip in a trade clears it.",
	},
	noTip = {
		"Hey {name}, no tip came for {service} this time. A small one next time helps to keep the portals coming. Safe travels :)",
		"Hi {name}! There was no tip for {service} this time. Next time a small one would be really nice :) Safe travels!",
	},
	joinAsked = {
		"Hey {name}, you're in a group already, so I sent a request to join it. Accept it for {service} :)",
		"Hi {name}! My invite can't reach you in your group, so I asked to join yours, for {service}. Please let me in :)",
	},
	inGroup = {
		"Hey {name}, my invite didn't go through: you're already in a group. Whisper me 'inv' once you left it, or invite me :)",
		"Hi {name}, the game says you are already in a group. Leave it and whisper me 'inv', or invite me instead :)",
	},
	ad = {
		"WTS {from}{dests}{conj}{lockbox}. {price}, /w me 'inv' :)",
		"{price}! WTS {from}{dests}{conj}{lockbox}. /w me 'inv' :)",
		"WTS {from}{dests}{conj}{lockbox}! {price} - /w me 'inv'",
		"WTS {from}{dests}{conj}{lockbox}, {price} :) /w me 'inv'",
	},
	lockbox = {
		"Hey {name}! Trade me and put the lockbox in the bottom slot ('Will not be traded'), I'll open it for you. {price}",
		"Hi {name}, open trade please: the lockbox goes in the bottom slot ('Will not be traded') and I open it there. {price}",
	},
	remoteAd = {
		"No hearthstone and stuck somewhere? Wait in an inn, I'll come to you and open a portal to {dests}. {rprice}. /w me 'come' :)",
		"Stuck without a hearthstone? Go into an inn, I travel to you and open a portal to {dests}. {rprice}. /w me 'come' :)",
	},
	remoteInvite = {
		"Hey {name}! I can travel to you with a teleport scroll, it only works if you wait inside an inn. Where to? ({dests}) Price: {rprice}",
		"Hi {name}, I'll come to you with a teleport scroll. Please stay inside an inn, by the innkeeper. Which city do you need? ({dests}) Price: {rprice}",
	},
	remoteHere = {
		"Made it, {name}! Please trade me the tip ({rprice}) and I open your portal to {dest}.",
		"Here I am, {name}! The tip first please ({rprice}), then your portal to {dest} :)",
	},
	mapPin = {
		"You'll find me here: {pin}{mark}",
		"My spot: {pin}{mark}",
		"I'm standing here: {pin}{mark}",
	},
	added = {
		"Sure, {name}: {service}. I'll open a trade in a moment.",
		"No problem, {name}: {service}. The trade comes in a moment :)",
	},
	lowLevel = {
		"Just so you know, {name}: the best I can make is {offer}, below your level. Do you still want it?",
		"{name}, I can only make {offer}, that is below your level. Still okay for you?",
	},
	travelAsk = {
		"Hey {name}! Are you at {place} right now? A short group invite would let me teleport to you with a Scroll of Liminal Passage. Thank you! :)",
		"Hello {name}! I'd like to teleport to {place} with a Scroll of Liminal Passage. Are you resting there, and could you invite me for a moment? Thanks! :)",
		"Hi {name}, quick favor: if you are at {place}, could you invite me briefly? My Scroll of Liminal Passage takes me to you then. Thank you! :)",
	},
	travelThanks = {
		"Thanks a lot, {name}! Have a great day :)",
		"Made it, thank you {name}! Safe travels :)",
		"That helped a lot, {name}, thank you! :)",
	},
}

-- Earlier default texts: a saved text still equal to one of them is replaced by the current default at login
-- (a text the player wrote is kept).
ns.OLD_DEFAULTS = {
	-- the first wording, in test builds only: it said "you left" to a customer we removed ourselves
	noTip = { "Hi {name}! You left without a tip for {service}. A small tip next time would mean a lot, it keeps the portals coming. Safe travels :)" },
	invite = { "Hi {name}! Inviting you for {service}. Tips are welcome :)", "Hi {name}! Inviting you for {service}. I'm in {city}. Tips are welcome :)" },
	whereTo = { "Hi {name}! Inviting you. Where do you want to go? ({dests})", "Hi {name}! Inviting you, I'm in {city}. Where do you want to go? ({dests})" },
	portalAd = { "Portal to {dest} is open for {secs} more sec! Want in? /w me 'inv {dest}' :)" },
	ad = {
		"[Portals] Mage portals to {dests} + conjured water & food! /w me 'inv' - tips welcome :)",
		"WTS portals to {dests} + conjured water & food! Price: {price}. /w me 'inv' :)",
		"WTS {dests} + conjured water & food! {price}. /w me 'inv' :)",
		"WTS {dests} + conjured water & food{lockbox}! {price}. /w me 'inv' :)",
	},
	priceAnswer = { "Hi {name}! {price}. Portals to {dests}, conjured water & food too. /w me 'inv' :)" },
	price = { "tips", "free, tips welcome" },
	-- until 0.5.14: the scroll was thought to work anywhere in a city
	remoteInvite = { "Hi {name}! I can come to you with a teleport scroll. Please wait inside an inn (or a city), it only works there. Where to? ({dests}) Price: {rprice}" },
}

-- What the message tokens mean, shown in the settings window.
function ns.tokensHelp()
	return ns.L("{name} oyuncu  {dest} şehir  {city} bulunduğun yer  {dests} açabildiğin şehirler  {from} reklamın yönü (UC 2)  {service} istek  {price} fiyat  {rprice} yanına gitme fiyatı  {conj} su/yemek seviyesi  {lockbox} kutu açma notu  {gold} gelen tip  {secs} portalın kalan saniyesi  {route} portalın yönü  {pin} harita pinin  {mark} başındaki işaret  {offer} verebildiğin su/yemek seviyesi",
		"{name} player  {dest} city  {city} where you are  {dests} cities you can open  {from} the advert's direction (UC 2)  {service} request  {price} price  {rprice} price to come to them  {conj} water/food level  {lockbox} lockbox note  {gold} tip received  {secs} seconds the portal stays open  {route} the portal's direction  {pin} your map pin  {mark} the icon over your head  {offer} the water/food level you can give")
end
