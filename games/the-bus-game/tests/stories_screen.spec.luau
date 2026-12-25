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
		for _, name in { "wave", "want", "card", "receive", "start", "talk", "cheer", "proud", "nod", "hop" } do
			f[name] = function(self)
				assert(not self.dead)
				self.did = name
			end
		end
		alive += 1
		table.insert(figures, f)
		return f
	end
	local function new(): (any, any, { any })
		local sounds = {}
		local teacher = figure("teacher")
		local place = { family = teacher, hide = function() end }
		local tale = Screen.new({
			parent = {},
			ask = function() end,
			sound = function(name)
				table.insert(sounds, name)
			end,
			folk = {
				load = function() end,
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
			rider = function()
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

	t.test("every step, seen from the first word to the last, by those who were there and by late joiners", function()
		for id, list in Rules.LIST do
			for n, step in list do
				for _, joins in { false, true } do
					local name = id .. " " .. n
					local tale, state = new()
					state.phase = if step.at == "road" or step.at == "boat" then "road" else "stop"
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
						t.eq(#jobs, if ask == "left" then 0 else 1, name .. ": what can be done")
						for how in step.after or { left = true } do
							tell(tale, state, { step = "did", id = id, n = n, how = how, by = 1 })
							break
						end
						t.eq(#offers(tale), 0, name .. ": and only once")
					end
					for _, l in step.says do
						local by = tale:who(l[3])
						t.ok(type(by) == "table" or typeof(by) == "Vector3", name .. ": who says " .. l[2])
					end
					tell(tale, state, { step = "done", id = id, n = n })
					run(tale, 3)
					tell(tale, state, { step = "off", id = id, n = n, done = true })
					run(tale, 2)
					state.phase = "road"
					run(tale, 6)
					state.phase = "stop"
					tell(tale, state, { step = "leaves", id = "nikita", n = 0 })
					run(tale, 5)
					calm(name)
					t.eq(alive, others, name .. ": somebody is left in the bus")
					for _, what in Rules.things(state.stories, nil) do
						t.ok(tale.kept[what] and tale.kept[what].Parent, name .. ": " .. what .. " stays")
					end
				end
			end
		end
	end)
	t.test("both ends of trip 20, the guests, and the photographs at Lou's", function()
		for _, how in { "home", "stay" } do
			local tale, state = new()
			tale:sync(state)
			state.wreck = { step = "choose", done = { 1, 1, 1 } }
			tale:wreck({ step = "choose" })
			run(tale, 1)
			t.eq(table.concat(offers(tale), " "), "fakes:1 fakes:2")
			local d = { step = "lever", which = if how == "home" then 1 else 2, k = 0.6, hands = { 1, 0 }, need = 2 }
			Follow.replay(state, "wreck", d)
			tale:wreck(d)
			run(tale, 1)
			t.eq(state.wreck.step, "choose", "a paw on a lever is not the end")
			Follow.replay(state, "wreck", { step = "chosen", how = how })
			tale:wreck({ step = "chosen", how = how })
			t.eq(state.fakes, how)
			local before = alive
			tell(tale, state, { step = "guests", id = "fakes", n = if how == "stay" then 2 else 0 })
			t.eq(alive - before, if how == "stay" then 2 else 0)
			state.wreck.step = "gone"
			run(tale, 3)
			for _, l in tale.levers do
				t.eq(l.m.Parent, nil, "the levers are up again")
			end
			tell(tale, state, { step = "guests", id = "fakes", n = 0 })
			run(tale, 4)
			t.eq(alive, before)
			state.phase, state.nikita, state.stories = "workshop", "driver", { ira = 5, park = 5 }
			tale:sync(state)
			local shop = { photos = CFrame.identity, model = thing("Shop"), home = {} }
			tale:shop(shop)
			local n = 0
			for _, m in tale.photos do
				n += if m.Parent == shop.model then 1 else 0
			end
			t.eq(n, 4)
			-- everything forgotten: nothing hangs there any more
			state.nikita, state.stories, state.fakes = nil, {}, nil
			tale:sync(state)
			tale:shop(shop)
			t.eq(next(tale.photos), nil)
			t.eq(next(tale.kept), nil)
			calm(how)
		end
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
