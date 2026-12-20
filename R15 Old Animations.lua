-- [[ R15 OLD ANIMATIONS — Bloxy's "Old R15" and "2008 FE" (R15) animations, made to work ]]
-- What Bloxy ran for these two didn't work:
--   * "Old R15" loaded a script from rawscripts.net (often not reachable from an executor), and that script only
--     changed the IDs in the game's Animate; a game that doesn't allow custom animations ignores those
--   * "2008 FE" put the catalog IDs in before the real animation IDs inside them were read (they were read at the same
--     time, so it mostly got the catalog IDs, which don't play), and built a dummy character the client may not make
-- Now the animations are played here, by an Animate of our own (the 2016 - 2017 R15 one: idle, walk, run, jump,
-- fall, climb, sit, swim, holding a tool), with the game's Animate switched off meanwhile. So they work in any game.
--   "old"   the original 2016 R15 animations (Roblox's own)
--   "2008"  the 2008 animations: the real IDs read out of the catalog items Bloxy uses (game:GetObjects), each one
--           left as the old R15 one when it can't be read
-- The loader hands Bloxy's "Old R15" / "2008 FE" over to this. By hand:
--   getgenv().R15OldAnimations.Start("old" | "2008"), .Stop(), .IsRunning()

local Env = (getgenv and getgenv()) or _G
if type(Env.R15OldAnimations) == "table" and type(Env.R15OldAnimations.Stop) == "function" then
	pcall(Env.R15OldAnimations.Stop)
end

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local AssetService = game:GetService("AssetService")
local LocalPlayer = Players.LocalPlayer

local function asset(id) return "rbxassetid://" .. tostring(id) end

-- the original R15 animations (2016), with the idle's weights
local OLD = {
	idle = { { asset(507766666), 9 }, { asset(507766951), 1 } },
	walk = { { asset(507777826), 10 } },
	run = { { asset(507767714), 10 } },
	jump = { { asset(507765000), 10 } },
	fall = { { asset(507767968), 10 } },
	climb = { { asset(507765644), 10 } },
	sit = { { asset(2506281703), 10 } },
	swim = { { asset(507784897), 10 } },
	swimidle = { { asset(507785072), 10 } },
	toolnone = { { asset(507768375), 10 } },
}

-- what Bloxy's "2008 FE" is made of
local BUNDLE_2008 = 154908634122051 -- jump, fall, climb, swim
local CATALOG_2008 = { sit = 12520993168, idle = 107407916979702, walk = 103979922296239 }

local function copySet(set)
	local out = {}
	for name, list in pairs(set) do
		out[name] = {}
		for i, e in ipairs(list) do out[name][i] = { e[1], e[2] } end
	end
	return out
end

-- the animations inside a catalog item: { state = { { id, weight }, ... } }
local readCache = {}
local function readCatalog(id)
	if readCache[id] then return readCache[id] end
	local found = {}
	local ok, objects = pcall(function() return game:GetObjects(asset(id)) end)
	if ok and type(objects) == "table" then
		for _, root in ipairs(objects) do
			local list = { root }
			for _, d in ipairs(root:GetDescendants()) do table.insert(list, d) end
			for _, d in ipairs(list) do
				if d:IsA("Animation") and d.AnimationId ~= "" then
					local state = d.Parent and d.Parent ~= root.Parent and string.lower(d.Parent.Name) or "_"
					if d == root then state = "_" end
					local weight = 10
					local w = d:FindFirstChild("Weight")
					if w and w:IsA("NumberValue") then weight = w.Value end
					found[state] = found[state] or {}
					table.insert(found[state], { d.AnimationId, weight })
					found._any = found._any or {}
					table.insert(found._any, { d.AnimationId, weight })
				end
			end
		end
	end
	readCache[id] = found
	return found
end

local function resolve2008()
	local set = copySet(OLD)
	local got = {}
	if not game.GetObjects then
		warn("[R15 Old Animations] this executor can't read catalog items (GetObjects): the old R15 animations instead")
		return set
	end
	-- the bundle's jump / fall / climb / swim
	local ok, details = pcall(function() return AssetService:GetBundleDetailsAsync(BUNDLE_2008) end)
	if ok and type(details) == "table" and type(details.Items) == "table" then
		for _, item in ipairs(details.Items) do
			if item.Type == "Asset" then
				local found = readCatalog(item.Id)
				for _, state in ipairs({ "jump", "fall", "climb", "swim", "swimidle" }) do
					if found[state] then set[state] = found[state] got[state] = true end
				end
			end
		end
	end
	-- the idle, walk (also the run) and sit
	for state, id in pairs(CATALOG_2008) do
		local found = readCatalog(id)
		local list = found[state] or found._any
		if list then
			set[state] = list
			got[state] = true
			if state == "walk" then set.run = list got.run = true end
		end
	end
	local names = {}
	for state in pairs(got) do table.insert(names, state) end
	table.sort(names)
	print("[R15 Old Animations] 2008: read " .. (#names > 0 and table.concat(names, ", ") or "nothing")
		.. " (the rest are the old R15 ones)")
	return set
end

----------------------------------------------------------------------------------------------------
-- OUR ANIMATE (the 2016 - 2017 R15 one)
----------------------------------------------------------------------------------------------------
local running = false
local mode = nil
local generation = 0
local conns = {}
local charConns = {}
local animSet = nil

local function connect(list, signal, fn)
	local c = signal:Connect(fn)
	table.insert(list, c)
	return c
end
local function disconnect(list)
	for _, c in ipairs(list) do pcall(function() c:Disconnect() end) end
	table.clear(list)
end

local current = nil -- { name, track, instance }
local toolTrack = nil
local stopCharacter = nil

local function runCharacter(char)
	if stopCharacter then stopCharacter() end
	local myGen = generation
	local humanoid = char:WaitForChild("Humanoid", 10)
	if not humanoid or not running or myGen ~= generation then return end
	if humanoid.RigType ~= Enum.HumanoidRigType.R15 then return end
	local animator = humanoid:FindFirstChildOfClass("Animator")
	if not animator then
		animator = Instance.new("Animator")
		animator.Parent = humanoid
	end

	-- the game's Animate off while ours runs (and kept off: Bloxy's own script turns it back on at a respawn)
	local animate = char:FindFirstChild("Animate") or char:WaitForChild("Animate", 3)
	local function keepOff()
		if animate and running and myGen == generation then
			pcall(function() animate.Disabled = true end)
		end
	end
	keepOff()
	if animate then
		connect(charConns, animate:GetPropertyChangedSignal("Disabled"), function()
			if not animate.Disabled then task.defer(keepOff) end
		end)
	end
	for _, t in ipairs(animator:GetPlayingAnimationTracks()) do pcall(function() t:Stop(0) end) end

	-- the Animation objects
	local anims = {}
	for name, list in pairs(animSet) do
		anims[name] = { total = 0 }
		for _, e in ipairs(list) do
			local a = Instance.new("Animation")
			a.Name = name
			a.AnimationId = e[1]
			table.insert(anims[name], { anim = a, weight = e[2] })
			anims[name].total = anims[name].total + e[2]
		end
	end
	local trackCache = {}
	local function trackFor(a)
		local t = trackCache[a]
		if not t then
			local ok, res = pcall(function() return animator:LoadAnimation(a) end)
			if not ok then return nil end
			t = res
			t.Priority = Enum.AnimationPriority.Core
			trackCache[a] = t
		end
		return t
	end
	local function pick(name)
		local set = anims[name]
		if not set or #set == 0 then return nil end
		local roll = math.random() * set.total
		for _, e in ipairs(set) do
			roll = roll - e.weight
			if roll <= 0 then return e.anim end
		end
		return set[#set].anim
	end

	local loopConn = nil
	local function play(name, fade, speed)
		if current and current.name == name and current.track and current.track.IsPlaying then
			if speed then pcall(function() current.track:AdjustSpeed(speed) end) end
			return
		end
		local a = pick(name)
		if not a then return end
		local track = trackFor(a)
		if not track then return end
		if current and current.track and current.track ~= track then pcall(function() current.track:Stop(fade) end) end
		if loopConn then loopConn:Disconnect() loopConn = nil end
		pcall(function() track:Play(fade) end)
		if speed then pcall(function() track:AdjustSpeed(speed) end) end
		current = { name = name, track = track }
		-- (an idle with more than one animation picks again each time one ends, as the old Animate did)
		if name == "idle" and #anims.idle > 1 then
			loopConn = track.DidLoop:Connect(function()
				if not current or current.name ~= "idle" then return end
				local nextAnim = pick("idle")
				local nextTrack = nextAnim and trackFor(nextAnim)
				if nextTrack and nextTrack ~= current.track then
					pcall(function() current.track:Stop(0.15) end)
					pcall(function() nextTrack:Play(0.15) end)
					current.track = nextTrack
				end
			end)
		end
	end
	local function stopCurrent(fade)
		if current and current.track then pcall(function() current.track:Stop(fade or 0.1) end) end
		current = nil
	end

	local pose = "Standing"
	local jumpTime = 0
	connect(charConns, humanoid.Running, function(speed)
		if pose == "Jumping" and jumpTime > 0 then return end
		if speed > 0.5 then
			if speed > 17 and anims.run then
				play("run", 0.2, speed / 16)
			else
				play("walk", 0.2, speed / 16)
			end
			pose = "Running"
		else
			play("idle", 0.2)
			pose = "Standing"
		end
	end)
	connect(charConns, humanoid.Jumping, function(active)
		if not active then return end
		play("jump", 0.1)
		jumpTime = 0.31
		pose = "Jumping"
	end)
	connect(charConns, humanoid.FreeFalling, function(active)
		if not active then return end
		if jumpTime <= 0 then play("fall", 0.3) end
		pose = "FreeFall"
	end)
	connect(charConns, humanoid.Climbing, function(speed)
		play("climb", 0.1, speed / 5)
		pose = "Climbing"
	end)
	connect(charConns, humanoid.Seated, function(active)
		if active then play("sit", 0.5) pose = "Seated" end
	end)
	connect(charConns, humanoid.Swimming, function(speed)
		if speed > 1 then play("swim", 0.4, speed / 10) else play("swimidle", 0.4) end
		pose = "Swimming"
	end)
	connect(charConns, humanoid.GettingUp, function() pose = "GettingUp" end)
	connect(charConns, humanoid.FallingDown, function() pose = "FallingDown" end)
	connect(charConns, humanoid.PlatformStanding, function() pose = "PlatformStanding" stopCurrent(0.1) end)
	connect(charConns, humanoid.Died, function() pose = "Dead" stopCurrent(0.1) end)
	connect(charConns, humanoid.StateChanged, function(_, new)
		if new == Enum.HumanoidStateType.Landed or new == Enum.HumanoidStateType.Running then
			jumpTime = 0
			if humanoid.MoveDirection.Magnitude < 0.1 then
				play("idle", 0.2)
				pose = "Standing"
			end
		end
	end)

	-- holding a tool: the arm out (the old "toolnone")
	local function toolHeld()
		for _, c in ipairs(char:GetChildren()) do
			if c:IsA("Tool") and c:FindFirstChild("Handle") then return true end
		end
		return false
	end
	local toolAnim = anims.toolnone and anims.toolnone[1] and anims.toolnone[1].anim
	local function updateTool()
		if not toolAnim then return end
		if toolHeld() and pose ~= "Seated" and pose ~= "Dead" then
			if not toolTrack then
				local ok, t = pcall(function() return animator:LoadAnimation(toolAnim) end)
				if ok and t then
					toolTrack = t
					t.Priority = Enum.AnimationPriority.Idle
					t.Looped = true
					pcall(function() t:Play(0.1) end)
				end
			end
		elseif toolTrack then
			pcall(function() toolTrack:Stop(0.1) end)
			toolTrack = nil
		end
	end
	connect(charConns, char.ChildAdded, function() task.defer(updateTool) end)
	connect(charConns, char.ChildRemoved, function() task.defer(updateTool) end)

	connect(charConns, RunService.Heartbeat, function(dt)
		if jumpTime > 0 then
			jumpTime = jumpTime - dt
			if jumpTime <= 0 and pose == "Jumping" then
				play("fall", 0.3)
				pose = "FreeFall"
			end
		end
		-- (Modern R6 picked meanwhile: that one plays, ours stops)
		local modern = Env.ModernR6Animation
		if type(modern) == "table" and type(modern.IsRunning) == "function" then
			local okM, on = pcall(modern.IsRunning)
			if okM and on then task.defer(function() if Env.R15OldAnimations then Env.R15OldAnimations.Stop() end end) end
		end
	end)

	play("idle", 0.1)
	updateTool()

	stopCharacter = function()
		disconnect(charConns)
		if loopConn then loopConn:Disconnect() loopConn = nil end
		stopCurrent(0.1)
		if toolTrack then pcall(function() toolTrack:Stop(0.1) end) toolTrack = nil end
		for _, t in pairs(trackCache) do pcall(function() t:Stop(0) t:Destroy() end) end
		trackCache = {}
		stopCharacter = nil
	end
end

local api = {}
function api.Start(which)
	which = (which == "2008") and "2008" or "old"
	api.Stop()
	running = true
	mode = which
	generation = generation + 1
	local myGen = generation
	task.spawn(function()
		local set = (which == "2008") and resolve2008() or copySet(OLD)
		if not running or myGen ~= generation then return end
		animSet = set
		if LocalPlayer.Character then task.spawn(runCharacter, LocalPlayer.Character) end
		connect(conns, LocalPlayer.CharacterAdded, function(char)
			task.wait(0.3)
			if running and myGen == generation then runCharacter(char) end
		end)
		print("[R15 Old Animations] " .. (which == "2008" and "2008" or "old R15") .. " animations on (our own Animate; the game's is off)")
	end)
end
function api.Stop()
	if not running then return end
	running = false
	generation = generation + 1
	disconnect(conns)
	if stopCharacter then stopCharacter() end
	-- the game's Animate back
	local char = LocalPlayer.Character
	local animate = char and char:FindFirstChild("Animate")
	if animate then pcall(function() animate.Disabled = false end) end
	print("[R15 Old Animations] off")
end
function api.IsRunning() return running end
function api.Mode() return mode end
Env.R15OldAnimations = api
