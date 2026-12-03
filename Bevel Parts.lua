-- Old Roblox Bevel Parts Converter (Client-Side Executor)
-- Inspired by MaximumADHD's Super Nostalgia Zone Bevels:
-- https://github.com/MaximumADHD/Super-Nostalgia-Zone/tree/main/Bevels
--
-- Features:
-- - Primary mode: Constant-width 3D 9-slice beveled MeshParts via EditableMesh with split
--   (unshared) vertices so every flat face has crisp flat-shaded SNZ-style normals.
-- - Fallback mode: torso.mesh SpecialMesh + 3 flat-shaded face-cap Parts so opaque parts
--   have crisp flat faces without weird diagonal smooth-shading gradients.
-- - Invisible welded overlay Part so Texture and Decal instances render on all 6 faces.
-- - Live sync for Transparency (fading/tweening parts), Color, Material, Reflectance, and Size.
-- - Protects all player avatars, NPC Humanoids, and Accessories from being beveled.
--
-- (Addtion-Scripts) the "bevel parts" option of Hammer stuff 2 (the user's script). Running it again, or unticking the
-- option (getgenv().__BevelPartsCleanup), puts every part back as it was: the bevels, face caps and overlays go, the
-- textures and decals go back on the part, its own transparency comes back, and nothing keeps watching. This repo's own
-- parts (the 2005 studs, the moons, other scripts' overlays) are never beveled.

local Env = (getgenv and getgenv()) or _G
if type(Env.__BevelPartsCleanup) == "function" then
	pcall(Env.__BevelPartsCleanup)
end

local AssetService = game:GetService("AssetService")
local Players = game:GetService("Players")
local Workspace = game:GetService("Workspace")

local CONFIG = {
	BevelWidth = 0.05,          -- Constant bevel chamfer width in studs (SNZ / 2007-2013 style)
	FallbackMeshId = "rbxasset://avatar/meshes/torso.mesh",
	FallbackFlatInset = 0.90,   -- Flat face cap coverage (0.90 = 90%, leaving 5% bevels exposed)
	SkipCharacters = true,      -- Skip all player avatars, NPC Humanoid models, and Accessories
	WatchNewParts = true,       -- Automatically convert newly added Parts in Workspace
	OverlayOffset = 0.002,      -- Tiny size offset (studs) to prevent Z-fighting on textured/flat faces
	-- (Addtion-Scripts) the texture overlay a little further out than the face caps (0.002), so textures (the stud
	-- textures too) never flicker against them
	TextureOverlayOffset = 0.012,
	BatchYieldCount = 150,      -- Yield 1 frame every N parts to avoid lag spikes on large maps
}

local alive = true
local globalConns = {}
local partConns = setmetatable({}, { __mode = "k" }) -- part -> its connections
local converted = setmetatable({}, { __mode = "k" }) -- part -> true

local function trackPart(part, conn)
	partConns[part] = partConns[part] or {}
	table.insert(partConns[part], conn)
	return conn
end

local meshCache = {}
local editableMeshSupported = nil

-- (Addtion-Scripts) parts other scripts of this repo made: never beveled
local OWN_ATTRS = { "IsBevelOverlay", "Is2005Bump", "Is2005Effect", "Is2005HandleArrow", "BPOldMoon" }
local OWN_NAMES = { ClassicDayMoonAnchor = true, BPOldMoon = true, BPTapMarker = true, Bump2005 = true, Bump2005Far = true }
local function isOwnPart(part)
	if OWN_NAMES[part.Name] then return true end
	for _, a in ipairs(OWN_ATTRS) do
		if part:GetAttribute(a) then return true end
	end
	local p = part.Parent
	if p and (p.Name == "Bumps2005" or p.Name == "Studs2005" or p:GetAttribute("IsBevelOverlay")) then return true end
	return false
end

local function isCharacterPart(part)
	if not CONFIG.SkipCharacters then
		return false
	end

	if part:FindFirstAncestorOfClass("Accessory") then
		return true
	end

	for _, player in ipairs(Players:GetPlayers()) do
		local char = player.Character
		if char and part:IsDescendantOf(char) then
			return true
		end
	end

	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") or Players:GetPlayerFromCharacter(model) then
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end

	return false
end

local function isTextureOrDecal(inst)
	return inst:IsA("Texture") or inst:IsA("Decal")
end

local function getOrCreateOverlay(part)
	local existing = part:FindFirstChild("__BevelTextureOverlay")
	if existing and existing:IsA("Part") then
		return existing
	end

	local overlay = Instance.new("Part")
	overlay.Name = "__BevelTextureOverlay"
	overlay:SetAttribute("IsBevelOverlay", true)
	overlay.Size = part.Size + Vector3.new(CONFIG.TextureOverlayOffset, CONFIG.TextureOverlayOffset, CONFIG.TextureOverlayOffset)
	overlay.CFrame = part.CFrame
	overlay.Transparency = 1
	overlay.CanCollide = false
	overlay.CanTouch = false
	overlay.CanQuery = false
	overlay.CastShadow = false
	overlay.Massless = true
	overlay.Anchored = false
	overlay.TopSurface = Enum.SurfaceType.Smooth
	overlay.BottomSurface = Enum.SurfaceType.Smooth

	local weld = Instance.new("WeldConstraint")
	weld.Part0 = part
	weld.Part1 = overlay
	weld.Parent = overlay

	overlay.Parent = part
	return overlay
end

-- (Addtion-Scripts) stud textures: only the ones the stud textures option puts on a part (RetroTexture_<face>) are
-- carried onto the bevelled part (moved to the overlay, so they show on the bevel mesh). The bevel adds no stud
-- pictures of its own: with no stud texture chosen, a bevelled part has none (the user: it turned every stud
-- texture on when none was picked). Its old ones ("BevelStuds_<face>") are removed where they are left.
local function dropOwnStudsFor(overlay, retro)
	local face = string.match(retro.Name, "^RetroTexture_(.+)$")
	local own = face and overlay:FindFirstChild("BevelStuds_" .. face)
	if own then own:Destroy() end
end

local function moveTexturesToOverlay(part)
	local toMove = {}
	for _, child in ipairs(part:GetChildren()) do
		if isTextureOrDecal(child) then
			table.insert(toMove, child)
		end
	end

	local overlay = part:FindFirstChild("__BevelTextureOverlay")
	if overlay then
		for _, own in ipairs(overlay:GetChildren()) do
			if string.find(own.Name, "^BevelStuds_") then own:Destroy() end
		end
	end
	if #toMove > 0 then
		overlay = getOrCreateOverlay(part)
		for _, item in ipairs(toMove) do
			pcall(function()
				item.Parent = overlay
			end)
		end
		for _, item in ipairs(toMove) do
			if string.find(item.Name, "^RetroTexture_") then dropOwnStudsFor(overlay, item) end
		end
	end
end

-- Builds a flat-shaded 3D 9-slice chamfered cube MeshPart (split vertices per face/bevel/corner
-- so normals never blend across edges and create diagonal gradients).
local function create9SliceBevelMeshPart(size)
	local key = string.format("%.3f_%.3f_%.3f", size.X, size.Y, size.Z)
	if meshCache[key] then
		return meshCache[key]:Clone()
	end

	local ok, result = pcall(function()
		local em = AssetService:CreateEditableMesh()

		local bx = math.min(CONFIG.BevelWidth, size.X * 0.25)
		local by = math.min(CONFIG.BevelWidth, size.Y * 0.25)
		local bz = math.min(CONFIG.BevelWidth, size.Z * 0.25)

		local hx, hy, hz = size.X * 0.5, size.Y * 0.5, size.Z * 0.5
		local cx, cy, cz = hx - bx, hy - by, hz - bz

		local function addTri(p1, p2, p3)
			-- Create unshared vertices per triangle/face so Roblox computes crisp flat normals
			local v1 = em:AddVertex(p1)
			local v2 = em:AddVertex(p2)
			local v3 = em:AddVertex(p3)
			local center = (p1 + p2 + p3) / 3
			if (p2 - p1):Cross(p3 - p1):Dot(center) < 0 then
				em:AddTriangle(v1, v3, v2)
			else
				em:AddTriangle(v1, v2, v3)
			end
		end

		local function addQuad(p1, p2, p3, p4)
			local v1 = em:AddVertex(p1)
			local v2 = em:AddVertex(p2)
			local v3 = em:AddVertex(p3)
			local v4 = em:AddVertex(p4)
			local center = (p1 + p2 + p3 + p4) / 4
			if (p2 - p1):Cross(p3 - p1):Dot(center) < 0 then
				em:AddTriangle(v1, v3, v2)
				em:AddTriangle(v1, v4, v3)
			else
				em:AddTriangle(v1, v2, v3)
				em:AddTriangle(v1, v3, v4)
			end
		end

		local xp_pp = Vector3.new( hx,  cy,  cz) local xp_pm = Vector3.new( hx,  cy, -cz) local xp_mm = Vector3.new( hx, -cy, -cz) local xp_mp = Vector3.new( hx, -cy,  cz)
		local xm_pp = Vector3.new(-hx,  cy,  cz) local xm_pm = Vector3.new(-hx,  cy, -cz) local xm_mm = Vector3.new(-hx, -cy, -cz) local xm_mp = Vector3.new(-hx, -cy,  cz)
		local yp_pp = Vector3.new( cx,  hy,  cz) local yp_pm = Vector3.new( cx,  hy, -cz) local yp_mm = Vector3.new(-cx,  hy, -cz) local yp_mp = Vector3.new(-cx,  hy,  cz)
		local ym_pp = Vector3.new( cx, -hy,  cz) local ym_pm = Vector3.new( cx, -hy, -cz) local ym_mm = Vector3.new(-cx, -hy, -cz) local ym_mp = Vector3.new(-cx, -hy,  cz)
		local zp_pp = Vector3.new( cx,  cy,  hz) local zp_pm = Vector3.new( cx, -cy,  hz) local zp_mm = Vector3.new(-cx, -cy,  hz) local zp_mp = Vector3.new(-cx,  cy,  hz)
		local zm_pp = Vector3.new( cx,  cy, -hz) local zm_pm = Vector3.new( cx, -cy, -hz) local zm_mm = Vector3.new(-cx, -cy, -hz) local zm_mp = Vector3.new(-cx,  cy, -hz)

		-- 6 flat faces (each with its own unshared vertices)
		addQuad(xp_pm, xp_pp, xp_mp, xp_mm)
		addQuad(xm_pp, xm_pm, xm_mm, xm_mp)
		addQuad(yp_pm, yp_mm, yp_mp, yp_pp)
		addQuad(ym_pm, ym_pp, ym_mp, ym_mm)
		addQuad(zp_mp, zp_pp, zp_pm, zp_mm)
		addQuad(zm_pp, zm_mp, zm_mm, zm_pm)

		-- 12 edge bevels (each with its own unshared vertices)
		addQuad(xp_pm, xp_pp, yp_pp, yp_pm)
		addQuad(xp_mp, xp_mm, ym_pm, ym_mp)
		addQuad(xp_pp, xp_mp, zp_pm, zp_pp)
		addQuad(xp_mm, xp_pm, zm_pp, zm_pm)

		addQuad(xm_pp, xm_pm, yp_mm, yp_mp)
		addQuad(xm_mm, xm_mp, ym_mp, ym_mm)
		addQuad(xm_mp, xm_pp, zp_mp, zp_mm)
		addQuad(xm_pm, xm_mm, zm_mm, zm_mp)

		addQuad(yp_mp, yp_pp, zp_pp, zp_mp)
		addQuad(yp_pm, yp_mm, zm_mp, zm_pp)
		addQuad(ym_pp, ym_mp, zp_mm, zp_pm)
		addQuad(ym_mm, ym_pm, zm_pm, zm_mm)

		-- 8 corner bevels
		addTri(xp_pp, yp_pp, zp_pp)
		addTri(xp_pm, yp_pm, zm_pp)
		addTri(xp_mp, ym_pp, zp_pm)
		addTri(xp_mm, ym_pm, zm_pm)
		addTri(xm_pp, yp_mp, zp_mp)
		addTri(xm_pm, yp_mm, zm_mp)
		addTri(xm_mp, ym_mp, zp_mm)
		addTri(xm_mm, ym_mm, zm_mm)

		local meshPart = AssetService:CreateMeshPartAsync(Content.fromObject(em))
		meshPart.Size = size
		return meshPart
	end)

	if ok and result then
		meshCache[key] = result
		return result:Clone()
	end
	return nil
end

local function checkEditableMeshSupport()
	if editableMeshSupported ~= nil then
		return editableMeshSupported
	end
	local testMesh = create9SliceBevelMeshPart(Vector3.new(2, 2, 2))
	if testMesh then
		testMesh:Destroy()
		editableMeshSupported = true
	else
		editableMeshSupported = false
	end
	return editableMeshSupported
end

local function bindEditableMeshProperties(part)
	local function getMesh()
		local v = part:FindFirstChild("__BevelVisual")
		return (v and v:IsA("MeshPart")) and v or nil
	end

	-- (Addtion-Scripts) the part is hidden on this screen only (LocalTransparencyModifier), its own Transparency left as
	-- it is: the stud textures script skips a part whose Transparency is 1, so a bevelled part had no stud textures
	local function hideOriginalPart()
		if part.LocalTransparencyModifier ~= 1 then part.LocalTransparencyModifier = 1 end
	end

	hideOriginalPart()

	trackPart(part, part:GetPropertyChangedSignal("Transparency"):Connect(function()
		local mesh = getMesh()
		if not mesh then return end
		part:SetAttribute("OriginalTransparency", part.Transparency)
		mesh.Transparency = part.Transparency
	end))

	trackPart(part, part:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(function()
		if getMesh() then hideOriginalPart() end
	end))

	trackPart(part, part:GetPropertyChangedSignal("Color"):Connect(function()
		local mesh = getMesh()
		if mesh then mesh.Color = part.Color end
	end))

	trackPart(part, part:GetPropertyChangedSignal("Material"):Connect(function()
		local mesh = getMesh()
		if mesh then mesh.Material = part.Material end
	end))

	trackPart(part, part:GetPropertyChangedSignal("Reflectance"):Connect(function()
		local mesh = getMesh()
		if mesh then mesh.Reflectance = part.Reflectance end
	end))

	trackPart(part, part:GetPropertyChangedSignal("CastShadow"):Connect(function()
		local mesh = getMesh()
		if mesh then mesh.CastShadow = part.CastShadow end
	end))
end

-- Creates 3 flat-shaded face-cap Parts for torso.mesh fallback so flat faces have zero gradient shadows
local function getSlabSizes(s)
	local f = CONFIG.FallbackFlatInset
	local o = CONFIG.OverlayOffset
	return {
		Vector3.new(s.X + o, s.Y * f, s.Z * f),
		Vector3.new(s.X * f, s.Y + o, s.Z * f),
		Vector3.new(s.X * f, s.Y * f, s.Z + o),
	}
end

local function createFlatCaps(part)
	local sizes = getSlabSizes(part.Size)
	local caps = {}

	for i, capSize in ipairs(sizes) do
		local cap = Instance.new("Part")
		cap.Name = "__BevelFlatCap_" .. i
		cap:SetAttribute("IsBevelOverlay", true)
		cap.Size = capSize
		cap.CFrame = part.CFrame
		cap.Color = part.Color
		cap.Material = part.Material
		cap.Reflectance = part.Reflectance
		-- Hide caps if part is semi-transparent so overlapping slabs don't darken
		cap.Transparency = (part.Transparency <= 0.05) and part.Transparency or 1
		cap.LocalTransparencyModifier = part.LocalTransparencyModifier
		cap.CanCollide = false
		cap.CanTouch = false
		cap.CanQuery = false
		cap.CastShadow = false
		cap.Massless = true
		cap.Anchored = false
		cap.TopSurface = Enum.SurfaceType.Smooth
		cap.BottomSurface = Enum.SurfaceType.Smooth

		local weld = Instance.new("WeldConstraint")
		weld.Part0 = part
		weld.Part1 = cap
		weld.Parent = cap

		cap.Parent = part
		table.insert(caps, cap)
	end

	local function syncCaps()
		local t = (part.Transparency <= 0.05) and part.Transparency or 1
		for _, cap in ipairs(caps) do
			if cap.Parent == part then
				cap.Color = part.Color
				cap.Material = part.Material
				cap.Reflectance = part.Reflectance
				cap.Transparency = t
				cap.LocalTransparencyModifier = part.LocalTransparencyModifier
			end
		end
	end

	trackPart(part, part:GetPropertyChangedSignal("Color"):Connect(syncCaps))
	trackPart(part, part:GetPropertyChangedSignal("Material"):Connect(syncCaps))
	trackPart(part, part:GetPropertyChangedSignal("Reflectance"):Connect(syncCaps))
	trackPart(part, part:GetPropertyChangedSignal("Transparency"):Connect(syncCaps))
	trackPart(part, part:GetPropertyChangedSignal("LocalTransparencyModifier"):Connect(syncCaps))
end

local function applyMeshVisual(part, isResize)
	local oldVisual = part:FindFirstChild("__BevelVisual")
	if oldVisual then
		oldVisual:Destroy()
	end

	if checkEditableMeshSupport() then
		local bevelMesh = create9SliceBevelMeshPart(part.Size)
		if bevelMesh then
			local origTransparency = part:GetAttribute("OriginalTransparency")
			if origTransparency == nil then
				origTransparency = part.Transparency
				part:SetAttribute("OriginalTransparency", origTransparency)
			end

			bevelMesh.Name = "__BevelVisual"
			bevelMesh:SetAttribute("IsBevelOverlay", true)
			bevelMesh.Color = part.Color
			bevelMesh.Material = part.Material
			bevelMesh.Transparency = part.Transparency
			bevelMesh.Reflectance = part.Reflectance
			bevelMesh.CFrame = part.CFrame
			bevelMesh.CanCollide = false
			bevelMesh.CanTouch = false
			bevelMesh.CanQuery = false
			bevelMesh.CastShadow = part.CastShadow
			bevelMesh.Massless = true
			bevelMesh.Anchored = false

			local weld = Instance.new("WeldConstraint")
			weld.Part0 = part
			weld.Part1 = bevelMesh
			weld.Parent = bevelMesh

			bevelMesh.Parent = part

			if not isResize then
				bindEditableMeshProperties(part)
			end
			return
		end
	end

	-- Fallback: SpecialMesh (torso.mesh) + 3 flat-shaded face caps
	local mesh = Instance.new("SpecialMesh")
	mesh.Name = "__BevelVisual"
	mesh.MeshType = Enum.MeshType.FileMesh
	mesh.MeshId = CONFIG.FallbackMeshId
	mesh.Scale = Vector3.new(part.Size.X / 2, part.Size.Y / 2, part.Size.Z)
	mesh.Parent = part

	if not isResize then
		createFlatCaps(part)
	end
end

local function syncSizes(part)
	local s = part.Size
	local visual = part:FindFirstChild("__BevelVisual")
	if visual then
		if visual:IsA("SpecialMesh") then
			visual.Scale = Vector3.new(s.X / 2, s.Y / 2, s.Z)
			local slabSizes = getSlabSizes(s)
			for i = 1, 3 do
				local cap = part:FindFirstChild("__BevelFlatCap_" .. i)
				if cap and cap:IsA("Part") then
					cap.Size = slabSizes[i]
				end
			end
		elseif visual:IsA("MeshPart") then
			applyMeshVisual(part, true)
		end
	end

	local overlay = part:FindFirstChild("__BevelTextureOverlay")
	if overlay and overlay:IsA("Part") then
		overlay.Size = s + Vector3.new(CONFIG.TextureOverlayOffset, CONFIG.TextureOverlayOffset, CONFIG.TextureOverlayOffset)
	end
end

local function convertPart(inst)
	if not alive then
		return false
	end
	if not inst:IsA("Part") then
		return false
	end
	if inst.Shape ~= Enum.PartType.Block then
		return false
	end
	if inst:GetAttribute("OldBevelApplied") or inst:GetAttribute("IsBevelOverlay") then
		return false
	end
	if inst:FindFirstChildWhichIsA("DataModelMesh") then
		return false
	end
	if isOwnPart(inst) then
		return false
	end
	if isCharacterPart(inst) then
		return false
	end

	local ok = pcall(function()
		inst:SetAttribute("OldBevelApplied", true)
		converted[inst] = true

		moveTexturesToOverlay(inst)
		applyMeshVisual(inst, false)

		trackPart(inst, inst:GetPropertyChangedSignal("Size"):Connect(function()
			syncSizes(inst)
		end))

		trackPart(inst, inst.ChildAdded:Connect(function(child)
			if isTextureOrDecal(child) then
				task.defer(function()
					if child.Parent == inst then
						local overlay = getOrCreateOverlay(inst)
						pcall(function()
							child.Parent = overlay
						end)
						if string.find(child.Name, "^RetroTexture_") then dropOwnStudsFor(overlay, child) end
					end
				end)
			end
		end))
	end)

	return ok
end

-- (Addtion-Scripts) back as it was: every part converted gets its look, textures and transparency back
local function restorePart(part)
	local conns = partConns[part]
	if conns then
		for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
		partConns[part] = nil
	end
	if not part.Parent then return end
	pcall(function()
		local overlay = part:FindFirstChild("__BevelTextureOverlay")
		if overlay then
			for _, child in ipairs(overlay:GetChildren()) do
				if string.find(child.Name, "^BevelStuds_") then
					child:Destroy()
				elseif isTextureOrDecal(child) then
					child.Parent = part
				end
			end
			overlay:Destroy()
		end
		local visual = part:FindFirstChild("__BevelVisual")
		local hadMeshPart = visual and visual:IsA("MeshPart")
		if visual then visual:Destroy() end
		for i = 1, 3 do
			local cap = part:FindFirstChild("__BevelFlatCap_" .. i)
			if cap then cap:Destroy() end
		end
		if hadMeshPart then part.LocalTransparencyModifier = 0 end
		part:SetAttribute("OriginalTransparency", nil)
		part:SetAttribute("OldBevelApplied", nil)
	end)
end

-- (Addtion-Scripts) every bevelled part's look made right again: the 2008 loading screen hides the world by making every
-- part see-through and then puts them back, and a bevelled part could come back with its bevel mesh gone or still
-- see-through while the part itself stays hidden (LocalTransparencyModifier), so it was gone for good. Here the mesh
-- follows its part's Transparency again, and a part whose bevel mesh is missing gets it made again (or, if that
-- can't be done, the part itself shows). The loading screen calls this as it goes; it runs every few seconds as well.
local function resyncPart(part)
	if not part.Parent then return end
	local visual = part:FindFirstChild("__BevelVisual")
	if visual and visual:IsA("MeshPart") then
		if visual.Transparency ~= part.Transparency then visual.Transparency = part.Transparency end
		if visual.LocalTransparencyModifier ~= 0 then visual.LocalTransparencyModifier = 0 end
		if part.LocalTransparencyModifier ~= 1 then part.LocalTransparencyModifier = 1 end
		part:SetAttribute("OriginalTransparency", part.Transparency)
	elseif visual then
		-- (SpecialMesh: the part itself is what shows; its caps follow it)
		local t = (part.Transparency <= 0.05) and part.Transparency or 1
		for i = 1, 3 do
			local cap = part:FindFirstChild("__BevelFlatCap_" .. i)
			if cap and cap.Transparency ~= t then cap.Transparency = t end
		end
	else
		pcall(applyMeshVisual, part, true)
		local made = part:FindFirstChild("__BevelVisual")
		if made and made:IsA("MeshPart") then
			made.Transparency = part.Transparency
		elseif not made and part.LocalTransparencyModifier == 1 then
			part.LocalTransparencyModifier = 0
		end
	end
end
Env.BPBevelResync = function()
	if not alive then return end
	for part in pairs(converted) do pcall(resyncPart, part) end
end
task.spawn(function()
	while alive do
		task.wait(3)
		if alive then Env.BPBevelResync() end
	end
end)

Env.__BevelPartsCleanup = function()
	alive = false
	for _, c in ipairs(globalConns) do pcall(function() c:Disconnect() end) end
	table.clear(globalConns)
	local list = {}
	for part in pairs(converted) do table.insert(list, part) end
	for i, part in ipairs(list) do
		restorePart(part)
		converted[part] = nil
	end
	for _, m in pairs(meshCache) do pcall(function() m:Destroy() end) end
	table.clear(meshCache)
	Env.__BevelPartsCleanup = nil
	Env.BPBevelResync = nil
	print("[SNZ Bevels] Off: every part is back as it was.")
end

-- Convert all existing Block Parts in Workspace
local convertedCount = 0
local processed = 0

if CONFIG.WatchNewParts then
	table.insert(globalConns, Workspace.DescendantAdded:Connect(function(descendant)
		task.delay(0.05, function()
			if alive and descendant.Parent then
				convertPart(descendant)
			end
		end)
	end))
end

for _, descendant in ipairs(Workspace:GetDescendants()) do
	if not alive then break end
	if convertPart(descendant) then
		convertedCount += 1
	end
	processed += 1
	if processed % CONFIG.BatchYieldCount == 0 then
		task.wait()
	end
end

local modeLabel = editableMeshSupported and "EditableMesh (flat-shaded 9-slice)" or "SpecialMesh + flat face caps"
print(string.format("[SNZ Bevels] Converted %d parts using %s.", convertedCount, modeLabel))
