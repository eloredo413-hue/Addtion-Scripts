-- (Addtion-Scripts) OLD NEON: the glow neon parts had before 2017. Each neon part gave off a soft halo of its own
-- colour around it, brightest next to the part (the user's reference picture: neon tiles on a baseplate, each with a
-- glow round its edges). Here each neon part gets two thin see-through neon layers around it, the same shape, a little
-- bigger each time: a glow that fades out from the part. Only small and middle-sized parts (lights, tiles, signs, bars):
-- a big neon wall or building would have turned the whole view hazy. Nothing of the part is changed, and it all goes when
-- this stops.
-- (The first version drew the halo with Roblox's smoke puff particles: big neon parts filled the map with smoke.)
-- Loaded by Hammer stuff 2 while the iw legacy lighting is on (alone, or with a lighting era); getgenv().BPOldNeonStop()
-- takes it off.

local env = (getgenv and getgenv()) or _G
if type(env.BPOldNeonStop) == "function" then pcall(env.BPOldNeonStop) end

local NEON = Enum.Material.Neon
local GLOW_NAME = "BPOldNeonGlow"
local MAX_PARTS = 200     -- neon parts given a glow at most (a phone stays smooth)
local MAX_SIZE = 24       -- studs: a part longer than this on any side gets none (walls, floors, buildings)
local LAYERS = {
	-- grows by (studs on each side), how see-through, how much whiter than the part
	{ grow = 0.15, transparency = 0.78, white = 0.2 },
	{ grow = 0.4, transparency = 0.9, white = 0 },
}
local WHITE = Color3.new(1, 1, 1)

local alive = true
local glows = {} -- part -> { shells, connections }
local count = 0
local conns = {}

local function wanted(part)
	if not (part:IsA("Part") and part.Material == NEON and part.Parent ~= nil) then return false end
	if part.Transparency >= 0.9 or part.Name == GLOW_NAME then return false end
	if part:FindFirstChildWhichIsA("DataModelMesh") then return false end -- (a mesh: its shape isn't the box)
	local s = part.Size
	return math.max(s.X, s.Y, s.Z) <= MAX_SIZE
end

local function styleShell(part, shell, layer)
	local g = layer.grow * 2
	shell.Shape = part.Shape
	shell.Size = part.Size + Vector3.new(g, g, g)
	shell.Color = part.Color:Lerp(WHITE, layer.white)
	shell.Transparency = 1 - (1 - layer.transparency) * (1 - math.clamp(part.Transparency, 0, 1))
end

local function removeGlow(part)
	local g = glows[part]
	if not g then return end
	glows[part] = nil
	count = count - 1
	for _, c in ipairs(g.conns) do pcall(function() c:Disconnect() end) end
	for _, shell in ipairs(g.shells) do pcall(function() shell:Destroy() end) end
end

local function addGlow(part)
	if not alive or glows[part] or count >= MAX_PARTS or not wanted(part) then return end
	local g = { shells = {}, conns = {} }
	for _, layer in ipairs(LAYERS) do
		local shell = Instance.new("Part")
		shell.Name = GLOW_NAME
		shell.Material = NEON
		shell.CanCollide = false
		shell.CanTouch = false
		shell.CanQuery = false
		shell.CastShadow = false
		shell.Massless = true
		shell.Anchored = false
		shell.TopSurface = Enum.SurfaceType.Smooth
		shell.BottomSurface = Enum.SurfaceType.Smooth
		shell:SetAttribute("BPNoShadow", true)
		styleShell(part, shell, layer)
		shell.CFrame = part.CFrame
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = part
		weld.Part1 = shell
		weld.Parent = shell
		shell.Parent = part
		table.insert(g.shells, shell)
	end
	glows[part] = g
	count = count + 1
	local function changed()
		if not alive then return end
		if not wanted(part) then
			removeGlow(part)
			return
		end
		for i, shell in ipairs(g.shells) do
			styleShell(part, shell, LAYERS[i])
		end
	end
	for _, prop in ipairs({ "Color", "Size", "Transparency", "Material", "Shape" }) do
		table.insert(g.conns, part:GetPropertyChangedSignal(prop):Connect(changed))
	end
	table.insert(g.conns, part.AncestryChanged:Connect(function()
		if not part:IsDescendantOf(workspace) then removeGlow(part) end
	end))
end

-- a part that turns neon later (games switch lights on) gets its glow then
local watched = setmetatable({}, { __mode = "k" })
local function watch(part)
	if watched[part] or not part:IsA("Part") or part.Name == GLOW_NAME then return end
	watched[part] = true
	if part.Material == NEON then addGlow(part) end
	table.insert(conns, part:GetPropertyChangedSignal("Material"):Connect(function()
		if part.Material == NEON then addGlow(part) end
	end))
end

-- (the first version's smoke particles, if that copy is still in this server: taken away)
task.spawn(function()
	for i, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("ParticleEmitter") and d.Name == GLOW_NAME then pcall(function() d:Destroy() end) end
		if i % 2000 == 0 then task.wait() end
	end
end)

table.insert(conns, workspace.DescendantAdded:Connect(function(d)
	if alive and d:IsA("Part") and d.Name ~= GLOW_NAME then task.defer(watch, d) end
end))

task.spawn(function()
	local list = workspace:GetDescendants()
	for i, d in ipairs(list) do
		if not alive then return end
		if d:IsA("Part") then watch(d) end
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
