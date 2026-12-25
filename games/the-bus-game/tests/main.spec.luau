--!nocheck
--[[ The start as a player goes through it: the real src/client/Main.client.luau with stand-ins for everything it builds.
Time passes only in w.wait. What the server would say is said by the spec. ]]
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")

local function signal()
	local s = { list = {} }
	function s:Connect(fn)
		table.insert(self.list, fn)
		return { Disconnect = function() end }
	end
	function s:Fire(...)
		for _, fn in table.clone(self.list) do
			fn(...)
		end
	end
	return s
end

-- o: { slow = seconds the bus takes, road = seconds until the road is there }
local function client(o)
	local w =
		{ now = 0, asked = {}, log = {}, errors = {}, evening = { on = true, words = true }, title = nil, dark = 0 }
	-- threads that wait: a small clock instead of the engine's
	local sleeping = {}
	local function resume(co, ...)
		local ok, why = coroutine.resume(co, ...)
		if not ok then
			table.insert(w.errors, tostring(why) .. "\n" .. debug.traceback(co))
		end
	end
	local task = {}
	function task.wait(n)
		table.insert(sleeping, { at = w.now + (n or 0), from = w.now, co = coroutine.running() })
		return coroutine.yield()
	end
	function task.spawn(f, ...)
		local co = if type(f) == "thread" then f else coroutine.create(f)
		resume(co, ...)
		return co
	end
	function task.defer(f, ...)
		local args = { ... }
		table.insert(sleeping, {
			at = w.now,
			from = w.now,
			co = coroutine.create(function()
				f(table.unpack(args))
			end),
		})
	end
	local bound = {}
	function w.wait(seconds)
		local till = w.now + seconds
		while w.now < till do
			w.now += 1 / 30
			local due = sleeping
			sleeping = {}
			for _, s in due do
				if s.at <= w.now then
					resume(s.co, w.now - s.from)
				else
					table.insert(sleeping, s)
				end
			end
			for _, fn in bound do
				fn(1 / 30)
			end
		end
	end
	local any
	any = setmetatable({}, {
		__index = function()
			return any
		end,
		__call = function()
			return any
		end,
	})
	local function note(what)
		table.insert(w.log, what)
	end

	-- ------------------------------------------------ the parts
	local E = { began = 0 }
	E.words = function(on)
		w.evening.words = on
	end
	E.closer = function()
		w.evening.closer = true
	end
	E.on = function()
		return w.evening.on
	end
	E.away = function()
		w.evening.on = false
	end
	w.E = E
	function w.pressEarly(what)
		E.pressed = what
		w.evening.words = false
		if E.onPress then
			E.onPress(what)
		end
	end
	w.whole = true -- the bus has all its parts
	local road = { scene = nil, step = function() end, loadMore = function() end }
	local Ride = {
		begun = false,
		playing = false,
		viewing = false,
		kit = {},
		heardState = function() end,
		step = function() end,
		drive = function() end,
		start = function()
			task.wait(o.slow or 2)
			note("ride")
		end,
	}
	Ride.hear = function(topic, data)
		note("heard " .. topic)
		if topic == "state" then
			Ride.begun = true
			w.state = data
		end
	end
	Ride.view = function(on)
		Ride.viewing = on
		note("view " .. tostring(on))
		return on
	end
	Ride.moment = function(name)
		note("moment " .. name)
		return 0
	end
	w.Ride = Ride
	local Signs = { yard = false }
	local early = {
		title = function(_, drive, _, others)
			w.title = { drive = drive, others = others }
		end,
		coat = function(_, _, _, done)
			w.coat = done
		end,
		newTrip = function(_, n)
			w.trip = n
		end,
		hide = function()
			w.title = nil
		end,
	}
	Signs.early = function()
		return early
	end
	Signs.PLAN = 2
	local Hands = {
		step = function() end,
		away = function() end,
		hold = function() end,
		free = function(on)
			w.free = on
		end,
		root = function()
			return { Position = w.at or R.Vector3.zero }
		end,
	}
	local yard = { shown = false }
	yard.build = function()
		task.wait(0.5)
	end
	yard.show = function(_, on)
		yard.shown = on
		note("yard " .. tostring(on))
	end
	yard.hear = function(_, data)
		w.yardHeard = data
	end
	yard.step = function() end
	w.yard = yard
	local Mesh = { spent = { pieces = 0, triangles = 0, same = 0, work = 0, baking = 0 }, forget = function() end }
	local modules = {
		["Shared.Config"] = { Title = "x", Build = "y", PART_B = {} },
		["Shared.BusPlan"] = { PLAN = 2 },
		["Shared.DepotPlan"] = { ORIGIN = R.CFrame.new(6000, 0, 0) },
		["First.Evening"] = E,
		["Client.Quality"] = any,
		["Client.Hands"] = Hands,
		["Client.Ride"] = Ride,
		["Client.Tester"] = any,
		["Client.Ui.Signs"] = Signs,
		["Client.Ui.Goods"] = {},
		["Client.Kit.Mesh"] = Mesh,
		["Client.Kit.Surface"] = {
			start = function()
				note("surface")
			end,
		},
		["Client.Kit.Pace"] = {
			waiting = function()
				return 0
			end,
		},
		["Client.Depot"] = {
			new = function()
				return yard
			end,
		},
		["Client.Road"] = {
			new = function()
				task.spawn(function()
					task.wait(o.road or 4)
					road.scene = {}
				end)
				return road
			end,
			at = 1,
		},
		["Client.Bus"] = {
			PLAN = 2,
			new = function()
				return {
					step = function() end,
					whole = function()
						return w.whole
					end,
				}
			end,
		},
		["Client.Moments.Glass"] = {
			dark = function(during)
				w.dark += 1
				task.spawn(during)
			end,
		},
		["Client.Plain.Folk"] = { new = function() end, PLAN = 2 },
	}
	-- ------------------------------------------------ the places everything lies in
	local node
	local meta = {}
	function meta.__index(t, k)
		if k == "Parent" then
			return node(string.match(t.path, "^(.*)%.[^%.]+$"))
		elseif k == "WaitForChild" or k == "FindFirstChild" then
			return function(_, n)
				return node(t.path .. "." .. n)
			end
		elseif k == "IsA" then
			return function(_, c)
				return c == (if t.path == "Client.Ui" or t.path == "Client.Plain" then "Folder" else "ModuleScript")
			end
		end
		return node(t.path .. "." .. k)
	end
	function node(path)
		return setmetatable({ path = path }, meta)
	end
	local tell = signal()
	w.say = function(topic, data)
		tell:Fire(topic, data)
	end
	local remotes = {
		WaitForChild = function(_, n)
			return {
				OnClientEvent = if n == "Tell" then tell else signal(),
				FireServer = function(_, topic, a, b)
					table.insert(w.asked, { topic, a, b })
				end,
			}
		end,
	}
	local attributes = {}
	w.attributes = attributes
	local services = {
		Players = {
			LocalPlayer = {
				UserId = 1,
				SetAttribute = function(_, k, v)
					attributes[k] = v
				end,
			},
		},
		ReplicatedFirst = {
			FindFirstChild = function(_, n)
				return node(n)
			end,
		},
		ReplicatedStorage = {
			WaitForChild = function(_, n)
				return if n == "Remotes" then remotes else node(n)
			end,
		},
		RunService = {
			IsStudio = function()
				return false
			end,
			BindToRenderStep = function(_, name, _, fn)
				bound[name] = fn
			end,
		},
		StarterGui = { SetCoreGuiEnabled = function() end },
		UserInputService = {},
	}
	local source = fs.readFile("src/client/Main.client.luau")
	local main = luau.load(source, {
		debugName = "Main",
		environment = {
			game = {
				GetService = function(_, n)
					return services[n]
				end,
			},
			workspace = { GetAttribute = function() end },
			script = node("Client.Main"),
			require = function(n)
				local m = modules[n.path]
				if m == nil then
					return any
				end
				return m
			end,
			task = task,
			os = {
				clock = function()
					return w.now
				end,
			},
			Instance = {
				new = function()
					return {}
				end,
			},
			Enum = setmetatable({ RenderPriority = { Camera = { Value = 200 } } }, {
				__index = function()
					return any
				end,
			}),
			print = function() end,
			warn = function(...)
				table.insert(w.errors, table.concat({ ... }, " "))
			end,
		},
	})
	function w.go()
		task.spawn(main)
	end
	function w.me(more)
		local d = { reached = 1, best = 0, trips = 3, animal = "bear", stripe = 1, number = 6 }
		for k, v in more or {} do
			d[k] = v
		end
		w.say("me", d)
	end
	function w.did(what)
		return table.find(w.log, what)
	end
	function w.wished(topic, a)
		local n = 0
		for _, x in w.asked do
			n += if x[1] == topic and (a == nil or x[2] == a) then 1 else 0
		end
		return n
	end
	-- answers "ready" as the server does
	function w.answer(seconds)
		local said = 0
		for _ = 1, seconds * 10 do
			w.wait(0.1)
			if w.wished("ready") > said then
				said = w.wished("ready")
				w.say("state", { phase = "workshop" })
			end
		end
	end
	function w.clean()
		assert(#w.errors == 0, table.concat(w.errors, "\n"))
	end
	return w
end

return function(t)
	t.test("the title works long before the bus is built, and the road takes the place of the picture later", function()
		local w = client({ slow = 8, road = 12 })
		w.go()
		w.me()
		w.wait(0.3)
		t.ok(w.title, "the real title is there")
		t.eq(w.evening.words, false, "and has taken over from the first one")
		t.ok(not w.did("ride"), "nothing is built yet")
		w.answer(10)
		t.ok(w.evening.on, "the picture stays while the road is missing")
		w.answer(6)
		t.eq(w.evening.on, false, "then it goes")
		t.eq(w.Ride.viewing, true, "and the road is behind the title")
		t.ok(not w.Ride.playing, "nobody has pressed anything")
		w.title.drive()
		w.wait(1)
		t.ok(w.Ride.playing, "Drive lets in at once")
		t.eq(w.free, true, "and one can walk")
		w.clean()
	end)

	t.test(
		"the gate is told of the town only when the bus has its balloon too, and again when the next trip needs more",
		function()
			local w = client({ slow = 1, road = 2 })
			w.whole = false
			w.go()
			w.me()
			w.answer(8)
			t.eq(w.wished("town", true), 0, "a town, but no balloon")
			w.whole = true
			w.wait(0.5)
			t.eq(w.wished("town", true), 1, "now it may leave")
			w.whole = false
			w.wait(0.5)
			t.eq(w.wished("town", false), 1, "the next trip needs parts that are still being built")
			w.clean()
		end
	)

	t.test("Drive before the bus is ready: something to see, then straight in", function()
		local w = client({ slow = 5, road = 8 })
		w.go()
		w.me()
		w.wait(0.3)
		w.title.drive()
		t.eq(w.evening.closer, true, "the picture comes nearer")
		t.eq(w.trip, 6, "which trip it is")
		w.answer(3)
		t.ok(not w.Ride.playing, "not yet")
		w.answer(4)
		t.ok(w.Ride.playing, "as soon as it stands, without another press")
		t.eq(w.evening.on, false)
		w.answer(8)
		t.ok(w.Ride.viewing == false, "and the title does not come back")
		w.clean()
	end)

	t.test("somebody new chooses a coat meanwhile, and nobody is pulled away from it", function()
		local w = client({ slow = 2 })
		w.go()
		w.me({ trips = 0 })
		w.wait(0.3)
		w.title.drive()
		t.ok(w.coat, "the coats")
		w.answer(8)
		t.ok(not w.Ride.playing, "still choosing")
		w.coat("goat", 2)
		w.wait(0.5)
		t.eq(w.wished("crew", "goat"), 1, "the server is told")
		t.ok(w.Ride.playing, "then in")
		w.clean()
	end)

	t.test("pressed on the very first picture, before the game knew us", function()
		for n, what in { "drive", "others", "drive", "others" } do
			local w = client({ slow = 2 })
			if n > 2 then
				w.pressEarly(what)
				w.go()
			else
				-- the game listens already, but the save is still being read
				w.go()
				w.wait(0.1)
				w.pressEarly(what)
			end
			w.wait(0.5)
			t.eq(w.title, nil, "no second title")
			w.me()
			w.answer(5)
			t.eq(w.wished("depot", "enter"), if what == "others" then 1 else 0, what)
			t.eq(w.Ride.playing, what == "drive", what)
			w.clean()
		end
	end)

	t.test("with others: into the yard, and from there into the trip", function()
		local w = client({ slow = 1, road = 2 })
		w.go()
		w.me()
		w.answer(6)
		w.title.others()
		t.eq(w.wished("depot", "enter"), 1)
		w.say("depot", { on = true })
		w.me({ guest = true })
		w.wait(2)
		t.ok(not w.yard.shown, "not before my own body stands there")
		w.at = R.Vector3.new(6010, 2, 0)
		w.wait(1)
		t.ok(w.yard.shown, "the yard")
		t.ok(w.Ride.yard and w.free and w.attributes.Yard, "one can walk and use things")
		t.ok(not w.Ride.playing, "but is on no trip")
		w.say("depot", { refused = true })
		t.eq(w.yardHeard.refused, true, "the yard says so")
		t.eq(w.title, nil, "and nobody is thrown back to the title")
		w.say("depot", { on = false, go = true })
		w.wait(0.2)
		w.say("me", { reached = 1, trips = 3 })
		w.say("state", { phase = "workshop" })
		w.wait(1)
		t.ok(w.Ride.playing and not w.yard.shown and not w.Ride.yard, "in the bus")
		t.eq(w.attributes.Yard, nil)
		w.clean()
	end)

	t.test("a guest who drives alone: refused brings the title back, the free bus lets them in", function()
		local w = client({ slow = 1, road = 2 })
		w.go()
		w.me({ guest = true })
		w.answer(6)
		w.title.drive()
		t.eq(w.wished("alone"), 1, "asks for a bus of their own")
		t.ok(not w.Ride.playing, "this one belongs to somebody else")
		w.title = nil
		w.say("depot", { refused = true })
		w.wait(0.3)
		t.ok(w.title, "the title again")
		w.title.drive()
		t.eq(w.wished("alone"), 2, "again")
		w.say("depot", { on = false, go = true })
		w.wait(0.1)
		w.me()
		w.say("state", { phase = "workshop" })
		w.wait(1)
		t.ok(w.Ride.playing)
		w.clean()
	end)

	t.test("a guest whose answer comes before the bus is built", function()
		local w = client({ slow = 5 })
		w.go()
		w.me({ guest = true })
		w.wait(0.3)
		w.title.drive()
		w.say("depot", { on = false, go = true })
		w.me()
		w.answer(9)
		t.ok(w.Ride.playing, "in as soon as it stands")
		w.clean()
	end)

	t.test("a group on its own server sees no title and is let in by itself", function()
		local w = client({ slow = 3 })
		w.go()
		w.me({ arrived = true })
		w.wait(0.3)
		t.eq(w.title, nil)
		w.answer(5)
		t.ok(w.Ride.playing)
		w.clean()
	end)
end
