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
	IMPACT_MEMORY = 0.2, -- (how long a part's last hit counts for the glue next to it)
	HINGE_STRESS_THRESHOLD = 22,
	SLEEP_SPEED = 0.5, -- (a part slower than this, and slower than this last time too, is resting: skipped)
	-- No frame drops: a fixed amount of work per frame, whatever the size of the map
	PARTS_PER_FRAME = 250, -- loose parts looked at each frame (the rest next frame, in turn)
	CONTACT_QUERIES_PER_FRAME = 6, -- touch checks (GetPartsInPart) each frame
	JOINTS_PER_FRAME = 120, -- glues / hinges / body movers looked at each frame
	NEW_PER_FRAME = 400, -- new instances taken in each frame (a big model loading in is spread out)
	SCAN_PER_FRAME = 3000, -- instances gone through each frame when the whole map is scanned
}

local connections = {}
local playerConns = {}
local charConns = {}
local characterParts = {}     -- [BasePart] = true (in a character)
local notCharacter = setmetatable({}, { __mode = "k" }) -- [BasePart] = true (checked: not in a character)
local anchoredConns = {}

-- The loose parts, in a list gone through a slice each frame
local partList, partIndex = {}, {}  -- array / [BasePart] = position in it
local trackedParts = {}       -- [BasePart] = { lastVel, lastAt, cooldownUntil, impact, impactAt, isSphere }
local partCursor = 1

-- Joints (glue, hinges, body movers), also a slice each frame
local jointList, jointIndex = {}, {}
local jointInfo = {}          -- [joint] = { kind = "glue" | "hinge" | "mover", ... }
local jointCursor = 1

local originalProps = {}      -- [BasePart] = PhysicalProperties | false
local pending, pendingSet = {}, {} -- new instances waiting to be taken in

local overlapParams = OverlapParams.new()
overlapParams.FilterType = Enum.RaycastFilterType.Exclude

local function rebuildOverlapFilter()
	local filter = {}
	for char in pairs(charConns) do
		if char.Parent then table.insert(filter, char) end
	end
	overlapParams.FilterDescendantsInstances = filter
end

local function listAdd(list, index, item)
	if index[item] then return end
	table.insert(list, item)
	index[item] = #list
end
local function listRemove(list, index, item)
	local i = index[item]
	if not i then return end
	local last = list[#list]
	list[i] = last
	index[last] = i
	list[#list] = nil
	index[item] = nil
end

local function stopTrackingPhysics(part)
	trackedParts[part] = nil
	listRemove(partList, partIndex, part)
end

local function untrackJoint(joint)
	jointInfo[joint] = nil
	listRemove(jointList, jointIndex, joint)
end

local function fullUntrackInstance(inst)
	stopTrackingPhysics(inst)
	untrackJoint(inst)
	if anchoredConns[inst] then
		anchoredConns[inst]:Disconnect()
		anchoredConns[inst] = nil
	end
	originalProps[inst] = nil
	characterParts[inst] = nil
	notCharacter[inst] = nil
	pendingSet[inst] = nil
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

-- (the answer is kept both ways: the ancestor walk ran on every part on every step before)
local function isCharacterPart(part)
	if characterParts[part] then return true end
	if notCharacter[part] then return false end
	local model = part:FindFirstAncestorOfClass("Model")
	while model do
		if model:FindFirstChildOfClass("Humanoid") then
			characterParts[part] = true
			return true
		end
		model = model:FindFirstAncestorOfClass("Model")
	end
	notCharacter[part] = true
	return false
end

local contactBudget = 0
local function hasNonCharacterTouch(part)
	if contactBudget <= 0 then return nil end -- (none left this frame: try again next time)
	contactBudget -= 1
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
	if originalProps[part] ~= nil then return end
	pcall(function()
		local orig = part.CustomPhysicalProperties or false
		originalProps[part] = orig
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

local function trackLoosePart(inst)
	-- (only loose parts get the old weight: an anchored one never moves, so it was a write for nothing)
	applyEraProperties(inst)
	if trackedParts[inst] then return end
	trackedParts[inst] = {
		lastVel = inst.AssemblyLinearVelocity,
		lastAt = os.clock(),
		cooldownUntil = 0,
		impact = 0,
		impactAt = -math.huge,
		isSphere = inst:IsA("Part") and (inst.Shape == Enum.PartType.Ball or inst.Shape == Enum.PartType.Cylinder),
	}
	listAdd(partList, partIndex, inst)
end

local function trackJoint(joint, info)
	jointInfo[joint] = info
	listAdd(jointList, jointIndex, joint)
end

local function trackInstance(inst)
	if not currentEra() then return end
	if inst:IsA("BasePart") then
		if inst:IsA("Terrain") or isCharacterPart(inst) then return end
		if not anchoredConns[inst] then
			anchoredConns[inst] = inst:GetPropertyChangedSignal("Anchored"):Connect(function()
				if inst.Anchored then
					stopTrackingPhysics(inst)
				elseif currentEra() then
					trackLoosePart(inst)
				end
			end)
		end
		if not inst.Anchored then trackLoosePart(inst) end
	elseif inst:IsA("Glue") then
		trackJoint(inst, { kind = "glue" })
	elseif inst:IsA("Rotate") or inst:IsA("RotateV") or inst:IsA("RotateP") or inst.ClassName == "Motor" then
		if inst.Part0 and inst.Part1 and not isCharacterPart(inst.Part0) and not isCharacterPart(inst.Part1) then
			trackJoint(inst, { kind = "hinge", p0 = inst.Part0, p1 = inst.Part1 })
		end
	elseif inst:IsA("HingeConstraint") then
		local a0, a1 = inst.Attachment0, inst.Attachment1
		local p0 = a0 and a0.Parent
		local p1 = a1 and a1.Parent
		if p0 and p1 and p0:IsA("BasePart") and p1:IsA("BasePart") and not isCharacterPart(p0) and not isCharacterPart(p1) then
			trackJoint(inst, { kind = "hinge", p0 = p0, p1 = p1 })
		end
	elseif inst:IsA("BodyPosition") or inst:IsA("BodyVelocity") or inst:IsA("BodyGyro") then
		local parentPart = inst.Parent
		if parentPart and parentPart:IsA("BasePart") and not isCharacterPart(parentPart) then
			trackJoint(inst, {
				kind = "mover",
				part = parentPart,
				biasAngle = math.rad(3 + math.random() * 4),
				axisSign = (math.random() < 0.5) and 1 or -1,
			})
		end
	end
end

local function clearTracking()
	for part, conn in pairs(anchoredConns) do
		conn:Disconnect()
		anchoredConns[part] = nil
	end
	table.clear(trackedParts)
	table.clear(partList)
	table.clear(partIndex)
	table.clear(jointInfo)
	table.clear(jointList)
	table.clear(jointIndex)
	table.clear(pending)
	table.clear(pendingSet)
	partCursor, jointCursor = 1, 1
end

local scanToken = 0
local function rescanWorkspace()
	scanToken += 1
	local token = scanToken
	clearTracking()
	if not currentEra() then return end
	local all = Workspace:GetDescendants()
	for i, desc in ipairs(all) do
		if token ~= scanToken then return end -- (a newer scan started: this one stops)
		if desc.Parent then trackInstance(desc) end
		if i % CONSTANTS.SCAN_PER_FRAME == 0 then task.wait() end
	end
end

local function queueInstance(inst)
	if pendingSet[inst] or not currentEra() then return end
	pendingSet[inst] = true
	table.insert(pending, inst)
end

local function takeInPending()
	local n = math.min(#pending, CONSTANTS.NEW_PER_FRAME)
	if n == 0 then return end
	for i = 1, n do
		local inst = pending[i]
		if pendingSet[inst] then
			pendingSet[inst] = nil
			if inst.Parent then trackInstance(inst) end
		end
	end
	table.move(pending, n + 1, #pending + n, 1)
end

local function stepParts(era, now, gravity)
	local count = #partList
	if count == 0 then return end
	local budget = math.min(count, CONSTANTS.PARTS_PER_FRAME)
	for _ = 1, budget do
		if #partList == 0 then break end
		if partCursor > #partList then partCursor = 1 end
		local part = partList[partCursor]
		local state = trackedParts[part]
		if not state or not part.Parent or part.Anchored then
			stopTrackingPhysics(part) -- (the last one moves into this spot: the cursor stays)
		else
			partCursor += 1
			local vel = part.AssemblyLinearVelocity
			local speed = vel.Magnitude
			local lastVel = state.lastVel
			local elapsed = math.min(now - state.lastAt, 0.25)
			state.lastAt = now

			if speed < CONSTANTS.SLEEP_SPEED and lastVel.Magnitude < CONSTANTS.SLEEP_SPEED then
				state.lastVel = vel -- (resting: nothing to do)
			else
				-- 1. Bounce off what a part hits
				local nonGravityDelta = vel - (lastVel + Vector3.new(0, -gravity * elapsed, 0))
				local impactMag = nonGravityDelta.Magnitude
				if impactMag >= CONSTANTS.IMPACT_DELTA_THRESHOLD and lastVel.Magnitude > 5 and now >= state.cooldownUntil then
					local touching = (era.ReboundScale > 0 or era.BreakableGlue) and hasNonCharacterTouch(part)
					if touching then
						state.impact, state.impactAt = impactMag, now
						if era.ReboundScale > 0 then
							local elasticity = CONSTANTS.DEFAULT_ELASTICITY
							local props = part.CustomPhysicalProperties
							if props then elasticity = props.Elasticity end
							local newVel = vel + nonGravityDelta * (era.ReboundScale * (0.5 + elasticity))
							local maxAllowed = math.max(lastVel.Magnitude * (0.6 + elasticity * 0.4), speed)
							if newVel.Magnitude > maxAllowed and newVel.Magnitude > 0.01 then
								newVel = newVel.Unit * maxAllowed
							end
							part.AssemblyLinearVelocity = newVel
							vel = newVel
						end
						state.cooldownUntil = now + CONSTANTS.IMPACT_COOLDOWN
					end
				end

				-- wheels / balls rattling while they roll along the ground (early PGS)
				if era.SphereJitter and state.isSphere and speed > 1.5 and math.abs(vel.Y) < 1
					and math.random() < 0.25 then
					local rot = part.AssemblyAngularVelocity
					if rot.Magnitude > 1 then
						vel = vel + Vector3.new((math.random() - 0.5) * 1.6, math.random() * 1.8, (math.random() - 0.5) * 1.6)
						part.AssemblyLinearVelocity = vel
					end
				end
				state.lastVel = vel
			end
		end
	end
end

local function stepJoints(era, now, dt)
	local count = #jointList
	if count == 0 then return end
	local budget = math.min(count, CONSTANTS.JOINTS_PER_FRAME)
	for _ = 1, budget do
		if #jointList == 0 then break end
		if jointCursor > #jointList then jointCursor = 1 end
		local joint = jointList[jointCursor]
		local info = jointInfo[joint]
		if not info or not joint.Parent then
			untrackJoint(joint)
		else
			jointCursor += 1
			if info.kind == "glue" then
				-- 2. Glue that breaks on a hard enough knock (the spring solver eras)
				if era.BreakableGlue then
					local p0, p1 = joint.Part0, joint.Part1
					local s0, s1 = p0 and trackedParts[p0], p1 and trackedParts[p1]
					local impact = 0
					if s0 and now - s0.impactAt <= CONSTANTS.IMPACT_MEMORY then impact = s0.impact end
					if s1 and now - s1.impactAt <= CONSTANTS.IMPACT_MEMORY then impact = math.max(impact, s1.impact) end
					if impact >= era.GlueThreshold then
						untrackJoint(joint)
						pcall(function() joint:Destroy() end)
					end
				end
			elseif info.kind == "hinge" then
				-- 3. Hinges / motors shaking under stress (the spring solver eras)
				local p0, p1 = info.p0, info.p1
				if not p0.Parent or not p1.Parent then
					untrackJoint(joint)
				elseif era.HingeChaos > 0 then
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
			elseif info.kind == "mover" then
				-- 4. The old body movers drifting a little off their target (early PGS)
				local part = info.part
				if not part.Parent then
					untrackJoint(joint)
				elseif era.BodyMoverDrift and not part.Anchored then
					local biasAxis = part.CFrame.RightVector * 0.8 + part.CFrame.UpVector * 0.2
					biasAxis = (biasAxis.Magnitude > 0.1) and biasAxis.Unit or Vector3.new(1, 0, 0)
					if joint:IsA("BodyPosition") then
						local dist = (joint.Position - part.Position).Magnitude
						if dist > 1.5 then
							part.AssemblyLinearVelocity = part.AssemblyLinearVelocity
								+ biasAxis * math.min(dist * 0.3, 6) * info.axisSign * dt
						end
					elseif joint:IsA("BodyVelocity") then
						local targetVel = joint.Velocity
						if targetVel.Magnitude > 2 then
							local wrongVel = rotateAroundAxis(targetVel, biasAxis, info.biasAngle * info.axisSign)
							part.AssemblyLinearVelocity = part.AssemblyLinearVelocity:Lerp(wrongVel, 0.1)
						end
					elseif joint:IsA("BodyGyro") then
						local perp = part.CFrame.LookVector:Cross(biasAxis)
						if perp.Magnitude > 0.05 then
							part.AssemblyAngularVelocity = part.AssemblyAngularVelocity + perp.Unit * 1.5 * info.axisSign * dt
						end
					end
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

table.insert(connections, Workspace.DescendantAdded:Connect(queueInstance))
table.insert(connections, Workspace.DescendantRemoving:Connect(fullUntrackInstance))

-- Once a frame (not up to 3 times): the slices above keep the work the same however big the map is
table.insert(connections, RunService.Heartbeat:Connect(function(dt)
	local era = currentEra()
	if not era then return end
	takeInPending()
	contactBudget = CONSTANTS.CONTACT_QUERIES_PER_FRAME
	local now = os.clock()
	stepParts(era, now, Workspace.Gravity)
	if era.BreakableGlue or era.HingeChaos > 0 or era.BodyMoverDrift then
		stepJoints(era, now, dt)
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
	scanToken += 1
	clearTracking()
	table.clear(characterParts)
	restoreAllPartProperties()
	env.BPPartPhysicsSetEra = nil
end

print("[Part Physics] " .. (currentEra() and currentEra().Name or "none (nothing changed)"))
task.spawn(rescanWorkspace)
