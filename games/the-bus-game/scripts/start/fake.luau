--!nocheck
--[[ fake: enough of Roblox's interface to run our own Ui code under Lune and write down what stands on the screen.
  local fake = require("./fake")(viewWidth, viewHeight, { calm?, phone? })
  fake.req("client/Ui/Stages")     one of our modules, with its real code
  fake.run(seconds)                lets time pass: 60 frames a second
  fake.press(object)               as if somebody had clicked it
  fake.key(name)                   a key that ContextActionService listens to
  fake.dump(root) -> table         for look.mjs ]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local task_ = require("@lune/task")
local SRC = "src"

return function(W, H, o)
	o = o or {}
	local fake = { now = 0, bound = {}, frames = {}, selected = nil }
	local function signal()
		local s = { list = {} }
		function s:Connect(fn)
			table.insert(self.list, fn)
			return {
				Disconnect = function()
					local at = table.find(self.list, fn)
					if at then
						table.remove(self.list, at)
					end
				end,
			}
		end
		s.Once = s.Connect
		function s:Fire(...)
			for _, fn in table.clone(self.list) do
				fn(...)
			end
		end
		return s
	end
	local SIGNALS = {}
	for name in
		string.gmatch(
			"Activated MouseEnter MouseLeave SelectionGained SelectionLost MouseButton1Down MouseButton1Up InputBegan InputEnded InputChanged Destroying Changed ChildAdded Heartbeat PreRender RenderStepped OnClientEvent AncestryChanged",
			"%S+"
		)
	do
		SIGNALS[name] = true
	end
	local DEFAULT = {
		Position = R.UDim2.new(),
		Size = R.UDim2.new(),
		AnchorPoint = R.Vector2.new(),
		Rotation = 0,
		ZIndex = 1,
		Visible = true,
		BackgroundTransparency = 0,
		BackgroundColor3 = R.Color3.fromHex("A3A2A5"),
		ImageTransparency = 0,
		TextTransparency = 0,
		Transparency = 0,
		Scale = 1,
		Text = "",
		TextSize = 14,
		ImageColor3 = R.Color3.new(1, 1, 1),
		TextColor3 = R.Color3.new(),
		SizeConstraint = 0,
	}
	local GUI = "Frame TextLabel TextButton ImageLabel ImageButton CanvasGroup ScrollingFrame"
	local make
	local M = {}
	M.IsA = function(s, c)
		return c == s.ClassName
			or c == "Instance"
			or (c == "GuiObject" and string.find(GUI, s.ClassName, 1, true) ~= nil)
			or (c == "GuiButton" and string.find(s.ClassName, "Button") ~= nil)
	end
	M.GetChildren = function(s)
		return table.clone(rawget(s, "kids"))
	end
	M.GetDescendants = function(s)
		local out = {}
		local function walk(x)
			for _, k in rawget(x, "kids") do
				table.insert(out, k)
				walk(k)
			end
		end
		walk(s)
		return out
	end
	M.FindFirstChild = function(s, n, deep)
		for _, k in if deep then M.GetDescendants(s) else rawget(s, "kids") do
			if k.Name == n then
				return k
			end
		end
		return nil
	end
	M.WaitForChild = M.FindFirstChild
	M.FindFirstChildOfClass = function(s, c)
		for _, k in rawget(s, "kids") do
			if k.ClassName == c then
				return k
			end
		end
		return nil
	end
	M.FindFirstChildWhichIsA = M.FindFirstChildOfClass
	M.IsDescendantOf = function(s, x)
		local p = s.Parent
		while p do
			if p == x then
				return true
			end
			p = p.Parent
		end
		return false
	end
	M.Destroy = function(s)
		s.Destroying:Fire()
		s.Parent = nil
	end
	M.SetAttribute = function(s, k, v)
		rawget(s, "at")[k] = v
	end
	M.GetAttribute = function(s, k)
		return rawget(s, "at")[k]
	end
	M.GetPropertyChangedSignal = function()
		return signal()
	end
	M.GetAttributeChangedSignal = M.GetPropertyChangedSignal
	M.RemoveDefaultLoadingScreen = function() end
	function make(class, parent)
		local x = { ClassName = class, p = { Name = class }, kids = {}, at = {}, sig = {} }
		setmetatable(x, {
			__index = function(t, k)
				if M[k] then
					return M[k]
				elseif SIGNALS[k] then
					local s = rawget(t, "sig")
					s[k] = s[k] or signal()
					return s[k]
				elseif k == "AbsoluteSize" then
					return R.Vector2.new(W, H)
				elseif k == "AbsolutePosition" then
					return R.Vector2.new(0, 0)
				end
				local v = rawget(t, "p")[k]
				if v == nil then
					v = DEFAULT[k]
				end
				return v
			end,
			__newindex = function(t, k, v)
				local p = rawget(t, "p")
				if k == "Parent" then
					if p.Parent then
						local list = rawget(p.Parent, "kids")
						table.remove(list, table.find(list, t) or 0)
					end
					if v then
						table.insert(rawget(v, "kids"), t)
					end
				end
				p[k] = v
			end,
		})
		if parent then
			x.Parent = parent
		end
		return x
	end
	fake.make = make
	local playerGui = make("PlayerGui")
	fake.gui = playerGui
	local player = make("Player")
	player.UserId, player.Name = 1, "Player"
	player.PlayerGui = playerGui
	playerGui.Name, playerGui.Parent = "PlayerGui", player
	local camera = { ViewportSize = R.Vector2.new(W, H), CFrame = R.CFrame.new() }
	local any
	any = setmetatable({}, {
		__index = function()
			return any
		end,
		__call = function()
			return any
		end,
	})
	local node
	local meta = {}
	function meta.__index(t, k)
		if k == "Parent" then
			return node(string.match(t.path, "^(.*)/[^/]+$"))
		elseif k == "WaitForChild" or k == "FindFirstChild" then
			return function(_, n)
				local to = t.path .. "/" .. n
				return if fs.isFile(to .. ".luau") or fs.isDir(to) then node(to) else nil
			end
		elseif k == "GetChildren" then
			return function()
				local out = {}
				for _, f in if fs.isDir(t.path) then fs.readDir(t.path) else {} do
					local name = string.match(f, "^(.*)%.txt$")
					if name then
						local v = make("StringValue")
						v.Name, v.Value = name, fs.readFile(t.path .. "/" .. f)
						table.insert(out, v)
					end
				end
				return out
			end
		end
		return node(t.path .. "/" .. k)
	end
	function node(path)
		return setmetatable({ path = path }, meta)
	end
	local beat = make("RunService")
	beat.IsStudio = function()
		return true
	end
	local service = {
		Players = { LocalPlayer = player },
		ReplicatedStorage = {
			Shared = node(SRC .. "/shared"),
			WaitForChild = function(_, n)
				return if n == "Shared" then node(SRC .. "/shared") else nil
			end,
			FindFirstChild = function(_, n)
				return if n == "Shared" then node(SRC .. "/shared") else nil
			end,
		},
		ReplicatedFirst = make("ReplicatedFirst"),
		RunService = beat,
		GuiService = {
			ReducedMotionEnabled = o.calm == true,
			GetGuiInset = function()
				return R.Vector2.new(0, 58), R.Vector2.new()
			end,
		},
		UserInputService = setmetatable({
			PreferredInput = if o.phone then "Touch" else "KeyboardAndMouse",
		}, {
			__index = function(_, k)
				return if SIGNALS[k] then signal() else any
			end,
		}),
		TweenService = {
			Create = function(_, x, _, props)
				return {
					Play = function()
						for k, v in props do
							x[k] = v
						end
					end,
				}
			end,
		},
		ContextActionService = {
			BindActionAtPriority = function(_, name, fn, _, _, ...)
				fake.bound[name] = { fn = fn, keys = { ... } }
			end,
			UnbindAction = function(_, name)
				fake.bound[name] = nil
			end,
		},
		EncodingService = any,
		AssetService = any,
	}
	local game_ = {
		GetService = function(_, n)
			return service[n] or any
		end,
	}
	local enum = setmetatable({}, {
		__index = function(t, k)
			local kind = setmetatable({}, {
				__index = function(s, name)
					s[name] = name
					return name
				end,
			})
			t[k] = kind
			return kind
		end,
	})
	local cache = {}
	fake.replace = {}
	local function clock()
		return fake.now
	end
	local env
	local function req(n)
		local path = if type(n) == "string" then SRC .. "/" .. n else n.path
		if cache[path] ~= nil then
			return cache[path]
		end
		local short = string.gsub(path, "^src/", "")
		if fake.replace[short] then
			cache[path] = fake.replace[short](req)
			return cache[path]
		end
		local file = if fs.isFile(path .. ".luau") then path .. ".luau" else path .. "/init.luau"
		local e = table.clone(env)
		e.script, e.require = node(path), req
		local made = luau.load(fs.readFile(file), { debugName = path, environment = e, injectGlobals = true })()
		cache[path] = made
		return made
	end
	fake.req = req
	env = {
		game = game_,
		workspace = { CurrentCamera = camera, Terrain = any, GetServerTimeNow = clock },
		Instance = { new = make },
		Enum = enum,
		Vector2 = R.Vector2,
		Vector3 = R.Vector3,
		CFrame = R.CFrame,
		Color3 = R.Color3,
		UDim = R.UDim,
		UDim2 = R.UDim2,
		Rect = R.Rect,
		ColorSequence = R.ColorSequence,
		ColorSequenceKeypoint = R.ColorSequenceKeypoint,
		NumberSequence = R.NumberSequence,
		NumberSequenceKeypoint = R.NumberSequenceKeypoint,
		NumberRange = R.NumberRange,
		TweenInfo = { new = function() end },
		Font = {
			new = function(family)
				return family
			end,
			fromEnum = function(x)
				return x
			end,
		},
		Content = {
			fromUri = function(x)
				return x
			end,
		},
		Random = {
			new = function(seed)
				local s = seed or 1
				local r = {}
				function r:NextNumber(a, b)
					s = (s * 16807 + 11) % 2147483647
					local k = s / 2147483647
					return if a then a + (b - a) * k else k
				end
				function r:NextInteger(a, b)
					return math.floor(self:NextNumber(a, b + 0.999))
				end
				return r
			end,
		},
		os = setmetatable({ clock = clock }, { __index = os }),
		task = {
			spawn = task_.spawn,
			defer = task_.spawn,
			delay = function() end,
			wait = function()
				return 0
			end,
			synchronize = function() end,
			desynchronize = function() end,
		},
		warn = print,
	}
	fake.env = env

	function fake.run(seconds)
		for _ = 1, math.round(seconds * 60) do
			fake.now += 1 / 60
			for _, name in { "PreRender", "RenderStepped", "Heartbeat" } do
				beat[name]:Fire(1 / 60)
			end
		end
	end
	function fake.press(x)
		assert(x, "nothing to press")
		x.Activated:Fire()
	end
	function fake.find(name, root)
		return M.FindFirstChild(root or playerGui, name, true)
	end
	function fake.key(name)
		local best
		for _, b in fake.bound do
			if table.find(b.keys, name) then
				best = b
			end
		end
		assert(best, "nobody listens to " .. name)
		best.fn("", "Begin", { KeyCode = name, Position = R.Vector3.zero })
	end

	local function plainOf(v)
		local kind = typeof(v)
		if kind == "UDim2" then
			return { v.X.Scale, v.X.Offset, v.Y.Scale, v.Y.Offset }
		elseif kind == "UDim" then
			return { v.Scale, v.Offset }
		elseif kind == "Vector2" then
			return { v.X, v.Y }
		elseif kind == "Color3" then
			return "#" .. v:ToHex()
		elseif kind == "ColorSequence" then
			local out = {}
			for _, k in v.Keypoints do
				table.insert(out, { k.Time, "#" .. k.Value:ToHex() })
			end
			return out
		elseif kind == "NumberSequence" then
			local out = {}
			for _, k in v.Keypoints do
				table.insert(out, { k.Time, k.Value })
			end
			return out
		elseif kind == "Rect" then
			return { v.Min.X, v.Min.Y, v.Max.X, v.Max.Y }
		elseif kind == "number" or kind == "string" or kind == "boolean" then
			return v
		end
		return nil
	end
	local KEYS = {}
	for k in DEFAULT do
		KEYS[k] = true
	end
	function fake.dump(x)
		local out = { c = x.ClassName, kids = {} }
		for k in KEYS do
			out[k] = plainOf(x[k])
		end
		for k, v in rawget(x, "p") do
			if k ~= "Parent" then
				out[k] = plainOf(v)
			end
		end
		for _, k in rawget(x, "kids") do
			table.insert(out.kids, fake.dump(k))
		end
		return out
	end
	return fake
end
