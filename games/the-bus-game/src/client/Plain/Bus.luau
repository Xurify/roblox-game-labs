--!strict
-- Stand-in for src/client/Bus: the same words, simple boxes. Used only while the real one is not there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Make = require(script.Parent.Make)

local Bus = {}
Bus.__index = Bus
Bus.PLAN = 2

local cf, v3 = CFrame.new, Vector3.new
export type Bus = any

function Bus.new(parent: Instance): Bus
	local model = Instance.new("Model")
	model.Name = "PlainBus"
	local W, L, H = BusPlan.WIDTH, BusPlan.LENGTH, BusPlan.HEIGHT
	local wood = { Material = Enum.Material.WoodPlanks }
	local walls: { Part } = {}
	Make.part(model, v3(W, 0.6, L), cf(0, -0.3, 0), "8A5A3C", wood)
	Make.part(model, v3(W, 0.6, L), cf(0, H + 0.1, 0), "5B7FA8")
	-- walls: a low part, a high part, posts between the windows
	for _, s in { -1, 1 } do
		local x = s * W / 2
		local function long(y: number, h: number, colour: string)
			if s < 0 then
				Make.part(model, v3(0.6, h, L), cf(x, y, 0), colour)
			else
				local dz, dw = BusPlan.DOOR.Position.Z, BusPlan.DOOR_WIDTH
				local a, b = dz - dw / 2, dz + dw / 2
				Make.part(model, v3(0.6, h, a + L / 2), cf(x, y, (a - L / 2) / 2), colour)
				Make.part(model, v3(0.6, h, L / 2 - b), cf(x, y, (b + L / 2) / 2), colour)
			end
		end
		long(1.8, 3.6, "4F7199")
		long(10, 2.2, "B79F78")
		for z = -L / 2 + 0.6, L / 2, 6.5 do
			if s < 0 or math.abs(z - BusPlan.DOOR.Position.Z) > 3 then
				Make.part(model, v3(0.6, 6, 0.8), cf(x, 6.4, z), "B79F78")
			end
		end
	end
	Make.part(model, v3(W, 3.6, 0.6), cf(0, 1.8, -L / 2 + 1), "4F7199")
	Make.part(model, v3(W, 1.6, 0.6), cf(0, 10.2, -L / 2 + 1), "B79F78")
	Make.part(model, v3(W, H, 0.6), cf(0, H / 2, L / 2), "4F7199")
	local glass: { [string]: Part } = {}
	for row, z in BusPlan.ROW_Z do
		for _, side in { "L", "R" } do
			local s = if side == "L" then -1 else 1
			-- a bench for two that looks ahead; on the right of row 5, where the stairs will be, only trunks
			local red = { Material = Enum.Material.Fabric }
			local b, top = BusPlan.BENCH, BusPlan.SEAT_Y
			local x, mid = s * b.X, z + (b.FRONT + b.BACK) / 2
			if row < 5 or side == "L" then
				Make.part(model, v3(b.WIDE, 0.6, b.BACK - b.FRONT), cf(x, top - 0.3, mid), "B4473F", red)
				Make.part(
					model,
					v3(b.WIDE, b.TOP - 0.1, 0.4),
					cf(x, (b.TOP - 0.1) / 2, z + b.BACK + 0.2),
					"B4473F",
					red
				)
				Make.part(model, v3(b.WIDE, b.TOP, 0.2), cf(x, b.TOP / 2, z + b.BACK + 0.5), "5A3B2B")
				Make.part(model, v3(b.WIDE - 0.4, top - 0.6, 2), cf(x, (top - 0.6) / 2, mid + 0.1), "5A3B2B")
			else
				Make.part(model, v3(2.8, top, 4), cf(s * 7.2, top / 2, z), "7A4B31", wood)
			end
			glass[row .. side] = Make.part(
				model,
				v3(0.1, 4.6, 5),
				cf(s * (W / 2 - 0.36), 6.2, z),
				"F3F7FF",
				{ Transparency = 1, Material = Enum.Material.SmoothPlastic }
			)
		end
	end
	local lights, bulbs, want = {}, {}, {}
	for n, at in BusPlan.LAMPS do
		Make.post(model, H - at.Y - 0.6, 0.08, cf(at.X, (H + at.Y) / 2, at.Z), "2B2430")
		bulbs[n] = Make.ball(model, v3(0.9, 1.1, 0.9), cf(at), "C08A45", { Material = Enum.Material.Neon })
		want[n] = 1
	end
	for row, z in BusPlan.ROW_Z do
		local spot = Make.part(model, v3(0.2, 0.2, 0.2), cf(0, 8.4, z), "FFE2A8", { Transparency = 1 })
		lights[row] = Make.light(spot, "FFC98A", 18, 1.6)
	end
	Make.light(Make.part(model, v3(0.2, 0.2, 0.2), cf(0, 9, -17), "FFE2A8", { Transparency = 1 }), "FFC98A", 16, 1)
	Make.part(model, v3(4.2, 3, 2.6), cf(BusPlan.TEA.X, 1.5, 22.2), "7A4B31", wood)
	Make.post(model, 2.6, 1.7, BusPlan.TEA * cf(0, 1.3, 0), "D98B3A", { Material = Enum.Material.Metal })
	Make.part(model, v3(4.2, 3, 1.4), cf(BusPlan.BLANKETS.X, 1.5, -13.4), "7A4B31", wood)
	local CLOTH = { "C9584C", "E2B04A", "5C8F86", "8C6A9A", "D98B62", "6F8FB5" }
	local fabric = { Material = Enum.Material.Fabric }
	local pile, hung, wet = {}, {}, {}
	for i = 1, 6 do
		pile[i] = Make.part(model, v3(2.6, 0.34, 1.2), BusPlan.BLANKETS * cf(0, 0.17 + i * 0.34, 0), CLOTH[i], fabric)
	end
	-- the drying rack over the first bench on the left, the heater under it
	local rail = BusPlan.SEATS[1].at.Position:Lerp(BusPlan.SEATS[2].at.Position, 0.5) + v3(-0.4, 7.6, 0)
	local rod = Make.post(model, 5, 0.14, cf(rail) * CFrame.Angles(math.pi / 2, 0, 0), "C9A36B", wood)
	for _, z in { -2.2, 2.2 } do
		Make.part(model, v3(1.6, 0.14, 0.14), cf(rail + v3(-0.8, 0, z)), "2B2430")
	end
	local heater =
		Make.part(model, v3(1.2, 0.5, 4.6), cf(rail.X - 0.6, 0.5, rail.Z), "E8743A", { Material = Enum.Material.Neon })
	heater.Transparency = 0.35
	for i = 1, 5 do
		hung[i] = Make.part(model, v3(0.16, 2.3, 0.82), cf(0, -50, 0), CLOTH[i], fabric)
		wet[i] = Make.ball(model, v3(1.7, 0.6, 1.2), cf(0, -50, 0), CLOTH[i], fabric)
	end
	Make.part(model, v3(3.2, 3, 3.6), BusPlan.LOST_BOX * cf(0, 1.5, 0), "4F7A5B", wood)
	Make.part(model, v3(BusPlan.ROUTE_SIZE.X, BusPlan.ROUTE_SIZE.Y, 0.2), BusPlan.ROUTE, "F3E9D2")
	Make.part(model, v3(6.4, 3.2, 1.6), cf(BusPlan.DRIVER.X, 1.6, -21.2), "3E5A7C")
	Make.part(model, v3(2.2, 0.7, 2.2), BusPlan.DRIVER * cf(0, -0.4, 0), "5A3B2B")
	Make.part(model, v3(2.2, 3, 0.5), BusPlan.DRIVER * cf(0, 1.3, 1.2), "5A3B2B")
	local wheel =
		Make.post(model, 0.25, 2.4, BusPlan.DRIVER * cf(0, 1, -2.2) * CFrame.Angles(math.rad(35), 0, 0), "2B2430")
	local door =
		Make.part(model, v3(0.4, 9, BusPlan.DOOR_WIDTH), BusPlan.DOOR * cf(0, 4.5, 0), "D98B3A", { Transparency = 0.1 })
	-- the mirror: a flat picture with a face for everybody in the bus
	local mirror = Make.part(model, v3(4.4, 1.7, 0.2), BusPlan.MIRROR * CFrame.Angles(0.12, 0, 0), "1B2436")
	Make.part(model, v3(4.8, 2.1, 0.15), mirror.CFrame * cf(0, 0, -0.1), "C9A36B")
	local curtains, panes = {}, {}
	for n, w in BusPlan.WINDOWS do
		curtains[n] = Make.part(
			model,
			v3(4.9, 4.6, 0.12),
			w.at * cf(0, 0, -0.5),
			"B4473F",
			{ Transparency = 1, Material = Enum.Material.Fabric }
		)
		panes[n] = Make.part(model, v3(5, 4.6, 0.1), w.at, "CFE4EE", { Transparency = 0.8 })
	end
	local mugs = {}
	for n, at in BusPlan.MUGS do
		mugs[n] = Make.post(model, 0.6, 0.5, cf(at + v3(0, 0.3, 0)), "F4EFE2")
	end
	local lever = Make.part(model, v3(0.3, 2.4, 0.3), BusPlan.LEVER * cf(0, -0.6, 0), "D9453A")
	local lid = Make.part(model, v3(3.4, 0.4, 3.8), BusPlan.LOST_BOX * cf(0, 3.2, 0), "6B9A73", wood)
	local glow = Make.ball(model, v3(2.2, 2.2, 0.4), cf(0, -50, 0), "7CFF6B", { Material = Enum.Material.Neon })
	for _, p in model:GetChildren() do
		if p:IsA("Part") and p.Color == Color3.fromHex("4F7199") then
			table.insert(walls, p)
		end
	end
	model.Parent = parent
	local self: any = setmetatable({
		model = model,
		walls = walls,
		lights = lights,
		bulbs = bulbs,
		want = want,
		door = door,
		doorK = 0,
		doorWant = 0,
		wheel = wheel,
		steer = 0,
		curtains = curtains,
		panes = panes,
		mugs = mugs,
		lever = lever,
		leverK = 0,
		lidPart = lid,
		eyeTill = 0,
		eyeGlow = glow,
		lit = true,
	}, Bus)
	-- what CREW builds, with the same words
	self.inside = {
		lamp = function(_: any, n: number, k: number)
			self.want[n] = k
		end,
		curtain = function(_: any, n: number, k: number)
			curtains[n].Transparency = 1 - k
		end,
		mug = function(_: any, n: number, k: number)
			if mugs[n] then
				mugs[n].Color = Color3.fromHex("F4EFE2"):Lerp(Color3.fromHex("6B3F24"), k)
			end
		end,
		lever = function(_: any, water: string)
			self.leverK = if water == "dry" then 0 else 1
		end,
		switch = function(_: any, on: boolean)
			self.lit = on
		end,
		lid = function(_: any, k: number)
			lid.CFrame = BusPlan.LOST_BOX * cf(1.2 * k, 3.2 + 0.8 * k, 0) * CFrame.Angles(0, 0, -0.5 * k)
		end,
		fire = function() end,
		benches = function() end,
		blankets = function(_: any, n: number)
			for i, p in pile do
				p.Transparency = if i <= n then 0 else 1
			end
		end,
		rack = function(_: any, hang: { number }, damp: { number }, level: any, aside: boolean)
			local up = if level.up then 2.2 else 0
			rod.CFrame = cf(rail + v3(0, up, 0)) * CFrame.Angles(math.pi / 2, 0, 0) * CFrame.Angles(0, 0, math.pi / 2)
			local dark = Color3.fromHex("2B2430")
			for i, p in hung do
				local dry = hang[i]
				-- three hang side by side; pushed aside they are together at the front end
				local z = if aside then -2.2 + i * 0.22 else -2.4 + i * (if level.five then 0.9 else 1.25)
				p.CFrame = if dry then cf(rail + v3(0, up - 1.2, z)) else cf(0, -50, 0)
				p.Color = Color3.fromHex(CLOTH[i]):Lerp(dark, 0.45 * (1 - (dry or 1)))
			end
			for i, p in wet do
				p.CFrame = if damp[i] then cf(BusPlan.damp(damp[i]) + v3(0, 0.25, 0)) else cf(0, -50, 0)
				p.Color = Color3.fromHex(CLOTH[i]):Lerp(dark, 0.45)
			end
		end,
		part = function() end,
	}
	self.mirror = {
		show = function() end,
		eye = function(_: any, at: Vector3, seconds: number)
			-- everybody else sees a mirror; the stand-in shows a glow on the board behind the glass, left or right, near or far
			local far = math.clamp((at.Z + 9) / 26, 0, 1)
			glow.CFrame = BusPlan.MIRROR * cf(math.sign(at.X) * (1.9 - far * 1.4), 0.2 - far * 0.3, 0.3)
			glow.Size = v3(0.9 - far * 0.5, 0.9 - far * 0.5, 0.2)
			self.eyeTill = os.clock() + seconds
		end,
		paw = function() end,
		pick = function()
			return nil
		end,
	}
	return self
end
function Bus.window(self: any, n: number, k: number)
	self.panes[n].Transparency = 0.8 + 0.2 * k
	self.panes[n].CFrame = BusPlan.WINDOWS[n].at * cf(0, -2.2 * k, 0)
end
function Bus.part(_: any, _: string, _: number) end
function Bus.mode(_: any, _: string, _: number) end
function Bus.hatch(_: any, _: number) end
function Bus.hatchTurn(_: any, _: number) end
function Bus.setSpeed(_: any, _: number) end
function Bus.lean(_: any, _: number) end
function Bus.setDoor(self: Bus, open: boolean)
	self.doorWant = if open then 1 else 0
end
function Bus.setSteer(self: Bus, x: number)
	self.steer = x
end
local PAINTS = { sun = "4F7199", mint = "5C9A82", rose = "B86A78", sky = "5E93BF", plum = "7A5BA8", ember = "B4583A" }
function Bus.setPaint(self: Bus, colour: string?)
	for _, w in self.walls do
		w.Color = Color3.fromHex(PAINTS[colour or "sun"] or PAINTS.sun)
	end
end

function Bus.step(self: any, dt: number)
	for n, b in self.bulbs do
		local k = if self.lit then self.want[n] else 0
		b.Color = b.Color:Lerp(Color3.fromHex("3A3444"):Lerp(Color3.fromHex("C08A45"), k), math.min(1, dt * 14))
	end
	for row, l in self.lights do
		local k = if self.lit then (self.want[row * 2 - 1] + self.want[row * 2]) / 2 else 0
		l.Brightness += (k * 0.6 - l.Brightness) * math.min(1, dt * 14)
	end
	self.doorK += (self.doorWant - self.doorK) * math.min(1, dt * 6)
	self.door.CFrame = BusPlan.DOOR * cf(0.3, 4.5, -4.6 * self.doorK)
	self.wheel.CFrame = BusPlan.DRIVER
		* cf(0, 1, -2.2)
		* CFrame.Angles(math.rad(35), 0, 0)
		* CFrame.Angles(0, -self.steer * 1.2, 0)
		* CFrame.Angles(0, 0, math.pi / 2)
	self.lever.CFrame = BusPlan.LEVER * CFrame.Angles(-0.9 * self.leverK, 0, 0) * cf(0, -0.6, 0)
	self.eyeGlow.Transparency = if os.clock() < self.eyeTill then 0 else 1
end

function Bus.destroy(self: any)
	self.model:Destroy()
end

return Bus
