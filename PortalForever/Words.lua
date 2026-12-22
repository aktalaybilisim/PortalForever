local ADDON, ns = ...
local Core = ns.Core
local P = ns.Parser

-- The player's own words for a portal, water, food, asking, an invite, a refusal, and the cities (db.words): chat in
-- another language, or words the parser does not know. With no word saved nothing here changes what the parser reads.
-- A request read only by these words goes on the list and never gets an invite or a question by itself (e.ownWord).
local Words = {}
ns.Words = Words

Words.LISTS = { "portal", "water", "food", "ask", "invite", "stop", "ignore" }
local MAX_WORDS = 40
-- too common to mean a request or a refusal
local COMMON = {}
for w in ("a an the to in on of for and or is it i you me my и в на я не за с по у bir ve bu ben sen de da der die das und ich ist le la les et je un une el los y en")
	:gmatch("%S+") do COMMON[w] = true end

-- ---------------------------------------------------------------------------------------------
-- Letters. string.lower knows a-z only, and P.normalize drops everything else: here UTF-8 is read letter by letter.

local CHAR = "[%z\1-\127\194-\244][\128-\191]*"

local function code(ch)
	local a, b, c, d = ch:byte(1, 4)
	if not b then return a end
	if not c then return (a - 192) * 64 + b - 128 end
	if not d then return (a - 224) * 4096 + (b - 128) * 64 + c - 128 end
	return (a - 240) * 262144 + (b - 128) * 4096 + (c - 128) * 64 + d - 128
end
local function char2(n) return string.char(192 + math.floor(n / 64), 128 + n % 64) end

-- The small letter of a two-byte letter. Ё and ё count as е, as most people type it.
local function small(n)
	if n == 0x130 or n == 0x131 then return "i" end                                  -- İ ı
	if n == 0x401 or n == 0x451 then return char2(0x435) end                         -- Ё ё
	if n >= 0xC0 and n <= 0xDE and n ~= 0xD7 then return char2(n + 32) end           -- À..Þ
	if n >= 0x139 and n <= 0x148 or n >= 0x179 and n <= 0x17E then return char2(n % 2 == 1 and n + 1 or n) end
	if n >= 0x100 and n <= 0x177 then return char2(n % 2 == 0 and n + 1 or n) end
	if n >= 0x391 and n <= 0x3A9 then return char2(n + 32) end                       -- Greek
	if n >= 0x410 and n <= 0x42F then return char2(n + 32) end                       -- Cyrillic
	if n >= 0x400 and n <= 0x40F then return char2(n + 80) end
	if n >= 0x460 and n <= 0x481 or n >= 0x48A and n <= 0x4BF then return char2(n % 2 == 0 and n + 1 or n) end
	return char2(n)
end

-- Written without spaces between the words: looked for anywhere in the line.
local function unspaced(n) return n >= 0x3040 and n <= 0x30FF or n >= 0x3400 and n <= 0x9FFF or n >= 0xAC00 and n <= 0xD7AF end

-- Lower case, letters of every alphabet kept, links reduced to their text, everything else a space; a space at both ends.
-- Returns the text, its number of letters, and whether it has letters of an alphabet written without spaces.
function Words.normalize(message)
	local raw = tostring(message or ""):gsub("|c%x%x%x%x%x%x%x%x", ""):gsub("|r", ""):gsub("|H.-|h(.-)|h", "%1")
	local out, n, joined = {}, 0, false
	for ch in raw:gmatch(CHAR) do
		local c = code(ch)
		if #ch == 1 then
			out[#out + 1] = ch:match("^[0-9a-z]$") or ch:match("^[A-Z]$") and ch:lower() or " "
		elseif #ch == 2 then
			out[#out + 1] = (c < 0xC0 or c == 0xD7 or c == 0xF7) and " " or small(c)
		elseif c >= 0x2000 and c <= 0x2BFF or c >= 0x3000 and c <= 0x303F or c >= 0xFE00 then
			out[#out + 1] = " "
		else
			joined = joined or unspaced(c)
			out[#out + 1] = ch
		end
		n = n + 1
	end
	local t = table.concat(out):gsub(" +", " "):gsub("^ ", ""):gsub(" $", "")
	return " " .. t .. " ", n, joined
end

-- ---------------------------------------------------------------------------------------------
-- The saved lists

-- "куплю, нужен" -> { { word = "куплю" }, { word = "нужен" } }, and the words that cannot be used (one letter, or too common).
function Words.split(s)
	local list, dropped, seen = {}, {}, {}
	for part in (type(s) == "string" and s or ""):gmatch("[^,;\n]+") do
		local t, _, joined = Words.normalize(part)
		local w = t:sub(2, -2)
		local letters = select(2, w:gsub(CHAR, ""))
		if w ~= "" and not seen[w] then
			seen[w] = true
			if (letters < 2 and not joined) or COMMON[w] or #list >= MAX_WORDS then
				dropped[#dropped + 1] = w
			else
				list[#list + 1] = { word = w, joined = joined }
			end
		end
	end
	return list, dropped
end

-- The words of a saved list as they were written, one per entry, for the window's pool; and back to the saved text.
function Words.parts(s)
	local out = {}
	for part in (type(s) == "string" and s or ""):gmatch("[^,;\n]+") do
		part = (part:gsub("^%s+", ""):gsub("%s+$", ""))
		if part ~= "" then out[#out + 1] = part end
	end
	return out
end
function Words.join(parts) return table.concat(parts, ", ") end
-- How a word is compared: "Портал" and "портал" are one word.
function Words.key(part) return (Words.normalize(part)):sub(2, -2) end

-- db.words, whatever a saved file holds there.
function Words.saved()
	local db = Core.db()
	if type(db.words) ~= "table" then db.words = {} end
	if type(db.words.cities) ~= "table" then db.words.cities = {} end
	return db.words
end

local read, readFrom -- the lists as last read, and the table they came from
function Words.changed() read = nil end
local function lists()
	local w = Core.db() and Words.saved()
	if not w then return nil end
	if not read or readFrom ~= w then
		read, readFrom = { cities = {} }, w
		for _, k in ipairs(Words.LISTS) do
			read[k] = Words.split(w[k])
			if #read[k] > 0 then read.any = true end
		end
		for _, c in ipairs(ns.DEST_ORDER) do
			local list = Words.split(w.cities[c])
			if #list > 0 then read.cities[c], read.any = list, true end
		end
	end
	return read.any and read or nil
end

local function hit(t, list)
	for _, w in ipairs(list) do
		if t:find(w.joined and w.word or " " .. w.word .. " ", 1, true) then return w.word end
	end
	return nil
end

-- The city named by an own word that we can open, or false when it is one we cannot (or the one we stand in), and the word.
local function cityIn(t, W, known, here)
	local other, otherWord
	for _, c in ipairs(ns.DEST_ORDER) do
		local w = W.cities[c] and hit(t, W.cities[c])
		if w then
			if c ~= here and (not known or known[c]) then return c, w end
			other, otherWord = false, w
		end
	end
	return other, otherWord
end

-- ---------------------------------------------------------------------------------------------
-- In front of the parser

local parse, refuses = P.parse, P.refuses
local function readableText(message) return type(message) == "string" and not (issecretvalue and issecretvalue(message)) end

-- found (optional): a table that gets the words that counted, for the try-out line of the window.
function Words.parse(message, direct, known, here, found)
	local W = readableText(message) and lists()
	if not W then return parse(message, direct, known, here) end
	found = found or {}
	local t, letters = Words.normalize(message)
	found.ignore = not direct and hit(t, W.ignore) or nil
	if found.ignore then return nil end
	local city, cityWord = cityIn(t, W, known, here)
	found.city = cityWord

	local req = parse(message, direct, known, here)
	if req then
		if req.portal and not req.dest and not req.remote then
			if city then
				req.dest = city
			elseif city == false then
				req.portal = false -- a city we cannot open
				if not (req.water or req.food or req.lockbox) then return nil end
			end
		end
		return req
	end

	if not direct and (letters > P.PUBLIC_MAX or P.sells(message)) then return nil end
	found.portal, found.water, found.food, found.ask = hit(t, W.portal), hit(t, W.water), hit(t, W.food), hit(t, W.ask)
	found.invite = direct and hit(t, W.invite) or nil
	local words = select(2, t:gsub("%S+", ""))
	local ask, port = P.asksPortal(message)
	local asks = direct or found.ask or ask or message:find("?", 1, true) or words <= 4
	local portal = city ~= false and ((found.portal or port and city) and asks or city and (direct or found.ask)) and true or false
	local water, food = found.water and asks and true or false, found.food and asks and true or false
	if P.ONE_FOOD then water, food = false, water or food end
	if not (portal or water or food or found.invite) then return nil end
	return { dest = portal and city or nil, portal = portal, water = water, food = food, invite = found.invite and true or false,
		wants = false, doubt = false,
		-- "wtb port Оргриммар": the parser's own words ask for the portal, only the city's name is the player's
		ownWord = not (city and ask and port) or water or food or found.invite or nil }
end
P.parse = Words.parse

-- An own word for "no" counts as "stop": nothing is sent to them for a while.
function P.refuses(message)
	local W = readableText(message) and lists()
	if W and hit((Words.normalize(message)), W.stop) then return true, true end
	return refuses(message)
end

-- ---------------------------------------------------------------------------------------------
-- Ready lists to add with a button: never filled in by themselves.

Words.PACKS = {
	{ name = "Русский", portal = "портал, порт, порталы, портануть, портани, телепорт, тп", water = "вода, воду, воды, водичка, водички", food = "еда, еду, еды, хлеб",
		ask = "куплю, нужен, нужна, нужно, надо, ищу, дайте, можно, кто может, есть маг, пожалуйста", invite = "инв, инвайт, кинь инв, кинь пати, пригласи",
		stop = "стоп, не надо, отстань, не пиши, хватит", ignore = "продам, продаю, продажа, ищем, набор, гильдия",
		cities = { SW = "штормград, шторм", IF = "стальгорн, сталька", DN = "дарнас, дарнасс", OG = "оргриммар, огри, орг", UC = "подгород, андерсити, андер",
			TB = "громовой утес, тандер блафф" } },
	{ name = "Türkçe", portal = "portal, port, ışınla, ışınlar mısın", water = "su, suyu", food = "yemek, ekmek",
		ask = "lazım, istiyorum, alırım, arıyorum, var mı, lütfen, rica etsem, açar mısın", invite = "davet et, davet, gruba al, partiye al",
		stop = "istemiyorum, yazma, gerek yok, vazgeçtim", ignore = "satılır, satıyorum, satarım, satılık, lonca", cities = {} },
	{ name = "Deutsch", portal = "portal, portale", water = "wasser", food = "brot, essen", ask = "suche, brauche, kaufe, jemand, bitte, kann wer",
		invite = "lad mich ein, einladen, einladung", stop = "stopp, nein danke, hör auf, lass das, kein interesse", ignore = "verkaufe, vk, biete, gilde, suchen noch",
		cities = { SW = "sturmwind", IF = "eisenschmiede", UC = "unterstadt", TB = "donnerfels" } },
	{ name = "Français", portal = "portail, portails", water = "eau", food = "pain, nourriture", ask = "cherche, besoin, achète, achete, quelqu'un, svp, stp",
		invite = "invite moi, inviter", stop = "arrête, arrete, non merci, pas intéressé", ignore = "vends, vend, propose, guilde, recrute",
		cities = { SW = "hurlevent", IF = "forgefer", UC = "fossoyeuse", TB = "pitons du tonnerre" } },
	{ name = "Español", portal = "portal, portales", water = "agua", food = "comida, pan", ask = "busco, necesito, compro, alguien, por favor",
		invite = "invita, invítame, invitame", stop = "basta, no gracias, deja de", ignore = "vendo, ofrezco, hermandad, reclutamos",
		cities = { SW = "ventormenta", IF = "forjaz", UC = "entrañas", TB = "cima del trueno" } },
}

-- Adds the words of one ready list that are not there yet; nothing the player wrote is taken out.
function Words.addPack(pack)
	local w = Words.saved()
	local function join(old, more)
		old = type(old) == "string" and old or ""
		local have = {}
		for _, o in ipairs((Words.split(old))) do have[o.word] = true end
		for part in more:gmatch("[^,]+") do
			part = part:gsub("^ +", "")
			local key = (Words.normalize(part)):sub(2, -2)
			if not have[key] then old, have[key] = old:find("%S") and old .. ", " .. part or part, true end
		end
		return old
	end
	for _, k in ipairs(Words.LISTS) do if pack[k] then w[k] = join(w[k], pack[k]) end end
	for c, s in pairs(pack.cities) do if ns.DEST[c] then w.cities[c] = join(w.cities[c], s) end end
	Words.changed()
end
