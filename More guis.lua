-- (Addtion-Scripts copy of the "More guis" gist, with 2011 added: the early 2011 client GUI, under 2012)
-- [[ 2024 / 2023 / 2021 / 2019 / 2017 / 2015 EARLY / 2013 MOBILE / 2011 / 2008 / 2006 / 2005 HOOKS + PLACEHOLDERS ]]
-- [[ + 2014 BACKPACK FIX (loads with the 2014 GUI) ]]
-- [[ + RETRO TOPBARPLUS HOOK (classic icons on the 2019 / 2017 / 2016 / 2015 top bars) ]]
-- Run AFTER the main Bloxy Paradox script.

------------------------------------------------------------
-- PART 1: LOADSTRING HOOK
------------------------------------------------------------
local _ORIG_LS = getgenv().BP_TrueLS
if not _ORIG_LS then
	_ORIG_LS = getgenv().loadstring or loadstring
	getgenv().BP_TrueLS = _ORIG_LS
end

do
	local URL_2024      = "https://gist.githubusercontent.com/eloredo413-hue/f0cf527c3c42f43fb90b33613f2f9a94/raw/2f8e97781c1403836df58510decebe961cc97074/2024%2520Gui"
	local URL_2023_NEW  = "https://gist.githubusercontent.com/eloredo413-hue/4a556148bc45d14ac710a87efef6bcc6/raw/4893deb9647440ba0f9058e0666272fb20e48eba/2023%2520New%2520Gui"
	local URL_2023_OLD  = "https://gist.githubusercontent.com/eloredo413-hue/44e796be1b5b79e8548c5d6dc564ceef/raw/af64fb124e52e9e1a339148d7f5b3e7ae34eb6e6/2023%2520old"
	local URL_2021      = "https://gist.githubusercontent.com/eloredo413-hue/af5130bac10fee921f0109950db368b7/raw/43dff4a41650829135f55674f098b3e8608a3740/2021%2520gui"
	local URL_2019      = "https://gist.githubusercontent.com/eloredo413-hue/c30bf30c51fb8116506e2015bbe0c3ec/raw/be760fc9ea32d86d73be6b6206a5f3d161ae5965/2019%2520gui"
	local URL_2017      = "https://gist.githubusercontent.com/eloredo413-hue/11756686e69413c5bc6933e2e800af6f/raw/69d595b5b51becaed1303b22a6f95a967ce0ad5e/2017%2520gui"
	local URL_2015EARLY = "https://gist.githubusercontent.com/eloredo413-hue/68973429a7a93b67dd0acfea666de508/raw/e461f4f6c1e169cc36f6b662b9265ce17b07effd/E2015%2520Gui"
	local URL_2013MOB   = "https://gist.githubusercontent.com/eloredo413-hue/86c21fe27caf9a3c358d15d1b74dff93/raw/2f73f4947a9f13c987141bdc8af5fe7e4c5dfafd/2013%2520Mobile%2520gui"
	local URL_2011      = "https://gist.githubusercontent.com/eloredo413-hue/d8af6f1767898993154225e9aed06301/raw/1fe72f4c693cd359aeadb743f3d4233a6c9f843d/2011gui"
	local URL_2008      = "https://gist.githubusercontent.com/eloredo413-hue/f60d1caf2307cefb517c11d84289ed1f/raw/1d45ddfb92fc749e5184f9a6cd05109fde9046c7/2008%2520gui"
	local URL_2006      = "https://gist.githubusercontent.com/eloredo413-hue/a0101af36dd4a890607d7788a59382cf/raw/d0f911e883289cb7444cdf7dc2b562119c2355c0/2006-2007%2520Gui"
	local URL_2005      = "https://gist.githubusercontent.com/eloredo413-hue/7eca661bd68389b3fb2ec5b762b3fb7a/raw/17af25bbea489d0e47334f0f72b183421522536e/2005%2520gui"
	-- (Addtion-Scripts) 1989: the Interactive Physics window (1989 Gui.lua), an Easter egg option: see STEP 11
	local URL_1989      = "https://raw.githubusercontent.com/eloredo413-hue/Addtion-Scripts/main/1989%20Gui.lua"
	-- (Addtion-Scripts) 1988: the E Sprites joke GUI (1988 Gui.lua), a second Easter egg option: see STEP 11
	local URL_1988      = "https://raw.githubusercontent.com/eloredo413-hue/Addtion-Scripts/main/1988%20Gui.lua"
	local SIG_2023      = "111872120766790"
	local SIG_2013      = "Year = 2013"
	local SIG_2014      = "h5AEhK7N" -- the 2014 topbar's pastebin
	local URL_2014FIX   = "https://gist.githubusercontent.com/eloredo413-hue/ed1b24318326687c9dc93033af880bf9/raw/2053cd3b7fb00377179c45194bd702a23e133819/2014%2520gui%2520fix"

	-- (Addtion-Scripts) each GUI's own gist, for when its link (this repo's copy, put in by the loader) doesn't answer:
	-- an older version, but the GUI still loads
	local GIST_FALLBACKS = {
		["2024"] = "https://gist.githubusercontent.com/eloredo413-hue/f0cf527c3c42f43fb90b33613f2f9a94/raw/2f8e97781c1403836df58510decebe961cc97074/2024%2520Gui",
		["2023 new"] = "https://gist.githubusercontent.com/eloredo413-hue/4a556148bc45d14ac710a87efef6bcc6/raw/4893deb9647440ba0f9058e0666272fb20e48eba/2023%2520New%2520Gui",
		["2023 old"] = "https://gist.githubusercontent.com/eloredo413-hue/44e796be1b5b79e8548c5d6dc564ceef/raw/af64fb124e52e9e1a339148d7f5b3e7ae34eb6e6/2023%2520old",
		["2021"] = "https://gist.githubusercontent.com/eloredo413-hue/af5130bac10fee921f0109950db368b7/raw/43dff4a41650829135f55674f098b3e8608a3740/2021%2520gui",
		["2019"] = "https://gist.githubusercontent.com/eloredo413-hue/c30bf30c51fb8116506e2015bbe0c3ec/raw/be760fc9ea32d86d73be6b6206a5f3d161ae5965/2019%2520gui",
		["2017"] = "https://gist.githubusercontent.com/eloredo413-hue/11756686e69413c5bc6933e2e800af6f/raw/69d595b5b51becaed1303b22a6f95a967ce0ad5e/2017%2520gui",
		["2015 early"] = "https://gist.githubusercontent.com/eloredo413-hue/68973429a7a93b67dd0acfea666de508/raw/e461f4f6c1e169cc36f6b662b9265ce17b07effd/E2015%2520Gui",
		["2013 mobile"] = "https://gist.githubusercontent.com/eloredo413-hue/86c21fe27caf9a3c358d15d1b74dff93/raw/2f73f4947a9f13c987141bdc8af5fe7e4c5dfafd/2013%2520Mobile%2520gui",
		["2011"] = "https://gist.githubusercontent.com/eloredo413-hue/d8af6f1767898993154225e9aed06301/raw/1fe72f4c693cd359aeadb743f3d4233a6c9f843d/2011gui",
		["2008"] = "https://gist.githubusercontent.com/eloredo413-hue/f60d1caf2307cefb517c11d84289ed1f/raw/1d45ddfb92fc749e5184f9a6cd05109fde9046c7/2008%2520gui",
		["2006"] = "https://gist.githubusercontent.com/eloredo413-hue/a0101af36dd4a890607d7788a59382cf/raw/d0f911e883289cb7444cdf7dc2b562119c2355c0/2006-2007%2520Gui",
		["2005"] = "https://gist.githubusercontent.com/eloredo413-hue/7eca661bd68389b3fb2ec5b762b3fb7a/raw/17af25bbea489d0e47334f0f72b183421522536e/2005%2520gui",
		["2014 fix"] = "https://gist.githubusercontent.com/eloredo413-hue/ed1b24318326687c9dc93033af880bf9/raw/2053cd3b7fb00377179c45194bd702a23e133819/2014%2520gui%2520fix",
	}

	local ownLegacy -- (below: the Legacy and RBXM Suite fixes, also used on every GUI downloaded here)

	-- (Addtion-Scripts) the 2006 GUI's lighting: its ColorShift_Bottom (122, 155, 128) with the green all the way up
	-- (122, 255, 128); the red and blue as they were
	local function greener2006(src)
		local patched, count = string.gsub(src,
			"(local LIGHTING_COLOR_SHIFT_BOTTOM = Color3%.fromRGB%(%s*%d+%s*,%s*)%d+(%s*,%s*%d+%s*%))", "%1255%2", 1)
		if count == 0 then warn("[2006] its lighting colour wasn't found: it stays as it was") end
		return patched
	end


	-- (Addtion-Scripts) a download is tried twice (a phone's connection drops a request now and then), then the gist
	local function fetchOnce(url)
		-- (Addtion-Scripts) the loader's download (the executor's request(): the game keeps drawing meanwhile), else HttpGet
		local ok, src = pcall(function()
			local shared = getgenv and getgenv().BPDownload
			if type(shared) == "function" then
				local good, body = shared(url)
				if good and type(body) == "string" then return body end
			end
			return game:HttpGet(url, true)
		end)
		if not ok then return nil, tostring(src) end
		if type(src) ~= "string" or #src < 50 or src:find("^%s*<") or src:find("^404") then
			return nil, "bad response (" .. tostring(type(src) == "string" and #src or 0) .. " bytes)"
		end
		return src
	end

	local fetchStartedAt -- (below: the table is made with the hook's other state)
	local function fetchURL(url, label)
		print("[" .. label .. "] Fetching...")
		if type(fetchStartedAt) == "table" then fetchStartedAt[label] = os.clock() end
		if label ~= "2014 fix" then print("[BP topbar] the " .. label .. " GUI loads in place of Bloxy's: downloading it") end
		local tries = { url, url }
		local gist = GIST_FALLBACKS[label]
		if gist and gist ~= url then table.insert(tries, gist) end
		local lastProblem = nil
		for i, link in ipairs(tries) do
			local src, problem = fetchOnce(link)
			if src then
				print("[" .. label .. "] Fetched " .. #src .. " bytes" .. (link ~= url and " (from its gist: the usual link didn't answer)" or "") .. ".")
				-- (Addtion-Scripts) on screen too, and any error in the next 45 s shows there (the GUI starting)
				if label ~= "2014 fix" then
					getgenv().BPGuiLoadingUntil = os.clock() + 45
				end
				if ownLegacy then src = ownLegacy(src) end
				return src
			end
			lastProblem = problem
			if i < #tries then task.wait(1) end
		end
		warn("[" .. label .. "] HTTP fetch failed: " .. tostring(lastProblem))
		print("[BP topbar] the " .. label .. " GUI couldn't be downloaded")
		return nil
	end

	-- 2023 old only queues its GUI to load after a rejoin, so nothing
	-- shows up when the rejoin doesn't happen. Like 2023 new, also load
	-- the queued GUI in this server right away. Its payload runs once per
	-- server, so its own load-here fallback doesn't load it twice.
	local function alsoLoadHere(fn, ...)
		if type(fn) ~= "function" or not (setfenv and getfenv) then
			return fn, ...
		end
		local realQueue = queue_on_teleport or (syn and syn.queue_on_teleport)
		setfenv(fn, setmetatable({
			queue_on_teleport = function(payload)
				if not realQueue then error("queue_on_teleport is not available") end
				realQueue(payload)
				task.spawn(function()
					local ok, err = pcall(function() _ORIG_LS(payload)() end)
					if not ok then warn("[2023 old] Loading here failed: " .. tostring(err)) end
				end)
			end,
		}, { __index = getfenv(fn) }))
		return fn
	end

	-- (Addtion-Scripts) THE 2012-2016 GUIS ON OUR OWN COPY OF LEGACY: Bloxy's 2013 / 2015 / 2016 load yeku's
	-- Source.luau; that link goes to this repo's copy (Legacy Gui.lua: the original, made safe where it could stop).
	-- Code that has Legacy built in (the 2014 pastebin, also the early 2015 GUI's base) gets the same fixes here, with
	-- the loader's getgenv().BP_Legacy: another copy of RBXM Suite, the model from the release or an earlier download,
	-- no endless wait for the chat's bubbleChat, and no error on a phone without RobloxGui.NotificationFrame.
	local OWN_LEGACY_URL = "https://raw.githubusercontent.com/eloredo413-hue/Addtion-Scripts/main/Legacy%20Gui.lua"
	local LEGACY_FIXES = {
		{ 'loadstring(game:HttpGet("https://raw.githubusercontent.com/yeku/forks/refs/heads/main/Scripts/RBXMSuite.luau"))()',
		  'getgenv().BP_Legacy.LoadSuite()' },
		{ 'Suite.download("yeku/legacy@latest", "Legacy.rbxm")', 'getgenv().BP_Legacy.Model(Suite)' },
		{ 'CoreGui:WaitForChild("ExperienceChat"):WaitForChild("bubbleChat")', 'getgenv().BP_Legacy.Bubbles()' },
		{ 'RobloxGui.NotificationFrame.Parent = LegacyGui',
		  'if RobloxGui:FindFirstChild("NotificationFrame") then RobloxGui.NotificationFrame.Parent = LegacyGui end' },
		-- (the hammer's lighting options decide the lighting: no engine switch or colour grading of the GUI's own on top
		-- of them, see the loader's BP_Legacy.HammerLighting)
		{ 'Run(Settings.OldGraphics == true, function()',
		  'Run(Settings.OldGraphics == true and not (getgenv().BP_Legacy.HammerLighting and getgenv().BP_Legacy.HammerLighting()), function()' },
	}
	local function replacePlain(text, old, new)
		local out, from, count = {}, 1, 0
		while true do
			local a, b = string.find(text, old, from, true)
			if not a then break end
			table.insert(out, string.sub(text, from, a - 1))
			table.insert(out, new)
			from = b + 1
			count = count + 1
		end
		if count == 0 then return text, 0 end
		table.insert(out, string.sub(text, from))
		return table.concat(out), count
	end
	-- RBXM Suite, wherever a script loads it from yeku's link: the loader's (with this repo's copy as a backup) when the
	-- loader is there, else yeku's link as before (so code that runs after a rejoin, without the loader, still works)
	local SAFE_SUITE = '((type(getgenv().BP_Legacy) == "table" and getgenv().BP_Legacy.LoadSuite) and getgenv().BP_Legacy.LoadSuite()'
		.. ' or loadstring(game:HttpGet("https://raw.githubusercontent.com/yeku/forks/refs/heads/main/Scripts/" .. "RBXMSuite.luau"))())'
	ownLegacy = function(code)
		if string.find(code, "ADDTION_LEGACY", 1, true) then return code end -- (this repo's copy: already safe)
		local suites
		code, suites = string.gsub(code,
			'loadstring%(%s*game:HttpGet%(%s*["\']https://raw%.githubusercontent%.com/yeku/forks/refs/heads/main/Scripts/RBXMSuite%.luau["\']%s*%)%s*%)%(%)',
			function() return SAFE_SUITE end)
		if suites > 0 then print("[Hooks] RBXM Suite: with this repo's copy as a backup (" .. suites .. ")") end
		local redirected
		code, redirected = string.gsub(code, 'https://raw%.githubusercontent%.com/yeku/legacy/[^"\'%s]-/Source%.luau',
			function() return OWN_LEGACY_URL end) -- (a function: "%20" in the link is not a capture)
		if redirected > 0 then print("[Hooks] Legacy: loading this repo's copy (Legacy Gui.lua)") end
		if type(getgenv().BP_Legacy) == "table" and getgenv().BP_Legacy.Get2014 then
			local pastebin
			code, pastebin = string.gsub(code, 'game:HttpGet%(%s*["\']https?://pastebin%.com/raw/h5AEhK7N["\'][^%)]*%)',
				function() return 'getgenv().BP_Legacy.Get2014("h5AEhK7N")' end)
			if pastebin > 0 then print("[Hooks] 2014: pastebin first, this repo's copy if it doesn't answer") end
		end
		if type(getgenv().BP_Legacy) == "table" and string.find(code, "Suite.require(Legacy):Start(", 1, true)
			and not string.find(code, "ADDTION_LEGACY", 1, true) then
			local fixed = 0
			for _, fix in ipairs(LEGACY_FIXES) do
				local n
				code, n = replacePlain(code, fix[1], fix[2])
				fixed = fixed + n
			end
			if fixed > 0 then print("[Hooks] Legacy: " .. fixed .. " fixes in a built-in copy") end
		end
		return code
	end

	-- (Addtion-Scripts) BLOXY'S 2008 R6 ANIMATIONS, WITH A REAL RESET. They only animate a fresh character (on the one you
	-- have they stay frozen, the user found), so the script resets you first. Its reset only broke your joints and set
	-- your character to nothing on your screen, then waited for a new one: where the game didn't respawn you for that,
	-- you were left in limbo, unable to move (the user: "it wasn't actually resetting you"). Now it resets you the way
	-- Roblox's own reset button does (health to 0, the Dead state; the executor's kill signal where it has one), once,
	-- and animates the character that comes next and every one after. If no new character comes within 12 seconds, the
	-- one you have is animated instead of leaving you stuck.
	local ANIM2008_SIG = "--this is mostly patched btw"
	local function realReset2008(code)
		if not code:find(ANIM2008_SIG, 1, true) then return code end
		local resetAt = code:find("LocalPlayer.Character:BreakJoints()", 1, true)
		local connectStart, connectEnd = code:find("LocalPlayer.CharacterAdded:Connect(function(c)", 1, true)
		if not (resetAt and connectStart and resetAt < connectStart) then return code end
		local body = code:sub(connectEnd + 1)
		-- the handler's own end: the last "end)" of the script
		local lastEnd = nil
		local from = 1
		while true do
			local a = body:find("end)", from, true)
			if not a then break end
			lastEnd, from = a, a + 4
		end
		if not lastEnd then return code end
		local stopTracks = [[

pcall(function()
	local hum = Char:FindFirstChildOfClass("Humanoid")
	local animator = hum and hum:FindFirstChildOfClass("Animator")
	if animator then for _, t in ipairs(animator:GetPlayingAnimationTracks()) do t:Stop(0) end end
end)
]]
		local disableLine = 'waitForChild(Char, "Animate").Disabled = true'
		local a, b = body:find(disableLine, 1, true)
		if a and a < lastEnd then
			body = body:sub(1, b) .. stopTracks .. body:sub(b + 1)
			lastEnd = lastEnd + #stopTracks
		end
		local resetCode = [[
-- (Addtion-Scripts) a real reset, as Roblox's own reset button does it, then the next character is animated
local __BPAnimated = false
LocalPlayer.CharacterAdded:Connect(function(c) __BPAnimated = true task.spawn(__BP2008Anim, c) end)
do
	local char = LocalPlayer.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		pcall(function() hum.Health = 0 end)
		pcall(function() hum:ChangeState(Enum.HumanoidStateType.Dead) end)
	end
	pcall(function() if replicatesignal then replicatesignal(LocalPlayer.Kill) end end)
	task.delay(12, function()
		if not __BPAnimated and LocalPlayer.Character then
			__BPAnimated = true
			warn("[Hooks] 2008 animations: the game didn't respawn you: animating the character you have")
			__BP2008Anim(LocalPlayer.Character)
		end
	end)
end
]]
		local fixed = code:sub(1, resetAt - 1)
			.. "local function __BP2008Anim(c)" .. body:sub(1, lastEnd - 1) .. "end\n"
			.. resetCode
			.. body:sub(lastEnd + 4)
		print("[Hooks] Bloxy's 2008 animations: one real reset, then animated")
		return fixed
	end

	-- (Addtion-Scripts) Bloxy's own 2010, 2012 and 2013 GUIs also change the lighting: ShadowMap, no shadows, brightness 2,
	-- ambient 100, and they delete every ColorCorrection in Lighting. That is the harsh, high contrast look after picking
	-- one of them. The GUI pick keeps the game's lighting (or the mod's lighting options) instead; only that block is cut,
	-- the rest of the script (health bar, plastic to smooth plastic ...) runs as before.
	-- getgenv().BP_KeepBloxyGuiLighting = true keeps Bloxy's lighting.
	local LIGHT_START = "-- 1. Apply Base Lighting Properties"
	local LIGHT_END = "colorCorrection.Parent = Lighting"
	local lightSaid = false
	local function noGuiLighting(body)
		if getgenv().BP_KeepBloxyGuiLighting == true then return body end
		local changed = false
		local from = 1
		while true do
			local s = body:find(LIGHT_START, from, true)
			if not s then break end
			local _, e = body:find(LIGHT_END, s, true)
			if not e then break end
			body = body:sub(1, s - 1) .. "-- (Addtion-Scripts) Bloxy's GUI lighting left out" .. body:sub(e + 1)
			changed = true
			from = s + 1
		end
		if changed and not lightSaid then
			lightSaid = true
			print("[Hooks] Bloxy's GUI lighting (ShadowMap, high contrast) left out; the game's lighting stays")
		end
		return body
	end

	-- (Addtion-Scripts) THE GUI PICKED IS THE ONE THAT LOADS. This list's own years (2024, 2021, 2019, 2017, 2015 early,
	-- 2013 mobile, 2011, 2008, 2006, 2005, 1989, 1988) press one of Bloxy's (2023, 2014 or 2013) and are swapped in when Bloxy
	-- runs that year's script, through BP_PendingTopbar. When that mark was lost on the way (going back in the setup, a preset,
	-- a rejoin), Bloxy's own broken 2013 / 2014 / 2023 came up instead of 2008, 2006, 2017 ...; and a mark left over from an
	-- earlier pick made Bloxy's 2014 come up without its fix. When Bloxy runs one of its topbar scripts now:
	-- * a mark that doesn't go with that script (left over) is dropped;
	-- * with no mark, the GUI confirmed in the list (BloxyTopbarPick, which the loader keeps at Confirm and for rejoins)
	--   is used;
	-- * a mark that is the GUI confirmed, with Bloxy running another year's script (its own pick was the one from before),
	--   still loads the GUI confirmed.
	local bloxyTopbar -- (below)
	-- (Addtion-Scripts) THE GUI PICKED, LOADED BY ITSELF: see BP_MoreGuisDirect below. A topbar script of Bloxy's coming
	-- after that (late) isn't loaded over it until then.
	local swallowUntil = 0
	fetchStartedAt = {} -- a GUI's label -> when its download last started
	-- (Addtion-Scripts) Bloxy's own whole script: its topbar GUIs are written inside it, so it has all their marks in it.
	-- It goes straight through, never taken for one of its topbars (that swapped Bloxy itself for a GUI, or held it back).
	local function isBloxyMain(code)
		local check = getgenv().BP_IsBloxyMain
		if type(check) == "function" then return check(code) end
		return type(code) == "string" and #code > 100000 and code:find("BloxyParadoxConfig.json", 1, true) ~= nil
			and code:find("RunInvincible", 1, true) ~= nil and code:find("BloxyParadoxProject", 1, true) ~= nil
	end
	local PICK_SIG = {
		["2024"] = SIG_2023, ["2021"] = SIG_2023, ["2019"] = SIG_2023, ["2017"] = SIG_2023,
		["2015early"] = SIG_2014,
		["2013mobile"] = SIG_2013, ["2011"] = SIG_2013, ["2008"] = SIG_2013, ["2006"] = SIG_2013,
		["2005"] = SIG_2013, ["1989"] = SIG_2013, ["1988"] = SIG_2013,
	}
	local PICK_NAME = { ["2015 early"] = "2015early", ["2013 mobile"] = "2013mobile" }
	local function pickedInList()
		local env = getgenv()
		-- (set by the loader at Confirm, and put back by it for a rejoin with "skip setup")
		local raw = env.BloxyTopbarPick
		if type(raw) ~= "string" then return nil end
		local name = string.lower(raw):gsub("[▼▲]", ""):gsub("^%s+", ""):gsub("%s+$", "")
		return PICK_NAME[name] or name
	end
	-- which of Bloxy's own topbar scripts this is, or nil. (only Bloxy's own: some GUIs have the same marks in them - the
	-- 2021 and 2023 old GUIs launch the same model, the 2013 mobile GUI has the same Year = 2013 - and they mustn't start
	-- a GUI again)
	bloxyTopbar = function(code)
		if isBloxyMain(code) then return nil end -- (Bloxy itself: every topbar's marks are written inside it)
		if code:find('local project = rbxmSuite.launch("rbxassetid://' .. SIG_2023, 1, true) then return "2023 (w.i.p)" end
		if code:find(SIG_2013, 1, true) and code:find("Filtered Plastic parts updated to SmoothPlastic", 1, true) then return "2013" end
		if #code < 300 and code:find(SIG_2014, 1, true) and not code:find("2015 EARLY HOOK", 1, true) then return "2014" end
		return nil
	end
	local function checkPick(code)
		local isTopbar = bloxyTopbar(code)
		if not isTopbar then return code end
		local env = getgenv()
		local pending = env.BP_PendingTopbar
		local pick = pickedInList()
		if pending and PICK_SIG[pending] and not code:find(PICK_SIG[pending], 1, true) then
			if pick == pending then
				-- (the GUI confirmed in the list, but Bloxy ran another year's script: its own pick was still the one from
				-- before. The GUI picked loads all the same.)
				print("[Hooks] Bloxy ran another year for the " .. pending .. " pick: the " .. pending .. " GUI loads")
				return code .. "\n-- " .. PICK_SIG[pending]
			end
			print("[Hooks] the " .. tostring(pending) .. " pick was left over from before: Bloxy's own GUI loads as picked")
			print("[BP topbar] the " .. tostring(pending) .. " mark was dropped: the GUI picked is " .. tostring(pick))
			env.BP_PendingTopbar = nil
			pending = nil
		end
		if pending or env.BP_2023Variant or not pick then return code end
		if PICK_SIG[pick] then
			env.BP_PendingTopbar = pick
			print("[Hooks] the " .. pick .. " GUI was picked: it loads instead of Bloxy's own")
			if not code:find(PICK_SIG[pick], 1, true) then return code .. "\n-- " .. PICK_SIG[pick] end
		elseif (pick == "2023 new" or pick == "2023 old") and code:find(SIG_2023, 1, true) then
			env.BP_2023Variant = (pick == "2023 new") and "new" or "old"
			print("[Hooks] the " .. pick .. " GUI was picked: it loads instead of Bloxy's own")
		end
		return code
	end

	local heldSaid = false
	local function patched(code, name)
		if type(code) ~= "string" or isBloxyMain(code) then
			return _ORIG_LS(code, name)
		end
		if os.clock() < swallowUntil and bloxyTopbar(code) then
			print("[BP topbar] Bloxy's " .. tostring(bloxyTopbar(code)) .. " topbar script came after the GUI picked was loaded "
				.. "by itself: it isn't loaded over it")
			return function() end
		end
		-- (Addtion-Scripts) With the setup's < > on (Setup Back Forward.lua), nothing loads until the last question:
		-- one of Bloxy's own picks (a topbar GUI, safe chat ...) run before then is held, and it loads at the end from
		-- the final answers. The topbar waiting here (BP_PendingTopbar) is left as it is for then.
		local wizard = getgenv().BPWizard
		if type(wizard) == "table" and type(wizard.holdCode) == "function" and wizard.holdCode(code) then
			if not heldSaid then
				heldSaid = true
				print("[Hooks] one of Bloxy's picks tried to load during the setup: it loads after the last question")
			end
			return function() end
		end
		code = ownLegacy(code)
		code = realReset2008(code)
		code = noGuiLighting(code)
		do
			local ok, checked = pcall(checkPick, code)
			if ok and type(checked) == "string" then code = checked end
		end

		local pending = getgenv().BP_PendingTopbar
		local variant = getgenv().BP_2023Variant
		do
			local kind = bloxyTopbar(code)
			if kind then
				print("[BP topbar] Bloxy's " .. kind .. " topbar script came: mark " .. tostring(pending) .. ", 2023 variant "
					.. tostring(variant) .. ", the GUI picked " .. tostring(getgenv().BloxyTopbarPick))
			end
		end

		if pending then
			if pending == "2024" and code:find(SIG_2023, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2024, "2024")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2024 fetch failed", name)

			elseif pending == "2021" and code:find(SIG_2023, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2021, "2021")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2021 fetch failed", name)

			elseif pending == "2019" and code:find(SIG_2023, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2019, "2019")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2019 fetch failed", name)

			elseif pending == "2017" and code:find(SIG_2023, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2017, "2017")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2017 fetch failed", name)

			elseif pending == "2015early" and code:find(SIG_2014, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2015EARLY, "2015 early")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2015 early fetch failed", name)

			elseif pending == "2013mobile" and code:find(SIG_2013, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2013MOB, "2013 mobile")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2013 mobile fetch failed", name)

			elseif pending == "2011" and code:find(SIG_2013, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2011, "2011")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2011 fetch failed", name)

			elseif pending == "2008" and code:find(SIG_2013, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2008, "2008")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2008 fetch failed", name)

			elseif pending == "2006" and code:find(SIG_2013, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2006, "2006")
				if src then return _ORIG_LS(greener2006(src), name) end
				return _ORIG_LS("-- [Hook] 2006 fetch failed", name)

			elseif pending == "2005" and code:find(SIG_2013, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_2005, "2005")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 2005 fetch failed", name)

			elseif pending == "1989" and code:find(SIG_2013, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_1989, "1989")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 1989 fetch failed", name)

			elseif pending == "1988" and code:find(SIG_2013, 1, true) then
				getgenv().BP_PendingTopbar = nil
				getgenv().BP_2023Variant = nil
				local src = fetchURL(URL_1988, "1988")
				if src then return _ORIG_LS(src, name) end
				return _ORIG_LS("-- [Hook] 1988 fetch failed", name)
			end
		end

		-- Plain 2014: load the 2014 GUI as usual, plus the 2014 fix
		-- (backpack, hotbar size, menu background). Only once per session:
		-- it keeps watching for the 2014 GUI by itself. Skipped for the
		-- 2015 early hook, which has its own backpack.
		if not pending and code:find(SIG_2014, 1, true)
		   and not code:find("2015 EARLY HOOK", 1, true)
		   and not getgenv().BP_2014FixLoaded then
			local fn, err = _ORIG_LS(code, name)
			if type(fn) ~= "function" then return fn, err end
			return function(...)
				if not getgenv().BP_2014FixLoaded then
					getgenv().BP_2014FixLoaded = true
					task.spawn(function()
						local src = fetchURL(URL_2014FIX, "2014 fix")
						if not src then
							getgenv().BP_2014FixLoaded = nil
							return
						end
						local fix, fixErr = _ORIG_LS(src, "2014GuiFix")
						if not fix then
							warn("[2014 fix] Compile failed: " .. tostring(fixErr))
							return
						end
						local ok, runErr = pcall(fix)
						if not ok then warn("[2014 fix] Error: " .. tostring(runErr)) end
					end)
				end
				return fn(...)
			end
		end

		if variant and code:find(SIG_2023, 1, true) then
			getgenv().BP_2023Variant = nil

			if variant == "new" then
				print("[2023 Hook] Loading NEW 2023 GUI...")
				print("[BP topbar] the 2023 new GUI loads (2023 variant new)")
				local src = fetchURL(URL_2023_NEW, "2023 new")
				if src then return _ORIG_LS(src, name) end
				warn("[2023 Hook] NEW fetch failed — falling back to base 2023.")
			elseif variant == "old" then
				print("[2023 Hook] Loading OLD 2023 GUI...")
				print("[BP topbar] the 2023 old GUI loads (2023 variant old)")
				local src = fetchURL(URL_2023_OLD, "2023 old")
				if src then return alsoLoadHere(_ORIG_LS(src, name)) end
				warn("[2023 Hook] OLD fetch failed — falling back to base 2023.")
			end
		end

		-- (Addtion-Scripts) Bloxy's own topbar GUI, not swapped for one of this list's: said on screen
		if bloxyTopbar(code) then
			getgenv().BPGuiLoadingUntil = os.clock() + 45
			local pickNow = tostring(getgenv().BloxyTopbarPick or "none")
			print("[Hooks] Bloxy's own " .. bloxyTopbar(code) .. " GUI is loading (the GUI picked: " .. pickNow .. ")")
			print("[BP topbar] Bloxy's own " .. bloxyTopbar(code) .. " GUI loads (nothing swapped in)")
		end
		return _ORIG_LS(code, name)
	end

	-- (Addtion-Scripts) THE GUI PICKED, LOADED BY ITSELF. These GUIs load in place of one of Bloxy's topbar scripts, so
	-- they only came when Bloxy really ran that script after the pick. On the user's phone it didn't (2017: nothing
	-- loaded, the plain topbar stayed), and nothing showed why. A pick in the list now also checks, once the setup is
	-- done (or its confirm pressed), that its GUI started downloading; if not, it is loaded here, by itself.
	local DIRECT = {
		["2024"] = { URL_2024, "2024" }, ["2021"] = { URL_2021, "2021" }, ["2019"] = { URL_2019, "2019" },
		["2017"] = { URL_2017, "2017" }, ["2015early"] = { URL_2015EARLY, "2015 early" },
		["2013mobile"] = { URL_2013MOB, "2013 mobile" }, ["2011"] = { URL_2011, "2011" }, ["2008"] = { URL_2008, "2008" },
		["2006"] = { URL_2006, "2006", greener2006 }, ["2005"] = { URL_2005, "2005" }, ["1989"] = { URL_1989, "1989" },
		["1988"] = { URL_1988, "1988" },
	}
	getgenv().BP_MoreGuisDirect = {
		-- the GUI picked in the list, in this hook's names ("2015early" ...)
		picked = function() return pickedInList() end,
		-- this pick's GUI started downloading at or after since
		fetchedSince = function(pick, since)
			local d = DIRECT[pick]
			return d ~= nil and (fetchStartedAt[d[2]] or -math.huge) >= since
		end,
		load = function(pick)
			local d = DIRECT[pick]
			if not d then return false end
			local src = fetchURL(d[1], d[2])
			if not src then return false end
			if d[3] then
				local ok, fixed = pcall(d[3], src)
				if ok and type(fixed) == "string" then src = fixed end
			end
			local fn, err = _ORIG_LS(src, d[2])
			if type(fn) ~= "function" then
				warn("[More guis] the " .. d[2] .. " GUI couldn't be started: " .. tostring(err))
				return false
			end
			swallowUntil = os.clock() + 30
			getgenv().BP_PendingTopbar = nil
			getgenv().BP_2023Variant = nil
			print("[BP topbar] the " .. d[2] .. " GUI starts by itself")
			task.spawn(function()
				local ok, runErr = pcall(fn)
				if not ok then warn("[More guis] the " .. d[2] .. " GUI stopped with an error: " .. tostring(runErr)) end
			end)
			return true
		end,
	}

	pcall(function() getgenv().loadstring = patched end)
	pcall(function() _G.loadstring = patched end)
	-- (Addtion-Scripts) a topbar of Bloxy's that was waiting for this hook (the loader's BLOXY'S TOPBAR WAITS FOR MORE GUIS)
	getgenv().BP_MoreGuisReady = true
	print("[Hooks] Installed.")
end

------------------------------------------------------------
-- PART 1B: RETRO TOPBARPLUS HOOK
-- Redraws the game's TopbarPlus buttons as classic icons whenever the
-- old Legacy top bar is on screen (2019 / 2017 / 2016 / 2015) and puts
-- them back otherwise, so it runs once here and switches itself.
------------------------------------------------------------
task.spawn(function()
	local URL_RETRO_TOPBARPLUS = "https://gist.githubusercontent.com/eloredo413-hue/8089a272a2896d4bf743b8710f5b3be9/raw/1787e8a5b7364f6a5321c03925331ccfd2d18169/Retro%2520topbarplus%2520hook"

	print("[Retro TopbarPlus] Fetching...")
	local ok, src = pcall(function()
		return game:HttpGet(URL_RETRO_TOPBARPLUS, true)
	end)
	if not ok or type(src) ~= "string" or #src < 50 then
		warn("[Retro TopbarPlus] Fetch failed: " .. tostring(src))
		return
	end

	local fn, err = _ORIG_LS(src, "RetroTopbarPlus")
	if not fn then
		warn("[Retro TopbarPlus] Compile failed: " .. tostring(err))
		return
	end
	local ran, runErr = pcall(fn)
	if not ran then
		warn("[Retro TopbarPlus] Error: " .. tostring(runErr))
	end
end)

------------------------------------------------------------
-- PART 2: WIZARD DROPDOWN REWIRING
------------------------------------------------------------
task.spawn(function()
	local Players = game:GetService("Players")
	local RunService = game:GetService("RunService")

	local player = Players.LocalPlayer
	local pg = player:WaitForChild("PlayerGui")
	local sg = pg:WaitForChild("BloxyParadoxProject", 30)
	if not sg then
		warn("[Topbar Addon] GUI never appeared.")
		return
	end

	local handled = setmetatable({}, {__mode = "k"})

	local CLICK_ID = "rbxassetid://12221967"
	local soundCache = nil

	local function playClick()
		if not soundCache then
			local SoundService = game:GetService("SoundService")
			soundCache = SoundService:FindFirstChild("BloxyParadoxClick")
			if not soundCache then
				soundCache = Instance.new("Sound")
				soundCache.Name = "BloxyParadoxClick"
				soundCache.SoundId = CLICK_ID
				soundCache.Volume = 0.6
				soundCache.Parent = SoundService
			end
		end
		soundCache:Stop()
		soundCache:Play()
	end

	local function addHover(btn)
		btn.MouseEnter:Connect(function()
			if btn.Active then
				btn.BackgroundColor3 = Color3.fromRGB(44, 179, 255)
				btn.TextColor3 = Color3.fromRGB(255, 255, 255)
				btn.BorderColor3 = Color3.fromRGB(0, 0, 0)
			end
		end)
		btn.MouseLeave:Connect(function()
			btn.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
			btn.TextColor3 = Color3.fromRGB(0, 0, 0)
			btn.BorderColor3 = Color3.fromRGB(0, 0, 0)
		end)
	end

	local function addClickSound(btn)
		btn.MouseButton1Click:Connect(function()
			playClick()
		end)
	end

	local function findButton(slider, text)
		for _, child in ipairs(slider:GetChildren()) do
			if child:IsA("TextButton") and child.Text == text then
				return child
			end
		end
		return nil
	end

	-- The lowest button from a year newer than `year`. A button added
	-- right under it keeps the list in time order (newest first),
	-- whatever years the main script's dropdown already has.
	local function findNewerAnchor(slider, year)
		local anchor = nil
		for _, child in ipairs(slider:GetChildren()) do
			if child:IsA("TextButton") then
				local childYear = tonumber(child.Text:match("^%d%d%d%d"))
				if childYear and childYear > year
				   and (not anchor or child.Position.Y.Offset > anchor.Position.Y.Offset) then
					anchor = child
				end
			end
		end
		return anchor
	end

	local function shiftDown(slider, aboveY, amount, exclude)
		for _, child in ipairs(slider:GetChildren()) do
			if child:IsA("TextButton")
			   and child ~= exclude
			   and child.Position.Y.Offset > aboveY then
				child.Position = UDim2.new(0, 0, 0, child.Position.Y.Offset + amount)
			end
		end
		slider.CanvasSize = UDim2.new(0, 0, 0, slider.CanvasSize.Y.Offset + amount)
	end

	local function findToggle(frame)
		for _, child in ipairs(frame:GetChildren()) do
			if child:IsA("TextButton")
			   and (child.Text:find("▼", 1, true) or child.Text:find("▲", 1, true)) then
				return child
			end
		end
		return nil
	end

	-- Roblox auto-translation can reword labels like "2023 old" (it showed
	-- up as "2023 years old"), so it's turned off on the buttons we touch.
	local function noTranslate(obj)
		pcall(function() obj.AutoLocalize = false end)
	end

	-- Sets the dropdown's label, and keeps it for a moment in case the
	-- main script's own click handler rewrites it right after.
	-- (Addtion-Scripts) the newest label wins: 2017 / 2019 / 2021 / 2024 press "2023 old" first, and its label kept being put
	-- back for 0.6 s next to theirs, so the list could end up saying "2023 old" at the Confirm
	local toggleTurn = setmetatable({}, { __mode = "k" })
	local function updateToggle(frame, text)
		local wanted = text .. "  ▼"
		local turn = (toggleTurn[frame] or 0) + 1
		toggleTurn[frame] = turn
		task.spawn(function()
			local deadline = os.clock() + 0.6
			repeat
				if toggleTurn[frame] ~= turn then return end
				local toggle = findToggle(frame)
				if toggle then
					noTranslate(toggle)
					if toggle.Text ~= wanted then toggle.Text = wanted end
				end
				task.wait()
			until os.clock() > deadline
		end)
	end

	local function wipeHandlers(btn)
		if not getconnections then return end
		local ok, conns = pcall(getconnections, btn.MouseButton1Click)
		if not ok or type(conns) ~= "table" then return end
		for _, conn in ipairs(conns) do
			pcall(function() conn:Disconnect() end)
		end
	end

	-- (Addtion-Scripts) Bloxy's own handler of one of its years: the one that holds its option ({ text, id }). The first
	-- handler found was called before, and when another script had hooked the button first, Bloxy's never ran: its pick
	-- stayed "none" (nothing loaded) or the year picked before it (Bloxy's 2014 instead of 2008 ...).
	local getUps = (debug and debug.getupvalues) or getupvalues
	local setUp = (debug and debug.setupvalue) or setupvalue
	-- (Addtion-Scripts) each step of a topbar pick, in Roblox's developer console (/console in the chat, search "BP topbar")
	local function trace(text) print("[BP topbar] " .. text) end
	getgenv().BPTopbarTrace = trace
	-- (Addtion-Scripts) a pick in the list: once the setup is done (with its < >) or its confirm pressed, its GUI must have
	-- started downloading within 8 s (Bloxy ran its topbar script and the GUI was swapped in for it). If not, it is
	-- loaded by itself (BP_MoreGuisDirect). The newest pick only; and only while the list still shows it at the confirm.
	local ensureTurn = nil
	local function ensureLater(pick)
		local turn = {}
		ensureTurn = turn
		local pickedAt = os.clock()
		local function check()
			task.wait(8)
			if ensureTurn ~= turn then return end
			local direct = getgenv().BP_MoreGuisDirect
			if type(direct) ~= "table" then return end
			local now = direct.picked()
			if now ~= pick then
				trace("the " .. pick .. " pick isn't the GUI confirmed any more (" .. tostring(now) .. "): nothing more for it")
				return
			end
			if direct.fetchedSince(pick, pickedAt) then
				trace("the " .. pick .. " GUI came in place of Bloxy's topbar, as it should")
				return
			end
			trace("Bloxy's topbar script never came for the " .. pick .. " pick: its GUI is loaded by itself")
			direct.load(pick)
		end
		local wizard = getgenv().BPWizard
		if type(wizard) == "table" and type(wizard.later) == "function"
			and wizard.later("More guis: the GUI picked", function() task.spawn(check) end) then
			return
		end
		-- (no setup < >: once its confirm is pressed)
		task.spawn(function()
			local deadline = os.clock() + 180
			while os.clock() < deadline do
				if ensureTurn ~= turn then return end
				local at = getgenv().BPTopbarConfirmAt
				if type(at) == "number" and at >= pickedAt then
					check()
					return
				end
				task.wait(0.25)
			end
		end)
	end
	-- Bloxy's pick (its currentSelectionId) as one of its year handlers holds it: the handler's only text upvalue
	local function selectionOf(fn)
		if type(fn) ~= "function" or not getUps then return nil end
		local ok, ups = pcall(getUps, fn)
		if not ok or type(ups) ~= "table" then return nil end
		for k, v in pairs(ups) do
			if type(v) == "string" then return k, v end
		end
		return nil
	end
	local function isBloxyHandler(fn)
		if type(fn) ~= "function" or not getUps then return false end
		local ok, ups = pcall(getUps, fn)
		if not ok or type(ups) ~= "table" then return false end
		for _, v in pairs(ups) do
			if type(v) == "table" and type(rawget(v, "id")) == "string" and type(rawget(v, "text")) == "string" then
				return true
			end
		end
		return false
	end
	local function fireOriginal(btn)
		if not btn then return end
		local conns = nil
		if getconnections then
			local ok, list = pcall(getconnections, btn.MouseButton1Click)
			if ok and type(list) == "table" then conns = list end
		end
		if conns then
			for _, conn in ipairs(conns) do
				if conn.Function and isBloxyHandler(conn.Function) then
					pcall(conn.Function)
					return
				end
			end
			for _, conn in ipairs(conns) do
				if conn.Function then
					pcall(conn.Function)
					return
				end
			end
		end
		-- (no handler could be reached: the button's click is fired as a tap would)
		if firesignal then pcall(firesignal, btn.MouseButton1Click) end
	end

	-- (looked for 10 times a second: it went through Bloxy's windows on every frame for the whole game)
	-- (and each window only when it is new or something came into it, or every 2 s: Bloxy's windows that stay open
	-- were gone through 10 times a second)
	local lookedAt = setmetatable({}, { __mode = "k" })
	local changed = setmetatable({}, { __mode = "k" })
	local function needsLook(frame)
		local last = lookedAt[frame]
		if last == nil then
			frame.DescendantAdded:Connect(function() changed[frame] = true end)
			changed[frame] = true
		end
		if changed[frame] or os.clock() - (last or 0) > 2 then
			changed[frame] = nil
			lookedAt[frame] = os.clock()
			return true
		end
		return false
	end
	local lookAcc = 0
	RunService.RenderStepped:Connect(function(dt)
		if not sg or not sg.Parent then return end
		lookAcc = lookAcc + (dt or 0)
		if lookAcc < 0.1 then return end
		lookAcc = 0

		for _, frame in ipairs(sg:GetChildren()) do
			if frame:IsA("Frame") and not handled[frame] and needsLook(frame) then
				local slider = nil
				for _, d in ipairs(frame:GetDescendants()) do
					if d:IsA("ScrollingFrame") then
						for _, opt in ipairs(d:GetChildren()) do
							if opt:IsA("TextButton") and opt.Text:find("2023", 1, true) then
								slider = d
								break
							end
						end
					end
					if slider then break end
				end

				if slider then
					handled[frame] = true
					print("[Topbar Addon] Dropdown detected.")

					task.wait(0.1)

					-- (Addtion-Scripts) Bloxy's own 2023 handler: 2017 / 2019 / 2021 / 2024 call it straight away. They pressed the
					-- "2023 old" button for it, whose own handler marks "2023 old"; where that press came a moment late (the
					-- executor's firesignal), it came after theirs, and the 2023 old GUI loaded for a 2017 pick (the user's video)
					local bloxy2023Handler = nil
					local function pressBloxy2023(fallbackBtn)
						if bloxy2023Handler then
							pcall(bloxy2023Handler)
							-- (Addtion-Scripts) Bloxy's pick must now be its 2023, the script the GUI picked is swapped in for:
							-- else it is put there (Bloxy's confirm reads the same value)
							local k, sel = selectionOf(bloxy2023Handler)
							if k ~= nil and sel ~= "2023" and setUp then
								trace("Bloxy's pick stayed " .. tostring(sel) .. " after its 2023 handler: set to 2023")
								pcall(setUp, bloxy2023Handler, k, "2023")
								k, sel = selectionOf(bloxy2023Handler)
							end
							trace("Bloxy's pick is now " .. tostring(sel) .. (k == nil and " (its value couldn't be read)" or ""))
						elseif fallbackBtn then
							trace("Bloxy's own 2023 handler wasn't found: the 2023 old button is pressed for it")
							fireOriginal(fallbackBtn)
						end
					end
					-- the pick, marked now and again a moment later (after anything the press set late)
					local function markPick(pick)
						getgenv().Force2008BubbleChat = false
						getgenv().BP_PendingTopbar = pick
						getgenv().BP_2023Variant = nil
						local function again()
							if getgenv().BP_PendingTopbar == nil or getgenv().BP_2023Variant ~= nil then
								getgenv().BP_PendingTopbar = pick
								getgenv().BP_2023Variant = nil
							end
						end
						task.defer(again)
						task.delay(0.15, again)
						ensureLater(pick)
					end

					-- STEP 1: Split 2023
					if not findButton(slider, "2023 old") then
						local btn2023 = findButton(slider, "2023(w.i.p)")
							or findButton(slider, "2023 new")
							or findButton(slider, "2023")

						if btn2023 then
							local originalHandler = nil
							if getconnections then
								local ok, conns = pcall(getconnections, btn2023.MouseButton1Click)
								if ok and type(conns) == "table" then
									-- (Addtion-Scripts) Bloxy's own handler, the one that holds its option ({ text, id }): the button's
									-- first one is its click sound (Bloxy's buttons connect that first), and 2017 / 2019 / 2021 /
									-- 2024 / 2023 new / 2023 old only played the click: Bloxy's pick never became its 2023, so the
									-- GUI picked never loaded in place of it
									for _, conn in ipairs(conns) do
										if conn.Function and isBloxyHandler(conn.Function) then
											originalHandler = conn.Function
											break
										end
									end
									if not originalHandler then
										for _, conn in ipairs(conns) do
											if conn.Function then
												originalHandler = conn.Function
												break
											end
										end
									end
									for _, conn in ipairs(conns) do
										pcall(function() conn:Disconnect() end)
									end
								end
							end

							bloxy2023Handler = originalHandler
							do
								local k, sel = selectionOf(originalHandler)
								trace("Bloxy's 2023 button: " .. (originalHandler == nil and "no handler reached"
									or (isBloxyHandler(originalHandler) and "its year handler taken" or "a handler taken (not its year one)"))
									.. ", pick " .. tostring(sel) .. " (getconnections " .. tostring(getconnections ~= nil)
									.. ", getupvalues " .. tostring(getUps ~= nil) .. ", setupvalue " .. tostring(setUp ~= nil) .. ")")
							end
							noTranslate(btn2023)
							btn2023.Text = "2023 new"
							btn2023.MouseButton1Click:Connect(function()
								playClick()
								getgenv().Force2008BubbleChat = false
								getgenv().BP_PendingTopbar = nil
								getgenv().BP_2023Variant = "new"
								print("[2023 new] Selected.")
								trace("2023 new pressed (a tap, or another year pressing it)")
								if originalHandler then pcall(originalHandler) end
								updateToggle(frame, "2023 new")
							end)

							local btn2023Old = btn2023:Clone()
							btn2023Old.Name = "Topbar2023OldButton"
							noTranslate(btn2023Old)
							btn2023Old.Text = "2023 old"
							btn2023Old.Position = UDim2.new(0, 0, 0, btn2023.Position.Y.Offset + 35)
							btn2023Old.Parent = slider

							wipeHandlers(btn2023Old)
							addHover(btn2023Old)

							btn2023Old.MouseButton1Click:Connect(function()
								playClick()
								getgenv().Force2008BubbleChat = false
								getgenv().BP_PendingTopbar = nil
								getgenv().BP_2023Variant = "old"
								print("[2023 old] Selected.")
								trace("2023 old pressed (a tap, or another year pressing it)")
								if originalHandler then pcall(originalHandler) end
								updateToggle(frame, "2023 old")
							end)

							shiftDown(slider, btn2023.Position.Y.Offset, 35, btn2023Old)
							print("[Topbar Addon] 2023 split done.")
						end
					end

					task.wait(0.1)

					-- STEP 2: Insert 2024 (top, above 2023 new)
					if not findButton(slider, "2024") then
						local top = findButton(slider, "2023 new")
						local btn2023Old = findButton(slider, "2023 old")
						if top and btn2023Old then
							local topY = top.Position.Y.Offset
							local clone = btn2023Old:Clone()
							clone.Name = "Topbar2024Button"
							clone.Text = "2024"
							clone.Position = UDim2.new(0, 0, 0, topY)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								pressBloxy2023(btn2023Old)
								markPick("2024")
								print("[2024] Selected — will load on confirm.")
								trace("2024 picked in the list: mark " .. tostring(getgenv().BP_PendingTopbar) .. ", 2023 variant " .. tostring(getgenv().BP_2023Variant))
								updateToggle(frame, "2024")
							end)

							shiftDown(slider, topY - 1, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 3: Insert 2021
					if not findButton(slider, "2021") then
						local anchor = findButton(slider, "2023 old")
						if anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2021Button"
							clone.Text = "2021"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								pressBloxy2023(anchor)
								markPick("2021")
								print("[2021] Selected — will load on confirm.")
								trace("2021 picked in the list: mark " .. tostring(getgenv().BP_PendingTopbar) .. ", 2023 variant " .. tostring(getgenv().BP_2023Variant))
								updateToggle(frame, "2021")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 4: Insert 2019
					if not findButton(slider, "2019") then
						local anchor = findButton(slider, "2021") or findButton(slider, "2023 old")
						if anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2019Button"
							clone.Text = "2019"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								local btn2023Old = findButton(slider, "2023 old")
								pressBloxy2023(btn2023Old)
								markPick("2019")
								print("[2019] Selected — will load on confirm.")
								trace("2019 picked in the list: mark " .. tostring(getgenv().BP_PendingTopbar) .. ", 2023 variant " .. tostring(getgenv().BP_2023Variant))
								updateToggle(frame, "2019")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 5: Insert 2017
					if not findButton(slider, "2017") then
						local anchor = findButton(slider, "2019")
						if anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2017Button"
							clone.Text = "2017"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								local btn2023Old = findButton(slider, "2023 old")
								pressBloxy2023(btn2023Old)
								markPick("2017")
								print("[2017] Selected — will load on confirm.")
								trace("2017 picked in the list: mark " .. tostring(getgenv().BP_PendingTopbar) .. ", 2023 variant " .. tostring(getgenv().BP_2023Variant))
								updateToggle(frame, "2017")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 6: Insert 2015 early (under 2015). It's the 2014
					-- GUI with the 2015 backpack, so it rides on the 2014
					-- button.
					if not findButton(slider, "2015 early") then
						local btn2014 = findButton(slider, "2014")
						local anchor = findButton(slider, "2015") or findNewerAnchor(slider, 2015)
						if btn2014 and anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2015EarlyButton"
							clone.Text = "2015 early"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								fireOriginal(btn2014)
								getgenv().Force2008BubbleChat = false
								getgenv().BP_PendingTopbar = "2015early"
								ensureLater("2015early")
								getgenv().BP_2023Variant = nil
								print("[2015 early] Selected — will load on confirm.")
								updateToggle(frame, "2015 early")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 7: Insert 2013 mobile
					if not findButton(slider, "2013 mobile") then
						local anchor = findButton(slider, "2013")
						if anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2013MobileButton"
							clone.Text = "2013 mobile"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								fireOriginal(anchor)
								getgenv().Force2008BubbleChat = true
								getgenv().BP_PendingTopbar = "2013mobile"
								ensureLater("2013mobile")
								getgenv().BP_2023Variant = nil
								print("[2013 mobile] Selected — will load mobile GUI on confirm.")
								updateToggle(frame, "2013 mobile")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 7b: Insert 2011 (under the oldest year newer than it, like 2012).
					-- Like 2008, it rides on the 2013 button.
					if not findButton(slider, "2011") then
						local btn2013 = findButton(slider, "2013")
						local anchor = findNewerAnchor(slider, 2011)
						if btn2013 and anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2011Button"
							clone.Text = "2011"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								fireOriginal(btn2013)
								getgenv().Force2008BubbleChat = false
								getgenv().BP_PendingTopbar = "2011"
								ensureLater("2011")
								getgenv().BP_2023Variant = nil
								print("[2011] Selected — will load on confirm.")
								updateToggle(frame, "2011")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 8: Insert 2008 (under the oldest year newer than it, like 2010).
					-- Like 2006, it rides on the 2013 button.
					if not findButton(slider, "2008") then
						local btn2013 = findButton(slider, "2013")
						local anchor = findNewerAnchor(slider, 2008)
						if btn2013 and anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2008Button"
							clone.Text = "2008"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								fireOriginal(btn2013)
								getgenv().Force2008BubbleChat = false
								getgenv().BP_PendingTopbar = "2008"
								ensureLater("2008")
								getgenv().BP_2023Variant = nil
								print("[2008] Selected — will load on confirm.")
								updateToggle(frame, "2008")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 9: Insert 2006 (under the oldest year newer than it)
					if not findButton(slider, "2006") then
						local btn2013 = findButton(slider, "2013")
						local anchor = findNewerAnchor(slider, 2006)
						if btn2013 and anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2006Button"
							clone.Text = "2006"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								fireOriginal(btn2013)
								getgenv().Force2008BubbleChat = false
								getgenv().BP_PendingTopbar = "2006"
								ensureLater("2006")
								getgenv().BP_2023Variant = nil
								print("[2006] Selected — will load on confirm.")
								updateToggle(frame, "2006")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- (Addtion-Scripts) EASTER EGG: the "1989" option (the Interactive Physics window, 1989 Gui.lua). It is unlocked
					-- in the "saved settings" window (Saved Settings.lua: tap its title 8 times) - nothing on this page can do it,
					-- as picking an option moves the setup on. The unlock is kept in BloxyEasterEgg1989.json, so once it is
					-- there the option is in the list every time and never goes away.
					local EGG_FILE = "BloxyEasterEgg1989.json"
					local function eggUnlocked()
						local env = getgenv()
						if env.BP_1989Unlocked then return true end
						local ok, there = pcall(function() return isfile and isfile(EGG_FILE) end)
						if ok and there then env.BP_1989Unlocked = true return true end
						return false
					end
					local function insert1989()
						if findButton(slider, "1989") then return end
						local btn2013 = findButton(slider, "2013")
						local anchor = findButton(slider, "2005")
						if not (btn2013 and anchor) then return end
						local clone = anchor:Clone()
						clone.Name = "Topbar1989Button"
						clone.Text = "1989"
						clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
						clone.Parent = slider

						wipeHandlers(clone)
						noTranslate(clone)
						addHover(clone)

						clone.MouseButton1Click:Connect(function()
							playClick()
							fireOriginal(btn2013)
							getgenv().Force2008BubbleChat = false
							getgenv().BP_PendingTopbar = "1989"
							ensureLater("1989")
							getgenv().BP_2023Variant = nil
							print("[1989] Selected — will load on confirm.")
							updateToggle(frame, "1989")
						end)

						shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
					end

					-- (Addtion-Scripts) EASTER EGG number two: the "1988" option (the E Sprites joke GUI, 1988 Gui.lua). Unlocked in the
					-- "saved settings" window (Saved Settings.lua: type 1988 in the name box and press save); kept in
					-- BloxyEasterEgg1988.json, so it is in the list from then on, under 1989 when that is there too.
					local EGG_FILE_1988 = "BloxyEasterEgg1988.json"
					local function egg1988Unlocked()
						local env = getgenv()
						if env.BP_1988Unlocked then return true end
						local ok, there = pcall(function() return isfile and isfile(EGG_FILE_1988) end)
						if ok and there then env.BP_1988Unlocked = true return true end
						return false
					end
					local function insert1988()
						if findButton(slider, "1988") then return end
						local btn2013 = findButton(slider, "2013")
						local anchor = findButton(slider, "1989") or findButton(slider, "2005")
						if not (btn2013 and anchor) then return end
						local clone = anchor:Clone()
						clone.Name = "Topbar1988Button"
						clone.Text = "1988"
						clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
						clone.Parent = slider

						wipeHandlers(clone)
						noTranslate(clone)
						addHover(clone)

						clone.MouseButton1Click:Connect(function()
							playClick()
							fireOriginal(btn2013)
							getgenv().Force2008BubbleChat = false
							getgenv().BP_PendingTopbar = "1988"
							ensureLater("1988")
							getgenv().BP_2023Variant = nil
							print("[1988] Selected — will load on confirm.")
							updateToggle(frame, "1988")
						end)

						shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
					end

					-- STEP 10: Insert 2005
					if not findButton(slider, "2005") then
						local btn2013 = findButton(slider, "2013")
						local anchor = findButton(slider, "2006")
						if btn2013 and anchor then
							local clone = anchor:Clone()
							clone.Name = "Topbar2005Button"
							clone.Text = "2005"
							clone.Position = UDim2.new(0, 0, 0, anchor.Position.Y.Offset + 35)
							clone.Parent = slider

							wipeHandlers(clone)
							noTranslate(clone)
							addHover(clone)

							clone.MouseButton1Click:Connect(function()
								playClick()
								fireOriginal(btn2013)
								getgenv().Force2008BubbleChat = false
								getgenv().BP_PendingTopbar = "2005"
								ensureLater("2005")
								getgenv().BP_2023Variant = nil
								print("[2005] Selected — will load on confirm.")
								updateToggle(frame, "2005")
							end)

							shiftDown(slider, anchor.Position.Y.Offset, 35, clone)
						end
					end

					task.wait(0.1)

					-- STEP 11: the 1989 option, once the Easter egg has been unlocked
					if eggUnlocked() then insert1989() end
					-- (and the 1988 one, under it)
					if egg1988Unlocked() then insert1988() end

					print("[Topbar Addon] Done. Dropdown rebuilt.")
				end
			end
		end
	end)

	print("[Topbar Addon] Watching.")
end)

------------------------------------------------------------
-- PART 3: REPORT BUTTON DEDUPE (fixes 2017 double report)
------------------------------------------------------------
task.spawn(function()
	local Players = game:GetService("Players")
	local pg = Players.LocalPlayer:WaitForChild("PlayerGui")

	local REPORT_MATCHERS = { "report" }

	local function isReportButton(obj)
		if not (obj:IsA("TextButton") or obj:IsA("ImageButton")) then
			return false
		end
		local hay = (obj.Name or ""):lower()
		if obj:IsA("TextButton") then
			hay = hay .. " " .. (obj.Text or ""):lower()
		end
		for _, needle in ipairs(REPORT_MATCHERS) do
			if hay:find(needle, 1, true) then
				return true
			end
		end
		return false
	end

	local function getBloxyRoot()
		for _, c in ipairs(pg:GetChildren()) do
			if c:IsA("ScreenGui") and c.Name:find("Bloxy", 1, true) then
				return c
			end
		end
		return nil
	end

	local firstSeen = setmetatable({}, { __mode = "k" })

	local function dedupe()
		local root = getBloxyRoot()
		if not root then return end

		local reports = {}
		for _, d in ipairs(root:GetDescendants()) do
			if isReportButton(d) and d.Parent then
				if not firstSeen[d] then
					firstSeen[d] = os.clock()
				end
				table.insert(reports, d)
			end
		end

		if #reports <= 1 then return end

		table.sort(reports, function(a, b)
			return firstSeen[a] < firstSeen[b]
		end)

		for i = 1, #reports - 1 do
			local btn = reports[i]
			if btn and btn.Parent then
				print("[Dedupe] Removing older report button: " .. btn:GetFullName())
				pcall(function() btn:Destroy() end)
			end
		end
	end

	while true do
		task.wait(0.2)
		pcall(dedupe)
	end
end)