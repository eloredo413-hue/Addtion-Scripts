--// Legacy-Feel Part Physics (wizard edition)
--// The era is picked in the setup (the "Old part physics?" step, Old physics camera addon.lua), not in a window of
--// its own. Set getgenv().BPPartPhysicsEra to "2006", "2008", "2016" or "none" before running this; it can be
--// changed later with getgenv().BPPartPhysicsSetEra(id).
--// Parts only: Humanoid characters (and everything in them), anchored parts and terrain are left alone.
--//
--// The eras, as the engine was then:
--//   2006 (2005 - 2007): the first spring solver. Every material weighed the same (density 1), bricks bounced hard
--//        off whatever they hit, glued joints broke apart on a fair knock, and hinges / motors shook loose under load.
--//   2008 (2008 - 2015): the spring solver in its settled form (the "legacy" solver Roblox kept until PGS). Still one
--//        density for everything and a clear bounce, glue that only broke on a hard crash, hinges that wobbled a little.
--//   2016 (2016 - 2018): the first years of the PGS solver. Materials had their own weights (left as the game has
--//        them), no extra bounce, joints that never broke from stress; balls and wheels rattled a little when
--//        rolling, and the old body movers drifted a little off their target.
--//   none: nothing changed.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local env = (pcall(function() return getgenv() end) and getgenv()) or _G
if env.__LegacyPartPhysicsCleanup then
	pcall(env.__LegacyPartPhysicsCleanup)
end

local function rotateAroundAxis(v, axis, angle)
	local c = math.cos(angle)
	local s = math.sin(angle)
	return v * c + axis:Cross(v) * s + axis * (axis:Dot(v) * (1 - c))
end

local ERAS = {
	["2006"] = {
		Name = "2006 (2005 - 2007): first spring solver",
		ReboundScale = 0.42,
		UniformDensity = true,
		BreakableGlue = true,
		GlueThreshold = 28,
		HingeChaos = 1.0,
		BodyMoverDrift = false,
		SphereJitter = false,
	},
	["2008"] = {
		Name = "2008 (2008 - 2015): legacy spring solver",
		ReboundScale = 0.28,
		UniformDensity = true,
		BreakableGlue = true,
		GlueThreshold = 40,
		HingeChaos = 0.45,
		BodyMoverDrift = false,
		SphereJitter = false,
	},
	["2016"] = {
		Name = "2016 (2016 - 2018): early PGS solver",
		ReboundScale = 0.0,
		UniformDensity = false,
		BreakableGlue = false,
		GlueThreshold = math.huge,
		HingeChaos = 0.0,
		BodyMoverDrift = true,
		SphereJitter = true,
	},
}
-- (older names some saves may have)
local ALIASES = { ["1"] = "2006", ["2"] = "2008", ["3"] = "2016", early = "2006", legacy = "2008", pgs = "2016",
	["2005"] = "2006", ["2007"] = "2006", ["2015"] = "2008" }

local function eraId(id)
	id = tostring(id or "none"):lower()
	id = ALIASES[id] or id
	return ERAS[id] and id or "none"
end

local STATE = { EraId = eraId(env.BPPartPhysicsEra) }
local function currentEra() return ERAS[STATE.EraId] end

local CONSTANTS = {
	LEGACY_DENSITY = 1.0,
	DEFAULT_FRICTION = 0.3, -- (the old Friction property's default)
	DEFAULT_ELASTICITY = 0.5, -- (the old Elasticity property's default)
	IMPACT_DELTA_THRESHOLD = 16,
	IMPACT_COOLDOWN = 0.12,
	TOUCH_WINDOW = 0.15,
	ANGULAR_DAMPING = 0.005,
	HINGE_STRESS_THRESHOLD = 22,
	STEP_HZ = 60,
	MAX_SUBSTEPS = 3,
}

local connections = {}
local playerConns = {}
local charConns = {}
local characterParts = {}
local anchoredConns = {}
local trackedParts = {}       -- [BasePart] = { lastVel, lastTouch, cooldownUntil, touchConn, isSphere }
local trackedGlues = {}       -- [Glue] = true
local assemblyLastVel = {}    -- [AssemblyRootPart] = Vector3
local trackedHinges = {}      -- [joint] = { p0, p1 }
local trackedBodyMovers = {}  -- [BodyMover] = { part, biasAngle, axisSign }
local originalProps = {}      -- [BasePart] = PhysicalProperties | false

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

local function rebuildOverlapFilter()
	local filter = {}
	for char in pairs(charConns) do
		if char.Parent then table.insert(filter, char) end
	end
	overlapParams.FilterDescendantsInstances = filter
end

local function stopTrackingPhysics(part)
	local state = trackedParts[part]
	if state then
		if state.touchConn then state.touchConn:Disconnect() end
		trackedParts[part] = nil
	end
	assemblyLastVel[part] = nil
end

local function fullUntrackInstance(inst)
	stopTrackingPhysics(inst)
	if anchoredConns[inst] then
		anchoredConns[inst]:Disconnect()
		anchoredConns[inst] = nil
	end
	trackedGlues[inst] = nil
	trackedHinges[inst] = nil
	trackedBodyMovers[inst] = nil
	originalProps[inst] = nil
	characterParts[inst] = nil
end

local function cleanupCharacter(char)
	local list = charConns[char]
	if list then
		for _, conn in ipairs(list) do
			if conn.Connected then conn:Disconnect() end
		end
		charConns[char] = nil
		rebuildOverlapFilter()
	end
	if char then
		for _, desc in ipairs(char:GetDescendants()) do
			characterParts[desc] = nil
		end
	end
end

local function registerCharacter(char)
	if not char or charConns[char] then return end
	local list = {}
	charConns[char] = list
	rebuildOverlapFilter()

	local function markCharPart(desc)
		if desc:IsA("BasePart") then
			-- (a character part that had the old density put on it gets its own back)
			local orig = originalProps[desc]
			if orig ~= nil then
				pcall(function() desc.CustomPhysicalProperties = (orig == false) and nil or orig end)
			end
			fullUntrackInstance(desc)
			characterParts[desc] = true
		end
	end
	for _, desc in ipairs(char:GetDescendants()) do markCharPart(desc) end
	table.insert(list, char.DescendantAdded:Connect(markCharPart))
	table.insert(list, char.DescendantRemoving:Connect(function(desc) characterParts[desc] = nil end))
end

local function hookPlayer(plr)
	if playerConns[plr] then return end
	local list = {}
	playerConns[plr] = list
	if plr.Character then registerCharacter(plr.Character) end
	table.insert(list, plr.CharacterAdded:Connect(registerCharacter))
	table.insert(list, plr.CharacterRemoving:Connect(cleanupCharacter))
end

local function unhookPlayer(plr)
	local list = playerConns[plr]
	if list then
		for _, conn in ipairs(list) do
			if conn.Connected then conn:Disconnect() end
		end
		playerConns[plr] = nil
	end
	if plr.Character then cleanupCharacter(plr.Character) end
end

for _, plr in ipairs(Players:GetPlayers()) do hookPlayer(plr) end
table.insert(connections, Players.PlayerAdded:Connect(hookPlayer))
table.insert(connections, Players.PlayerRemoving:Connect(unhookPlayer))

local function isCharacterPart(part)
	if characterParts[part] then return true end
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			characterParts[part] = true
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	return false
end

local function hasNonCharacterTouch(part)
	local ok, hits = pcall(function() return Workspace:GetPartsInPart(part, overlapParams) end)
	if ok and hits then
		for _, hit in ipairs(hits) do
			if hit ~= part and not isCharacterPart(hit) then return true end
		end
	end
	return false
end

local function applyEraProperties(part)
	local era = currentEra()
	if not (era and era.UniformDensity) then return end
	pcall(function()
		if originalProps[part] == nil then
			originalProps[part] = part.CustomPhysicalProperties or false
		end
		local orig = originalProps[part]
		local friction = (orig and orig.Friction) or CONSTANTS.DEFAULT_FRICTION
		local elasticity = (orig and orig.Elasticity) or CONSTANTS.DEFAULT_ELASTICITY
		part.CustomPhysicalProperties = PhysicalProperties.new(CONSTANTS.LEGACY_DENSITY, friction, elasticity, 1, 1)
	end)
end

local function restoreAllPartProperties()
	for part, orig in pairs(originalProps) do
		if part and part.Parent then
			pcall(function() part.CustomPhysicalProperties = (orig == false) and nil or orig end)
		end
	end
	table.clear(originalProps)
end

local function trackInstance(inst)
	if not currentEra() then return end
	if inst:IsA("BasePart") and not inst:IsA("Terrain") then
		if isCharacterPart(inst) then return end
		applyEraProperties(inst)

		if not anchoredConns[inst] then
			anchoredConns[inst] = inst:GetPropertyChangedSignal("Anchored"):Connect(function()
				if inst.Anchored then
					stopTrackingPhysics(inst)
				else
					trackInstance(inst)
				end
			end)
		end

		if not inst.Anchored and not trackedParts[inst] then
			local state = {
				lastVel = inst.AssemblyLinearVelocity,
				lastTouch = 0,
				cooldownUntil = 0,
				touchConn = nil,
				isSphere = inst:IsA("Part") and (inst.Shape == Enum.PartType.Ball or inst.Shape == Enum.PartType.Cylinder),
			}
			state.touchConn = inst.Touched:Connect(function(hit)
				if hit and not isCharacterPart(hit) then state.lastTouch = os.clock() end
			end)
			trackedParts[inst] = state
		end
	elseif inst:IsA("Glue") then
		trackedGlues[inst] = true
	elseif inst:IsA("Rotate") or inst:IsA("RotateV") or inst:IsA("RotateP") or inst.ClassName == "Motor" then
		if inst.Part0 and inst.Part1 and not isCharacterPart(inst.Part0) and not isCharacterPart(inst.Part1) then
			trackedHinges[inst] = { p0 = inst.Part0, p1 = inst.Part1 }
		end
	elseif inst:IsA("HingeConstraint") then
		local a0, a1 = inst.Attachment0, inst.Attachment1
		local p0 = a0 and a0.Parent
		local p1 = a1 and a1.Parent
		if p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") and not isCharacterPart(p0) and not isCharacterPart(p1) then
			trackedHinges[inst] = { p0 = p0, p1 = p1 }
		end
	elseif inst:IsA("BodyPosition") or inst:IsA("BodyVelocity") or inst:IsA("BodyGyro") then
		local parentPart = inst.Parent
		if parentPart and parentPart:IsA("BasePart") and not isCharacterPart(parentPart) then
			trackedBodyMovers[inst] = {
				part = parentPart,
				biasAngle = math.rad(3 + math.random() * 4),
				axisSign = (math.random() < 0.5) and 1 or -1,
			}
		end
	end
end

local function clearTracking()
	for part in pairs(trackedParts) do stopTrackingPhysics(part) end
	for part, conn in pairs(anchoredConns) do
		conn:Disconnect()
		anchoredConns[part] = nil
	end
	table.clear(trackedGlues)
	table.clear(assemblyLastVel)
	table.clear(trackedHinges)
	table.clear(trackedBodyMovers)
end

local function rescanWorkspace()
	clearTracking()
	if not currentEra() then return end
	local all = Workspace:GetDescendants()
	for i, desc in ipairs(all) do
		trackInstance(desc)
		if i % 4000 == 0 then task.wait() end -- (a big map is gone through over a few frames)
	end
end

local function stepSimulation(stepDt)
	local era = currentEra()
	if not era then return end
	local now = os.clock()
	local gravityDelta = Vector3.new(0, -Workspace.Gravity * stepDt, 0)

	-- 1. Bounce off what a part hits, wheels / balls rattling (early PGS) and a little spin damping
	for part, state in pairs(trackedParts) do
		if not part.Parent or part.Anchored or isCharacterPart(part) then
			stopTrackingPhysics(part)
			continue
		end

		local vel = part.AssemblyLinearVelocity
		local rot = part.AssemblyAngularVelocity
		local nonGravityDelta = vel - (state.lastVel + gravityDelta)
		local impactMag = nonGravityDelta.Magnitude

		if era.ReboundScale > 0 and now >= state.cooldownUntil
			and impactMag >= CONSTANTS.IMPACT_DELTA_THRESHOLD and state.lastVel.Magnitude > 5 then
			local inContact = (now - state.lastTouch) <= CONSTANTS.TOUCH_WINDOW
			if not inContact and hasNonCharacterTouch(part) then
				state.lastTouch = now
				inContact = true
			end
			if inContact then
				local elasticity = CONSTANTS.DEFAULT_ELASTICITY
				pcall(function()
					if part.CustomPhysicalProperties then elasticity = part.CustomPhysicalProperties.Elasticity end
				end)
				local newVel = vel + nonGravityDelta * (era.ReboundScale * (0.5 + elasticity))
				local maxAllowed = math.max(state.lastVel.Magnitude * (0.6 + elasticity * 0.4), vel.Magnitude)
				if newVel.Magnitude > maxAllowed and newVel.Magnitude > 0.01 then
					newVel = newVel.Unit * maxAllowed
				end
				part.AssemblyLinearVelocity = newVel
				state.cooldownUntil = now + CONSTANTS.IMPACT_COOLDOWN
				vel = newVel
			end
		end

		if era.SphereJitter and state.isSphere and vel.Magnitude > 1.5 and rot.Magnitude > 1 then
			local inContact = (now - state.lastTouch) <= CONSTANTS.TOUCH_WINDOW
			if inContact and math.random() < 0.25 then
				local jitter = Vector3.new((math.random() - 0.5) * 1.6, math.random() * 1.8, (math.random() - 0.5) * 1.6)
				vel = vel + jitter
				part.AssemblyLinearVelocity = vel
			end
		end
		state.lastVel = vel

		if rot.Magnitude > 0.05 then
			part.AssemblyAngularVelocity = rot * math.max(0, 1 - CONSTANTS.ANGULAR_DAMPING * stepDt * 10)
		end
	end

	-- 2. Glue that breaks on a hard enough knock (the spring solver eras)
	if era.BreakableGlue then
		local impactCache = {}
		local function getAssemblyImpact(part)
			local root = part.AssemblyRootPart or part
			if impactCache[root] ~= nil then return impactCache[root] end
			local curVel = root.AssemblyLinearVelocity
			local prevVel = assemblyLastVel[root]
			assemblyLastVel[root] = curVel
			local impact = 0
			if prevVel and not root.Anchored then
				impact = (curVel - (prevVel + gravityDelta)).Magnitude
			end
			impactCache[root] = impact
			return impact
		end

		for glue in pairs(trackedGlues) do
			if not glue.Parent then
				trackedGlues[glue] = nil
				continue
			end
			local p0, p1 = glue.Part0, glue.Part1
			if p0 and p1 and p0.Parent and p1.Parent then
				local s0, s1 = trackedParts[p0], trackedParts[p1]
				local touchedRecently = (s0 and (now - s0.lastTouch) <= CONSTANTS.TOUCH_WINDOW)
					or (s1 and (now - s1.lastTouch) <= CONSTANTS.TOUCH_WINDOW)
				local impact = math.max(getAssemblyImpact(p0), getAssemblyImpact(p1))
				if touchedRecently and impact >= era.GlueThreshold then
					trackedGlues[glue] = nil
					pcall(function() glue:Destroy() end)
				end
			end
		end
		for root in pairs(assemblyLastVel) do
			if not root.Parent then assemblyLastVel[root] = nil end
		end
	end

	-- 3. Hinges / motors shaking under stress (the spring solver eras)
	if era.HingeChaos > 0 then
		for joint, info in pairs(trackedHinges) do
			if not joint.Parent or not info.p0.Parent or not info.p1.Parent then
				trackedHinges[joint] = nil
				continue
			end
			local p0, p1 = info.p0, info.p1
			local relSpeed = (p0.AssemblyLinearVelocity - p1.AssemblyLinearVelocity).Magnitude
			local angSpeed = (p0.AssemblyAngularVelocity - p1.AssemblyAngularVelocity).Magnitude
			if (relSpeed > CONSTANTS.HINGE_STRESS_THRESHOLD or angSpeed > 25) and math.random() < (0.18 * era.HingeChaos) then
				local target = (not p1.Anchored) and p1 or ((not p0.Anchored) and p0 or nil)
				if target then
					local k = era.HingeChaos
					target.AssemblyLinearVelocity = target.AssemblyLinearVelocity + Vector3.new(
						(math.random() - 0.5) * 35 * k, math.random() * 20 * k, (math.random() - 0.5) * 35 * k)
					target.AssemblyAngularVelocity = target.AssemblyAngularVelocity + Vector3.new(
						(math.random() - 0.5) * 14 * k, (math.random() - 0.5) * 14 * k, (math.random() - 0.5) * 14 * k)
				end
			end
		end
	end

	-- 4. The old body movers drifting a little off their target (early PGS)
	if era.BodyMoverDrift then
		for mover, info in pairs(trackedBodyMovers) do
			local part = info.part
			if not mover.Parent or not part.Parent then
				trackedBodyMovers[mover] = nil
				continue
			end
			if part.Anchored or isCharacterPart(part) then continue end

			local biasAxis = part.CFrame.RightVector * 0.8 + part.CFrame.UpVector * 0.2
			biasAxis = (biasAxis.Magnitude > 0.1) and biasAxis.Unit or Vector3.new(1, 0, 0)

			if mover:IsA("BodyPosition") then
				local dist = (mover.Position - part.Position).Magnitude
				if dist > 1.5 then
					part.AssemblyLinearVelocity = part.AssemblyLinearVelocity
						+ biasAxis * math.min(dist * 0.3, 6) * info.axisSign * stepDt
				end
			elseif mover:IsA("BodyVelocity") then
				local targetVel = mover.Velocity
				if targetVel.Magnitude > 2 then
					local wrongVel = rotateAroundAxis(targetVel, biasAxis, info.biasAngle * info.axisSign)
					part.AssemblyLinearVelocity = part.AssemblyLinearVelocity:Lerp(wrongVel, 0.1)
				end
			elseif mover:IsA("BodyGyro") then
				local perp = part.CFrame.LookVector:Cross(biasAxis)
				if perp.Magnitude > 0.05 then
					part.AssemblyAngularVelocity = part.AssemblyAngularVelocity + perp.Unit * 1.5 * info.axisSign * stepDt
				end
			end
		end
	end
end

-- Change the era (from the setup, or by hand): "2006", "2008", "2016" or "none"
env.BPPartPhysicsSetEra = function(id)
	STATE.EraId = eraId(id)
	env.BPPartPhysicsEra = STATE.EraId
	restoreAllPartProperties()
	task.spawn(rescanWorkspace)
	print("[Part Physics] " .. (currentEra() and currentEra().Name or "none (nothing changed)"))
end

table.insert(connections, Workspace.DescendantAdded:Connect(trackInstance))
table.insert(connections, Workspace.DescendantRemoving:Connect(fullUntrackInstance))

local accumulator = 0
table.insert(connections, RunService.Stepped:Connect(function(_, dt)
	if not currentEra() then
		accumulator = 0
		return
	end
	local stepDt = 1 / CONSTANTS.STEP_HZ
	accumulator = math.min(accumulator + dt, stepDt * CONSTANTS.MAX_SUBSTEPS)
	local steps = 0
	while accumulator >= stepDt and steps < CONSTANTS.MAX_SUBSTEPS do
		stepSimulation(stepDt)
		accumulator -= stepDt
		steps += 1
	end
end))

env.__LegacyPartPhysicsCleanup = function()
	for _, conn in ipairs(connections) do
		if conn.Connected then conn:Disconnect() end
	end
	table.clear(connections)
	for plr in pairs(playerConns) do unhookPlayer(plr) end
	table.clear(playerConns)
	for char in pairs(charConns) do cleanupCharacter(char) end
	table.clear(charConns)
	clearTracking()
	table.clear(characterParts)
	restoreAllPartProperties()
	env.BPPartPhysicsSetEra = nil
end

print("[Part Physics] " .. (currentEra() and currentEra().Name or "none (nothing changed)"))
task.spawn(rescanWorkspace)
