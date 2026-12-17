local ADDON, ns = ...
local L = ns.L
local Core = ns.Core

-- The game's player search (/who), shared by the journey (Travel.lua) and the look at a customer's city (Ask.lua). One
-- search at a time, and the answer goes to who asked. The game lets an addon search only from a click or a key press.
local Who = {}
ns.Who = Who

local WAIT = 5     -- seconds between two searches (the server drops faster ones without a word)
local ANSWER = 6   -- no answer after this long: job.late
local QUIET = 15   -- the game's own Who list stays out of it this long, for a late answer

local pending, muted       -- the search we wait for; the game's windows that do not hear about it meanwhile
local last = -1000
local ours, hooked = false, nil

local function secret(v) return issecretvalue and issecretvalue(v) or false end
local function plainText(v) return not secret(v) and type(v) == "string" and v ~= "" and v or nil end

-- The game's Who list opens its window, or writes the answer in chat, when a search comes back. While ours is on its
-- way those windows do not listen; one the player has open is left alone.
local WHO_FRAMES = { "FriendsFrame", "LFGWhoListFrame" }
local function mute()
	muted = muted or {}
	for _, name in ipairs(WHO_FRAMES) do
		local f = _G[name]
		if type(f) == "table" and not muted[name] and f.IsEventRegistered and f.UnregisterEvent then
			local ok, listens = pcall(f.IsEventRegistered, f, "WHO_LIST_UPDATE")
			local ok2, open = pcall(f.IsVisible, f)
			if ok and listens == true and not (ok2 and open) and pcall(f.UnregisterEvent, f, "WHO_LIST_UPDATE") then muted[name] = f end
		end
	end
	if C_FriendList.SetWhoToUi then pcall(C_FriendList.SetWhoToUi, true) end
end
local function unmute()
	local list = muted
	if not list then return end
	muted = nil
	-- on the next frame: put back while the answer is being handed out, they would still hear of it
	C_Timer.After(0, function()
		for name, f in pairs(list) do
			if not (muted and muted[name]) then pcall(f.RegisterEvent, f, "WHO_LIST_UPDATE") else muted[name] = f end
		end
	end)
	for _, name in ipairs({ "WhoFrame", "LFGWhoListFrame" }) do
		local f = _G[name]
		local ok, open = pcall(function() return f and f:IsVisible() end)
		if ok and open then return end
	end
	if C_FriendList.SetWhoToUi then pcall(C_FriendList.SetWhoToUi, false) end
end

-- A search of the player's own (the game's Who window, /who) while ours is on its way: the next answer is theirs.
local function hookSearch()
	if hooked == C_FriendList or not hooksecurefunc then return end
	hooked = C_FriendList
	pcall(hooksecurefunc, C_FriendList, "SendWho", function()
		if ours or not pending then return end
		local p = pending
		pending = nil
		unmute()
		if p.dropped then p.dropped() end
	end)
end

function Who.available()
	return C_FriendList and C_FriendList.SendWho and C_FriendList.GetWhoInfo and C_FriendList.GetNumWhoResults and true or false
end
-- Seconds until the next search may go out (0: now).
function Who.wait() return math.max(0, math.ceil(WAIT - (GetTime() - last))) end
function Who.busy() return pending ~= nil and not pending.late end
function Who.is(job) return job ~= nil and pending == job and not job.late end

-- job = { text = the search, map = a uiMapID to search in, done = fn(players, total), onLate = fn (no answer), dropped = fn
-- (another search took its place), cooldown = fn(seconds) (the game refused it) }. Returns whether it went out, and why not.
function Who.start(job)
	if not Who.available() or Who.busy() or Who.wait() > 0 then return false end
	job.at, job.late = GetTime(), nil
	pending, last = job, job.at
	mute()
	hookSearch()
	local origin = (Enum and Enum.SocialWhoOrigin and Enum.SocialWhoOrigin.Social) or 1
	Core.log(L("Oyuncu arama: SendWho ", "Player search: SendWho ") .. job.text)
	-- with the map as a filter of its own, then (an older client) with the text alone
	local ok, err = false, nil
	ours = true
	if job.map then ok = pcall(C_FriendList.SendWho, job.text, origin, { classIDs = {}, raceIDs = {}, uiMapIDs = { job.map } }) end
	if not ok then ok, err = pcall(C_FriendList.SendWho, job.text, origin) end
	ours = false
	if not ok then
		pending = nil
		unmute()
		return false, tostring(err)
	end
	C_Timer.After(ANSWER, function()
		if pending ~= job or job.late or GetTime() - job.at < ANSWER - 1 then return end
		job.late = true
		if job.onLate then job.onLate() end
	end)
	C_Timer.After(QUIET, function()
		if pending ~= job or GetTime() - job.at < QUIET - 1 then return end
		pending = nil
		unmute()
	end)
	return true
end

-- WHO_LIST_UPDATE: the answer to our search (any other is left alone).
function Who.onList()
	local p = pending
	if not p then return end
	pending = nil
	local ok, n, total = pcall(C_FriendList.GetNumWhoResults)
	n = ok and not secret(n) and tonumber(n) or 0
	total = ok and not secret(total) and tonumber(total) or n
	local list = {}
	for i = 1, n do
		local ok2, info = pcall(C_FriendList.GetWhoInfo, i)
		if ok2 and type(info) == "table" and plainText(info.fullName) then list[#list + 1] = info end
	end
	unmute()
	p.done(list, total, n)
end

-- "You must wait 12 seconds before...": the game's own pause between searches, in chat or as a red line.
local function cooldown(text)
	for _, g in ipairs({ "WHO_COOLDOWN", "WHO_COOLDOWN_SHORT" }) do
		local fmt = plainText(_G[g])
		if fmt then
			local pattern = fmt:gsub("([%(%)%.%%%+%-%*%?%[%]%^%$])", "%%%1"):gsub("%%%%d", "(%%d+)"):gsub("|4[^;]*;", ".-")
			local ok, secs = pcall(string.match, text, pattern)
			if ok and secs then return tonumber(secs) or WAIT end
		end
	end
	return nil
end
function Who.heard(text)
	local p = pending
	local secs = p and cooldown(text)
	if not secs then return false end
	pending = nil
	unmute()
	last = GetTime() + secs - WAIT
	if p.cooldown then p.cooldown(secs) end
	return true
end

Core.on("WHO_LIST_UPDATE", Who.onList)
