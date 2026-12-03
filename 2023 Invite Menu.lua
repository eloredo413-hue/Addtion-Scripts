-- [[ 2023 INVITE MENU — the 2023 old escape menu's invite page, in the older GUIs ]]
-- The user: "Invite friends" in the 2023 old escape menu opens its own invite page; the older GUIs (2019, 2021 and the
-- rest before 2023 new) must open that same page, sized for their screen. This is that page, rebuilt on its own from the
-- 2023 old menu (2023_esc_menu.lua v5.8, its new invite layout): the dark shield, "<" back, "Invite Friends", the search
-- box, the "Share Invite Link" row and a row per friend (round avatar, presence dot, name, @username, Invite), the
-- friends sorted as it sorts them (in experience, online, in Studio, offline).
--
-- An invisible button goes over every older menu's "Invite friends to ..." row: tapping it hides that menu and opens this
-- page; "<" closes it and brings the menu back. The 2023 old menu itself is left alone (it has this page already).
-- The loader runs this for every GUI before 2023 new, and the 2021 / 2023 old GUIs' payloads run it after their rejoin.
-- Running it again replaces the earlier copy.
local Env = (getgenv and getgenv()) or _G
if type(Env.__BPInvite2023Cleanup) == "function" then pcall(Env.__BPInvite2023Cleanup) end

local Players = game:GetService("Players")
local CoreGui = game:GetService("CoreGui")
local SocialService = game:GetService("SocialService")
local StarterGui = game:GetService("StarterGui")
local UserInputService = game:GetService("UserInputService")

local COVER_NAME = "BPInvite2023Cover"
local ESC_2023 = "Settings2016Gui" -- the 2023 old menu: it keeps its own page
local ROW_NAMES = { InviteFriendsToJoin = true, InviteFriendsButton = true, ShareGameButton = true, inviteFriendsButton = true }
local MENU_EXTRAS = { "Legacy2019Backdrop", "Legacy2019MenuCloseGui" } -- drawn around the 2019 menu: hidden with it

-- (the 2023 old menu's values)
local SHIELD_COLOR = Color3.new(41 / 255, 41 / 255, 41 / 255)
local SHIELD_TRANSPARENCY = 0.2
local BUTTON_IMAGE = "rbxasset://textures/ui/Settings/MenuBarAssets/MenuButton.png"
local ROW_IMAGE = "rbxasset://textures/ui/dialog_white.png"
local TAB_BAR_IMAGE = "rbxasset://textures/ui/Settings/MenuBarAssets/MenuBackground.png"
local SEARCH_ICON = "rbxassetid://124148806944890"
local ONLINE_COLOR = Color3.fromRGB(2, 183, 90)
local IN_EXPERIENCE_COLOR = Color3.new(1, 1, 1)
local IN_STUDIO_COLOR = Color3.fromRGB(246, 136, 2)
local OFFLINE_COLOR = Color3.fromRGB(128, 128, 128)
local INVITED_COLOR = Color3.fromRGB(190, 190, 190)
local ROW_HEIGHT, ROW_GAP = 62, 10
local SHARE_ROW_HEIGHT, SHARE_ROW_GAP = 50, 8
local INVITE_W, INVITE_H = 70, 46
local Z = 200

local connections = {}
local covers = {}
local hidden = {} -- [ScreenGui] = true while the page is up
local invited = {} -- [userId string] = true
local page -- the ScreenGui

local function say(text) print("[2023 Invite Menu] " .. text) end
local function conn(c) table.insert(connections, c) return c end

local function make(class, props)
	local obj = Instance.new(class)
	local parent = props.Parent
	props.Parent = nil
	for k, v in pairs(props) do pcall(function() obj[k] = v end) end
	if parent then obj.Parent = parent end
	return obj
end

local function corner(parent, scale, offset)
	make("UICorner", { CornerRadius = UDim.new(scale or 0, offset or 0), Parent = parent })
end

-- (the older menus word it differently: "Invite friends to join", "Invite Friends to Play", "Invite Friends")
local INVITE_WORDS = { ["invite friends"] = true, ["invite friends to play"] = true,
	["invite friends to join"] = true, ["invite friends to play!"] = true }
local function isInviteText(text)
	if type(text) ~= "string" then return false end
	text = string.lower((string.gsub(text, "^%s*(.-)%s*$", "%1")))
	return INVITE_WORDS[text] == true or string.find(text, "invite friends to", 1, true) ~= nil
end

-- ---------------------------------------------------------------- the menu it came from
local function restoreMenu()
	for gui in pairs(hidden) do pcall(function() gui.Enabled = true end) end
	hidden = {}
end

local function hideMenu(from)
	local list = { from and from:FindFirstAncestorWhichIsA("ScreenGui") }
	for _, name in ipairs(MENU_EXTRAS) do
		local extra = CoreGui:FindFirstChild(name)
		if extra and extra:IsA("ScreenGui") then table.insert(list, extra) end
	end
	for _, gui in ipairs(list) do
		if gui and gui ~= page and gui.Enabled then
			hidden[gui] = true
			gui.Enabled = false
		end
	end
end

-- ---------------------------------------------------------------- friends (as the 2023 old menu fetches them)
local function statusOf(friend)
	if not friend.IsOnline then return "Offline", OFFLINE_COLOR end
	local t = tonumber(friend.LocationType)
	if t == 1 or t == 4 then return "In Experience", IN_EXPERIENCE_COLOR end
	if t == 3 or t == 6 then return "In Studio", IN_STUDIO_COLOR end
	return "Online", ONLINE_COLOR
end

local function fetchFriends()
	local player = Players.LocalPlayer
	local result = {}
	local ok, pages = pcall(function() return Players:GetFriendsAsync(player.UserId) end)
	if ok and pages then
		while true do
			for _, f in ipairs(pages:GetCurrentPage()) do
				table.insert(result, {
					Id = f.Id, Username = f.Username or "", DisplayName = f.DisplayName or f.Username or "",
					IsOnline = f.IsOnline == true,
				})
			end
			if pages.IsFinished then break end
			if not pcall(function() pages:AdvanceToNextPageAsync() end) then break end
		end
	end
	local okOnline, online = pcall(function() return player:GetFriendsOnlineAsync(200) end)
	if not okOnline or not online then
		okOnline, online = pcall(function() return player:GetFriendsOnline(200) end)
	end
	if okOnline and type(online) == "table" then
		local map = {}
		for _, o in ipairs(online) do
			local id = o.VisitorId or o.UserId or o.Id
			if id then map[tostring(id)] = o end
		end
		for _, f in ipairs(result) do
			local o = map[tostring(f.Id)]
			if o then
				f.IsOnline = o.IsOnline ~= false
				f.LocationType = o.LocationType
			end
		end
	end
	local rank = { ["In Experience"] = 1, Online = 2, ["In Studio"] = 3, Offline = 4 }
	table.sort(result, function(a, b)
		local ra, rb = rank[(statusOf(a))], rank[(statusOf(b))]
		if ra ~= rb then return ra < rb end
		return string.lower(a.DisplayName or "") < string.lower(b.DisplayName or "")
	end)
	return result
end

-- ---------------------------------------------------------------- inviting and sharing
local function notify(title, text)
	pcall(function() StarterGui:SetCore("SendNotification", { Title = title, Text = text, Duration = 4 }) end)
end

local function invite(friend, button, label)
	if invited[tostring(friend.Id)] then return end
	local player = Players.LocalPlayer
	local opened = false
	local options
	pcall(function()
		options = Instance.new("ExperienceInviteOptions")
		options.InviteUser = friend.Id
		options.PromptMessage = "Invite " .. (friend.DisplayName or friend.Username or "friend") .. " to join?"
	end)
	if options then opened = pcall(function() SocialService:PromptGameInvite(player, options) end) end
	if not opened then opened = pcall(function() SocialService:PromptGameInvite(player) end) end
	if not opened then
		notify("Invite", "Roblox's invite didn't open on this client.")
		return
	end
	-- (marked "Invited..." once Roblox says it was sent to this friend)
	local c
	c = SocialService.GameInvitePromptClosed:Connect(function(p, recipients)
		if p ~= player then return end
		c:Disconnect()
		for _, id in ipairs(type(recipients) == "table" and recipients or {}) do
			if tostring(id) == tostring(friend.Id) then
				invited[tostring(friend.Id)] = true
				if label and label.Parent then
					label.Text = "Invited..."
					label.Font = Enum.Font.SourceSans
					label.TextColor3 = INVITED_COLOR
					button.ImageTransparency = 1
					button.Active = false
				end
			end
		end
	end)
	table.insert(connections, c)
end

local function shareLink()
	local link = "https://www.roblox.com/games/" .. tostring(game.PlaceId)
	if type(game.JobId) == "string" and game.JobId ~= "" then link = link .. "?gameInstanceId=" .. game.JobId end
	local clip = setclipboard or toclipboard
	if type(clip) == "function" and pcall(clip, link) then
		notify("Invite link copied", "The experience link was copied to your clipboard.")
		return
	end
	local ok, res = pcall(function()
		return SocialService:PromptLinkSharingAsync(Players.LocalPlayer, {
			ExpirationSeconds = 20000, PreviewTitle = tostring(game.Name or "Roblox experience"),
			PreviewDescription = "Join me in this experience",
		})
	end)
	if not (ok and res == Enum.PromptLinkSharingResult.Success) then
		notify("Invite link", "Clipboard access is unavailable on this client.")
		warn("[2023 Invite Menu] Invite link: " .. link)
	end
end

-- ---------------------------------------------------------------- the page
local closePage

local function buildRow(list, friend, index)
	local status, statusColor = statusOf(friend)
	local row = make("ImageLabel", {
		Name = "InviteFriend_" .. tostring(friend.Id), BackgroundTransparency = 1,
		Image = ROW_IMAGE, ImageTransparency = 0.85, ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(10, 10, 10, 10), ClipsDescendants = true,
		Size = UDim2.new(1, 0, 0, ROW_HEIGHT),
		Position = UDim2.fromOffset(0, SHARE_ROW_HEIGHT + SHARE_ROW_GAP + (index - 1) * (ROW_HEIGHT + ROW_GAP)),
		ZIndex = Z + 2, Parent = list,
	})
	local back = make("Frame", {
		Name = "AvatarBackground", BackgroundColor3 = Color3.fromRGB(48, 50, 55), BorderSizePixel = 0,
		Size = UDim2.fromOffset(40, 40), Position = UDim2.new(0, 12, 0.5, -20), ZIndex = Z + 2, Parent = row,
	})
	corner(back, 1)
	local avatar = make("ImageLabel", {
		Name = "Icon", BackgroundTransparency = 1, ScaleType = Enum.ScaleType.Fit,
		Image = "rbxthumb://type=AvatarBust&id=" .. tostring(tonumber(friend.Id) or 1) .. "&w=100&h=100",
		Size = UDim2.fromOffset(36, 36), Position = UDim2.new(0, 14, 0.5, -18), ZIndex = Z + 3, Parent = row,
	})
	corner(avatar, 1)
	local dot = make("Frame", {
		Name = "PresenceDot", BackgroundColor3 = statusColor, BorderSizePixel = 0,
		Size = UDim2.fromOffset(16, 16), Position = UDim2.fromOffset(56, 12), ZIndex = Z + 5, Parent = row,
	})
	corner(dot, 1)
	local name = make("TextLabel", {
		Name = "DisplayName", BackgroundTransparency = 1, Font = Enum.Font.SourceSans, TextSize = 22,
		TextColor3 = Color3.new(1, 1, 1), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
		Text = friend.DisplayName ~= "" and friend.DisplayName or friend.Username,
		Size = UDim2.new(1, -184, 0, 26), Position = UDim2.fromOffset(82, 7), ZIndex = Z + 3, Parent = row,
	})
	make("UITextSizeConstraint", { MinTextSize = 10, MaxTextSize = 22, Parent = name })
	local user = make("TextLabel", {
		Name = "Username", BackgroundTransparency = 1, Font = Enum.Font.SourceSans, TextSize = 22,
		TextColor3 = Color3.fromRGB(190, 190, 190), TextXAlignment = Enum.TextXAlignment.Left, TextScaled = true,
		Text = "@" .. tostring(friend.Username or ""),
		Size = UDim2.new(1, -184, 0, 26), Position = UDim2.fromOffset(60, 29), ZIndex = Z + 3, Parent = row,
	})
	make("UITextSizeConstraint", { MinTextSize = 10, MaxTextSize = 22, Parent = user })
	local done = invited[tostring(friend.Id)] == true
	local button = make("ImageButton", {
		Name = "InviteButton", Image = BUTTON_IMAGE, ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(8, 6, 46, 44), AutoButtonColor = false, BackgroundTransparency = 1,
		ImageTransparency = done and 1 or 0, Active = not done,
		Size = UDim2.fromOffset(INVITE_W, INVITE_H), Position = UDim2.new(1, -(INVITE_W + 12), 0.5, -INVITE_H / 2),
		ZIndex = Z + 6, Parent = row,
	})
	local label = make("TextLabel", {
		Name = "InviteButtonTextLabel", BackgroundTransparency = 1, TextSize = 18,
		Font = done and Enum.Font.SourceSans or Enum.Font.SourceSansBold,
		TextColor3 = done and INVITED_COLOR or Color3.new(1, 1, 1), Text = done and "Invited..." or "Invite",
		Size = UDim2.new(1, 0, 1, -8), ZIndex = Z + 7, Parent = button,
	})
	conn(button.Activated:Connect(function() invite(friend, button, label) end))
	return row
end

local function openPage(from)
	if page then closePage(true) end
	hideMenu(from)
	local view = workspace.CurrentCamera and workspace.CurrentCamera.ViewportSize or Vector2.new(1280, 720)
	local phone = math.min(view.X, view.Y) < 500

	page = make("ScreenGui", {
		Name = "BP2023InvitePage", ResetOnSpawn = false, IgnoreGuiInset = true, DisplayOrder = 9000,
		ZIndexBehavior = Enum.ZIndexBehavior.Sibling,
	})
	local shield = make("TextButton", { -- (a button: taps on the game behind it do nothing)
		Name = "Shield", Text = "", AutoButtonColor = false, BackgroundColor3 = SHIELD_COLOR,
		BackgroundTransparency = SHIELD_TRANSPARENCY, BorderSizePixel = 0, Size = UDim2.fromScale(1, 1),
		ZIndex = Z, Parent = page,
	})
	-- (the 2023 old menu's page width; on a phone the whole screen with a small edge)
	local width = phone and math.max(300, view.X - 24) or math.min(800, view.X - 40)
	local top = phone and 8 or 60
	local frame = make("Frame", {
		Name = "InviteFriends", BackgroundTransparency = 1, AnchorPoint = Vector2.new(0.5, 0),
		Size = UDim2.new(0, width, 1, -(top + (phone and 8 or 40))), Position = UDim2.new(0.5, 0, 0, top),
		ZIndex = Z + 1, Parent = shield,
	})

	local header = make("Frame", { Name = "InviteHeader", BackgroundTransparency = 1, Size = UDim2.new(1, 0, 0, 60), ZIndex = Z + 10, Parent = frame })
	local backButton = make("TextButton", {
		Name = "InviteBackButton", BackgroundTransparency = 1, Text = "<", Font = Enum.Font.SourceSansBold, TextSize = 30,
		TextColor3 = Color3.new(1, 1, 1), AutoButtonColor = false, Size = UDim2.fromOffset(52, 48), Position = UDim2.fromOffset(4, 4),
		ZIndex = Z + 12, Parent = header,
	})
	make("TextLabel", {
		Name = "InviteFriendsTitle", BackgroundTransparency = 1, Font = Enum.Font.SourceSans, TextSize = 27,
		TextColor3 = Color3.new(1, 1, 1), Text = "Invite Friends", Size = UDim2.fromOffset(240, 44),
		Position = UDim2.new(0.5, -120, 0, 8), ZIndex = Z + 11, Parent = header,
	})
	local searchW = phone and math.min(180, math.floor(width * 0.3)) or 220
	local search = make("Frame", {
		Name = "SearchFrame", BackgroundTransparency = 1, Size = UDim2.fromOffset(searchW, 34),
		Position = UDim2.new(1, -(searchW + 8), 0, 13), ZIndex = Z + 10, Parent = header,
	})
	corner(search, 0, 2)
	make("UIStroke", { Color = Color3.fromRGB(170, 170, 170), Thickness = 1, Parent = search })
	make("ImageLabel", {
		Name = "SearchIcon", BackgroundTransparency = 1, Image = SEARCH_ICON, ScaleType = Enum.ScaleType.Fit,
		Size = UDim2.fromOffset(20, 20), Position = UDim2.new(0, 8, 0.5, -10), ZIndex = Z + 15, Parent = search,
	})
	local box = make("TextBox", {
		Name = "SearchBox", BackgroundTransparency = 1, ClearTextOnFocus = false, Font = Enum.Font.SourceSans,
		TextSize = 18, TextColor3 = Color3.new(1, 1, 1), Text = "", PlaceholderText = "Search for friends",
		PlaceholderColor3 = Color3.fromRGB(190, 190, 190), TextXAlignment = Enum.TextXAlignment.Left,
		TextTruncate = Enum.TextTruncate.AtEnd, Size = UDim2.new(1, -42, 1, 0), Position = UDim2.fromOffset(34, 0),
		ZIndex = Z + 13, Parent = search,
	})

	local list = make("ScrollingFrame", {
		Name = "InviteList", BackgroundTransparency = 1, BorderSizePixel = 0, ScrollBarThickness = 0,
		Size = UDim2.new(1, -20, 1, -70), Position = UDim2.fromOffset(10, 65), CanvasSize = UDim2.new(),
		ZIndex = Z + 5, Parent = frame,
	})
	local share = make("ImageLabel", {
		Name = "NewInviteShareRow", BackgroundTransparency = 1, Image = TAB_BAR_IMAGE, ScaleType = Enum.ScaleType.Slice,
		SliceCenter = Rect.new(4, 4, 6, 6), Size = UDim2.new(1, 0, 0, SHARE_ROW_HEIGHT), ZIndex = Z + 10, Parent = list,
	})
	make("TextLabel", {
		Name = "ShareInviteLinkLabel", BackgroundTransparency = 1, Font = Enum.Font.SourceSans, TextSize = phone and 24 or 28,
		TextColor3 = Color3.new(1, 1, 1), Text = "Share Invite Link", TextXAlignment = Enum.TextXAlignment.Left,
		Size = UDim2.new(1, -108, 1, 0), Position = UDim2.fromOffset(10, 0), ZIndex = Z + 11, Parent = share,
	})
	local shareButton = make("TextButton", {
		Name = "ShareInviteButton", BackgroundColor3 = Color3.fromRGB(248, 248, 248), BorderSizePixel = 0,
		Font = Enum.Font.SourceSans, TextSize = 19, TextColor3 = Color3.fromRGB(32, 34, 38), Text = "Share",
		Size = UDim2.fromOffset(86, 32), Position = UDim2.new(1, -94, 0.5, -16), ZIndex = Z + 12, Parent = share,
	})
	corner(shareButton, 0, 3)
	conn(shareButton.Activated:Connect(shareLink))

	local loading = make("TextLabel", {
		Name = "Loading", BackgroundTransparency = 1, Font = Enum.Font.SourceSans, TextSize = 22,
		TextColor3 = Color3.fromRGB(190, 190, 190), Text = "Loading friends...",
		Size = UDim2.new(1, 0, 0, 40), Position = UDim2.fromOffset(0, SHARE_ROW_HEIGHT + SHARE_ROW_GAP + 10),
		ZIndex = Z + 3, Parent = list,
	})

	local friends, rows = nil, {}
	local function rebuild()
		for _, r in ipairs(rows) do pcall(function() r:Destroy() end) end
		rows = {}
		if not friends then return end
		local query = string.lower(box.Text or "")
		local count = 0
		for _, f in ipairs(friends) do
			if query == "" or string.find(string.lower(f.Username or ""), query, 1, true)
				or string.find(string.lower(f.DisplayName or ""), query, 1, true) then
				count = count + 1
				table.insert(rows, buildRow(list, f, count))
			end
		end
		loading.Visible = count == 0
		loading.Text = #friends == 0 and "No friends found" or (count == 0 and "No friends match" or "")
		list.CanvasSize = UDim2.fromOffset(0, SHARE_ROW_HEIGHT + SHARE_ROW_GAP + math.max(0, count * (ROW_HEIGHT + ROW_GAP) - ROW_GAP))
	end
	conn(box:GetPropertyChangedSignal("Text"):Connect(rebuild))
	conn(backButton.Activated:Connect(function() closePage() end))
	-- (Escape / the phone's Back button go back too, as in the 2023 old menu)
	conn(UserInputService.InputBegan:Connect(function(input)
		if page and (input.KeyCode == Enum.KeyCode.Escape or input.KeyCode == Enum.KeyCode.ButtonB) then closePage() end
	end))

	page.Parent = (gethui and gethui()) or CoreGui
	say("the 2023 invite page is open")
	local mine = page
	task.spawn(function()
		local list2 = fetchFriends()
		if page == mine then friends = list2 rebuild() end
	end)
end

closePage = function(keepMenuHidden)
	if page then pcall(function() page:Destroy() end) end
	page = nil
	if not keepMenuHidden then restoreMenu() end
end

-- ---------------------------------------------------------------- the older menus' "Invite friends" rows
local function inEsc2023(obj)
	local esc = CoreGui:FindFirstChild(ESC_2023)
	return esc ~= nil and obj:IsDescendantOf(esc)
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

local taken = 0
local function insideInviteList(obj)
	local up = obj.Parent
	while up and up ~= game do
		local n = string.lower(up.Name)
		if not up:IsA("GuiButton") and (string.find(n, "sharegame", 1, true) or string.find(n, "invitefriends", 1, true)
			or string.find(n, "invitepage", 1, true) or n == "bp2023invitepage") then
			return true
		end
		up = up.Parent
	end
	return false
end
local function coverRow(row)
	if not row or not row:IsA("GuiButton") or row:FindFirstChild(COVER_NAME) then return end
	if inEsc2023(row) or (page and row:IsDescendantOf(page)) then return end
	taken = taken + 1
	say("found an invite button (" .. tostring(taken) .. "): " .. row:GetFullName())
	local cover = Instance.new("TextButton")
	cover.Name = COVER_NAME
	cover.BackgroundTransparency = 1
	cover.BorderSizePixel = 0
	cover.Text = ""
	cover.AutoButtonColor = false
	cover.Selectable = false
	cover.Size = UDim2.fromScale(1, 1)
	cover.ZIndex = row.ZIndex + 20
	cover.Parent = row
	covers[cover] = true
	conn(cover.Activated:Connect(function()
		-- (no stuck lighter shade on the row when the menu comes back: a tap is a "mouse enter" with no "leave")
		pcall(function() if row:IsA("ImageButton") and row.ImageTransparency < 0.85 then row.ImageTransparency = 0.85 end end)
		openPage(row)
	end))
	conn(cover.AncestryChanged:Connect(function()
		if not cover:IsDescendantOf(game) then covers[cover] = nil end
	end))
end

local function check(obj)
	if obj.Name == COVER_NAME then return end
	if obj:IsA("GuiButton") and ROW_NAMES[obj.Name] then coverRow(obj) return end
	if (obj:IsA("TextLabel") or obj:IsA("TextButton")) and isInviteText(obj.Text) then
		local row = clickableOf(obj)
		-- (the header "Invite Friends" of an old invite page, inside it, is no button to take over)
		if row and not insideInviteList(row) then coverRow(row) end
	end
end

local function watch(root)
	if not root then return end
	for _, obj in ipairs(root:GetDescendants()) do pcall(check, obj) end
	conn(root.DescendantAdded:Connect(function(obj)
		pcall(check, obj)
		-- (a label whose text is filled in just after it is made)
		if obj:IsA("TextLabel") or obj:IsA("TextButton") then
			task.defer(function() pcall(check, obj) end)
		end
	end))
end

watch(CoreGui)
task.spawn(function()
	local player = Players.LocalPlayer
	while not player do task.wait() player = Players.LocalPlayer end
	watch(player:WaitForChild("PlayerGui", 30))
end)

-- (for the other scripts: opens the page, hiding the menu `from` is in)
Env.BPOpenInvite2023 = function(from) openPage(from) return true end

Env.__BPInvite2023Cleanup = function()
	for _, c in ipairs(connections) do pcall(function() c:Disconnect() end) end
	connections = {}
	for cover in pairs(covers) do pcall(function() cover:Destroy() end) end
	covers = {}
	closePage()
	Env.BPOpenInvite2023 = nil
	Env.__BPInvite2023Cleanup = nil
end

say("on: \"Invite friends\" in the older menus opens the 2023 invite page")
