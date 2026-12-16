local ADDON, ns = ...

ns.VERSION = "0.5.12"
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
-- "Magically open a lock of difficulty 125 or lower." Used on the lockbox in the trade window's bottom slot.
ns.UNLOCK_NAME = "Scroll of Khadgar's Unlocking"
ns.ICON_UNLOCK = "Interface\\Icons\\INV_Scroll_06"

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
ns.ICON_KICK ="Interface\\Icons\\Ability_Vanish" -- the step that removes served customers from the group
-- The addon's own logo (Media\Logo.tga, drawn by tools\make_logo.py): window portrait, addon list, the bar when idle.
ns.LOGO = "Interface\\AddOns\\PortalForever\\Media\\Logo"
ns.ICON_IDLE = ns.LOGO

-- ---------------------------------------------------------------------------------------------
-- Settings. Every key missing from the saved settings is filled from here at login.
ns.DEFAULTS = {
	portalConfirm = true,   -- while the service is on, our own portal needs a second click
	enabled = false,        -- the service itself (the big ON/OFF switch)
	autoInvite = true,      -- invite a player as soon as a request is seen
	autoWhisper = true,     -- send the whisper templates below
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
	portalTipSupplies = false, -- hand water/food to a portal-only customer on a big tip
	autoFillTrade = true,   -- put the water/food stacks into the trade window
	waterStacks = 2,        -- stacks given when the player does not say how many
	foodStacks = 1,
	keepWater = 2,          -- stacks to keep ready; the button conjures when there are fewer
	keepFood = 1,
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
	adChannels = { trade = true },
	adLinks = true,         -- {dests} in the advert as clickable portal spell links
	adRemind = 5,           -- minutes after the last advert before the advert button asks for a new one (0 = never)
	price = "Free, tips welcome", -- shown in messages as {price}
	ignore = {},
	hideInCombat = true,    -- the bar and the window hide in combat (the game's secure state driver)
	blacklistAsk = true,    -- a customer who got something and left without a tip: say it, and ask whether to blacklist
	blacklist = {},         -- lower-case name -> { name, at }
	ui = {},
	msg = {
		-- {city}: where we stand (Trade chat is shared by the capitals: the player may be in another one)
		invite = "Hi {name}! Inviting you for {service}. I'm in {city}. Tips are welcome :)",
		whereTo = "Hi {name}! Inviting you, I'm in {city}. Where do you want to go? ({dests})",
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
		inGroup = "Hi {name}! I can't invite you: you are already in a group. Leave it and whisper me 'inv' again, or invite me :)",
		-- {dests} in the advert: "[Portal: Orgrimmar] [Portal: Undercity]" as links, or "portals to Org / UC" as text
		-- {lockbox}: " + lockbox opening (up to 125)" while lockboxes are on sale, nothing otherwise
		ad = "WTS {dests}{conj}{lockbox}! {price}. /w me 'inv' :)",
		lockbox = "Hi {name}! Open trade and put your lockbox in the bottom slot ('Will not be traded'), I open it for you. {price}",
		-- a stuck player: {dests} here is every portal we know, written out
		remoteAd = "Stuck somewhere without hearthstone? Wait in an inn, I come to you and open a portal to {dests}. {rprice}. /w me 'come' :)",
		remoteInvite = "Hi {name}! I can come to you with a teleport scroll. Please wait inside an inn (or a city), it only works there. Where to? ({dests}) Price: {rprice}",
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
	},
}

-- Earlier default texts: a saved text still equal to one of them is replaced by the current default at login
-- (a text the player wrote is kept).
ns.OLD_DEFAULTS = {
	-- the first wording, in test builds only: it said "you left" to a customer we removed ourselves
	noTip = { "Hi {name}! You left without a tip for {service}. A small tip next time would mean a lot, it keeps the portals coming. Safe travels :)" },
	invite = { "Hi {name}! Inviting you for {service}. Tips are welcome :)" },
	whereTo = { "Hi {name}! Inviting you. Where do you want to go? ({dests})" },
	portalAd = { "Portal to {dest} is open for {secs} more sec! Want in? /w me 'inv {dest}' :)" },
	ad = {
		"[Portals] Mage portals to {dests} + conjured water & food! /w me 'inv' - tips welcome :)",
		"WTS portals to {dests} + conjured water & food! Price: {price}. /w me 'inv' :)",
		"WTS {dests} + conjured water & food! {price}. /w me 'inv' :)",
		"WTS {dests} + conjured water & food{lockbox}! {price}. /w me 'inv' :)",
	},
	priceAnswer = { "Hi {name}! {price}. Portals to {dests}, conjured water & food too. /w me 'inv' :)" },
	price = { "tips", "free, tips welcome" },
}

-- What the message tokens mean, shown in the settings window.
function ns.tokensHelp()
	return ns.L("{name} oyuncu  {dest} şehir  {city} bulunduğun yer  {dests} açabildiğin şehirler  {service} istek  {price} fiyat  {rprice} yanına gitme fiyatı  {conj} su/yemek seviyesi  {lockbox} kutu açma notu  {gold} gelen tip  {secs} portalın kalan saniyesi  {route} portalın yönü  {pin} harita pinin  {mark} başındaki işaret  {offer} verebildiğin su/yemek seviyesi",
		"{name} player  {dest} city  {city} where you are  {dests} cities you can open  {service} request  {price} price  {rprice} price to come to them  {conj} water/food level  {lockbox} lockbox note  {gold} tip received  {secs} seconds the portal stays open  {route} the portal's direction  {pin} your map pin  {mark} the icon over your head  {offer} the water/food level you can give")
end
