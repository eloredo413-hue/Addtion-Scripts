-- [[ RELEGACY (its own script, with its real options) ]]
-- loadstring(game:HttpGet("https://raw.githubusercontent.com/eloredo413-hue/Addtion-Scripts/main/Relegacy.lua"))()
--
-- Loads "Relegacy" by LuaW1z (SpookW1z) straight from the Roblox Creator Store
-- (https://create.roblox.com/store/asset/120164067652957/Relegacy) on your own client, and shows a window with the
-- model's REAL options: they are read from the model itself each time, not written here:
--   * the settings in its scripts' source (every "Key = value" of its settings tables, in their sections, with the
--     comments written next to them as their help)
--   * its value objects (BoolValue, NumberValue, StringValue...) and its attributes, if it has any
--   * its notes (the comments at the top of its script, or a README in the model): the "notes" button
-- Each option is shown as it is in the model: a box for true / false, a button that goes through the choices of an
-- Enum, a text box for numbers, text, colours and nil (a Lua value, like Color3.fromRGB(0, 0, 0)).
--
-- The "on" button starts it and turns it off. A change counts at once: the model is stopped and started again with it.
-- Off means off: its loops and events are stopped, what it made is removed, and the parts' colours, materials and
-- surfaces, the Lighting it changed and Lighting.Technology are put back. "defaults" puts the model's own values back.
-- Your choices (and on / off) are kept in RelegacyOptions.json and used the next time this is run.
-- Needs an executor that can load models (game:GetObjects).

local Env = (getgenv and getgenv()) or _G
-- (run again: the earlier window and run go first)
if type(Env.__RelegacyStop) == "function" then pcall(Env.__RelegacyStop) end
if type(Env.__RelegacyCleanup) == "function" then pcall(Env.__RelegacyCleanup) end
if Env.__RelegacyGui then pcall(function() Env.__RelegacyGui:Destroy() end) Env.__RelegacyGui = nil end

local ASSET_ID = 120164067652957
local SAVE_FILE = "RelegacyOptions.json"
local Lighting = game:GetService("Lighting")
local RunService = game:GetService("RunService")
local Players = game:GetService("Players")
local HttpService = game:GetService("HttpService")
local UserInputService = game:GetService("UserInputService")
local realTask = task
local realInstance = Instance

local function write(obj, prop, value)
	pcall(function() obj[prop] = value end)
end

local patchFor -- (below: the model's source with your options put in)
----------------------------------------------------------------------------------------------------
-- A RUN OF THE MODEL: its scripts run from their source in an environment of ours, so all of it can be stopped
----------------------------------------------------------------------------------------------------
local function forever()
	while true do coroutine.yield() end
end
-- (what the model finds for every global once it is stopped: calling anything waits for ever, so a loop or an event
-- of it that is still around stops there, quietly)
local dead
dead = setmetatable({}, {
	__index = function() return dead end,
	__newindex = function() end,
	__call = function() forever() end,
	__add = function() return dead end, __sub = function() return dead end,
	__mul = function() return dead end, __div = function() return dead end,
	__mod = function() return dead end, __pow = function() return dead end,
	__unm = function() return dead end,
	__lt = function() return false end, __le = function() return false end,
	__len = function() return 0 end,
	__concat = function() return "" end,
	__tostring = function() return "Relegacy (off)" end,
	__iter = function() return function() return nil end end,
})

Env.__RelegacyRuns = Env.__RelegacyRuns or {}
local PREFIX = "RelegacyModel#"

-- the run a function of the model's belongs to (its chunk name has the run's number), or nil
local function runOfFunction(fn)
	local okI, src = pcall(debug.info, fn, "s")
	if okI and type(src) == "string" then
		local id = string.match(src, "RelegacyModel#(%d+)")
		if id then
			local run = Env.__RelegacyRuns[tonumber(id)]
			if run and run.alive then return run end
			return nil
		end
	end
	if Env.__RelegacyChunkNames == false and getfenv then
		local okE, e = pcall(getfenv, fn)
		if okE and type(e) == "table" then
			for _, run in pairs(Env.__RelegacyRuns) do
				if run.alive and run.envs[e] then return run end
			end
		end
	end
	return nil
end

-- THE SIGNAL HOOK (once per game): a :Connect made by the model's code is noted, and its function is wrapped so
-- it does nothing once the model is stopped (and the parts it is given are noted before the model touches them)
local function installHook()
	if Env.__RelegacyChunkNames == nil then
		local okP, probe = pcall(function() return loadstring("return function() end", "=" .. PREFIX .. "0:probe")() end)
		local okI, src = false, nil
		if okP and probe then okI, src = pcall(debug.info, probe, "s") end
		Env.__RelegacyChunkNames = okI and type(src) == "string" and string.find(src, PREFIX, 1, true) ~= nil
	end
	if Env.__RelegacySignalHook ~= nil then return end
	Env.__RelegacySignalHook = false
	if not (hookmetamethod and getnamecallmethod) then return end
	local cc = newcclosure or function(f) return f end
	local ok = pcall(function()
		local old
		old = hookmetamethod(RunService.Heartbeat, "__namecall", cc(function(self, ...)
			local onConnect = Env.__RelegacyOnConnect
			if onConnect ~= nil and (not checkcaller or checkcaller()) then
				local method = getnamecallmethod()
				if method == "Connect" or method == "connect" or method == "Once" or method == "ConnectParallel" then
					local fn = ...
					if type(fn) == "function" then
						local run = onConnect(fn)
						if run then
							local conn = old(self, run.wrap(fn), select(2, ...))
							table.insert(run.conns, conn)
							return conn
						end
					end
				end
			end
			return old(self, ...)
		end))
	end)
	Env.__RelegacySignalHook = ok
end

local function anyRunAlive()
	for _, run in pairs(Env.__RelegacyRuns) do
		if run.alive then return true end
	end
	return false
end

-- (what a part looks like, noted before the model changes it)
local function snapPart(run, p)
	if run.snap[p] ~= nil then return end
	local ok, rec = pcall(function()
		return { p.Color, p.Material, p.TopSurface, p.BottomSurface, p.Reflectance }
	end)
	if ok then run.snap[p] = rec end
end

-- (an object the model makes again and again from one of its own, by :Clone(): told by its class, name and look)
local DECOR = {
	Texture = true, Decal = true, Highlight = true, SelectionBox = true, SurfaceAppearance = true, SurfaceGui = true,
	BoxHandleAdornment = true, SelectionSphere = true, SpecialMesh = false,
}
local function sigOf(o)
	local cls = o.ClassName
	if not DECOR[cls] then return nil end
	local extra = ""
	pcall(function()
		if cls == "Texture" or cls == "Decal" then
			extra = tostring(o.Texture) .. tostring(o.Face)
		elseif cls == "Highlight" then
			extra = tostring(o.OutlineColor) .. tostring(o.FillTransparency) .. tostring(o.OutlineTransparency)
		elseif cls == "SelectionBox" or cls == "SelectionSphere" or cls == "BoxHandleAdornment" then
			extra = tostring(o.Color3) .. tostring(o.Transparency)
		elseif cls == "SurfaceAppearance" then
			extra = tostring(o.ColorMap)
		end
	end)
	return cls .. "|" .. o.Name .. "|" .. extra
end

local function newRun()
	local id = (Env.__RelegacyRunCount or 0) + 1
	Env.__RelegacyRunCount = id
	local run = {
		id = id,
		alive = true,
		threads = setmetatable({}, { __mode = "k" }),
		envs = setmetatable({}, { __mode = "k" }),
		conns = {},
		ownConns = {},
		created = setmetatable({}, { __mode = "k" }),
		clones = setmetatable({}, { __mode = "k" }),
		children = setmetatable({}, { __mode = "k" }),
		snap = setmetatable({}, { __mode = "k" }),
		templateSigs = {},
		createdSigs = {},
		renderSteps = {},
		lightBase = {},
		lightChanged = {},
		lightRemoved = {},
		holderItems = {},
		modules = {},
		found = {},
	}
	local function track()
		run.threads[coroutine.running()] = true
	end
	local function gate(fn)
		if type(fn) ~= "function" then return fn end
		return function(...)
			if not run.alive then return end
			track()
			return fn(...)
		end
	end
	function run.wrap(fn)
		return function(...)
			if not run.alive then return end
			for i = 1, select("#", ...) do
				local a = select(i, ...)
				if typeof(a) == "Instance" and a:IsA("BasePart") then snapPart(run, a) end
			end
			return fn(...)
		end
	end
	local function spawner(real)
		return function(f, ...)
			if not run.alive then forever() end
			if type(f) == "thread" then
				run.threads[f] = true
				return real(f, ...)
			end
			local th = real(gate(f), ...)
			if type(th) == "thread" then run.threads[th] = true end
			return th
		end
	end
	run.task = setmetatable({
		spawn = spawner(realTask.spawn),
		defer = spawner(realTask.defer),
		delay = function(t, f, ...)
			if not run.alive then forever() end
			local th = realTask.delay(t, gate(f), ...)
			if type(th) == "thread" then run.threads[th] = true end
			return th
		end,
		wait = function(...)
			if not run.alive then forever() end
			track()
			local r = table.pack(realTask.wait(...))
			if not run.alive then forever() end
			return table.unpack(r, 1, r.n)
		end,
	}, { __index = realTask })
	run.wait = function(...)
		if not run.alive then forever() end
		track()
		local r = table.pack(wait(...))
		if not run.alive then forever() end
		return table.unpack(r, 1, r.n)
	end
	run.spawn = function(f)
		if not run.alive then forever() end
		return run.task.defer(f)
	end
	run.delay = function(t, f)
		return run.task.delay(t, f)
	end
	run.Instance = setmetatable({
		new = function(className, parent)
			if not run.alive then forever() end
			local obj = realInstance.new(className)
			run.created[obj] = true
			if parent ~= nil then obj.Parent = parent end
			return obj
		end,
		fromExisting = function(o)
			if not run.alive then forever() end
			local obj = realInstance.fromExisting(o)
			run.created[obj] = true
			return obj
		end,
	}, { __index = realInstance })
	Env.__RelegacyRuns[id] = run
	return run
end

----------------------------------------------------------------------------------------------------
-- Running the model's scripts from their source, with its settings put in
----------------------------------------------------------------------------------------------------
Env.__RelegacySources = Env.__RelegacySources or setmetatable({}, { __mode = "k" })
local function sourceOf(run, s)
	local ok, src = pcall(function() return s.Source end)
	if ok and type(src) == "string" and src ~= "" then return src end
	local pristine = run.pristineOf and run.pristineOf[s]
	if pristine then
		local hit = Env.__RelegacySources[pristine]
		if hit then return hit end
		local okP, srcP = pcall(function() return pristine.Source end)
		if okP and type(srcP) == "string" and srcP ~= "" then
			Env.__RelegacySources[pristine] = srcP
			return srcP
		end
	end
	if decompile then
		local target = pristine or s
		local ok2, dec = pcall(decompile, target)
		if ok2 and type(dec) == "string" and dec ~= "" then
			if pristine then Env.__RelegacySources[pristine] = dec end
			return dec
		end
	end
	return nil
end

local makeEnv
local function runChunk(run, s)
	local src = sourceOf(run, s)
	if not src then return false, "no source" end
	src = patchFor(run, s, src)
	-- (its render steps, by name: unbound when it stops)
	for name in string.gmatch(src, "BindToRenderStep%s*%(%s*[\"']([^\"']+)[\"']") do
		run.renderSteps[name] = true
	end
	local fn, err = loadstring(src, "=" .. PREFIX .. run.id .. ":" .. s.Name)
	if not fn then return false, err end
	if setfenv then setfenv(fn, makeEnv(run, s)) end
	return pcall(fn)
end
local function modelRequire(run, target)
	if typeof(target) == "Instance" and target:IsA("ModuleScript") then
		local hit = run.modules[target]
		if hit then return hit[1] end
		local ok, res = runChunk(run, target)
		if not ok then
			local okReal, real = pcall(require, target)
			if okReal then res = real else error(res) end
		end
		run.modules[target] = { res }
		return res
	end
	return require(target)
end
function makeEnv(run, s)
	local base = (getfenv and getfenv(0)) or _G
	local env = {
		script = s,
		require = function(target) return modelRequire(run, target) end,
		Instance = run.Instance,
		task = run.task,
		wait = run.wait, Wait = run.wait,
		spawn = run.spawn, Spawn = run.spawn,
		delay = run.delay, Delay = run.delay,
	}
	-- (its own globals stay in its environment, as for a script in Roblox; once stopped it finds none)
	setmetatable(env, {
		__index = function(_, k)
			if not run.alive then return dead end
			return base[k]
		end,
	})
	run.envs[env] = true
	return env
end

----------------------------------------------------------------------------------------------------
-- STOPPING A RUN: its threads, events and render steps, what it made, and what it changed put back
----------------------------------------------------------------------------------------------------
local LIGHT_PROPS = {
	"Ambient", "OutdoorAmbient", "Brightness", "ColorShift_Top", "ColorShift_Bottom", "EnvironmentDiffuseScale",
	"EnvironmentSpecularScale", "GlobalShadows", "ShadowSoftness", "ExposureCompensation", "FogColor", "FogEnd",
	"FogStart", "ClockTime", "GeographicLatitude",
}
local function getTech()
	local tech
	pcall(function() tech = Lighting.Technology end)
	if tech == nil and gethiddenproperty then pcall(function() tech = gethiddenproperty(Lighting, "Technology") end) end
	return tech
end
local function setTech(value)
	if value == nil then return end
	local ok = pcall(function() Lighting.Technology = value end)
	if not ok and sethiddenproperty then pcall(sethiddenproperty, Lighting, "Technology", value) end
end
Env.__RelegacyBaseTech = Env.__RelegacyBaseTech or getTech()

local function sweepConnections(run)
	if not getconnections then return 0 end
	local cam = workspace.CurrentCamera
	local signals = {}
	local function add(getter)
		local ok, sig = pcall(getter)
		if ok and sig then table.insert(signals, sig) end
	end
	for _, name in ipairs({ "RenderStepped", "Heartbeat", "Stepped", "PreRender", "PreAnimation", "PreSimulation", "PostSimulation" }) do
		add(function() return RunService[name] end)
	end
	for _, obj in ipairs({ workspace, Lighting, cam }) do
		if obj then
			add(function() return obj.DescendantAdded end)
			add(function() return obj.DescendantRemoving end)
			add(function() return obj.ChildAdded end)
			add(function() return obj.ChildRemoved end)
			add(function() return obj.Changed end)
		end
	end
	add(function() return workspace:GetPropertyChangedSignal("CurrentCamera") end)
	add(function() return Players.PlayerAdded end)
	add(function() return Players.LocalPlayer.CharacterAdded end)
	for _, prop in ipairs(LIGHT_PROPS) do
		add(function() return Lighting:GetPropertyChangedSignal(prop) end)
	end
	local n = 0
	for _, sig in ipairs(signals) do
		local ok, list = pcall(getconnections, sig)
		if ok and type(list) == "table" then
			for _, c in ipairs(list) do
				local fn
				pcall(function() fn = c.Function end)
				if type(fn) == "function" then
					local okI, src = pcall(debug.info, fn, "s")
					local mine = okI and type(src) == "string" and string.match(src, "RelegacyModel#(%d+)") == tostring(run.id)
					if not mine and Env.__RelegacyChunkNames == false and getfenv then
						local okE, e = pcall(getfenv, fn)
						mine = okE and run.envs[e] == true
					end
					if mine then
						pcall(function() c:Disconnect() end)
						n = n + 1
					end
				end
			end
		end
	end
	return n
end

local function stopRun(run, why)
	if not run or run.stopped then return end
	run.stopped = true
	Env.__RelegacyStopping = (Env.__RelegacyStopping or 0) + 1
	run.alive = false
	Env.__RelegacyRuns[run.id] = nil
	if not anyRunAlive() then Env.__RelegacyOnConnect = nil end
	if Env.__RelegacyRun == run then Env.__RelegacyRun = nil end
	local me = coroutine.running()
	-- its threads
	local nThreads = 0
	for th in pairs(run.threads) do
		if th ~= me and coroutine.status(th) ~= "dead" then
			if pcall(realTask.cancel, th) then nThreads = nThreads + 1 end
		end
	end
	-- its events and render steps
	local nConns = 0
	for _, c in ipairs(run.conns) do
		pcall(function() c:Disconnect() end)
		nConns = nConns + 1
	end
	run.conns = {}
	nConns = nConns + sweepConnections(run)
	for name in pairs(run.renderSteps) do
		pcall(function() RunService:UnbindFromRenderStep(name) end)
	end
	for _, c in ipairs(run.ownConns) do pcall(function() c:Disconnect() end) end
	run.ownConns = {}
	-- no globals left for whatever of it is still around
	for env in pairs(run.envs) do
		for k in pairs(env) do rawset(env, k, nil) end
	end
	-- what it made
	local nMade = 0
	local function destroy(obj)
		if obj and obj ~= Lighting and obj ~= workspace then
			if pcall(function() obj:Destroy() end) then nMade = nMade + 1 end
		end
	end
	for obj in pairs(run.created) do destroy(obj) end
	for obj in pairs(run.clones) do destroy(obj) end
	for obj in pairs(run.children) do destroy(obj) end
	for _, obj in ipairs(run.holderItems) do destroy(obj) end
	if run.holder and run.holder ~= Env.__RelegacyPristine then destroy(run.holder) end
	-- the parts as they were
	local nParts, count = 0, 0
	for part, rec in pairs(run.snap) do
		count = count + 1
		if part.Parent then
			pcall(function()
				local changed = false
				if part.Color ~= rec[1] then part.Color = rec[1] changed = true end
				if part.Material ~= rec[2] then part.Material = rec[2] changed = true end
				if part.TopSurface ~= rec[3] then part.TopSurface = rec[3] changed = true end
				if part.BottomSurface ~= rec[4] then part.BottomSurface = rec[4] changed = true end
				if part.Reflectance ~= rec[5] then part.Reflectance = rec[5] changed = true end
				if changed then nParts = nParts + 1 end
			end)
		end
		if count % 4000 == 0 then realTask.wait() end
	end
	run.snap = {}
	-- the Lighting it changed, its technology, and what it took out of Lighting
	for prop in pairs(run.lightChanged) do
		local box = run.lightBase[prop]
		if box then write(Lighting, prop, box[1]) end
	end
	if run.techBefore ~= nil and getTech() ~= run.techBefore then setTech(run.techBefore) end
	for _, child in ipairs(run.lightRemoved) do
		if child.Parent == nil then pcall(function() child.Parent = Lighting end) end
	end
	Env.__RelegacyStopping = math.max(0, (Env.__RelegacyStopping or 1) - 1)
	print(string.format("[Relegacy] stopped%s: %d threads, %d events, %d things it made, %d parts put back",
		why and (" (" .. why .. ")") or "", nThreads, nConns, nMade, nParts))
end



----------------------------------------------------------------------------------------------------
-- THE MODEL'S REAL OPTIONS, read from it
----------------------------------------------------------------------------------------------------
local OPTIONS = {}      -- every option, in the model's order
local PARSED = {}       -- pristine script -> { segs = { per line: list of strings / options } }
local NOTES = {}        -- the model's notes (comments at the top of its scripts, README text)

-- a plain value of a settings line (not code)
local function isLiteral(v)
	if v == "true" or v == "false" or v == "nil" or v == "math.huge" or v == "-math.huge" then return true end
	if string.match(v, "^%-?%d+%.?%d*$") or string.match(v, "^%-?%d*%.%d+$") then return true end
	if string.match(v, '^"[^"]*"$') or string.match(v, "^'[^']*'$") then return true end
	if string.match(v, "^Enum%.%w+%.%w+$") then return true end
	if string.match(v, "^Color3%.new%([%d%.,%s]*%)$") or string.match(v, "^Color3%.fromRGB%([%d%.,%s]*%)$")
		or string.match(v, "^Color3%.fromHex%([\"'][#%x]+[\"']%)$") then return true end
	if string.match(v, "^Vector3%.new%([%d%.,%s%-]*%)$") or string.match(v, "^BrickColor%.new%([\"'][^\"']*[\"']%)$") then return true end
	return false
end
local function kindOf(raw)
	if raw == "true" or raw == "false" then return "bool" end
	if string.match(raw, "^Enum%.%w+%.%w+$") then return "enum" end
	return "text"
end

-- a line split into its code and its comment, with the long comments / strings ([[ ]]) followed across lines
local function scanLine(line, long)
	local code, comment = {}, nil
	local i, n = 1, #line
	local q = nil
	while i <= n do
		if long then
			local close = "]" .. string.rep("=", long.level) .. "]"
			local e = string.find(line, close, i, true)
			if not e then
				if long.comment then long.text[#long.text + 1] = string.sub(line, i) end
				return table.concat(code), comment, long
			end
			if long.comment then long.text[#long.text + 1] = string.sub(line, i, e - 1) end
			if not long.comment then table.insert(code, string.sub(line, i, e + #close - 1)) end
			i = e + #close
			long = nil
		else
			local c = string.sub(line, i, i)
			if q then
				table.insert(code, c)
				if c == "\\" then table.insert(code, string.sub(line, i + 1, i + 1)) i = i + 1
				elseif c == q then q = nil end
				i = i + 1
			elseif c == '"' or c == "'" then
				q = c
				table.insert(code, c)
				i = i + 1
			elseif c == "-" and string.sub(line, i + 1, i + 1) == "-" then
				local eq = string.match(line, "^%[(=*)%[", i + 2)
				if eq then
					long = { level = #eq, comment = true, text = {} }
					i = i + 4 + #eq
				else
					comment = string.sub(line, i + 2)
					return table.concat(code), comment, nil
				end
			elseif c == "[" and string.match(line, "^%[=*%[", i) then
				local eq = string.match(line, "^%[(=*)%[", i)
				long = { level = #eq, comment = false, text = {} }
				table.insert(code, string.sub(line, i, i + #eq + 1))
				i = i + 2 + #eq
			else
				table.insert(code, c)
				i = i + 1
			end
		end
	end
	return table.concat(code), comment, long
end

local function trim(s) return (string.gsub(s, "^%s+", ""):gsub("%s+$", "")) end
local function braces(code)
	local stripped = string.gsub(code, '"[^"]*"', ""):gsub("'[^']*'", "")
	local _, opens = string.gsub(stripped, "{", "")
	local _, closes = string.gsub(stripped, "}", "")
	return opens, closes
end

-- the items of an inline table, split at its own commas (not those inside ( ) or quotes)
local function splitTop(inner)
	local items, cur, depth, q = {}, {}, 0, nil
	for i = 1, #inner do
		local c = string.sub(inner, i, i)
		if q then
			if c == q then q = nil end
			table.insert(cur, c)
		elseif c == '"' or c == "'" then
			q = c
			table.insert(cur, c)
		elseif c == "(" or c == "{" then
			depth = depth + 1
			table.insert(cur, c)
		elseif c == ")" or c == "}" then
			depth = depth - 1
			table.insert(cur, c)
		elseif c == "," and depth == 0 then
			table.insert(items, table.concat(cur))
			cur = {}
		else
			table.insert(cur, c)
		end
	end
	table.insert(items, table.concat(cur))
	return items
end

-- (a settings table is one named like one: Settings, Config, Options, Outlines, Surfaces... A list of data in its code,
-- like { name = "Mesh", prop = "TextureID" }, isn't settings: anything inside an unnamed table is left out)
local CONFIG_NAMES = { "setting", "config", "option", "pref", "relegacy", "outline", "surface", "lighting", "technology" }
local function configName(name)
	local n = string.lower(name or "")
	for _, w in ipairs(CONFIG_NAMES) do
		if string.find(n, w, 1, true) then return true end
	end
	return false
end
local parseStrict = true

local function parseScript(script, src, where)
	local rec = { segs = {} }
	local stack = {}
	local long = nil
	local seenFunction = false
	local pending = {} -- comment lines just above
	local count = {}
	local lineNo = 0
	local notesTaken = false
	local function inConfig()
		local top = stack[#stack]
		if not (stack[1] ~= nil and stack[1].root) or (top and top.anon) then return false end
		return not parseStrict or stack[1].nameOk == true
	end
	local function newOption(path, key, raw, comment)
		local pathText = table.concat(path, ".")
		local id = where .. "|" .. pathText .. "." .. key
		count[id] = (count[id] or 0) + 1
		if count[id] > 1 then id = id .. "#" .. count[id] end
		local help = {}
		for _, c in ipairs(pending) do table.insert(help, c) end
		if comment and trim(comment) ~= "" then table.insert(help, trim(comment)) end
		local opt = {
			id = id, key = key, section = pathText ~= "" and pathText or where, default = raw, value = raw,
			kind = kindOf(raw), help = table.concat(help, " "), source = "script", src = src,
		}
		table.insert(OPTIONS, opt)
		return opt
	end
	local function pathNow()
		local p = {}
		for _, f in ipairs(stack) do if f.name ~= "" then table.insert(p, f.name) end end
		return p
	end
	for line in string.gmatch(src .. "\n", "([^\n]*)\n") do
		lineNo = lineNo + 1
		local wasLong = long
		local code, comment, nowLong = scanLine(line, long)
		long = nowLong
		local segs = { line }
		local t = trim(code)
		if wasLong then
			-- (inside a long comment / string: a note, not code)
			if wasLong.comment and not notesTaken and #stack == 0 then
				local txt = trim(table.concat(wasLong.text, "\n"))
				if not long and txt ~= "" then table.insert(NOTES, txt) end
			end
			if not long then wasLong.text = {} end
		elseif long and long.comment and t == "" then
			-- (a long comment starts here: read on)
		elseif t == "" then
			if comment and #stack > 0 then table.insert(pending, trim(comment))
			elseif comment and #stack == 0 and not seenFunction and not notesTaken then
				table.insert(NOTES, trim(comment))
			else pending = {} end
		else
			local indent = string.match(code, "^(%s*)")
			local name = string.match(t, "^local%s+([%a_][%w_]*)%s*=%s*{$") or string.match(t, "^([%a_][%w_]*)%s*=%s*{$")
				or string.match(t, "^%[[\"']([^\"']+)[\"']%]%s*=%s*{$") or (t == "return {" and "settings") or nil
			if name then
				local parent = stack[#stack]
				table.insert(stack, { name = name, root = (#stack == 0 and #indent == 0) or (stack[1] ~= nil and stack[1].root),
					anon = parent ~= nil and parent.anon,
					nameOk = (#stack == 0 and (configName(name) or name == "settings")) or (stack[1] ~= nil and stack[1].nameOk) })
				pending = {}
			elseif string.match(t, "^}%s*[,;%)]?$") then
				table.remove(stack)
				if #stack == 0 then seenFunction = true end
				pending = {}
			else
				local handled = false
				if inConfig() then
					-- an inline table: Key = { A = 1, B = true },
					local before, key, eq, inner, after = string.match(code, "^(%s*)([%a_][%w_]*)(%s*=%s*{)(.*)(}%s*,?%s*)$")
					if key and string.find(inner, "=", 1, true) then
						segs = { before .. key .. eq }
						local path = pathNow()
						table.insert(path, key)
						local first = true
						for _, item in ipairs(splitTop(inner)) do
							if not first then table.insert(segs, ",") end
							first = false
							local ib, ik, ie, iv, it = string.match(item, "^(%s*)([%a_][%w_]*)(%s*=%s*)(.-)(%s*)$")
							if ik and isLiteral(iv) then
								table.insert(segs, ib .. ik .. ie)
								table.insert(segs, newOption(path, ik, iv, nil))
								table.insert(segs, it)
							else
								table.insert(segs, item)
							end
						end
						table.insert(segs, after .. (comment and ("--" .. comment) or ""))
						handled = true
					else
						local b2, k2, e2, v2, a2 = string.match(code, "^(%s*)([%a_][%w_]*)(%s*=%s*)(.-)(%s*[,;]?%s*)$")
						if not k2 then
							b2, k2, e2, v2, a2 = string.match(code, "^(%s*%[[\"'])([^\"']+)([\"']%]%s*=%s*)(.-)(%s*[,;]?%s*)$")
						end
						if k2 and isLiteral(v2) then
							local opt = newOption(pathNow(), k2, v2, comment)
							segs = { b2 .. k2 .. e2, opt, a2 .. (comment and ("--" .. comment) or "") }
							handled = true
						end
					end
				elseif #stack == 0 and not seenFunction and not parseStrict then
					local b3, k3, e3, v3, a3 = string.match(code, "^(%s*local%s+)([%a_][%w_]*)(%s*=%s*)(.-)(%s*;?%s*)$")
					if k3 and isLiteral(v3) then
						local opt = newOption({}, k3, v3, comment)
						segs = { b3 .. k3 .. e3, opt, a3 .. (comment and ("--" .. comment) or "") }
						handled = true
					end
				end
				-- (plain "local X = value" lines count as options only at the top, before its code starts: a function, a
				-- line that isn't a "local", or the end of its settings table)
				if #stack == 0 and (string.find(t, "function", 1, true) or not string.match(t, "^local%s")) then
					seenFunction = true
					notesTaken = true
				end
				if not handled then
					local opens, closes = braces(code)
					for _ = 1, opens do
						table.insert(stack, { name = "", root = stack[1] ~= nil and stack[1].root, anon = true,
							nameOk = stack[1] ~= nil and stack[1].nameOk })
					end
					for _ = 1, closes do table.remove(stack) end
				end
				pending = {}
			end
			if #stack > 0 then notesTaken = true end
		end
		table.insert(rec.segs, segs)
	end
	PARSED[script] = rec
end

-- the script's source again, with the values picked put in
local function buildSource(rec)
	local out = {}
	for i, segs in ipairs(rec.segs) do
		local parts = {}
		for _, seg in ipairs(segs) do
			if type(seg) == "table" then table.insert(parts, seg.value) else table.insert(parts, seg) end
		end
		out[i] = table.concat(parts)
	end
	return table.concat(out, "\n")
end
function patchFor(run, s, src)
	local pristine = (run.pristineOf and run.pristineOf[s]) or s
	local rec = PARSED[pristine]
	if not rec then return src end
	return buildSource(rec)
end

-- a value written the Lua way (for value objects and attributes)
local function toLiteral(v)
	local t = typeof(v)
	if t == "boolean" or t == "number" then return tostring(v) end
	if t == "string" then return string.format("%q", v) end
	if t == "EnumItem" then return tostring(v) end
	if t == "Color3" then return string.format("Color3.fromRGB(%d, %d, %d)", v.R * 255 + 0.5, v.G * 255 + 0.5, v.B * 255 + 0.5) end
	if t == "BrickColor" then return string.format("BrickColor.new(%q)", v.Name) end
	if t == "Vector3" then return string.format("Vector3.new(%g, %g, %g)", v.X, v.Y, v.Z) end
	return nil
end
local function evalLiteral(raw)
	local fn = loadstring("return " .. raw)
	if not fn then return false, nil end
	return pcall(fn)
end

local function relPath(obj, root)
	local names = {}
	local o = obj
	while o and o ~= root do
		table.insert(names, 1, o.Name)
		o = o.Parent
	end
	return table.concat(names, ".")
end

local function sourceOfPristine(s)
	local hit = Env.__RelegacySources[s]
	if hit then return hit end
	local ok, src = pcall(function() return s.Source end)
	if ok and type(src) == "string" and src ~= "" then Env.__RelegacySources[s] = src return src end
	if decompile then
		local ok2, dec = pcall(decompile, s)
		if ok2 and type(dec) == "string" and dec ~= "" then Env.__RelegacySources[s] = dec return dec end
	end
	return nil
end

local VALUE_CLASSES = { BoolValue = true, NumberValue = true, IntValue = true, StringValue = true, Color3Value = true,
	BrickColorValue = true, Vector3Value = true }

local readOptionsPass
local function readOptions(pristine)
	-- (first only tables named like settings; if none is found, every named table at the top, as before)
	parseStrict = true
	local scripts, unread = readOptionsPass(pristine)
	local any = false
	for _, opt in ipairs(OPTIONS) do if opt.source == "script" then any = true break end end
	if not any then
		parseStrict = false
		scripts, unread = readOptionsPass(pristine)
	end
	return scripts, unread
end
function readOptionsPass(pristine)
	OPTIONS, PARSED, NOTES = {}, {}, {}
	local scripts, unread = 0, 0
	local list = pristine:GetDescendants()
	-- (its main script first: its settings are what its video shows)
	table.sort(list, function(a, b)
		local ma = a:IsA("LocalScript") and string.find(string.lower(a.Name), "relegacy", 1, true) ~= nil
		local mb = b:IsA("LocalScript") and string.find(string.lower(b.Name), "relegacy", 1, true) ~= nil
		if ma ~= mb then return ma end
		return false
	end)
	for _, d in ipairs(list) do
		if d:IsA("LuaSourceContainer") then
			local src = sourceOfPristine(d)
			if src then
				scripts = scripts + 1
				parseScript(d, src, relPath(d, pristine))
			else
				unread = unread + 1
			end
		end
	end
	for _, d in ipairs(pristine:GetDescendants()) do
		if VALUE_CLASSES[d.ClassName] then
			local raw = toLiteral(d.Value)
			if raw then
				if d:IsA("StringValue") and string.find(string.lower(d.Name), "readme", 1, true) then
					table.insert(NOTES, d.Value)
				else
					local where = relPath(d.Parent, pristine)
					table.insert(OPTIONS, { id = "value|" .. relPath(d, pristine), key = d.Name,
						section = where ~= "" and where or "values", default = raw, value = raw, kind = kindOf(raw),
						help = d.ClassName, source = "value", target = d })
				end
			end
		end
		local okA, attrs = pcall(function() return d:GetAttributes() end)
		if okA and type(attrs) == "table" then
			for name, v in pairs(attrs) do
				local raw = toLiteral(v)
				if raw then
					table.insert(OPTIONS, { id = "attr|" .. relPath(d, pristine) .. "@" .. name, key = name,
						section = relPath(d, pristine) .. " (attributes)", default = raw, value = raw, kind = kindOf(raw),
						help = "attribute", source = "attr", target = d, attr = name })
				end
			end
		end
	end
	return scripts, unread
end

-- (value objects and attributes: put on the run's own copy of the model)
local function applyObjectOptions(run)
	for _, opt in ipairs(OPTIONS) do
		if opt.source ~= "script" then
			local target = run.cloneOf and run.cloneOf[opt.target] or opt.target
			local ok, v = evalLiteral(opt.value)
			if ok and target then
				pcall(function()
					if opt.source == "value" then target.Value = v else target:SetAttribute(opt.attr, v) end
				end)
			end
		end
	end
end

----------------------------------------------------------------------------------------------------
-- STARTING THE MODEL (a run)
----------------------------------------------------------------------------------------------------
Env.__RelegacyStartWindow = 0
local function inStart()
	return os.clock() < Env.__RelegacyStartWindow
end

local function loadPristine()
	local cached = Env.__RelegacyPristine
	if cached then return cached end
	local ok, objects = pcall(function() return game:GetObjects("rbxassetid://" .. ASSET_ID) end)
	if not ok or type(objects) ~= "table" or #objects == 0 then
		return nil, tostring(objects)
	end
	local folder = realInstance.new("Folder")
	folder.Name = "Relegacy"
	for _, obj in ipairs(objects) do obj.Parent = folder end
	-- (which of its scripts are switched on, as it came)
	Env.__RelegacyWasOn = setmetatable({}, { __mode = "k" })
	for _, d in ipairs(folder:GetDescendants()) do
		if d:IsA("LocalScript") or d:IsA("Script") then
			local on = true
			pcall(function() on = d.Enabled end)
			Env.__RelegacyWasOn[d] = on
		end
	end
	Env.__RelegacyPristine = folder
	return folder
end

local onRunState -- (the window: told when a run starts and stops)

local function startModel(run, pristine)
	run.threads[coroutine.running()] = true
	installHook()
	if not run.alive then return end

	-- every part as it is now, before the model changes it (a few thousand a frame)
	local count = 0
	for _, d in ipairs(workspace:GetDescendants()) do
		if d:IsA("BasePart") then
			snapPart(run, d)
			count = count + 1
			if count % 4000 == 0 then
				realTask.wait()
				if not run.alive then return end
			end
		end
	end
	-- the Lighting as it is now, and its technology
	for _, prop in ipairs(LIGHT_PROPS) do
		local ok, v = pcall(function() return Lighting[prop] end)
		if ok then run.lightBase[prop] = { v } end
	end
	run.techBefore = getTech()

	-- the model's own copy for this run (the one from Roblox is kept as it came, for the next run)
	local okC, holder = pcall(function() return pristine:Clone() end)
	if not okC or not holder then holder = pristine end
	run.holder = holder
	run.pristineOf = setmetatable({}, { __mode = "k" })
	run.cloneOf = setmetatable({}, { __mode = "k" })
	local pd, hd = pristine:GetDescendants(), holder:GetDescendants()
	if holder ~= pristine and #pd == #hd then
		for i, d in ipairs(hd) do
			run.pristineOf[d] = pd[i]
			run.cloneOf[pd[i]] = d
		end
	end
	applyObjectOptions(run)
	local mains = {}
	for _, d in ipairs(hd) do
		if holder ~= pristine then table.insert(run.holderItems, d) end
		local sig = sigOf(d)
		if sig then run.templateSigs[sig] = true end
		-- (every script of it that is switched on in the model: LocalScripts and Scripts alike. Relegacy is made to be
		-- put in a game in Studio, so its main code can be a Script; what it does is looks (Lighting, parts), which
		-- work the same from here. Ones switched off in the model are copies it hands out itself, so they're left.)
		if d:IsA("LocalScript") or d:IsA("Script") then
			local wasOn = Env.__RelegacyWasOn or {}
			local on = wasOn[run.pristineOf[d] or d]
			if on == nil then on = true pcall(function() on = d.Enabled end) end
			pcall(function() d.Enabled = false end)
			if on then
				if string.find(string.lower(d.Name), "relegacy", 1, true) then table.insert(mains, 1, d)
				else table.insert(mains, d) end
			end
		end
	end
	if #mains == 0 then
		warn("[Relegacy] the model has no client script to run")
		stopRun(run, "no script")
		if onRunState then onRunState() end
		return
	end

	-- what it does from here on: parts it gets to (noted before it changes them), its clones, the Lighting it changes
	local function added(d)
		if not run.alive then return end
		if d:IsA("BasePart") then snapPart(run, d) return end
		local sig = sigOf(d)
		if not sig then return end
		if run.created[d] then
			run.createdSigs[sig] = true
		elseif run.templateSigs[sig] or run.createdSigs[sig] then
			run.clones[d] = true
		end
	end
	table.insert(run.ownConns, workspace.DescendantAdded:Connect(added))
	table.insert(run.ownConns, Lighting.DescendantAdded:Connect(added))
	table.insert(run.ownConns, Lighting.Changed:Connect(function(prop)
		if inStart() and run.lightBase[prop] then run.lightChanged[prop] = true end
	end))
	for _, parent in ipairs({ Lighting, workspace.CurrentCamera }) do
		if parent then
			table.insert(run.ownConns, parent.ChildAdded:Connect(function(child)
				if not run.alive or not inStart() then return end
				if child:IsA("PostEffect") or child:IsA("Sky") or child:IsA("Atmosphere") or child:IsA("Clouds") then
					run.children[child] = true
				end
			end))
		end
	end
	table.insert(run.ownConns, Lighting.ChildRemoved:Connect(function(child)
		if not inStart() or run.children[child] or run.created[child] then return end
		table.insert(run.lightRemoved, child)
	end))

	Env.__RelegacyStartWindow = os.clock() + 20
	-- (its scripts can't be read in this executor: they run as they are, as Roblox runs them, under your PlayerScripts;
	-- your options can't be put in then, and turning it off destroys them, which stops them)
	if not sourceOf(run, mains[1]) and holder ~= pristine then
		local player = Players.LocalPlayer
		local home = player:FindFirstChildOfClass("PlayerScripts") or player:FindFirstChildOfClass("PlayerGui")
		holder.Parent = home
		for _, s in ipairs(mains) do pcall(function() s.Enabled = true end) end
		run.started = true
		run.asIs = true
		print("[Relegacy] started " .. mains[1].Name .. " as it is (its source can't be read here, so the options can't be put in)")
		if onRunState then onRunState() end
		return
	end
	Env.__RelegacyOnConnect = runOfFunction
	for _, s in ipairs(mains) do
		realTask.spawn(function()
			run.threads[coroutine.running()] = true
			local okRun, err = runChunk(run, s)
			if not okRun and run.alive then
				run.lastError = tostring(err)
				warn("[Relegacy] " .. s.Name .. ": " .. tostring(err))
				if onRunState then onRunState() end
			end
		end)
	end
	run.started = true
	-- (Lighting.Technology can't be set by a game's own scripts: what Relegacy's Technology setting picks is set here)
	for _, opt in ipairs(OPTIONS) do
		if string.find(string.lower(opt.key), "tech", 1, true) then
			local name = string.match(opt.value, "(%w+)[\"']?$")
			local tech
			pcall(function() tech = Enum.Technology[name] end)
			if tech then
				setTech(tech)
				print("[Relegacy] Lighting.Technology set to " .. tostring(name) .. " (now " .. tostring(getTech()) .. ")")
			end
			break
		end
	end
	local names = {}
	for _, m in ipairs(mains) do table.insert(names, m.Name) end
	run.scriptNames = table.concat(names, ", ")
	print("[Relegacy] running its scripts: " .. run.scriptNames)
	print("[Relegacy] started " .. mains[1].Name .. " (" .. count .. " parts noted to put back when it's turned off)"
		.. (Env.__RelegacySignalHook and "" or " (no signal hook in this executor: its events are found with getconnections when it stops)"))
	if onRunState then onRunState() end
end

----------------------------------------------------------------------------------------------------
-- YOUR CHOICES (RelegacyOptions.json)
----------------------------------------------------------------------------------------------------
local savedChoices = { enabled = false, values = {}, lighting = {} }
pcall(function()
	if isfile and readfile and isfile(SAVE_FILE) then
		local data = HttpService:JSONDecode(readfile(SAVE_FILE))
		if type(data) == "table" then
			savedChoices.enabled = data.enabled == true
			if type(data.values) == "table" then savedChoices.values = data.values end
			if type(data.lighting) == "table" then savedChoices.lighting = data.lighting end
		end
	end
end)
local function saveChoices()
	local values = {}
	for _, opt in ipairs(OPTIONS) do
		if opt.value ~= opt.default then values[opt.id] = opt.value end
	end
	-- (choices for options this version of the model doesn't have are kept too)
	for id, v in pairs(savedChoices.values) do
		local known = false
		for _, opt in ipairs(OPTIONS) do if opt.id == id then known = true break end end
		if not known then values[id] = v end
	end
	savedChoices.values = values
	pcall(function()
		if writefile then writefile(SAVE_FILE, HttpService:JSONEncode(savedChoices)) end
	end)
end

----------------------------------------------------------------------------------------------------
-- ON / OFF / RESTART
----------------------------------------------------------------------------------------------------
local enabled = false
local pristineModel = nil
local currentRun = nil
local restartToken = 0

----------------------------------------------------------------------------------------------------
-- THE VIDEO'S LIGHTING: what Lighting was set to in Relegacy's video (Relegacy itself doesn't set it: its notes say
-- the brightness is yours to set). Each part can be switched off; all on = as in the video. Kept that way while it's
-- on (a game script changing it back is undone), put back when it's turned off.
----------------------------------------------------------------------------------------------------
local VIDEO_LIGHT = {
	{ key = "Lighting", label = "Lighting values", help = "Ambient 70, OutdoorAmbient 70, Brightness 3, no ColorShift, EnvironmentDiffuse / Specular 0, GlobalShadows on, ExposureCompensation 0; the game's Atmosphere, Bloom, SunRays and DepthOfField set aside." },
	{ key = "Fog", label = "No fog", help = "FogStart / FogEnd inf, FogColor 192." },
	{ key = "Time", label = "10:30 in the morning", help = "ClockTime 10.5, GeographicLatitude 0, kept there." },
	{ key = "Sky", label = "Classic sky", help = "Roblox's classic sky (the game's own sky set aside)." },
	{ key = "Bloom", label = "Bloom", help = "A Bloom effect, as Roblox makes it." },
	{ key = "SunRays", label = "SunRays", help = "A SunRays effect, as Roblox makes it." },
	{ key = "DepthOfField", label = "DepthOfField", help = "A DepthOfField effect, as Roblox makes it (far things a little blurred)." },
	{ key = "Tonemapper", label = "Retro tonemapper", help = "A ColorGradingEffect with the Retro tonemapper." },
}
local function lightOn(key)
	local v = savedChoices.lighting[key]
	if v == nil then return true end
	return v == true
end
local lightSaved, lightConns, lightAdded, lightAside = {}, {}, {}, {}
local lightValues = {}
local function setLight(prop, value)
	local ok, old = pcall(function() return Lighting[prop] end)
	if not ok then return end
	if lightSaved[prop] == nil then lightSaved[prop] = { old } end
	lightValues[prop] = value
	write(Lighting, prop, value)
	table.insert(lightConns, Lighting:GetPropertyChangedSignal(prop):Connect(function()
		local want = lightValues[prop]
		if want ~= nil and Lighting[prop] ~= want then write(Lighting, prop, want) end
	end))
end
local function lightAsideObj(v)
	table.insert(lightAside, { v, v.Parent })
	pcall(function() v.Parent = nil end)
end
local function lightAdd(className, name, setup)
	pcall(function()
		local e = realInstance.new(className)
		e.Name = name
		if setup then setup(e) end
		table.insert(lightAdded, e)
		e.Parent = Lighting
	end)
end
local function cleanupVideoLighting()
	for _, c in ipairs(lightConns) do pcall(function() c:Disconnect() end) end
	lightConns = {}
	lightValues = {}
	for prop, box in pairs(lightSaved) do write(Lighting, prop, box[1]) end
	lightSaved = {}
	for _, e in ipairs(lightAdded) do pcall(function() e:Destroy() end) end
	lightAdded = {}
	for _, pair in ipairs(lightAside) do pcall(function() pair[1].Parent = pair[2] end) end
	lightAside = {}
end
local function applyVideoLighting()
	cleanupVideoLighting()
	if lightOn("Lighting") then
		setLight("Ambient", Color3.fromRGB(70, 70, 70))
		setLight("OutdoorAmbient", Color3.fromRGB(70, 70, 70))
		setLight("Brightness", 3)
		setLight("ColorShift_Bottom", Color3.new(0, 0, 0))
		setLight("ColorShift_Top", Color3.new(0, 0, 0))
		setLight("EnvironmentDiffuseScale", 0)
		setLight("EnvironmentSpecularScale", 0)
		setLight("GlobalShadows", true)
		setLight("ExposureCompensation", 0)
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("Atmosphere") or v:IsA("SunRaysEffect") or v:IsA("DepthOfFieldEffect") or v:IsA("BloomEffect")
				or v:IsA("ColorCorrectionEffect") then
				lightAsideObj(v)
			end
		end
	end
	if lightOn("Fog") then
		setLight("FogEnd", math.huge)
		setLight("FogStart", math.huge)
		setLight("FogColor", Color3.fromRGB(192, 192, 192))
	end
	if lightOn("Time") then
		setLight("ClockTime", 10.5)
		setLight("GeographicLatitude", 0)
	end
	if lightOn("Sky") then
		for _, v in ipairs(Lighting:GetChildren()) do
			if v:IsA("Sky") then lightAsideObj(v) end
		end
		lightAdd("Sky", "RelegacySky", function(sky)
			local side = "rbxassetid://6444884337"
			sky.SkyboxBk, sky.SkyboxFt, sky.SkyboxLf, sky.SkyboxRt = side, side, side, side
			sky.SkyboxDn = "rbxassetid://6444884785"
			sky.SkyboxUp = "rbxassetid://6412503613"
			sky.MoonTextureId = "rbxassetid://6444320592"
			sky.SunTextureId = "rbxassetid://6196665106"
		end)
	end
	if lightOn("Bloom") then lightAdd("BloomEffect", "RelegacyBloom") end
	if lightOn("SunRays") then lightAdd("SunRaysEffect", "RelegacySunRays") end
	if lightOn("DepthOfField") then lightAdd("DepthOfFieldEffect", "RelegacyDepthOfField") end
	if lightOn("Tonemapper") then
		lightAdd("ColorGradingEffect", "RelegacyColorGrading", function(g)
			pcall(function() g.TonemapperPreset = Enum.TonemapperPreset.Retro end)
		end)
	end
end

local function stopCurrent(why)
	local list = {}
	for _, r in pairs(Env.__RelegacyRuns) do table.insert(list, r) end
	for _, r in ipairs(list) do stopRun(r, why) end
	currentRun = nil
	Env.__RelegacyOnConnect = nil
end
local function startCurrent()
	if not pristineModel or not enabled then return end
	local waited = 0
	while (Env.__RelegacyStopping or 0) > 0 and waited < 10 do waited = waited + realTask.wait() end
	if not enabled then return end
	applyVideoLighting()
	currentRun = newRun()
	Env.__RelegacyRun = currentRun
	realTask.spawn(startModel, currentRun, pristineModel)
end
local function restartSoon()
	restartToken = restartToken + 1
	local token = restartToken
	realTask.delay(0.6, function()
		if token ~= restartToken or not enabled then return end
		stopCurrent("an option changed")
		startCurrent()
	end)
end

Env.__RelegacyStop = function()
	enabled = false
	restartToken = restartToken + 1
	stopCurrent("turned off")
	cleanupVideoLighting()
end

----------------------------------------------------------------------------------------------------
-- THE WINDOW (Bloxy's look: dark panel, gold titles, Arial Bold)
----------------------------------------------------------------------------------------------------
local GOLD = Color3.fromRGB(255, 220, 120)
local BUTTON = Color3.fromRGB(70, 70, 70)
local STROKE = Color3.fromRGB(160, 160, 160)
local ON_BG = Color3.fromRGB(30, 140, 30)
local ON_STROKE = Color3.fromRGB(80, 220, 80)
local FONT = Enum.Font.ArialBold
local FONT_PLAIN = Enum.Font.Arial

local function corner(obj, r)
	local c = realInstance.new("UICorner")
	c.CornerRadius = UDim.new(0, r or 6)
	c.Parent = obj
	return c
end
local function stroke(obj, color)
	local s = realInstance.new("UIStroke")
	s.Color = color or STROKE
	s.Thickness = 1
	s.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	s.Parent = obj
	return s
end
local function label(parent, text, size, color, font)
	local l = realInstance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Text = text
	l.TextSize = size or 14
	l.TextColor3 = color or Color3.new(1, 1, 1)
	l.Font = font or FONT
	l.TextXAlignment = Enum.TextXAlignment.Left
	l.Parent = parent
	return l
end
local function button(parent, text, w, h)
	local b = realInstance.new("TextButton")
	b.Size = UDim2.new(0, w, 0, h)
	b.BackgroundColor3 = BUTTON
	b.Text = text
	b.TextSize = 14
	b.TextColor3 = Color3.new(1, 1, 1)
	b.Font = FONT
	b.AutoButtonColor = true
	b.Parent = parent
	corner(b, 6)
	local s = stroke(b)
	return b, s
end

local gui = realInstance.new("ScreenGui")
gui.Name = "RelegacyOptions"
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.DisplayOrder = 60
gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
local parented = false
if gethui then parented = pcall(function() gui.Parent = gethui() end) end
if not parented then parented = pcall(function() gui.Parent = game:GetService("CoreGui") end) end
if not parented then
	local player = Players.LocalPlayer
	gui.Parent = player:WaitForChild("PlayerGui")
end
Env.__RelegacyGui = gui

-- (sized to the screen: a phone held sideways is only ~350 tall; bigger buttons where it's touch)
local camera = workspace.CurrentCamera
local view = camera and camera.ViewportSize or Vector2.new(800, 600)
if view.X < 100 or view.Y < 100 then view = Vector2.new(800, 600) end
local touch = UserInputService.TouchEnabled
local W = math.floor(math.min(330, view.X - 24))
local H = math.floor(math.min(430, view.Y - (touch and 70 or 40)))
local ROW = touch and 36 or 30
local BOX = touch and 28 or 22

local panel = realInstance.new("Frame")
panel.Name = "Panel"
panel.Size = UDim2.new(0, W, 0, H)
panel.Position = UDim2.new(0.5, -W / 2, 0.5, -H / 2 + (touch and 18 or 0))
panel.BackgroundColor3 = Color3.new(0, 0, 0)
panel.BackgroundTransparency = 0.35
panel.Active = true
panel.Parent = gui
corner(panel, 6)
stroke(panel)

local title = label(panel, "relegacy", 18, GOLD)
title.Position = UDim2.new(0, 10, 0, 6)
title.Size = UDim2.new(1, -60, 0, 22)
local line = realInstance.new("Frame")
line.BorderSizePixel = 0
line.BackgroundColor3 = GOLD
line.BackgroundTransparency = 0.5
line.Position = UDim2.new(0, 10, 0, 30)
line.Size = UDim2.new(1, -20, 0, 1)
line.Parent = panel

local hideBtn = button(panel, "-", touch and 34 or 24, touch and 28 or 22)
hideBtn.Position = UDim2.new(1, touch and -40 or -32, 0, 4)

local status = label(panel, "loading the model from the Creator Store...", 12, Color3.fromRGB(200, 200, 200), FONT_PLAIN)
status.Position = UDim2.new(0, 10, 0, 34)
status.Size = UDim2.new(1, -20, 0, 16)
status.TextTruncate = Enum.TextTruncate.AtEnd

local BTN_H = touch and 32 or 26
local onBtn, onStroke = button(panel, "turn on", 92, BTN_H)
onBtn.Position = UDim2.new(0, 10, 0, 54)
local defaultsBtn = button(panel, "reset all", 84, BTN_H)
defaultsBtn.Position = UDim2.new(0, 108, 0, 54)
local notesBtn = button(panel, "info", 60, BTN_H)
notesBtn.Position = UDim2.new(0, 198, 0, 54)

local TOP = 54 + BTN_H + 8
local scroll = realInstance.new("ScrollingFrame")
scroll.Position = UDim2.new(0, 6, 0, TOP)
scroll.Size = UDim2.new(1, -12, 1, -TOP - 6)
scroll.ScrollingDirection = Enum.ScrollingDirection.Y
scroll.ElasticBehavior = Enum.ElasticBehavior.Always
scroll.BackgroundTransparency = 1
scroll.BorderSizePixel = 0
scroll.ScrollBarThickness = touch and 6 or 4
scroll.CanvasSize = UDim2.new(0, 0, 0, 0)
scroll.AutomaticCanvasSize = Enum.AutomaticSize.Y
scroll.Parent = panel
local listLayout = realInstance.new("UIListLayout")
listLayout.SortOrder = Enum.SortOrder.LayoutOrder
listLayout.Padding = UDim.new(0, 2)
listLayout.Parent = scroll

-- the notes (the model's own comments / README)
local notesFrame = realInstance.new("ScrollingFrame")
notesFrame.Position = scroll.Position
notesFrame.Size = scroll.Size
notesFrame.BackgroundTransparency = 1
notesFrame.BorderSizePixel = 0
notesFrame.ScrollBarThickness = 4
notesFrame.AutomaticCanvasSize = Enum.AutomaticSize.Y
notesFrame.CanvasSize = UDim2.new(0, 0, 0, 0)
notesFrame.Visible = false
notesFrame.Parent = panel
local saveCodeBtn = button(notesFrame, "save Relegacy's code (to send)", 230, touch and 32 or 26)
saveCodeBtn.Position = UDim2.new(0, 4, 0, 4)
local notesText = label(notesFrame, "", 12, Color3.fromRGB(220, 220, 220), FONT_PLAIN)
notesText.Position = UDim2.new(0, 4, 0, (touch and 32 or 26) + 12)
notesText.Size = UDim2.new(1, -10, 0, 0)
notesText.AutomaticSize = Enum.AutomaticSize.Y
notesText.TextWrapped = true
notesText.TextYAlignment = Enum.TextYAlignment.Top

-- the small button that brings the window back
local reopen = button(gui, "relegacy", 90, touch and 34 or 26)
reopen.Position = UDim2.new(0, 8, 0.5, 40)
reopen.Visible = false
hideBtn.Activated:Connect(function() panel.Visible = false reopen.Visible = true end)
reopen.Activated:Connect(function() panel.Visible = true reopen.Visible = false end)

-- dragged by its title (mouse or touch)
do
	local dragging, startPos, startInput
	panel.InputBegan:Connect(function(input)
		if input.UserInputType == Enum.UserInputType.MouseButton1 or input.UserInputType == Enum.UserInputType.Touch then
			local y = input.Position.Y - panel.AbsolutePosition.Y
			if y <= 34 then
				dragging = input
				startPos = panel.Position
				startInput = input.Position
			end
		end
	end)
	UserInputService.InputChanged:Connect(function(input)
		if not dragging then return end
		local moving = (dragging.UserInputType == Enum.UserInputType.Touch
			and input == dragging)
			or (dragging.UserInputType ~= Enum.UserInputType.Touch and input.UserInputType == Enum.UserInputType.MouseMovement)
		if moving then
			local d = input.Position - startInput
			local x = startPos.X.Offset + d.X
			local y = startPos.Y.Offset + d.Y
			-- (kept on the screen, so it can't be dragged away out of reach)
			local vp = gui.AbsoluteSize
			if vp.X > 0 and vp.Y > 0 then
				local cx, cy = vp.X * startPos.X.Scale, vp.Y * startPos.Y.Scale
				x = math.clamp(x, -cx, vp.X - cx - W)
				y = math.clamp(y, -cy, vp.Y - cy - 40)
			end
			panel.Position = UDim2.new(startPos.X.Scale, x, startPos.Y.Scale, y)
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		if input == dragging or input.UserInputType == Enum.UserInputType.MouseButton1 then dragging = nil end
	end)
end

local function setOnLook()
	onBtn.Text = enabled and "on (tap: off)" or "turn on"
	onBtn.TextSize = enabled and 12 or 14
	onBtn.BackgroundColor3 = enabled and ON_BG or BUTTON
	onStroke.Color = enabled and ON_STROKE or STROKE
end

local order = 0
local function nextOrder() order = order + 1 return order end
local controls = {}

-- WHAT THE SETTINGS MEAN, in plain words (the ones Relegacy is known to have; any other keeps its own name and comment)
local NO_VALUE = "nil"
local COLOR_CHOICES = {
	{ NO_VALUE, "Relegacy's own" },
	{ "Color3.fromRGB(0, 0, 0)", "black" },
	{ "Color3.fromRGB(64, 64, 64)", "dark grey" },
	{ "Color3.fromRGB(128, 128, 128)", "grey" },
	{ "Color3.fromRGB(255, 255, 255)", "white" },
	{ "Color3.fromRGB(196, 40, 28)", "red" },
	{ "Color3.fromRGB(13, 105, 172)", "blue" },
}
local KNOWN = {
	technology = { label = "lighting to copy", help = "Which old Roblox lighting the game is made to look like.",
		choices = {
			{ "Enum.Technology.Voxel", "Voxel: shiny (2013 - 2019)" },
			{ "Enum.Technology.ShadowMap", "ShadowMap (2018 - 2019)" },
			{ "Enum.Technology.Compatibility", "Compatibility (2019 - 2024)" },
			{ "Enum.Technology.Legacy", "Legacy: the original (may look too bright)" },
		} },
	highlights = { label = "outlines on parts", help = "The thin outline every part had in old Roblox." },
	discoloring = { label = "old part colours", help = "Colours parts the way the old outlines made them look." },
	color = { label = "outline colour", help = "The colour of the outlines.", choices = COLOR_CHOICES },
	transparency = { label = "outline see-through", help = "0 = solid outlines, 1 = invisible. Tap \"own\" for Relegacy's own.",
		number = { min = 0, max = 1, step = 0.1 } },
	year = { label = "studs style", help = "The stud texture put on parts.",
		choices = {
			{ "2013", "2013 (with the R logo)" },
			{ "2017", "2017 (square)" },
			{ NO_VALUE, "no studs" },
		} },
	materials = { label = "studs on every material", help = "Studs on all parts, not only plastic, like before 2019." },
}
local function pretty(key)
	local s = string.gsub(key, "(%l)(%u)", "%1 %2")
	s = string.gsub(s, "_", " ")
	return string.lower(s)
end
local function prettySection(section)
	local parts = string.split and string.split(section, ".") or {}
	if not string.split then for p in string.gmatch(section, "[^%.]+") do table.insert(parts, p) end end
	if #parts > 1 then table.remove(parts, 1) return table.concat(parts, " - ") end
	return section
end

local function heading(text)
	local f = realInstance.new("Frame")
	f.BackgroundTransparency = 1
	f.Size = UDim2.new(1, -6, 0, 26)
	f.LayoutOrder = nextOrder()
	f.Parent = scroll
	local l = label(f, string.upper(text), 12, GOLD)
	l.Position = UDim2.new(0, 4, 0, 8)
	l.Size = UDim2.new(1, -8, 0, 14)
	l.TextTruncate = Enum.TextTruncate.AtEnd
	local ln = realInstance.new("Frame")
	ln.BorderSizePixel = 0
	ln.BackgroundColor3 = GOLD
	ln.BackgroundTransparency = 0.5
	ln.Position = UDim2.new(0, 4, 0, 24)
	ln.Size = UDim2.new(1, -8, 0, 1)
	ln.Parent = f
end

-- (the names are Relegacy's own, as in its video; what they mean is written under them)
local function nameOf(opt)
	return opt.key
end
local function valueText(opt, v)
	v = v or opt.value
	local k = KNOWN[string.lower(opt.key)]
	local choices = opt.choices or (k and k.choices)
	if choices then
		for _, c in ipairs(choices) do if c[1] == v then return c[2] end end
	end
	if v == NO_VALUE then return "Relegacy's own" end
	if v == "true" then return "on" end
	if v == "false" then return "off" end
	return string.match(v, "^Enum%.%w+%.(%w+)$") or string.match(v, '^"(.*)"$') or string.match(v, "^'(.*)'$") or v
end

-- a value written in the same form as the setting's own (a setting written "Voxel" gets "Voxel", not an Enum)
local function bareName(raw)
	return string.match(raw, "^Enum%.%w+%.(%w+)$") or string.match(raw, '^"(.*)"$') or string.match(raw, "^'(.*)'$") or raw
end
local function formLike(default, raw)
	if raw == NO_VALUE or raw == "true" or raw == "false" then return raw end
	local name = bareName(raw)
	local enumType = string.match(default, "^Enum%.(%w+)%.")
	if enumType then return "Enum." .. enumType .. "." .. name end
	if string.match(default, "^[\"']") then return string.format("%q", name) end
	if default == NO_VALUE then return raw end
	return name
end
-- the values Relegacy's own code checks this setting against (Key == "X", "X" == ...Key, Key == Enum.T.X, Key == 2017)
local function discovered(opt)
	local found, seen = {}, {}
	local src = opt.src
	if not src then return found end
	local key = string.gsub(opt.key, "%W", "%%%0")
	local function add(v)
		v = trim(v)
		if v ~= "" and not seen[v] and v ~= opt.default and isLiteral(v) then
			seen[v] = true
			table.insert(found, v)
		end
	end
	for _, op in ipairs({ "==", "~=" }) do
		for v in string.gmatch(src, key .. "%s*" .. op .. "%s*([\"'][^\"'\n]+[\"'])") do add(v) end
		for v in string.gmatch(src, key .. "%s*" .. op .. "%s*(Enum%.%w+%.%w+)") do add(v) end
		for v in string.gmatch(src, key .. "%s*" .. op .. "%s*(%-?%d+%.?%d*)") do add(v) end
		for v in string.gmatch(src, "([\"'][^\"'\n]+[\"'])%s*" .. op .. "%s*[%w_%.]*" .. key .. "%f[^%w_]") do add(v) end
	end
	-- (and words in quotes in its comment)
	for v in string.gmatch(opt.help or "", "([\"'][^\"']+[\"'])") do add(v) end
	return found
end
local TECH_NAMES = { "Voxel", "ShadowMap", "Compatibility", "Legacy", "Future" }
local function choicesFor(opt)
	local k = KNOWN[string.lower(opt.key)]
	local list, seen = {}, {}
	local function add(raw, text)
		raw = formLike(opt.default, raw)
		if seen[raw] then return end
		seen[raw] = true
		table.insert(list, { raw, text or valueText({ key = opt.key, choices = {} }, raw) })
	end
	if k and k.choices then
		for _, c in ipairs(k.choices) do add(c[1], c[2]) end
	elseif opt.kind == "enum" then
		for _, c in ipairs(enumItems(opt.default)) do add(c[1], c[2]) end
	elseif string.find(string.lower(opt.key), "colou?r") or string.match(opt.default, "^Color3") then
		for _, c in ipairs(COLOR_CHOICES) do add(c[1], c[2]) end
	elseif string.find(string.lower(opt.key), "tech") then
		for _, name in ipairs(TECH_NAMES) do add(string.format("%q", name), name) end
	end
	-- (its own value is always one of them)
	if not seen[opt.default] then
		local own = valueText({ key = opt.key, choices = {} }, opt.default)
		table.insert(list, 1, { opt.default, own == "Relegacy's own" and own or (own .. " (Relegacy's own)") })
		seen[opt.default] = true
	end
	for _, v in ipairs(discovered(opt)) do add(v) end
	-- (a setting that is nil can also be switched on or off)
	if opt.default == NO_VALUE and #list < 3 then
		add("true", "on")
		add("false", "off")
	end
	return list
end

local function optionChanged(opt)
	if opt.light then
		savedChoices.lighting[opt.light] = opt.value == "true"
		saveChoices()
		if enabled then applyVideoLighting() end
		status.Text = opt.key .. ": " .. (opt.value == "true" and "on" or "off")
		return
	end
	saveChoices()
	if enabled then
		status.Text = nameOf(opt) .. ": " .. valueText(opt) .. " (applying...)"
		restartSoon()
	else
		status.Text = nameOf(opt) .. ": " .. valueText(opt) .. " (saved; used when you turn it on)"
	end
end

local function enumItems(raw)
	local typeName = string.match(raw, "^Enum%.(%w+)%.")
	local items = {}
	pcall(function()
		for _, item in ipairs(Enum[typeName]:GetEnumItems()) do
			table.insert(items, { "Enum." .. typeName .. "." .. item.Name, item.Name })
		end
	end)
	return items
end

-- THE CHOICE LIST: a list over the window, tap one to pick it (tap outside to close)
local popup = nil
local function closePopup()
	if popup then popup:Destroy() popup = nil end
end
local function openChoices(title, choices, current, onPick, allowTyping)
	closePopup()
	local shade = realInstance.new("TextButton")
	shade.Text = ""
	shade.AutoButtonColor = false
	shade.BackgroundColor3 = Color3.new(0, 0, 0)
	shade.BackgroundTransparency = 0.4
	shade.Size = UDim2.new(1, 0, 1, 0)
	shade.ZIndex = 20
	shade.Parent = panel
	corner(shade, 6)
	shade.Activated:Connect(closePopup)
	popup = shade
	local box = realInstance.new("ScrollingFrame")
	box.ZIndex = 21
	box.BackgroundColor3 = Color3.fromRGB(30, 30, 30)
	box.BorderSizePixel = 0
	box.Position = UDim2.new(0, 16, 0, 40)
	box.Size = UDim2.new(1, -32, 1, -56)
	box.ScrollBarThickness = touch and 6 or 4
	box.AutomaticCanvasSize = Enum.AutomaticSize.Y
	box.CanvasSize = UDim2.new(0, 0, 0, 0)
	box.Parent = shade
	corner(box, 6)
	stroke(box)
	local layout = realInstance.new("UIListLayout")
	layout.Padding = UDim.new(0, 4)
	layout.SortOrder = Enum.SortOrder.LayoutOrder
	layout.Parent = box
	local pad = realInstance.new("UIPadding")
	pad.PaddingTop, pad.PaddingBottom = UDim.new(0, 6), UDim.new(0, 6)
	pad.PaddingLeft, pad.PaddingRight = UDim.new(0, 6), UDim.new(0, 6)
	pad.Parent = box
	local t = label(box, title, 13, GOLD)
	t.ZIndex = 22
	t.Size = UDim2.new(1, 0, 0, 20)
	t.TextTruncate = Enum.TextTruncate.AtEnd
	for i, c in ipairs(choices) do
		local b, st = button(box, (c[1] == current and "✓ " or "") .. c[2], 10, BTN_H)
		b.ZIndex = 22
		b.LayoutOrder = i
		b.Size = UDim2.new(1, 0, 0, BTN_H)
		b.TextSize = 13
		b.TextXAlignment = Enum.TextXAlignment.Left
		b.TextTruncate = Enum.TextTruncate.AtEnd
		local p = realInstance.new("UIPadding")
		p.PaddingLeft = UDim.new(0, 8)
		p.Parent = b
		if c[1] == current then b.BackgroundColor3 = ON_BG st.Color = ON_STROKE end
		b.Activated:Connect(function()
			closePopup()
			onPick(c[1])
		end)
	end
	if allowTyping then
		local tb = realInstance.new("TextBox")
		tb.ZIndex = 22
		tb.LayoutOrder = #choices + 1
		tb.Size = UDim2.new(1, 0, 0, BTN_H)
		tb.BackgroundColor3 = BUTTON
		tb.TextColor3 = Color3.new(1, 1, 1)
		tb.PlaceholderText = "or type your own (like Color3.fromRGB(0, 0, 0))"
		tb.PlaceholderColor3 = Color3.fromRGB(170, 170, 170)
		tb.Text = ""
		tb.Font = FONT_PLAIN
		tb.TextSize = 12
		tb.ClearTextOnFocus = false
		tb.Parent = box
		corner(tb, 6)
		stroke(tb)
		tb.FocusLost:Connect(function(enter)
			local text = trim(tb.Text)
			if text == "" then return end
			if loadstring("return " .. text) == nil then
				tb.Text = ""
				tb.PlaceholderText = "that isn't a value: try again"
				return
			end
			closePopup()
			onPick(text)
		end)
	end
end

local function optionRow(opt)
	local k = KNOWN[string.lower(opt.key)]
	local row = realInstance.new("Frame")
	row.BackgroundColor3 = Color3.fromRGB(255, 255, 255)
	row.BackgroundTransparency = 0.95
	row.Size = UDim2.new(1, -6, 0, ROW)
	row.AutomaticSize = Enum.AutomaticSize.Y
	row.LayoutOrder = nextOrder()
	row.Parent = scroll
	corner(row, 6)
	local CW = math.floor(math.min(150, W * 0.46)) -- the control's width
	local name = label(row, nameOf(opt), 14, Color3.new(1, 1, 1))
	name.Position = UDim2.new(0, 8, 0, 0)
	name.Size = UDim2.new(1, -CW - 44, 0, ROW - 2)
	name.TextTruncate = Enum.TextTruncate.AtEnd
	-- (changed from Relegacy's own: the name is gold and a reset button shows)
	local reset = button(row, "↺", 24, BOX)
	reset.Position = UDim2.new(1, -CW - 36, 0, (ROW - BOX) / 2)
	reset.TextSize = 14

	local control, refreshControl
	local function set(v)
		if v == opt.value then return end
		opt.value = v
		refreshControl()
		optionChanged(opt)
	end
	local numberSpec = k and k.number
	if not numberSpec and not (k and k.choices) and string.match(opt.default, "^%-?[%d%.]+$") and #discovered(opt) == 0 then
		local isInt = not string.find(opt.default, ".", 1, true)
		numberSpec = { step = isInt and 1 or 0.1 }
	end
	local choices = nil
	if opt.kind ~= "bool" and not numberSpec then
		choices = choicesFor(opt)
		opt.choices = choices
	end
	local isColor = string.find(string.lower(opt.key), "colou?r") ~= nil or string.match(opt.default, "^Color3") ~= nil
	local belowY = ROW - 4 -- (where the next thing under the name goes)

	if opt.kind == "bool" then
		-- an on / off switch
		local st
		control, st = button(row, "", 64, BOX)
		control.Position = UDim2.new(1, -70, 0, (ROW - BOX) / 2)
		function refreshControl()
			local on = opt.value == "true"
			control.Text = on and "on" or "off"
			control.BackgroundColor3 = on and ON_BG or BUTTON
			st.Color = on and ON_STROKE or STROKE
		end
		control.Activated:Connect(function() set(opt.value == "true" and "false" or "true") end)
	elseif choices and #choices > 0 and #choices <= 8 then
		-- tick boxes, one per choice, right under the setting
		local ticks = {}
		for i, c in ipairs(choices) do
			local y = ROW - 2 + (i - 1) * (BOX + 4)
			local tick, st = button(row, "", BOX, BOX)
			tick.Position = UDim2.new(0, 14, 0, y)
			local text = label(row, c[2], 13, Color3.fromRGB(230, 230, 230), FONT_PLAIN)
			text.Position = UDim2.new(0, 14 + BOX + 8, 0, y)
			text.Size = UDim2.new(1, -(14 + BOX + 16), 0, BOX)
			text.TextTruncate = Enum.TextTruncate.AtEnd
			-- (the words can be tapped too)
			local hit = realInstance.new("TextButton")
			hit.BackgroundTransparency = 1
			hit.Text = ""
			hit.Position = text.Position
			hit.Size = text.Size
			hit.Parent = row
			ticks[i] = { tick, st, c[1] }
			tick.Activated:Connect(function() set(c[1]) end)
			hit.Activated:Connect(function() set(c[1]) end)
		end
		belowY = ROW - 2 + #choices * (BOX + 4)
		control = realInstance.new("Frame")
		function refreshControl()
			for _, t in ipairs(ticks) do
				local on = t[3] == opt.value
				t[1].Text = on and "✓" or ""
				t[1].BackgroundColor3 = on and ON_BG or BUTTON
				t[2].Color = on and ON_STROKE or STROKE
			end
		end
	elseif choices and #choices > 0 then
		-- a list to pick from
		control = button(row, "", CW, BOX)
		control.Position = UDim2.new(1, -CW - 6, 0, (ROW - BOX) / 2)
		control.TextSize = 12
		control.TextTruncate = Enum.TextTruncate.AtEnd
		function refreshControl() control.Text = valueText(opt) .. "  ▾" end
		control.Activated:Connect(function()
			openChoices(nameOf(opt), choices, opt.value, set, true)
		end)
	elseif numberSpec then
		-- - [number] +
		local minus = button(row, "-", BOX, BOX)
		local plus = button(row, "+", BOX, BOX)
		local box = realInstance.new("TextBox")
		local mid = CW - 2 * BOX - 8
		minus.Position = UDim2.new(1, -CW - 6, 0, (ROW - BOX) / 2)
		box.Position = UDim2.new(1, -CW - 6 + BOX + 4, 0, (ROW - BOX) / 2)
		plus.Position = UDim2.new(1, -BOX - 6, 0, (ROW - BOX) / 2)
		box.Size = UDim2.new(0, mid, 0, BOX)
		box.BackgroundColor3 = BUTTON
		box.TextColor3 = Color3.new(1, 1, 1)
		box.Font = FONT_PLAIN
		box.TextSize = 12
		box.ClearTextOnFocus = false
		box.Parent = row
		corner(box, 6)
		stroke(box)
		control = box
		function refreshControl() box.Text = opt.value == NO_VALUE and "own" or opt.value end
		local function nudge(dir)
			local n = tonumber(opt.value) or tonumber(opt.default) or numberSpec.min or 0
			n = n + dir * numberSpec.step
			if numberSpec.min then n = math.max(numberSpec.min, n) end
			if numberSpec.max then n = math.min(numberSpec.max, n) end
			n = math.floor(n / numberSpec.step + 0.5) * numberSpec.step
			local text = (numberSpec.step >= 1) and tostring(math.floor(n + 0.5)) or string.format("%.2f", n):gsub("0+$", ""):gsub("%.$", "")
			set(text)
		end
		minus.Activated:Connect(function() nudge(-1) end)
		plus.Activated:Connect(function() nudge(1) end)
		box.FocusLost:Connect(function()
			local text = trim(box.Text)
			if text == "" or text == "own" then set(opt.default == NO_VALUE and NO_VALUE or opt.default) return end
			if tonumber(text) then set(text) else refreshControl() status.Text = "type a number" end
		end)
	else
		-- anything else: typed in
		control = realInstance.new("TextBox")
		control.Size = UDim2.new(0, CW, 0, BOX)
		control.Position = UDim2.new(1, -CW - 6, 0, (ROW - BOX) / 2)
		control.BackgroundColor3 = BUTTON
		control.TextColor3 = Color3.new(1, 1, 1)
		control.Font = FONT_PLAIN
		control.TextSize = 12
		control.ClearTextOnFocus = false
		control.TextTruncate = Enum.TextTruncate.AtEnd
		control.Parent = row
		corner(control, 6)
		stroke(control)
		function refreshControl() control.Text = opt.value end
		control.FocusLost:Connect(function()
			local text = trim(control.Text)
			if text == "" then text = NO_VALUE end
			if loadstring("return " .. text) == nil then
				status.Text = "that isn't a value: " .. text
				refreshControl()
				return
			end
			set(text)
		end)
	end
	local function refresh()
		refreshControl()
		local changed = opt.value ~= opt.default
		name.TextColor3 = changed and GOLD or Color3.new(1, 1, 1)
		reset.Visible = changed
	end
	local inner = refreshControl
	refreshControl = function()
		inner()
		local changed = opt.value ~= opt.default
		name.TextColor3 = changed and GOLD or Color3.new(1, 1, 1)
		reset.Visible = changed
	end
	reset.Activated:Connect(function() set(opt.default) end)
	refresh()
	controls[opt] = refresh

	local helpText = (k and k.help) or ""
	if k and k.label then helpText = k.label .. ": " .. helpText end
	-- (the explanation goes above the tick boxes when there are some: moved down after them otherwise)
	if opt.help and opt.help ~= "" and opt.help ~= helpText then
		helpText = helpText ~= "" and (helpText .. " (Relegacy: " .. opt.help .. ")") or opt.help
	end
	if helpText ~= "" then
		local help = label(row, helpText, 11, Color3.fromRGB(185, 185, 185), FONT_PLAIN)
		help.Position = UDim2.new(0, 8, 0, belowY)
		help.Size = UDim2.new(1, -16, 0, 0)
		help.AutomaticSize = Enum.AutomaticSize.Y
		help.TextWrapped = true
		help.TextYAlignment = Enum.TextYAlignment.Top
		local p = realInstance.new("UIPadding")
		p.PaddingBottom = UDim.new(0, 6)
		p.Parent = help
	end
end

local function buildList()
	closePopup()
	for _, c in ipairs(scroll:GetChildren()) do
		if not c:IsA("UIListLayout") then c:Destroy() end
	end
	controls = {}
	local hint = label(scroll, "Tick what you want. Changes apply by themselves; gold = changed from Relegacy's own (↺ puts it back).",
		11, Color3.fromRGB(200, 200, 200), FONT_PLAIN)
	hint.LayoutOrder = nextOrder()
	hint.Size = UDim2.new(1, -10, 0, 0)
	hint.AutomaticSize = Enum.AutomaticSize.Y
	hint.TextWrapped = true
	-- (the settings of the video Relegacy's copy doesn't have: said, so it's clear why they aren't here)
	local VIDEO_KEYS = { "Highlights", "Discoloring", "Color", "Transparency", "Year", "Materials" }
	local missing = {}
	for _, key in ipairs(VIDEO_KEYS) do
		local have = false
		for _, opt in ipairs(OPTIONS) do if opt.key == key then have = true end end
		if not have then table.insert(missing, key) end
	end
	if #missing > 0 and #OPTIONS > 0 then
		local m = label(scroll, "Not in this copy of Relegacy (so not shown): " .. table.concat(missing, ", ")
			.. ". Tap info, then \"save Relegacy's code\", and send the file so they can be added.", 11, GOLD, FONT_PLAIN)
		m.LayoutOrder = nextOrder()
		m.Size = UDim2.new(1, -10, 0, 0)
		m.AutomaticSize = Enum.AutomaticSize.Y
		m.TextWrapped = true
	end
	local lastSection = nil
	for _, opt in ipairs(OPTIONS) do
		if opt.section ~= lastSection then
			heading(prettySection(opt.section))
			lastSection = opt.section
		end
		optionRow(opt)
	end
	-- the video's lighting: switches, changed at once
	heading("Lighting (as in the video)")
	for _, item in ipairs(VIDEO_LIGHT) do
		local lopt = { key = item.label, value = lightOn(item.key) and "true" or "false", kind = "bool", help = item.help, light = item.key }
		lopt.default = "true"
		optionRow(lopt)
	end
	if #OPTIONS == 0 then
		local l = label(scroll, "no settings found in Relegacy (it runs with its own)", 12,
			Color3.fromRGB(200, 200, 200), FONT_PLAIN)
		l.LayoutOrder = nextOrder()
		l.Size = UDim2.new(1, -10, 0, 30)
		l.TextWrapped = true
	end
end

function onRunState()
	local run = Env.__RelegacyRun
	if enabled and run and run.lastError then
		status.Text = "Relegacy's script stopped with an error: " .. run.lastError
	elseif enabled and run and run.asIs then
		status.Text = "on, with Relegacy's own settings (this executor can't read its code, so yours can't be put in)"
	elseif enabled and run and run.alive and run.started then
		local n = 0
		for _, opt in ipairs(OPTIONS) do if opt.value ~= opt.default then n = n + 1 end end
		status.Text = "Relegacy is on (" .. tostring(run.scriptNames or "?") .. ")" .. (n > 0 and (", " .. n .. " of your settings put in") or "")
	elseif enabled then
		status.Text = "starting..."
	else
		status.Text = "Relegacy is off: tap \"turn on\""
	end
end

onBtn.Activated:Connect(function()
	if not pristineModel then return end
	enabled = not enabled
	savedChoices.enabled = enabled
	saveChoices()
	setOnLook()
	restartToken = restartToken + 1
	if enabled then
		status.Text = "starting..."
		realTask.spawn(startCurrent)
	else
		status.Text = "turning off: putting everything back..."
		realTask.spawn(function()
			stopCurrent("turned off")
			cleanupVideoLighting()
			onRunState()
		end)
	end
end)
defaultsBtn.Activated:Connect(function()
	local changed = false
	for _, opt in ipairs(OPTIONS) do
		if opt.value ~= opt.default then
			opt.value = opt.default
			changed = true
			if controls[opt] then controls[opt]() end
		end
	end
	savedChoices.values = {}
	saveChoices()
	if changed and enabled then restartSoon() end
	status.Text = changed and "every setting back to Relegacy's own" or "nothing was changed"
end)
saveCodeBtn.Activated:Connect(function()
	if not pristineModel then return end
	local parts = {}
	for _, d in ipairs(pristineModel:GetDescendants()) do
		if d:IsA("LuaSourceContainer") then
			local src = sourceOfPristine(d)
			table.insert(parts, "-- ===== " .. d.ClassName .. " " .. d:GetFullName() .. " =====\n" .. (src or "-- (couldn't be read)"))
		end
	end
	local text = table.concat(parts, "\n\n")
	local saved, copied = false, false
	if writefile then saved = pcall(writefile, "Relegacy code.txt", text) end
	if setclipboard then copied = pcall(setclipboard, text) end
	status.Text = (saved and "saved to Relegacy code.txt in your executor's workspace folder" or "couldn't save a file")
		.. (copied and " and copied" or "")
end)
notesBtn.Activated:Connect(function()
	notesFrame.Visible = not notesFrame.Visible
	scroll.Visible = not notesFrame.Visible
	notesBtn.BackgroundColor3 = notesFrame.Visible and ON_BG or BUTTON
end)
setOnLook()

Env.__RelegacyCleanup = function()
	pcall(Env.__RelegacyStop)
	pcall(function() gui:Destroy() end)
	Env.__RelegacyGui = nil
	Env.__RelegacyCleanup = nil
end

----------------------------------------------------------------------------------------------------
-- LOADING: the model, its options, your choices; then on if it was on last time
----------------------------------------------------------------------------------------------------
realTask.spawn(function()
	local pristine, err = loadPristine()
	if not pristine then
		status.Text = "couldn't load the model (GetObjects): " .. tostring(err)
		warn("[Relegacy] couldn't load the model from the Creator Store: " .. tostring(err))
		return
	end
	local scripts, unread = readOptions(pristine)
	for _, opt in ipairs(OPTIONS) do
		local mine = savedChoices.values[opt.id]
		if type(mine) == "string" and mine ~= "" then opt.value = mine end
	end
	pristineModel = pristine
	buildList()
	local notes = table.concat(NOTES, "\n\n")
	notesText.Text = notes ~= "" and notes or "the model has no notes"
	print(string.format("[Relegacy] model loaded: %d options read from %d of its scripts%s", #OPTIONS, scripts,
		unread > 0 and (" (" .. unread .. " scripts couldn't be read: no Source or decompile in this executor)") or ""))
	if unread > 0 and scripts == 0 then
		status.Text = "its scripts couldn't be read (no decompile): it runs with its own settings"
	else
		status.Text = #OPTIONS .. " settings found: tap \"turn on\" to start it"
	end
	if savedChoices.enabled then
		enabled = true
		setOnLook()
		status.Text = "starting (it was on last time)..."
		startCurrent()
	end
end)
