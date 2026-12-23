--!strict
-- The mousetrap: a pine board, a copper spring and a wedge of cheese.
--   Trap.load()                          carve (yields)
--   local t = Trap.new(parent, at, state)     at: CFrame on the floor, front (cheese) at -z
--     states: "lying" (waiting to be taken), "set" (armed on a print), "ghost" (where it would go), "held"
--   t:scale(k)                           for the one in your hand
--   t:place(at) / t:state(name) / t:snap() / t:step(now) / t:destroy()
--   t:snap() claps shut in 0.08 s, jumps, puffs, and is gone after 3 s
local TweenService = game:GetService("TweenService")
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Trap = {}
Trap.__index = Trap
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local PINE, COPPER = Color3.fromRGB(240, 198, 142), Color3.fromRGB(206, 122, 66)
local CHEESE, GOLD, CREAM = Color3.fromRGB(255, 197, 61), Color3.fromRGB(255, 201, 74), Color3.fromRGB(246, 232, 200)

local made: { [string]: MeshPart } = {}
export type Trap = typeof(setmetatable(
	{} :: {
		folder: Model,
		base: BasePart,
		at: CFrame,
		what: string,
		parts: { { part: BasePart, off: CFrame, bar: boolean, color: Color3, material: Enum.Material } },
		angle: NumberValue,
		hop: number,
		size: number,
		outline: SelectionBox?,
		light: PointLight,
		drawn: string,
	},
	Trap
))
local HINGE = v3(0, 0.36, 0.35)
local OPEN, SHUT = -2.75, 0.12

function Trap.load()
	made = Mesh.all({
		board = function()
			local b = Mesh.new()
			b:box(v3(2.4, 0.3, 3.3), 0.07, cf(0, 0.15, 0), PINE)
			b:box(v3(2.1, 0.05, 0.1), 0.02, cf(0, 0.31, -1.42), PINE:Lerp(COPPER, 0.5))
			b:box(v3(2.1, 0.05, 0.1), 0.02, cf(0, 0.31, 1.42), PINE:Lerp(COPPER, 0.5))
			b:shade({ low = 0.72, high = 1.05, grain = 0.07 })
			return b:build({ smooth = 30, material = Enum.Material.Wood, name = "Board", uv = 2 })
		end,
		spring = function()
			local b = Mesh.new()
			for side = -1, 1, 2 do
				local line = {}
				for i = 0, 56 do
					local a = i / 56 * 2 * math.pi * 7
					table.insert(
						line,
						v3(side * (0.2 + i / 56 * 0.75), 0.4 + math.sin(a) * 0.14, 0.35 + math.cos(a) * 0.14)
					)
				end
				b:tube(line, 0.035, 5, COPPER)
			end
			b:tube({ v3(-1.05, 0.36, 0.35), v3(1.05, 0.36, 0.35) }, 0.05, 6, COPPER:Lerp(Color3.new(1, 1, 1), 0.3))
			b:box(v3(0.7, 0.06, 0.66), 0.02, cf(0, 0.34, -0.82), COPPER)
			return b:build({ smooth = 50, material = Enum.Material.Metal, name = "Spring", reflectance = 0.1 })
		end,
		-- carved lying forward: it turns about the hinge
		bar = function()
			local b = Mesh.new()
			b:tube(
				Mesh.curve({
					v3(-0.98, 0, 0),
					v3(-1, 0, -0.9),
					v3(-0.92, 0, -1.55),
					v3(0, 0, -1.62),
					v3(0.92, 0, -1.55),
					v3(1, 0, -0.9),
					v3(0.98, 0, 0),
				}, 5),
				0.065,
				7,
				Color3.fromRGB(232, 236, 244)
			)
			return b:build({ smooth = 60, material = Enum.Material.Metal, name = "Bar", reflectance = 0.15 })
		end,
		cheese = function()
			local b = Mesh.new()
			local function wedge(x: number, z: number, y: number): number
				return b:vert(v3(x, y, z), CHEESE)
			end
			-- a slice: point to the front, high at the back
			local lo = { wedge(0, -0.95, 0), wedge(-0.46, 0.1, 0), wedge(0.46, 0.1, 0) }
			local hi = { wedge(0, -0.95, 0.26), wedge(-0.46, 0.1, 0.78), wedge(0.46, 0.1, 0.78) }
			b:tri(hi[1], hi[2], hi[3])
			b:tri(lo[1], lo[3], lo[2])
			b:quad(lo[1], lo[2], hi[2], hi[1])
			b:quad(lo[3], lo[1], hi[1], hi[3])
			b:quad(lo[2], lo[3], hi[3], hi[2])
			local dark = Color3.fromRGB(214, 140, 30)
			for _, h in
				{
					{ -0.28, 0.3, -0.3, 0.13 },
					{ 0.25, 0.36, -0.36, 0.11 },
					{ 0.36, 0.26, -0.08, 0.1 },
					{ -0.4, 0.48, -0.02, 0.09 },
					{ 0.05, 0.62, -0.14, 0.12 },
					{ -0.12, 0.45, -0.52, 0.08 },
					{ 0.12, 0.4, 0.1, 0.13 },
				}
			do
				b:blob(Vector3.one * h[4] * 2, 1, cf(h[1], h[2], h[3]), dark)
			end
			return b:build({ smooth = 12, material = Enum.Material.SmoothPlastic, name = "Cheese" })
		end,
	})
end

local function dress(self: Trap)
	local ghost = self.what == "ghost"
	for _, e in self.parts do
		e.part.Transparency = if ghost then 0.62 else 0
		e.part.Color = if ghost then CREAM:Lerp(Color3.new(), 0.3) else e.color
		e.part.Material = if ghost then Enum.Material.Neon else e.material
		e.part.CastShadow = self.what == "lying" or self.what == "set"
	end
	self.angle.Value = if self.what == "set" then OPEN elseif self.what == "snapped" then SHUT else OPEN
	if self.outline then
		self.outline.Visible = ghost
	end
	self.light.Enabled = self.what == "lying"
end

local function show(self: Trap)
	local k = self.size
	local at = self.at * cf(0, self.hop, 0)
	local function small(c: CFrame): CFrame
		return c.Rotation + c.Position * k
	end
	for _, e in self.parts do
		e.part.CFrame = at * small(if e.bar then cf(HINGE) * ang(-self.angle.Value, 0, 0) * e.off else e.off)
	end
	self.base.CFrame = at * cf(0, 0.25 * k, 0)
end

function Trap.scale(self: Trap, k: number)
	for _, e in self.parts do
		e.part.Size *= k / self.size
	end
	self.base.Size *= k / self.size
	for _, e in self.parts do
		-- wood grain does not shrink with the board
		e.part.Material = Enum.Material.SmoothPlastic
		e.part.CastShadow = false
	end
	self.size = k
	show(self)
end

function Trap.new(parent: Instance, at: CFrame, what: string): Trap
	local model = Instance.new("Model")
	model.Name = "Mousetrap"
	local base = Instance.new("Part")
	base.Size = v3(2.6, 0.5, 3.5)
	base.Transparency = 1
	base.Anchored = true
	base.CanCollide, base.CanTouch, base.CanQuery = false, false, false
	base.Parent = model
	model.PrimaryPart = base
	local angle = Instance.new("NumberValue")
	angle.Value = OPEN
	angle.Parent = model
	local light = Instance.new("PointLight")
	light.Color = GOLD
	light.Range = 7
	light.Brightness = 0.55
	light.Parent = base
	local self: Trap = setmetatable({
		folder = model,
		base = base,
		at = at,
		what = what,
		parts = {},
		angle = angle,
		hop = 0,
		size = 1,
		outline = nil :: SelectionBox?,
		light = light,
		drawn = "",
	}, Trap) :: any
	for name, t in made do
		local p = t:Clone()
		p.CanCollide = false
		p.Parent = model
		local off = cf(t:GetAttribute("Offset") :: Vector3)
		if name == "cheese" then
			off = cf(0, 0.36, -0.52) * off
		end
		table.insert(self.parts, { part = p, off = off, bar = name == "bar", color = p.Color, material = p.Material })
	end
	if #self.parts == 0 then
		base.Transparency = 0
		base.Color = PINE
		base.Material = Enum.Material.Wood
	end
	local line = Instance.new("SelectionBox")
	line.Adornee = base
	line.Color3 = GOLD
	line.LineThickness = 0.03
	line.SurfaceTransparency = 1
	line.Visible = false
	line.Parent = model
	self.outline = line
	dress(self)
	show(self)
	model.Parent = parent
	return self
end

function Trap.place(self: Trap, at: CFrame)
	self.at = at
	show(self)
end

function Trap.state(self: Trap, what: string)
	if self.what ~= what then
		self.what = what
		dress(self)
		show(self)
	end
end

-- Only a trap waiting to be taken moves: a small hop now and then.
function Trap.step(self: Trap, now: number)
	if self.what == "lying" then
		local k = (now * 0.55) % 1
		self.hop = if k < 0.16 then math.sin(k / 0.16 * math.pi) * 0.35 else 0
		self.angle.Value = OPEN + (if k < 0.2 then math.sin(k * 160) * 0.05 else 0)
		show(self)
	end
end

function Trap.snap(self: Trap)
	self.what = "snapped"
	dress(self)
	self.angle.Value = OPEN
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < 0.5 and self.folder.Parent do
			local t = os.clock() - t0
			self.angle.Value = OPEN + (SHUT - OPEN) * math.min(1, (t / 0.08) ^ 2)
			self.hop = math.max(0, math.sin(math.clamp((t - 0.06) / 0.36, 0, 1) * math.pi)) * 1.5
			show(self)
			task.wait()
		end
		self.hop, self.angle.Value = 0, SHUT
		if self.folder.Parent then
			show(self)
		end
	end)
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(Color3.fromRGB(236, 220, 190))
	e.Size = NumberSequence.new(0.8, 2.6)
	e.Transparency = NumberSequence.new(0.5, 1)
	e.Lifetime = NumberRange.new(0.3, 0.7)
	e.Speed = NumberRange.new(3, 8)
	e.SpreadAngle = v2(180, 40)
	e.Rate = 0
	e.Parent = self.base
	e:Emit(20)
	task.delay(3, function()
		for _, p in self.parts do
			TweenService:Create(p.part, TweenInfo.new(0.5), { Transparency = 1 }):Play()
		end
		task.wait(0.55)
		self:destroy()
	end)
end

function Trap.destroy(self: Trap)
	self.folder:Destroy()
end

return Trap
