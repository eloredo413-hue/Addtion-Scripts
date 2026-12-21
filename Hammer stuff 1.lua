-- Hammer stuff 1 (Addtion-Scripts copy of the gist): adds a "sky & world" category title above its options.
-- [[ BLOXY PARADOX
-- SKYBOX + LIGHTING + PLASTIC + 2009 MATERIALS
-- + LEGACY MATERIALS + SHADOWS + DESTROY GUI ADDON
-- Materials dropdown: smooth plastic / plastic / 2009 / legacy
-- Full executor-compatible replacement
-- ]]

task.spawn(function()

	------------------------------------------------------------
	-- SERVICES
	------------------------------------------------------------
	local HttpService = game:GetService("HttpService")
	local Lighting = game:GetService("Lighting")
	local Workspace = game:GetService("Workspace")
	local Players = game:GetService("Players")
	local SoundService = game:GetService("SoundService")
	local MaterialService = game:GetService("MaterialService")
	local ContentProvider = game:GetService("ContentProvider")

	local LocalPlayer = Players.LocalPlayer

	if not LocalPlayer then
		warn("[Bloxy Paradox] LocalPlayer not available.")
		return
	end

	------------------------------------------------------------
	-- CONFIG
	------------------------------------------------------------
	local CONFIG_FILE = "BloxyParadoxConfig.json"

	local SKYBOX_2008_ID = 8199641442
	local SUN_ID = 79910545334172
	local MOON_ID = 5189246322
	local SKYBOX_2013_ID = 13530763931

	-- (Addtion-Scripts) the 2009 skybox: null_plainsky, Roblox's sky from 2009 to 2013. Its six faces as
	-- uploaded in 2013 (checked: the same pictures) first; then Roblox's own game files; then null_plainsky
	-- skies from the library.
	local NULL_PLAINSKY_IMAGES = {
		SkyboxBk = "rbxassetid://133506631",
		SkyboxDn = "rbxassetid://133506641",
		SkyboxFt = "rbxassetid://133506661",
		SkyboxLf = "rbxassetid://133506696",
		SkyboxRt = "rbxassetid://133506708",
		SkyboxUp = "rbxassetid://133506718",
	}
	local NULL_PLAINSKY_FILES = {
		SkyboxBk = "rbxasset://sky/null_plainsky512_bk.jpg",
		SkyboxDn = "rbxasset://sky/null_plainsky512_dn.jpg",
		SkyboxFt = "rbxasset://sky/null_plainsky512_ft.jpg",
		SkyboxLf = "rbxasset://sky/null_plainsky512_lf.jpg",
		SkyboxRt = "rbxasset://sky/null_plainsky512_rt.jpg",
		SkyboxUp = "rbxasset://sky/null_plainsky512_up.jpg",
	}
	local NULL_PLAINSKY_MODELS = { 16040365306, 84637939397481, 13837212312 }
	-- the HD null_plainsky (a Sky made of it, from the store) is used first
	local NULL_PLAINSKY_HD = 83904767600086

	-- Original pack supplied in your script.
	local PACK_ID = "rbxassetid://14719371673"

	local SKYBOX_2008_DESC =
		"The Classic 2008 Skybox A Skybox Used from 2006 to 2011"

	------------------------------------------------------------
	-- LOAD CONFIG
	------------------------------------------------------------
	local config = {}

	if readfile and isfile and isfile(CONFIG_FILE) then
		pcall(function()
			local decoded = HttpService:JSONDecode(readfile(CONFIG_FILE))
			if type(decoded) == "table" then
				config = decoded
			end
		end)
	end

	if type(config) ~= "table" then
		config = {}
	end

	config.Choices = config.Choices or {}

	-- Hammer stuff 2 (and the base GUI) save to the same file, so
	-- re-read it before writing and only put in the keys this
	-- script changed. Otherwise each script would write back its
	-- old copy of the other's settings.
	local savedSnapshot = {}
	for key, value in pairs(config) do
		savedSnapshot[key] = value
	end

	local function readSavedConfig()
		if not (readfile and isfile) then
			return nil
		end
		local ok, decoded = pcall(function()
			if isfile(CONFIG_FILE) then
				return HttpService:JSONDecode(readfile(CONFIG_FILE))
			end
		end)
		return (ok and type(decoded) == "table") and decoded or nil
	end

	local function saveConfig()
		if not writefile then
			return
		end

		local latest = readSavedConfig() or {}
		for key, value in pairs(config) do
			if savedSnapshot[key] ~= value then
				latest[key] = value
			end
		end
		latest.Choices = latest.Choices or config.Choices or {}

		config = latest
		table.clear(savedSnapshot)
		for key, value in pairs(config) do
			savedSnapshot[key] = value
		end

		pcall(function()
			writefile(
				CONFIG_FILE,
				HttpService:JSONEncode(config)
			)
		end)
	end

	------------------------------------------------------------
	-- SAVED STATES
	------------------------------------------------------------
	local isSkybox2013Enabled =
		config.isSkybox2013Enabled == true

	local isSkybox2009Enabled =
		config.isSkybox2009Enabled == true

	local isRemoveLightingEnabled =
		config.isRemoveLightingEnabled == true

	local isSmoothPlasticEnabled =
		config.isSmoothPlasticEnabled == true

	local isPlasticEnabled =
		config.isPlasticEnabled == true

	local is2009MaterialsEnabled =
		config.is2009MaterialsEnabled == true

	local isLegacyMaterialsEnabled =
		config.isLegacyMaterialsEnabled == true

	local is2016MaterialsEnabled =
		config.is2016MaterialsEnabled == true

	-- (Addtion-Scripts) 2005 / 2006 / 2008 / 2010 materials: one year's old plastic at a time
	local ERA_PLASTIC_YEARS = { "2005", "2006", "2008", "2010" }
	local eraPlasticEnabled = {}
	for _, year in ipairs(ERA_PLASTIC_YEARS) do
		eraPlasticEnabled[year] = config["is" .. year .. "MaterialsEnabled"] == true
	end
	-- the year whose plastic is on (nil when none is)
	local function anyEraPlasticOn()
		for _, year in ipairs(ERA_PLASTIC_YEARS) do
			if eraPlasticEnabled[year] then return year end
		end
		return nil
	end

	local isNoShadowsEnabled =
		config.isNoShadowsEnabled == true

	------------------------------------------------------------
	-- FIND GUI SAFELY
	------------------------------------------------------------
	local pg = LocalPlayer:FindFirstChildOfClass("PlayerGui")

	if not pg then
		pg = LocalPlayer:WaitForChild("PlayerGui", 15)
	end

	if not pg then
		warn("[Bloxy Paradox] PlayerGui was not found.")
		return
	end

	local sg = pg:FindFirstChild("BloxyParadoxProject", true)

	if not sg then
		sg = pg:WaitForChild("BloxyParadoxProject", 15)
	end

	if not sg then
		warn("[Bloxy Paradox] BloxyParadoxProject was not found.")
		return
	end

	local hammerPanel =
		sg:FindFirstChild("HammerBigPanel", true)

	if not hammerPanel then
		warn("[Bloxy Paradox] HammerBigPanel was not found.")
		return
	end

	local skyboxContainer2008 =
		hammerPanel:FindFirstChild("SkyboxContainer", true)

	local skyboxCheckbox2008

	if skyboxContainer2008 then
		skyboxCheckbox2008 =
			skyboxContainer2008:FindFirstChild(
				"SkyboxCheckbox",
				true
			)
	end

	if not skyboxCheckbox2008 then
		warn("[Bloxy Paradox] 2008 Skybox checkbox was not found.")
	end

	------------------------------------------------------------
	-- CLICK SOUND
	------------------------------------------------------------
	local clickSfx = Instance.new("Sound")
	clickSfx.Name = "BPAddonClickSound"
	clickSfx.SoundId = "rbxassetid://12221967"
	clickSfx.Volume = 0.6
	clickSfx.Parent = SoundService

	local function playClick()
		pcall(function()
			clickSfx:Stop()
			clickSfx:Play()
		end)
	end

	------------------------------------------------------------
	-- FONT
	------------------------------------------------------------
	local fontBold

	pcall(function()
		fontBold = Font.new(
			"rbxasset://fonts/families/Arial.json",
			Enum.FontWeight.Bold,
			Enum.FontStyle.Normal
		)
	end)

	------------------------------------------------------------
	-- CACHE ORIGINAL SKY
	------------------------------------------------------------
	local originalSky = nil

	-- (Addtion-Scripts) the game's own sky, not one of ours: after a rejoin Bloxy has already put its saved 2008 sky
	-- up when this runs, so that was kept as "the original" and unticking 2008 put the 2008 sky straight back. The
	-- loader keeps the sky from before Bloxy started (getgenv().BP_OriginalSky, false for none); without it, a sky
	-- that is there while a skybox box is saved ticked (or one we made) is not taken, and unticking leaves Roblox's
	-- default sky.
	do
		local genv = (getgenv and getgenv()) or {}
		local kept = genv.BP_OriginalSky
		if kept ~= nil then
			if kept then originalSky = kept:Clone() end
		else
			local skyTicked = config.isSkyboxEnabled == true or config.isSkybox2013Enabled == true
				or config.isSkybox2009Enabled == true
			for _, child in ipairs(Lighting:GetChildren()) do
				if child:IsA("Sky") then
					if not skyTicked and not child:GetAttribute("BPSky") then
						originalSky = child:Clone()
					end
					break
				end
			end
			pcall(function() genv.BP_OriginalSky = (originalSky and originalSky:Clone()) or false end)
		end
	end

	print(
		"[Bloxy Paradox] Original sky cached:",
		originalSky ~= nil
	)

	------------------------------------------------------------
	-- INFO PANEL
	------------------------------------------------------------
	local infoPanel =
		sg:FindFirstChild("SkipInfoPanel", true)

	if infoPanel then
		pcall(function()
			infoPanel.Parent = sg
			infoPanel.ZIndex = 500
			infoPanel.Visible = false
			infoPanel.AnchorPoint = Vector2.new(0, 0.5)
			infoPanel.Position = UDim2.new(0, 20, 0.5, 0)
			infoPanel.Size = UDim2.new(0, 360, 0, 200)
		end)
	end

	------------------------------------------------------------
	-- INFO TEXT
	------------------------------------------------------------
	local infoText

	if infoPanel then
		infoText =
			infoPanel:FindFirstChild("InfoText", true)
	end

	------------------------------------------------------------
	-- OVERRIDE 2008 DESCRIPTION
	------------------------------------------------------------
	if infoText then

		task.spawn(function()

			local oldText = infoText.Text

			while infoPanel
				and infoPanel.Parent
				and sg
				and sg.Parent do

				task.wait(0.05)

				local current = infoText.Text or ""

				if current ~= oldText then

					oldText = current

					local lower =
						string.lower(current)

					if lower:find(
						"2008 skybox",
						1,
						true
					)
					or lower:find(
						"to rejoin",
						1,
						true
					)
					then

						infoText.Text =
							SKYBOX_2008_DESC

						local len =
							#SKYBOX_2008_DESC

						if len <= 50 then
							infoText.TextSize = 18
						elseif len >= 250 then
							infoText.TextSize = 12
						else
							infoText.TextSize =
								math.floor(
									18 -
									((len - 50) / 200) * 6
								)
						end

						oldText =
							SKYBOX_2008_DESC
					end
				end
			end
		end)
	end

	------------------------------------------------------------
	-- MAKE HAMMER PANEL SCROLLABLE
	------------------------------------------------------------
	local originalHammerPanel = hammerPanel

	local isFrame =
		hammerPanel:IsA("Frame")
		or hammerPanel:IsA("ScrollingFrame")

	if isFrame then

		pcall(function()
			hammerPanel.ClipsDescendants = true
		end)

		local oldScroller =
			hammerPanel:FindFirstChild(
				"BPAddonScroller"
			)

		if oldScroller then
			-- Running this again: put the panel's own rows back
			-- first, or they would be destroyed with the old
			-- scroller. Our rows (and the other addon's) are
			-- rebuilt, so those go with it.
			for _, child in ipairs(oldScroller:GetChildren()) do
				if child:GetAttribute("BPBaseChild") then
					local baseY = child:GetAttribute("BPBaseY")
					if baseY then
						local p = child.Position
						child.Position = UDim2.new(p.X.Scale, p.X.Offset, p.Y.Scale, baseY)
					end
					child.Parent = hammerPanel
				end
			end
			oldScroller:Destroy()
		end

		local scroller =
			Instance.new("ScrollingFrame")

		scroller.Name = "BPAddonScroller"
		scroller.Size = UDim2.new(1, 0, 1, 0)
		scroller.Position = UDim2.new(0, 0, 0, 0)
		scroller.BackgroundTransparency = 1
		scroller.BorderSizePixel = 0
		scroller.CanvasSize = UDim2.new(0, 0, 0, 0)
		scroller.AutomaticCanvasSize =
			Enum.AutomaticSize.Y
		scroller.ScrollBarThickness = 4
		scroller.ScrollBarImageColor3 =
			Color3.fromRGB(150, 150, 150)
		scroller.ZIndex = 90
		-- (Addtion-Scripts) smoother scrolling: up and down only (a finger moving a little sideways
		-- made it wobble), a soft bounce at the ends like a phone's own lists, and the bar over the
		-- rows instead of narrowing them
		pcall(function()
			scroller.ScrollingDirection = Enum.ScrollingDirection.Y
			scroller.ElasticBehavior = Enum.ElasticBehavior.Always
			scroller.VerticalScrollBarInset = Enum.ScrollBarInset.None
		end)
		scroller.Parent = hammerPanel

		-- (Addtion-Scripts) momentum: let go while sliding and the panel keeps gliding for a moment,
		-- slowing down to a stop, like a phone's own lists. Where Roblox's own scrolling already glides
		-- (the panel keeps moving by itself after the finger is up) this stays out of the way. A new
		-- touch stops the glide.
		do
			local UserInputService = game:GetService("UserInputService")
			local RunService = game:GetService("RunService")
			local MIN_SPEED = 120   -- pixels a second: slower than this, no glide
			local STOP_SPEED = 15
			local SLOW_DOWN = 0.95  -- speed kept each frame (at 60 frames a second)
			local held = nil        -- the touch (or mouse button) holding the panel
			local samples = {}      -- where the panel was scrolled to while held: { time, y }
			local sampler, glide = nil, nil

			local function stopGlide()
				if glide then glide:Disconnect() glide = nil end
			end
			local function over(position)
				if not scroller.Parent or not scroller.Visible then return false end
				local p, a = scroller.AbsolutePosition, scroller.AbsoluteSize
				return position.X >= p.X and position.X <= p.X + a.X and position.Y >= p.Y and position.Y <= p.Y + a.Y
			end
			local function isPointer(input)
				return input.UserInputType == Enum.UserInputType.Touch
					or input.UserInputType == Enum.UserInputType.MouseButton1
			end

			UserInputService.InputBegan:Connect(function(input)
				if not isPointer(input) or not over(input.Position) then return end
				stopGlide()
				held = input
				table.clear(samples)
				if sampler then sampler:Disconnect() end
				sampler = RunService.RenderStepped:Connect(function()
					table.insert(samples, { os.clock(), scroller.CanvasPosition.Y })
					if #samples > 12 then table.remove(samples, 1) end
				end)
			end)

			UserInputService.InputEnded:Connect(function(input)
				if not held then return end
				local same = input == held
					or (input.UserInputType == Enum.UserInputType.MouseButton1
						and held.UserInputType == Enum.UserInputType.MouseButton1)
				if not same then return end
				held = nil
				if sampler then sampler:Disconnect() sampler = nil end

				-- how fast it was sliding over the last tenth of a second
				local last = samples[#samples]
				if not last then return end
				local first = last
				for i = #samples, 1, -1 do
					if last[1] - samples[i][1] <= 0.1 then first = samples[i] else break end
				end
				local span = last[1] - first[1]
				if span <= 0 then return end
				local speed = (last[2] - first[2]) / span
				if math.abs(speed) < MIN_SPEED then return end

				task.spawn(function()
					-- Roblox's own glide already going: leave it to that
					local y0 = scroller.CanvasPosition.Y
					RunService.RenderStepped:Wait()
					RunService.RenderStepped:Wait()
					if held or math.abs(scroller.CanvasPosition.Y - y0) > 0.5 then return end
					stopGlide()
					glide = RunService.RenderStepped:Connect(function(dt)
						dt = math.min(dt, 0.05)
						speed = speed * (SLOW_DOWN ^ (dt * 60))
						local most = math.max(0, scroller.AbsoluteCanvasSize.Y - scroller.AbsoluteWindowSize.Y)
						local y = scroller.CanvasPosition.Y + speed * dt
						if y <= 0 then
							y, speed = 0, 0
						elseif y >= most then
							y, speed = most, 0
						end
						scroller.CanvasPosition = Vector2.new(scroller.CanvasPosition.X, y)
						if math.abs(speed) < STOP_SPEED then stopGlide() end
					end)
				end)
			end)
		end

		for _, child in ipairs(hammerPanel:GetChildren()) do

			if child ~= scroller
				and child.Name ~= "SkipInfoPanel"
				and (
					child:IsA("Frame")
					or child:IsA("TextLabel")
					or child:IsA("TextButton")
				)
			then
				-- Remember it's the panel's own row (and where it
				-- was) so a second run can hand it back.
				child:SetAttribute("BPBaseChild", true)
				child:SetAttribute("BPBaseY", child.Position.Y.Offset)
				child.Parent = scroller
			end
		end

		hammerPanel = scroller
	end

	------------------------------------------------------------
	-- SKYBOX HELPERS
	------------------------------------------------------------
	local function clearSkies()

		for _, child in ipairs(
			Lighting:GetChildren()
		) do

			if child:IsA("Sky") then
				pcall(function()
					child:Destroy()
				end)
			end
		end
	end

	local function restoreOriginalSky()

		clearSkies()

		if originalSky then

			pcall(function()
				originalSky:Clone().Parent =
					Lighting
			end)

			print(
				"[Bloxy Paradox] Original sky restored."
			)

		else

			print(
				"[Bloxy Paradox] No original sky cached."
			)
		end
	end

	local function resolveTex(id)

		local result = nil

		pcall(function()

			local objects =
				game:GetObjects(
					"rbxassetid://" .. tostring(id)
				)

			for _, object in ipairs(objects) do

				if object:IsA("Decal")
					or object:IsA("Texture")
				then
					result = object.Texture
					return
				end

				for _, descendant in ipairs(
					object:GetDescendants()
				) do

					if descendant:IsA("Decal")
						or descendant:IsA("Texture")
					then
						result =
							descendant.Texture
						return
					end
				end
			end
		end)

		return result
			or ("rbxassetid://" .. tostring(id))
	end

	------------------------------------------------------------
	-- 2008 SKYBOX
	------------------------------------------------------------
	local function apply2008()

		clearSkies()

		local success =
			pcall(function()

				local sky = nil

				local objects =
					game:GetObjects(
						"rbxassetid://" ..
						tostring(SKYBOX_2008_ID)
					)

				for _, object in ipairs(objects) do

					if object:IsA("Sky") then
						sky = object
						break
					end

					local found =
						object:FindFirstChildWhichIsA(
							"Sky",
							true
						)

					if found then
						sky = found
						break
					end
				end

				if sky then

					pcall(function() sky:SetAttribute("BPSky", true) end)
					sky.Parent = Lighting

					pcall(function()
						sky.SunTextureId =
							resolveTex(SUN_ID)

						sky.MoonTextureId =
							resolveTex(MOON_ID)

						sky.SunAngularSize = 21
						sky.MoonAngularSize = 11
					end)

				else
					warn(
						"[Bloxy Paradox] 2008 sky asset did not contain a Sky."
					)
				end
			end)

		if success then
			print("[Bloxy Paradox] 2008 Skybox applied.")
		end
	end

	------------------------------------------------------------
	-- 2013 SKYBOX
	------------------------------------------------------------
	local function apply2013()

		clearSkies()

		local success =
			pcall(function()

				local objects =
					game:GetObjects(
						"rbxassetid://" ..
						tostring(SKYBOX_2013_ID)
					)

				for _, object in ipairs(objects) do

					if object:IsA("Sky") then
						pcall(function() object:SetAttribute("BPSky", true) end)
						object.Parent = Lighting
						return
					end

					local found =
						object:FindFirstChildWhichIsA(
							"Sky",
							true
						)

					if found then
						pcall(function() found:SetAttribute("BPSky", true) end)
						found.Parent = Lighting
						return
					end
				end
			end)

		if success then
			print("[Bloxy Paradox] 2013 Skybox applied.")
		else
			warn("[Bloxy Paradox] 2013 Skybox failed.")
		end
	end

	------------------------------------------------------------
	-- 2009 SKYBOX (Addtion-Scripts): null_plainsky (2009 - 2013)
	------------------------------------------------------------
	local function applySkybox2009()

		clearSkies()

		-- the HD null_plainsky sky first
		local hd = nil
		pcall(function()
			for _, object in ipairs(game:GetObjects("rbxassetid://" .. tostring(NULL_PLAINSKY_HD))) do
				hd = object:IsA("Sky") and object or object:FindFirstChildWhichIsA("Sky", true)
				if hd then break end
			end
		end)
		if hd then
			clearSkies()
			hd.Name = "NullPlainsky2009"
			pcall(function() hd:SetAttribute("BPSky", true) end)
			hd.Parent = Lighting
			print("[Bloxy Paradox] 2009 Skybox (null_plainsky HD) applied.")
			return
		end

		-- the six faces: the 2013 uploads, then Roblox's own game files
		for _, set in ipairs({ { NULL_PLAINSKY_IMAGES, "uploaded faces" }, { NULL_PLAINSKY_FILES, "game files" } }) do
			local sky = Instance.new("Sky")
			sky.Name = "NullPlainsky2009"
			for face, file in pairs(set[1]) do
				sky[face] = file
			end
			-- a face that doesn't load: this set is skipped (the sun and moon don't count)
			local faceIds = {}
			for _, file in pairs(set[1]) do faceIds[file] = true end
			local failed = false
			pcall(function()
				ContentProvider:PreloadAsync({ sky }, function(contentId, status)
					if status ~= Enum.AssetFetchStatus.Success and faceIds[tostring(contentId)] then
						failed = true
					end
				end)
			end)
			if not failed then
				clearSkies()
				pcall(function() sky:SetAttribute("BPSky", true) end)
				sky.Parent = Lighting
				print("[Bloxy Paradox] 2009 Skybox (null_plainsky, " .. set[2] .. ") applied.")
				return
			end
			pcall(function() sky:Destroy() end)
		end

		-- neither loaded: a null_plainsky sky from the library
		for _, id in ipairs(NULL_PLAINSKY_MODELS) do
			local found = nil
			pcall(function()
				for _, object in ipairs(game:GetObjects("rbxassetid://" .. tostring(id))) do
					found = object:IsA("Sky") and object or object:FindFirstChildWhichIsA("Sky", true)
					if found then break end
				end
			end)
			if found then
				clearSkies()
				pcall(function() found:SetAttribute("BPSky", true) end)
				found.Parent = Lighting
				print("[Bloxy Paradox] 2009 Skybox (null_plainsky, library copy " .. id .. ") applied.")
				return
			end
		end

		warn("[Bloxy Paradox] 2009 Skybox failed: null_plainsky couldn't be loaded.")
	end

	------------------------------------------------------------
	-- REMOVE LIGHTING
	------------------------------------------------------------
	local rlState = {
		active = false,
		lights = {},
		bright = nil,
		exp = nil,
		fx = {},
		conns = {}
	}

	local function hideLight(light)

		if not light:IsA("Light") then
			return
		end

		if not rlState.active then
			return
		end

		rlState.lights[light] = true

		pcall(function()
			light.Enabled = false
		end)
	end

	local function trackFx(effect)

		if not (
			effect:IsA("BloomEffect")
			or effect:IsA("ColorCorrectionEffect")
			or effect:IsA("SunRaysEffect")
		) then
			return
		end

		if rlState.fx[effect] == nil then
			rlState.fx[effect] =
				effect.Enabled
		end

		pcall(function()
			effect.Enabled = false
		end)
	end

	local function applyRemoveLighting()

		if rlState.active then
			return
		end

		rlState.active = true

		rlState.bright =
			Lighting.Brightness

		rlState.exp =
			Lighting.ExposureCompensation

		local sliced = 0
		for _, object in ipairs(
			Workspace:GetDescendants()
		) do
			sliced = sliced + 1
			if sliced % 250 == 0 then task.wait() end -- (Addtion-Scripts: a slice a frame)

			if object:IsA("Light") then
				hideLight(object)
			end
		end

		table.insert(
			rlState.conns,
			Workspace.DescendantAdded:Connect(
				function(object)

					if rlState.active
						and object:IsA("Light")
					then
						task.defer(function()
							hideLight(object)
						end)
					end
				end
			)
		)

		local function enforce()

			if not rlState.active then
				return
			end

			if Lighting.Brightness >
				rlState.bright
			then
				pcall(function()
					Lighting.Brightness =
						rlState.bright
				end)
			end

			if Lighting.ExposureCompensation >
				rlState.exp
			then
				pcall(function()
					Lighting.ExposureCompensation =
						rlState.exp
				end)
			end
		end

		table.insert(
			rlState.conns,
			Lighting:GetPropertyChangedSignal(
				"Brightness"
			):Connect(enforce)
		)

		table.insert(
			rlState.conns,
			Lighting:GetPropertyChangedSignal(
				"ExposureCompensation"
			):Connect(enforce)
		)

		for _, object in ipairs(
			Lighting:GetChildren()
		) do
			trackFx(object)
		end

		table.insert(
			rlState.conns,
			Lighting.ChildAdded:Connect(
				function(object)

					if rlState.active then
						task.defer(function()
							trackFx(object)
						end)
					end
				end
			)
		)

		print(
			"[Bloxy Paradox] Remove lighting ON."
		)
	end

	local function restoreLighting()

		if not rlState.active then
			return
		end

		rlState.active = false

		for _, connection in ipairs(
			rlState.conns
		) do
			pcall(function()
				connection:Disconnect()
			end)
		end

		rlState.conns = {}

		if rlState.bright ~= nil then
			pcall(function()
				Lighting.Brightness =
					rlState.bright
			end)
		end

		if rlState.exp ~= nil then
			pcall(function()
				Lighting.ExposureCompensation =
					rlState.exp
			end)
		end

		for light in pairs(
			rlState.lights
		) do

			if light
				and light.Parent
			then
				pcall(function()
					light.Enabled = true
				end)
			end
		end

		rlState.lights = {}

		for effect, state in pairs(
			rlState.fx
		) do

			if effect
				and effect.Parent
			then
				pcall(function()
					effect.Enabled = state
				end)
			end
		end

		rlState.fx = {}

		print(
			"[Bloxy Paradox] Lighting restored."
		)
	end

	------------------------------------------------------------
	-- SMOOTH PLASTIC
	------------------------------------------------------------
	local spState = {
		active = false,
		orig = {},
		conn = nil,
		known = setmetatable({}, {
			__mode = "k"
		})
	}

	for _, object in ipairs(
		Workspace:GetDescendants()
	) do

		if object:IsA("BasePart")
			and object.Material ==
				Enum.Material.Plastic
		then
			spState.known[object] = true
		end
	end

	local function toSmooth(part)

		-- Deferred calls can land after a restore; skip them.
		if not spState.active
			or not part:IsA("BasePart")
		then
			return
		end

		if part.Material ~=
			Enum.Material.Plastic
		then
			return
		end

		if spState.orig[part] == nil then
			spState.orig[part] =
				part.Material
		end

		pcall(function()
			part.Material =
				Enum.Material.SmoothPlastic
		end)
	end

	local function applySmooth()

		if spState.active then
			return
		end

		spState.active = true

		spState.conn =
			Workspace.DescendantAdded:Connect(
				function(object)

					if spState.active then
						task.defer(function()
							toSmooth(object)
						end)
					end
				end
			)

		local sliced = 0
		for _, object in ipairs(
			Workspace:GetDescendants()
		) do
			toSmooth(object)
			sliced = sliced + 1
			if sliced % 250 == 0 then task.wait() end -- (Addtion-Scripts: a slice a frame, not the whole map at once)
		end

		print(
			"[Bloxy Paradox] Smooth Plastic ON."
		)
	end

	local function restoreSmooth()

		if not spState.active then
			return
		end

		spState.active = false

		if spState.conn then
			pcall(function()
				spState.conn:Disconnect()
			end)
			spState.conn = nil
		end

		for part, material in pairs(
			spState.orig
		) do

			if part
				and part.Parent
			then
				pcall(function()
					part.Material = material
				end)
			end
		end

		spState.orig = {}

		print(
			"[Bloxy Paradox] Plastic restored."
		)
	end

	------------------------------------------------------------
	-- PLASTIC (EVERY MATERIAL -> SMOOTH PLASTIC)
	-- Smooth plastic only converts Plastic parts; this one
	-- converts everything. The two are mutually exclusive in
	-- the materials dropdown so their restores never collide.
	------------------------------------------------------------
	local plState = {
		active = false,
		orig = {},
		conn = nil
	}

	local function toPlastic(part)

		if not plState.active
			or not part:IsA("BasePart")
			or part:IsA("Terrain")
		then
			return
		end

		if part.Material ==
			Enum.Material.SmoothPlastic
		then
			return
		end

		if plState.orig[part] == nil then
			plState.orig[part] =
				part.Material
		end

		pcall(function()
			part.Material =
				Enum.Material.SmoothPlastic
		end)
	end

	local function applyPlastic()

		if plState.active then
			return
		end

		plState.active = true

		plState.conn =
			Workspace.DescendantAdded:Connect(
				function(object)

					if plState.active then
						task.defer(function()
							toPlastic(object)
						end)
					end
				end
			)

		local sliced = 0
		for _, object in ipairs(
			Workspace:GetDescendants()
		) do
			toPlastic(object)
			sliced = sliced + 1
			if sliced % 250 == 0 then task.wait() end -- (Addtion-Scripts: a slice a frame, not the whole map at once)
		end

		print(
			"[Bloxy Paradox] Plastic ON."
		)
	end

	local function restorePlastic()

		if not plState.active then
			return
		end

		plState.active = false

		if plState.conn then
			pcall(function()
				plState.conn:Disconnect()
			end)
			plState.conn = nil
		end

		for part, material in pairs(
			plState.orig
		) do

			if part
				and part.Parent
			then
				pcall(function()
					part.Material = material
				end)
			end
		end

		plState.orig = {}

		print(
			"[Bloxy Paradox] Original materials restored."
		)
	end

	------------------------------------------------------------
	-- 2009 MATERIALS
	------------------------------------------------------------
	local m09 = {
		active = false,
		variants = {},
		overrides = {},
		holder = nil,
		neonConn = nil
	}

	local function apply2009()

		if m09.active then
			return
		end

		m09.active = true

		--------------------------------------------------------
		-- Turn off newer materials where supported.
		--------------------------------------------------------
		pcall(function()
			MaterialService.Use2022Materials =
				false
		end)

		local textures = {}

		--------------------------------------------------------
		-- Load material pack.
		--------------------------------------------------------
		local ok, objects =
			pcall(function()
				return game:GetObjects(
					PACK_ID
				)
			end)

		if ok and objects then

			local holder =
				Instance.new("Folder")

			holder.Name =
				"BP2009PackHolder"

			holder.Parent =
				MaterialService

			m09.holder = holder

			local function scan(object)

				if object:IsA("MaterialVariant")
					and object.ColorMap ~= ""
				then

					local name =
						object.Name:lower()

					if name:find("wood")
						and not name:find("plank")
					then
						textures.Wood =
							object.ColorMap
					end

					if name:find("slate") then
						textures.Slate =
							object.ColorMap
					end

					if name:find("concrete") then
						textures.Concrete =
							object.ColorMap
					end

					if name:find("foil") then
						textures.Foil =
							object.ColorMap
					end

					if name:find("corroded")
						or name:find("rust")
					then
						textures.CorrodedMetal =
							object.ColorMap
					end

					if name:find("diamond") then
						textures.DiamondPlate =
							object.ColorMap
					end

					if name:find("grass") then
						textures.Grass =
							object.ColorMap
					end

					if name:find("ice") then
						textures.Ice =
							object.ColorMap
					end

					if name:find("marble") then
						textures.Marble =
							object.ColorMap
					end
				end
			end

			for _, object in ipairs(objects) do

				pcall(function()
					object.Parent = holder
				end)

				scan(object)

				for _, descendant in ipairs(
					object:GetDescendants()
				) do
					scan(descendant)
				end
			end
		end

		--------------------------------------------------------
		-- Texture table
		--------------------------------------------------------
		local T = {

			Plastic = "",

			Wood =
				textures.Wood
				or "rbxassetid://12811801",

			Slate =
				textures.Slate
				or "rbxassetid://63727552",

			Concrete =
				textures.Concrete
				or "rbxassetid://63727330",

			Foil =
				textures.Foil
				or "rbxassetid://63727402",

			CorrodedMetal =
				textures.CorrodedMetal
				or "rbxassetid://63727348",

			DiamondPlate =
				textures.DiamondPlate
				or "rbxassetid://63727376",

			Grass =
				textures.Grass
				or "rbxassetid://63727421",

			Ice =
				textures.Ice
				or "",

			Marble =
				textures.Marble
				or ""
		}

		--------------------------------------------------------
		-- Modern -> old material groups
		--------------------------------------------------------
		local MAP = {

			[T.Plastic] = {
				Enum.Material.Plastic,
				Enum.Material.SmoothPlastic,
				Enum.Material.Metal,
				Enum.Material.RoofShingles,
				Enum.Material.Neon,
				Enum.Material.Glass,
				Enum.Material.ForceField
			},

			[T.Wood] = {
				Enum.Material.Wood,
				Enum.Material.WoodPlanks
			},

			[T.Slate] = {
				Enum.Material.Slate,
				Enum.Material.Cobblestone,
				Enum.Material.Pebble,
				Enum.Material.Rock,
				Enum.Material.Basalt,
				Enum.Material.Brick
			},

			[T.Concrete] = {
				Enum.Material.Concrete,
				Enum.Material.Sand,
				Enum.Material.Plaster,
				Enum.Material.Pavement,
				Enum.Material.Sandstone,
				Enum.Material.Granite,
				Enum.Material.Limestone
			},

			[T.Foil] = {
				Enum.Material.Foil,
				Enum.Material.CrackedLava
			},

			[T.CorrodedMetal] = {
				Enum.Material.CorrodedMetal
			},

			[T.DiamondPlate] = {
				Enum.Material.DiamondPlate
			},

			[T.Grass] = {
				Enum.Material.Grass,
				Enum.Material.Ground,
				Enum.Material.Mud,
				Enum.Material.LeafyGrass
			},

			[T.Ice] = {
				Enum.Material.Ice,
				Enum.Material.Glacier,
				Enum.Material.Salt
			},

			[T.Marble] = {
				Enum.Material.Marble,
				Enum.Material.CeramicTiles,
				Enum.Material.ClayRoofTiles,
				Enum.Material.Asphalt,
				Enum.Material.Rubber,
				Enum.Material.Cardboard,
				Enum.Material.Carpet,
				Enum.Material.Fabric,
				Enum.Material.Leather
			}
		}

		--------------------------------------------------------
		-- Apply variants
		--------------------------------------------------------
		for texture, materials in pairs(MAP) do

			for _, material in ipairs(materials) do

				local variantName =
					"BP2009_" ..
					material.Name

				local variant =
					MaterialService:FindFirstChild(
						variantName
					)

				if not variant then

					variant =
						Instance.new(
							"MaterialVariant"
						)

					variant.Name =
						variantName

					variant.Parent =
						MaterialService
				end

				pcall(function()
					variant.BaseMaterial =
						material

					variant.ColorMap =
						texture

					variant.StudsPerTile = 4

					variant.NormalMap = ""
					variant.RoughnessMap = ""
					variant.MetalnessMap = ""
				end)

				local previous = nil

				pcall(function()
					previous =
						MaterialService:
						GetBaseMaterialOverride(
							material
						)
				end)

				m09.overrides[
					material.Name
				] = previous or false

				local success =
					pcall(function()

						MaterialService:
							SetBaseMaterialOverride(
								material,
								variant.Name
							)
					end)

				if success then
					table.insert(
						m09.variants,
						variant
					)
				end
			end
		end

		--------------------------------------------------------
		-- Keep Neon from producing modern neon appearance.
		--------------------------------------------------------
		local function checkNeon(object)

			if object:IsA("BasePart")
				and object.Material ==
					Enum.Material.Neon
			then
				pcall(function()
					object.Material =
						Enum.Material.SmoothPlastic
				end)
			end
		end

		local sliced = 0
		for _, object in ipairs(
			Workspace:GetDescendants()
		) do
			checkNeon(object)
			sliced = sliced + 1
			if sliced % 250 == 0 then task.wait() end -- (Addtion-Scripts: a slice a frame)
		end

		m09.neonConn =
			Workspace.DescendantAdded:Connect(
				checkNeon
			)

		print(
			"[Bloxy Paradox] 2009 Materials ON."
		)
	end

	local function restore2009()

		if not m09.active then
			return
		end

		m09.active = false

		--------------------------------------------------------
		-- Restore material overrides
		--------------------------------------------------------
		for name, previous in pairs(
			m09.overrides
		) do

			local material

			pcall(function()
				material =
					Enum.Material[name]
			end)

			if material then

				if previous
					and previous ~= ""
				then

					pcall(function()
						MaterialService:
							SetBaseMaterialOverride(
								material,
								previous
							)
					end)

				else

					pcall(function()
						MaterialService:
							SetBaseMaterialOverride(
								material,
								""
							)
					end)
				end
			end
		end

		m09.overrides = {}

		--------------------------------------------------------
		-- Remove generated variants
		--------------------------------------------------------
		for _, variant in ipairs(
			m09.variants
		) do

			if variant
				and variant.Parent
			then
				pcall(function()
					variant:Destroy()
				end)
			end
		end

		m09.variants = {}

		if m09.holder
			and m09.holder.Parent
		then
			pcall(function()
				m09.holder:Destroy()
			end)
		end

		m09.holder = nil

		if m09.neonConn then
			pcall(function()
				m09.neonConn:Disconnect()
			end)

			m09.neonConn = nil
		end

		pcall(function()
			MaterialService.Use2022Materials =
				true
		end)

		print(
			"[Bloxy Paradox] 2009 Materials restored."
		)
	end

	------------------------------------------------------------
	-- LEGACY MATERIALS
	------------------------------------------------------------
	local lmState = {
		active = false,
		original = nil
	}

	local function applyLegacy()

		if lmState.active then
			return
		end

		lmState.active = true

		pcall(function()
			lmState.original =
				MaterialService.Use2022Materials
		end)

		local success =
			pcall(function()
				MaterialService.Use2022Materials =
					false
			end)

		if not success
			and sethiddenproperty
		then

			pcall(function()
				sethiddenproperty(
					MaterialService,
					"Use2022Materials",
					false
				)
			end)
		end

		print(
			"[Bloxy Paradox] Legacy materials ON."
		)
	end

	local function restoreLegacy()

		if not lmState.active then
			return
		end

		lmState.active = false

		local target =
			lmState.original

		if target == nil then
			target = true
		end

		local success =
			pcall(function()
				MaterialService.Use2022Materials =
					target
			end)

		if not success
			and sethiddenproperty
		then

			pcall(function()
				sethiddenproperty(
					MaterialService,
					"Use2022Materials",
					target
				)
			end)
		end

		print(
			"[Bloxy Paradox] Legacy materials restored."
		)
	end

	------------------------------------------------------------
	-- 2016 MATERIALS
	-- The material pictures Roblox used before its 2022 materials (its "pre-2022" texture packs, as
	-- github.com/MaximumADHD/Roblox-Materials keeps them: PartsPre2022 and TerrainPre2022), put over each material
	-- with MaterialVariants: colour, bumps (normal), roughness and metalness. They are Roblox's own pictures
	-- (rbxassetid), so nothing is downloaded. Terrain gets its own top / side / bottom pictures (TerrainDetail).
	-- A part's texture repeats every 4 studs (every 8 for the packs made to tile twice as big: brick, cobblestone,
	-- grass, marble and wood planks, whose planks come out a stud wide); terrain's every 8.
	-- One at a time with 2009 materials (both put pictures over the same materials).
	------------------------------------------------------------
	-- [material] = { part = { color, normal, roughness, metalness }, studs, terrain = { All / Top / Side / Bottom } }
	local PACK_2016 = {
		Asphalt = { terrain = { Top = { 7547349715, 7547350415, 7551984908, nil }, Side = { 7551989667, 7547322693, 7547350597, nil } } },
		Basalt = { terrain = { All = { 7551975939, 7547348152, 7551977581, nil } } },
		Brick = { part = { 7546648254, 7546649654, 7546650017, nil }, studs = 8, terrain = { All = { 7547631333, 7547633037, 7546657679, nil } } },
		Cobblestone = { part = { 7546651802, 7546652689, 7546652892, nil }, studs = 8, terrain = { Top = { 7551992689, 7547351364, 7547351553, nil }, Side = { 7547648825, 7547352096, 7547649793, nil } } },
		Concrete = { part = { 7546653328, 7546653707, 7546653868, nil }, studs = 4, terrain = { Top = { 7547196561, 7547337919, 7547197958, nil }, Side = { 7547628584, 7547199386, 7547310473, nil } } },
		CorrodedMetal = { part = { 7547183598, 7547181182, 7547184588, 7547184321 }, studs = 4 },
		CrackedLava = { terrain = { All = { 7551980711, 7547320674, 7551982079, nil } } },
		DiamondPlate = { part = { 7546654401, 7546654536, 7547162137, 7547162002 }, studs = 4 },
		Fabric = { part = { 7547100606, 7547100915, 7547101072, nil }, studs = 4 },
		Foil = { part = { 7546644642, 7546644903, 7546644963, 7546644642 }, studs = 4 },
		Glacier = { terrain = { Top = { 7547646888, 7551930815, 7551932698, nil }, Side = { 7551937696, 7551940030, 7551941712, nil }, Bottom = { 7551946144, 7551948150, 7551932698, nil } } },
		Glass = { part = { 7547304577, 7547304785, 7547304892, nil }, studs = 4 },
		Granite = { part = { 7547164400, 7546654648, 7547164660, nil }, studs = 4 },
		Grass = { part = { 7547167347, 7547168653, 7547169207, nil }, studs = 8, terrain = { Top = { 7547307376, 7547336606, 7547308019, nil }, Side = { 7547621556, 7547191705, 7547622691, nil }, Bottom = { 7551927733, 7547193357, 7547625590, nil } } },
		Ground = { terrain = { All = { 7547348623, 7547348887, 7547349016, nil } } },
		Ice = { part = { 7546644642, 7547171198, 7547171276, nil }, studs = 4, terrain = { Top = { 7547352634, 7547651999, 7547652934, nil }, Side = { 7547656350, 7547657495, 7546663210, nil } } },
		LeafyGrass = { terrain = { Top = { 7546663659, 7546664288, 7546664614, nil }, Side = { 7546665232, 7546666003, 7546666120, nil } } },
		Limestone = { terrain = { Top = { 7547206319, 7547670319, 7547671387, nil }, Side = { 7547206579, 7547674533, 7547206799, nil } } },
		Marble = { part = { 7547174345, 7547176060, 7547177213, nil }, studs = 8 },
		Metal = { part = { 7547178395, 7547287997, 7547179082, 7547288112 }, studs = 4 },
		Mud = { terrain = { All = { 7551972606, 7552022188, 7552023936, nil } } },
		Pavement = { terrain = { Top = { 7547678151, 7547207799, 7547207869, nil }, Side = { 7547680765, 7547208846, 7547682025, nil } } },
		Pebble = { part = { 7547291174, 7546645052, 7547291306, nil }, studs = 4 },
		Rock = { terrain = { All = { 7546659890, 7546660701, 7547643804, nil } } },
		Salt = { terrain = { All = { 7546666647, 7547660879, 7547661939, nil } } },
		Sand = { part = { 7547294684, 7547294810, 7547295087, nil }, studs = 4, terrain = { Top = { 7547635114, 7547311493, 7546658153, nil }, Side = { 7546658461, 7546659003, 7546659187, nil } } },
		Sandstone = { terrain = { Top = { 7547202858, 7547204511, 7551954003, nil }, Side = { 7551958805, 7551960790, 7551962377, nil }, Bottom = { 7551967204, 7551968869, 7551970693, nil } } },
		Slate = { part = { 7547297050, 7547297808, 7547298051, nil }, studs = 4, terrain = { All = { 7547309616, 7546656859, 7547626537, nil } } },
		Snow = { terrain = { All = { 7547315875, 7547201338, 7547316776, nil } } },
		Wood = { part = { 7547190453, 7547190548, 7547303147, 7547190619 }, studs = 4 },
		WoodPlanks = { part = { 7547301709, 7547188159, 7547332869, 7547188891 }, studs = 8, terrain = { All = { 7547637836, 7547639230, 7547640511, nil } } },
	}
	local TERRAIN_STUDS_2016 = 8

	local m16 = {
		active = false,
		variants = {},
		overrides = {}
	}

	local function asset2016(id)
		return id and ("rbxassetid://" .. tostring(id)) or ""
	end

	local function setMaps2016(target, maps)
		target.ColorMap = asset2016(maps[1])
		target.NormalMap = asset2016(maps[2])
		target.RoughnessMap = asset2016(maps[3])
		target.MetalnessMap = asset2016(maps[4])
	end

	local function apply2016()

		if m16.active then
			return
		end

		m16.active = true

		local count = 0

		for name, entry in pairs(PACK_2016) do

			local material = nil

			pcall(function()
				material = Enum.Material[name]
			end)

			if material then

				local variantName = "BP2016_" .. name

				local variant =
					MaterialService:FindFirstChild(variantName)

				if variant then
					pcall(function() variant:Destroy() end)
				end

				variant = Instance.new("MaterialVariant")
				variant.Name = variantName

				local made =
					pcall(function()
						variant.BaseMaterial = material

						local own = entry.part
							or entry.terrain.All
							or entry.terrain.Top

						setMaps2016(variant, own)

						variant.StudsPerTile =
							entry.part and entry.studs
							or TERRAIN_STUDS_2016
					end)

				if made then

					-- terrain: its own pictures for the top, the sides and the bottom
					if entry.terrain then
						for _, faceName in ipairs({ "Top", "Side", "Bottom" }) do
							local maps = entry.terrain[faceName]
								or entry.terrain.All
								or (faceName == "Bottom" and entry.terrain.Side)
								or nil

							if maps then
								pcall(function()
									local detail = Instance.new("TerrainDetail")
									detail.Name = "BP2016_" .. faceName
									detail.Face = Enum.TerrainFace[faceName]
									setMaps2016(detail, maps)
									detail.StudsPerTile = TERRAIN_STUDS_2016
									detail.Parent = variant
								end)
							end
						end
					end

					variant.Parent = MaterialService

					local previous = nil

					pcall(function()
						previous =
							MaterialService:
							GetBaseMaterialOverride(
								material
							)
					end)

					m16.overrides[name] = previous or false

					local success =
						pcall(function()
							MaterialService:
								SetBaseMaterialOverride(
									material,
									variant.Name
								)
						end)

					table.insert(m16.variants, variant)

					if success then
						count = count + 1
					end

				else
					pcall(function() variant:Destroy() end)
				end
			end
		end

		print(
			"[Bloxy Paradox] 2016 Materials ON (" .. count .. " materials)."
		)
	end

	local function restore2016()

		if not m16.active then
			return
		end

		m16.active = false

		for name, previous in pairs(m16.overrides) do

			local material = nil

			pcall(function()
				material = Enum.Material[name]
			end)

			if material then
				pcall(function()
					MaterialService:
						SetBaseMaterialOverride(
							material,
							(previous and previous ~= "") and previous or ""
						)
				end)
			end
		end

		m16.overrides = {}

		for _, variant in ipairs(m16.variants) do
			if variant and variant.Parent then
				pcall(function()
					variant:Destroy()
				end)
			end
		end

		m16.variants = {}

		print(
			"[Bloxy Paradox] 2016 Materials restored."
		)
	end

	------------------------------------------------------------
	-- 2005 / 2006 / 2008 / 2010 MATERIALS
	-- Each year's plastic as FWM has it: the MaterialVariants the user gave (SmoothPlastic, no colour picture, a
	-- roughness picture, and for 2006 and 2008 a metalness one: the shiny old plastic). Every part is made
	-- SmoothPlastic with that year's variant set on it (new parts too), and SmoothPlastic is pointed at the variant
	-- as well. Roblox's 2022 material system is switched on while it is on (custom materials need it).
	-- One year at a time. 2010 works together with 2009 materials: then only the plastic parts are changed, so
	-- 2009's textures stay on the rest. 2005, 2006 and 2008 come before 2009, so they turn it off.
	-- Unticking puts every part's own material back, and the rest as it was.
	------------------------------------------------------------
	-- (pack: FWM's baked texture pack for it. A material made by a script in a live game doesn't draw its pictures:
	-- Roblox only bakes them into a texture pack in Studio, so FWM's own packs are put on, a hidden property)
	local ERA_PLASTICS = {
		["2005"] = { roughness = 13470288211, pack = 116398152354922 },
		["2006"] = { roughness = 96693714170014, metalness = 85855853900157, pack = 87646664622482 },
		-- (2008's roughness picture is a radial gradient, light in the middle and black round the edge: at Roblox's
		-- 10 studs a tile it made big shiny rings over everything, so it is a stud wide, one ring round each stud)
		["2008"] = { roughness = 2654856319, metalness = 85855853900157, pack = 95646118046269, studs = 1 },
		["2010"] = { roughness = 126140643051088, pack = 89429291833702 },
	}
	local ERA_AVG_ROUGHNESS, ERA_AVG_METALNESS = 127, 0 -- (FWM's materials' own)
	local SMOOTH = Enum.Material.SmoothPlastic
	local PLASTIC = Enum.Material.Plastic

	local eraPlastic = {
		active = nil,
		variant = nil,
		previousOverride = nil,
		previous2022 = nil,
		parts = {}, -- part -> { material, materialVariant }
		conn = nil,
		onlyPlastic = false
	}

	local function set2022(value)
		pcall(function() MaterialService.Use2022Materials = value end)
		local ok, now = pcall(function() return MaterialService.Use2022Materials end)
		if ok and now ~= value and sethiddenproperty then
			pcall(sethiddenproperty, MaterialService, "Use2022Materials", value)
		end
	end

	-- a property, also a hidden one (with the executor's sethiddenproperty); true when it took
	local function setProperty(inst, prop, value)
		if pcall(function() inst[prop] = value end) then return true end
		if sethiddenproperty then
			return (pcall(sethiddenproperty, inst, prop, value))
		end
		return false
	end

	local function eraPart(part)
		if not eraPlastic.active or not eraPlastic.variant then return end
		if not part:IsA("BasePart") or part:IsA("Terrain") or eraPlastic.parts[part] then return end
		if eraPlastic.onlyPlastic and part.Material ~= PLASTIC and part.Material ~= SMOOTH then return end
		local name = eraPlastic.variant.Name
		pcall(function()
			eraPlastic.parts[part] = { part.Material, part.MaterialVariant }
			part.Material = SMOOTH
			part.MaterialVariant = name
		end)
	end

	local function restoreEraPlastic()

		if not eraPlastic.active then
			return
		end

		local year = eraPlastic.active
		eraPlastic.active = nil

		if eraPlastic.conn then
			pcall(function() eraPlastic.conn:Disconnect() end)
			eraPlastic.conn = nil
		end

		-- every part as it was (unless something else changed it meanwhile)
		local name = eraPlastic.variant and eraPlastic.variant.Name
		for part, was in pairs(eraPlastic.parts) do
			pcall(function()
				if part.Parent and part.MaterialVariant == name then
					part.MaterialVariant = was[2] or ""
					part.Material = was[1]
				end
			end)
		end
		eraPlastic.parts = {}

		pcall(function()
			local previous = eraPlastic.previousOverride
			-- (a previous override whose variant is gone meanwhile: none)
			if previous and previous ~= "" and not MaterialService:FindFirstChild(previous, true) then
				previous = ""
			end
			MaterialService:SetBaseMaterialOverride(SMOOTH, (previous and previous ~= "") and previous or "")
		end)
		eraPlastic.previousOverride = nil

		if eraPlastic.variant then
			pcall(function() eraPlastic.variant:Destroy() end)
			eraPlastic.variant = nil
		end

		if eraPlastic.previous2022 == false then
			set2022(false)
		end
		eraPlastic.previous2022 = nil

		print(
			"[Bloxy Paradox] " .. year .. " Materials restored."
		)
	end

	local function applyEraPlastic(year)

		local maps = ERA_PLASTICS[year]

		if not maps or eraPlastic.active == year then
			return
		end

		restoreEraPlastic()
		eraPlastic.active = year
		-- (2010 on top of 2009 materials: only the plastic parts, 2009's textures kept on the rest)
		eraPlastic.onlyPlastic = year == "2010" and is2009MaterialsEnabled

		-- custom materials need Roblox's 2022 material system
		pcall(function() eraPlastic.previous2022 = MaterialService.Use2022Materials end)
		set2022(true)

		local variantName = "BP" .. year .. "_SmoothPlastic"
		local old = MaterialService:FindFirstChild(variantName)
		if old then
			pcall(function() old:Destroy() end)
		end

		local variant = Instance.new("MaterialVariant")
		variant.Name = variantName

		local made =
			pcall(function()
				variant.BaseMaterial = SMOOTH
				variant.ColorMap = ""
				variant.NormalMap = ""
				variant.RoughnessMap = "rbxassetid://" .. tostring(maps.roughness)
				variant.MetalnessMap = maps.metalness
					and ("rbxassetid://" .. tostring(maps.metalness))
					or ""
				if maps.studs then
					variant.StudsPerTile = maps.studs
				end
			end)

		if not made then
			pcall(function() variant:Destroy() end)
			eraPlastic.active = nil
			warn("[Bloxy Paradox] " .. year .. " Materials: the material couldn't be made here.")
			return
		end

		-- FWM's baked texture pack (what Roblox actually draws in a live game) and its averages
		local packUrl = "rbxassetid://" .. tostring(maps.pack)
		local packed = setProperty(variant, "TexturePack", packUrl)
		pcall(function()
			local content = Content.fromUri(packUrl)
			if not setProperty(variant, "TexturePackContent", content) then return end
			packed = true
		end)
		setProperty(variant, "AvgRoughness", ERA_AVG_ROUGHNESS)
		setProperty(variant, "AvgMetalness", ERA_AVG_METALNESS)
		if not packed then
			warn("[Bloxy Paradox] " .. year .. " Materials: this executor couldn't put on the material's texture pack"
				.. " (a hidden property): the shine may not show.")
		end

		variant.Parent = MaterialService
		eraPlastic.variant = variant

		pcall(function()
			eraPlastic.previousOverride = MaterialService:GetBaseMaterialOverride(SMOOTH)
		end)
		pcall(function()
			MaterialService:SetBaseMaterialOverride(SMOOTH, variant.Name)
		end)

		-- every part (new ones too): SmoothPlastic with this year's material on it
		eraPlastic.conn =
			Workspace.DescendantAdded:Connect(
				function(object)
					if eraPlastic.active == year then
						task.defer(function()
							eraPart(object)
						end)
					end
				end
			)

		local count = 0
		for _, object in ipairs(Workspace:GetDescendants()) do
			if eraPlastic.active ~= year then break end
			eraPart(object)
			count = count + 1
			if count % 2000 == 0 then task.wait() end
		end

		print(
			"[Bloxy Paradox] " .. year .. " Materials ON"
				.. (eraPlastic.onlyPlastic and " (the plastic parts, with 2009 materials)." or " (every part).")
		)
	end

	------------------------------------------------------------
	-- NO SHADOWS
	------------------------------------------------------------
	local shState = {
		active = false,
		originalGlobal = nil,
		partOriginal = {},
		conn = nil
	}

	local function trackPartShadow(part)

		if not part:IsA("BasePart") then
			return
		end

		if shState.partOriginal[part] == nil then
			shState.partOriginal[part] =
				part.CastShadow
		end
	end

	local function applyNoShadows()

		if shState.active then
			return
		end

		shState.active = true

		shState.originalGlobal =
			Lighting.GlobalShadows

		pcall(function()
			Lighting.GlobalShadows = false
		end)

		shState.conn =
			Workspace.DescendantAdded:Connect(
				function(object)

					if not shState.active then
						return
					end

					if object:IsA("BasePart") then

						task.defer(function()

							if object
								and object.Parent
							then

								trackPartShadow(object)

								pcall(function()
									object.CastShadow =
										false
								end)
							end
						end)
					end
				end
			)

		local sliced = 0
		for _, part in ipairs(
			Workspace:GetDescendants()
		) do
			sliced = sliced + 1
			if sliced % 250 == 0 then task.wait() end -- (Addtion-Scripts: a slice a frame)
			if not shState.active then break end -- (switched off again while it was going through)

			if part:IsA("BasePart") then

				trackPartShadow(part)

				pcall(function()
					part.CastShadow = false
				end)
			end
		end


		print(
			"[Bloxy Paradox] Shadows disabled."
		)
	end

	local function restoreShadows()

		if not shState.active then
			return
		end

		shState.active = false

		if shState.conn then

			pcall(function()
				shState.conn:Disconnect()
			end)

			shState.conn = nil
		end

		if shState.originalGlobal ~= nil then

			pcall(function()
				Lighting.GlobalShadows =
					shState.originalGlobal
			end)

		else

			pcall(function()
				Lighting.GlobalShadows = true
			end)
		end

		for part, original in pairs(
			shState.partOriginal
		) do

			if part
				and part.Parent
			then

				pcall(function()
					part.CastShadow = original
				end)
			end
		end

		shState.partOriginal = {}

		print(
			"[Bloxy Paradox] Shadows restored."
		)
	end

	------------------------------------------------------------
	-- UI HELPERS
	------------------------------------------------------------
	-- Rows given a parent are dropdown options: they sit inside
	-- the dropdown with a small indent and slightly smaller text.
	local function makeToggle(
		name,
		labelText,
		yPos,
		checked,
		parent
	)

		local isOption = parent ~= nil

		local container =
			Instance.new("Frame")

		container.Name =
			name .. "Container"

		container.Size =
			isOption
			and UDim2.new(1, 0, 0, 30)
			or UDim2.new(1, -30, 0, 30)

		container.Position =
			isOption
			and UDim2.new(0, 0, 0, yPos)
			or UDim2.new(0, 15, 0, yPos)

		container.BackgroundTransparency = 1
		container.ZIndex = 96
		container.Parent = parent or hammerPanel

		local label =
			Instance.new("TextLabel")

		label.Name =
			name .. "Label"

		label.Size =
			isOption
			and UDim2.new(0, 112, 0, 30)
			or UDim2.new(0, 115, 0, 30)

		label.Position =
			isOption
			and UDim2.new(0, 6, 0, 0)
			or UDim2.new(0, 0, 0, 0)

		label.BackgroundTransparency = 1

		if fontBold then
			label.FontFace = fontBold
		else
			label.Font =
				Enum.Font.SourceSansBold
		end

		label.TextSize =
			isOption and 14 or 16

		label.TextColor3 =
			Color3.fromRGB(
				255,
				255,
				255
			)

		label.TextXAlignment =
			Enum.TextXAlignment.Left

		label.Text =
			labelText

		label.ZIndex = 97
		label.Parent = container

		local checkbox =
			Instance.new("TextButton")

		checkbox.Name =
			name .. "Checkbox"

		checkbox.Size =
			UDim2.new(0, 16, 0, 16)

		checkbox.Position =
			UDim2.new(0, 118, 0, 7)

		checkbox.BackgroundColor3 =
			Color3.fromRGB(
				220,
				220,
				220
			)

		checkbox.BackgroundTransparency = 0.5
		checkbox.BorderSizePixel = 0

		checkbox.Text =
			checked and "✓" or ""

		checkbox.Font =
			Enum.Font.SourceSansBold

		checkbox.TextSize = 18

		checkbox.TextColor3 =
			Color3.fromRGB(
				0,
				220,
				0
			)

		checkbox.ZIndex = 97
		checkbox.Parent = container

		local stroke =
			Instance.new("UIStroke")

		stroke.Color =
			Color3.fromRGB(
				255,
				255,
				255
			)

		stroke.Thickness = 1.2
		stroke.ApplyStrokeMode =
			Enum.ApplyStrokeMode.Border

		stroke.Parent = checkbox

		local help =
			Instance.new("TextButton")

		help.Name =
			name .. "HelpButton"

		help.Size =
			UDim2.new(0, 16, 0, 16)

		help.Position =
			UDim2.new(0, 140, 0, 7)

		help.BackgroundColor3 =
			Color3.fromRGB(
				220,
				220,
				220
			)

		help.BackgroundTransparency = 0.5
		help.BorderSizePixel = 0

		help.Text = "?"

		help.Font =
			Enum.Font.SourceSansBold

		help.TextSize = 14

		help.TextColor3 =
			Color3.fromRGB(
				255,
				255,
				255
			)

		help.ZIndex = 97
		help.Parent = container

		local helpStroke =
			Instance.new("UIStroke")

		helpStroke.Color =
			Color3.fromRGB(
				255,
				255,
				255
			)

		helpStroke.Thickness = 1.2

		helpStroke.ApplyStrokeMode =
			Enum.ApplyStrokeMode.Border

		helpStroke.Parent = help

		return checkbox, help
	end

	------------------------------------------------------------
	-- DROPDOWN HELPERS
	------------------------------------------------------------
	-- Moves every panel row below yPos. Works on rows added by
	-- other addon scripts too, since it only looks at positions.
	local function shiftBelow(yPos, amount)

		for _, child in ipairs(
			hammerPanel:GetChildren()
		) do

			if child:IsA("GuiObject")
				and child.Position.Y.Scale == 0
				and child.Position.Y.Offset > yPos
			then
				local p = child.Position

				child.Position =
					UDim2.new(
						p.X.Scale,
						p.X.Offset,
						0,
						p.Y.Offset + amount
					)
			end
		end
	end

	-- Header row in the same style as a toggle, but its box is
	-- an arrow that opens the option rows underneath it.
	-- Returns the frame the option rows go into and the "?".
	local function makeDropdown(
		name,
		labelText,
		yPos,
		optionCount
	)

		local arrow, help =
			makeToggle(
				name,
				labelText,
				yPos,
				false
			)

		local container = arrow.Parent

		arrow.Name =
			name .. "Arrow"

		arrow.Text = "▼"
		arrow.TextSize = 12

		arrow.TextColor3 =
			Color3.fromRGB(
				255,
				255,
				255
			)

		local height =
			optionCount * 30

		local options =
			Instance.new("Frame")

		options.Name =
			name .. "Options"

		options.Size =
			UDim2.new(1, 0, 0, height)

		options.Position =
			UDim2.new(0, 0, 0, 30)

		options.BackgroundTransparency = 1
		options.Visible = false
		options.ZIndex = 96
		options.Parent = container

		local guide =
			Instance.new("Frame")

		guide.Name = "Guide"

		guide.Size =
			UDim2.new(0, 2, 1, -6)

		guide.Position =
			UDim2.new(0, 0, 0, 3)

		guide.BackgroundColor3 =
			Color3.fromRGB(
				255,
				255,
				255
			)

		guide.BackgroundTransparency = 0.5
		guide.BorderSizePixel = 0
		guide.ZIndex = 97
		guide.Parent = options

		local expanded = false

		arrow.MouseButton1Click:Connect(
			function()

				playClick()

				expanded = not expanded

				options.Visible = expanded
				arrow.Text =
					expanded and "▲" or "▼"

				container.Size =
					UDim2.new(
						1,
						-30,
						0,
						expanded
							and 30 + height
							or 30
					)

				shiftBelow(
					container.Position.Y.Offset,
					expanded and height or -height
				)
			end
		)

		return options, help
	end

	------------------------------------------------------------
	-- CREATE ADDON BUTTONS
	------------------------------------------------------------
	-- (Addtion-Scripts) the 2009 skybox under Bloxy's 2008 one; the rows after it one place down
	local sky2009CB, sky2009Help =
		makeToggle(
			"Skybox2009",
			"2009 skybox",
			120,
			isSkybox2009Enabled
		)

	local sky2013CB, sky2013Help =
		makeToggle(
			"Skybox2013",
			"2013 skybox",
			160,
			isSkybox2013Enabled
		)

	local rlCB, rlHelp =
		makeToggle(
			"RemoveLighting",
			"remove lighting",
			200,
			isRemoveLightingEnabled
		)

	local materialsOptions, materialsHelp =
		makeDropdown(
			"MaterialsDropdown",
			"materials",
			240,
			9
		)

	local spCB, spHelp =
		makeToggle(
			"SmoothPlastic",
			"smooth plastic",
			0,
			isSmoothPlasticEnabled,
			materialsOptions
		)

	local plCB, plHelp =
		makeToggle(
			"Plastic",
			"plastic",
			30,
			isPlasticEnabled,
			materialsOptions
		)

	-- (the old plastics of 2005 / 2006 / 2008 / 2010, in year order with 2009 among them)
	local eraCB, eraHelp = {}, {}
	local function eraToggle(year, y)
		eraCB[year], eraHelp[year] =
			makeToggle(
				"Materials" .. year,
				year .. " plastic",
				y,
				eraPlasticEnabled[year],
				materialsOptions
			)
	end

	eraToggle("2005", 60)
	eraToggle("2006", 90)
	eraToggle("2008", 120)

	local m09CB, m09Help =
		makeToggle(
			"Materials2009",
			"2009 materials",
			150,
			is2009MaterialsEnabled,
			materialsOptions
		)

	eraToggle("2010", 180)

	local m16CB, m16Help =
		makeToggle(
			"Materials2016",
			"2016 materials",
			210,
			is2016MaterialsEnabled,
			materialsOptions
		)

	local lmCB, lmHelp =
		makeToggle(
			"LegacyMaterials",
			"legacy materials",
			240,
			isLegacyMaterialsEnabled,
			materialsOptions
		)

	local shCB, shHelp =
		makeToggle(
			"NoShadows",
			"no shadows",
			280,
			isNoShadowsEnabled
		)

	------------------------------------------------------------
	-- DESTROY GUI BUTTON
	------------------------------------------------------------
	local destroyBtn =
		Instance.new("TextButton")

	destroyBtn.Name =
		"BPDestroyGuiButton"

	destroyBtn.Size =
		UDim2.new(1, -30, 0, 36)

	destroyBtn.Position =
		UDim2.new(0, 15, 0, 320)

	destroyBtn.BackgroundColor3 =
		Color3.fromRGB(
			180,
			30,
			30
		)

	destroyBtn.BorderSizePixel = 0

	destroyBtn.Text =
		"destroy GUI"

	if fontBold then
		destroyBtn.FontFace = fontBold
	else
		destroyBtn.Font =
			Enum.Font.SourceSansBold
	end

	destroyBtn.TextSize = 16

	destroyBtn.TextColor3 =
		Color3.fromRGB(
			255,
			255,
			255
		)

	destroyBtn.ZIndex = 97
	destroyBtn.AutoButtonColor = true
	destroyBtn.Parent = hammerPanel

	local destroyCorner =
		Instance.new("UICorner")

	destroyCorner.CornerRadius =
		UDim.new(0, 6)

	destroyCorner.Parent =
		destroyBtn

	local destroyStroke =
		Instance.new("UIStroke")

	destroyStroke.Color =
		Color3.fromRGB(
			255,
			80,
			80
		)

	destroyStroke.Thickness = 1.5

	destroyStroke.ApplyStrokeMode =
		Enum.ApplyStrokeMode.Border

	destroyStroke.Parent =
		destroyBtn

	------------------------------------------------------------
	-- BOTTOM SPACER
	------------------------------------------------------------
	local bottomSpacer =
		Instance.new("Frame")

	bottomSpacer.Name =
		"BPBottomSpacer"

	bottomSpacer.Size =
		UDim2.new(0, 1, 0, 30)

	bottomSpacer.Position =
		UDim2.new(0, 0, 0, 360)

	bottomSpacer.BackgroundTransparency = 1
	bottomSpacer.BorderSizePixel = 0
	bottomSpacer.ZIndex = 1
	bottomSpacer.Parent = hammerPanel

	------------------------------------------------------------
	-- CATEGORY TITLE (Addtion-Scripts copy)
	-- Every option in this part of the panel is about the sky and the world (skyboxes, lighting,
	-- materials, shadows), so they get one title above them, like the categories in Hammer stuff 2.
	------------------------------------------------------------
	pcall(function()
		local old = hammerPanel:FindFirstChild("BPCategoryWorld")
		if old then old:Destroy() end

		local firstY = nil
		for _, child in ipairs(hammerPanel:GetChildren()) do
			if child:IsA("GuiObject") and child.Position.Y.Scale == 0
				and string.sub(child.Name, -9) == "Container" then
				local y = child.Position.Y.Offset
				if not firstY or y < firstY then firstY = y end
			end
		end
		if not firstY then return end

		local TITLE_HEIGHT = 30
		for _, child in ipairs(hammerPanel:GetChildren()) do
			if child:IsA("GuiObject") and child.Position.Y.Scale == 0
				and child.Position.Y.Offset >= firstY then
				local p = child.Position
				child.Position = UDim2.new(p.X.Scale, p.X.Offset, 0, p.Y.Offset + TITLE_HEIGHT)
			end
		end

		local title = Instance.new("Frame")
		title.Name = "BPCategoryWorld"
		title.Size = UDim2.new(1, -30, 0, TITLE_HEIGHT)
		title.Position = UDim2.new(0, 15, 0, firstY)
		title.BackgroundTransparency = 1
		title.ZIndex = 96
		title.Parent = hammerPanel

		local lbl = Instance.new("TextLabel")
		lbl.Size = UDim2.new(1, 0, 0, 22)
		lbl.Position = UDim2.new(0, 0, 0, 6)
		lbl.BackgroundTransparency = 1
		if fontBold then lbl.FontFace = fontBold else lbl.Font = Enum.Font.SourceSansBold end
		lbl.TextSize = 13
		lbl.TextColor3 = Color3.fromRGB(255, 220, 120)
		lbl.TextXAlignment = Enum.TextXAlignment.Left
		lbl.Text = "SKY & WORLD"
		lbl.ZIndex = 97
		lbl.Parent = title

		local line = Instance.new("Frame")
		line.Size = UDim2.new(1, 0, 0, 1)
		line.Position = UDim2.new(0, 0, 1, -2)
		line.BackgroundColor3 = Color3.fromRGB(255, 220, 120)
		line.BackgroundTransparency = 0.5
		line.BorderSizePixel = 0
		line.ZIndex = 97
		line.Parent = title

		-- The panel opens scrolled down to the title, so the title and the first options are at the
		-- top. (The rows are not moved up: Bloxy places some of its own rows by their position, and
		-- moving them made rows land on top of each other.)
		local TOP_MARGIN = 6
		if hammerPanel:IsA("ScrollingFrame") then
			local scroller = hammerPanel
			local function toTitle()
				local t = scroller:FindFirstChild("BPCategoryWorld")
				if not t then return end
				local y = math.max(0, t.Position.Y.Offset - TOP_MARGIN)
				scroller.CanvasPosition = Vector2.new(0, y)
			end
			task.defer(toTitle)
			task.delay(0.5, toTitle)
			-- and again every time the hammer panel is opened
			if originalHammerPanel and originalHammerPanel:IsA("GuiObject") then
				originalHammerPanel:GetPropertyChangedSignal("Visible"):Connect(function()
					if originalHammerPanel.Visible then task.defer(toTitle) end
				end)
			end
		end
	end)

	------------------------------------------------------------
	-- DESTROY GUI
	------------------------------------------------------------
	destroyBtn.MouseButton1Click:Connect(
		function()

			playClick()

			local objects = {
				"New2010Container",
				"Skybox2009Container",
				"Skybox2013Container",
				"RemoveLightingContainer",
				"MaterialsDropdownContainer",
				"SmoothPlasticContainer",
				"PlasticContainer",
				"Materials2009Container",
				"LegacyMaterialsContainer",
				"NoShadowsContainer",
				"SkipInfoPanel",
				"BPDestroyGuiButton",
				"BPAddonScroller",
				"BPBottomSpacer"
			}

			for _, name in ipairs(objects) do

				local object =
					sg:FindFirstChild(
						name,
						true
					)

				if object then

					pcall(function()
						object:Destroy()
					end)
				end
			end

			task.wait(0.15)

			if sg
				and sg.Parent
			then

				pcall(function()
					sg:Destroy()
				end)
			end

			print(
				"[Bloxy Paradox] GUI destroyed."
			)
		end
	)

	------------------------------------------------------------
	-- 2009 SKYBOX BUTTON (Addtion-Scripts): only one skybox at a time
	------------------------------------------------------------
	sky2009CB.MouseButton1Click:Connect(
		function()

			playClick()

			if not isSkybox2009Enabled then

				isSkybox2009Enabled = true
				sky2009CB.Text = "✓"

				if skyboxCheckbox2008 then
					skyboxCheckbox2008.Text = ""
				end
				config.isSkyboxEnabled = false

				if isSkybox2013Enabled then
					isSkybox2013Enabled = false
					sky2013CB.Text = ""
					config.isSkybox2013Enabled = false
				end

				task.spawn(function()
					pcall(applySkybox2009)
				end)

			else

				isSkybox2009Enabled = false
				sky2009CB.Text = ""

				task.spawn(function()
					pcall(restoreOriginalSky)
				end)
			end

			config.isSkybox2009Enabled = isSkybox2009Enabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- 2013 SKYBOX BUTTON
	------------------------------------------------------------
	sky2013CB.MouseButton1Click:Connect(
		function()

			playClick()

			if not isSkybox2013Enabled then

				isSkybox2013Enabled = true
				sky2013CB.Text = "✓"

				if skyboxCheckbox2008 then
					skyboxCheckbox2008.Text = ""
				end

				if isSkybox2009Enabled then
					isSkybox2009Enabled = false
					sky2009CB.Text = ""
					config.isSkybox2009Enabled = false
				end

				config.isSkyboxEnabled = false

				task.spawn(function()
					pcall(apply2013)
				end)

			else

				isSkybox2013Enabled = false
				sky2013CB.Text = ""

				task.spawn(function()
					pcall(
						restoreOriginalSky
					)
				end)
			end

			config.isSkybox2013Enabled =
				isSkybox2013Enabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- REMOVE LIGHTING BUTTON
	------------------------------------------------------------
	rlCB.MouseButton1Click:Connect(
		function()

			playClick()

			if not isRemoveLightingEnabled then

				isRemoveLightingEnabled = true
				rlCB.Text = "✓"

				task.spawn(function()
					pcall(
						applyRemoveLighting
					)
				end)

			else

				isRemoveLightingEnabled = false
				rlCB.Text = ""

				task.spawn(function()
					pcall(
						restoreLighting
					)
				end)
			end

			config.isRemoveLightingEnabled =
				isRemoveLightingEnabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- SMOOTH PLASTIC BUTTON
	------------------------------------------------------------
	spCB.MouseButton1Click:Connect(
		function()

			playClick()

			-- (Addtion-Scripts) not while a year's plastic is on: that already made every part SmoothPlastic and keeps
			-- each part's own material to put back, which this would muddle
			local yearOn = anyEraPlasticOn()
			if yearOn and not isSmoothPlasticEnabled then
				spCB.Text = "✗"
				task.delay(0.6, function()
					if spCB.Text == "✗" then spCB.Text = "" end
				end)
				print("[Bloxy Paradox] smooth plastic can't be ticked while the " .. yearOn .. " plastic is on: untick it first.")
				return
			end

			if not isSmoothPlasticEnabled then

				isSmoothPlasticEnabled = true
				spCB.Text = "✓"

				-- Plastic and smooth plastic can't both be on.
				local wasPlastic = isPlasticEnabled

				if wasPlastic then
					isPlasticEnabled = false
					plCB.Text = ""
					config.isPlasticEnabled = false
				end

				task.spawn(function()
					if wasPlastic then
						pcall(restorePlastic)
					end
					pcall(applySmooth)
				end)

			else

				isSmoothPlasticEnabled = false
				spCB.Text = ""

				task.spawn(function()
					pcall(restoreSmooth)
				end)
			end

			config.isSmoothPlasticEnabled =
				isSmoothPlasticEnabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- PLASTIC BUTTON
	------------------------------------------------------------
	plCB.MouseButton1Click:Connect(
		function()

			playClick()

			-- (Addtion-Scripts) not while a year's plastic is on: that already made every part SmoothPlastic and keeps
			-- each part's own material to put back, which this would muddle
			local yearOn = anyEraPlasticOn()
			if yearOn and not isPlasticEnabled then
				plCB.Text = "✗"
				task.delay(0.6, function()
					if plCB.Text == "✗" then plCB.Text = "" end
				end)
				print("[Bloxy Paradox] plastic can't be ticked while the " .. yearOn .. " plastic is on: untick it first.")
				return
			end

			if not isPlasticEnabled then

				isPlasticEnabled = true
				plCB.Text = "✓"

				local wasSmooth = isSmoothPlasticEnabled

				if wasSmooth then
					isSmoothPlasticEnabled = false
					spCB.Text = ""
					config.isSmoothPlasticEnabled = false
				end

				task.spawn(function()
					if wasSmooth then
						pcall(restoreSmooth)
					end
					pcall(applyPlastic)
				end)

			else

				isPlasticEnabled = false
				plCB.Text = ""

				task.spawn(function()
					pcall(restorePlastic)
				end)
			end

			config.isPlasticEnabled =
				isPlasticEnabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- 2009 materials and a year's plastic share Plastic / SmoothPlastic: 2009 underneath, the year's plastic on top.
	-- When either changes, both are taken off (the top one first) and put on again as they are ticked now, so the
	-- overrides always come back right.
	------------------------------------------------------------
	local plasticsBusy, plasticsAgain = false, false
	local function rebuildPlastics()
		if plasticsBusy then
			plasticsAgain = true
			return
		end
		plasticsBusy = true
		repeat
			plasticsAgain = false
			pcall(restoreEraPlastic)
			pcall(restore2009)
			if is2009MaterialsEnabled then
				pcall(apply2009)
			end
			for _, year in ipairs(ERA_PLASTIC_YEARS) do
				if eraPlasticEnabled[year] then
					pcall(applyEraPlastic, year)
					break
				end
			end
		until not plasticsAgain
		plasticsBusy = false
	end

	-- (the years that came before 2009 materials, so can't be on with them)
	local function beforeIt(year)
		return year ~= "2010"
	end

	------------------------------------------------------------
	-- 2009 MATERIAL BUTTON (turns 2016 materials and the 2005 / 2006 / 2008 plastic off; 2010 stays)
	------------------------------------------------------------
	m09CB.MouseButton1Click:Connect(
		function()

			playClick()

			local was2016 = false

			if not is2009MaterialsEnabled then

				is2009MaterialsEnabled = true
				m09CB.Text = "✓"

				was2016 = is2016MaterialsEnabled

				if was2016 then
					is2016MaterialsEnabled = false
					m16CB.Text = ""
					config.is2016MaterialsEnabled = false
				end

				for _, year in ipairs(ERA_PLASTIC_YEARS) do
					if eraPlasticEnabled[year] and beforeIt(year) then
						eraPlasticEnabled[year] = false
						eraCB[year].Text = ""
						config["is" .. year .. "MaterialsEnabled"] = false
					end
				end

			else

				is2009MaterialsEnabled = false
				m09CB.Text = ""
			end

			task.spawn(function()
				if was2016 then
					pcall(restore2016)
				end
				rebuildPlastics()
			end)

			config.is2009MaterialsEnabled =
				is2009MaterialsEnabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- 2005 / 2006 / 2008 / 2010 MATERIAL BUTTONS (one year at a time; 2005 / 2006 / 2008 turn 2009 materials off,
	-- 2010 works with them)
	------------------------------------------------------------
	for _, year in ipairs(ERA_PLASTIC_YEARS) do
		eraCB[year].MouseButton1Click:Connect(
			function()

				playClick()

				local restoreFirst = nil

				if not eraPlasticEnabled[year] then

					for _, other in ipairs(ERA_PLASTIC_YEARS) do
						if other ~= year and eraPlasticEnabled[other] then
							eraPlasticEnabled[other] = false
							eraCB[other].Text = ""
							config["is" .. other .. "MaterialsEnabled"] = false
						end
					end

					eraPlasticEnabled[year] = true
					eraCB[year].Text = "✓"

					if is2009MaterialsEnabled and beforeIt(year) then
						is2009MaterialsEnabled = false
						m09CB.Text = ""
						config.is2009MaterialsEnabled = false
					end

					-- (smooth plastic / plastic off first, their parts back, so the real materials are kept)
					local wasSmooth, wasPlastic = isSmoothPlasticEnabled, isPlasticEnabled
					if wasSmooth then
						isSmoothPlasticEnabled = false
						spCB.Text = ""
						config.isSmoothPlasticEnabled = false
					end
					if wasPlastic then
						isPlasticEnabled = false
						plCB.Text = ""
						config.isPlasticEnabled = false
					end
					if wasSmooth or wasPlastic then
						restoreFirst = function()
							if wasSmooth then pcall(restoreSmooth) end
							if wasPlastic then pcall(restorePlastic) end
						end
					end

					-- (legacy materials turns the 2022 material system off, which custom materials need)
					if isLegacyMaterialsEnabled then
						isLegacyMaterialsEnabled = false
						lmCB.Text = ""
						config.isLegacyMaterialsEnabled = false
						task.spawn(function() pcall(restoreLegacy) end)
					end

				else

					eraPlasticEnabled[year] = false
					eraCB[year].Text = ""
				end

				task.spawn(function()
					if restoreFirst then restoreFirst() end
					rebuildPlastics()
				end)

				config["is" .. year .. "MaterialsEnabled"] =
					eraPlasticEnabled[year]

				saveConfig()
			end
		)
	end

	------------------------------------------------------------
	-- 2016 MATERIAL BUTTON (turns 2009 materials off)
	------------------------------------------------------------
	m16CB.MouseButton1Click:Connect(
		function()

			playClick()

			if not is2016MaterialsEnabled then

				is2016MaterialsEnabled = true
				m16CB.Text = "✓"

				local was2009 = is2009MaterialsEnabled

				if was2009 then
					is2009MaterialsEnabled = false
					m09CB.Text = ""
					config.is2009MaterialsEnabled = false
				end

				task.spawn(function()
					if was2009 then
						rebuildPlastics()
					end
					pcall(apply2016)
				end)

			else

				is2016MaterialsEnabled = false
				m16CB.Text = ""

				task.spawn(function()
					pcall(restore2016)
				end)
			end

			config.is2016MaterialsEnabled =
				is2016MaterialsEnabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- LEGACY MATERIAL BUTTON
	------------------------------------------------------------
	lmCB.MouseButton1Click:Connect(
		function()

			playClick()

			if not isLegacyMaterialsEnabled then

				isLegacyMaterialsEnabled = true
				lmCB.Text = "✓"

				-- (the 2005 / 2006 / 2008 / 2010 materials need the 2022 material system this turns off)
				local wasEra = false
				for _, year in ipairs(ERA_PLASTIC_YEARS) do
					if eraPlasticEnabled[year] then
						wasEra = true
						eraPlasticEnabled[year] = false
						eraCB[year].Text = ""
						config["is" .. year .. "MaterialsEnabled"] = false
					end
				end

				task.spawn(function()
					if wasEra then
						rebuildPlastics()
					end
					pcall(applyLegacy)
				end)

			else

				isLegacyMaterialsEnabled = false
				lmCB.Text = ""

				task.spawn(function()
					pcall(restoreLegacy)
				end)
			end

			config.isLegacyMaterialsEnabled =
				isLegacyMaterialsEnabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- NO SHADOWS BUTTON
	------------------------------------------------------------
	shCB.MouseButton1Click:Connect(
		function()

			playClick()

			if not isNoShadowsEnabled then

				isNoShadowsEnabled = true
				shCB.Text = "✓"

				task.spawn(function()
					pcall(applyNoShadows)
				end)

			else

				isNoShadowsEnabled = false
				shCB.Text = ""

				task.spawn(function()
					pcall(restoreShadows)
				end)
			end

			config.isNoShadowsEnabled =
				isNoShadowsEnabled

			saveConfig()
		end
	)

	------------------------------------------------------------
	-- 2008 SKYBOX BUTTON
	------------------------------------------------------------
	if skyboxCheckbox2008 then

		skyboxCheckbox2008.MouseButton1Click:Connect(
			function()

				playClick()

				task.defer(function()

					if skyboxCheckbox2008.Text == "✓" then

						if isSkybox2013Enabled then

							isSkybox2013Enabled = false
							sky2013CB.Text = ""

							config.isSkybox2013Enabled =
								false

							saveConfig()
						end

						if isSkybox2009Enabled then
							isSkybox2009Enabled = false
							sky2009CB.Text = ""
							config.isSkybox2009Enabled = false
							saveConfig()
						end

						task.spawn(function()
							pcall(apply2008)
						end)

					else

						task.spawn(function()
							pcall(
								restoreOriginalSky
							)
						end)
					end
				end)
			end
		)
	end

	------------------------------------------------------------
	-- UNSELECT ALL (called by Hammer stuff 2's "unselect all"
	-- button through getgenv().BPHammer1UnselectAll)
	-- Turns off every option of this script the same way
	-- unticking it would. Dropdowns stay open or closed as they
	-- are; only the boxes change.
	------------------------------------------------------------
	local unselecting = false

	local function unselectAll()
		if unselecting then
			return
		end
		unselecting = true

		local restores = {}

		if isSkybox2013Enabled then
			isSkybox2013Enabled = false
			sky2013CB.Text = ""
			config.isSkybox2013Enabled = false
			table.insert(restores, restoreOriginalSky)
		end

		if isSkybox2009Enabled then
			isSkybox2009Enabled = false
			sky2009CB.Text = ""
			config.isSkybox2009Enabled = false
			table.insert(restores, restoreOriginalSky)
		end

		if isRemoveLightingEnabled then
			isRemoveLightingEnabled = false
			rlCB.Text = ""
			config.isRemoveLightingEnabled = false
			table.insert(restores, restoreLighting)
		end

		if isSmoothPlasticEnabled then
			isSmoothPlasticEnabled = false
			spCB.Text = ""
			config.isSmoothPlasticEnabled = false
			table.insert(restores, restoreSmooth)
		end

		if isPlasticEnabled then
			isPlasticEnabled = false
			plCB.Text = ""
			config.isPlasticEnabled = false
			table.insert(restores, restorePlastic)
		end

		-- (the year plastic first, then 2009 under it)
		for _, year in ipairs(ERA_PLASTIC_YEARS) do
			if eraPlasticEnabled[year] then
				eraPlasticEnabled[year] = false
				eraCB[year].Text = ""
				config["is" .. year .. "MaterialsEnabled"] = false
				table.insert(restores, restoreEraPlastic)
			end
		end

		if is2009MaterialsEnabled then
			is2009MaterialsEnabled = false
			m09CB.Text = ""
			config.is2009MaterialsEnabled = false
			table.insert(restores, restore2009)
		end

		if is2016MaterialsEnabled then
			is2016MaterialsEnabled = false
			m16CB.Text = ""
			config.is2016MaterialsEnabled = false
			table.insert(restores, restore2016)
		end

		if isLegacyMaterialsEnabled then
			isLegacyMaterialsEnabled = false
			lmCB.Text = ""
			config.isLegacyMaterialsEnabled = false
			table.insert(restores, restoreLegacy)
		end

		if isNoShadowsEnabled then
			isNoShadowsEnabled = false
			shCB.Text = ""
			config.isNoShadowsEnabled = false
			table.insert(restores, restoreShadows)
		end

		saveConfig()

		-- One after another, so restores that touch the same
		-- parts (the material options) don't run over each other.
		task.spawn(function()
			for _, restore in ipairs(restores) do
				pcall(restore)
			end
			unselecting = false
		end)

		return #restores
	end

	do
		local genv = (getgenv and getgenv()) or _G
		genv.BPHammer1UnselectAll = unselectAll
	end

	------------------------------------------------------------
	-- HELP SYSTEM
	------------------------------------------------------------
	local function showHelp(text)

		if not infoPanel
			or not infoPanel.Parent
		then
			return
		end

		local textObject =
			infoPanel:FindFirstChild(
				"InfoText",
				true
			)

		if not textObject then
			return
		end

		pcall(function()

			textObject.Text =
				tostring(text)

			local length =
				#tostring(text)

			if length <= 50 then
				textObject.TextSize = 18

			elseif length >= 250 then
				textObject.TextSize = 12

			else
				textObject.TextSize =
					math.floor(
						18 -
						((length - 50) / 200) * 6
					)
			end

			infoPanel.Visible = true
		end)
	end

	local function hideHelp()

		if infoPanel
			and infoPanel.Parent
		then

			pcall(function()
				infoPanel.Visible = false
			end)
		end
	end

	------------------------------------------------------------
	-- HELP BUTTONS
	------------------------------------------------------------
	sky2009Help.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Applies the 2009 Roblox skybox: null_plainsky, Roblox's sky from 2009 to 2013."
			)
		end
	)

	sky2013Help.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Applies the 2013 Roblox skybox."
			)
		end
	)

	rlHelp.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Disables local light sources and selected modern lighting effects."
			)
		end
	)

	materialsHelp.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Press the arrow to open the material options: smooth plastic, plastic, the 2005 / 2006 / 2008 / 2010 plastic (one at a time), 2009 and 2016 materials, and legacy materials."
			)
		end
	)

	spHelp.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Changes normal Plastic parts to SmoothPlastic. Turns off plastic."
			)
		end
	)

	plHelp.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Sets every part's material to SmoothPlastic, including new parts. Disabling restores the original materials. Turns off smooth plastic."
			)
		end
	)

	m09Help.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Applies the available 2009-style material textures through MaterialService."
			)
		end
	)

	for _, year in ipairs(ERA_PLASTIC_YEARS) do
		eraHelp[year].MouseButton1Click:Connect(
			function()
				playClick()
				showHelp(
					"The " .. year .. " plastic, as FWM has it: every part is made SmoothPlastic with that year's shiny"
						.. " material on it (its roughness"
						.. (ERA_PLASTICS[year].metalness and " and metalness" or "")
						.. " pictures), new parts too. One year at a time; "
						.. (year == "2010" and "works together with 2009 materials (then only the plastic parts change)."
							or "turns off 2009 materials (it came before them).")
						.. " Smooth plastic and plastic can't be ticked while it is on."
						.. " Untick to put every part's own material back."
				)
			end
		)
	end

	m16Help.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"The material textures Roblox used before 2022 (bricks, wood, grass, metal...), on parts and terrain. Turns off 2009 materials."
			)
		end
	)

	lmHelp.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Turns off Roblox's newer 2022 material system when the client permits it."
			)
		end
	)

	shHelp.MouseButton1Click:Connect(
		function()
			playClick()
			showHelp(
				"Disables GlobalShadows and CastShadow on workspace parts."
			)
		end
	)

	------------------------------------------------------------
	-- APPLY SAVED SETTINGS
	------------------------------------------------------------
	task.spawn(function()

		task.wait(0.25)

		if isSkybox2013Enabled then
			pcall(apply2013)
		elseif isSkybox2009Enabled then
			pcall(applySkybox2009)
		end

		if isRemoveLightingEnabled then
			pcall(applyRemoveLighting)
		end

		-- (a saved year's plastic: smooth plastic / plastic stay off, they can't be on with it)
		if anyEraPlasticOn() and (isSmoothPlasticEnabled or isPlasticEnabled) then
			isSmoothPlasticEnabled, isPlasticEnabled = false, false
			spCB.Text, plCB.Text = "", ""
			config.isSmoothPlasticEnabled, config.isPlasticEnabled = false, false
			saveConfig()
		end

		if isSmoothPlasticEnabled then
			pcall(applySmooth)
		elseif isPlasticEnabled then
			pcall(applyPlastic)
		end

		if is2016MaterialsEnabled then
			pcall(apply2016)
		end

		local savedEra = nil
		for _, year in ipairs(ERA_PLASTIC_YEARS) do
			if eraPlasticEnabled[year] and not savedEra then
				savedEra = year
			end
		end

		-- (2009 underneath first, then the year's plastic over it)
		if is2009MaterialsEnabled and not is2016MaterialsEnabled
			and not (savedEra and beforeIt(savedEra)) then
			pcall(apply2009)
		end
		if savedEra then
			pcall(applyEraPlastic, savedEra)
		end

		if isLegacyMaterialsEnabled then
			pcall(applyLegacy)
		end

		if isNoShadowsEnabled then
			pcall(applyNoShadows)
		end
	end)

	------------------------------------------------------------
	-- FINAL STATUS
	------------------------------------------------------------
	print("==================================================")
	print("[Bloxy Paradox] Addon loaded successfully.")
	print("[Bloxy Paradox] 2009 Skybox:", isSkybox2009Enabled)
	print("[Bloxy Paradox] 2013 Skybox:", isSkybox2013Enabled)
	print("[Bloxy Paradox] Remove Lighting:", isRemoveLightingEnabled)
	print("[Bloxy Paradox] Smooth Plastic:", isSmoothPlasticEnabled)
	print("[Bloxy Paradox] Plastic:", isPlasticEnabled)
	print("[Bloxy Paradox] 2009 Materials:", is2009MaterialsEnabled)
	print("[Bloxy Paradox] 2016 Materials:", is2016MaterialsEnabled)
	for _, year in ipairs(ERA_PLASTIC_YEARS) do
		print("[Bloxy Paradox] " .. year .. " Materials:", eraPlasticEnabled[year])
	end
	print("[Bloxy Paradox] Legacy Materials:", isLegacyMaterialsEnabled)
	print("[Bloxy Paradox] No Shadows:", isNoShadowsEnabled)
	print("==================================================")

end)