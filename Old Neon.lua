-- (Addtion-Scripts) OLD NEON: the glow neon parts had before 2017. Each neon part gave off a soft, blurry halo of its own
-- colour, brightest in the middle (the user's reference picture: neon tiles on a baseplate, each with a glowing blur
-- around it). Modern neon only glows with the screen's bloom, which also makes sunlit skin glow under the iw lighting,
-- so each neon part gets the halo itself here: a cloud of soft, unlit particles of its colour in and around it. Nothing
-- of the part is changed, and it all goes when this stops.
-- Loaded by Hammer stuff 2 while the iw legacy lighting is on (alone, or with a lighting era); getgenv().BPOldNeonStop()
-- takes it off.

local env = (getgenv and getgenv()) or _G
if type(env.BPOldNeonStop) == "function" then pcall(env.BPOldNeonStop) end

local NEON = Enum.Material.Neon
local GLOW_NAME = "BPOldNeonGlow"
local MAX_PARTS = 250                 -- neon parts given a halo at most (a phone stays smooth)
local TEXTURE = "rbxasset://textures/particles/smoke_main.dds" -- Roblox's own soft puff, built into the client
local WHITE = Color3.new(1, 1, 1)

local alive = true
local glows = {}  -- part -> { emitter, connections }
local count = 0
local conns = {}

local function sizeOf(part)
	local s = part.Size
	local small = math.min(s.X, s.Y, s.Z)
	local big = math.max(s.X, s.Y, s.Z)
	-- (a halo a bit wider than the part's thin side, so a flat tile glows round its edges and a long bar along it)
	local glow = math.clamp(math.max(small * 2.2, big * 0.55) + 1.6, 2, 36)
	return glow, big
end

local function style(part, e)
	local glow, big = sizeOf(part)
	local c = part.Color
	-- brightest in the middle: the centre of the halo goes toward white, its edge is the part's colour
	local centre = c:Lerp(WHITE, 0.35)
	e.Color = ColorSequence.new(centre, c)
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, glow * 0.85),
		NumberSequenceKeypoint.new(1, glow),
	})
	local seeThrough = math.clamp(part.Transparency, 0, 1)
	local base = 0.72 + 0.28 * seeThrough
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.25, base),
		NumberSequenceKeypoint.new(0.75, base),
		NumberSequenceKeypoint.new(1, 1),
	})
	-- (enough puffs to fill the part's length without it flickering)
	e.Rate = math.clamp(big / glow * 14, 8, 36)
end

local function removeGlow(part)
	local g = glows[part]
	if not g then return end
	glows[part] = nil
	count = count - 1
	for _, c in ipairs(g.conns) do pcall(function() c:Disconnect() end) end
	pcall(function() g.emitter:Destroy() end)
end

local function wanted(part)
	return part:IsA("BasePart") and part.Material == NEON and part.Transparency < 0.95 and part.Parent ~= nil
end

local function addGlow(part)
	if not alive or glows[part] or count >= MAX_PARTS or not wanted(part) then return end
	local e = Instance.new("ParticleEmitter")
	e.Name = GLOW_NAME
	e.Texture = TEXTURE
	e.LightEmission = 1
	e.LightInfluence = 0
	e.Lifetime = NumberRange.new(0.5, 0.7)
	e.Speed = NumberRange.new(0)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(0)
	e.LockedToPart = true
	e.Shape = Enum.ParticleEmitterShape.Box
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Volume
	e.ZOffset = 0.2
	pcall(function() e.Brightness = 1.4 end)
	pcall(function() e.WindAffectsDrag = false end)
	style(part, e)
	e.Parent = part
	count = count + 1
	local g = { emitter = e, conns = {} }
	glows[part] = g
	local function changed()
		if not alive then return end
		if not wanted(part) then
			removeGlow(part)
		elseif e.Parent then
			style(part, e)
		end
	end
	for _, prop in ipairs({ "Color", "Size", "Transparency", "Material" }) do
		table.insert(g.conns, part:GetPropertyChangedSignal(prop):Connect(changed))
	end
	table.insert(g.conns, part.AncestryChanged:Connect(function()
		if not part:IsDescendantOf(workspace) then removeGlow(part) end
	end))
end

-- a part that turns neon later (games switch lights on) gets its halo then
local watched = setmetatable({}, { __mode = "k" })
local function watch(part)
	if watched[part] or not part:IsA("BasePart") then return end
	watched[part] = true
	if part.Material == NEON then addGlow(part) end
	table.insert(conns, part:GetPropertyChangedSignal("Material"):Connect(function()
		if part.Material == NEON then addGlow(part) end
	end))
end

table.insert(conns, workspace.DescendantAdded:Connect(function(d)
	if alive and d:IsA("BasePart") then task.defer(watch, d) end
end))

task.spawn(function()
	local list = workspace:GetDescendants()
	for i, d in ipairs(list) do
		if not alive then return end
		if d:IsA("BasePart") then watch(d) end
		if i % 600 == 0 then task.wait() end
	end
	print("[Old Neon] neon parts glow as before 2017 (" .. count .. ")")
end)

env.BPOldNeonStop = function()
	alive = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
	local parts = {}
	for part in pairs(glows) do table.insert(parts, part) end
	for _, part in ipairs(parts) do removeGlow(part) end
	env.BPOldNeonStop = nil
end
