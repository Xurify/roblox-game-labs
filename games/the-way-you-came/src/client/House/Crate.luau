--!strict
-- The crate in the first doorway of night 1, and the hand that takes it away. The same crate stands in the little house.
--   Crate.box(parent, at, size, solid?) -> Model     at = the middle of its underside
--   local c = Crate.new(parent, origin, block)       block = plan.block
--   c:lift(giant)      giant = Figure: its right arm comes down from above, takes the crate and goes. nil = it goes by itself
--   c:step(dt)         c.up = nobody is held up by it any more, c.done = it is gone
--   c.on = function(what)      "grab"
--   c:destroy()
local Make = require(script.Parent.Make)

local Crate = {}
Crate.__index = Crate
local v3, cf = Vector3.new, CFrame.new
local rgb, Mat = Color3.fromRGB, Enum.Material
local part = Make.part

local TALL = 6.6
Crate.size = v3(6.6, TALL, 2.7)
local DOWN, HOLD, UP = 0.75, 0.22, 1
local WAIT = 0.7 -- the lid of the hall has to open first
local HIGH = 46

type Piece = { part: BasePart, at: CFrame }
export type Crate = typeof(setmetatable(
	{} :: {
		folder: Folder,
		at: Vector3,
		box: Model,
		wall: Part,
		arm: { Piece },
		t: number?,
		up: boolean,
		done: boolean,
		on: (string) -> (),
	},
	Crate
))

function Crate.box(parent: Instance, at: CFrame, size: Vector3): Model
	local m = Instance.new("Model")
	m.Name = "Crate"
	local wood, dark = rgb(176, 122, 70), rgb(118, 76, 44)
	local w, h, d = size.X, size.Y, size.Z
	local beam = math.min(w, h, d) * 0.2
	local core = part(m, v3(w - beam, h - beam, d - beam), at * cf(0, h / 2, 0), wood, Mat.WoodPlanks)
	m.PrimaryPart = core
	for sx = -1, 1, 2 do
		for sz = -1, 1, 2 do
			part(m, v3(beam, h, beam), at * cf(sx * (w - beam) / 2, h / 2, sz * (d - beam) / 2), dark, Mat.Wood)
		end
	end
	for _, y in { beam / 2, h - beam / 2 } do
		for s = -1, 1, 2 do
			part(m, v3(w, beam, beam), at * cf(0, y, s * (d - beam) / 2), dark, Mat.Wood)
			part(m, v3(beam, beam, d), at * cf(s * (w - beam) / 2, y, 0), dark, Mat.Wood)
		end
	end
	local long = math.sqrt((w - beam) ^ 2 + (h - beam) ^ 2)
	for s = -1, 1, 2 do
		part(
			m,
			v3(long, beam * 0.9, beam * 0.6),
			at * cf(0, h / 2, s * (d - beam) / 2) * CFrame.Angles(0, 0, math.atan2(h - beam, w - beam)),
			dark,
			Mat.Wood
		)
	end
	m.Parent = parent
	return m
end

function Crate.new(parent: Instance, origin: Vector3, block: any): Crate
	local folder = Instance.new("Folder")
	folder.Name = "Block"
	local at = origin + v3(block.x, 0, block.z)
	local face = cf(at) * CFrame.lookAt(Vector3.zero, v3(block.nx, 0, block.nz)).Rotation
	local box = Crate.box(folder, face, Crate.size)
	local wall = part(folder, v3(Crate.size.X + 1, 11, Crate.size.Z), face * cf(0, 5.5, 0), rgb(0, 0, 0), nil, true)
	wall.Transparency = 1
	wall.CanQuery = false
	wall.CastShadow = false
	folder.Parent = parent
	return setmetatable({
		folder = folder,
		at = at,
		box = box,
		wall = wall,
		arm = {},
		t = nil,
		up = false,
		done = false,
		on = function() end,
	}, Crate) :: any
end

-- The arm of whoever looks in, straight down: hand, then forearm, then as much upper arm as it takes to leave the house.
local function armOf(giant: any, into: Instance): { Piece }
	local list: { Piece } = {}
	local y = 0
	for _, a in { { "RightHand", 1 }, { "RightLowerArm", 1.15 }, { "RightUpperArm", 3.4 } } :: { any } do
		local from = giant.model:FindFirstChild(a[1])
		if from and from:IsA("BasePart") then
			local p = from:Clone()
			for _, c in p:GetChildren() do
				if not c:IsA("SurfaceAppearance") and not c:IsA("SpecialMesh") then
					c:Destroy()
				end
			end
			local s = 0.42
			p.Size = from.Size * s * v3(1, a[2], 1)
			p.Anchored = true
			p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
			p.Parent = into
			table.insert(list, { part = p, at = cf(0, y + p.Size.Y / 2, 0) })
			y += p.Size.Y * 0.86
		end
	end
	return list
end

function Crate.lift(self: Crate, giant: any?)
	if self.t then
		return
	end
	self.t = 0
	if giant then
		self.arm = armOf(giant, self.folder)
	end
end

function Crate.step(self: Crate, dt: number)
	local t = self.t
	if not t or self.done then
		return
	end
	local before = t
	t += dt
	self.t = t
	local grab = WAIT + DOWN
	local y = HIGH
	if t < grab then
		local k = math.clamp((t - WAIT) / DOWN, 0, 1)
		y = HIGH * (1 - k) ^ 2
	elseif t < grab + HOLD then
		y = 0
	else
		local k = math.clamp((t - grab - HOLD) / UP, 0, 1)
		y = HIGH * k * k
		if k == 1 then
			self.done = true
			self.up = true
			self.folder:Destroy()
			return
		end
	end
	if before < grab and t >= grab then
		self.on("grab")
	end
	if t > grab + HOLD + 0.3 and not self.up then
		self.up = true
		self.wall:Destroy()
	end
	local base = cf(self.at)
	for _, p in self.arm do
		p.part.CFrame = base * cf(0, TALL - 1.1 + y, 0) * p.at
	end
	if t >= grab + HOLD then
		self.box:PivotTo(self.box:GetPivot().Rotation + self.at + v3(0, TALL / 2 + y, 0))
	end
end

function Crate.destroy(self: Crate)
	self.done = true
	self.folder:Destroy()
end

return Crate
