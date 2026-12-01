-- Classic 2005-2010 Daytime Moon (Client-Side Executor Script)
-- Places the retro Roblox moon in the daytime sky without forcing night lighting.
--
-- (Addtion-Scripts) the "even older moon" option of Hammer stuff 2 (the user's script): the moon of 2005 - 2010, older
-- than the "old moon" (they switch each other off). Running it again, or unticking the option
-- (getgenv().ClassicDayMoonCleanup), takes it away.

local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Env = (getgenv and getgenv()) or _G

-- Clean up any previous run of this script
if type(Env.ClassicDayMoonCleanup) == "function" then
	pcall(Env.ClassicDayMoonCleanup)
end
if type(_G.ClassicDayMoonCleanup) == "function" then
	pcall(_G.ClassicDayMoonCleanup)
end

local CONFIG = {
	-- "Billboard" = keeps the sun + daytime sky intact and adds a camera-locked moon in the day sky
	-- "SkySwap"   = replaces the active Sky's SunTextureId with the classic moon texture
	Mode = "Billboard",

	-- Classic Roblox moon texture (2006-2010 style)
	-- Alternative classic upload: "rbxassetid://3378096084"
	MoonTexture = "rbxasset://sky/moon.jpg",

	-- Angular size in degrees (Roblox default MoonAngularSize is 11)
	AngularSize = 11,

	-- Crops out the black padding around moon.jpg so there's no thick black ring.
	-- ~1.14 keeps a subtle natural limb; 1.18+ crops the dark edge completely.
	MoonCropScale = 1.15,

	-- Sky position when Mode = "Billboard"
	AzimuthDeg = 215,   -- Compass direction around the sky (0-360)
	ElevationDeg = 34,  -- Height above the horizon (0-90)
	RotationDeg = 0,    -- Optional texture rotation in degrees

	-- Visual blending in the day sky
	ImageTransparency = 0.05,
	TintColor = Color3.fromRGB(245, 245, 250),

	-- Subtle soft outer edge so the moon blends into the sky instead of looking harsh
	EdgeStrokeThickness = 1,
	EdgeStrokeTransparency = 0.78,
	EdgeStrokeColor = Color3.fromRGB(55, 58, 66),

	-- If true, hides the daytime moon when ClockTime is at night (18.25 - 5.75)
	-- so it doesn't duplicate the native night moon
	HideAtNight = true,
}

local connections = {}
local createdInstances = {}
local originalSkyState = nil

local function track(inst)
	table.insert(createdInstances, inst)
	return inst
end

local function isDaytime(clockTime)
	return clockTime >= 5.75 and clockTime <= 18.25
end

local function setupBillboardMode()
	local anchor = track(Instance.new("Part"))
	anchor.Name = "ClassicDayMoonAnchor"
	anchor.Anchored = true
	anchor.CanCollide = false
	anchor.CanQuery = false
	anchor.CanTouch = false
	anchor.CastShadow = false
	anchor.Transparency = 1
	anchor.Size = Vector3.new(1, 1, 1)
	anchor.Parent = Workspace

	local billboard = track(Instance.new("BillboardGui"))
	billboard.Name = "ClassicDayMoonGui"
	billboard.Adornee = anchor
	billboard.AlwaysOnTop = false
	billboard.LightInfluence = 0
	billboard.MaxDistance = math.huge
	-- Sibling ZIndexBehavior is required for CanvasGroup + UICorner circular clipping
	billboard.ZIndexBehavior = Enum.ZIndexBehavior.Sibling

	-- Convert angular size to world studs at a fixed sky distance
	local SKY_DISTANCE = 4000
	local diameterStuds = 2 * SKY_DISTANCE * math.tan(math.rad(CONFIG.AngularSize * 0.5))
	billboard.Size = UDim2.new(diameterStuds, 0, diameterStuds, 0)
	billboard.Parent = anchor

	-- CanvasGroup + UICorner clips descendants to a true circle (unlike Frame.ClipsDescendants)
	local moonMask = track(Instance.new("CanvasGroup"))
	moonMask.Name = "MoonMask"
	moonMask.BackgroundTransparency = 1
	moonMask.GroupTransparency = 0
	moonMask.AnchorPoint = Vector2.new(0.5, 0.5)
	moonMask.Position = UDim2.fromScale(0.5, 0.5)
	moonMask.Size = UDim2.fromScale(1, 1)
	moonMask.Parent = billboard

	local maskCorner = track(Instance.new("UICorner"))
	maskCorner.CornerRadius = UDim.new(1, 0)
	maskCorner.Parent = moonMask

	if CONFIG.EdgeStrokeThickness > 0 and CONFIG.EdgeStrokeTransparency < 1 then
		local edgeStroke = track(Instance.new("UIStroke"))
		edgeStroke.Thickness = CONFIG.EdgeStrokeThickness
		edgeStroke.Transparency = CONFIG.EdgeStrokeTransparency
		edgeStroke.Color = CONFIG.EdgeStrokeColor
		edgeStroke.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
		edgeStroke.Parent = moonMask
	end

	local moonImage = track(Instance.new("ImageLabel"))
	moonImage.Name = "Moon"
	moonImage.BackgroundTransparency = 1
	moonImage.AnchorPoint = Vector2.new(0.5, 0.5)
	moonImage.Position = UDim2.fromScale(0.5, 0.5)
	moonImage.Size = UDim2.fromScale(CONFIG.MoonCropScale, CONFIG.MoonCropScale)
	moonImage.Rotation = CONFIG.RotationDeg
	moonImage.Image = CONFIG.MoonTexture
	moonImage.ImageColor3 = CONFIG.TintColor
	moonImage.ImageTransparency = CONFIG.ImageTransparency
	moonImage.ResampleMode = Enum.ResamplerMode.Default
	moonImage.Parent = moonMask

	local az = math.rad(CONFIG.AzimuthDeg)
	local el = math.rad(CONFIG.ElevationDeg)
	local skyDir = Vector3.new(
		math.cos(el) * math.sin(az),
		math.sin(el),
		math.cos(el) * math.cos(az)
	).Unit

	local renderConn = RunService.RenderStepped:Connect(function()
		local cam = Workspace.CurrentCamera
		if not cam then
			return
		end

		anchor.CFrame = CFrame.new(cam.CFrame.Position + skyDir * SKY_DISTANCE)

		if CONFIG.HideAtNight then
			billboard.Enabled = isDaytime(Lighting.ClockTime)
		else
			billboard.Enabled = true
		end
	end)
	table.insert(connections, renderConn)
end

local function setupSkySwapMode()
	local sky = Lighting:FindFirstChildOfClass("Sky")
	if not sky then
		sky = track(Instance.new("Sky"))
		sky.Parent = Lighting
	else
		originalSkyState = {
			Sky = sky,
			SunTextureId = sky.SunTextureId,
			SunAngularSize = sky.SunAngularSize,
		}
	end

	sky.SunTextureId = CONFIG.MoonTexture
	sky.SunAngularSize = CONFIG.AngularSize
end

local function cleanup()
	for _, conn in ipairs(connections) do
		pcall(function()
			conn:Disconnect()
		end)
	end
	table.clear(connections)

	if originalSkyState and originalSkyState.Sky and originalSkyState.Sky.Parent then
		pcall(function()
			originalSkyState.Sky.SunTextureId = originalSkyState.SunTextureId
			originalSkyState.Sky.SunAngularSize = originalSkyState.SunAngularSize
		end)
	end
	originalSkyState = nil

	for _, inst in ipairs(createdInstances) do
		pcall(function()
			inst:Destroy()
		end)
	end
	table.clear(createdInstances)
	if Env.ClassicDayMoonCleanup == cleanup then Env.ClassicDayMoonCleanup = nil end
	if _G.ClassicDayMoonCleanup == cleanup then _G.ClassicDayMoonCleanup = nil end
end
Env.ClassicDayMoonCleanup = cleanup
_G.ClassicDayMoonCleanup = cleanup

if CONFIG.Mode == "SkySwap" then
	setupSkySwapMode()
else
	setupBillboardMode()
end
print("[Even Older Moon] the 2005 - 2010 moon is in the sky")
