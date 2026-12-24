--!strict
-- Every danger from its sign to its end, answered rightly, wrongly and kindly; "friend" is the next trip after a kind answer.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Stage = require(script.Parent.Parent.Trouble.Stage)
local Demo = {}
local v3 = Vector3.new
-- all: right wrong kind friend, for hitchhiker tapper fire. One run films about four minutes
local SHOW = { { "fire", "kind" }, { "tapper", "friend" }, { "hitchhiker", "friend" }, { "hitchhiker", "kind" } }
	{ "fire", "kind" },
	{ "tapper", "kind" },
	{ "hitchhiker", "kind" },
	{ "tapper", "friend" },
	{ "hitchhiker", "friend" },
}

function Demo.play(kit: any)
	local Dangers = (require :: any)(script.Parent)
	local s = Stage.new(kit)
	kit.bus:setHeadlights(1)
	kit.state().leg = 1
	Dangers.load()
	local kids = {}
	for i, seat in { 1, 3, 4, 6, 7, 10 } do
		local f = kit.folk.new(kit.parent, ({ "hare", "moth", "duckling" })[i % 3 + 1], i, {})
		f:sit(BusPlan.SEATS[seat].at, true)
		table.insert(kids, f)
	end
	table.insert(s.steps, function(dt: number)
		for _, f in kids do
			f:step(dt)
		end
	end)
	local function film(name: string, n: number, gap: number)
		for i = 1, n do
			kit.shot(name .. i)
			s.wait(gap)
		end
	end
	s.leg({ land = "LOW" }, 500)
	local function fire(how: string)
		kit.look(v3(1.5, 5.6, 11), v3(-6, 5.6, 22))
		local d = Dangers.new(kit, { id = "fire", at = BusPlan.TEA.Position })
		d:sign()
		s.wait(2.6)
		film("fire-" .. how .. "-sign", 2, 1.4)
		d:here()
		s.wait(1)
		film("fire-" .. how .. "-burn", 2, 3)
		if how == "kind" then
			kit.look(v3(-2.4, 5.2, 15.4), v3(-6.8, 3.6, 21))
			s.wait(0.3)
			film("fire-mug", 1, 0.3)
			d:kind()
			film("fire-taken", 2, 0.4)
			d:right()
			d:gone()
			s.wait(3)
			d:destroy()
			return
		end
		if how == "right" then
			d:right()
			d:gone()
			film("fire-foam", 4, 0.8)
			s.wait(4)
		else
			d:wrong()
			d:gone()
			film("fire-breath", 1, 0.8)
			kit.look(v3(0, 5.6, -8), v3(-1, 4, 20))
			film("fire-pop", 5, 0.45)
			s.wait(4)
		end
	end
	local function hitchhiker(how: string)
		kit.look(v3(-5.2, 5.6, -16.6), v3(0.5, 4.4, -60))
		s.dist, s.speed = 500, 0
		s.wait(0.6)
		local d = Dangers.new(kit, {
			id = "hitchhiker",
			dist = s.dist + 330,
			kid = "kid_03",
			kind = how == "friend" or nil,
			warn = if how == "friend" then "dng_hit_kind_3" else nil,
		})
		d:sign()
		s.wait(2.5)
		s.speed = 46
		while s.dist < 720 do
			task.wait()
		end
		d:here()
		kit.shot("hitch-" .. how .. "-a")
		s.speed = 14
		while s.dist < 770 do
			task.wait()
		end
		kit.shot("hitch-" .. how .. "-b")
		while s.dist < 805 do
			task.wait()
		end
		kit.look(v3(-2, 5.4, -15), v3(20, 5, -26))
		s.wait(0.2)
		kit.shot("hitch-" .. how .. "-c")
		if how == "kind" or how == "friend" then
			s.speed = 11
			d:kind(if how == "friend" then "dng_hit_kind_3" else nil)
			if how == "friend" then
				s.wait(0.5)
			end
			d:right()
			d:gone()
			kit.look(v3(27, 5.4, -27), v3(14, 5.6, 4))
			for i = 1, 3 do
				s.wait(0.6)
				kit.shot("hitch-" .. how .. "-given" .. i)
			end
			s.wait(6)
			return
		end
		if how == "right" then
			s.speed = 30
			while s.dist < 842 do
				task.wait()
			end
			d:right()
			d:gone()
			kit.look(v3(-5.2, 5.6, -16.6), v3(-3, 4.4, -60))
			s.wait(4.6)
			film("hitch-again", 2, 1.4)
			s.wait(6)
		else
			s.speed = 16
			d:wrong()
			d:gone()
			d:destroy()
			kit.look(v3(3, 5.4, -4), v3(8, 9, -22))
			film("hitch-climb", 3, 0.3)
			kit.look(v3(-5.2, 5.6, -15), v3(1, 7, -26))
			s.wait(1)
			film("hitch-roof", 2, 1)
			kit.look(v3(-1, 5.4, 6), v3(8, 6.6, -2.5))
			s.wait(3)
			film("hitch-side", 2, 1.2)
			s.speed = 0
			kit.state().phase = "stop"
			kit.look(v3(2, 5.4, -10), v3(16, 4, -32))
			s.wait(1)
			kit.shot("hitch-leave")
			s.wait(7)
			kit.state().phase = "road"
		end
	end
	-- at window 7, right side
	local function tapper(how: string)
		s.speed = 40
		local at = BusPlan.WINDOWS[7].at.Position
		local d = Dangers.new(kit, { id = "tapper", n = 7, at = at, kind = how == "friend" or nil })
		kit.look(v3(-2.6, 5.4, 1.5), v3(8.8, 6.6, -2.5))
		d:sign()
		film("tap-" .. how .. "-sign", 3, 1.2)
		d:here(at)
		s.wait(1.4)
		film("tap-" .. how .. "-here", 2, 1.5)
		if how == "kind" or how == "friend" then
			d:kind()
			if how == "kind" then
				d:right()
				d:gone()
			end
			film("tap-" .. how .. "-given", 5, 0.8)
			if how == "friend" then
				d:right()
				d:gone()
			end
			d:destroy()
			kit.look(v3(-2.6, 5.4, -8), v3(8.8, 6.4, 8))
			film("tap-" .. how .. "-away", 2, 0.8)
			s.wait(5)
		elseif how == "right" then
			d:right()
			d:gone()
			d:destroy()
			kit.look(v3(-2.6, 5.4, -8), v3(8.8, 6.4, 8))
			s.wait(1)
			film("tap-back", 4, 0.5)
			s.wait(6)
		else
			kit.bus:window(7, 1)
			d:wrong()
			d:gone()
			d:destroy()
			s.wait(1.1)
			film("tap-in", 6, 0.55)
			s.wait(2)
			kit.bus:window(7, 0)
		end
	end
	local scenes: { [string]: (string) -> () } = { hitchhiker = hitchhiker, tapper = tapper, fire = fire }
	for _, scene in SHOW do
		scenes[scene[1]](scene[2])
	end
end

return Demo
