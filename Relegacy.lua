-- [[ RELEGACY (Addtion-Scripts loader) ]]
-- Loads "Relegacy" by LuaW1z (SpookW1z) straight from the Roblox Creator Store (asset 120164067652957) on your
-- own client and runs its scripts from the executor. Nothing of the model is copied into this repo: it is
-- fetched from Roblox each time.
--
-- Settings: getgenv().RelegacyConfig, read when this runs (Hammer stuff 2's relegacy dropdown sets it):
--   Outlines     (true)   the model's Highlights: the outline on parts
--   Discoloring  (true)   the model's Discoloring: parts coloured the way Lighting.Outlines did
--   StudsYear    (2013)   the model's Surfaces.Year: 2013 (the "R" studs), 2017 (the square ones) or false (none)
--   AllMaterials (false)  the model's Surfaces.Materials: studs on every material, as before 2019
--   Technology   ("Voxel") which lighting the model mimics: "Voxel" (the shiny 2013 - 2019 look), "ShadowMap"
--                          (2018 - 2019), "Compatibility" or "Legacy" (the model's approximation of the old lighting).
--                          When the model has no such setting, Lighting.Technology itself is set to it.
--   BlackOutlines (false) the model's outline Color set to black (else its own colour)
--   VideoLighting (true)  the Lighting of the model's video: ambient 70, brightness 3, no colour shift, no
--                          environment light, shadows on, the game's haze, bloom, sun rays and depth of field off
--   NoFog        (true)   no fog (FogStart / FogEnd inf, grey 192), as in the video
--   MorningTime  (false)  the video's time, 10:30 at latitude 0, kept there
--   Bloom        (true)   a Bloom, SunRays (true) sun rays, DepthOfField (false) depth of field: as Roblox makes them
--   ClassicSky   (false)  the video's sky (Roblox's classic default sky)
--   Tonemapper   (true)   the Retro tonemapper (a ColorGradingEffect)
--   NoTint       (true)   no colour tint from the model: a colour correction it adds is made grey, and a tinted Lighting
--                          colour it sets is made the grey of the same brightness (it turned everything green, the user)
--
-- Every setting counts at once. The model's own settings (the first six) are put into its scripts before they run,
-- so changing one stops the model and starts it again with the new one (the lighting ones only redo the lighting).
--
-- OFF (getgenv().__RelegacyStop(), Hammer's untick): the model is really stopped, not only hidden:
--   * its loops: its task.wait / wait / task.spawn / task.delay are ours, and its threads are cancelled
--   * its events: every :Connect it makes is noted (a hook on the signals) and disconnected; without that hook, the
--     ones on RunService / workspace / Lighting / the camera are found with getconnections
--   * anything of it still running after that finds no globals at all (its environment is emptied), so it can't go on
--   * what it made (Instance.new, its clones, what it put in Lighting / the camera) is destroyed
--   * the colour, material, surfaces and reflectance of every part are put back as they were before it started, and so
--     are the Lighting values it changed and Lighting.Technology
-- getgenv().__RelegacyCleanup() only puts back the lighting of the video (the model keeps running).

local Env = (getgenv and getgenv()) or _G

local ASSET_ID = 120164067652957
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local realTask = task
local realInstance = Instance

local CFG = Env.RelegacyConfig or {}
local function opt(key, default)
	local v = CFG[key]
	if v == nil then return default end
	return v
end
local SETTINGS = {
	Outlines = opt("Outlines", true),
	Discoloring = opt("Discoloring", true),
	BlackOutlines = opt("BlackOutlines", false),
	StudsYear = opt("StudsYear", 2013),
	AllMaterials = opt("AllMaterials", false),
	Technology = opt("Technology", "Voxel"),
	VideoLighting = opt("VideoLighting", true),
	NoFog = opt("NoFog", true),
	MorningTime = opt("MorningTime", false),
	Bloom = opt("Bloom", true),
	SunRays = opt("SunRays", true),
	DepthOfField = opt("DepthOfField", false),
	ClassicSky = opt("ClassicSky", false),
	Tonemapper = opt("Tonemapper", true),
	NoTint = opt("NoTint", true),
}
-- (the settings that are the model's own: a change to one of them starts the model again)
local MODEL_KEYS = { "Outlines", "Discoloring", "BlackOutlines", "StudsYear", "AllMaterials", "Technology" }
local function modelKey()
	local parts = {}
	for _, k in ipairs(MODEL_KEYS) do table.insert(parts, k .. "=" .. tostring(SETTINGS[k])) end
	return table.concat(parts, ";")
end

-- (the lighting this script writes itself: what the model changes is told apart from it)
-- (events can come a moment later, "deferred": so the value written is kept too, and an event showing it is ours)
local ourWrite = 0
local ourLighting = {}
local function write(obj, prop, value)
	ourWrite = ourWrite + 1
	if obj == Lighting then ourLighting[prop] = value end
	pcall(function() obj[prop] = value end)
	ourWrite = ourWrite - 1
end
local function ourValue(prop)
	if ourWrite > 0 then return true end
	local mine = ourLighting[prop]
	if mine == nil then return false end
	local ok, now = pcall(function() return Lighting[prop] end)
	return ok and now == mine
end

----------------------------------------------------------------------------------------------------
-- THE VIDEO'S LIGHTING (ours, apart from the model): put back by __RelegacyCleanup
----------------------------------------------------------------------------------------------------
local saved = {}
local conns = {}
local addedEffects = {}
local removedEffects = {}
local ourRemoved = setmetatable({}, { __mode = "k" })

local function setProp(obj, prop, value)
	local ok, old = pcall(function() return obj[prop] end)
	if not ok then return end
	if saved[prop] == nil then saved[prop] = { old } end
	write(obj, prop, value)
end
local function setAside(v)
	ourRemoved[v] = true
	table.insert(removedEffects, { v, v.Parent })
	pcall(function() v.Parent = nil end)
end

local function applyLighting()
	if SETTINGS.VideoLighting then
		setProp(Lighting, "Ambient", Color3.fromRGB(70, 70, 70))
		setProp(Lighting, "OutdoorAmbient", Color3.fromRGB(70, 70, 70))
		setProp(Lighting, "Brightness", 3)
		setProp(Lighting, "ColorShift_Bottom", Color3.new(0, 0, 0))
		setProp(Lighting, "ColorShift_Top", Color3.new(0, 0, 0))
		setProp(Lighting, "EnvironmentDiffuseScale", 0)
		setProp(Lighting, "EnvironmentSpecularScale", 0)
		setProp(Lighting, "GlobalShadows", true)
		setProp(Lighting, "ExposureCompensation", 0)
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("Atmosphere") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("BloomEffect") then
				setAside(v)
			end
		end
	end
	-- the fog of the video: none (FogEnd and FogStart at inf), grey 192
	if SETTINGS.NoFog then
		setProp(Lighting, "FogEnd", math.huge)
		setProp(Lighting, "FogStart", math.huge)
		setProp(Lighting, "FogColor", Color3.fromRGB(192, 192, 192))
	end
	-- the time of the video: 10:30 in the morning at latitude 0, kept there
	if SETTINGS.MorningTime then
		setProp(Lighting, "ClockTime", 10.5)
		setProp(Lighting, "GeographicLatitude", 0)
		table.insert(conns, Lighting:GetPropertyChangedSignal("ClockTime"):Connect(function()
			if Lighting.ClockTime ~= 10.5 then write(Lighting, "ClockTime", 10.5) end
		end))
	end
	-- the effects the video adds to Lighting, as Roblox makes them
	local function addEffect(className, name, setup)
		pcall(function()
			local e = realInstance.new(className)
			e.Name = name
			if setup then setup(e) end
			table.insert(addedEffects, e)
			e.Parent = Lighting
		end)
	end
	if SETTINGS.Bloom then addEffect("BloomEffect", "RelegacyBloom") end
	if SETTINGS.SunRays then addEffect("SunRaysEffect", "RelegacySunRays") end
	if SETTINGS.DepthOfField then addEffect("DepthOfFieldEffect", "RelegacyDepthOfField") end
	-- the video's sky: Roblox's classic default sky; the game's own skies set aside meanwhile
	if SETTINGS.ClassicSky then
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("Sky") then setAside(v) end
		end
		addEffect("Sky", "RelegacySky", function(sky)
			local side = "rbxassetid://6444884337"
			sky.SkyboxBk, sky.SkyboxFt, sky.SkyboxLf, sky.SkyboxRt = side, side, side, side
			sky.SkyboxDn = "rbxassetid://6444884785"
			sky.SkyboxUp = "rbxassetid://6412503613"
			sky.MoonTextureId = "rbxassetid://6444320592"
			sky.SunTextureId = "rbxassetid://6196665106"
		end)
	end
	if SETTINGS.Tonemapper then
		addEffect("ColorGradingEffect", "RelegacyColorGrading", function(grading)
			pcall(function() grading.TonemapperPreset = Enum.TonemapperPreset.Retro end)
		end)
	end
end

local function isOurs(obj)
	for _, e in ipairs(addedEffects) do if e == obj then return true end end
	return false
end

----------------------------------------------------------------------------------------------------
-- The model's settings, put into its scripts' source: each "Key = value," line of its settings gets the value
-- picked here, written the way the original is (a number, a string, an Enum, true / false / nil)
----------------------------------------------------------------------------------------------------
local function literalLike(original, value)
	if type(value) == "table" and value.raw then return value.raw end
	if value == nil or (value == false and original == "nil") then return "nil" end
	if type(value) == "boolean" then return tostring(value) end
	if type(value) == "number" then return tostring(value) end
	local enumType = string.match(original, "^Enum%.(%w+)%.")
	if enumType then return "Enum." .. enumType .. "." .. value end
	if string.match(original, "^[\"']") then return string.format("%q", value) end
	return string.format("%q", value)
end

local function patchSource(src)
	local wanted = {
		Highlights = SETTINGS.Outlines,
		Discoloring = SETTINGS.Discoloring,
		Year = SETTINGS.StudsYear == false and "nil" or SETTINGS.StudsYear,
		Materials = SETTINGS.AllMaterials,
		Technology = SETTINGS.Technology,
		-- (custom outline colour: only when black outlines are picked, else the model's own)
		Color = SETTINGS.BlackOutlines and { raw = "Color3.new(0, 0, 0)" } or nil,
	}
	local found = {}
	local out = string.gsub(src, "([^\n]*)", function(line)
		local indent, key, value, rest = string.match(line, "^(%s*)([%a_][%w_]*)%s*=%s*([^,%-]-)%s*(,?%s*%-%-.*)$")
		if not key then
			indent, key, value, rest = string.match(line, "^(%s*)([%a_][%w_]*)%s*=%s*([^,]-)%s*(,?)%s*$")
		end
		if not key or wanted[key] == nil or found[key] then return line end
		value = string.gsub(value, "%s+$", "")
		-- only settings lines: a plain value, not code
		if not (value == "true" or value == "false" or value == "nil" or string.match(value, "^%d+$")
			or string.match(value, "^[\"'][^\"']*[\"']$") or string.match(value, "^Enum%.%w+%.%w+$")) then
			return line
		end
		local new = wanted[key] == "nil" and "nil" or literalLike(value, wanted[key])
		found[key] = new
		return indent .. key .. " = " .. new .. rest
	end)
	return out, found
end


----------------------------------------------------------------------------------------------------
-- A RUN OF THE MODEL: its scripts run from their source in an environment of ours, so all of it can be stopped
----------------------------------------------------------------------------------------------------
local function forever()
	while true do coroutine.yield() end
end
-- (what the model finds for every global once it is stopped: calling anything waits for ever, so a loop or an event
-- of it that is still around stops there, quietly)
local dead
dead = setmetatable({}, {
	__index = function() return dead end,
	__newindex = function() end,
	__call = function() forever() end,
	__add = function() return dead end, __sub = function() return dead end,
	__mul = function() return dead end, __div = function() return dead end,
	__mod = function() return dead end, __pow = function() return dead end,
	__unm = function() return dead end,
	__lt = function() return false end, __le = function() return false end,
	__len = function() return 0 end,
	__concat = function() return "" end,
	__tostring = function() return "Relegacy (off)" end,
	__iter = function() return function() return nil end end,
})

Env.__RelegacyRuns = Env.__RelegacyRuns or {}
local PREFIX = "RelegacyModel#"

-- the run a function of the model's belongs to (its chunk name has the run's number), or nil
local function runOfFunction(fn)
	local okI, src = pcall(debug.info, fn, "s")
	if okI and type(src) == "string" then
		local id = string.match(src, "RelegacyModel#(%d+)")
		if id then
			local run = Env.__RelegacyRuns[tonumber(id)]
			if run and run.alive then return run end
			return nil
		end
	end
	if Env.__RelegacyChunkNames == false and getfenv then
		local okE, e = pcall(getfenv, fn)
		if okE and type(e) == "table" then
			for _, run in pairs(Env.__RelegacyRuns) do
				if run.alive and run.envs[e] then return run end
			end
		end
	end
	return nil
end

-- THE SIGNAL HOOK (once per game): a :Connect made by the model's code is noted, and its function is wrapped so
-- it does nothing once the model is stopped (and the parts it is given are noted before the model touches them)
local function installHook()
	if Env.__RelegacyChunkNames == nil then
		local okP, probe = pcall(function() return loadstring("return function() end", "=" .. PREFIX .. "0:probe")() end)
		local okI, src = false, nil
		if okP and probe then okI, src = pcall(debug.info, probe, "s") end
		Env.__RelegacyChunkNames = okI and type(src) == "string" and string.find(src, PREFIX, 1, true) ~= nil
	end
	if Env.__RelegacySignalHook ~= nil then return end
	Env.__RelegacySignalHook = false
	if not (hookmetamethod and getnamecallmethod) then return end
	local cc = newcclosure or function(f) return f end
	local ok = pcall(function()
		local old
		old = hookmetamethod(RunService.Heartbeat, "__namecall", cc(function(self, ...)
			local onConnect = Env.__RelegacyOnConnect
			if onConnect ~= nil and (not checkcaller or checkcaller()) then
				local method = getnamecallmethod()
				if method == "Connect" or method == "connect" or method == "Once" or method == "ConnectParallel" then
					local fn = ...
					if type(fn) == "function" then
						local run = onConnect(fn)
						if run then
							local conn = old(self, run.wrap(fn), select(2, ...))
							table.insert(run.conns, conn)
							return conn
						end
					end
				end
			end
			return old(self, ...)
		end))
	end)
	Env.__RelegacySignalHook = ok
end

local function anyRunAlive()
	for _, run in pairs(Env.__RelegacyRuns) do
		if run.alive then return true end
	end
	return false
end

-- (what a part looks like, noted before the model changes it)
local function snapPart(run, p)
	if run.snap[p] ~= nil then return end
	local ok, rec = pcall(function()
		return { p.Color, p.Material, p.TopSurface, p.BottomSurface, p.Reflectance }
	end)
	if ok then run.snap[p] = rec end
end

-- (an object the model makes again and again from one of its own, by :Clone(): told by its class, name and look)
local DECOR = {
	Texture = true, Decal = true, Highlight = true, SelectionBox = true, SurfaceAppearance = true, SurfaceGui = true,
	BoxHandleAdornment = true, SelectionSphere = true, SpecialMesh = false,
}
local function sigOf(o)
	local cls = o.ClassName
	if not DECOR[cls] then return nil end
	local extra = ""
	pcall(function()
		if cls == "Texture" or cls == "Decal" then
			extra = tostring(o.Texture) .. tostring(o.Face)
		elseif cls == "Highlight" then
			extra = tostring(o.OutlineColor) .. tostring(o.FillTransparency) .. tostring(o.OutlineTransparency)
		elseif cls == "SelectionBox" or cls == "SelectionSphere" or cls == "BoxHandleAdornment" then
			extra = tostring(o.Color3) .. tostring(o.Transparency)
		elseif cls == "SurfaceAppearance" then
			extra = tostring(o.ColorMap)
		end
	end)
	return cls .. "|" .. o.Name .. "|" .. extra
end

local function newRun()
	local id = (Env.__RelegacyRunCount or 0) + 1
	Env.__RelegacyRunCount = id
	local run = {
		id = id,
		key = modelKey(),
		alive = true,
		threads = setmetatable({}, { __mode = "k" }),
		envs = setmetatable({}, { __mode = "k" }),
		conns = {},
		ownConns = {},
		created = setmetatable({}, { __mode = "k" }),
		clones = setmetatable({}, { __mode = "k" }),
		children = setmetatable({}, { __mode = "k" }),
		snap = setmetatable({}, { __mode = "k" }),
		templateSigs = {},
		createdSigs = {},
		renderSteps = {},
		lightBase = {},
		lightChanged = {},
		lightRemoved = {},
		holderItems = {},
		modules = {},
		found = {},
	}
	local function track()
		run.threads[coroutine.running()] = true
	end
	local function gate(fn)
		if type(fn) ~= "function" then return fn end
		return function(...)
			if not run.alive then return end
			track()
			return fn(...)
		end
	end
	function run.wrap(fn)
		return function(...)
			if not run.alive then return end
			for i = 1, select("#", ...) do
				local a = select(i, ...)
				if typeof(a) == "Instance" and a:IsA("BasePart") then snapPart(run, a) end
			end
			return fn(...)
		end
	end
	local function spawner(real)
		return function(f, ...)
			if not run.alive then forever() end
			if type(f) == "thread" then
				run.threads[f] = true
				return real(f, ...)
			end
			local th = real(gate(f), ...)
			if type(th) == "thread" then run.threads[th] = true end
			return th
		end
	end
	run.task = setmetatable({
		spawn = spawner(realTask.spawn),
		defer = spawner(realTask.defer),
		delay = function(t, f, ...)
			if not run.alive then forever() end
			local th = realTask.delay(t, gate(f), ...)
			if type(th) == "thread" then run.threads[th] = true end
			return th
		end,
		wait = function(...)
			if not run.alive then forever() end
			track()
			local r = table.pack(realTask.wait(...))
			if not run.alive then forever() end
			return table.unpack(r, 1, r.n)
		end,
	}, { __index = realTask })
	run.wait = function(...)
		if not run.alive then forever() end
		track()
		local r = table.pack(wait(...))
		if not run.alive then forever() end
		return table.unpack(r, 1, r.n)
	end
	run.spawn = function(f)
		if not run.alive then forever() end
		return run.task.defer(f)
	end
	run.delay = function(t, f)
		return run.task.delay(t, f)
	end
	run.Instance = setmetatable({
		new = function(className, parent)
			if not run.alive then forever() end
			local obj = realInstance.new(className)
			run.created[obj] = true
			if parent ~= nil then obj.Parent = parent end
			return obj
		end,
		fromExisting = function(o)
			if not run.alive then forever() end
			local obj = realInstance.fromExisting(o)
			run.created[obj] = true
			return obj
		end,
	}, { __index = realInstance })
	Env.__RelegacyRuns[id] = run
	return run
end

----------------------------------------------------------------------------------------------------
-- Running the model's scripts from their source, with its settings put in
----------------------------------------------------------------------------------------------------
Env.__RelegacySources = Env.__RelegacySources or setmetatable({}, { __mode = "k" })
local function sourceOf(run, s)
	local ok, src = pcall(function() return s.Source end)
	if ok and type(src) == "string" and src ~= "" then return src end
	local pristine = run.pristineOf and run.pristineOf[s]
	if pristine then
		local hit = Env.__RelegacySources[pristine]
		if hit then return hit end
		local okP, srcP = pcall(function() return pristine.Source end)
		if okP and type(srcP) == "string" and srcP ~= "" then
			Env.__RelegacySources[pristine] = srcP
			return srcP
		end
	end
	if decompile then
		local target = pristine or s
		local ok2, dec = pcall(decompile, target)
		if ok2 and type(dec) == "string" and dec ~= "" then
			if pristine then Env.__RelegacySources[pristine] = dec end
			return dec
		end
	end
	return nil
end

local makeEnv
local function runChunk(run, s)
	local src = sourceOf(run, s)
	if not src then return false, "no source" end
	local found
	src, found = patchSource(src)
	for k, v in pairs(found) do run.found[k] = v end
	-- (its render steps, by name: unbound when it stops)
	for name in string.gmatch(src, "BindToRenderStep%s*%(%s*[\"']([^\"']+)[\"']") do
		run.renderSteps[name] = true
	end
	local fn, err = loadstring(src, "=" .. PREFIX .. run.id .. ":" .. s.Name)
	if not fn then return false, err end
	if setfenv then setfenv(fn, makeEnv(run, s)) end
	return pcall(fn)
end
local function modelRequire(run, target)
	if typeof(target) == "Instance" and target:IsA("ModuleScript") then
		local hit = run.modules[target]
		if hit then return hit[1] end
		local ok, res = runChunk(run, target)
		if not ok then
			local okReal, real = pcall(require, target)
			if okReal then res = real else error(res) end
		end
		run.modules[target] = { res }
		return res
	end
	return require(target)
end
function makeEnv(run, s)
	local base = (getfenv and getfenv(0)) or _G
	local env = {
		script = s,
		require = function(target) return modelRequire(run, target) end,
		Instance = run.Instance,
		task = run.task,
		wait = run.wait, Wait = run.wait,
		spawn = run.spawn, Spawn = run.spawn,
		delay = run.delay, Delay = run.delay,
	}
	-- (its own globals stay in its environment, as for a script in Roblox; once stopped it finds none)
	setmetatable(env, {
		__index = function(_, k)
			if not run.alive then return dead end
			return base[k]
		end,
	})
	run.envs[env] = true
	return env
end

----------------------------------------------------------------------------------------------------
-- STOPPING A RUN: its threads, events and render steps, what it made, and what it changed put back
----------------------------------------------------------------------------------------------------
local LIGHT_PROPS = {
	"Ambient", "OutdoorAmbient", "Brightness", "ColorShift_Top", "ColorShift_Bottom", "EnvironmentDiffuseScale",
	"EnvironmentSpecularScale", "GlobalShadows", "ShadowSoftness", "ExposureCompensation", "FogColor", "FogEnd",
	"FogStart", "ClockTime", "GeographicLatitude",
}
local function getTech()
	local tech
	pcall(function() tech = Lighting.Technology end)
	if tech == nil and gethiddenproperty then pcall(function() tech = gethiddenproperty(Lighting, "Technology") end) end
	return tech
end
local function setTech(value)
	if value == nil then return end
	local ok = pcall(function() Lighting.Technology = value end)
	if not ok and sethiddenproperty then pcall(sethiddenproperty, Lighting, "Technology", value) end
end
Env.__RelegacyBaseTech = Env.__RelegacyBaseTech or getTech()

local function sweepConnections(run)
	if not getconnections then return 0 end
	local cam = workspace.CurrentCamera
	local signals = {}
	local function add(getter)
		local ok, sig = pcall(getter)
		if ok and sig then table.insert(signals, sig) end
	end
	for _, name in ipairs({ "RenderStepped", "Heartbeat", "Stepped", "PreRender", "PreAnimation", "PreSimulation", "PostSimulation" }) do
		add(function() return RunService[name] end)
	end
	for _, obj in ipairs({ workspace, Lighting, cam }) do
		if obj then
			add(function() return obj.DescendantAdded end)
			add(function() return obj.DescendantRemoving end)
			add(function() return obj.ChildAdded end)
			add(function() return obj.ChildRemoved end)
			add(function() return obj.Changed end)
		end
	end
	add(function() return workspace:GetPropertyChangedSignal("CurrentCamera") end)
	add(function() return Players.PlayerAdded end)
	add(function() return Players.LocalPlayer.CharacterAdded end)
	for _, prop in ipairs(LIGHT_PROPS) do
		add(function() return Lighting:GetPropertyChangedSignal(prop) end)
	end
	local n = 0
	for _, sig in ipairs(signals) do
		local ok, list = pcall(getconnections, sig)
		if ok and type(list) == "table" then
			for _, c in ipairs(list) do
				local fn
				pcall(function() fn = c.Function end)
				if type(fn) == "function" then
					local okI, src = pcall(debug.info, fn, "s")
					local mine = okI and type(src) == "string" and string.match(src, "RelegacyModel#(%d+)") == tostring(run.id)
					if not mine and Env.__RelegacyChunkNames == false and getfenv then
						local okE, e = pcall(getfenv, fn)
						mine = okE and run.envs[e] == true
					end
					if mine then
						pcall(function() c:Disconnect() end)
						n = n + 1
					end
				end
			end
		end
	end
	return n
end

local function stopRun(run, why)
	if not run or run.stopped then return end
	run.stopped = true
	Env.__RelegacyStopping = (Env.__RelegacyStopping or 0) + 1
	run.alive = false
	Env.__RelegacyRuns[run.id] = nil
	if not anyRunAlive() then Env.__RelegacyOnConnect = nil end
	if Env.__RelegacyRun == run then Env.__RelegacyRun = nil end
	local me = coroutine.running()
	-- its threads
	local nThreads = 0
	for th in pairs(run.threads) do
		if th ~= me and coroutine.status(th) ~= "dead" then
			if pcall(realTask.cancel, th) then nThreads = nThreads + 1 end
		end
	end
	-- its events and render steps
	local nConns = 0
	for _, c in ipairs(run.conns) do
		pcall(function() c:Disconnect() end)
		nConns = nConns + 1
	end
	run.conns = {}
	nConns = nConns + sweepConnections(run)
	for name in pairs(run.renderSteps) do
		pcall(function() RunService:UnbindFromRenderStep(name) end)
	end
	for _, c in ipairs(run.ownConns) do pcall(function() c:Disconnect() end) end
	run.ownConns = {}
	-- no globals left for whatever of it is still around
	for env in pairs(run.envs) do
		for k in pairs(env) do rawset(env, k, nil) end
	end
	-- what it made
	local nMade = 0
	local function destroy(obj)
		if obj and obj ~= Lighting and obj ~= workspace then
			if pcall(function() obj:Destroy() end) then nMade = nMade + 1 end
		end
	end
	for obj in pairs(run.created) do destroy(obj) end
	for obj in pairs(run.clones) do destroy(obj) end
	for obj in pairs(run.children) do destroy(obj) end
	for _, obj in ipairs(run.holderItems) do destroy(obj) end
	if run.holder then destroy(run.holder) end
	-- the parts as they were
	local nParts, count = 0, 0
	for part, rec in pairs(run.snap) do
		count = count + 1
		if part.Parent then
			pcall(function()
				local changed = false
				if part.Color ~= rec[1] then part.Color = rec[1] changed = true end
				if part.Material ~= rec[2] then part.Material = rec[2] changed = true end
				if part.TopSurface ~= rec[3] then part.TopSurface = rec[3] changed = true end
				if part.BottomSurface ~= rec[4] then part.BottomSurface = rec[4] changed = true end
				if part.Reflectance ~= rec[5] then part.Reflectance = rec[5] changed = true end
				if changed then nParts = nParts + 1 end
			end)
		end
		if count % 4000 == 0 then realTask.wait() end
	end
	run.snap = {}
	-- the Lighting it changed, its technology, and what it took out of Lighting
	for prop in pairs(run.lightChanged) do
		local box = run.lightBase[prop]
		if box then write(Lighting, prop, box[1]) end
	end
	if run.techBefore ~= nil and getTech() ~= run.techBefore then setTech(run.techBefore) end
	for _, child in ipairs(run.lightRemoved) do
		if child.Parent == nil then pcall(function() child.Parent = Lighting end) end
	end
	Env.__RelegacyStopping = math.max(0, (Env.__RelegacyStopping or 1) - 1)
	print(string.format("[Relegacy] stopped%s: %d threads, %d events, %d things it made, %d parts put back",
		why and (" (" .. why .. ")") or "", nThreads, nConns, nMade, nParts))
end


----------------------------------------------------------------------------------------------------
-- NO TINT (NoTint): what the model adds to Lighting / the camera while it starts is noted (so turning it off takes
-- it away, clones too, not only what it makes with Instance.new), and a colour tint from it is made grey: a colour
-- correction's TintColor, and a clearly coloured Lighting colour it sets. Each is said once in the console.
----------------------------------------------------------------------------------------------------
local guardConns = {}
local told = {}
local function say(key, text)
	if told[key] then return end
	told[key] = true
	print("[Relegacy] no tint: " .. text)
end
local function tinted(c)
	local L = 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
	if L < 0.03 then return false, L end
	local top = math.max(c.R, c.G, c.B)
	local low = math.min(c.R, c.G, c.B)
	return (top - low) / math.max(top, 1e-3) > 0.12, L
end
local function grey(c)
	local L = 0.3 * c.R + 0.59 * c.G + 0.11 * c.B
	return Color3.new(L, L, L)
end
local function neutralEffect(e)
	if not SETTINGS.NoTint then return end
	pcall(function()
		if e:IsA("ColorCorrectionEffect") then
			local function fix()
				local t = e.TintColor
				if tinted(t) then
					say("cc" .. e.Name, string.format("%s's tint (%d, %d, %d) made white", e:GetFullName(),
						t.R * 255, t.G * 255, t.B * 255))
					write(e, "TintColor", Color3.new(1, 1, 1))
				end
			end
			fix()
			table.insert(guardConns, e:GetPropertyChangedSignal("TintColor"):Connect(fix))
		end
	end)
end
local LIGHT_COLOURS = { "Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom", "FogColor" }
-- (the model's start: what is added to Lighting then is the model's)
Env.__RelegacyStartWindow = Env.__RelegacyStartWindow or 0
local function inStart()
	return os.clock() < Env.__RelegacyStartWindow
end
local function liveRun()
	local run = Env.__RelegacyRun
	if run and run.alive then return run end
	return nil
end
local function watchLighting()
	local cam = workspace.CurrentCamera
	for _, parent in ipairs({ Lighting, cam }) do
		if parent then
			table.insert(guardConns, parent.ChildAdded:Connect(function(child)
				local run = liveRun()
				if not run or not inStart() or isOurs(child) then return end
				if child:IsA("PostEffect") or child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("Clouds") then
					run.children[child] = true
					realTask.defer(neutralEffect, child)
				end
			end))
		end
	end
	for _, prop in ipairs(LIGHT_COLOURS) do
		table.insert(guardConns, Lighting:GetPropertyChangedSignal(prop):Connect(function()
			if ourValue(prop) then return end
			-- (with the video's lighting on, every Lighting colour is meant grey: kept so all along; else only the
			-- model's start, so the game's own coloured lighting stays)
			if not SETTINGS.NoTint or not (SETTINGS.VideoLighting or (liveRun() and inStart())) then return end
			local c = Lighting[prop]
			if typeof(c) == "Color3" and tinted(c) then
				say(prop, string.format("Lighting.%s set to (%d, %d, %d): made grey", prop, c.R * 255, c.G * 255, c.B * 255))
				write(Lighting, prop, grey(c))
			end
		end))
	end
end

local function cleanupLighting()
	for _, c in ipairs(guardConns) do pcall(function() c:Disconnect() end) end
	guardConns = {}
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	for prop, box in pairs(saved) do write(Lighting, prop, box[1]) end
	saved = {}
	for _, v in ipairs(addedEffects) do pcall(function() v:Destroy() end) end
	addedEffects = {}
	for _, pair in ipairs(removedEffects) do pcall(function() pair[1].Parent = pair[2] end) end
	removedEffects = {}
end

----------------------------------------------------------------------------------------------------
-- STARTING THE MODEL (a new run)
----------------------------------------------------------------------------------------------------
local function loadPristine()
	local cached = Env.__RelegacyPristine
	if cached then return cached end
	local ok, objects = pcall(function() return game:GetObjects("rbxassetid://" .. ASSET_ID) end)
	if not ok or type(objects) ~= "table" or #objects == 0 then
		warn("[Relegacy] couldn't load the model from the Creator Store: " .. tostring(objects))
		return nil
	end
	local folder = realInstance.new("Folder")
	folder.Name = "Relegacy"
	for _, obj in ipairs(objects) do obj.Parent = folder end
	Env.__RelegacyPristine = folder
	return folder
end

local function startModel(run)
	run.threads[coroutine.running()] = true
	installHook()
	local pristine = loadPristine()
	if not pristine then
		stopRun(run, "no model")
		return
	end
	if not run.alive then return end

	-- every part as it is now, before the model changes it (a few thousand a frame)
	local count = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			snapPart(run, d)
			count = count + 1
			if count % 4000 == 0 then
				realTask.wait()
				if not run.alive then return end
			end
		end
	end
	-- the Lighting as it is now, and its technology
	for _, prop in ipairs(LIGHT_PROPS) do
		local ok, v = pcall(function() return Lighting[prop] end)
		if ok then run.lightBase[prop] = { v } end
	end
	run.techBefore = getTech()

	-- the model's own copy for this run (the one from Roblox is kept as it came, for the next run)
	local okC, holder = pcall(function() return pristine:Clone() end)
	if not okC or not holder then holder = pristine end
	run.holder = holder
	run.pristineOf = setmetatable({}, { __mode = "k" })
	local pd, hd = pristine:GetDescendants(), holder:GetDescendants()
	if holder ~= pristine and #pd == #hd then
		for i, d in ipairs(hd) do run.pristineOf[d] = pd[i] end
	end
	local mains = {}
	for _, d in ipairs(hd) do
		table.insert(run.holderItems, d)
		local sig = sigOf(d)
		if sig then run.templateSigs[sig] = true end
		if d:IsA("LocalScript") or (d:IsA("Script") and d.RunContext == Enum.RunContext.Client) then
			pcall(function() d.Enabled = false end)
			if string.find(string.lower(d.Name), "relegacy", 1, true) then table.insert(mains, 1, d)
			else table.insert(mains, d) end
		end
	end
	if mains[1] and string.find(string.lower(mains[1].Name), "relegacy", 1, true) then mains = { mains[1] } end
	if #mains == 0 then
		warn("[Relegacy] the model has no client script to run")
		stopRun(run, "no script")
		return
	end

	-- what it does from here on: parts it gets to (noted before it changes them), its clones, the Lighting it changes
	local function added(d)
		if not run.alive then return end
		if d:IsA("BasePart") then snapPart(run, d) return end
		local sig = sigOf(d)
		if not sig then return end
		if run.created[d] then
			run.createdSigs[sig] = true
		elseif run.templateSigs[sig] or run.createdSigs[sig] then
			run.clones[d] = true
		end
	end
	table.insert(run.ownConns, workspace.DescendantAdded:Connect(added))
	table.insert(run.ownConns, Lighting.DescendantAdded:Connect(added))
	table.insert(run.ownConns, Lighting.Changed:Connect(function(prop)
		if not inStart() or not run.lightBase[prop] or ourValue(prop) then return end
		run.lightChanged[prop] = true
	end))
	table.insert(run.ownConns, Lighting.ChildRemoved:Connect(function(child)
		if not inStart() or ourRemoved[child] or isOurs(child) or run.children[child] or run.created[child] then return end
		table.insert(run.lightRemoved, child)
	end))

	Env.__RelegacyStartWindow = os.clock() + 20
	Env.__RelegacyOnConnect = runOfFunction
	for _, s in ipairs(mains) do
		realTask.spawn(function()
			run.threads[coroutine.running()] = true
			local okRun, err = runChunk(run, s)
			if not okRun and run.alive then warn("[Relegacy] " .. s.Name .. ": " .. tostring(err)) end
		end)
	end
	realTask.delay(2, function()
		if not run.alive then return end
		local parts = {}
		for k, v in pairs(run.found) do table.insert(parts, k .. " = " .. tostring(v)) end
		print("[Relegacy] started " .. mains[1].Name .. " (" .. count .. " parts noted to put back); its settings found and set: "
			.. (#parts > 0 and table.concat(parts, ", ") or "none")
			.. (Env.__RelegacySignalHook and "" or " (no signal hook in this executor: its events are found by getconnections when it stops)"))
		-- (no technology setting in the model: Lighting.Technology itself)
		if run.found.Technology == nil then
			local tech
			pcall(function() tech = Enum.Technology[SETTINGS.Technology] end)
			if tech then
				setTech(tech)
				print("[Relegacy] technology: Lighting.Technology set to " .. tostring(SETTINGS.Technology)
					.. " (now " .. tostring(getTech()) .. ")")
			end
		end
	end)
end

----------------------------------------------------------------------------------------------------
-- THIS RUN OF THE SCRIPT: the model kept (same settings) or started again (changed), then the lighting redone
----------------------------------------------------------------------------------------------------
-- (a stop still putting parts back: waited for, so the next start notes them as they really are)
do local waited = 0 while (Env.__RelegacyStopping or 0) > 0 and waited < 10 do waited = waited + realTask.wait() end end
local prev = Env.__RelegacyRun
local key = modelKey()
if prev and prev.alive and prev.key ~= key then
	stopRun(prev, "its settings changed")
	prev = nil
end
-- (an older version of this script: its own cleanup)
if type(Env.__RelegacyCleanup) == "function" then pcall(Env.__RelegacyCleanup) end
Env.__RelegacyModelStarted = nil

applyLighting()
watchLighting()
local run = (prev and prev.alive) and prev or nil
if run then
	for child in pairs(run.children) do
		if child.Parent then neutralEffect(child) end
	end
	print("[Relegacy] lighting updated (Relegacy itself kept running: its own settings didn't change)")
else
	run = newRun()
	Env.__RelegacyRun = run
	realTask.spawn(startModel, run)
end

Env.__RelegacyCleanup = function()
	cleanupLighting()
	Env.__RelegacyCleanup = nil
end

-- turning it off (Hammer's untick): the model stopped and what it did put back, then the lighting back
Env.__RelegacyStop = function()
	local list = {}
	for _, r in pairs(Env.__RelegacyRuns) do table.insert(list, r) end
	for _, r in ipairs(list) do stopRun(r, "turned off") end
	if Env.__RelegacyRun then stopRun(Env.__RelegacyRun, "turned off") end
	Env.__RelegacyRun = nil
	Env.__RelegacyOnConnect = nil
	if type(Env.__RelegacyCleanup) == "function" then pcall(Env.__RelegacyCleanup) end
end
