--!nonstrict
-- The larger pictures: trouble at the bus with somebody at work, the petrol pump, the houses, the storm, the river.
local RunService = game:GetService("RunService")
local v3 = Vector3.new

return function(SHOW, S)
	local Client = S.client
	local BusPlan = S.plan
	local cut, scene = S.cut, S.scene
	local stage
	local function road()
		if not stage then
			stage = require(Client.Trouble.Stage).new(S.kit())
		end
		return stage
	end
	-- only what we want before the wall: the road goes away and so does its weather
	local function bare()
		RunService:UnbindFromRenderStep("Stage")
		stage.road.folder.Parent = nil
		S.daylight()
	end
	local function hideBus(on)
		S.kit().bus.model.Parent = if on then nil else S.kit().parent
	end
	local function worker(animal, foot, toward, job)
		local c = S.crew(animal, CFrame.lookAt(foot, v3(toward.X, foot.Y, toward.Z)))
		if job then
			c:work(job)
		end
		return c
	end
	local function steps(thing)
		table.insert(S.things, {
			step = function(_, dt)
				thing:step(dt)
			end,
		})
	end

	function SHOW.trouble()
		local kit = S.kit()
		local Trouble = require(Client.Trouble)
		local s = road()
		s.leg({ land = "HILL" }, 0)
		s.dist = 700
		s.wait(1)
		Trouble.load()
		bare()
		-- what lies on the road, without the bus
		for _, w in { { "tree", 2 }, { "mud", 1 } } do
			hideBus(true)
			local t = Trouble.new(kit, { id = w[1], at = 0, seed = w[2] })
			steps(t)
			local h = BusPlan.HANDLES
			task.wait(6) -- its shapes come in one after the other
			worker("bear", h[1], BusPlan.TROUBLE_AT.Position, "work:1")
			worker("goat", h[2], BusPlan.TROUBLE_AT.Position, "work:2")
			for i = 1, 14 do
				t:work(i / 40, { 1, 2 })
				task.wait(0.07)
			end
			local n = w[1] .. w[2]
			cut(n .. "_front", v3(-4, 10, -84), v3(0, 3.4, -40), 40, false, 0.2, true)
			cut(n .. "_bus", v3(4, 9, 6), v3(0, 3.2, -40), 44, false, 0.4, true)
			S.wipe()
			t:destroy()
			hideBus(false)
		end
	end

	function SHOW.broken()
		local kit = S.kit()
		local Trouble = require(Client.Trouble)
		local s = road()
		s.leg({ land = "HILL" }, 0)
		s.dist = 700
		s.wait(1)
		Trouble.load()
		bare()
		local at = {
			tyre = { "toad", { v3(40, 5, -30), v3(3, 4.6, -9), 34 }, { v3(34, 4.5, -5), v3(8, 4.4, -6), 34 } },
			boil = { "badger", { v3(20, 6, -64), v3(0.5, 5, -24), 32 }, { v3(-20, 6, -62), v3(-0.5, 5, -24), 32 } },
		}
		for id, w in at do
			local t = Trouble.new(kit, { id = id, at = 0, seed = 1 })
			local spot = BusPlan.FIX[id]
			local to = if id == "tyre" then v3(9, 0, -6) else v3(0, 0, -24)
			task.wait(1)
			worker(w[1], spot[1], to, "work:1")
			for i = 1, 40 do
				t:work(i / 40 * 0.72, { 1 })
				task.wait(0.07)
				if i == 14 or i == 26 then
					cut(id .. "_a" .. i, w[2][1], w[2][2], w[2][3], false, 0.1, true)
					cut(id .. "_b" .. i, w[3][1], w[3][2], w[3][3], false, 0.1, true)
				end
			end
			t:destroy()
			S.wipe()
			task.wait(1)
		end
	end

	function SHOW.petrol()
		local kit = S.kit()
		local s = road()
		s.leg({ land = "HILL" }, 0)
		s.wait(1)
		bare()
		local Station = require(Client.Station)
		Station.load()
		local p = Station.new(kit)
		p.model.Parent = kit.parent
		p:fill(0.3, true)
		steps(p)
		worker("goose", v3(14.2, -1.5, 3.2), v3(17, 0, 7.25))
		cut("petrol_all", v3(-4, 9, -86), v3(16, 12, 2), 36, false, 1.5, true)
		hideBus(true)
		cut("petrol_alone", v3(-14, 9, -66), v3(21, 12, 4), 38, false, 0.5, true)
		cut("petrol_pump", v3(2, 5.4, -10), v3(17, 6, 7), 50, false, 0.5, true)
		hideBus(false)
		S.wipe()
		p:destroy()
	end

	local function home(id, place)
		return { kind = "home", place = place, home = id, seed = 24, level = "dry", seconds = 15, waiting = {} }
	end
	function SHOW.houses()
		local kit = S.kit()
		local Places = require(Client.Places)
		hideBus(true)
		for _, w in
			{
				{ "hares", home("fam_01", "plc_05") },
				{ "hedgehogs", home("fam_02", "plc_08") },
				{ "ducks", home("fam_09", "plc_08") },
				{
					"lantern",
					{ kind = "lantern", place = "plc_03", seed = 25, level = "dry", seconds = 20, waiting = {} },
				},
				{
					"school",
					{ kind = "school", place = "plc_01", seed = 23, level = "dry", seconds = 30, waiting = {} },
				},
				{
					"shelter",
					{ kind = "shelter", place = "plc_02", seed = 21, level = "dry", seconds = 25, waiting = {} },
				},
			}
		do
			local p = Places.new(kit, w[2], nil)
			p.model.Parent = kit.parent
			steps(p)
			p:arrived()
			cut("house_" .. w[1], v3(-46, 14, -44), v3(36, 17, -14), 44, false, 1, true)
			table.clear(S.things)
			p:destroy()
		end
		hideBus(false)
	end

	function SHOW.shop()
		local kit = S.kit()
		local Places = require(Client.Places)
		require(Client.Places.Workshop).load()
		local shop = Places.workshop(kit)
		shop:behind(1)
		local list = {}
		for id in shop.items do
			table.insert(list, { id = id })
		end
		shop:parts(list)
		shop:ready(0.8)
		steps(shop)
		task.wait(1.5)
		scene("shop_1", v3(30, 9, -44), v3(4, 7, 6), 60)
		scene("shop_2", v3(-26, 8, -40), v3(12, 7, 8), 62)
		scene("shop_3", v3(24, 7, 30), v3(4, 6, -12), 62)
		table.clear(S.things)
	end

	-- the road in the evening, and with the storm behind
	function SHOW.storm()
		local kit = S.kit()
		kit.bus:setHeadlights(1)
		local s = road()
		local storm = require(Client.Storm).new(kit)
		kit.state().leg = 1
		table.insert(s.steps, function(dt)
			storm:step(dt)
		end)
		local wave = { from = 0.08, to = 0.9, kids = {} }
		s.leg({ land = "HILL", seconds = 60, bridge = true, wave = wave }, 0)
		S.riders(12)
		while #storm.things == 0 do
			task.wait()
		end
		s.dist = 480
		s.wait(1.5)
		scene("hill_1", v3(-22, 7, -60), v3(4, 6, 6), 50)
		scene("hill_2", v3(30, 10, -58), v3(-4, 7, 4), 50)
		for _, lead in { 25, 5 } do
			storm:lead(lead)
			s.light = math.clamp((25 - lead) / 25, 0, 1) * 0.8
			s.wait(3)
			scene("storm_" .. lead .. "a", v3(-22, 5, -62), v3(4, 12, 20), 58)
			scene("storm_" .. lead .. "b", v3(30, 6, -58), v3(-2, 13, 20), 58)
		end
		s.dist = 0.2 * 60 * 46
		storm:wave(1)
		s.light = 1
		s.wait(4)
		scene("wave_a", v3(-22, 5, -62), v3(4, 10, 20), 58)
		scene("wave_b", v3(30, 6, -58), v3(-2, 10, 20), 58)
		scene("wave_c", v3(24, 3.4, -46), v3(8, 13, 10), 58)
		scene("wave_d", v3(-20, 3.4, -46), v3(8, 13, 10), 58)
		scene("wave_e", v3(20, 3, -42), v3(6, 14, 10), 62)
		scene("wave_f", v3(24, 3.4, -52), v3(0, 14, 0), 40, 0.6, true)
		scene("wave_g", v3(26, 4, -62), v3(0, 17, 0), 40, 0.6, true)
		S.wipe()
	end

	function SHOW.river()
		local kit = S.kit()
		local bus = kit.bus
		local Road = require(Client.Road)
		local Water = require(Client.Water)
		Road.slice = 0.1
		local r = Road.new(kit.parent)
		local water = Water.new(kit, bus, r)
		local d, speed = 700, 0
		RunService:BindToRenderStep("ManualRoad", Enum.RenderPriority.Camera.Value + 2, function(dt)
			d += speed * dt
			r:setTravel(d, speed)
			water:step(dt)
			r:step(dt)
			bus:setSpeed(speed)
		end)
		r:jump("RIVER", 7, 2300, d)
		S.riders(12)
		task.wait(1.5)
		r:setSink(BusPlan.SINK.boat, BusPlan.CHANGE)
		water:set("boat", BusPlan.CHANGE)
		local since = os.clock()
		while os.clock() - since < BusPlan.CHANGE do
			bus:mode("boat", (os.clock() - since) / BusPlan.CHANGE)
			task.wait()
		end
		bus:mode("boat", 1)
		speed = 40
		for i = 1, 3 do
			scene("river_a" .. i, v3(26, 6, -58), v3(-2, 4, -2), 48, 1.4)
			scene("river_b" .. i, v3(-52, 9, -22), v3(0, 4, -4), 44, 0.2)
			scene("river_c" .. i, v3(40, 22, -64), v3(-4, 0, 0), 50, 0.2)
		end
		RunService:UnbindFromRenderStep("ManualRoad")
		S.wipe()
	end
end
