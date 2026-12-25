--!strict
-- Night 2: you are out, the garden is there, and then it is a room. Walls come up out of the grass, a ceiling slides over the
-- sky, and at the far end stands the door that really leads out.
--   local g = FalseGarden.new(parent, front, origin, doorX, mood)
--   g:step(dt)       once per frame
--   g.on = function(what, at)     "dark" (the fire goes out), "walls" (they come up), "door" (the way out is lit)
--   g:destroy()      the real garden again
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Lies = require(Shared.Sim.Lies)
local Build = require(script.Parent.House.Build)
local Make = require(script.Parent.House.Make)
local Moods = require(script.Parent.House.Moods)
local Patterns = require(script.Parent.House.Patterns)

local FalseGarden = {}
FalseGarden.__index = FalseGarden
local v3, cf = Vector3.new, CFrame.new
local rgb, Mat = Color3.fromRGB, Enum.Material

-- seconds after your foot came down outside
FalseGarden.Dark, FalseGarden.Walls, FalseGarden.Door = 2.2, 3, 4.7
local RISE = 1.2
local LOW, TALL, HALF = -1.6, 15, 25
local FAR = Lies.Exit - 2

export type FalseGarden = typeof(setmetatable(
	{} :: {
		folder: Folder,
		front: any,
		t: number,
		said: { [string]: boolean },
		walls: { BasePart },
		at: { CFrame },
		lid: BasePart,
		lidAt: CFrame,
		lamps: { { bulb: BasePart, light: Light, from: number } },
		exit: Vector3,
		on: (string, Vector3) -> (),
	},
	FalseGarden
))

function FalseGarden.new(parent: Instance, front: any, origin: Vector3, doorX: number, mood: string): FalseGarden
	local folder = Instance.new("Folder")
	folder.Name = "FalseGarden"
	local set = Instance.new("Folder")
	set.Name = "Walls"
	set.Parent = folder
	local base = cf(origin + v3(doorX, LOW, 0))
	local m = Moods[mood] or Moods.plum
	local b: any = { mood = m }
	local paper = Patterns.paper("birds")
	local deep = -FAR - 0.9
	local mid = (FAR - 0.9) / 2
	local gap = { x = 0, half = 2.6, low = 0, high = 8.6, what = "arch", ref = nil }
	Build.wall(b, set, base * CFrame.lookAt(v3(0, 0, FAR), v3(0, 0, 0)), HALF * 2, { gap }, paper, 0, TALL)
	Build.wall(b, set, base * CFrame.lookAt(v3(-HALF, 0, mid), v3(0, 0, mid)), deep, {}, paper, 0, TALL)
	Build.wall(b, set, base * CFrame.lookAt(v3(HALF, 0, mid), v3(0, 0, mid)), deep, {}, paper, 0, TALL)
	local lidAt = base * cf(0, TALL + 0.5, mid)
	local lid = Make.part(folder, v3(HALF * 2 + 1, 1, deep + 1), lidAt, m.ceiling, Mat.Plaster)
	local lamps = {}
	for i, x in { -12, 0, 12 } do
		local bulb = Make.part(folder, Vector3.one * 1.3, base * cf(x, TALL - 2.4, mid), rgb(60, 56, 70))
		bulb.Shape = Enum.PartType.Ball
		bulb.CastShadow = false
		bulb.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color = m.light
		l.Range = 34
		l.Brightness = 0
		l.Shadows = i == 2
		l.Parent = bulb
		lamps[i] = { bulb = bulb, light = l, from = FalseGarden.Walls + RISE + 0.15 + i * 0.16 }
	end
	-- the light of the real fire, through the real door
	local exit = (base * cf(0, 4, FAR - 2)).Position
	local glow = Make.part(folder, Vector3.one * 0.4, cf(exit), rgb(255, 190, 110))
	glow.Transparency = 1
	glow.CanQuery = false
	local gl = Instance.new("PointLight")
	gl.Color = rgb(255, 176, 96)
	gl.Range = 24
	gl.Brightness = 0
	gl.Parent = glow
	table.insert(lamps, { bulb = glow, light = gl, from = FalseGarden.Door })
	local walls: { BasePart }, at: { CFrame } = {}, {}
	for _, d in set:GetDescendants() do
		if d:IsA("BasePart") then
			table.insert(walls, d)
			table.insert(at, d.CFrame)
			d.CFrame -= v3(0, TALL + 6, 0)
		end
	end
	lid.CFrame = lidAt - v3(HALF * 2 + 30, 0, 0)
	folder.Parent = parent
	return setmetatable({
		folder = folder,
		front = front,
		t = 0,
		said = {},
		walls = walls,
		at = at,
		lid = lid,
		lidAt = lidAt,
		lamps = lamps,
		exit = exit,
		on = function() end,
	}, FalseGarden) :: any
end

local function once(self: FalseGarden, what: string, from: number): boolean
	if self.t < from or self.said[what] then
		return false
	end
	self.said[what] = true
	self.on(what, self.exit)
	return true
end

function FalseGarden.step(self: FalseGarden, dt: number)
	self.t += dt
	if once(self, "dark", FalseGarden.Dark) then
		self.front:cold(true)
	end
	once(self, "walls", FalseGarden.Walls)
	local k = math.clamp((self.t - FalseGarden.Walls) / RISE, 0, 1)
	if k > 0 and not self.said.up then
		self.said.up = k == 1
		-- they overshoot by nothing: a wall that stops dead sounds and looks heavy
		local down = (1 - k) ^ 2 * (TALL + 6)
		local list: { CFrame } = {}
		for i, c in self.at do
			list[i] = c - v3(0, down, 0)
		end
		workspace:BulkMoveTo(self.walls, list, Enum.BulkMoveMode.FireCFrameChanged)
		self.lid.CFrame = self.lidAt - v3((1 - k) ^ 2 * (HALF * 2 + 30), 0, 0)
	end
	for i, l in self.lamps do
		if self.t > l.from then
			local last = i == #self.lamps
			if not last then
				l.bulb.Transparency = 0
				l.bulb.Material = Mat.Neon
				l.bulb.Color = rgb(255, 214, 150)
			end
			l.light.Brightness = if last then 1 + math.noise(self.t * 3, 1) * 0.7 else 0.62
		end
	end
	once(self, "door", FalseGarden.Door)
end

function FalseGarden.destroy(self: FalseGarden)
	self.front:cold(false)
	self.folder:Destroy()
end

return FalseGarden
