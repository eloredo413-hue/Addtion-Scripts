-- [[ 2008 PHYSICS (Addtion-Scripts) ]]
-- The CharacterPhysics script as it was given (StarterPlayer.StarterCharacterScripts.CharacterPhysics, FWM's), made to
-- run from a script executor, on R6 and R15: FWM's (Flex's Wayback Machine's) 2008-2009 physics. It is the same script
-- the 2006 physics is made from; what makes it 2008-2009 is FWM's era number, TIME_PERIOD below. It runs as it came,
-- with nothing of ours added. FWM's 2008-2009 physics, as the user knows it from the game: the dip into the ground
-- when you land, and no landing bounce, no tilt on hard landings, no jumps that keep their speed:
--   * no bounce when you land (the 2006 physics throws you back up): the body goes into the ground a bit instead (the
--     script's landing squash: about a third of a stud down, back up within about half a second; on the first landing
--     after a jump)
--   * after a landing you can't jump again for 0.65 s
--   * no turning in the air: from a jump until you land you keep facing the way you jumped (the stick still steers
--     you). This is the script's turning delay above era 14, held to the air only: the script also kept you from
--     turning for a quarter of a second after landing, and when it missed a landing you couldn't turn at all while
--     walking; here you turn again as soon as you land
--   * ladders don't hold you (they didn't until June 2014): let go of the stick on a ladder or truss and you drop off,
--     as with the 2006 physics, and can't grab on again until you're back on the ground
--   * no jump glide, no forward tilt on hard landings, arms that don't collide (all three are 2006's); a heavy tool
--     makes you lean when you turn
-- Climbing is the script's own (FWM's "fly bug" climbing), improved so it doesn't throw you up and off walls all the
-- time: see CLIMBING below. Trampolines bounce you as on the Old physics: see TRAMPOLINES below.
-- Changed to run here (each marked "(Addtion-Scripts)" below):
--   * an executor has no ReplicatedStorage.TimePeriod, Protocols or Modules.ExtraUtil, which the script waited for
--     forever: TimePeriod is TIME_PERIOD, the remote events (DiscWalking, Climbing, Drop) are the game's own when it
--     has them and do nothing otherwise, and ExtraUtil is the game's own when it has it, else the same few helpers
--     written out here
--   * R15: the upper torso stands in for the Torso and the hands for the arms; the body keeps its own hip height (an
--     R15 body stands on it; the script's 0 or 2 is for R6 legs), and the landing squash moves the body down on its
--     root joint instead of through the hip height (a lower hip height makes Roblox's R15 animations run faster)
--   * the landing bounce (only below 15) holds off the falling state until you're back on the ground, and tells the
--     2007 animation (getgenv().BPLandingBounce), so no animation puts the arms back up as if you were falling
--   * a heavy tool's lean, the glide's wall bounce and the rest are as given; the glide (only below 15) ends instead of
--     bouncing you off a part the climbing can take hold of; the lean only sets the torso while there is a lean to
--     give (the script set it to itself every frame, which on R15 undid the landing squash)
--   * the character's TorsoAttach.AngularTilt (part of the game's own characters, which steadies you after a hard
--     landing) is used when it is there; an executor's character has none, so that step is skipped
--   * math.huge where the decompile says "inf"
--   * it runs on each new character, the game's own CharacterPhysics is switched off, and it stops (everything it
--     made removed) when run again or when the Old or 2006 physics is picked
-- Run alone or from the physics / camera step ("2008" physics; it was called "2007" before). Its stop hook keeps the
-- old name, getgenv().__Physics2007Cleanup, which the other physics already call.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BPGenv = (getgenv and getgenv()) or _G
local LocalPlayer = Players.LocalPlayer
if not LocalPlayer then return end

-- (Addtion-Scripts) FWM's era number. What each value turns on in this script: below 1 no jumping; below 11.5 the arms
-- collide; up to 14 the jump glide, the landing bounce and tilt, and the old climbing (let go of the stick and you
-- drop); 12 to 14 the tilt only half the time; above 14 no turning in the air after a jump; 17 and up the landing
-- squash.
-- FWM doesn't publish what number each year has. 17 is FWM's 2008-2009 physics as the user knows it: no landing bounce,
-- going into the ground a bit on landing instead (17 and up all do the same in this script). 1 to 11 is the 2006
-- physics (the bounce, colliding arms, the tilt on every hard landing). Set getgenv().FWMTimePeriod to a number before
-- running this to use another (inside FWM, print(game.ReplicatedStorage.TimePeriod.Value) shows the game's own).
local TIME_PERIOD = 17
do
	local genv = (getgenv and getgenv()) or _G
	if type(genv.FWMTimePeriod) == "number" then TIME_PERIOD = genv.FWMTimePeriod end
end

-- (Addtion-Scripts) one copy at a time, and one physics at a time
if BPGenv.__Physics2007Cleanup then pcall(BPGenv.__Physics2007Cleanup) end
if BPGenv.__Physics2006Cleanup then pcall(BPGenv.__Physics2006Cleanup) end
for _, env in ipairs({ _G, BPGenv }) do
	if env.__RetroMasterCleanup then pcall(env.__RetroMasterCleanup) end
end

-- (Addtion-Scripts) CAMERA: the classic camera while this is on, as in 2008 (and in FWM's game). On a phone Roblox's
-- camera follows behind you by default ("Follow"); with Roblox's own turning, holding the stick to the side then turned
-- you after the camera and the camera after you, round and round. Put back when this stops.
local cameraWas = nil
local function useClassicCamera()
	if cameraWas or not LocalPlayer then return end
	cameraWas = {}
	pcall(function()
		cameraWas.touch = LocalPlayer.DevTouchCameraMode
		LocalPlayer.DevTouchCameraMode = Enum.DevTouchCameraMovementMode.Classic
	end)
	pcall(function()
		cameraWas.computer = LocalPlayer.DevComputerCameraMode
		LocalPlayer.DevComputerCameraMode = Enum.DevComputerCameraMovementMode.Classic
	end)
	local took = false
	pcall(function() took = LocalPlayer.DevTouchCameraMode == Enum.DevTouchCameraMovementMode.Classic end)
	if not took then
		pcall(function()
			local settings = UserSettings():GetService("UserGameSettings")
			cameraWas.userTouch = settings.TouchCameraMovementMode
			settings.TouchCameraMovementMode = Enum.TouchCameraMovementMode.Classic
		end)
	end
end
local function putCameraBack()
	local was = cameraWas
	cameraWas = nil
	if not was or not LocalPlayer then return end
	if was.touch ~= nil then pcall(function() LocalPlayer.DevTouchCameraMode = was.touch end) end
	if was.computer ~= nil then pcall(function() LocalPlayer.DevComputerCameraMode = was.computer end) end
	if was.userTouch ~= nil then
		pcall(function() UserSettings():GetService("UserGameSettings").TouchCameraMovementMode = was.userTouch end)
	end
end
useClassicCamera()

-- (Addtion-Scripts) FWM's ExtraUtil when the game has it, else the helpers the script uses
local ExtraUtil
do
	local modules = ReplicatedStorage:FindFirstChild("Modules")
	local found = modules and modules:FindFirstChild("ExtraUtil")
	local ok, result = false, nil
	if found then ok, result = pcall(require, found) end
	if ok and type(result) == "table" then
		ExtraUtil = result
	else
		ExtraUtil = {
			v = Vector3,
			c = CFrame,
			Create = function(className, properties)
				local inst = Instance.new(className)
				local parent = nil
				for k, v in pairs(properties) do
					if k == "Parent" then parent = v else inst[k] = v end
				end
				if parent then inst.Parent = parent end
				return inst
			end,
			Average = function(...)
				local args = { ... }
				local sum = 0
				for _, v in ipairs(args) do sum = sum + v end
				return #args > 0 and (sum / #args) or 0
			end,
			Lerp = function(a, b, t)
				return a + (b - a) * t
			end,
		}
	end
end

-- (Addtion-Scripts) the game's remote events when it has them; otherwise ones that do nothing
local NO_REMOTE = { FireServer = function() end }
local PROTOCOLS = setmetatable({}, {
	__index = function(_, name)
		local protocols = ReplicatedStorage:FindFirstChild("Protocols")
		local remote = protocols and protocols:FindFirstChild(name)
		if remote then return remote end
		return NO_REMOTE
	end,
})

-- (Addtion-Scripts) CLIMBING: FWM's own climbing (the "fly bug" ladders of old Roblox), improved.
-- FWM's, kept: walking into a part that isn't big (on average 3.5 studs or less, and under 3.5 studs tall) 1 to 2
-- studs above your feet, just in front, climbs it: each frame it is there while the stick is held you are put in the
-- Climbing state and kicked up at 13 studs a second (your sideways speed kept 0.8 a frame, 0.4 after era 14). While
-- climbing, a ClimbLift pushes you along the stick at 24 and a ClimbGyro turns you. Letting go of the stick (era 14
-- and below) or jumping drops you, and you can't climb again until you are on the ground. Roblox's own climbing stays
-- on, so trusses climb as they always did.
-- Improved, so it doesn't throw you up and off walls all the time:
--   * a climb only starts while you walk into the part and it holds you back (the stick pointing where you face,
--     slower than CLIMB_START_SPEED of WalkSpeed for CLIMB_START_TIME), and not when the part is trim on a wall: a
--     big part at chest height with nothing small there (no rungs) is a wall, not a ladder
--   * parts turned round count by their real size (FWM read a turned part's size as negative, so a turned wall could
--     count as small)
--   * the push and the turning work every frame of a climb (FWM only hooked them up when the stick moved, so holding
--     the stick still never pushed you into the ladder and you drifted off it); you keep facing the way you faced
--     when you grabbed (FWM turned you to the stick, off the ladder), and the push never points away from the wall
--   * across a gap between two rungs the climb holds on for CLIMB_GRACE (the kick still comes only when a rung is in
--     front, as FWM)
--   * back on the ground counts as landed (FWM waited for the Landed state itself, which can be missed, and then the
--     climbing stayed off)
local CLIMB_MAX_PART = 3.5      -- FWM: a part this big (on average) or this tall is not climbed
local CLIMB_KICK = 13           -- FWM: the upward speed each frame a part is in front
local CLIMB_PUSH = 24           -- FWM: the push along the stick while climbing
local CLIMB_START_SPEED = 0.35  -- (improved) a climb starts only while you are held back: slower than this share of WalkSpeed
local CLIMB_START_TIME = 0.15   -- ...for this long (seconds)
local CLIMB_START_FACING = 0.6  -- ...with the stick pointing where you face (at the part)
local CLIMB_CHEST = 2           -- (improved) studs above the climbing box: the chest box, where a wall shows up as big
local CLIMB_GRACE = 0.25        -- (improved) seconds a climb holds on across a gap between two rungs
local TRUSS_SIDE_SPEED = 12 -- (studs a second, left and right along a Roblox truss / ladder)
local function startClimbingFWM(o)
	-- o: character, humanoid, rootPart, torso, isR15, hipBase() (R15: the body's own hip height), timePeriod,
	-- canStart() (FWM: not gliding, not tripped)
	local character, humanoid, rootPart, torso, isR15 = o.character, o.humanoid, o.rootPart, o.torso, o.isR15
	local damp = (o.timePeriod <= 14) and 0.8 or 0.4
	-- (Addtion-Scripts) let go of the stick and you drop: FWM's up to era 14, and asked for here too (o.dropOnRelease),
	-- as ladders didn't hold you until June 2014
	local dropOnRelease = o.dropOnRelease or o.timePeriod <= 14
	local RELEASE_GRACE = 0.15 -- seconds the stick can be let go (between thumb moves) before you drop
	local XZ = Vector3.new(1, 0, 1)
	local BOX = Vector3.new(1, 1, 1)
	local overlap = OverlapParams.new()
	overlap.FilterDescendantsInstances = { character, workspace.CurrentCamera }
	overlap.RespectCanCollide = true
	local trussFacing = nil -- (Roblox's own truss climbing: the way you faced it as you got on)
	local lift = Instance.new("BodyVelocity") -- FWM's ClimbLift
	lift.Name = "ClimbLift"
	lift.Velocity = Vector3.new(0, 0, 0)
	lift.MaxForce = Vector3.new(5000, 0, 5000)
	lift.P = 1000
	local gyro = Instance.new("BodyGyro") -- FWM's ClimbGyro
	gyro.Name = "ClimbGyro"
	gyro.MaxTorque = Vector3.new(0, math.huge, 0)
	gyro.P = 4000
	gyro.D = 200
	local climbing, facing, lastGrab, blockedFor, dropping, alive = false, nil, 0, 0, false, true
	local releasedAt = nil -- when the stick was let go on Roblox's own ladders and trusses

	local function flatLook()
		local l = rootPart.CFrame.LookVector * XZ
		if l.Magnitude < 0.01 then return Vector3.new(0, 0, -1) end
		return l.Unit
	end
	-- FWM's box: 1 to 2 studs above the feet, just in front (R15: measured from the feet, as on R6)
	local function boxCFrame(up)
		local look = flatLook()
		if isR15 then
			local feet = rootPart.Position.Y - rootPart.Size.Y / 2 - o.hipBase()
			local ahead = rootPart.Position + look / 2
			return CFrame.new(ahead.X, feet + 1.5 + up, ahead.Z)
		end
		local p = torso.Position + look / 2
		return CFrame.new(p.X, p.Y - 1.5 + up, p.Z)
	end
	-- FWM's test, by the part's real size
	local function small(part)
		local s = part.CFrame:VectorToWorldSpace(part.Size)
		local x, y, z = math.abs(s.X), math.abs(s.Y), math.abs(s.Z)
		return not ((x + y + z) / 3 > CLIMB_MAX_PART or y >= CLIMB_MAX_PART)
	end
	local function partsAt(up)
		local ok, parts = pcall(function() return workspace:GetPartBoundsInBox(boxCFrame(up), BOX, overlap) end)
		return ok and parts or {}
	end
	local function smallIn(parts)
		for _, part in ipairs(parts) do
			if small(part) then return part end
		end
		return nil
	end
	-- (improved) trim on a wall is not a ladder: at chest height only something big (and nothing small) = a wall
	local function wallAbove()
		local parts = partsAt(CLIMB_CHEST)
		if #parts == 0 or smallIn(parts) then return false end
		return true
	end
	local function stickToward()
		local md = humanoid.MoveDirection * XZ
		if md.Magnitude < 0.01 then return false end
		return md.Unit:Dot(flatLook()) >= CLIMB_START_FACING
	end
	-- a part the climb could take hold of (the 2006 jump glide ends on one instead of bouncing you off it)
	local function canGrab(part)
		if dropping or not (part and part:IsA("BasePart") and part.CanCollide) then return false end
		return small(part) and stickToward() and smallIn(partsAt(0)) ~= nil and not wallAbove()
	end
	local function endClimb()
		climbing, facing = false, nil
		lift.Parent = nil
		gyro.Parent = nil
		if BPGenv.BPClimbing then BPGenv.BPClimbing = nil end
	end
	local function onGround()
		local st = humanoid:GetState()
		return st == Enum.HumanoidStateType.Landed or st == Enum.HumanoidStateType.Running
			or st == Enum.HumanoidStateType.RunningNoPhysics or humanoid.FloorMaterial ~= Enum.Material.Air
	end
	-- FWM's stopClimbing: off the ladder, and no climbing again until you are back on the ground
	local function drop()
		if dropping then return end
		dropping = true
		endClimb()
		task.spawn(function()
			local tries = 0
			repeat
				pcall(function()
					humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, false)
					humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
				end)
				task.wait()
				tries = tries + 1
			until not alive or not humanoid.Parent or humanoid:GetState() ~= Enum.HumanoidStateType.Climbing or tries > 30
			local waited = 0
			while alive and humanoid.Parent and not onGround() and waited < 10 do
				waited = waited + (task.wait() or 1 / 60)
			end
			if humanoid.Parent then
				pcall(function() humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, true) end)
			end
			dropping = false
		end)
	end

	local conn = RunService.RenderStepped:Connect(function(dt)
		if not alive or not character.Parent or humanoid.Health <= 0 then return end
		dt = math.min(dt or 1 / 60, 0.1)
		if dropping or humanoid.Sit or humanoid.SeatPart then
			if climbing then endClimb() end
			blockedFor = 0
			return
		end
		local now = os.clock()
		local md = humanoid.MoveDirection
		local moving = md.Magnitude > 0.01
		local part = moving and smallIn(partsAt(0)) or nil
		-- (Addtion-Scripts) Roblox's own ladder and truss climbing: before June 2014 it didn't hold you either, so
		-- letting go of the stick drops you off (as FWM's own climbing does with dropOnRelease)
		if not climbing and dropOnRelease and humanoid:GetState() == Enum.HumanoidStateType.Climbing then
			if md.Magnitude < 0.1 then
				releasedAt = releasedAt or now
				if now - releasedAt >= RELEASE_GRACE then releasedAt = nil drop() return end
			else
				releasedAt = nil
			end
		else
			releasedAt = nil
		end
		-- (Addtion-Scripts) Roblox's own truss / ladder climbing: left and right along it with the stick (R6 and R15: moved
		-- along it directly, a push of force lost to Roblox's own climbing hold on a heavier R15 body), as in 2006's
		if not climbing and humanoid:GetState() == Enum.HumanoidStateType.Climbing then
			trussFacing = trussFacing or flatLook()
			local push = md * XZ
			local side = push - trussFacing * push:Dot(trussFacing)
			if md.Magnitude >= 0.1 and side.Magnitude > 0.05 then
				local step = side * TRUSS_SIDE_SPEED * dt
				local blocked = false
				pcall(function()
					local params = RaycastParams.new()
					params.FilterType = Enum.RaycastFilterType.Exclude
					params.FilterDescendantsInstances = { character }
					local hit = workspace:Raycast(rootPart.Position, step.Unit * (step.Magnitude + 1.2), params)
					blocked = hit ~= nil and not hit.Instance:IsA("TrussPart")
				end)
				if not blocked then rootPart.CFrame = rootPart.CFrame + step end
			end
			return
		elseif trussFacing then
			trussFacing = nil
		end
		if not climbing then
			-- (improved) only while you walk into it and it holds you back, and not trim on a wall
			local speed = (rootPart.AssemblyLinearVelocity * XZ).Magnitude
			if part and o.canStart() and stickToward() and speed < humanoid.WalkSpeed * CLIMB_START_SPEED then
				blockedFor = blockedFor + dt
			else
				blockedFor = 0
			end
			if blockedFor >= CLIMB_START_TIME and not wallAbove() then
				climbing, facing, lastGrab = true, flatLook(), now
			end
			if not climbing then return end
			blockedFor = 0
		elseif not o.canStart() then
			-- (FWM: no climbing while jumping, tripped or gliding)
			endClimb()
			return
		end
		if part then
			-- FWM: the Climbing state, and the kick up
			lastGrab = now
			pcall(function() humanoid:ChangeState(Enum.HumanoidStateType.Climbing) end)
			local v = rootPart.AssemblyLinearVelocity
			rootPart.AssemblyLinearVelocity = v * (XZ * damp) + Vector3.new(0, CLIMB_KICK, 0)
		elseif now - lastGrab > CLIMB_GRACE then
			endClimb()
			return
		end
		-- FWM's handleClimbing, every frame of the climb
		if md.Magnitude < 0.1 then
			if dropOnRelease then drop() return end
			lift.Parent = nil
			gyro.Parent = nil
		else
			-- along the stick, never away from the wall; facing the way you grabbed
			local push = md * XZ
			local into = push:Dot(facing)
			if into < 0 then push = push - facing * into end
			lift.Velocity = push * CLIMB_PUSH
			gyro.CFrame = CFrame.lookAt(rootPart.Position, rootPart.Position + facing)
			if lift.Parent ~= torso then lift.Parent = torso end
			if gyro.Parent ~= torso then gyro.Parent = torso end
		end
		BPGenv.BPClimbing = true -- (2007 Animation.lua reads this for its climbing pose)
	end)

	local function stop()
		alive = false
		conn:Disconnect()
		endClimb()
		pcall(function() lift:Destroy() end)
		pcall(function() gyro:Destroy() end)
		if dropping and humanoid.Parent then
			pcall(function() humanoid:SetStateEnabled(Enum.HumanoidStateType.Climbing, true) end)
		end
	end
	return {
		stop = stop,
		drop = drop,
		canGrab = canGrab,
		isClimbing = function() return climbing end,
	}
end

-- (Addtion-Scripts) TRAMPOLINES, as the Old physics has them: landing on a part whose name (or its parent's, or its
-- model's) has "trampoline" or "bounce" in it launches you up at 2.4 times the speed you fell at (50 to 300 studs a
-- second), instead of any landing of the physics' own.
local function startTrampolines(character, humanoid, rootPart)
	local lastFallSpeed = 0
	local conn = RunService.Heartbeat:Connect(function()
		if not character.Parent then return end
		local v = rootPart.AssemblyLinearVelocity
		if v.Y < -2 then lastFallSpeed = -v.Y end
	end)
	local ray = RaycastParams.new()
	ray.FilterType = Enum.RaycastFilterType.Exclude
	ray.FilterDescendantsInstances = { character }
	local function has(name)
		name = string.lower(tostring(name or ""))
		return name:find("trampoline", 1, true) ~= nil or name:find("bounce", 1, true) ~= nil
	end
	local function isTrampoline(part)
		if has(part.Name) or (part.Parent and has(part.Parent.Name)) then return true end
		local model = part:FindFirstAncestorWhichIsA("Model")
		return model ~= nil and has(model.Name)
	end
	-- on a landing: true if a trampoline launched you
	local function onLanded()
		local fall = lastFallSpeed
		lastFallSpeed = 0
		local ok, hit = pcall(function() return workspace:Raycast(rootPart.Position, Vector3.new(0, -6, 0), ray) end)
		local part = ok and hit and hit.Instance
		if not (part and isTrampoline(part)) then return false end
		local launch = math.clamp(math.max(fall, 35) * 0.6 * 4, 50, 300)
		pcall(function()
			humanoid:SetStateEnabled(Enum.HumanoidStateType.Jumping, true)
			humanoid:ChangeState(Enum.HumanoidStateType.Freefall)
		end)
		local v = rootPart.AssemblyLinearVelocity
		rootPart.AssemblyLinearVelocity = Vector3.new(v.X, launch, v.Z)
		return true
	end
	return onLanded, function() conn:Disconnect() end
end

local stopCurrent = nil -- stops the copy running on the current character

local function CharacterPhysics(script, R15)
	-- (the script as given from here on; "(Addtion-Scripts)" marks each change)
	local v_u_1 = {}
	local v_u_2 = PROTOCOLS -- (Addtion-Scripts) was game.ReplicatedStorage:WaitForChild("Protocols")
	local v_u_3 = TIME_PERIOD -- (Addtion-Scripts) was game.ReplicatedStorage:WaitForChild("TimePeriod").Value
	game:GetService("TweenService")
	local v_u_4 = ExtraUtil -- (Addtion-Scripts) was require(game.ReplicatedStorage:WaitForChild("Modules"):WaitForChild("ExtraUtil"))
	local v_u_5 = v_u_4.v
	local v_u_6 = v_u_4.c
	local v_u_7 = os.clock()
	local v_u_8 = v_u_5.new(1, 0, 1)
	v_u_5.new(0, 1, 0)
	local v_u_9 = script.Parent
	local v_u_10 = v_u_9:WaitForChild("Humanoid")
	-- (Addtion-Scripts) R15: the upper torso for the Torso, the hands for the arms
	if R15 == nil then R15 = v_u_10.RigType == Enum.HumanoidRigType.R15 end
	local v_u_11 = v_u_9:WaitForChild(R15 and "UpperTorso" or "Torso")
	local v_u_12 = v_u_9:WaitForChild(R15 and "RightHand" or "Right Arm")
	local v13 = v_u_9:WaitForChild(R15 and "LeftHand" or "Left Arm")
	local v_root = v_u_9:WaitForChild("HumanoidRootPart") -- (Addtion-Scripts) R15: where the feet are
	if not R15 then
		v_u_11:WaitForChild("Right Shoulder")
		v_u_11:WaitForChild("Left Shoulder")
	end
	-- (Addtion-Scripts) trampolines (see TRAMPOLINES above); stopped with the rest (it is in v_u_1)
	local v_trampoline, v_stopTrampolines = startTrampolines(v_u_9, v_u_10, v_root)
	local _, _, _ = v13.CFrame:ToEulerAnglesXYZ()
	local _, _, _ = v_u_12.CFrame:ToEulerAnglesXYZ()
	local v_u_14 = 0
	-- (Addtion-Scripts) R15: the body's own hip height (followed if Roblox changes it, e.g. when the body is scaled)
	local v_u_15 = R15 and (v_u_10.HipHeight > 0 and v_u_10.HipHeight or 2) or 0
	local v_u_16 = 0
	local v_u_17 = v_u_4.Create("BodyVelocity", {
		["Name"] = "GlideVelocity",
		["MaxForce"] = v_u_8 * 9000000000
	})
	local v_u_18 = false
	local v_u_19 = false
	local v_u_20 = v_u_3 >= 1
	if v_u_3 < 1 then
		v_u_10.JumpPower = 0
	end
	local v_u_21 = 0
	local v_u_22 = tick()
	local v_u_23 = nil
	local _ = nil
	-- (Addtion-Scripts) the script's ClimbLift / ClimbGyro are made by the climbing (see CLIMBING above)
	local v_u_26 = nil
	table.insert(v_u_1, { Disconnect = function() v_stopTrampolines() end }) -- (Addtion-Scripts) trampolines
	-- (Addtion-Scripts) kept with the others, so it is disconnected when this stops
	table.insert(v_u_1, v_u_10:GetPropertyChangedSignal("SeatPart"):Connect(function()
		-- upvalues: (copy) v_u_10
		if v_u_10.SeatPart and v_u_10.SeatPart:IsA("VehicleSeat") then
			v_u_10.SeatPart.HeadsUpDisplay = false
		end
	end))
	-- (Addtion-Scripts) the script's stopClimbing, handleClimbing and isFlyBug: see CLIMBING above (started below)
	local function v37() -- name: moveDirectionChanged
		-- upvalues: (copy) v_u_10, (copy) v_u_2, (copy) v_u_11, (ref) v_u_23, (copy) v_u_30, (copy) v_u_24, (ref) v_u_26, (copy) v_u_25
		if v_u_10.MoveDirection.Magnitude < 1 then
			v_u_2.DiscWalking:FireServer(false)
		end
		-- (Addtion-Scripts) the script's climbing handler: see CLIMBING above (it runs every frame of a climb)
	end
	local function v_u_38() -- name: checkIfTrippedState
		-- upvalues: (copy) v_u_10
		return v_u_10:GetState() == Enum.HumanoidStateType.Ragdoll and true or (v_u_10:GetState() == Enum.HumanoidStateType.FallingDown and true or (v_u_10:GetState() == Enum.HumanoidStateType.Jumping and true or (v_u_10.Sit and true or v_u_10:GetState() == Enum.HumanoidStateType.Swimming)))
	end
	-- (Addtion-Scripts) the climbing, FWM's improved (see CLIMBING above): not while gliding or tripped, as the script
	local v_climb = startClimbingFWM({
		character = v_u_9, humanoid = v_u_10, rootPart = v_root, torso = v_u_11, isR15 = R15, timePeriod = v_u_3,
		hipBase = function() return v_u_15 end,
		canStart = function() return v_u_17.Parent == nil and not v_u_38() end,
		dropOnRelease = true, -- (ladders didn't hold you until June 2014: let go and you drop, as in 2006)
	})
	table.insert(v_u_1, { Disconnect = function() v_climb.stop() end })
	local v_u_39 = v_u_4.Create("BodyVelocity", {
		["Name"] = "TiltStopVel",
		["MaxForce"] = Vector3.new(math.huge, 0, math.huge), -- (Addtion-Scripts) was inf
		["Velocity"] = Vector3.new(0, 0, 0)
	})
	local function v_u_41() -- name: Tilt
		-- upvalues: (ref) v_u_19, (copy) v_u_39, (copy) v_u_11, (copy) v_u_8, (ref) v_u_16, (copy) v_u_38, (copy) v_u_10
		if not v_u_19 then
			v_u_19 = true
			task.spawn(function()
				-- upvalues: (ref) v_u_39, (ref) v_u_11
				v_u_39.Parent = v_u_11
				task.wait()
				v_u_39.Parent = nil
			end)
			local v40 = v_u_11.AssemblyLinearVelocity * v_u_8
			local _, _, _ = v_u_11.CFrame:ToEulerAnglesXYZ()
			v_u_16 = v40.Magnitude / 16 * 9
			while v_u_16 >= 0.1 or v_u_38() do
				if v_u_10.Sit or not v_u_10.Parent then -- (Addtion-Scripts) or not v_u_10.Parent
					v_u_16 = 0
					break
				end
				v_u_16 = v_u_16 * (0.88 - task.wait(0))
			end
			v_u_19 = false
		end
	end
	-- (Addtion-Scripts) the landing bounce (only below era 15) holds off the falling state until you're back on the
	-- ground (a second at most), so no animation, ours or the game's, R6 or R15, puts the arms back up for it
	local v_fallHeld = false
	local function v_holdOffFall()
		if v_fallHeld then return end
		v_fallHeld = true
		pcall(function() v_u_10:SetStateEnabled(Enum.HumanoidStateType.Freefall, false) end)
		task.spawn(function()
			local v_t0, v_left = os.clock(), false
			while v_fallHeld and v_u_10.Parent and os.clock() - v_t0 < 1 do
				if v_u_10.FloorMaterial == Enum.Material.Air then
					v_left = true
				elseif v_left then
					break
				end
				task.wait()
			end
			if v_fallHeld then
				v_fallHeld = false
				pcall(function() v_u_10:SetStateEnabled(Enum.HumanoidStateType.Freefall, true) end)
			end
		end)
	end
	table.insert(v_u_1, { Disconnect = function()
		if v_fallHeld then
			v_fallHeld = false
			pcall(function() v_u_10:SetStateEnabled(Enum.HumanoidStateType.Freefall, true) end)
		end
	end })
	local function v_u_44(p42) -- name: forceVelocity
		-- upvalues: (copy) v_u_4, (copy) v_u_11
		BPGenv.BPLandingBounce = os.clock() -- (Addtion-Scripts) for the 2007 animation: a bounce, not a fall
		v_holdOffFall() -- (Addtion-Scripts) see above
		local v43 = v_u_4.Create("BodyVelocity", {
			["MaxForce"] = Vector3.new(0, 9000000000, 0),
			["Parent"] = v_u_11,
			["Velocity"] = Vector3.new(0, 1, 0) * p42
		})
		game["Run Service"].Heartbeat:Wait()
		game["Run Service"].Heartbeat:Wait()
		v43:Destroy()
	end
	local function v_u_45() -- name: delayJump
		-- upvalues: (ref) v_u_20, (copy) v_u_3, (copy) v_u_10, (ref) v_u_15
		task.wait()
		v_u_20 = false
		if v_u_3 >= 1 then
			task.wait(0.65)
			v_u_20 = true
			v_u_10.HipHeight = v_u_15
		end
	end
	local function v_u_46() -- name: handleJumping
		-- upvalues: (copy) v_u_10, (ref) v_u_15, (ref) v_u_14, (ref) v_u_22, (copy) v_u_3, (copy) v_u_11, (copy) v_u_8, (copy) v_u_17
		v_u_10.HipHeight = v_u_15
		v_u_14 = 0
		v_u_22 = tick()
		if v_u_3 <= 14 then
			v_u_17.Velocity = v_u_11.AssemblyLinearVelocity * v_u_8
			v_u_17.Parent = v_u_11
		end
	end
	local function v_u_47() end -- name: HipHeight
	-- (Addtion-Scripts) the script's turning delay above era 14 (it set AutoRotate to os.clock() > v_u_7 every frame,
	-- v_u_7 being os.time() from a jump and os.clock() + 0.25 from a landing), made to hold only in the air: from a jump
	-- until you are back on the ground you keep facing the way you jumped (the stick still steers you, as in the
	-- script). You turn again as soon as you land: the script waited a quarter of a second more, and when it missed a
	-- landing its lock stayed on, so you couldn't turn while walking. (Retro Camera's HumanoidRotate, which turns an R6
	-- body with a gyro instead, holds too while getgenv().BPAirTurnLock is set.)
	local v_airLocked, v_airLockedAt = false, 0
	local function v_airTurn(v_lock)
		if v_lock == v_airLocked then return end
		v_airLocked = v_lock
		v_airLockedAt = os.clock()
		BPGenv.BPAirTurnLock = v_lock or nil
		pcall(function() v_u_10.AutoRotate = not v_lock end)
	end
	local v_inAir = {
		[Enum.HumanoidStateType.Jumping] = true,
		[Enum.HumanoidStateType.Freefall] = true,
	}
	table.insert(v_u_1, { Disconnect = function()
		if v_airLocked then v_airTurn(false) end
	end })
	local v48 = v_u_10.StateChanged
	local function v54(_, p49)
		-- upvalues: (ref) v_u_7, (copy) v_u_11, (ref) v_u_14, (copy) v_u_17, (copy) v_u_3, (copy) v_u_41, (copy) v_u_45, (copy) v_u_44, (ref) v_u_18, (ref) v_u_21, (copy) v_u_38, (copy) v_u_10, (copy) v_u_47, (copy) v_u_46, (ref) v_u_19
		-- (Addtion-Scripts) back on the ground (or climbing, swimming, sitting...): you can turn again
		if v_airLocked and not v_inAir[p49] then v_airTurn(false) end
		if p49 == Enum.HumanoidStateType.Landed then
			v_u_7 = os.clock() + 0.25
			local v50 = v_u_11.AssemblyLinearVelocity.Y
			if v50 >= -250 then
				v_u_14 = v_u_14 + 1
			end
			v_u_17.Parent = nil
			-- (Addtion-Scripts) a trampoline under the feet launches you, as on the Old physics; nothing else happens
			-- (and the next landing counts as the first again, as after a jump)
			if v_trampoline() then
				v_u_14 = 0
				return
			end
			if v_u_14 <= 1 then
				if v50 >= 0 then
					v_u_17.Parent = nil
					return
				end
				if math.ceil(v50) <= -48 then
					if v_u_3 >= 12 and v_u_3 <= 14 then
						if math.random(1, 2) == 2 then
							task.spawn(v_u_41)
						end
					elseif v_u_3 <= 14 then
						task.spawn(v_u_41)
					end
				end
				task.spawn(v_u_45)
				if v_u_3 <= 14 then
					task.wait()
					local v51 = v50 * 0.75
					v_u_44((math.abs(v51)))
					-- (Addtion-Scripts) only when the character has one (the game's own do; an executor's doesn't)
					local v_attach = v_u_11:FindFirstChild("TorsoAttach")
					local v_tilt = v_attach and v_attach:FindFirstChild("AngularTilt")
					if v_tilt and not v_tilt.Enabled then
						task.spawn(function()
							-- upvalues: (ref) v_u_11
							v_tilt.Enabled = true
							v_tilt.MaxTorque = 5000
							while v_tilt.MaxTorque > 10 and v_tilt.Parent do
								local v52 = task.wait()
								local v53 = v_tilt
								v53.MaxTorque = v53.MaxTorque * (0.75 + v52)
							end
							v_tilt.Enabled = false
						end)
					end
				end
				if v_u_3 >= 17 and not v_u_18 then
					v_u_18 = true
					v_u_21 = -0.7
					while v_u_21 < 0.05 and (not v_u_38() and v_u_10:GetState() ~= Enum.HumanoidStateType.Jumping) do
						v_u_21 = v_u_21 * (0.8 + task.wait(0))
					end
					v_u_18 = false
					v_u_21 = 0
					return
				end
			elseif v_u_14 == 2 and v_u_3 <= 14 then
				task.spawn(v_u_47)
				return
			end
		else
			if p49 == Enum.HumanoidStateType.Jumping then
				v_u_7 = os.time()
				if v_u_3 > 14 then v_airTurn(true) end -- (Addtion-Scripts) no turning until you land (see above)
				v_u_18 = false
				task.spawn(v_u_46)
				return
			end
			if p49 == Enum.HumanoidStateType.Swimming then
				v_u_19 = false
				v_u_17.Parent = nil
			end
		end
	end
	table.insert(v_u_1, v48:Connect(v54))
	local v55 = game.UserInputService.JumpRequest
	table.insert(v_u_1, v55:Connect(function()
		-- upvalues: (copy) v_u_10, (copy) v_u_27, (ref) v_u_20, (copy) v_u_46
		if v_u_10:GetState() ~= Enum.HumanoidStateType.Jumping then
			if v_climb.isClimbing() or v_u_10:GetState() == Enum.HumanoidStateType.Climbing then
				v_climb.drop() -- (Addtion-Scripts) was v_u_27() (the script's stopClimbing, now the climbing's)
				return
			end
			if v_u_20 then
				task.spawn(v_u_46)
			end
		end
	end))
	local v_u_56 = 0
	local v_u_57 = 0
	local v_u_58 = 0
	-- (Addtion-Scripts) R15: the landing squash on the root joint (LowerTorso.Root), from whatever anything else sets it
	-- to, and put back when this stops
	local v_rootJoint, v_rootBase, v_rootWritten = nil, nil, nil
	local function v_squashR15(v_offset)
		if not (v_rootJoint and v_rootJoint.Parent) then
			local v_lower = v_u_9:FindFirstChild("LowerTorso")
			v_rootJoint = v_lower and v_lower:FindFirstChild("Root")
			v_rootBase, v_rootWritten = nil, nil
			if not (v_rootJoint and v_rootJoint:IsA("Motor6D")) then v_rootJoint = nil return end
		end
		local v_current = v_rootJoint.C0
		if v_rootWritten == nil or v_current ~= v_rootWritten then v_rootBase = v_current end
		local v_want = v_rootBase + Vector3.new(0, v_offset, 0)
		if v_current ~= v_want then v_rootJoint.C0 = v_want end
		v_rootWritten = v_rootJoint.C0
	end
	local v_u_59 = 0
	tick()
	local v60 = game:GetService("RunService").RenderStepped
	-- (Addtion-Scripts) found now and then instead of every frame: FWM's climbing flag, and the weight of the tool in
	-- your hand (the script asked for the arm's joined parts once for every part of the tool, every frame)
	local v_climbScanAt = 0
	local v_massTool, v_massAt, v_massValue = nil, 0, 0
	local function v73(p61)
		-- upvalues: (copy) v_u_11, (copy) v_u_3, (copy) v_u_10, (ref) v_u_7, (copy) v_u_36, (copy) v_u_38, (copy) v_u_17, (copy) v_u_8, (copy) v_u_5, (ref) v_u_58, (copy) v_u_4, (ref) v_u_21, (ref) v_u_15, (copy) v_u_9, (ref) v_u_26, (ref) v_u_59, (ref) v_u_16, (copy) v_u_12, (ref) v_u_57, (ref) v_u_56, (ref) v_u_19, (copy) v_u_6, (ref) v_u_22, (ref) v_u_18
		if not v_u_11.Parent then return end -- (Addtion-Scripts) the character is gone
		-- (the script asked for the torso's joined parts here every frame and never used them: dropped)
		-- (Addtion-Scripts) the script's turning delay above era 14 was here: see v_airTurn (no turning in the air only).
		-- Here only in case a landing went by unseen: not in the air any more, or on the ground a moment after the jump,
		-- and you can turn again
		if v_airLocked then
			local v_state = v_u_10:GetState()
			if not v_inAir[v_state] or (v_u_10.FloorMaterial ~= Enum.Material.Air and os.clock() - v_airLockedAt > 0.2) then
				v_airTurn(false)
			end
		end
		-- (Addtion-Scripts) the script's fly-bug climbing was here (walking into any small part climbed it); the 2013
		-- climbing climbs instead
		-- (Addtion-Scripts) R15: its own hip height is the base, followed if something else (Roblox scaling the body)
		-- changes it; the landing squash moves the body on its root joint instead (see v_squashR15)
		if R15 and math.abs(v_u_10.HipHeight - v_u_15) > 0.001 then
			v_u_15 = v_u_10.HipHeight
		end
		v_u_58 = v_u_4.Lerp(v_u_58, v_u_21, 0.5)
		if not R15 then
			v_u_10.HipHeight = v_u_58 + v_u_15
		end -- (Addtion-Scripts) R15: the squash is put on the root joint below, after the lean
		if (not v_u_26 or not v_u_26.Parent) and os.clock() - v_climbScanAt > 1 then
			v_climbScanAt = os.clock()
			for _, v64 in pairs(v_u_9:GetChildren()) do
				if v64:GetAttribute("FWMClimb") then v_u_26 = v64 end
			end
		end
		if v_u_26 then
			v_u_26.Value = v_climb.isClimbing() or v_u_10:GetState() == Enum.HumanoidStateType.Climbing -- (Addtion-Scripts) the climbing's
		end
		v_u_59 = v_u_4.Lerp(v_u_59, v_u_16, 0.3)
		local v65 = 0
		local v_tool = v_u_9:FindFirstChildWhichIsA("Tool")
		if v_tool then
			if v_tool ~= v_massTool or os.clock() - v_massAt > 0.5 then
				v_massTool, v_massAt = v_tool, os.clock()
				local v_joined = {}
				for _, v_p in ipairs(v_u_12:GetConnectedParts()) do v_joined[v_p] = true end
				v_massValue = 0
				for _, v66 in ipairs(v_tool:GetDescendants()) do
					if v66:IsA("Part") and v_joined[v66] then v_massValue = v_massValue + v66:GetMass() end
				end
			end
			v65 = v_massValue
		end
		v_u_57 = v_u_57 * (0.9 + p61)
		v_u_57 = v_u_57 + v_u_11.AssemblyAngularVelocity.Y / 2000 * v65
		v_u_56 = v_u_4.Lerp(v_u_56, v_u_57, 0.3)
		-- (Addtion-Scripts) only while there is a lean (or the tilt) to give: otherwise the script set the torso's CFrame
		-- to itself every frame, which on R15 put the body back where it was before the landing squash
		if not v_u_38() and (v_u_19 or math.abs(v_u_56) > 0.0001) then
			if v_u_19 then
				if v_u_11.AssemblyAngularVelocity.Y < 0 then
					local v67 = v_u_11
					local v68 = v_u_59
					v67.CFrame = v67.CFrame * v_u_6.fromEulerAnglesXYZ(-math.rad(v68) - v_u_56 / 5, 0, v_u_56 / 2.5)
				else
					local v69 = v_u_11
					local v70 = v_u_59
					v69.CFrame = v69.CFrame * v_u_6.fromEulerAnglesXYZ(-math.rad(v70) - v_u_56 / 5, 0, v_u_56 / 5)
				end
			elseif v_u_11.AssemblyAngularVelocity.Y < 0 then
				local v71 = v_u_11
				v71.CFrame = v71.CFrame * v_u_6.fromEulerAnglesXYZ(-v_u_56 / 5, 0, v_u_56 / 2.5)
			else
				local v72 = v_u_11
				v72.CFrame = v72.CFrame * v_u_6.fromEulerAnglesXYZ(-v_u_56 / 5, 0, v_u_56 / 5)
			end
		end
		-- (Addtion-Scripts) R15: the landing squash on the root joint, after the lean (a lean puts the torso back where it
		-- was before this frame's squash)
		if R15 then
			v_squashR15(v_u_58)
		end
		if tick() - v_u_22 > 0.05 and (v_u_17.Parent ~= nil and (v_u_10.FloorMaterial ~= Enum.Material.Air and (v_u_11.AssemblyLinearVelocity.Y < 1 and v_u_11.AssemblyLinearVelocity.Y > -1))) then
			v_u_17.Parent = nil
		end
		if sit then
			v_u_17.Parent = nil
		end
		if v_u_3 < 11.5 then
			if v_u_9:FindFirstChild("Left Arm") then
				v_u_9["Left Arm"].CanCollide = true
			end
			if v_u_9:FindFirstChild("Right Arm") then
				v_u_9["Right Arm"].CanCollide = true
			end
		end
		if R15 then
			-- (Addtion-Scripts) an R15 body stands on its own hip height (kept above)
		elseif v_u_9:FindFirstChild("Left Leg") or v_u_9:FindFirstChild("Right Leg") then
			v_u_15 = v_u_4.Lerp(v_u_15, 0, 1)
		else
			v_u_15 = v_u_4.Lerp(v_u_15, 2, 1)
		end
		if not v_u_18 then
			v_u_10.HipHeight = v_u_15
		end
	end
	table.insert(v_u_1, v60:Connect(v73))
	local v_u_74 = {}
	local v_u_75 = RaycastParams.new()
	v_u_75.FilterDescendantsInstances = { v_u_9, workspace.CurrentCamera }
	v_u_75.RespectCanCollide = true
	local v_u_76 = tick()
	local function v_u_95() -- name: CreateGlideCons
		-- upvalues: (copy) v_u_74, (copy) v_u_11, (ref) v_u_76, (copy) v_u_75, (copy) v_u_17, (copy) v_u_9
		for _, v_u_77 in pairs(v_u_9:GetChildren()) do
			if not v_u_77:IsA("BasePart") then
				continue
			end
			local v78 = v_u_74
			local v79 = v_u_77.Touched
			local function v94(p80)
				-- upvalues: (copy) v_u_77, (ref) v_u_11, (ref) v_u_76, (ref) v_u_75, (ref) v_u_17
				if p80:IsDescendantOf(v_u_77.Parent) then
					return
				elseif v_climb.canGrab(p80) then
					v_u_17.Parent = nil -- (Addtion-Scripts) a part the climbing can take: the glide ends, no bounce off it
					return
				elseif p80.CanCollide then
					local v81 = v_u_11.Position.Y - 2
					if p80.Position.Y >= v81 then
						if tick() - v_u_76 > 0.01 then
							v_u_76 = tick()
							local v82 = p80:GetClosestPointOnSurface(v_u_77.Position)
							local v83 = workspace
							local v84 = v_u_77
							local v85 = v82 - v_u_77.Position
							local v86 = v83:Shapecast(v84, v85.Magnitude <= 0 and Vector3.new(0, 0, 0) or v85.Unit, v_u_75)
							if v86 then
								if v86.Instance.CanCollide == false then
									return
								end
								if v81 < v86.Position.Y then
									local v87 = v_u_17.Velocity.Magnitude
									local v88 = v86.Normal * v87
									local v89 = v_u_17
									local v90 = v88.X
									local v91 = v_u_17.Velocity.Y
									local v92 = v88.Z
									v89.Velocity = Vector3.new(v90, v91, v92)
									return
								end
							elseif v81 < v_u_77.Position.Y then
								local v93 = v_u_17
								v93.Velocity = v93.Velocity * Vector3.new(-1, 1, -1)
								return
							end
						end
					end
				else
					return
				end
			end
			table.insert(v78, v79:Connect(v94))
		end
	end
	local v96 = v_u_17:GetPropertyChangedSignal("Parent")
	table.insert(v_u_1, v96:Connect(function()
		-- upvalues: (copy) v_u_10, (copy) v_u_17, (copy) v_u_95, (copy) v_u_74
		v_u_10.AutoRotate = v_u_17.Parent == nil
		if v_u_17.Parent == nil then
			for v97, v98 in pairs(v_u_74) do
				v98:Disconnect()
				v_u_74[v97] = nil
			end
		else
			v_u_95()
		end
	end))
	local v99 = v_u_10:GetPropertyChangedSignal("Jump")
	table.insert(v_u_1, v99:Connect(function()
		-- upvalues: (ref) v_u_20, (copy) v_u_10
		if not v_u_20 then
			v_u_10.Jump = false
		end
	end))
	local v100 = v_u_10:GetPropertyChangedSignal("MoveDirection")
	table.insert(v_u_1, v100:Connect(v37))
	local v101 = game.UserInputService.InputBegan
	table.insert(v_u_1, v101:Connect(function(p102, p103)
		-- upvalues: (copy) v_u_2
		if not p103 and (p102.KeyCode == Enum.KeyCode.Equals or p102.KeyCode == Enum.KeyCode.Plus) then
			v_u_2.Drop:FireServer()
		end
	end))
	v_u_10.Died:Once(function()
		-- upvalues: (copy) v_u_1
		for v104, v105 in pairs(v_u_1) do
			v105:Disconnect()
			v_u_1[v104] = nil
		end
	end)

	-- (Addtion-Scripts) stops this copy: everything it connected or made goes, and the character is left as Roblox
	-- has it (turning on, climbing on, R6 hip height 0)
	return function()
		for v104, v105 in pairs(v_u_1) do
			pcall(function() v105:Disconnect() end)
			v_u_1[v104] = nil
		end
		for v97, v98 in pairs(v_u_74) do
			pcall(function() v98:Disconnect() end)
			v_u_74[v97] = nil
		end
		for _, v_mover in ipairs({ v_u_17, v_u_39 }) do
			pcall(function() v_mover:Destroy() end)
		end
		if v_u_10.Parent then
			pcall(function()
				v_u_10.AutoRotate = true
				if not R15 then v_u_10.HipHeight = 0 end
			end)
		end
		if v_rootJoint and v_rootJoint.Parent and v_rootBase and v_rootJoint.C0 == v_rootWritten then
			pcall(function() v_rootJoint.C0 = v_rootBase end)
		end
	end
end

-- (Addtion-Scripts) run on each character, as a StarterCharacterScripts script is
local function onCharacter(character)
	if stopCurrent then pcall(stopCurrent) stopCurrent = nil end
	if not character then return end
	-- the game's own CharacterPhysics (FWM's) switched off, also when it comes in after this started
	local function disableOwn(child)
		if child.Name == "CharacterPhysics" and child:IsA("LocalScript") then
			child.Disabled = true
		end
	end
	for _, child in ipairs(character:GetChildren()) do disableOwn(child) end
	local ownConn = character.ChildAdded:Connect(disableOwn)
	local humanoid = character:WaitForChild("Humanoid", 10)
	if not humanoid or not character.Parent then ownConn:Disconnect() return end
	local ok, stop = pcall(CharacterPhysics, { Parent = character }, humanoid.RigType == Enum.HumanoidRigType.R15)
	if not ok then
		ownConn:Disconnect()
		warn("[2008 Physics] could not start: " .. tostring(stop))
		return
	end
	stopCurrent = function()
		ownConn:Disconnect()
		if type(stop) == "function" then stop() end
	end
end

if LocalPlayer.Character then task.spawn(onCharacter, LocalPlayer.Character) end
local characterAddedConnection = LocalPlayer.CharacterAdded:Connect(onCharacter)

BPGenv.__Physics2007Cleanup = function()
	characterAddedConnection:Disconnect()
	if stopCurrent then pcall(stopCurrent) stopCurrent = nil end
	putCameraBack()
	BPGenv.__Physics2007Cleanup = nil
end
print("[2008 Physics] on: FWM's CharacterPhysics, its 2008-2009 physics (time period " .. tostring(TIME_PERIOD) .. ": no landing bounce, into the ground a bit instead; no turning in the air).")
