--[[ CHAT BAR (Addtion-Scripts) ]]
-- Hammer stuff 2's "chatbar", for the old GUIs on a phone or tablet:
--   * 2012 / 2013 (and 2014): their chat script shows a "Chat" button on a touch screen ("ChatTouchFrame") instead
--     of its bar. This hides that button and puts back the bar they have on a PC: a black strip along the bottom
--     of the screen, "To chat click here or press "/" key". Tapping it (or "/") lets you type; sending puts the
--     message in the chat, the same way their own bar does.
--   * 2015 early: its chat makes that bar itself ("ChatBarContainer"), and E2015 Gui.lua keeps it hidden on
--     phones unless BPChatBar is set on NewRobloxGui. This sets it, and hides the Chat button
--     ("TouchDeviceChatButton").
-- Nothing is done for the 2013 mobile GUI or the 2011 GUI (it has its own bar), nor on a PC.
-- While the bar shows, nothing of the GUI is left under it: on a phone the 2012 / 2013 GUIs put their Menu / Exit
-- buttons and zoom buttons right at the bottom, and Bloxy's 2013 health bar sits 4 pixels from the bottom, all in
-- the bar's strip. Each such thing is lifted just enough to clear the bar (and put back when the bar goes).
-- (Addtion-Scripts) NO CHAT AT ALL: on a phone with one of the early 2010s GUIs (2011 - 2014, 2013 mobile), when there is
-- no way to chat on screen for 4 s (no chat button or bar of the GUI's, and Roblox's own chat switched off: the GUI
-- didn't load, or has no button), the bar shows by itself. The loader starts this file for that alone
-- (getgenv().BPChatBarAuto), with the hammer's "chatbar" off too.
-- getgenv().BPChatBar = { Enable, Disable, IsOn, StartAuto }

local Env = (getgenv and getgenv()) or _G
if Env.BPChatBar and type(Env.BPChatBar.Destroy) == "function" then
	pcall(Env.BPChatBar.Destroy)
elseif Env.BPChatBar and type(Env.BPChatBar.Disable) == "function" then
	pcall(Env.BPChatBar.Disable)
end

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local UserInputService = game:GetService("UserInputService")
local TextChatService = game:GetService("TextChatService")

local GUI_NAME = "ParadoxChatBar" -- ("Paradox" in the name: the game GUI hider leaves it alone)
local BAR_HEIGHT = 20 -- (the strip the old GUIs keep along the bottom for it)
local HINT = "To chat click here or press \"/\" key"

local on = false          -- the hammer's "chatbar" (the GUI's Chat button becomes the bar)
local running = false     -- the watch loop (with "chatbar" on, or for NO CHAT AT ALL)
local noChatSince = nil
local lastLook, lastNoChat = 0, false
local connections = {}
local gui, hint, box = nil, nil, nil
local hiddenButtons = setmetatable({}, { __mode = "k" }) -- the GUI's chat button -> its watcher
local markedGui = nil -- the 2015 early NewRobloxGui given BPChatBar

local function connect(signal, fn)
	local ok, c = pcall(function() return signal:Connect(fn) end)
	if ok and c then table.insert(connections, c) end
	return c
end

local function topbarPick()
	for _, value in ipairs({ Env.BloxyTopbarPick, Env.BP_PendingTopbar, Env.BloxyTopbarRaw }) do
		if value ~= nil and tostring(value) ~= "" and tostring(value) ~= "nil" then
			return string.lower(tostring(value))
		end
	end
	return nil
end

local function holders()
	local list = { CoreGui }
	pcall(function()
		local hui = gethui and gethui()
		if hui and hui ~= CoreGui then table.insert(list, hui) end
	end)
	pcall(function()
		local playerGui = Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui")
		if playerGui then table.insert(list, playerGui) end
	end)
	return list
end

-- the 2013 mobile GUI: left alone
local function mobile2013()
	local pick = topbarPick()
	if pick and string.find(pick, "mobile", 1, true) then return true end
	for _, holder in ipairs(holders()) do
		-- (not LegacyTouchControls: that is Mobile Controls.lua now, which can be on with any GUI)
		if holder:FindFirstChild("LegacyMobileUI_FunctionalReplacement") then
			return true
		end
	end
	return false
end

-- the 2011 GUI: it has its own bar
local function gui2011()
	for _, holder in ipairs(holders()) do
		if holder:FindFirstChild("Early2011Gui") then return true end
	end
	return false
end

-- The old GUI on screen and what to do there:
--   "own"  (2015 early): its chat made its own bar; it gets BPChatBar, and its Chat button (if any) is hidden
--   "ours" (2012 / 2013 / 2014): only a Chat button; it is hidden and our bar shown
-- (on a PC this changes nothing: 2015 early's bar always shows there, and the others make their bar, not the button)
local function findLegacy()
	if mobile2013() or gui2011() then return nil end
	for _, holder in ipairs(holders()) do
		for _, legacy in ipairs(holder:GetChildren()) do
			if legacy.Name == "NewRobloxGui" then
				if legacy:FindFirstChild("ChatBarContainer") then
					return "own", legacy, legacy:FindFirstChild("TouchDeviceChatButton")
				end
				local button = legacy:FindFirstChild("ChatTouchFrame", true)
				if button and not legacy:FindFirstChild("ClickToChat", true) then
					return "ours", legacy, button
				end
			end
		end
	end
	return nil
end

-- NO CHAT AT ALL (see the top)
local OLD_PICKS = { "2011", "2012", "2013", "2014" }
local function oldGuiOnPhone()
	if not (UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled) then return false end
	local pick = topbarPick()
	if not pick then return false end
	for _, year in ipairs(OLD_PICKS) do
		if string.find(pick, year, 1, true) then return true end
	end
	return false
end
local function modernChatUsable()
	local ok, usable = pcall(function()
		local StarterGui = game:GetService("StarterGui")
		if not StarterGui:GetCoreGuiEnabled(Enum.CoreGuiType.Chat) then return false end
		local config = TextChatService:FindFirstChildOfClass("ChatInputBarConfiguration")
		if config and not config.Enabled then return false end
		local exp = CoreGui:FindFirstChild("ExperienceChat")
		return exp ~= nil and (not exp:IsA("LayerCollector") or exp.Enabled)
	end)
	return ok and usable == true
end
local function shownOnScreen(obj)
	local node = obj
	while node and node ~= game do
		if node:IsA("GuiObject") and not node.Visible then return false end
		if node:IsA("LayerCollector") then return node.Enabled end
		node = node.Parent
	end
	return false
end
local function oldChatOnScreen()
	for _, holder in ipairs(holders()) do
		for _, top in ipairs(holder:GetChildren()) do
			if top ~= gui and top.Name ~= "ExperienceChat" and top:IsA("LayerCollector") and top.Enabled then
				for _, d in ipairs(top:GetDescendants()) do
					if d:IsA("TextBox") or d:IsA("GuiButton") or d:IsA("Frame") then
						local name = string.lower(d.Name)
						local text = (d:IsA("TextBox") or d:IsA("TextButton")) and string.lower(d.Text or "") or ""
						local place = d:IsA("TextBox") and string.lower(d.PlaceholderText or "") or ""
						if (string.find(name, "chat", 1, true) or string.find(text, "to chat", 1, true)
							or string.find(place, "chat", 1, true)) and (d:IsA("TextBox") or d:IsA("GuiButton")
							or string.find(name, "touch", 1, true)) and shownOnScreen(d) then
							return true
						end
					end
				end
			end
		end
	end
	return false
end
local function noChatAtAll()
	if not (Env.BPChatBarAuto and oldGuiOnPhone()) then noChatSince = nil return false end
	local now = os.clock()
	if now - lastLook >= 2 then
		lastLook = now
		lastNoChat = not modernChatUsable() and not oldChatOnScreen()
	end
	if not lastNoChat then noChatSince = nil return false end
	noChatSince = noChatSince or now
	return now - noChatSince >= 4
end

local function mark(legacy)
	if markedGui == legacy then return end
	if markedGui then pcall(function() markedGui:SetAttribute("BPChatBar", nil) end) end
	markedGui = legacy
	if legacy then pcall(function() legacy:SetAttribute("BPChatBar", true) end) end
end

local function hideButton(button)
	if hiddenButtons[button] then return end
	button.Visible = false
	hiddenButtons[button] = button:GetPropertyChangedSignal("Visible"):Connect(function()
		if on and button.Visible then button.Visible = false end
	end)
end

local function showButtons()
	for button, watcher in pairs(hiddenButtons) do
		pcall(function() watcher:Disconnect() end)
		pcall(function() button.Visible = true end)
	end
	table.clear(hiddenButtons)
end

-- LIFTING what the bar would cover: the GUI's own things along the bottom (Menu / Exit, the zoom buttons, the
-- Backpack button) and Bloxy's health bar (Old Health Bar's follows it). Each is moved up by as much as it reaches
-- into the bar's strip, plus 2 pixels. When something else moves it (the GUI after a new screen size, Old Gui Fix
-- putting 2012's health bar next to its Backpack button) it is let go, and looked at again a second later: lifted
-- from its new place only if that is still under the bar (so two scripts never keep moving the same thing).
local lifted = setmetatable({}, { __mode = "k" }) -- thing -> { base = its own position, ours = where we put it, conn }
local LIFT_GAP = 2

local function bottomGap(obj)
	local holder = obj:FindFirstAncestorWhichIsA("LayerCollector")
	if not (holder and holder:IsA("GuiBase2d")) then return nil end
	return (holder.AbsolutePosition.Y + holder.AbsoluteSize.Y) - (obj.AbsolutePosition.Y + obj.AbsoluteSize.Y), holder
end

local function liftOne(obj)
	if lifted[obj] or not obj:IsA("GuiObject") or not obj.Visible then return end
	local gap, holder = bottomGap(obj)
	if not gap then return end
	local need = BAR_HEIGHT + LIFT_GAP - gap
	if need <= 0 then return end -- (clear of the bar already)
	local size = obj.AbsoluteSize
	-- only small things along the bottom: not a whole-screen frame, window or shade
	if size.Y > holder.AbsoluteSize.Y * 0.4 or size.X > holder.AbsoluteSize.X * 0.7 or size.Y < 2 then return end
	local rec = { base = obj.Position, need = math.ceil(need) }
	local function ours()
		local b = rec.base
		return UDim2.new(b.X.Scale, b.X.Offset, b.Y.Scale, b.Y.Offset - rec.need)
	end
	rec.ours = ours()
	lifted[obj] = rec
	rec.conn = obj:GetPropertyChangedSignal("Position"):Connect(function()
		if obj.Position == rec.ours then return end -- (our own change)
		-- moved by something else: let go (the next look lifts it again only if it is still under the bar)
		pcall(function() rec.conn:Disconnect() end)
		if lifted[obj] == rec then lifted[obj] = nil end
	end)
	obj.Position = rec.ours
end

local function dropLifts()
	for obj, rec in pairs(lifted) do
		pcall(function() rec.conn:Disconnect() end)
		pcall(function()
			if obj.Position == rec.ours then obj.Position = rec.base end
		end)
	end
	table.clear(lifted)
end

local function liftAll(legacy)
	local controls = legacy:FindFirstChild("ControlFrame")
	for _, parent in ipairs({ legacy, controls }) do
		if parent then
			for _, child in ipairs(parent:GetChildren()) do
				if child:IsA("GuiObject") and child ~= controls then pcall(liftOne, child) end
			end
		end
	end
	for _, holder in ipairs(holders()) do
		local healthGui = holder:FindFirstChild("CustomHealthGui")
		local frame = healthGui and healthGui:FindFirstChild("HealthFrame")
		if frame then pcall(liftOne, frame) end
	end
end

local function send(text)
	text = string.gsub(text or "", "^%s+", "")
	text = string.gsub(text, "%s+$", "")
	if text == "" then return end
	task.spawn(function()
		local sent = false
		pcall(function()
			if TextChatService.ChatVersion == Enum.ChatVersion.TextChatService then
				local channels = TextChatService:FindFirstChild("TextChannels")
				local general = channels and channels:FindFirstChild("RBXGeneral")
				if general then
					general:SendAsync(text)
					sent = true
				end
			end
		end)
		if not sent then
			-- (the old chat)
			pcall(function()
				local events = game:GetService("ReplicatedStorage"):FindFirstChild("DefaultChatSystemChatEvents")
				local request = events and events:FindFirstChild("SayMessageRequest")
				if request then request:FireServer(text, "All") end
			end)
		end
	end)
end

local function makeBar()
	gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 101 -- (just above the old GUIs, which are 100)
	gui.Enabled = false

	box = Instance.new("TextBox")
	box.Name = "ChatBar"
	box.AnchorPoint = Vector2.new(0, 1)
	box.Position = UDim2.new(0, 0, 1, 0)
	box.Size = UDim2.new(1, 0, 0, BAR_HEIGHT)
	box.BackgroundColor3 = Color3.new(0, 0, 0)
	box.BackgroundTransparency = 0.25
	box.BorderSizePixel = 0
	box.ClearTextOnFocus = false
	box.Text = ""
	box.TextColor3 = Color3.new(1, 1, 1)
	box.TextXAlignment = Enum.TextXAlignment.Left
	box.Font = Enum.Font.Arial
	box.TextSize = 14
	box.ZIndex = 1
	box.Parent = gui
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 4)
	pad.Parent = box

	hint = Instance.new("TextButton")
	hint.Name = "ClickToChat"
	hint.AnchorPoint = Vector2.new(0, 1)
	hint.Position = UDim2.new(0, 4, 1, 0)
	hint.Size = UDim2.new(1, -4, 0, BAR_HEIGHT)
	hint.BackgroundTransparency = 1
	hint.Text = HINT
	hint.TextColor3 = Color3.new(1, 1, 0.9)
	hint.TextXAlignment = Enum.TextXAlignment.Left
	hint.Font = Enum.Font.Arial
	hint.TextSize = 14
	hint.ZIndex = 2
	hint.Parent = gui

	local function focus()
		if not (gui and gui.Enabled) then return end
		hint.Visible = false
		box:CaptureFocus()
	end
	connect(hint.MouseButton1Click, focus)
	connect(box.Focused, function() hint.Visible = false end)
	connect(box.FocusLost, function(enterPressed)
		if enterPressed then send(box.Text) end
		box.Text = ""
		hint.Visible = true
	end)
	connect(UserInputService.InputBegan, function(input, processed)
		if processed or input.KeyCode ~= Enum.KeyCode.Slash then return end
		task.wait(0.05)
		focus()
	end)

	local ok = pcall(function() gui.Parent = CoreGui end)
	if not ok or not gui.Parent then
		local hui = nil
		pcall(function() hui = gethui and gethui() end)
		gui.Parent = hui or (Players.LocalPlayer and Players.LocalPlayer:FindFirstChildOfClass("PlayerGui"))
	end
end

local api = {}

local function startLoop()
	if running then return end
	running = true
	if not gui then makeBar() end
	local said = {}
	task.spawn(function()
		while running do
			local mode, legacy, button = nil, nil, nil
			if on then
				mode, legacy, button = findLegacy()
				mark(mode == "own" and legacy or nil)
				if button then
					pcall(hideButton, button)
				elseif not mode then
					showButtons()
				end
			end
			local wanted = on and mode == "ours"
			if wanted then
				pcall(liftAll, legacy)
			else
				dropLifts()
			end
			-- (NO CHAT AT ALL: the bar by itself)
			if not wanted and gui then
				local ok, none = pcall(noChatAtAll)
				if ok and none then
					wanted = true
					if not said.none then
						said.none = true
						print("[Chat Bar] no way to chat on screen with this GUI: the chat bar along the bottom is shown")
					end
				end
			end
			if gui and gui.Enabled ~= wanted then
				gui.Enabled = wanted
				if not wanted and box and box:IsFocused() then pcall(function() box:ReleaseFocus() end) end
			end
			if mode and not said[mode] then
				said[mode] = true
				print(mode == "own" and "[Chat Bar] 2015 early: its chat bar along the bottom is shown, the Chat button hidden"
					or "[Chat Bar] the Chat button is now a chat bar along the bottom")
			end
			task.wait(1)
		end
	end)
end

function api.Enable()
	if on then return end
	on = true
	startLoop()
	print("[Chat Bar] On: in the 2012 / 2013 / 2015 early GUIs on a touch screen the Chat button becomes a chat bar")
end

-- only NO CHAT AT ALL (the loader, with the hammer's "chatbar" off)
function api.StartAuto()
	Env.BPChatBarAuto = true
	startLoop()
end

function api.Disable()
	on = false
	mark(nil)
	showButtons()
	dropLifts()
	if Env.BPChatBarAuto then
		print("[Chat Bar] Off: the GUI's own Chat button is back (the bar still shows where there is no way to chat at all)")
		return
	end
	running = false
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	table.clear(connections)
	if gui then pcall(function() gui:Destroy() end) end
	gui, hint, box = nil, nil, nil
	print("[Chat Bar] Off: the GUI's own Chat button is back")
end

-- (a new copy replaces this one completely)
function api.Destroy()
	on = false
	running = false
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	table.clear(connections)
	mark(nil)
	showButtons()
	dropLifts()
	if gui then pcall(function() gui:Destroy() end) end
	gui, hint, box = nil, nil, nil
end

function api.IsOn()
	return on
end

Env.BPChatBar = api
if Env.BPChatBarStartAuto then
	Env.BPChatBarStartAuto = nil
	api.StartAuto()
else
	api.Enable()
end
