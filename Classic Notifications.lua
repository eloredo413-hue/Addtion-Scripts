--========================================================
-- CLASSIC NOTIFICATIONS (Addtion-Scripts)
-- The 2013-2014 Roblox notifications, as in the 2014 gameplay video:
--   * A small dark box slides in at the bottom right edge: the picture on the left, a bold title and a line under it
--     ("Friend Request" / "From <name>"), and a small circled x to close it. It slides out after a few seconds.
--   * Friend requests: tap the box and a dark box opens in the middle of the screen, "Accept Friend Request from
--     <name>?", with Accept and Decline (Player.FriendStatusChanged; they answer the request). When you become
--     friends: "You are now friends with <name>".
--   * Badge Awarded: the same small box with the badge's picture and the game's message. Roblox's own (modern) notice
--     for a badge is found when it appears, hidden, and shown here in the classic box with the same text; the
--     BadgeService.BadgeAwarded event is listened to as well, when the executor is allowed to.
-- Nothing is changed in the game.
--
-- The ways it can work (the loader picks one for each GUI):
--   "2014":    the boxes above with the 2014 NotificationScript's words (the one the user gave; the 2014 GUI): a badge
--              is "Badge Awarded!" with the game's message and the 2014 badge icon, a new friend "You are Friends" /
--              "With <name>!", and points "Points Awarded!" / "You received <n> points!" with the points icon
--   "classic": the boxes above (the 2013 and 2013 mobile GUIs while the old health bar is off)
--   "silent":  nothing is shown or played, and Roblox's own badge and friend request notices are hidden (2011, 2012,
--              and 2013 / 2013 mobile with the old health bar on)
--   "sound":   no boxes, Roblox's own notices hidden, and a badge plays victory.wav (the GUIs before 2011)
-- Run alone: this file starts it ("classic", or getgenv().ClassicNotificationsMode). Switch off:
-- getgenv().ClassicNotificationsStop(). getgenv().ClassicNotifications: Start(mode), Stop(), Running(), Mode(),
-- Notify(title, text, image), Test()
--========================================================

local Players = game:GetService("Players")
local TextService = game:GetService("TextService")
local CoreGui = game:GetService("CoreGui")

local genv = (getgenv and getgenv()) or _G

-- an earlier run (this file run again) is stopped first: one set of notifications at a time
if type(genv.ClassicNotifications) == "table" and type(genv.ClassicNotifications.Stop) == "function" then
	pcall(genv.ClassicNotifications.Stop)
end

local LocalPlayer = Players.LocalPlayer
while not LocalPlayer do
	task.wait()
	LocalPlayer = Players.LocalPlayer
end

local Settings = {
	Lifetime       = 5,    -- seconds a badge / info notification stays
	FriendLifetime = 14,   -- seconds a friend request stays (until you answer it)
	MaxShown       = 4,    -- most at once: the oldest slides out first
	Width          = 200,  -- small box width in pixels
	BottomScale    = 0.92, -- the stack's bottom edge, as a fraction of the screen height (0.92 = near the bottom)
	SideOffset     = 4,    -- pixels from the right edge
	Gap            = 6,    -- pixels between notifications
	AskWidth       = 270,  -- the middle box: width in pixels
	AskHeight      = 290,  -- ...and height
	HideNativeBadges = true, -- the modern "Badge Awarded" notice (right edge, medal picture) is hidden and shown again in the
	                       -- classic box with its own text
	StartupNotice  = false, -- a short box when it starts, saying which events it could connect to (set
	                       -- getgenv().ClassicNotificationsDebug = true before running to see it)
	SlideTime      = 0.3,
}

local GUI_NAME = "ClassicNotifications"
local VICTORY_SOUND = "rbxasset://sounds/victory.wav"
local MODES = { classic = true, silent = true, sound = true, ["2014"] = true }
-- the 2014 NotificationScript's icons ("Since we can't get the image right, let's just use a nice notification icon")
local BADGE_ICON_2014 = "rbxassetid://177200377"
local POINTS_ICON_2014 = "rbxassetid://155363793"
local mode = MODES[genv.ClassicNotificationsMode] and genv.ClassicNotificationsMode or "classic"
-- the boxes are shown ("classic" and "2014")
local function boxes() return mode == "classic" or mode == "2014" end
local running = false
local gui, holder = nil, nil
local ask = nil            -- the Accept / Decline box in the middle: { frame, userId }
local sources = {}         -- which events could be connected: badges, requests, friended, modern (the modern badge notice)
local recentBadges = {}   -- message -> when it was shown (a badge can come from both the event and the modern notice)
local conns = {}
local active = {}          -- notifications on screen, oldest first
local friendNotes = {}     -- userId -> its friend request notification
local lastStatus = {}      -- userId -> the last friend status seen
local nextOrder = 0

local function track(c) conns[#conns + 1] = c return c end

local function guiHolder()
	local h = CoreGui
	pcall(function()
		if gethui then h = gethui() end
	end)
	return h
end

----------------------------------------------------------------------------------------------------
-- one notification
----------------------------------------------------------------------------------------------------
local TITLE_FONT = Enum.Font.ArialBold
local BODY_FONT = Enum.Font.Arial

local function dismiss(note)
	if note.gone then return end
	note.gone = true
	local index = table.find(active, note)
	if index then table.remove(active, index) end
	if note.userId and friendNotes[note.userId] == note then friendNotes[note.userId] = nil end
	local slot, inner = note.slot, note.inner
	local function remove()
		pcall(function() slot:Destroy() end)
	end
	if inner and inner.Parent then
		local ok = pcall(function()
			inner:TweenPosition(UDim2.new(0, Settings.Width + Settings.SideOffset + 20, 0, 0),
				Enum.EasingDirection.In, Enum.EasingStyle.Quad, Settings.SlideTime, true, remove)
		end)
		if not ok then remove() end
	else
		remove()
	end
end

-- opts: userId (friend request), lifetime, onClick (a tap on the box; the box goes after it)
local function notify(title, text, image, opts)
	if not running or not holder or not boxes() then return nil end -- (no boxes when "silent" or "sound")
	opts = opts or {}
	local width = Settings.Width
	local textX = image and 52 or 12
	local bodyWidth = width - textX - 22
	local bodySize = TextService:GetTextSize(tostring(text or ""), 12, BODY_FONT, Vector2.new(bodyWidth, 1000))
	local height = math.max(64, 34 + bodySize.Y + 12)

	nextOrder = nextOrder + 1
	local slot = Instance.new("Frame")
	slot.Name = "Slot"
	slot.BackgroundTransparency = 1
	slot.Size = UDim2.new(0, width, 0, height)
	slot.LayoutOrder = nextOrder

	local inner = Instance.new("Frame")
	inner.Name = "Notification"
	inner.Size = UDim2.new(1, 0, 1, 0)
	inner.Position = UDim2.new(0, width + Settings.SideOffset + 20, 0, 0)
	inner.BackgroundColor3 = Color3.fromRGB(32, 32, 32)
	inner.BackgroundTransparency = 0.2
	inner.BorderSizePixel = 0
	inner.Parent = slot
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 6)
	corner.Parent = inner

	if image then
		local icon = Instance.new("ImageLabel")
		icon.Name = "Icon"
		icon.BackgroundTransparency = 1
		icon.Size = UDim2.new(0, 36, 0, 36)
		icon.Position = UDim2.new(0, 8, 0.5, -18)
		icon.Image = image
		icon.Parent = inner
	end

	local titleLabel = Instance.new("TextLabel")
	titleLabel.Name = "Title"
	titleLabel.BackgroundTransparency = 1
	titleLabel.Position = UDim2.new(0, textX, 0, 10)
	titleLabel.Size = UDim2.new(0, bodyWidth, 0, 18)
	titleLabel.Font = TITLE_FONT
	titleLabel.TextSize = 14
	titleLabel.TextColor3 = Color3.fromRGB(255, 255, 255)
	titleLabel.Text = tostring(title or "")
	titleLabel.Parent = inner

	local bodyLabel = Instance.new("TextLabel")
	bodyLabel.Name = "Text"
	bodyLabel.BackgroundTransparency = 1
	bodyLabel.Position = UDim2.new(0, textX, 0, 30)
	bodyLabel.Size = UDim2.new(0, bodyWidth, 0, bodySize.Y)
	bodyLabel.Font = BODY_FONT
	bodyLabel.TextSize = 12
	bodyLabel.TextColor3 = Color3.fromRGB(200, 200, 200)
	bodyLabel.TextYAlignment = Enum.TextYAlignment.Top
	bodyLabel.TextWrapped = true
	bodyLabel.Text = tostring(text or "")
	bodyLabel.Parent = inner

	local note = { slot = slot, inner = inner, userId = opts.userId, gone = false, title = title, text = text }

	-- a tap anywhere on the box
	local tap = Instance.new("TextButton")
	tap.Name = "Tap"
	tap.BackgroundTransparency = 1
	tap.Size = UDim2.new(1, 0, 1, 0)
	tap.Text = ""
	tap.AutoButtonColor = false
	tap.Parent = inner
	tap.MouseButton1Click:Connect(function()
		if note.gone then return end
		if opts.onClick then
			local ok, err = pcall(opts.onClick, note)
			if not ok then warn("[Classic Notifications] " .. tostring(err)) end
		end
		if not opts.sticky then dismiss(note) end
	end)

	-- the small circled x in the corner
	local close = Instance.new("TextButton")
	close.Name = "Close"
	close.BackgroundTransparency = 1
	close.Size = UDim2.new(0, 16, 0, 16)
	close.Position = UDim2.new(1, -22, 0, 5)
	close.Font = BODY_FONT
	close.TextSize = 13
	close.TextColor3 = Color3.fromRGB(170, 170, 170)
	close.Text = "x"
	close.ZIndex = 2
	close.Parent = inner
	local ring = Instance.new("UICorner")
	ring.CornerRadius = UDim.new(0.5, 0)
	ring.Parent = close
	local ringStroke = Instance.new("UIStroke")
	ringStroke.Color = Color3.fromRGB(150, 150, 150)
	ringStroke.Thickness = 1
	ringStroke.Parent = close
	close.MouseButton1Click:Connect(function() dismiss(note) end)

	-- too many: the oldest slides out first
	while #active >= Settings.MaxShown do dismiss(active[1]) end
	table.insert(active, note)
	slot.Parent = holder
	pcall(function()
		inner:TweenPosition(UDim2.new(0, 0, 0, 0), Enum.EasingDirection.Out, Enum.EasingStyle.Quad, Settings.SlideTime, true)
	end)
	if not opts.sticky then
		task.delay(opts.lifetime or Settings.Lifetime, function() dismiss(note) end)
	end
	return note
end

----------------------------------------------------------------------------------------------------
-- the Accept / Decline box in the middle of the screen
----------------------------------------------------------------------------------------------------
local function closeAsk()
	if ask then
		pcall(function() ask.frame:Destroy() end)
		ask = nil
	end
end

-- (Addtion-Scripts) brought in front of everything again: GUIs that also use the highest DisplayOrder and were made
-- later went over it; the one put in last is drawn on top
local function bringToFront()
	if not gui then return end
	pcall(function()
		local parent = gui.Parent
		if parent then
			gui.Parent = nil
			gui.Parent = parent
		end
	end)
end

local function openAsk(question, userId, onAccept, onDecline)
	if not running or not gui then return end
	closeAsk()
	bringToFront()
	local frame = Instance.new("Frame")
	frame.Name = "AskBox"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Position = UDim2.new(0.5, 0, 0.47, 0)
	frame.Size = UDim2.new(0, Settings.AskWidth, 0, Settings.AskHeight)
	frame.BackgroundColor3 = Color3.fromRGB(38, 38, 38)
	frame.BackgroundTransparency = 0.25
	frame.BorderSizePixel = 0
	frame.ZIndex = 5
	frame.Parent = gui
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0, 4)
	corner.Parent = frame

	local label = Instance.new("TextLabel")
	label.Name = "Question"
	label.BackgroundTransparency = 1
	label.Position = UDim2.new(0, 14, 0, 62)
	label.Size = UDim2.new(1, -28, 0, 110)
	label.Font = TITLE_FONT
	label.TextSize = 26
	label.TextColor3 = Color3.fromRGB(255, 255, 255)
	label.TextWrapped = true
	label.Text = question
	label.ZIndex = 6
	label.Parent = frame

	local function button(name, x, handler)
		local b = Instance.new("TextButton")
		b.Name = name
		b.AnchorPoint = Vector2.new(0, 1)
		b.Position = UDim2.new(x, x == 0 and 20 or -20, 1, -8)
		b.Size = UDim2.new(0, 92, 0, 34)
		if x ~= 0 then b.AnchorPoint = Vector2.new(1, 1) end
		b.BackgroundColor3 = Color3.fromRGB(0, 0, 0)
		b.BackgroundTransparency = 0.1
		b.BorderSizePixel = 0
		b.AutoButtonColor = false
		b.Font = TITLE_FONT
		b.TextSize = 17
		b.TextColor3 = Color3.fromRGB(255, 255, 255)
		b.Text = name
		b.ZIndex = 6
		b.Parent = frame
		local stroke = Instance.new("UIStroke")
		stroke.Color = Color3.fromRGB(255, 255, 255)
		stroke.Thickness = 1
		stroke.Transparency = 1
		stroke.Parent = b
		b.MouseEnter:Connect(function() stroke.Transparency = 0 end)
		b.MouseLeave:Connect(function() stroke.Transparency = 1 end)
		b.MouseButton1Click:Connect(function()
			if ask and ask.frame == frame then
				local ok, err = pcall(handler)
				if not ok then warn("[Classic Notifications] " .. name .. " failed: " .. tostring(err)) end
				closeAsk()
			end
		end)
		return b
	end
	button("Accept", 0, onAccept)
	button("Decline", 1, onDecline)
	ask = { frame = frame, userId = userId }
end

----------------------------------------------------------------------------------------------------
-- badges and friends
----------------------------------------------------------------------------------------------------
local function headshot(userId)
	return "rbxthumb://type=AvatarHeadShot&id=" .. tostring(userId) .. "&w=100&h=100"
end

-- a new friend: "Friends" / "You are now friends with <name>." (2014: "You are Friends" / "With <name>!")
local function friendedNotice(player)
	if mode == "2014" then
		notify("You are Friends", "With " .. tostring(player.Name) .. "!", headshot(player.UserId))
	else
		notify("Friends", "You are now friends with " .. tostring(player.Name) .. ".", headshot(player.UserId))
	end
end

local function friendRequest(player)
	if friendNotes[player.UserId] then return end
	friendNotes[player.UserId] = true -- (set again to the notification below)
	bringToFront()
	local note = notify("Friend Request", "From " .. player.Name, headshot(player.UserId), {
		userId = player.UserId,
		sticky = true, -- stays until its x is pressed (tapping it only opens the Accept / Decline box)
		onClick = function()
			openAsk("Accept Friend Request from " .. player.Name .. "?", player.UserId, function()
				local n = friendNotes[player.UserId]
				if type(n) == "table" then dismiss(n) end
				LocalPlayer:RequestFriendship(player) -- (answering an incoming request accepts it)
			end, function()
				local n = friendNotes[player.UserId]
				if type(n) == "table" then dismiss(n) end
				LocalPlayer:RevokeFriendship(player)
			end)
		end,
	})
	friendNotes[player.UserId] = note
end

local function onFriendStatus(player, status)
	if not running or not player then return end
	local before = lastStatus[player.UserId]
	lastStatus[player.UserId] = status
	if status == Enum.FriendStatus.FriendRequestReceived then
		friendRequest(player)
	else
		-- the request was answered (here or on the website): its notification goes
		local pending = friendNotes[player.UserId]
		if type(pending) == "table" then dismiss(pending) end
		if ask and ask.userId == player.UserId then closeAsk() end
		if status == Enum.FriendStatus.Friend and before ~= Enum.FriendStatus.Friend then
			friendedNotice(player)
		end
	end
end

-- "sound": the old victory sound for a badge, in place of any box
local function playVictory()
	pcall(function()
		local sound = Instance.new("Sound")
		sound.Name = "ClassicBadgeVictory"
		sound.SoundId = VICTORY_SOUND
		sound.Volume = 1
		sound.Parent = game:GetService("SoundService")
		sound:Play()
		task.delay(10, function() pcall(function() sound:Destroy() end) end)
	end)
end

local badgeShownRecently -- (below)
local function onBadge(message, userId, badgeId)
	if not running or userId ~= LocalPlayer.UserId then return end
	-- (the modern notice may have just shown it; only for a few seconds: before, a message once shown was never shown
	-- again, so the same badge message stopped showing)
	if badgeShownRecently(tostring(message)) then return end
	if mode == "sound" then playVictory() return end
	if mode == "2014" then
		notify("Badge Awarded!", tostring(message or "You earned a badge!"), BADGE_ICON_2014)
		return
	end
	notify("Badge Awarded", tostring(message or "You earned a badge!"),
		badgeId and ("rbxthumb://type=BadgeIcon&id=" .. tostring(badgeId) .. "&w=150&h=150") or nil)
end

----------------------------------------------------------------------------------------------------
-- Roblox's own (modern) badge notice: found when it appears, hidden, and shown in the classic box
----------------------------------------------------------------------------------------------------
local nativeSeen = setmetatable({}, {__mode = "k"})
local nativeHeld = {}

function badgeShownRecently(message)
	local now = os.clock()
	for key, at in pairs(recentBadges) do
		if now - at > 6 then recentBadges[key] = nil end
	end
	if recentBadges[message] then return true end
	recentBadges[message] = now
	return false
end

local function titleText(label)
	return string.lower((string.gsub(tostring(label.Text), "^%s*(.-)%s*$", "%1")))
end

local function isBadgeTitle(label)
	return titleText(label) == "badge awarded"
end

-- Roblox's own friend request notice (hidden when "silent" or "sound")
local function isFriendTitle(label)
	return titleText(label) == "friend request"
end

local function isNoticeTitle(label)
	return isBadgeTitle(label) or isFriendTitle(label)
end

local function countBadgeTitles(root)
	local n = 0
	for _, d in ipairs(root:GetDescendants()) do
		if d:IsA("TextLabel") and isNoticeTitle(d) then n = n + 1 end
	end
	return n
end

-- the one notice around a title: up while the next frame holds only this notice (not the whole stack of them)
local function noticeOf(title)
	local item = title.Parent
	local steps = 0
	while item and steps < 5 do
		local up = item.Parent
		if not up or not up:IsA("GuiObject") or up:IsA("ScrollingFrame") then break end
		if up.AbsoluteSize.Y > 260 then break end
		-- the frame that lays notices out one under another is the stack: never hidden, only the notice in it
		if up:FindFirstChildOfClass("UIListLayout") or up:FindFirstChildOfClass("UIGridLayout") then break end
		if #up:GetDescendants() > 16 then break end
		if countBadgeTitles(up) ~= 1 then break end
		item = up
		steps = steps + 1
	end
	return item
end

local function holdHidden(inst, onShown)
	if nativeHeld[inst] then return end
	nativeHeld[inst] = true
	pcall(function() inst.Visible = false end)
	track(inst:GetPropertyChangedSignal("Visible"):Connect(function()
		if running and inst.Visible then
			pcall(function() inst.Visible = false end)
			-- (Roblox shows the same notice again for the next badge: that badge is shown here too. Before, it was only
			-- hidden again, and from then on badges stopped showing)
			if onShown then task.delay(0.1, function() pcall(onShown) end) end
		end
	end))
end

local function inspectNative(label)
	if not running or nativeSeen[label] or not label.Parent then return end
	if not label:IsA("TextLabel") then return end
	if gui and label:IsDescendantOf(gui) then return end -- our own notification
	if isFriendTitle(label) then
		-- (with the boxes, Roblox's friend request notice is left as it is)
		if boxes() then return end
		nativeSeen[label] = true
		local item = noticeOf(label)
		if item then holdHidden(item) end
		return
	end
	if not isBadgeTitle(label) then return end
	nativeSeen[label] = true
	local item = noticeOf(label)
	if not item then return end
	-- the message is the longest other text in the notice ("award!" under the medal is not it); the picture its first image
	local function showIt()
		if not running or not item.Parent or not isBadgeTitle(label) then return end
		local body, bodyLength, image = nil, 0, nil
		for _, d in ipairs(item:GetDescendants()) do
			if d:IsA("TextLabel") and d ~= label then
				local t = tostring(d.Text)
				if string.lower(t) ~= "award!" and #t > bodyLength then body, bodyLength = t, #t end
			elseif d:IsA("ImageLabel") and not image and tostring(d.Image) ~= "" then
				image = d.Image
			end
		end
		if badgeShownRecently(body or "badge") then return end
		if mode == "sound" then playVictory() return end
		if mode == "2014" then
			notify("Badge Awarded!", body or "You earned a badge!", BADGE_ICON_2014)
		else
			notify("Badge Awarded", body or "You earned a badge!", image)
		end
	end
	if Settings.HideNativeBadges or not boxes() then holdHidden(item, showIt) end
	showIt()
end

----------------------------------------------------------------------------------------------------
-- on and off
----------------------------------------------------------------------------------------------------
local api = {}

function api.Stop()
	if not running then return end
	running = false
	for _, c in ipairs(conns) do pcall(function() c:Disconnect() end) end
	conns = {}
	pcall(function() gui:Destroy() end)
	gui, holder, ask = nil, nil, nil
	active, friendNotes, lastStatus = {}, {}, {}
	if genv.ClassicNotificationsStop == api.Stop then genv.ClassicNotificationsStop = nil end
	print("[Classic Notifications] off.")
end

function api.Start(newMode)
	if MODES[newMode] and newMode ~= mode then
		mode = newMode
		print("[Classic Notifications] now " .. mode .. ".")
		if not boxes() then
			-- (the boxes on screen go)
			for _, note in ipairs({ table.unpack(active) }) do pcall(dismiss, note) end
			pcall(closeAsk)
		end
	end
	if running then return end
	running = true
	gui = Instance.new("ScreenGui")
	gui.Name = GUI_NAME
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 2147483647 -- (in front of every GUI: the friend request must never be under one)
	gui.IgnoreGuiInset = true
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Global

	holder = Instance.new("Frame")
	holder.Name = "Holder"
	holder.BackgroundTransparency = 1
	holder.AnchorPoint = Vector2.new(1, 1)
	holder.Position = UDim2.new(1, -Settings.SideOffset, Settings.BottomScale, 0) -- low on the right edge; newer ones stack upward
	holder.Size = UDim2.new(0, Settings.Width, 0, 600)
	holder.Parent = gui
	local list = Instance.new("UIListLayout")
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.VerticalAlignment = Enum.VerticalAlignment.Bottom
	list.HorizontalAlignment = Enum.HorizontalAlignment.Right
	list.Padding = UDim.new(0, Settings.Gap)
	list.Parent = holder
	gui.Parent = guiHolder()

	-- the events these come from are Roblox's own (restricted): an executor may or may not be allowed to connect to
	-- them, so each one is tried on its own and the result is shown
	local okBadge, badgeErr = pcall(function()
		local BadgeService = game:GetService("BadgeService")
		track(BadgeService.BadgeAwarded:Connect(onBadge))
	end)
	if not okBadge then warn("[Classic Notifications] badge notifications unavailable here: " .. tostring(badgeErr)) end
	local okFriend, friendErr = pcall(function()
		track(LocalPlayer.FriendStatusChanged:Connect(onFriendStatus))
	end)
	if not okFriend then warn("[Classic Notifications] friend request notifications unavailable here: " .. tostring(friendErr)) end
	-- the "you are now friends" event of Roblox's core scripts: a second way to know a friend was added
	local okFriended = pcall(function()
		local StarterGui = game:GetService("StarterGui")
		local event = StarterGui:GetCore("PlayerFriendedEvent")
		track(event.Event:Connect(function(player)
			if not running or not player then return end
			if lastStatus[player.UserId] ~= Enum.FriendStatus.Friend then
				lastStatus[player.UserId] = Enum.FriendStatus.Friend
				friendedNotice(player)
			end
		end))
	end)
	-- points (PointsService, as the 2013-2014 NotificationScript had them), where the executor may still connect to it
	pcall(function()
		track(game:GetService("PointsService").PointsAwarded:Connect(function(userId, pointsAwarded)
			if not running or userId ~= LocalPlayer.UserId or not boxes() then return end
			if pointsAwarded > 0 then
				notify("Points Awarded!", "You received " .. tostring(pointsAwarded) .. " points!", POINTS_ICON_2014)
			elseif pointsAwarded < 0 then
				notify("Points Lost!", "You lost " .. tostring(-pointsAwarded) .. " points!", POINTS_ICON_2014)
			end
		end))
	end)
	-- Roblox's own modern badge notice: found when it appears (it is made in CoreGui)
	local okModern = pcall(function()
		track(CoreGui.DescendantAdded:Connect(function(obj)
			if obj:IsA("TextLabel") then
				-- (its text is set just after it is made, sometimes a while after: looked at a few times)
				for _, wait in ipairs({ 0.15, 0.6, 1.5 }) do
					task.delay(wait, function() pcall(inspectNative, obj) end)
				end
			end
		end))
	end)
	sources = { badges = okBadge or okModern, requests = okFriend, friended = okFriended, modern = okModern, event = okBadge }

	genv.ClassicNotificationsStop = api.Stop
	local function word(ok) return ok and "yes" or "blocked" end
	local report = "Badges: " .. word(sources.badges) .. ". Friend requests: " .. word(sources.requests) .. "."
	print("[Classic Notifications] on (" .. mode .. "). " .. report .. " (getgenv().ClassicNotifications.Test() shows a sample.)")
	if (Settings.StartupNotice or genv.ClassicNotificationsDebug == true) and genv.ClassicNotificationsQuiet ~= true then
		notify("Notifications on", report, nil, { lifetime = 6 })
	end
end

function api.Running()
	return running
end

function api.Mode()
	return mode
end

-- which events were connected: { badges = bool, requests = bool, friended = bool }
function api.Sources()
	return sources
end

function api.Notify(title, text, image)
	return notify(title, text, image)
end

-- shows one of each, to see how they look
function api.Test()
	if not running then return end
	notify("Badge Awarded", "Welcome to the game! You earned the Welcome badge.", nil)
	notify("Friend Request", "From Builderman", "rbxthumb://type=AvatarHeadShot&id=156&w=100&h=100", {
		lifetime = Settings.FriendLifetime,
		onClick = function()
			openAsk("Accept Friend Request from Builderman?", nil, function() end, function() end)
		end,
	})
end

genv.ClassicNotifications = api
api.Start()
