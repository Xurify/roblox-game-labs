-- The screen side of the stories (client/Stories) without Studio: real rules, real Follow, stand-in figures. It finds what would
-- only fail when somebody plays: a missing value, a wrong call, somebody who is left behind. It says nothing about looks.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local roblox = require("@lune/roblox")
local Follow = require("../src/shared/Sim/Follow")
local Rules = require("../src/shared/Sim/Stories")
local Words = require("../src/shared/Words")
local Vector3, CFrame, Vector2 = roblox.Vector3, roblox.CFrame, roblox.Vector2

return function(t)
	local warned = {}
	local now = 0
	local later: { { at: number, f: () -> () } } = {}
	local world = {
		Vector3 = Vector3,
		CFrame = CFrame,
		Vector2 = Vector2,
		Color3 = roblox.Color3,
		typeof = function(x: any): string
			return if type(x) == "table" and x.isModel then "Instance" else typeof(x)
		end,
		warn = function(...)
			table.insert(warned, table.concat({ ... }, " "))
		end,
		task = {
			spawn = function(f, ...)
				f(...)
			end,
			delay = function(s, f, ...)
				local a = table.pack(...)
				table.insert(later, {
					at = now + s,
					f = function()
						f(table.unpack(a, 1, a.n))
					end,
				})
			end,
		},
	}
	local function load(path: string, env: any): any
		for k, v in world do
			env[k] = env[k] or v
		end
		return luau.load(fs.readFile(path), { debugName = path, environment = env })()
	end
	local BusPlan = load("src/shared/BusPlan.luau", {})
	local alive = 0
	local function thing(name: string): any
		local m: any = { isModel = true, name = name, WorldPivot = CFrame.identity }
		function m:Destroy()
			self.dead, self.Parent = true, nil
		end
		function m:PivotTo(at)
			assert(typeof(at) == "CFrame", "a place")
			assert(not self.dead, "destroyed: " .. name)
			self.at = at
		end
		function m:GetDescendants()
			return {}
		end
		function m:FindFirstChildWhichIsA()
			return nil
		end
		return m
	end
	-- a value that swallows whatever an emitter is given
	local anything: any = setmetatable({}, {
		__index = function()
			return function()
				return {}
			end
		end,
	})
	local instances = {
		new = function(class: string): any
			return thing(class)
		end,
	}
	local modules = {
		BusPlan = BusPlan,
		Stories = Rules,
		Words = Words,
		Things = {
			UP = 4.75,
			get = thing,
			photo = thing,
		},
	}
	local function path(name: string): any
		return setmetatable({ name = name }, {
			__index = function(_, k)
				return path(k)
			end,
		})
	end
	-- the ship: every order it gets has to make sense, and it must never be left behind in the sky
	local ships = 0
	modules.Ship = {
		load = function() end,
		new = function()
			ships += 1
			local s: any = { scale = 1 }
			function s:place(at)
				assert(typeof(at) == "CFrame" and at.Position.Magnitude < 2000, "a place in the sky")
				self.at = at
			end
			function s:step(dt)
				assert(dt > 0 and self.at and not self.dead)
			end
			function s:wave(k)
				self.waved = k
			end
			function s:blink(k)
				self.blinked = k
			end
			function s:beam(k)
				self.beamed = self.beamed or k ~= nil
			end
			function s:destroy()
				assert(not self.dead, "destroyed twice")
				self.dead = true
				ships -= 1
			end
			return s
		end,
	}
	local function kyuti(): any
		return load("src/client/Stories/Kyuti.luau", {
			game = {
				GetService = function()
					return path("ReplicatedStorage")
				end,
			},
			script = path("Kyuti"),
			require = function(p)
				return if p.name == "Kyuti" then require("../src/shared/Sim/Kyuti") else modules[p.name]
			end,
		})
	end
	modules.Kyuti = kyuti()
	modules.Hand = require("../src/shared/Sim/Hand")
	modules.Small = load("src/client/Stories/Small.luau", {
		game = {
			GetService = function()
				return path("ReplicatedStorage")
			end,
		},
		script = path("Small"),
		require = function(p)
			return modules[p.name]
		end,
	})
	modules.Caller = load("src/client/Stories/Caller.luau", {
		game = {
			GetService = function()
				return path("ReplicatedStorage")
			end,
		},
		script = path("Caller"),
		require = function(p)
			return modules[p.name]
		end,
	})
	local Screen = load("src/client/Stories/init.luau", {
		game = {
			GetService = function()
				return path("ReplicatedStorage")
			end,
		},
		script = path("Stories"),
		require = function(p)
			return modules[p.name]
		end,
		Instance = instances,
		ColorSequence = anything,
		NumberSequence = anything,
		NumberSequenceKeypoint = anything,
		NumberRange = anything,
	})
	local figures: { any } = {}
	local function figure(kind: string): any
		local f: any = { kind = kind, cf = CFrame.identity, model = { Parent = true } }
		function f:place(at)
			assert(typeof(at) == "CFrame", "place needs a place")
			self.cf, self.way = at, nil
		end
		function f:walk(points, done, speed)
			assert(#points > 0 and speed, "a way and a speed")
			for _, p in points do
				assert(typeof(p) == "Vector3", "a corner")
			end
			self.way, self.done, self.left = points, done, 1.5
		end
		function f:step(dt)
			if self.way then
				self.left -= dt
				if self.left <= 0 then
					self.cf = CFrame.new(self.way[#self.way])
					self.way = nil
					if self.done then
						self.done()
					end
				end
			end
		end
		function f:destroy()
			assert(not self.dead, "destroyed twice")
			self.dead = true
			alive -= 1
		end
		for _, name in
			{
				"wave",
				"want",
				"card",
				"receive",
				"start",
				"talk",
				"cheer",
				"proud",
				"nod",
				"hop",
				"walkie",
				"crackle",
				"hums",
				"huff",
				"paws",
				"pat",
				"turn",
				"sit",
				"greet",
			}
		do
			f[name] = function(self)
				assert(not self.dead)
				self.did = name
			end
		end
		function f:plop(done)
			self.kind = "alien"
			done()
		end
		alive += 1
		table.insert(figures, f)
		return f
	end
	local cast: { [string]: any }, mine: number? = {}, nil
	local function new(): (any, any, { any })
		local sounds = {}
		local teacher = figure("teacher")
		local place: any = { family = teacher, hide = function() end, stop = { home = "fam_16" } }
		function place:lightUp()
			self.lit = true
		end
		local tale = Screen.new({
			parent = {},
			ask = function() end,
			say = function(line)
				assert(Words.has(line), line)
			end,
			sound = function(name)
				table.insert(sounds, name)
			end,
			folk = {
				load = function() end,
				humAt = function(at, voice)
					assert(typeof(at) == "Vector3" and voice, "who hums where")
				end,
				new = function(_, kind)
					return figure(kind)
				end,
			},
			bus = { inside = {} },
		}, {
			here = function()
				return place
			end,
			away = function()
				return Vector3.new(0, 0, 40)
			end,
			odo = function()
				return now * 40
			end,
			start = function()
				return 0
			end,
			-- the kids of the step sit there (everybody but Ira and Tessa, who have figures of their own)
			rider = function(kid)
				return cast[kid]
			end,
			trip = function()
				return 9
			end,
			someone = function()
				return cast.kid_53
			end,
			seat = function()
				return mine
			end,
			shop = function()
				return nil
			end,
			visitor = function()
				return nil
			end,
		})
		local state = { phase = "stop", crew = { {}, {} }, stories = {}, guests = 0, riders = {}, waving = false }
		return tale, state, sounds
	end
	local function run(tale: any, seconds: number)
		for _ = 1, seconds / 0.1 do
			now += 0.1
			for i = #later, 1, -1 do
				if later[i].at <= now then
					table.remove(later, i).f()
				end
			end
			tale:step(0.1, 40)
		end
	end
	local function offers(tale: any): { string }
		local list = {}
		tale:offers(function(job, at, icon)
			assert(typeof(at) == "Vector3", "a prompt needs a place")
			assert(Words.has("act_" .. icon), icon)
			table.insert(list, job)
		end, nil)
		return list
	end
	local function tell(tale: any, state: any, d: any)
		Follow.replay(state, "story", d)
		tale:hear(d)
	end
	local function calm(what: string)
		t.eq(table.concat(warned, "; "), "", what)
	end

	-- everybody of Nika's story on board, Nika on seat 3
	local function ride(state: any)
		local seats = { kid_53 = 3, kid_56 = 5, kid_57 = 7, kid_59 = 8, kid_51 = 9 }
		for kid, seat in seats do
			cast[kid] = figure(kid)
			table.insert(state.riders, { rider = { id = seat, kid = kid }, seat = seat })
		end
	end
	local function leave()
		for kid, f in cast do
			f:destroy()
			cast[kid] = nil
		end
	end
	t.test("every step, seen from the first word to the last, by those who were there and by late joiners", function()
		for id, list in Rules.LIST do
			for n, step in list do
				for _, joins in { false, true } do
					local name = id .. " " .. n
					local tale, state = new()
					state.phase = if step.at == "hall"
						then "workshop"
						elseif step.at == "road" or step.at == "boat" then "road"
						else "stop"
					state.lit = true
					ride(state)
					local others = alive
					if joins then
						Follow.replay(state, "story", { step = "on", id = id, n = n })
						tale:sync(state)
					else
						tale:sync(state)
						tell(tale, state, { step = "on", id = id, n = n })
					end
					run(tale, 1)
					local ask = step.ask and step.ask[3]
					if ask then
						tell(tale, state, { step = "ask", id = id, n = n, what = ask })
						run(tale, 0.5)
						local jobs = offers(tale)
						local by_wheel = ask == "left" or ask == "slow" or ask == "fork" or ask == "dark"
						t.eq(#jobs, if by_wheel then 0 else 1, name .. ": what can be done")
						if ask == "talk" then
							t.eq(jobs[1], "seat:4", "sit down next to her")
							mine = 4
							t.eq(table.concat(offers(tale), " "), "story:give story:keep", "her two paws")
							tell(tale, state, { step = "lean", id = id, n = n, lean = 1, by = 1, how = "give" })
							mine = nil
						elseif ask == "fork" then
							tell(tale, state, { step = "fork", id = id, n = n, road = "on", choice = "keep" })
							tell(tale, state, { step = "part", id = id, n = n, part = "on" })
							run(tale, 8)
						end
						for how in step.after or { left = true } do
							tell(tale, state, { step = "did", id = id, n = n, how = how, by = 1 })
							break
						end
						t.eq(#offers(tale), 0, name .. ": and only once")
					end
					for _, l in step.says do
						local by = tale:who(l[3])
						t.ok(
							type(by) == "table" or typeof(by) == "Vector3" or by == "radio",
							name .. ": who says " .. l[2]
						)
					end
					tell(tale, state, { step = "done", id = id, n = n })
					run(tale, 3)
					tell(tale, state, { step = "off", id = id, n = n, done = true })
					run(tale, 2)
					state.phase = "road"
					run(tale, 6)
					state.phase = "stop"
					tell(tale, state, { step = "leaves", id = "trainee", n = 0 })
					run(tale, 5)
					calm(name)
					t.eq(ships, 0, name .. ": the ship is still in the sky")
					for what, m in tale.ky.things do
						t.ok(false, name .. ": " .. what .. " is left " .. tostring(m))
					end
					t.eq(alive, others, name .. ": somebody is left in the bus")
					for _, what in Rules.things(state.stories, nil) do
						t.ok(tale.kept[what] and tale.kept[what].Parent, name .. ": " .. what .. " stays")
					end
					leave()
				end
			end
		end
	end)
	t.test("what follows from her decision: the farm, the window sill, and somebody who gets off for it", function()
		local ways = {
			{ id = "nika", n = 4, part = "farm", at = "stop", kids = { "kid_57", "kid_59" }, home = "fam_17" },
			{ id = "nika", n = 5, back = true, at = "stop", kids = { "kid_57" }, home = "fam_17" },
			{ id = "nika", n = 6, back = true, at = "road", kids = {}, home = "fam_17" },
			{ id = "lana", n = 1, at = "stop", kids = { "kid_56" }, home = "fam_16" },
			{ id = "benno", n = 1, at = "stop", kids = { "kid_57" }, home = "fam_17" },
		}
		for _, q in ways do
			for _, hurry in { false, true } do
				local name = q.id .. q.n .. (if hurry then ", the bus is in a hurry" else "")
				local tale, state = new()
				state.phase, state.choice = q.at, "back"
				state.tale = { id = q.id, n = q.n, leg = 2 }
				ride(state)
				tale:sync(state)
				tale.o.here().stop.home = q.home
				local went = 0
				for _, kid in q.kids do
					t.ok(
						tale:takes(kid, cast[kid], { Vector3.new(0, 0, 0), Vector3.new(20, -1.5, -16) }, function()
							went += 1
						end),
						name .. ": " .. kid .. " stays outside"
					)
				end
				t.ok(not tale:takes("kid_01", figure("x"), { Vector3.zero }, function() end), "nobody else does")
				alive -= 1
				run(tale, 1)
				tell(tale, state, { step = "on", id = q.id, n = q.n, part = q.part, back = q.back })
				if hurry then
					run(tale, 1)
					state.phase = "road"
				end
				run(tale, 8)
				tell(tale, state, { step = "off", id = q.id, n = q.n })
				run(tale, 3)
				t.eq(went, #q.kids, name .. ": they all go in")
				t.eq(next(tale.ky.things), nil, name)
				calm(name)
				leave()
			end
		end
	end)
	t.test("both ends of trip 20, the guests, and the photographs at Lou's", function()
		for _, how in { "back", "ship", "stay" } do
			local tale, state = new()
			tale:sync(state)
			state.wreck = { step = "choose", done = { 1, 1, 1 } }
			tale:wreck({ step = "choose" })
			run(tale, 1)
			t.eq(table.concat(offers(tale), " "), "fakes:1 fakes:2")
			local d = { step = "lever", which = if how == "back" then 1 else 2, k = 0.6, hands = { 1, 0 }, need = 2 }
			Follow.replay(state, "wreck", d)
			tale:wreck(d)
			run(tale, 1)
			t.eq(state.wreck.step, "choose", "a paw on a lever is not the end")
			Follow.replay(state, "wreck", { step = "chosen", how = how })
			tale:wreck({ step = "chosen", how = how })
			t.eq(state.fakes, how)
			local before = alive
			t.eq(ships, 1, "the ship waits over the road")
			tell(tale, state, { step = "guests", id = "fakes", n = if how == "ship" then 1 else 2, benno = true })
			t.eq(alive - before, if how == "ship" then 1 else 2)
			t.eq(tale.people.guest1.f.kind, "cow", "the first one is Benno")
			state.wreck.step = "gone"
			tale:wreck({ step = "gone" })
			run(tale, 3)
			for _, l in tale.levers do
				t.eq(l.m.Parent, nil, "the levers are up again")
			end
			tell(tale, state, { step = "guests", id = "fakes", n = 0 })
			run(tale, 8)
			t.eq(alive, before)
			t.eq(ships, 0, "it has left")
			state.phase, state.trainee, state.stories = "workshop", "driver", { ira = 5, park = 5 }
			tale:sync(state)
			local shop = { photos = CFrame.identity, model = thing("Shop"), home = {} }
			tale:shop(shop)
			local n = 0
			for _, m in tale.photos do
				n += if m.Parent == shop.model then 1 else 0
			end
			t.eq(n, 4)
			-- everything forgotten: nothing hangs there any more
			state.trainee, state.stories, state.fakes = nil, {}, nil
			tale:sync(state)
			tale:shop(shop)
			t.eq(next(tale.photos), nil)
			for name in tale.kept do
				t.ok(name == "boxwindow" or name == "boxblanket", name .. " is still there") -- the box at the back always has them
			end
			calm(how)
		end
	end)
	t.test(
		"whoever stands at the school in the coat of the boss: comes, can be answered once, and is gone again",
		function()
			for look = 1, 4 do
				for _, how in { "yes", "no", "none" } do
					local tale, state = new()
					tale:sync(state)
					local others = alive
					local function say(d: any)
						Follow.replay(state, "caller", d)
						tale:caller(d)
					end
					say({ step = "on", look = look })
					run(tale, 2)
					t.eq(alive, others + 1)
					t.eq(tale.people.caller.f.kind, "heron")
					t.eq(#offers(tale), 0, "he has not asked yet")
					say({ step = "ask" })
					t.eq(table.concat(offers(tale), " "), "caller:yes")
					t.ok(
						typeof(tale:who("caller")) == "table" or type(tale:who("caller")) == "table",
						"he says it himself"
					)
					if how ~= "none" then
						say({ step = "did", how = how, real = look == 1, by = 1 })
						t.eq(#offers(tale), 0, "answered once")
						run(tale, 6)
					end
					state.phase = "road"
					say({ step = "off" })
					run(tale, 8)
					t.eq(alive, others, `look {look}, {how}: he is left behind`)
					calm(how)
				end
			end
		end
	)
	t.test("each new thing is held out by one person, who leaves when it is taken or the bus drives off", function()
		for _, g in modules.Hand.LIST do
			local tale, state = new()
			state.phase = "workshop"
			tale:sync(state)
			local others = alive
			tale:handed(g.id)
			run(tale, 3)
			t.eq(alive, others + 1, g.id .. ": who holds it")
			t.eq(table.concat(offers(tale), " "), "hand:take", g.id)
			tale:handed(g.id) -- told again
			run(tale, 0.5)
			t.eq(alive, others + 1, g.id .. ": twice")
			if g.trip % 2 == 0 then
				tale:handed(nil, g.id)
				t.eq(#offers(tale), 0, g.id .. ": taken")
				run(tale, 6)
			else
				state.phase = "road"
				run(tale, 0.2)
			end
			t.eq(alive, others, g.id .. ": still there")
			calm(g.id)
		end
		-- two on one evening: the second steps up when the first is taken
		local tale, state = new()
		state.phase = "workshop"
		tale:sync(state)
		local others = alive
		tale:handed("pump")
		run(tale, 1)
		tale:handed("pencils", "pump")
		run(tale, 6)
		t.eq(alive, others + 1)
		t.eq(tale.giver.id, "pencils")
	end)
	t.test("Marge rides along: one of her, a prompt for whoever has a cocoa, gone when the trip is over", function()
		local tale, state = new()
		state.phase, state.marge = "road", { cocoa = false }
		local others = alive
		tale:sync(state)
		run(tale, 1)
		t.eq(alive, others + 1)
		local function jobs(item)
			local list = {}
			tale:offers(function(job, at)
				assert(typeof(at) == "Vector3")
				table.insert(list, job)
			end, item)
			return table.concat(list, " ")
		end
		t.eq(jobs("cocoa"), "marge")
		t.eq(jobs(nil), "")
		t.eq(type(tale:who("marge")), "table")
		local d = { step = "cocoa", by = 1 }
		Follow.replay(state, "marge", d)
		tale:marge(d)
		t.eq(jobs("cocoa"), "", "one is enough")
		Follow.replay(state, "marge", { step = "off" })
		tale:marge({ step = "off" })
		t.eq(alive, others)
		calm("marge")
	end)
	t.test("everything the scenes show has a shape", function()
		local shapes = fs.readFile("src/client/Stories/Things.luau")
		local text = fs.readFile("src/client/Stories/Kyuti.luau")
		local n = 0
		local draws = fs.readFile("src/client/Cosy/Draw.luau")
		local function there(name)
			local topic = string.match(shapes, "\n\t" .. name .. ' = { "kid_%d%d", "(%a+)", [%d.]+ }')
			if topic then -- drawn by a kid like everything that hangs on the walls
				t.ok(string.find(draws, "\nfunction TOPIC." .. topic .. "(", 1, true), topic)
			else
				t.ok(string.find(shapes, "\n\t" .. name .. " = {"), name)
			end
		end
		for what in string.gmatch(text, 'show%(self, "%a+", "([%a_]+)"') do
			n += 1
			there(what)
		end
		local gifts = fs.readFile("src/client/Stories/Gifts.luau")
		shapes ..= gifts
		local small = fs.readFile("src/client/Stories/Small.luau")
		for _, find in
			{ 'thing%(self, s, "([%a_]+)"', 'holds%(self, "%a+", f, "([%a_]+)"%)', 'park%(self, now, "([%a_]+)"' }
		do
			for what in string.gmatch(small, find) do
				n += 1
				t.ok(string.find(shapes, "\n\t" .. what .. " = "), what)
			end
		end
		for _, g in modules.Hand.LIST do
			t.ok(string.find(shapes, "\n\t" .. g.id .. " = "), g.id)
		end
		for name in Screen.HOME do
			if not string.find(gifts, "\n\t" .. name .. " = one(", 1, true) then
				there(name)
			end
		end
		t.ok(n >= 12)
	end)
	t.test("the levers end in the ceiling, and a paw reaches them", function()
		for _, at in Rules.spots(BusPlan).levers do
			t.ok(at.Y + 4.75 - 0.5 >= BusPlan.HEIGHT - 0.65, "nothing hangs in the air")
			t.ok(at.Y + 4.75 <= BusPlan.HEIGHT, "nor out of the roof")
			t.ok(at.Y < 9 and math.abs(at.X) < BusPlan.INNER_X)
		end
		t.ok(
			string.find(fs.readFile("src/client/Stories/Things.luau"), "Things.UP = 4.75", 1, true),
			"the rod is as long as here"
		)
	end)
end
