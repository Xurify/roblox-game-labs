--!strict
-- The small things of a night: the yarn on the floor, loose buttons, treasure, and the gate of knitting needles with
-- its lever and the thread between them.
--   Things.load()                                   carve (yields)
--   Things.yarn(parent, origin, route, color, height, dark)     the only guide: from the doorstep to the person
--   local l = Things.loot(parent, origin, plan, height)         buttons and treasure
--     l:take(what, id, to?)   "button" or "treasure": hops up and flies to `to` (a function giving a world place)
--     l:back(what?, id?)  l:reset()  l:step(now)  l:destroy()
--   local g = Things.gate(parent, origin, plan, height)         nil if the night has no gate
--     g:pull()                the lever goes down and a bead of light runs along the thread
--     g:open(till, now)       jumps up in 0.4 s, then sinks the whole time and is shut at `till`
--     g:step(now, me)         me = your place in the WORLD; it never closes on you
--     g.at (world), g.up (0 shut, 1 open)
local TweenService = game:GetService("TweenService")
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Make = require(script.Parent.Make)

local Things = {}
local part = Make.part
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi, rgb, Mat = math.pi, Color3.fromRGB, Enum.Material
local WHITE = Color3.new(1, 1, 1)
local GOLD, SHADE, LIGHT = rgb(255, 201, 74), rgb(185, 116, 28), rgb(255, 233, 166)
Things.gold = GOLD
local FACE = { [0] = v3(0, 0, 1), [1] = v3(1, 0, 0), [2] = v3(0, 0, -1), [3] = v3(-1, 0, 0) }
type Height = (number, number) -> number

local made: { [string]: MeshPart } = {}
Things.made = made
function Things.load()
	made = Mesh.all({
		-- lies flat, y up, 1 stud across
		button = function()
			local b = Mesh.new()
			b:lathe({
				v2(0.0005, 0.05),
				v2(0.3, 0.05),
				v2(0.36, 0.1),
				v2(0.45, 0.11),
				v2(0.5, 0.05),
				v2(0.5, -0.05),
				v2(0.42, -0.1),
				v2(0.0005, -0.1),
			}, 22, nil, WHITE)
			for i = 0, 3 do
				local a = i * pi / 2 + pi / 4
				b:lathe(
					{ v2(0.0005, 0.062), v2(0.062, 0.062), v2(0.075, 0.052) },
					8,
					cf(math.cos(a) * 0.13, 0, math.sin(a) * 0.13),
					rgb(120, 76, 30)
				)
			end
			return b:build({ smooth = 35, material = Mat.SmoothPlastic, name = "Button" })
		end,
		ring = function()
			local b = Mesh.new()
			local hoop = {}
			for i = 0, 24 do
				local a = i / 24 * 2 * pi
				table.insert(hoop, v3(math.cos(a) * 0.62, math.sin(a) * 0.62, 0))
			end
			b:tube(hoop, 0.12, 8, GOLD)
			b:lathe({ v2(0.14, 0.62), v2(0.3, 0.86) }, 8, nil, SHADE)
			b:lathe({ v2(0.3, 0.84), v2(0.4, 1.0), v2(0.26, 1.16), v2(0.0005, 1.18) }, 8, nil, rgb(150, 220, 255))
			return b:build({ smooth = 30, material = Mat.SmoothPlastic, name = "Ring", reflectance = 0.1 })
		end,
		thimble = function()
			local b = Mesh.new()
			b:lathe({
				v2(0.62, -0.7),
				v2(0.64, -0.6),
				v2(0.56, -0.52),
				v2(0.5, 0.2),
				v2(0.4, 0.55),
				v2(0.2, 0.7),
				v2(0.0005, 0.72),
			}, 20, nil, GOLD)
			for r = 0, 3 do
				for i = 0, 11 do
					local a = (i + r % 2 / 2) / 12 * 2 * pi
					local y = -0.28 + r * 0.22
					local w = 0.53 - math.max(0, y) * 0.16
					b:blob(Vector3.one * 0.09, 1, cf(math.cos(a) * w, y, math.sin(a) * w), SHADE)
				end
			end
			return b:build({ smooth = 40, material = Mat.SmoothPlastic, name = "Thimble", reflectance = 0.1 })
		end,
		locket = function()
			local b = Mesh.new()
			local heart = {}
			for i = 0, 27 do
				local a = i / 28 * 2 * pi
				local x = 16 * math.sin(a) ^ 3
				local y = 13 * math.cos(a) - 5 * math.cos(2 * a) - 2 * math.cos(3 * a) - math.cos(4 * a)
				table.insert(heart, 1, v2(x / 24, y / 24))
			end
			b:extrude(heart, 0.34, 0.12, nil, GOLD)
			local small = {}
			for i, p in heart do
				small[i] = p * 0.55
			end
			b:extrude(small, 0.44, 0.06, nil, LIGHT)
			local hoop = {}
			for i = 0, 12 do
				local a = i / 12 * 2 * pi
				table.insert(hoop, v3(math.cos(a) * 0.14, 0.5 + math.sin(a) * 0.14, 0))
			end
			b:tube(hoop, 0.045, 6, SHADE)
			return b:build({ smooth = 35, material = Mat.SmoothPlastic, name = "Locket", reflectance = 0.1 })
		end,
		-- hangs from its head, 10 long
		needle = function()
			local b = Mesh.new()
			b:lathe({
				v2(0.0005, -10),
				v2(0.08, -9.7),
				v2(0.2, -9.1),
				v2(0.21, -0.5),
				v2(0.2, -0.4),
			}, 12, nil, rgb(222, 208, 236))
			b:lathe({
				v2(0.2, -0.5),
				v2(0.42, -0.42),
				v2(0.46, -0.2),
				v2(0.4, 0.12),
				v2(0.2, 0.3),
				v2(0.0005, 0.34),
			}, 16, nil, GOLD)
			b:shade({ low = 0.9, high = 1.05, grain = 0.02, under = 0.2 })
			return b:build({ smooth = 45, material = Mat.SmoothPlastic, name = "Needle", reflectance = 0.06 })
		end,
		lever = function()
			local b = Mesh.new()
			b:box(v3(1.5, 3, 0.34), 0.12, cf(0, 0, -0.17), rgb(120, 78, 52))
			b:box(v3(0.42, 2.2, 0.12), 0.05, cf(0, 0, -0.36), rgb(40, 30, 44))
			for s = -1, 1, 2 do
				b:blob(Vector3.one * 0.2, 1, cf(0, s * 1.3, -0.36), SHADE)
			end
			b:shade({ low = 0.8, high = 1.06, grain = 0.06 })
			return b:build({ smooth = 35, material = Mat.Wood, name = "LeverPlate" })
		end,
		-- turns about its foot, points out of the wall (-z)
		handle = function()
			local b = Mesh.new()
			b:tube({ v3(0, 0, 0), v3(0, 0, -1.5) }, 0.12, 10, rgb(226, 172, 70))
			b:blob(Vector3.one * 0.72, 2, cf(0, 0, -1.7), GOLD)
			return b:build({ smooth = 50, material = Mat.SmoothPlastic, name = "Handle", reflectance = 0.08 })
		end,
	})
	Things.made = made
end

local function put(name: string, into: Instance, at: CFrame, k: number?, color: Color3?): BasePart
	local t = made[name]
	if t then
		local p = Mesh.place(t, at, into, k)
		if color then
			p.Color = color
		end
		return p
	end
	local p = part(into, Vector3.one * (k or 1), at, color or GOLD)
	return p
end

local function moveTo(p: BasePart, at: CFrame, k: number?)
	p.CFrame = at * cf(((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * (k or 1))
end

-- ---------------------------------------------------------------- yarn
type Bitten = { part: BasePart, x: number, z: number, k: number }
local Yarn = {}
Yarn.__index = Yarn
export type Yarn = typeof(setmetatable({} :: { folder: Folder, bits: { Bitten }, long: number }, Yarn))

-- Fades the yarn within about 4 studs of the red prints (lit = Prints.lit), so that it never leads you into a doll.
-- on = false brings all of it back. Call it about ten times a second.
function Yarn.shy(self: Yarn, lit: { [any]: boolean }, on: boolean)
	local red: { [number]: boolean } = {}
	if on then
		-- squares of 2 studs around every red print
		for p in lit do
			local cx, cz = p.x // 2, p.z // 2
			for i = -2, 2 do
				for j = -2, 2 do
					if i * i + j * j < 7 then
						red[(cx + i) * 4096 + cz + j] = true
					end
				end
			end
		end
	end
	for _, b in self.bits do
		local want = if red[(b.x // 2) * 4096 + b.z // 2] then 1 else 0
		if b.k ~= want then
			-- gone in a fifth of a second, back in half a second
			b.k = if want == 1 then math.min(1, b.k + 0.5) else math.max(0, b.k - 0.2)
			b.part.Transparency = b.k
		end
	end
end

function Things.yarn(
	parent: Instance,
	origin: Vector3,
	route: { { x: number, z: number } },
	color: Color3,
	height: Height,
	dark: boolean
): Yarn
	local into = Instance.new("Folder")
	into.Name = "Yarn"
	local bits: { Bitten } = {}
	-- round the corners first, then let it wander a little, the way a dropped thread does
	local pts: { Vector3 } = {}
	for i, p in route do
		local here = v3(p.x, 0, p.z)
		local before, after = route[i - 1], route[i + 1]
		if before and after then
			local a, b = v3(before.x, 0, before.z), v3(after.x, 0, after.z)
			local ra, rb = math.min(3.4, (a - here).Magnitude * 0.45), math.min(3.4, (b - here).Magnitude * 0.45)
			local from = if ra > 0.05 then here + (a - here).Unit * ra else here
			local to = if rb > 0.05 then here + (b - here).Unit * rb else here
			for k = 0, 4 do
				local t = k / 4
				table.insert(pts, from:Lerp(here, t):Lerp(here:Lerp(to, t), t))
			end
		else
			table.insert(pts, here)
		end
	end
	local fine: { Vector3 } = {}
	local walked = 0
	for i = 1, #pts - 1 do
		local a, b = pts[i], pts[i + 1]
		local d = b - a
		if d.Magnitude < 0.02 then
			continue
		end
		local n = math.max(1, math.round(d.Magnitude / 1.5))
		local side = v3(-d.Z, 0, d.X).Unit
		for k = 0, n - 1 do
			local s = walked + d.Magnitude * k / n
			local p = a + d * (k / n) + side * (math.sin(s * 0.42) * 0.42 + math.sin(s * 0.17 + 2) * 0.3)
			table.insert(fine, v3(p.X, height(p.X, p.Z) + 0.09, p.Z))
		end
		walked += d.Magnitude
	end
	table.insert(fine, pts[#pts] + v3(0, 0.1, 0))
	for i = 1, #fine - 1 do
		local a, b = origin + fine[i], origin + fine[i + 1]
		local d = b - a
		if d.Magnitude > 0.05 then
			-- glows a little, so that it leads the way through dark rooms too; light and deep pieces look twisted
			local top = math.max(color.R, color.G, color.B, 0.1)
			local k = (if dark then 0.48 else 0.57) * (if i % 2 == 0 then 0.86 else 1) / top
			local p = part(
				into,
				v3(d.Magnitude + 0.12, 0.27, 0.27),
				CFrame.lookAt((a + b) / 2, b) * ang(0, pi / 2, 0),
				Color3.new(color.R * k, color.G * k, color.B * k),
				Mat.Neon
			)
			p.Shape = Enum.PartType.Cylinder
			p.CastShadow = false
			local mid = (fine[i] + fine[i + 1]) / 2
			table.insert(bits, { part = p, x = mid.X, z = mid.Z, k = 0 })
		end
		if i % 60 == 0 then
			Make.pace()
		end
	end
	into.Parent = parent
	return setmetatable({ folder = into, bits = bits, long = walked }, Yarn)
end

-- ---------------------------------------------------------------- buttons and treasure
export type Bit = { what: string, id: number, part: BasePart, at: Vector3, gone: boolean, k: number }
local Loot = {}
Loot.__index = Loot
export type Loot = typeof(setmetatable({} :: { folder: Folder, bits: { Bit } }, Loot))

function Things.loot(parent: Instance, origin: Vector3, plan: any, height: Height): Loot
	local folder = Instance.new("Folder")
	folder.Name = "Loot"
	local self: Loot = setmetatable({ folder = folder, bits = {} :: { Bit } }, Loot)
	for _, b in plan.buttons do
		local at = origin + v3(b.x, height(b.x, b.z) + 0.75, b.z)
		local p = put("button", folder, cf(at), 0.95, GOLD)
		table.insert(self.bits, { what = "button", id = b.id, part = p, at = at, gone = false, k = 0.95 })
	end
	for _, t in plan.treasures do
		local at = origin + v3(t.x, height(t.x, t.z) + 2.3, t.z)
		-- on a cushion, in its own light
		local foot = part(folder, v3(1.5, 1.1, 1.5), cf(at - v3(0, 1.75, 0)), rgb(120, 78, 52), Mat.Wood)
		foot.Shape = Enum.PartType.Cylinder
		foot.Size = v3(1.1, 1.5, 1.5)
		foot.CFrame *= ang(0, 0, pi / 2)
		local cushion = part(folder, v3(1.7, 0.5, 1.7), cf(at - v3(0, 1.05, 0)), rgb(58, 72, 150), Mat.Fabric)
		local round = Instance.new("SpecialMesh")
		round.MeshType = Enum.MeshType.Sphere
		round.Parent = cushion
		local p = put(t.what, folder, cf(at), 0.8)
		local l = Instance.new("PointLight")
		l.Color = LIGHT
		l.Range = 11
		l.Brightness = 0.9
		l.Parent = p
		table.insert(self.bits, { what = "treasure", id = t.id, part = p, at = at, gone = false, k = 0.8 })
	end
	folder.Parent = parent
	return self
end

function Loot.step(self: Loot, now: number)
	for i, b in self.bits do
		if not b.gone then
			local hover = math.sin(now * 2.2 + i) * 0.1
			local turn = ang(0, now * 1.6 + i, 0)
			if b.what == "button" then
				moveTo(b.part, cf(b.at + v3(0, hover, 0)) * turn * ang(pi / 2 - 0.25, 0, 0), b.k)
			else
				moveTo(b.part, cf(b.at + v3(0, hover, 0)) * turn, b.k)
			end
		end
	end
end

function Loot.take(self: Loot, what: string, id: number, to: (() -> Vector3)?)
	local toward: () -> Vector3 = to or function()
		return Vector3.zero
	end
	for _, b in self.bits do
		if b.what == what and b.id == id and not b.gone then
			b.gone = true
			local fly = b.part:Clone()
			fly.Parent = self.folder
			b.part.Transparency = 1
			local l = b.part:FindFirstChildOfClass("PointLight")
			if l then
				l.Enabled = false
			end
			task.spawn(function()
				local from, size, t0 = fly.Position, fly.Size, os.clock()
				while fly.Parent do
					local k = (os.clock() - t0) / 0.34
					if k >= 1 then
						break
					end
					local goal = from + v3(0, 3, 0)
					if to then
						goal = toward()
					end
					fly.CFrame = cf(from:Lerp(goal, k * k) + v3(0, math.sin(k * pi) * 1.1, 0)) * ang(k * 9, k * 7, 0)
					fly.Size = size * (1 - 0.65 * k)
					task.wait()
				end
				fly:Destroy()
			end)
		end
	end
end

-- Lies there again. Without an id: all of them.
function Loot.back(self: Loot, what: string?, id: number?)
	for _, b in self.bits do
		if (not what or b.what == what) and (not id or b.id == id) then
			b.gone = false
			b.part.Transparency = 0
			local l = b.part:FindFirstChildOfClass("PointLight")
			if l then
				l.Enabled = true
			end
		end
	end
end
function Loot.reset(self: Loot)
	self:back()
end
function Loot.destroy(self: Loot)
	self.folder:Destroy()
end

-- ---------------------------------------------------------------- the gate
-- A brass plate with a key in it. The key turns a quarter and creeps back: so long the lock stays turned.
type Lock = { key: { { part: BasePart, off: CFrame } }, at: CFrame, bulb: BasePart }
local HOLD = 4 -- Config.TwinHold
local BRASS, OFF = Color3.fromRGB(176, 134, 70), Color3.fromRGB(70, 60, 58)
local function lockPlate(into: Instance, at: CFrame): Lock
	local function bar(size: Vector3, off: CFrame, c: Color3, shape: Enum.PartType?): BasePart
		local p = part(into, size, at * off, c, Mat.Metal)
		if shape then
			p.Shape = shape
		end
		return p
	end
	bar(v3(1.9, 2.8, 0.2), cf(0, 0, -0.1), Color3.fromRGB(84, 54, 40)).Material = Mat.Wood
	bar(v3(1.3, 2.1, 0.12), cf(0, 0, -0.24), BRASS)
	bar(v3(0.14, 0.8, 0.8), cf(0, 0, -0.32) * ang(0, pi / 2, 0), OFF, Enum.PartType.Cylinder)
	local key = {}
	local function piece(size: Vector3, off: CFrame, shape: Enum.PartType?)
		table.insert(key, { part = bar(size, off, GOLD, shape), off = off })
	end
	piece(v3(1.1, 0.2, 0.2), cf(0, 0, -0.85) * ang(0, pi / 2, 0), Enum.PartType.Cylinder)
	for s = -1, 1, 2 do
		piece(v3(0.18, 0.72, 0.72), cf(s * 0.36, 0, -1.45) * ang(0, pi / 2, 0), Enum.PartType.Cylinder)
	end
	piece(v3(0.5, 0.3, 0.16), cf(0, 0, -1.4))
	local bulb = part(into, Vector3.one * 0.62, at * cf(0, 1.85, -0.3), OFF, Mat.SmoothPlastic)
	bulb.Shape = Enum.PartType.Ball
	return { key = key, at = at, bulb = bulb }
end

local Gate = {}
Gate.__index = Gate
export type Gate = typeof(setmetatable(
	{} :: {
		folder: Folder,
		at: Vector3,
		frame: CFrame,
		needles: { { part: BasePart, x: number } },
		weave: { { part: BasePart, off: CFrame } },
		solid: BasePart,
		handle: BasePart?,
		leverAt: CFrame?,
		lockAt: Vector3?,
		path: { Vector3 },
		bead: BasePart?,
		from: number,
		till: number,
		up: number,
		pulled: number,
		locks: { Lock }, -- [1] the lever's place, [2] beside the gate; none when the gate has a lever
		bulbs: { BasePart }, -- over the gate: one for each
		lit: { number }, -- os.clock() until which each of them shines
		width: number,
	},
	Gate
))
local RISE = 8.3

-- Arrows on the floor along the yarn, back to the front door. They run while somebody is on your back.
--   local a = Things.arrows(parent, origin, route, height)   a:show(on)  a:step(clock, me)  a:destroy()
local Arrows = {}
Arrows.__index = Arrows
export type Arrows = typeof(setmetatable(
	{} :: { folder: Folder, list: { { a: BasePart, b: BasePart, s: number } }, on: boolean },
	Arrows
))
function Things.arrows(parent: Instance, origin: Vector3, route: { any }, height: Height): Arrows
	local into = Instance.new("Folder")
	into.Name = "WayOut"
	local list = {}
	local s, nextAt = 0, 5
	for i = 2, #route do
		local p, q = route[i - 1], route[i]
		local dx, dz = q.x - p.x, q.z - p.z
		local long = math.sqrt(dx * dx + dz * dz)
		while long > 0.01 and nextAt <= s + long do
			local k = (nextAt - s) / long
			local x, z = p.x + dx * k, p.z + dz * k
			local at = origin + v3(x, height(x, z) + 0.09, z)
			local f = CFrame.lookAt(at, at - v3(dx, 0, dz))
			local two = {}
			for side = -1, 1, 2 do
				local b = part(
					into,
					v3(0.3, 0.06, 1.5),
					f * cf(side * 0.46, side * 0.012, 0) * ang(0, side * 0.72, 0),
					GOLD,
					Mat.Neon
				)
				b.Transparency = 1
				b.CastShadow = false
				table.insert(two, b)
			end
			table.insert(list, { a = two[1], b = two[2], s = nextAt })
			nextAt += 7
		end
		s += long
	end
	into.Parent = parent
	return setmetatable({ folder = into, list = list, on = false }, Arrows) :: any
end
function Arrows.show(self: Arrows, on: boolean)
	self.on = on
end
function Arrows.step(self: Arrows, clock: number, me: Vector3?)
	for _, r in self.list do
		local t = 1
		if self.on and me and (r.a.Position - me).Magnitude < 60 then
			-- a light that runs towards the door
			local wave = ((clock * 22 + r.s) % 42) / 42
			t = 0.62 - 0.6 * math.max(0, 1 - math.abs(wave - 0.5) * 5)
		end
		if r.a.Transparency ~= t then
			r.a.Transparency, r.b.Transparency = t, t
		end
	end
end
function Arrows.destroy(self: Arrows)
	self.folder:Destroy()
end

function Things.gate(parent: Instance, origin: Vector3, plan: any, height: Height): Gate?
	local g, l = plan.gate, plan.lever
	if not g then
		return nil
	end
	local into = Instance.new("Folder")
	into.Name = "Gate"
	local at = origin + v3(g.x, height(g.x, g.z), g.z)
	local frame = CFrame.lookAt(at, at + v3(g.nx, 0, g.nz))
	local solid = part(into, v3(g.width + 1.4, 10, 0.7), frame * cf(0, 5, 0), GOLD, nil, true)
	solid.Transparency = 1
	solid.CastShadow = false
	solid.Name = "GateBlock"
	local self: Gate = setmetatable({
		folder = into,
		at = at,
		frame = frame,
		needles = {},
		weave = {},
		solid = solid,
		handle = nil :: BasePart?,
		leverAt = nil :: CFrame?,
		lockAt = nil :: Vector3?,
		path = {},
		bead = nil :: BasePart?,
		from = 0,
		till = 0,
		up = 0,
		pulled = 0,
		locks = {},
		bulbs = {},
		lit = { 0, 0 },
		width = g.width,
	}, Gate) :: any
	for i = 1, 5 do
		local x = (i - 3) * g.width / 5
		table.insert(self.needles, { part = put("needle", into, frame), x = x })
	end
	-- gold wool woven in and out, so that it reads as a fence from far away
	for row = 1, 3 do
		for i = 0, 5 do
			local x = (i - 2.5) * g.width / 5
			local s = if (i + row) % 2 == 0 then 1 else -1
			local p = part(
				into,
				v3(g.width / 5 + 0.5, 0.3, 0.3),
				frame,
				GOLD:Lerp(Color3.new(), 0.5 + (i + row) % 2 * 0.1),
				Mat.Neon
			)
			p.Shape = Enum.PartType.Cylinder
			table.insert(self.weave, { part = p, off = cf(x, row * 2 - 0.4, 0) * ang(0, s * 0.42, s * 0.05) })
		end
	end
	if l then
		local back = FACE[l.face]
		local wallAt = origin + v3(l.x, 4.1, l.z) - back * 0.12
		local lever = CFrame.lookAt(wallAt, wallAt + back)
		self.leverAt = lever
		local other = plan.lock
		if other then
			self.locks[1] = lockPlate(into, lever)
			local b2 = FACE[other.face]
			local on = origin + v3(other.x, 4.1, other.z) - b2 * 0.1
			self.locks[2] = lockPlate(into, CFrame.lookAt(on, on + b2))
			self.lockAt = on + b2 * 1.2
		else
			put("lever", into, lever)
			self.handle = put("handle", into, lever * cf(0, 0, -0.3) * ang(0.75, 0, 0))
		end
		-- over the gate, on both sides: a bulb for each lock
		for s = -1, 1, 2 do
			local n = if other then 2 else 1
			for i = 1, n do
				local p = part(
					into,
					Vector3.one * 0.7,
					frame * cf(((i - (n + 1) / 2) * 1.5) * -s, 9.75, s * 0.95),
					OFF,
					Mat.SmoothPlastic
				)
				p.Shape = Enum.PartType.Ball
				p:SetAttribute("Of", i)
				table.insert(self.bulbs, p)
			end
		end
		local glow = part(into, v3(0.2, 0.2, 0.2), lever * cf(0, 1, -2.6), GOLD)
		glow.Transparency = 1
		local lamp = Instance.new("PointLight")
		lamp.Color = LIGHT
		lamp.Range = 11
		lamp.Brightness = 0.9
		lamp.Parent = glow
		-- the thread: up the wall, along under the ceiling, down to the needles
		local top = 10.25
		local a = wallAt + back * 0.35
		local from, to = v3(a.X, origin.Y + top, a.Z), v3(at.X, origin.Y + top, at.Z) - frame.LookVector * 0.9
		local bend = if math.abs(back.X) > 0.5 then v3(from.X, from.Y, to.Z) else v3(to.X, from.Y, from.Z)
		self.path = { a + v3(0, 1.5, 0), from, bend, to, to - v3(0, 1, 0) }
		for i = 1, #self.path - 1 do
			local p, q = self.path[i], self.path[i + 1]
			local d = (q - p).Magnitude
			if d > 0.1 then
				local n = math.max(1, math.ceil(d / 60))
				for k = 1, n do
					local r = part(
						into,
						v3(d / n + 0.1, 0.2, 0.2),
						CFrame.lookAt(p:Lerp(q, (k - 0.5) / n), q) * ang(0, pi / 2, 0),
						GOLD:Lerp(Color3.new(), 0.5),
						Mat.Neon
					)
					r.Shape = Enum.PartType.Cylinder
					r.CastShadow = false
				end
			end
		end
		local bead = part(into, Vector3.one * 0.95, cf(self.path[1]), LIGHT, Mat.Neon)
		bead.Shape = Enum.PartType.Ball
		bead.Transparency = 1
		bead.CastShadow = false
		local light = Instance.new("PointLight")
		light.Color = GOLD
		light.Range = 14
		light.Brightness = 1.4
		light.Enabled = false
		light.Parent = bead
		self.bead = bead
	end
	into.Parent = parent
	self:step(0, nil)
	return self
end

-- which: 1 the lever or the first lock, 2 the second lock. hold = seconds it stays turned
function Gate.turn(self: Gate, which: number, hold: number)
	self.lit[which] = os.clock() + hold
end
function Gate.pull(self: Gate)
	self.pulled = os.clock()
	local bead = self.bead
	if not bead or #self.path < 2 then
		return
	end
	task.spawn(function()
		bead.Transparency = 0
		local light = bead:FindFirstChildOfClass("PointLight")
		if light then
			light.Enabled = true
		end
		local mine = self.pulled
		local t0 = os.clock()
		local total = 0
		for i = 1, #self.path - 1 do
			total += (self.path[i + 1] - self.path[i]).Magnitude
		end
		while self.folder.Parent and self.pulled == mine do
			local s = (os.clock() - t0) * 60
			if s >= total then
				break
			end
			for i = 1, #self.path - 1 do
				local d = (self.path[i + 1] - self.path[i]).Magnitude
				if s <= d then
					bead.CFrame = cf(self.path[i]:Lerp(self.path[i + 1], s / math.max(d, 0.01)))
					break
				end
				s -= d
			end
			task.wait()
		end
		if self.pulled == mine then
			bead.Transparency = 1
			if light then
				light.Enabled = false
			end
		end
	end)
end

function Gate.open(self: Gate, till: number, now: number)
	if till > self.till then
		self.from, self.till = now, till
	end
end

function Gate.step(self: Gate, now: number, me: Vector3?)
	local up = 0
	if now < self.till then
		local long = math.max(0.5, self.till - self.from)
		local t = now - self.from
		if t < 0.4 then
			local k = math.clamp(t / 0.4, 0, 1)
			up = math.max(self.up, 1 - (1 - k) ^ 3)
		else
			-- sinks stitch by stitch: a small stop at every row
			local k = (t - 0.4) / (long - 0.4)
			local rows = 10
			local step = math.floor(k * rows)
			local part_ = math.clamp((k * rows - step) * 1.8, 0, 1)
			up = 1 - (step + part_ * part_ * (3 - 2 * part_)) / rows
		end
	end
	local under = false
	if me then
		local p = self.frame:PointToObjectSpace(me)
		under = math.abs(p.Z) < 1.9 and math.abs(p.X) < self.width / 2 + 1.2
	end
	if under then
		up = math.max(up, if self.up > 0.62 then 0.72 else 0)
	end
	self.up = up
	local lift = up * RISE
	for i, n in self.needles do
		moveTo(n.part, self.frame * cf(n.x, 9.4 + lift - (i % 2) * 0.35, 0) * ang(0, 0, (i - 3) * 0.012))
	end
	for _, w in self.weave do
		w.part.CFrame = self.frame * cf(0, lift, 0) * w.off
	end
	local solid = up < 0.55 and not (under and self.solid.CanCollide == false)
	if self.solid.CanCollide ~= solid then
		self.solid.CanCollide = solid
	end
	local clock = os.clock()
	for i, l in self.locks do
		local left = self.lit[i] - clock
		-- a quarter turn at once, then slowly back
		local turn = if left <= 0 then 0 else math.min(1, left / 4, (HOLD - left) / 0.15)
		for _, q in l.key do
			q.part.CFrame = l.at * ang(0, 0, -turn * pi / 2) * q.off
		end
		l.bulb.Color = if left > 0 then LIGHT else OFF
		l.bulb.Material = if left > 0 then Mat.Neon else Mat.SmoothPlastic
	end
	for _, b in self.bulbs do
		local on = up > 0.03 or self.lit[b:GetAttribute("Of") :: number] > clock
		b.Color = if on then LIGHT else OFF
		b.Material = if on then Mat.Neon else Mat.SmoothPlastic
	end
	local lever, handle = self.leverAt, self.handle
	if lever and handle then
		local t = os.clock() - self.pulled
		local down = if t < 0.12 then t / 0.12 elseif t < 0.5 then 1 else math.clamp(1 - (t - 0.5) / 1.2, 0, 1)
		moveTo(handle, lever * cf(0, 0, -0.3) * ang(0.75 - 1.5 * down, 0, 0))
	end
end

function Gate.reset(self: Gate)
	self.till, self.from, self.up, self.pulled = 0, 0, 0, 0
	self.lit = { 0, 0 }
	self:step(0, nil)
end
function Gate.destroy(self: Gate)
	self.folder:Destroy()
end

function Things.pop(p: BasePart)
	local size = p.Size
	p.Size = size * 1.3
	TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Size = size }):Play()
end
Things.put, Things.moveTo = put, moveTo

return Things
