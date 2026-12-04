-- Old Sounds: the classic character sounds on your own character, on their own.
--   loadstring(game:HttpGet("https://raw.githubusercontent.com/eloredo413-hue/Addtion-Scripts/main/Old%20Sounds.lua"))()
-- The same sounds as the old avatar's (Hammer stuff 2.lua): the minifig footsteps while walking, the button click on
-- jumping, the falling whistle, splat on falling down, hit on getting up; and the classic oof when you die (the
-- loader's oof). Roblox's own character sounds are taken out. Run again to restart; getgenv().BPOldSoundsCleanup()
-- turns it off.

local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local SoundService = game:GetService("SoundService")
local ContentProvider = game:GetService("ContentProvider")

local env = (getgenv and getgenv()) or _G
if type(env.BPOldSoundsCleanup) == "function" then pcall(env.BPOldSoundsCleanup) end

local player = Players.LocalPlayer
local OOF = "rbxassetid://79348298352567" -- (Roblox's "Official OOF Sound Effect")
local OOF_FALLBACK = "rbxasset://sounds/uuhhh.mp3"

local conns = {}
local made = {}
local function keep(c) table.insert(conns, c) return c end

-- the oof, loaded ahead (a sound not loaded yet when you die plays nothing)
local oof = Instance.new("Sound")
oof.Name = "BPOldSoundsOof"
oof.SoundId = OOF
oof.Volume = 0.65
oof.Parent = SoundService
table.insert(made, oof)
task.spawn(function()
	pcall(function() ContentProvider:PreloadAsync({ oof }) end)
	task.wait(4)
	if not oof.IsLoaded then oof.SoundId = OOF_FALLBACK end
end)

local function setup(character)
	local humanoid = character:WaitForChild("Humanoid", 10)
	local root = character:WaitForChild("HumanoidRootPart", 10)
	if not (humanoid and root) then return end

	-- Roblox's own sounds out (its RbxCharacterSounds script, and the sounds it puts in the root part)
	local function removeDefault(inst)
		if inst.Name == "RbxCharacterSounds" then
			pcall(function() inst:Destroy() end)
		elseif inst:IsA("Sound") and inst.Parent == root and string.sub(inst.Name, 1, 9) ~= "OldSound_" then
			pcall(function() inst.Volume = 0 inst:Stop() end)
		end
	end
	for _, d in ipairs(character:GetChildren()) do removeDefault(d) end
	for _, d in ipairs(root:GetChildren()) do removeDefault(d) end
	keep(character.ChildAdded:Connect(removeDefault))
	keep(root.ChildAdded:Connect(removeDefault))

	local ids = {
		FallingDown = "rbxasset://sounds/splat.wav",
		FreeFall = "rbxassetid://12222200",
		GettingUp = "rbxasset://sounds/hit.wav",
		Running = "rbxasset://sounds/bfsl-minifigfoots1.mp3",
		Jumping = "rbxasset://sounds/button.wav",
	}
	local sounds = {}
	for name, id in pairs(ids) do
		local s = Instance.new("Sound")
		s.Name = "OldSound_" .. name
		s.SoundId = id
		s.Volume = 1
		s.RollOffMinDistance = 10
		s.RollOffMaxDistance = 100
		s.Looped = (name == "Running")
		s.Parent = root
		sounds[name] = s
		table.insert(made, s)
	end

	keep(humanoid.FallingDown:Connect(function(on)
		if on then sounds.FallingDown.TimePosition = 0 sounds.FallingDown:Play() else sounds.FallingDown:Stop() end
	end))
	keep(humanoid.FreeFalling:Connect(function(on)
		if on then sounds.FreeFall.TimePosition = 0 sounds.FreeFall:Play() else sounds.FreeFall:Stop() end
	end))
	keep(humanoid.Jumping:Connect(function(on)
		if on == false then return end
		sounds.Jumping.TimePosition = 0
		sounds.Jumping:Play()
		task.delay(0.15, function() if sounds.Jumping.IsPlaying then sounds.Jumping:Stop() end end)
	end))
	keep(humanoid.GettingUp:Connect(function()
		sounds.GettingUp.TimePosition = 0
		sounds.GettingUp:Play()
	end))
	keep(RunService.Heartbeat:Connect(function()
		if not character.Parent or humanoid.Health <= 0 then
			if sounds.Running.IsPlaying then sounds.Running:Stop() end
			return
		end
		local speed = (root.AssemblyLinearVelocity * Vector3.new(1, 0, 1)).Magnitude
		local walking = humanoid:GetState() == Enum.HumanoidStateType.Running and speed > 0.5
		if walking and not sounds.Running.IsPlaying then
			sounds.Running:Play()
		elseif not walking and sounds.Running.IsPlaying then
			sounds.Running:Stop()
		end
	end))

	-- the oof, played from the SoundService (still heard when the game removes the character at once)
	local played = false
	local function died()
		if played then return end
		played = true
		for _, s in pairs(sounds) do pcall(function() s:Stop() end) end
		pcall(function()
			local s = oof:Clone()
			if not oof.IsLoaded then s.SoundId = OOF_FALLBACK end
			s.Parent = SoundService
			s:Play()
			game:GetService("Debris"):AddItem(s, 5)
		end)
	end
	keep(humanoid.Died:Connect(died))
	keep(humanoid.HealthChanged:Connect(function(h) if h <= 0 then died() end end))
end

if player.Character then task.spawn(setup, player.Character) end
keep(player.CharacterAdded:Connect(setup))

env.BPOldSoundsCleanup = function()
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	table.clear(conns)
	for _, s in ipairs(made) do pcall(function() s:Destroy() end) end
	table.clear(made)
	env.BPOldSoundsCleanup = nil
end

print("[Old Sounds] Loaded.")
