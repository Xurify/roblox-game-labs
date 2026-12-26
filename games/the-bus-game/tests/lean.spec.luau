-- Leaning in to the control panel, played with the real client modules (Panel, Panel/Lean, Moments/Rig, Sim/Glide) and a made-up
-- screen, character and mouse. What it cannot see: how Roblox's own camera and controls behave. That is for Studio
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local Dash = require("../src/shared/Sim/Dash")
local v3, cf = R.Vector3.new, R.CFrame.new

local CHUNKS = {}
local function source(path)
	CHUNKS[path] = CHUNKS[path] or luau.compile(fs.readFile("src/" .. path .. ".luau"))
	return CHUNKS[path]
end
local function signal()
	local list = {}
	return {
		Connect = function(_, f)
			table.insert(list, f)
		end,
		fire = function(_, ...)
			for _, f in list do
				f(...)
			end
		end,
	}
end

-- one player in front of the panel, on a screen of so many pixels
local function world(o)
	local w = { asked = {}, sounds = {}, pressed = {}, mouse = R.Vector2.new(0, 0), bound = nil }
	local real = { CFrame = cf(-5.2, 5.7, -17.1), ViewportSize = { X = o.wide, Y = o.high }, FieldOfView = 70 }
	real.CameraType = "Custom"
	w.cam = real
	w.hum = { MoveDirection = v3(0, 0, 0) }
	local input = {
		PreferredInput = o.input or "KeyboardAndMouse",
		MouseIconEnabled = false,
		GetMouseLocation = function()
			return w.mouse
		end,
	}
	w.input = input
	local E = setmetatable({}, {
		__index = function(_, kind)
			return setmetatable({}, {
				__index = function(_, name)
					return if kind == "ContextActionPriority"
						then { Value = 3000 }
						elseif kind == "KeyCode" then "Key" .. name
						else name
				end,
			})
		end,
	})
	local services = {
		ContextActionService = {
			BindActionAtPriority = function(_, _, f)
				w.bound = f
			end,
			UnbindAction = function()
				w.bound = nil
			end,
		},
		GuiService = {
			GetGuiInset = function()
				return { X = 0, Y = o.inset or 0 }
			end,
		},
		UserInputService = input,
		Players = {
			LocalPlayer = {
				Character = {
					FindFirstChildOfClass = function()
						return w.hum
					end,
				},
				WaitForChild = function()
					return {}
				end,
			},
		},
	}
	local made = {}
	local inst = {
		new = function(class)
			local x = { ClassName = class, InputBegan = signal() }
			table.insert(made, x)
			return x
		end,
	}
	local modules = {}
	local Hands = {
		FOV = 70,
		driving = o.driving == true,
		curled = false,
		leaning = false,
		outside = 0,
		shake = 0,
		pad = 0,
		onLeanBack = function() end,
		isFree = function()
			return w.free ~= false
		end,
		isAway = function()
			return w.away == true
		end,
		key = function()
			return if o.input == "Touch" then "" elseif o.input == "Gamepad" then "X" else "E", "Q"
		end,
		root = function()
			return { Position = v3(-5.2, 3, -17.1) }
		end,
	}
	w.hands = Hands
	local env
	local function load(path)
		if modules[path] == nil then
			modules[path] = luau.load(source(path), { debugName = path, environment = env })()
		end
		return modules[path]
	end
	-- a script knows its neighbours only by name: enough for the modules here
	local names = {
		Cursor = function()
			return load("client/Cursor")
		end,
		Hands = function()
			return Hands
		end,
		BusPlan = function()
			return load("shared/BusPlan")
		end,
		Config = function()
			return load("shared/Config")
		end,
		Dash = function()
			return Dash
		end,
		Glide = function()
			return load("shared/Sim/Glide")
		end,
		Rig = function()
			return load("client/Moments/Rig")
		end,
		Lean = function()
			return load("client/Panel/Lean")
		end,
	}
	local tree
	tree = setmetatable({}, {
		__index = function(_, k)
			return if names[k] then { module = k } else tree
		end,
	})
	services.ReplicatedStorage = tree
	env = {
		script = tree,
		require = function(x)
			return names[x.module]()
		end,
		game = {
			GetService = function(_, n)
				return services[n]
			end,
		},
		workspace = { CurrentCamera = real },
		Instance = inst,
		Enum = E,
		CFrame = R.CFrame,
		Vector3 = R.Vector3,
		Vector2 = R.Vector2,
		UDim2 = R.UDim2,
		Ray = R.Ray,
		task = {
			spawn = function(f, ...)
				f(...)
			end,
			delay = function() end,
		},
	}
	w.rig, w.panel, w.lean = load("client/Moments/Rig"), load("client/Panel/init"), load("client/Panel/Lean")
	load("client/Cursor").need("start", false) -- whoever stands at the panel has walked: Hands does this in the game
	w.state = {
		phase = "road",
		crew = {},
		loose = {},
		panel = {
			rows = { false, true, false, false, false },
			motor = false,
			rest = false,
			out = false,
			power = 3,
			used = 1,
			heat = true,
			windows = true,
			red = true,
			lock = true,
			more = {
				head = false,
				wipers = false,
				bolt = false,
				radio = false,
				tired = false,
				has = { head = true, wipers = true, bolt = true, radio = true },
			},
		},
	}
	w.panel.start({
		call = function(_, name, ...)
			if name == "press" then
				table.insert(w.pressed, (...))
			end
		end,
		kit = {
			sound = function(name)
				table.insert(w.sounds, name)
			end,
			ask = function(topic, a)
				table.insert(w.asked, topic .. " " .. a)
			end,
			things = function()
				return {}
			end,
		},
		inside = function()
			return {}
		end,
		state = function()
			return w.state
		end,
		figures = {},
		position = function()
			return v3(0, 0, 0)
		end,
		toSeat = function() end,
		friend = function() end,
		me = 1,
		item = function()
			return w.item
		end,
		act = nil,
	})
	-- one frame in the order of the game: my real head, Roblox's camera, the bus, the picture
	function w.frame(dt)
		w.rig.before(dt)
		-- Roblox's camera keeps the direction and puts itself where the head of the character is
		real.CFrame = real.CFrame - real.CFrame.Position + w.home.Position
		w.panel.step(dt)
		w.rig.after(dt)
	end
	function w.pass(seconds)
		for _ = 1, math.ceil(seconds * 60 - 1e-6) do
			w.frame(1 / 60)
		end
	end
	-- where the middle of a switch is on the screen just now, by the picture that is shown
	function w.pixel(id, dx, out, dy)
		local s = Dash.BY[id]
		local at = load("shared/BusPlan").PANEL * v3(s.x + (dx or 0), s.y + (dy or 0), out or 0.12)
		local p = w.rig.shown:PointToObjectSpace(at)
		local k = o.high / (2 * math.tan(math.rad(w.rig.fov) / 2)) / -p.Z
		return o.wide / 2 + p.X * k, o.high / 2 - p.Y * k
	end
	function w.tap(x, y)
		for _, g in made do
			if g.ClassName == "TextButton" then
				g.InputBegan:fire({
					UserInputType = if o.input == "Touch" then "Touch" else "MouseButton1",
					Position = { X = x, Y = y - (o.inset or 0) },
				})
			end
		end
	end
	function w.glass()
		for _, g in made do
			if g.ClassName == "ScreenGui" then
				return g.Enabled
			end
		end
		return false
	end
	w.home = real.CFrame
	w.rig.head = real.CFrame
	w.pass(0.2)
	return w
end
local function same(a, b)
	return (a.Position - b.Position).Magnitude < 0.02 and a.LookVector:Dot(b.LookVector) > 0.9999
end

return function(t)
	for _, o in
		{
			{ wide = 1920, high = 1080, driving = true, inset = 58 },
			{ wide = 640, high = 360, driving = true, input = "Touch", inset = 36 },
			{ wide = 640, high = 360, input = "Touch" },
			{ wide = 1024, high = 768 },
		}
	do
		local name =
			`{o.wide} x {o.high}{if o.driving then ", driving" else ""}{if o.input then ", " .. o.input else ""}`
		t.test("leaned in within a quarter of a second, every switch is pressed where it is seen: " .. name, function()
			local w = world(o)
			t.ok(same(w.rig.shown, w.home), "at rest I see what my head sees")
			w.lean.enter()
			w.pass(0.25)
			local side = if o.driving and o.input == "Touch" then 42 else 0
			local v = Dash.view(o.wide, o.high, side)
			local x0, y0, x1, y1 = Dash.rect(v, Dash.BY.A)
			local x, y = w.pixel("A")
			-- a finger that goes where the switch will be hits it already
			t.near(x, (x0 + x1) / 2, (x1 - x0) / 2, "after 0.25 s, x")
			t.near(y, (y0 + y1) / 2, (y1 - y0) / 2, "after 0.25 s, y")
			w.pass(0.7)
			x, y = w.pixel("A", 0, 0) -- on the board itself, the caps stand out a little
			t.near(x, (x0 + x1) / 2, 5, "the picture is where tests/dash.spec measures it")
			t.near(y, (y0 + y1) / 2, 5, "the picture is where tests/dash.spec measures it")
			t.ok(w.hands.leaning and w.glass(), "the mouse is free")
			t.eq(table.concat(w.asked, ","), "use lean:1", "friends are told")
			for _, s in Dash.SWITCHES do
				-- in two corners of it
				for _, d in { 0.15, -0.15 } do
					table.clear(w.asked)
					w.tap(w.pixel(s.id, d, nil, d))
					local want = if s.job == nil or s.job == "lock" and not o.driving then "" else "use " .. s.job
					t.eq(table.concat(w.asked, ","), want, s.id)
					t.ok(w.lean.on, "a press does not end it")
				end
			end
			table.clear(w.asked)
			w.tap(o.wide * 0.02, o.high * 0.05)
			t.ok(not w.lean.on, "a tap beside the board ends it")
			t.eq(table.concat(w.asked, ","), "use lean:0")
			w.pass(0.9)
			t.ok(same(w.rig.shown, w.home), "the view is back")
			t.ok(not w.glass() and not w.hands.leaning)
			t.eq(w.input.MouseIconEnabled, false)
		end)
	end
	t.test("it ends for everything that must end it, and the view always comes back", function()
		local ways = {
			["use button"] = function(w)
				w.hands.onLeanBack()
			end,
			["walks away"] = function(w)
				w.hum.MoveDirection = v3(0, 0, 1)
			end,
			["looks away"] = function(w)
				w.cam.CFrame = w.cam.CFrame * R.CFrame.Angles(0, 0.6, 0)
			end,
			["falls"] = function(w)
				w.hands.curled = true
			end,
			["a picture of the game opens"] = function(w)
				w.away = true
			end,
			["the bus stops"] = function(w)
				w.panel.before("phase", { phase = "stop" })
			end,
			["the bus dives"] = function(w)
				w.panel.before("mode", { pull = "done", to = "dive" })
			end,
			["frightened by a danger"] = function(w)
				w.panel.before("scare", { user = 1, why = "danger", by = -25 })
			end,
			["stumbles"] = function(w)
				w.panel.before("sat", { users = { 1 }, seconds = 1 })
			end,
		}
		for name, f in ways do
			local w = world({ wide = 1600, high = 900 })
			w.lean.enter()
			w.pass(0.6)
			t.ok(w.lean.on, name .. ": it holds until then")
			f(w)
			w.pass(0.2)
			t.ok(not w.lean.on, name)
			w.pass(1)
			t.ok(w.rig.free(), name .. ": nobody has the picture")
			t.ok((w.rig.shown.Position - w.home.Position).Magnitude < 0.02, name .. ": the view is back")
		end
		-- what happens to friends does not concern me
		local w = world({ wide = 1600, high = 900 })
		w.lean.enter()
		w.pass(0.3)
		w.panel.before("scare", { user = 2, why = "danger", by = -25 })
		w.panel.before("curl", { user = 2, on = true })
		w.pass(0.2)
		t.ok(w.lean.on)
	end)
	t.test("whoever drives keeps steering while leaning in, and it ends with the seat", function()
		local w = world({ wide = 1600, high = 900, driving = true })
		w.lean.enter()
		w.hum.MoveDirection = v3(1, 0, 0) -- the keys that steer
		w.pass(1)
		t.ok(w.lean.on)
		w.hands.driving = false
		w.pass(0.1)
		t.ok(not w.lean.on)
	end)
	t.test("one owner of the picture at a time: another moment is never robbed of it", function()
		local w = world({ wide = 1600, high = 900 })
		local far = cf(30, 20, 30)
		local function scene()
			return w.rig.pose(far.Position, v3(0, 0, 0))
		end
		w.lean.enter()
		w.pass(0.5)
		w.rig.track(scene, 0.4)
		w.pass(0.1)
		t.ok(not w.lean.on, "it lets go")
		t.ok(w.rig.owns(scene), "and does not take the picture away from the other one")
		w.lean.enter()
		t.ok(not w.lean.on, "nobody leans in during it")
		w.pass(1.5)
		t.ok((w.rig.shown.Position - far.Position).Magnitude < 0.05)
		w.rig.track(nil, 0.4)
		w.pass(1.5)
		t.ok(same(w.rig.shown, w.home))
	end)
	t.test("the view glides to the board and never past it, with the calm setting too", function()
		for _, calm in { false, true } do
			local w = world({ wide = 1600, high = 900 })
			w.rig.calm = calm
			w.lean.enter()
			w.pass(1.2)
			local goal = w.rig.shown.Position
			w.lean.leave()
			w.pass(1.2)
			w.lean.enter()
			local way = goal - w.home.Position
			local last = 0
			for _ = 1, 60 do
				w.frame(1 / 60)
				local k = (w.rig.shown.Position - w.home.Position):Dot(way.Unit) / way.Magnitude
				t.ok(k <= 1.004, "past the board: " .. k)
				t.ok(k >= last - 0.004, "and back")
				last = k
			end
			t.ok(last > 0.99)
		end
	end)
	t.test("a stick and the arrow keys walk over the switches, and the button presses the chosen one", function()
		local w = world({ wide = 1600, high = 900, input = "Gamepad", driving = true })
		w.lean.enter()
		w.pass(0.4)
		t.eq(w.lean.chosen, "A")
		local function key(code)
			w.bound("", "Begin", { KeyCode = "Key" .. code, Position = v3(0, 0, 0) })
		end
		local function stick(x, y)
			w.bound("", "Change", { KeyCode = "KeyThumbstick2", Position = v3(x, y, 0) })
		end
		stick(1, 0)
		stick(0.9, 0.1)
		t.eq(w.lean.chosen, "B", "one step for one push")
		stick(0, 0)
		stick(0, -1)
		t.eq(w.lean.chosen, "windows")
		key("DPadLeft")
		t.eq(w.lean.chosen, "E")
		table.clear(w.asked)
		key("ButtonA")
		t.eq(table.concat(w.asked, ","), "use row:5")
		local badge = w.panel.badge()
		t.eq(badge.icon, "heat_on_5")
		w.lean.leave()
		t.eq(w.bound, nil, "afterwards the keys are free again")
	end)
	t.test("the mouse shows what the switch under it does, and the arrow keys may take over until it moves", function()
		local w = world({ wide = 1600, high = 900 })
		w.lean.enter()
		w.pass(0.6)
		local function over(id)
			w.mouse = R.Vector2.new(w.pixel(id))
			w.pass(0.05)
			t.eq(w.lean.chosen, id)
		end
		over("B")
		t.eq(w.panel.badge().icon, "heat_off_2")
		over("windows")
		local badge, first, second = w.panel.badge()
		t.eq(badge.icon, "shut_all")
		t.eq(badge.alt, "panel_back")
		t.eq(first, "", "a click needs no key")
		t.eq(second, "E")
		w.bound("", "Begin", { KeyCode = "KeyLeft", Position = v3(0, 0, 0) })
		w.pass(0.1)
		t.eq(w.lean.chosen, "E", "the mouse rests")
		over("C")
	end)
	t.test("a dark panel and a switch that is not there yet take no press", function()
		local w = world({ wide = 1600, high = 900 })
		w.lean.enter()
		w.pass(0.5)
		table.clear(w.asked)
		w.state.panel.red = false
		w.tap(w.pixel("red"))
		w.state.panel.out = true
		w.tap(w.pixel("A"))
		t.eq(#w.asked, 0)
		w.state.panel.out = false
		w.tap(w.pixel("A"))
		t.eq(#w.asked, 1)
	end)
	t.test("standing close, the switch I look at goes with the second key, without leaning in", function()
		local w = world({ wide = 1600, high = 900, driving = true })
		local PANEL = w.lean and R.CFrame.new(-2.8, 4.1, -21.62) * R.CFrame.Angles(-0.3, 0, 0)
		local got
		local function add(job, _, icon, o)
			if job == "panel" then
				got = { icon = icon, o = o }
			end
		end
		w.cam.CFrame = R.CFrame.lookAt(v3(-5.2, 5.7, -17.1), PANEL * v3(Dash.BY.B.x, Dash.BY.B.y, 0.12))
		w.panel.offers(add, {})
		t.eq(got.icon, "panel")
		t.ok(got.o.wheel, "also from the driver's seat")
		t.eq(got.o.alt.icon, "heat_off_2", "row B is on")
		table.clear(w.asked)
		got.o.alt.act()
		t.eq(table.concat(w.asked, ","), "use row:2")
		w.item = "kid"
		got = nil
		w.panel.offers(add, {})
		t.eq(got, nil, "not with a kid by the paw")
	end)
end
