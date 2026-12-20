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
--   Technology   ("Voxel") which lighting the model mimics, where its settings have that choice: "Voxel" (the shiny
--                          2013 - 2019 look) or "ShadowMap" (2018 - 2019)
--   BlackOutlines (false) the model's outline Color set to black (else its own colour)
--   (Technology can also be "Compatibility" or "Legacy", the model's approximation of the old Legacy lighting)
--   VideoLighting (true)  the Lighting of the model's video: ambient 70, brightness 3, no colour shift, no
--                          environment light, shadows on, the game's haze, bloom, sun rays and depth of field off
--   NoFog        (true)   no fog (FogStart / FogEnd inf, grey 192), as in the video
--   MorningTime  (false)  the video's time, 10:30 at latitude 0, kept there
--   Bloom        (true)   a Bloom, SunRays (true) sun rays, DepthOfField (false) depth of field: as Roblox makes them
--   ClassicSky   (false)  the video's sky (Roblox's classic default sky)
--   Tonemapper   (true)   the Retro tonemapper (a ColorGradingEffect)
--   NoTint       (true)   no colour tint from the model: a colour correction it adds is made grey, and a tinted Lighting
--                          colour it sets is made the grey of the same brightness (it turned everything green, the user)
-- The model's own settings (the first five) are put into its scripts before they run, so they count from the
-- next time it starts: the model has no off switch, so it is started once per game. The last two change at once.
--
-- getgenv().__RelegacyCleanup() puts the Lighting back and removes what the model made (its outlines). Colours it
-- changed on parts stay until you rejoin.

local Env = (getgenv and getgenv()) or _G
if type(Env.__RelegacyCleanup) == "function" then pcall(Env.__RelegacyCleanup) end

local ASSET_ID = 120164067652957
local Lighting = game:GetService("Lighting")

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

local saved = {}
local conns = {}
local addedEffects = {}
local removedEffects = {}

local function setProp(obj, prop, value)
	local ok, old = pcall(function() return obj[prop] end)
	if not ok then return end
	if saved[prop] == nil then saved[prop] = { old } end
	pcall(function() obj[prop] = value end)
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
				table.insert(removedEffects, { v, v.Parent })
				v.Parent = nil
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
			if Lighting.ClockTime ~= 10.5 then Lighting.ClockTime = 10.5 end
		end))
	end
	-- the effects the video adds to Lighting, as Roblox makes them
	local function addEffect(className, name, setup)
		pcall(function()
			local e = Instance.new(className)
			e.Name = name
			if setup then setup(e) end
			e.Parent = Lighting
			table.insert(addedEffects, e)
		end)
	end
	if SETTINGS.Bloom then addEffect("BloomEffect", "RelegacyBloom") end
	if SETTINGS.SunRays then addEffect("SunRaysEffect", "RelegacySunRays") end
	if SETTINGS.DepthOfField then addEffect("DepthOfFieldEffect", "RelegacyDepthOfField") end
	-- the video's sky: Roblox's classic default sky; the game's own skies set aside meanwhile
	if SETTINGS.ClassicSky then
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("Sky") then
				table.insert(removedEffects, { v, v.Parent })
				v.Parent = nil
			end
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
		pcall(function()
			local grading = Instance.new("ColorGradingEffect")
			grading.Name = "RelegacyColorGrading"
			pcall(function() grading.TonemapperPreset = Enum.TonemapperPreset.Retro end)
			grading.Parent = Lighting
			table.insert(addedEffects, grading)
		end)
	end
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
		found[key] = value
		local new = wanted[key] == "nil" and "nil" or literalLike(value, wanted[key])
		return indent .. key .. " = " .. new .. rest
	end)
	return out, found
end

----------------------------------------------------------------------------------------------------
-- Running the model's scripts from their source, with its settings put in. What it makes with Instance.new is
-- remembered, so turning it off can take it away again.
----------------------------------------------------------------------------------------------------
local created = setmetatable({}, { __mode = "k" })
local moduleCache = {}
local makeEnv
local function sourceOf(s)
	local ok, src = pcall(function() return s.Source end)
	if ok and type(src) == "string" and src ~= "" then return src end
	if decompile then
		local ok2, dec = pcall(decompile, s)
		if ok2 and type(dec) == "string" and dec ~= "" then return dec end
	end
	return nil
end
local allFound = {}
local function runChunk(s)
	local src = sourceOf(s)
	if not src then return false, "no source" end
	local found
	src, found = patchSource(src)
	for k, v in pairs(found) do allFound[k] = v end
	local fn, err = loadstring(src, "=" .. s:GetFullName())
	if not fn then return false, err end
	if setfenv then setfenv(fn, makeEnv(s)) end
	return pcall(fn)
end
local function modelRequire(target)
	if typeof(target) == "Instance" and target:IsA("ModuleScript") then
		local hit = moduleCache[target]
		if hit then return hit[1] end
		local ok, res = runChunk(target)
		if not ok then
			local okReal, real = pcall(require, target)
			if okReal then res = real else error(res) end
		end
		moduleCache[target] = { res }
		return res
	end
	return require(target)
end
local trackedInstance = setmetatable({
	new = function(className, parent)
		local obj = Instance.new(className)
		created[obj] = true
		if parent then obj.Parent = parent end
		return obj
	end,
}, { __index = Instance })
function makeEnv(s)
	local base = (getfenv and getfenv(0)) or _G
	return setmetatable({ script = s, require = modelRequire, Instance = trackedInstance },
		{ __index = base, __newindex = base })
end


----------------------------------------------------------------------------------------------------
-- NO TINT (NoTint): what the model adds to Lighting / the camera while it runs is noted (so turning it off takes it
-- away, clones too, not only what it makes with Instance.new), and a colour tint from it is made grey: a colour
-- correction's TintColor, and a clearly coloured Lighting colour it sets. Each is said once in the console.
----------------------------------------------------------------------------------------------------
local modelChildren = Env.__RelegacyChildren or setmetatable({}, { __mode = "k" })
Env.__RelegacyChildren = modelChildren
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
					e.TintColor = Color3.new(1, 1, 1)
				end
			end
			fix()
			table.insert(guardConns, e:GetPropertyChangedSignal("TintColor"):Connect(fix))
		end
	end)
end
local LIGHT_COLOURS = { "Ambient", "OutdoorAmbient", "ColorShift_Top", "ColorShift_Bottom", "FogColor" }
-- (the model's start, once per game: what is added to Lighting then is the model's)
Env.__RelegacyStartWindow = Env.__RelegacyStartWindow or 0
local function inStart()
	return os.clock() < Env.__RelegacyStartWindow
end
local function watchModel()
	local cam = workspace.CurrentCamera
	for _, parent in ipairs({ Lighting, cam }) do
		if parent then
			table.insert(guardConns, parent.ChildAdded:Connect(function(child)
				if not inStart() then return end
				if child:IsA("PostEffect") or child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("Clouds") then
					for _, ours in ipairs(addedEffects) do if ours == child then return end end
					modelChildren[child] = true
					task.defer(neutralEffect, child)
				end
			end))
		end
	end
	for _, prop in ipairs(LIGHT_COLOURS) do
		table.insert(guardConns, Lighting:GetPropertyChangedSignal(prop):Connect(function()
			-- (with the video's lighting on, every Lighting colour is meant grey: kept so all along; else only the
			-- model's start, so the game's own coloured lighting stays)
			if not SETTINGS.NoTint or not (SETTINGS.VideoLighting or inStart()) then return end
			local c = Lighting[prop]
			if typeof(c) == "Color3" and tinted(c) then
				say(prop, string.format("Lighting.%s set to (%d, %d, %d): made grey", prop, c.R * 255, c.G * 255, c.B * 255))
				Lighting[prop] = grey(c)
			end
		end))
	end
end

local function startModel()
	local ok, objects = pcall(function() return game:GetObjects("rbxassetid://" .. ASSET_ID) end)
	if not ok or type(objects) ~= "table" or #objects == 0 then
		warn("[Relegacy] couldn't load the model from the Creator Store: " .. tostring(objects))
		Env.__RelegacyModelStarted = nil
		return
	end
	local holder = Instance.new("Folder")
	holder.Name = "Relegacy"
	for _, obj in ipairs(objects) do obj.Parent = holder end
	local mains = {}
	for _, d in ipairs(holder:GetDescendants()) do
		if d:IsA("LocalScript") or (d:IsA("Script") and d.RunContext == Enum.RunContext.Client) then
			pcall(function() d.Enabled = false end)
			if string.find(string.lower(d.Name), "relegacy", 1, true) then table.insert(mains, 1, d)
			else table.insert(mains, d) end
		end
	end
	if mains[1] and string.find(string.lower(mains[1].Name), "relegacy", 1, true) then mains = { mains[1] } end
	if #mains == 0 then
		warn("[Relegacy] the model has no client script to run")
		return
	end
	for _, s in ipairs(mains) do
		task.spawn(function()
			local okRun, err = runChunk(s)
			if not okRun then warn("[Relegacy] " .. s.Name .. ": " .. tostring(err)) end
		end)
	end
	task.delay(2, function()
		local parts = {}
		for k, v in pairs(allFound) do table.insert(parts, k .. " = " .. tostring(v)) end
		print("[Relegacy] loaded " .. mains[1].Name .. "; its settings found and set: "
			.. (#parts > 0 and table.concat(parts, ", ") or "none"))
		if allFound.Technology == nil and SETTINGS.Technology ~= "Voxel" then
			print("[Relegacy] (this version of the model has no technology setting: it keeps its own)")
		end
	end)
end

applyLighting()
-- (a rerun for a lighting setting: what the model added earlier gets the no-tint check again)
for child in pairs(modelChildren) do
	if child.Parent then neutralEffect(child) end
end
watchModel()
if not Env.__RelegacyModelStarted then
	Env.__RelegacyModelStarted = true
	Env.__RelegacyStartWindow = os.clock() + 20
	Env.__RelegacyCreated = created
	task.spawn(startModel)
else
	print("[Relegacy] lighting updated. Relegacy itself was already started in this game: its own settings "
		.. "(outlines, studs, technology) count from the next game you join.")
end

Env.__RelegacyCleanup = function()
	for _, c in ipairs(guardConns) do pcall(function() c:Disconnect() end) end
	guardConns = {}
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	for prop, box in pairs(saved) do
		pcall(function() Lighting[prop] = box[1] end)
	end
	saved = {}
	for _, v in ipairs(addedEffects) do pcall(function() v:Destroy() end) end
	addedEffects = {}
	for _, pair in ipairs(removedEffects) do pcall(function() pair[1].Parent = pair[2] end) end
	removedEffects = {}
	Env.__RelegacyCleanup = nil
end

-- turning it off for good (Hammer's untick): the lighting back, and what the model made taken away
Env.__RelegacyStop = function()
	if type(Env.__RelegacyCleanup) == "function" then pcall(Env.__RelegacyCleanup) end
	local made = Env.__RelegacyCreated
	if made then
		for obj in pairs(made) do pcall(function() obj:Destroy() end) end
	end
	for obj in pairs(Env.__RelegacyChildren or {}) do pcall(function() obj:Destroy() end) end
end
