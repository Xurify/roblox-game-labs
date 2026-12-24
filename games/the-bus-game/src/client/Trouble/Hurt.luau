--!strict
--!native
--[[ Hurt: what one sees of a broken bus while it still drives.
  Hurt.set(bus, id, on)      `Bus.broken` calls it; Trouble calls it too when somebody gets out to repair
  tyre    the floor hops with every turn of the flat wheel
  boil    steam comes over the nose and past the windscreen
  lamps   both lamps out; the bus keeps its eyelids half shut
  door    it neither shuts nor opens: a bag or a swimming ring is stuck in it
While a repair is going on, it decides itself when the bus is well again: Hurt.held = id, then Hurt.set(bus, id, false, true). ]]
local Fx = require(script.Parent.Fx)

local Hurt = {}
local v3, c = Vector3.new, Color3.fromRGB
Hurt.now = nil :: string?
Hurt.held = nil :: string?
local function nothing() end
local stop: any = nothing

Hurt.JAM, Hurt.JAM_OPEN = 0.4, 0.7 -- the door, while the bus drives and while it stands

local function puffSmoke(bus: any, at: Vector3, dark: boolean)
	local speed = bus.speed or 0
	Fx.fling(bus.model, {
		n = 1,
		at = at,
		spread = v3(0.45, 0.2, 0.35),
		dir = v3(0.08, 1, 0.08),
		speed = { 3.5, 6 },
		cone = 0.3,
		size = { 0.45, 0.85 },
		color = if dark then { c(110, 102, 118), c(82, 76, 92) } else { c(246, 240, 232), c(226, 218, 220) },
		life = { 0.7, 1.2 },
		drag = 0.85,
		drift = v3(0.8, 0, speed * 0.08),
		grow = 2.0,
		clear = 0.32,
		shape = "smoke",
	})
end

local function lamps(bus: any): () -> ()
	local was = bus.head or 1
	bus:setHeadlights(0)
	-- whatever somebody asks for now is remembered for later
	rawset(bus, "setHeadlights", function(_: any, k: number)
		was = k
	end)
	local wait = 0
	Fx.run(function(dt)
		if Hurt.now ~= "lamps" or not bus.lidsWant then
			return true
		end
		-- wide open and patient while somebody works in them
		local tired = if Hurt.held == "lamps" then 0 else 0.5 + math.noise(os.clock() * 0.6, 4) * 0.18
		bus.blinkAt = bus.time + 3
		bus.lidsWant[1], bus.lidsWant[2] = tired, tired * 0.94
		wait -= dt
		if wait < 0 and Hurt.held ~= "lamps" then
			wait = 0.24
			local side = if math.random() < 0.5 then -6.2 else 6.2
			puffSmoke(bus, v3(side, 3.3, -24.6), true)
		end
		return nil
	end)
	return function()
		rawset(bus, "setHeadlights", nil)
		bus:setHeadlights(was)
		if bus.lidsWant then
			-- it opens its eyes, and cannot believe it
			bus.lidsWant[1], bus.lidsWant[2] = 0, 0
			for i = 1, 2 do
				task.delay(0.35 * i, function()
					bus.lidsWant[1], bus.lidsWant[2] = 1, 1
				end)
			end
		end
	end
end
local function door(bus: any): () -> ()
	local want: any = bus.doorWant or 0
	local own = bus.setDoor
	local function to(open: any)
		want = open
		own(bus, if open == true or open == 1 then Hurt.JAM_OPEN else Hurt.JAM)
	end
	rawset(bus, "setDoor", function(_: any, open: any)
		to(open)
	end)
	to(want == true or want == 1)
	local wait = 0
	Fx.run(function(dt)
		if Hurt.now ~= "door" then
			return true
		end
		wait -= dt
		if wait < 0 and Hurt.held ~= "door" then
			wait = 0.28
			puffSmoke(bus, v3(8.7, 7.2, -16), true)
		end
		return nil
	end)
	return function()
		rawset(bus, "setDoor", nil)
		bus:setDoor(want)
	end
end
local function boil(bus: any): () -> ()
	local wait = 0
	Fx.run(function(dt)
		if Hurt.now ~= "boil" then
			return true
		end
		wait -= dt
		if wait < 0 and Hurt.held ~= "boil" then
			wait = 0.09
			local speed = bus.speed or 0
			Fx.fling(bus.model, {
				n = 1,
				at = v3(math.random() * 2.4 - 1.2, 3.8, -25.4),
				spread = v3(1.4, 0.2, 0.3),
				dir = v3(0.1, 1, 0.1),
				speed = { 5, 8 },
				cone = 0.25,
				size = { 0.6, 1.1 },
				color = { c(246, 240, 232), c(226, 218, 220) },
				life = { 0.8, 1.4 },
				drag = 0.8,
				drift = v3(1.5, 0, speed * 0.1),
				grow = 2.4,
				clear = 0.3,
				shape = "smoke",
			})
		end
		return nil
	end)
	return nothing
end
local function tyre(bus: any): () -> ()
	local round = 0
	local wait = 0
	Fx.run(function(dt)
		if Hurt.now ~= "tyre" then
			return true
		end
		-- once in every turn of the wheel, 14 studs
		round += (bus.speed or 0) * dt / 14.1
		if round >= 1 then
			round %= 1
			local inside: any = bus.inside
			if inside then
				(inside :: any):hop(0.16)
			end
		end
		wait -= dt
		if wait < 0 and Hurt.held ~= "tyre" then
			wait = 0.22
			puffSmoke(bus, v3(-9.2, 1.6, 11.4), true)
		end
		return nil
	end)
	return nothing
end
local LOOKS: { [string]: any } = { lamps = lamps, door = door, boil = boil, tyre = tyre }

local FIX: { [string]: string } = { tyre = "Tyre", boil = "Boil", lamps = "Lamps", door = "Jam" }
function Hurt.set(bus: any, id: string, on: boolean, sure: boolean?)
	-- only the drawn bus can be hurt
	if not bus or not bus.shell then
		return
	end
	if on then
		if Hurt.now ~= id then
			stop()
			Hurt.now = id
			local look = LOOKS[id]
			stop = if look then (look :: any)(bus) else nothing
			-- it limps on for a while: time enough to carve what the repair needs
			local kind = script.Parent:FindFirstChild(FIX[id] or "")
			if kind then
				task.spawn(function()
					(require :: any)(kind).load()
				end)
			end
		end
	elseif Hurt.now == id and (sure or Hurt.held ~= id) then
		Hurt.now = nil
		local well = stop
		stop = nothing
		well()
	end
end

return Hurt
