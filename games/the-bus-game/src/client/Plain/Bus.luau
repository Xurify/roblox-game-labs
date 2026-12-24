--!strict
-- Stand-in for src/client/Bus: the same words, simple boxes. Used only while the real one is not there.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Make = require(script.Parent.Make)

local Bus = {}
Bus.__index = Bus

local cf, v3 = CFrame.new, Vector3.new
export type Bus = typeof(setmetatable(
	{} :: {
		model: Model,
		walls: { Part },
		lights: { [number]: PointLight },
		bulbs: { [number]: Part },
		want: { [number]: number },
		door: Part,
		doorK: number,
		doorWant: number,
		wheel: Part,
		steer: number,
		glass: { [string]: Part },
		cells: { [string]: Frame },
		models: { Model },
		bell: number,
		lantern: Part,
	},
	Bus
))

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
		long(10, 2.2, "E9D6B0")
		for z = -L / 2 + 0.6, L / 2, 6.5 do
			if s < 0 or math.abs(z - BusPlan.DOOR.Position.Z) > 3 then
				Make.part(model, v3(0.6, 6, 0.8), cf(x, 6.4, z), "E9D6B0")
			end
		end
	end
	Make.part(model, v3(W, 3.6, 0.6), cf(0, 1.8, -L / 2 + 1), "4F7199")
	Make.part(model, v3(W, 1.6, 0.6), cf(0, 10.2, -L / 2 + 1), "E9D6B0")
	Make.part(model, v3(W, H, 0.6), cf(0, H / 2, L / 2), "4F7199")
	local glass: { [string]: Part } = {}
	for row, z in BusPlan.ROW_Z do
		for _, side in { "L", "R" } do
			local s = if side == "L" then -1 else 1
			-- a bench for two along the wall; on the right of row 5, where the stairs will be, only trunks
			local red = { Material = Enum.Material.Fabric }
			local x, top = s * BusPlan.SEAT_X, BusPlan.SEAT_Y
			if row < 5 or side == "L" then
				Make.part(model, v3(2.8, 0.6, 5.6), cf(x, top - 0.3, z), "B4473F", red)
				Make.part(model, v3(0.4, 4 - top, 5.6), cf(s * 8.4, top + (4 - top) / 2, z), "B4473F", red)
				Make.part(model, v3(2.4, top - 0.6, 5.2), cf(x, (top - 0.6) / 2, z), "5A3B2B")
			else
				Make.part(model, v3(2.8, top, 4), cf(x, top / 2, z), "7A4B31", wood)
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
	for row = 0, 5 do
		local z = if row == 0 then -17 else BusPlan.ROW_Z[row]
		local b = Make.ball(model, v3(1.4, 1, 1.4), cf(0, H - 0.9, z), "FFE2A8", { Material = Enum.Material.Neon })
		bulbs[row] = b
		lights[row] = Make.light(b, "FFC98A", 17, 1.5)
		want[row] = 1
	end
	Make.part(model, v3(4.2, 3, 2.6), cf(BusPlan.TEA.X, 1.5, 22.2), "7A4B31", wood)
	Make.post(model, 2.6, 1.7, BusPlan.TEA * cf(0, 1.3, 0), "D98B3A", { Material = Enum.Material.Metal })
	Make.part(model, v3(4.2, 3, 1.4), cf(BusPlan.BLANKETS.X, 1.5, -13.4), "7A4B31", wood)
	for i = 0, 2 do
		Make.part(
			model,
			v3(2.6, 0.6, 1.2),
			BusPlan.BLANKETS * cf(0, 0.4 + i * 0.6, 0),
			({ "C9584C", "E2B04A", "5C8F86" })[i + 1],
			{ Material = Enum.Material.Fabric }
		)
	end
	local lantern = Make.ball(model, v3(1.1, 1.5, 1.1), BusPlan.LAMP, "FFD27A", { Material = Enum.Material.Neon })
	Make.light(lantern, "FFC870", 9, 1)
	Make.part(model, v3(3.2, 3, 3.6), BusPlan.LOST_BOX * cf(0, 1.5, 0), "4F7A5B", wood)
	Make.part(model, v3(0.3, 2.4, 0.3), BusPlan.LEVER * cf(0, -0.6, 0), "D9453A")
	Make.part(model, v3(BusPlan.ROUTE_SIZE.X, BusPlan.ROUTE_SIZE.Y, 0.2), BusPlan.ROUTE, "F3E9D2")
	for y = 1, H, 1.6 do
		Make.part(model, v3(1.8, 0.25, 0.25), BusPlan.LADDER * cf(0, y, 0.3), "C9A36B")
	end
	for _, s in { -1, 1 } do
		Make.part(model, v3(0.12, 0.12, L - 8), cf(s * 8.2, BusPlan.CORD_Y + 1, 2), "D9453A")
	end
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
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = 0
	gui.Parent = mirror
	local cells: { [string]: Frame } = {}
	for row = 1, 5 do
		for _, side in { "L", "R" } do
			local size = 0.42 - row * 0.055
			local f = Instance.new("Frame")
			f.AnchorPoint = Vector2.new(0.5, 0.5)
			-- as in a real mirror: what is far away is small and in the middle; you sit left and see left on the left
			f.Position =
				UDim2.fromScale(0.5 + (if side == "L" then -1 else 1) * (0.5 - row * 0.075), 0.66 - row * 0.045)
			f.Size = UDim2.fromScale(size * 0.36, size * 1.5)
			f.BorderSizePixel = 0
			f.Visible = false
			f.ZIndex = 10 - row
			Instance.new("UICorner", f).CornerRadius = UDim.new(0.5, 0)
			local stroke = Instance.new("UIStroke")
			stroke.Thickness = 4
			stroke.Color = Color3.fromHex("11182A")
			stroke.Parent = f
			f.Parent = gui
			cells[row .. side] = f
		end
	end
	for _, p in model:GetChildren() do
		if p:IsA("Part") and p.Color == Color3.fromHex("4F7199") then
			table.insert(walls, p)
		end
	end
	model.Parent = parent
	return setmetatable({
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
		glass = glass,
		cells = cells,
		models = {},
		bell = 0,
		lantern = lantern,
	}, Bus)
end

function Bus.setLamp(self: Bus, row: number, k: number)
	self.want[row] = k
end
function Bus.setDoor(self: Bus, open: boolean)
	self.doorWant = if open then 1 else 0
end
function Bus.setSteer(self: Bus, x: number)
	self.steer = x
end
function Bus.setPaint(self: Bus, colour: string?)
	for _, w in self.walls do
		w.Color = Color3.fromHex(colour or "4F7199")
	end
end
function Bus.ringCord(self: Bus)
	self.bell = 1
end
function Bus.setLantern(self: Bus, here: boolean)
	self.lantern.Transparency = if here then 0 else 1
end
function Bus.fogWindow(self: Bus, row: number, side: string, k: number)
	local g = self.glass[row .. side]
	if g then
		g.Transparency = 1 - 0.6 * k
	end
end
function Bus.setMirror(self: Bus, models: { Model })
	self.models = models
end

function Bus.step(self: Bus, dt: number)
	for row, l in self.lights do
		local k = self.want[row]
		l.Brightness += (k * 1.5 - l.Brightness) * math.min(1, dt * 18)
		self.bulbs[row].Color = Color3.fromHex("3A3444"):Lerp(Color3.fromHex("FFE2A8"), math.min(1, l.Brightness / 1.5))
	end
	self.doorK += (self.doorWant - self.doorK) * math.min(1, dt * 6)
	self.door.CFrame = BusPlan.DOOR * cf(0.3, 4.5, -4.6 * self.doorK)
	self.wheel.CFrame = BusPlan.DRIVER
		* cf(0, 1, -2.2)
		* CFrame.Angles(math.rad(35), 0, 0)
		* CFrame.Angles(0, -self.steer * 1.2, 0)
		* CFrame.Angles(0, 0, math.pi / 2)
	for _, c in self.cells do
		c.Visible = false
	end
	for _, m in self.models do
		local at = m:GetPivot().Position
		for row, z in BusPlan.ROW_Z do
			if math.abs(at.Z - z) < 2 and math.abs(math.abs(at.X) - BusPlan.SEAT_X) < 1.6 then
				local c = self.cells[row .. (if at.X < 0 then "L" else "R")]
				c.Visible = true
				local tint = m:GetAttribute("Tint")
				c.BackgroundColor3 = if typeof(tint) == "Color3" then tint else Color3.fromHex("D8C7B0")
			end
		end
	end
end

function Bus.destroy(self: Bus)
	self.model:Destroy()
end

return Bus
