-- [[ 2023 INVITE MENU — "Invite friends" opens the dark 2023 "Invite Friends" popup ]]
-- The user's video: in the GUIs before 2023 new (2019, 2021, 2023 old), "Invite friends to join" in the escape menu
-- opened an old full-page invite list ("<  Invite Friends", "Share Invite Link", rows of friends). The user wants the
-- popup 2023 new shows: the dark "Invite Friends" window with "Share with people you know", friends and the games
-- they are in, sized to fit the screen (phone or PC).
--
-- That popup is Roblox's own invite prompt (SocialService:PromptGameInvite) with the three invite flags on, which the
-- loader and the 2021 / 2023 old GUIs now set. This file puts an invisible button over every escape menu's
-- "Invite friends to ..." row, so tapping it opens that popup instead of the old list. While the popup is up the
-- escape menu is hidden (as in 2023 new), and it comes back when the popup is closed.
-- The loader runs it for every GUI before 2023 new, and the 2021 / 2023 old GUIs' payloads run it too (after their
-- rejoin only the payload runs, not the loader); 2023 old also patches its menu's invite row to call
-- getgenv().BPOpenInvite2023. Running it again replaces the earlier copy.
local Env = (getgenv and getgenv()) or _G
if type(Env.__BPInvite2023Cleanup) == "function" then pcall(Env.__BPInvite2023Cleanup) end

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local SocialService = game:GetService("SocialService")

local COVER_NAME = "BPInvite2023Cover"
-- (the escape menus' own invite row names; the text is checked too, for the ones built without a name)
local ROW_NAMES = { InviteFriendsToJoin = true, InviteFriendsButton = true, ShareGameButton = true, InviteFriends = true }
-- (other ScreenGuis of the 2019 menu that are drawn around it: hidden with it)
local MENU_EXTRAS = { "Legacy2019Backdrop", "Legacy2019MenuCloseGui" }
local RESTORE_AFTER = 300 -- seconds: the menu comes back by itself if Roblox never says the popup closed

local connections = {}
local covers = {}
local hidden = {} -- [ScreenGui] = true while the popup is up
local restoreToken = 0

local function say(text) print("[2023 Invite Menu] " .. text) end

local function isInviteText(text)
	if type(text) ~= "string" then return false end
	text = string.lower(text)
	return string.find(text, "invite friends to", 1, true) ~= nil
end

local function restoreMenu()
	restoreToken = restoreToken + 1
	for gui in pairs(hidden) do
		pcall(function() gui.Enabled = true end)
	end
	hidden = {}
end

local function hideMenu(from)
	local screen = from and (from:IsA("ScreenGui") and from or from:FindFirstAncestorWhichIsA("ScreenGui"))
	local list = { screen }
	for _, name in ipairs(MENU_EXTRAS) do
		local extra = CoreGui:FindFirstChild(name)
		if extra and extra:IsA("ScreenGui") then table.insert(list, extra) end
	end
	for _, gui in ipairs(list) do
		if gui and gui.Enabled then
			hidden[gui] = true
			gui.Enabled = false
		end
	end
	restoreToken = restoreToken + 1
	local token = restoreToken
	task.delay(RESTORE_AFTER, function()
		if token == restoreToken then restoreMenu() end
	end)
end

-- Opens the popup (hiding the menu `from` is in). True when it opened. Also called by the 2023 escape menu itself:
-- the 2021 / 2023 old GUIs patch its "Invite friends to join" row to call this first.
local function openPrompt(from)
	local player = Players.LocalPlayer
	if not player then return false end
	-- (the 2023 escape menu hides Roblox's own settings menu, which the popup opens in: it opens it its own way)
	local esc = CoreGui:FindFirstChild("Settings2016Gui")
	if type(Env.BPEscShowNative) == "function" and (from == nil or from == esc or (esc and from:IsDescendantOf(esc))) then
		Env.BPEscShowNative(function() SocialService:PromptGameInvite(player) end, "invite")
		say("the 2023 invite popup is asked for (through the escape menu)")
		return true
	end
	pcall(hideMenu, from or esc)
	local ok, err = pcall(function() SocialService:PromptGameInvite(player) end)
	if ok then
		say("the 2023 invite popup is open")
		return true
	end
	restoreMenu()
	warn("[2023 Invite Menu] Roblox's invite popup didn't open (" .. tostring(err) .. "): the menu's own list is used")
	return false
end
Env.BPOpenInvite2023 = openPrompt

local function openPopup(row, cover)
	if not openPrompt(row) then
		-- (this client won't open it: the menu's own invite list is used from now on)
		covers[cover] = nil
		pcall(function() cover:Destroy() end)
	end
end

local function clickableOf(obj)
	if obj:IsA("GuiButton") then return obj end
	local up = obj.Parent
	for _ = 1, 3 do
		if not up or not up:IsA("GuiObject") then return nil end
		if up:IsA("GuiButton") then return up end
		up = up.Parent
	end
	return nil
end

local function coverRow(row)
	if not row or not row:IsA("GuiButton") or row:FindFirstChild(COVER_NAME) then return end
	local cover = Instance.new("TextButton")
	cover.Name = COVER_NAME
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.Selectable = false
	cover.Size = UDim2.fromScale(1, 1)
	cover.Position = UDim2.fromScale(0, 0)
	cover.ZIndex = row.ZIndex + 20
	cover.Parent = row
	covers[cover] = true
	table.insert(connections, cover.Activated:Connect(function() openPopup(row, cover) end))
	table.insert(connections, cover.AncestryChanged:Connect(function()
		if not cover:IsDescendantOf(game) then covers[cover] = nil end
	end))
end

local function check(obj)
	if obj.Name == COVER_NAME then return end
	if obj:IsA("GuiButton") and ROW_NAMES[obj.Name] then
		coverRow(obj)
		return
	end
	if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and isInviteText(obj.Text) then
		coverRow(clickableOf(obj))
	end
end

local function watch(root)
	if not root then return end
	for _, obj in ipairs(root:GetDescendants()) do pcall(check, obj) end
	table.insert(connections, root.DescendantAdded:Connect(function(obj)
		pcall(check, obj)
		-- (a label whose text is filled in just after it is made)
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			task.defer(function() pcall(check, obj) end)
		end
	end))
end

pcall(function()
	table.insert(connections, SocialService.GameInvitePromptClosed:Connect(function(player)
		if player == Players.LocalPlayer then restoreMenu() end
	end))
end)

watch(CoreGui)
task.spawn(function()
	local player = Players.LocalPlayer
	while not player do task.wait() player = Players.LocalPlayer end
	watch(player:WaitForChild("PlayerGui", 30))
end)

Env.__BPInvite2023Cleanup = function()
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	connections = {}
	for cover in pairs(covers) do pcall(function() cover:Destroy() end) end
	covers = {}
	restoreMenu()
	if Env.BPOpenInvite2023 == openPrompt then Env.BPOpenInvite2023 = nil end
	Env.__BPInvite2023Cleanup = nil
end

say("on: \"Invite friends\" opens the 2023 invite popup")
