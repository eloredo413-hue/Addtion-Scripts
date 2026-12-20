-- [[ RELEGACY (Addtion-Scripts loader) ]]
-- Loads "Relegacy" by LuaW1z (SpookW1z) straight from the Roblox Creator Store (asset 120164067652957) on your
-- own client and runs its scripts from the executor, with the Lighting set the way the model's own video sets it
-- up: Ambient and OutdoorAmbient 70, Brightness 3, no colour shift, no environment light, global shadows on,
-- the Retro tonemapper. Nothing of the model is copied into this repo: it is fetched from Roblox each time.
--
-- getgenv().__RelegacyCleanup() puts the Lighting (its properties and effects) back as it was before. What the
-- model's own scripts change in the world (outlines, studs) stays until you rejoin: it has no off switch of its own.

local Env = (getgenv and getgenv()) or _G
if type(Env.__RelegacyCleanup) == "function" then pcall(Env.__RelegacyCleanup) end

local ASSET_ID = 120164067652957
local Lighting = game:GetService("Lighting")

local alive = true
local saved = {}
local addedEffects = {}
local removedEffects = {}

local function setProp(obj, prop, value)
	local ok, old = pcall(function() return obj[prop] end)
	if not ok then return end
	if saved[prop] == nil then saved[prop] = { old } end
	pcall(function() obj[prop] = value end)
end

-- the Lighting from the model's video
local function applyLighting()
	setProp(Lighting, "Ambient", Color3.fromRGB(70, 70, 70))
	setProp(Lighting, "OutdoorAmbient", Color3.fromRGB(70, 70, 70))
	setProp(Lighting, "Brightness", 3)
	setProp(Lighting, "ColorShift_Bottom", Color3.new(0, 0, 0))
	setProp(Lighting, "ColorShift_Top", Color3.new(0, 0, 0))
	setProp(Lighting, "EnvironmentDiffuseScale", 0)
	setProp(Lighting, "EnvironmentSpecularScale", 0)
	setProp(Lighting, "GlobalShadows", true)
	setProp(Lighting, "ExposureCompensation", 0)
	-- the game's haze and sun rays off (the model's look has none)
	for _, v in ipairs(Lighting:GetChildren()) do
		if v:IsA("Atmosphere") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") then
			table.insert(removedEffects, { v, v.Parent })
			v.Parent = nil
		end
	end
	-- the Retro tonemapper (a ColorGradingEffect, on Roblox clients that have it)
	pcall(function()
		local grading = Instance.new("ColorGradingEffect")
		grading.Name = "RelegacyColorGrading"
		pcall(function() grading.TonemapperPreset = Enum.TonemapperPreset.Retro end)
		grading.Parent = Lighting
		table.insert(addedEffects, grading)
	end)
end

-- a ModuleScript of the model, run from its source (require can't run a module that came from GetObjects)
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
local function runChunk(s)
	local src = sourceOf(s)
	if not src then return false, "no source" end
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
			-- not one of ours after all: the real require
			local okReal, real = pcall(require, target)
			if okReal then res = real else error(res) end
		end
		moduleCache[target] = { res }
		return res
	end
	return require(target)
end
function makeEnv(s)
	local base = (getfenv and getfenv(0)) or _G
	return setmetatable({ script = s, require = modelRequire }, { __index = base, __newindex = base })
end

local function start()
	local ok, objects = pcall(function() return game:GetObjects("rbxassetid://" .. ASSET_ID) end)
	if not ok or type(objects) ~= "table" or #objects == 0 then
		warn("[Relegacy] couldn't load the model from the Creator Store: " .. tostring(objects))
		return
	end
	-- kept outside the game, so none of its scripts start by themselves as well
	local holder = Instance.new("Folder")
	holder.Name = "Relegacy"
	for _, obj in ipairs(objects) do obj.Parent = holder end
	-- its main script: the LocalScript named Relegacy (v1.45 ...), else every LocalScript in it
	local mains = {}
	for _, d in ipairs(holder:GetDescendants()) do
		if d:IsA("LocalScript") or (d:IsA("Script") and d.RunContext == Enum.RunContext.Client) then
			pcall(function() d.Enabled = false end)
			if string.find(string.lower(d.Name), "relegacy", 1, true) then table.insert(mains, 1, d)
			else table.insert(mains, d) end
		end
	end
	local named = mains[1] and string.find(string.lower(mains[1].Name), "relegacy", 1, true)
	if named then mains = { mains[1] } end
	if #mains == 0 then
		warn("[Relegacy] the model has no client script to run")
		return
	end
	for _, s in ipairs(mains) do
		task.spawn(function()
			if not alive then return end
			local okRun, err = runChunk(s)
			if not okRun then warn("[Relegacy] " .. s.Name .. ": " .. tostring(err)) end
		end)
	end
	print("[Relegacy] loaded: " .. mains[1].Name)
end

applyLighting()
task.spawn(start)

Env.__RelegacyCleanup = function()
	alive = false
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
