--!strict
-- What the beast eats: mossbucks that carry a garden on their backs, bristleboars that carry a grudge.
local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)

local v3 = Vector3.new
local hex = Color3.fromHex
local pi, sin, exp = math.pi, math.sin, math.exp

local BONE, DARK = hex("EADFC8"), hex("2A2220")

local Wildlife = {}
Wildlife.__index = Wildlife

type Kind = { hip: number, reach: number, legs: { Vector3 }, head: Vector3, tip: Color3 }
local Kinds: { [string]: Kind } = {
	Mossbuck = {
		hip = 2.6,
		reach = 5,
		legs = { v3(-0.5, 0, -1.25), v3(0.5, 0, -1.25), v3(-0.5, 0, 1.3), v3(0.5, 0, 1.3) },
		head = v3(0, 1.5, -2.0),
		tip = hex("6FF0C0"),
	},
	Bristleboar = {
		hip = 1.7,
		reach = 4,
		legs = { v3(-0.85, 0, -1.2), v3(0.85, 0, -1.2), v3(-0.75, 0, 1.4), v3(0.75, 0, 1.4) },
		head = v3(0, 0.25, -2.1),
		tip = hex("FF9A4A"),
	},
}

local function spike(b: Mesh.Builder, path: { Vector3 }, r: number, c0: Color3, c1: Color3)
	b:tube(path, function(t: number): number
		return r * (1 - t) + 0.01
	end, 6, { c0, c0:Lerp(c1, 0.5), c1 })
end

local function body(kind: string): MeshPart?
	local b = Mesh.new()
	if kind == "Mossbuck" then
		local hide, moss = hex("A9784A"), hex("3F8A5A")
		b:loft({
			Mesh.ring(CFrame.new(0, 1.35, -2.0), 0.5, 0.62, 14),
			Mesh.ring(CFrame.new(0, 0.95, -1.75), 0.72, 0.95, 14),
			Mesh.ring(CFrame.new(0, 0.42, -1.3), 1.2, 1.55, 14),
			Mesh.ring(CFrame.new(0, 0.25, -0.4), 1.36, 1.55, 14),
			Mesh.ring(CFrame.new(0, 0.28, 0.6), 1.2, 1.3, 14),
			Mesh.ring(CFrame.new(0, 0.34, 1.35), 1.25, 1.35, 14),
			Mesh.ring(CFrame.new(0, 0.5, 1.95), 0.6, 0.7, 14),
		}, hide)
		b:paint(function(p: Vector3, c: Color3): Color3
			if p.Y > 0.72 then
				return moss
			end
			return if p.Y < -0.2 then c:Lerp(BONE, 0.55) else c
		end)
		for i = 0, 13 do
			local z = -1.5 + i * 0.25
			b:blob(
				v3(0.7, 0.34, 0.6),
				1,
				CFrame.new(math.noise(i, 0.5) * 1.1, 1.05 + math.noise(i * 2, 3) * 0.2, z),
				moss:Lerp(hex("7CC46A"), (i % 3) * 0.3),
				Mesh.rough(0.25, 2, i)
			)
		end
		for i, m in { { 0.25, -0.5, 0.34 }, { -0.3, 0.3, 0.26 }, { 0.1, 1.0, 0.3 } } do
			b:tube({ v3(m[1], 1.1, m[2]), v3(m[1] * 1.2, 1.5, m[2]) }, 0.06, 6, BONE)
			b:lathe({
				Vector2.new(0.03, -0.02),
				Vector2.new(m[3], -0.05),
				Vector2.new(m[3] * 0.7, 0.14),
				Vector2.new(0.01, 0.22),
			}, 10, CFrame.new(m[1] * 1.2, 1.52, m[2]) * CFrame.Angles(0.1, i, 0.1), hex("6FF0C0"))
		end
		b:blob(v3(0.34, 0.5, 0.5), 1, CFrame.new(0, 0.7, 2.1), BONE)
	else
		local hide = hex("6B4636")
		b:loft({
			Mesh.ring(CFrame.new(0, 0.2, -2.0), 1.1, 1.2, 14),
			Mesh.ring(CFrame.new(0, 0.5, -1.2), 2.0, 2.3, 14),
			Mesh.ring(CFrame.new(0, 0.52, -0.3), 2.2, 2.4, 14),
			Mesh.ring(CFrame.new(0, 0.3, 0.8), 1.8, 1.9, 14),
			Mesh.ring(CFrame.new(0, 0.2, 1.6), 1.5, 1.5, 14),
			Mesh.ring(CFrame.new(0, 0.2, 2.1), 0.5, 0.6, 14),
		}, hide)
		for i = 0, 26 do
			local z = -1.5 + (i // 3) * 0.36
			local side = (i % 3) - 1
			local y = 1.55 - math.abs(side) * 0.35 - math.max(0, z) * 0.32
			spike(
				b,
				{ v3(side * 0.6, y - 0.2, z), v3(side * 0.85, y + 0.5, z + 0.35), v3(side * 0.95, y + 0.85, z + 1.0) },
				0.12,
				DARK,
				hex("FFB26A")
			)
		end
		spike(b, { v3(0, 0.5, 2.0), v3(0.1, 0.3, 2.5), v3(0.3, 0.6, 2.7) }, 0.08, hide, DARK)
	end
	b:shade({ low = 0.7, high = 1.15, under = 0.3 })
	return b:build({ material = Enum.Material.Leather, uv = 3, smooth = 50, name = "Body" })
end

local function head(kind: string): MeshPart?
	local b = Mesh.new()
	if kind == "Mossbuck" then
		local hide = hex("B98654")
		b:loft({
			Mesh.ring(CFrame.new(0, 0, 0.35), 0.5, 0.6, 12),
			Mesh.ring(CFrame.new(0, 0.12, 0), 0.72, 0.78, 12),
			Mesh.ring(CFrame.new(0, 0.02, -0.5), 0.52, 0.52, 12),
			Mesh.ring(CFrame.new(0, -0.1, -1.0), 0.36, 0.34, 12),
			Mesh.ring(CFrame.new(0, -0.1, -1.15), 0.2, 0.2, 12),
		}, { hide, hide, hide, BONE, DARK })
		for side = -1, 1, 2 do
			b:blob(v3(0.12, 0.18, 0.2), 1, CFrame.new(side * 0.34, 0.2, -0.22), DARK)
			spike(
				b,
				{ v3(side * 0.3, 0.3, 0.15), v3(side * 0.75, 0.42, 0.3), v3(side * 1.05, 0.3, 0.4) },
				0.17,
				hide,
				BONE
			)
			local main = Mesh.curve({
				v3(side * 0.2, 0.42, 0),
				v3(side * 0.55, 1.1, 0.35),
				v3(side * 1.05, 1.7, 0.2),
				v3(side * 1.0, 2.5, -0.25),
			}, 4)
			spike(b, main, 0.11, BONE, hex("6FF0C0"))
			spike(
				b,
				{ v3(side * 0.6, 1.15, 0.35), v3(side * 0.62, 1.6, -0.1), v3(side * 0.6, 1.95, -0.3) },
				0.07,
				BONE,
				hex("6FF0C0")
			)
			spike(
				b,
				{ v3(side * 1.02, 1.7, 0.2), v3(side * 1.5, 2.0, 0.2), v3(side * 1.7, 2.45, 0.05) },
				0.07,
				BONE,
				hex("6FF0C0")
			)
		end
	else
		local hide = hex("7E5542")
		b:loft({
			Mesh.ring(CFrame.new(0, 0, 0.4), 1.2, 1.2, 12),
			Mesh.ring(CFrame.new(0, -0.02, -0.2), 1.15, 1.1, 12),
			Mesh.ring(CFrame.new(0, -0.25, -0.9), 0.72, 0.7, 12),
			Mesh.ring(CFrame.new(0, -0.32, -1.4), 0.62, 0.55, 12),
			Mesh.ring(CFrame.new(0, -0.32, -1.46), 0.4, 0.34, 12),
		}, { hide, hide, hide, hex("C98A72"), hex("8A5548") })
		for side = -1, 1, 2 do
			b:blob(v3(0.14, 0.12, 0.2), 1, CFrame.new(side * 0.46, 0.18, -0.5), hex("FFB040"))
			spike(
				b,
				Mesh.curve({ v3(side * 0.3, -0.45, -1.1), v3(side * 0.62, -0.3, -1.4), v3(side * 0.6, 0.25, -1.55) }, 4),
				0.13,
				BONE,
				BONE
			)
			spike(
				b,
				{ v3(side * 0.45, 0.4, 0.1), v3(side * 0.7, 0.85, 0.15), v3(side * 0.72, 1.1, 0.35) },
				0.2,
				hide,
				DARK
			)
		end
	end
	b:shade({ low = 0.75, high = 1.15, under = 0.3 })
	return b:build({ material = Enum.Material.Leather, uv = 2.5, smooth = 45, name = "Head" })
end

local function leg(kind: string): MeshPart?
	local b = Mesh.new()
	if kind == "Mossbuck" then
		b:tube(
			Mesh.curve({ v3(0, 0.4, 0), v3(0, -0.5, 0.12), v3(0, -1.3, -0.08), v3(0, -2.35, 0) }, 3),
			function(t: number): number
				return 0.34 * (1 - t) ^ 1.4 + 0.12
			end,
			9,
			{ hex("A9784A"), hex("8A5E3C"), hex("5A3E2E") }
		)
		b:blob(v3(0.34, 0.36, 0.44), 1, CFrame.new(0, -2.42, -0.06), DARK)
	else
		b:tube({ v3(0, 0.3, 0), v3(0, -0.6, 0.05), v3(0, -1.4, 0) }, function(t: number): number
			return 0.42 * (1 - t) + 0.2
		end, 9, { hex("6B4636"), hex("5A3A2E"), DARK })
		b:blob(v3(0.5, 0.36, 0.56), 1, CFrame.new(0, -1.5, -0.06), DARK)
	end
	b:shade({ low = 0.75, high = 1.1 })
	return b:build({ material = Enum.Material.Leather, uv = 2.5, smooth = 50, name = "Leg" })
end

local cache: { [string]: any } = {}
local sculpting = false
function Wildlife.sculpt(calm: boolean?)
	if sculpting then
		while sculpting do
			task.wait()
		end
		return
	end
	sculpting = true
	for kind in Kinds do
		if cache[kind] then
			continue
		end
		if calm then
			local set: { [string]: MeshPart? } = {}
			set.body = body(kind)
			task.wait()
			set.head = head(kind)
			task.wait()
			set.leg = leg(kind)
			task.wait()
			cache[kind] = set
		else
			cache[kind] = Mesh.all({
				body = function()
					return body(kind)
				end,
				head = function()
					return head(kind)
				end,
				leg = function()
					return leg(kind)
				end,
			} :: { [string]: () -> MeshPart? })
		end
	end
	sculpting = false
end

function Wildlife.template(kind: string): any
	return cache[kind]
end

function Wildlife.new(kind: string, parent: Instance)
	local set = cache[kind]
	local self = setmetatable({}, Wildlife)
	local model = Instance.new("Model")
	model.Name = kind
	self.model = model
	self.kind = Kinds[kind]
	self.time = math.random() * 9
	self.phase = math.random()
	self.speed = 0
	self.dead = 0
	self.kick = 0
	self.graze = 0
	self.chest = Vector3.zero
	self.pieces = {} :: { { part: MeshPart, offset: CFrame } }
	local function add(template: MeshPart?)
		if not template then
			return
		end
		local part = template:Clone()
		part.Anchored = true
		part.CanCollide = false
		part.CanQuery = false
		part.CanTouch = false
		part.CastShadow = false
		part.Parent = model
		table.insert(
			self.pieces,
			{ part = part, offset = CFrame.new((template:GetAttribute("Offset") :: Vector3?) or Vector3.zero) }
		)
	end
	if set then
		add(set.body)
		add(set.head)
		for _ = 1, 4 do
			add(set.leg)
		end
	end
	local rim = Instance.new("Highlight")
	rim.FillTransparency = 1
	rim.FillColor = hex("FF7A4A")
	rim.OutlineColor = Kinds[kind].tip
	rim.OutlineTransparency = 0.4
	rim.DepthMode = Enum.HighlightDepthMode.Occluded
	rim.Parent = model
	self.rim = rim
	model.Parent = parent
	return self
end

export type Wildlife = typeof(Wildlife.new("", workspace))

function Wildlife.hurt(self: Wildlife)
	self.kick = 1
end

-- pos is on the ground; speed in studs per second.
function Wildlife.step(
	self: Wildlife,
	dt: number,
	pos: Vector3,
	yaw: number,
	speed: number,
	dead: boolean,
	parts: { BasePart },
	cfs: { CFrame }
)
	self.time += dt
	self.speed += (speed - self.speed) * (1 - exp(-dt * 8))
	self.dead += ((if dead then 1 else 0) - self.dead) * (1 - exp(-dt * 7))
	self.kick = math.max(0, self.kick - dt * 3)
	local kind = self.kind
	local run = math.clamp(self.speed / 14, 0, 1)
	self.phase = (self.phase + self.speed * dt / (kind.reach + run * 3)) % 1
	local ph = self.phase * 2 * pi
	local resting = run < 0.05 and not dead
	self.graze += ((if resting and sin(self.time * 0.35) > 0 then 1 else 0) - self.graze) * (1 - exp(-dt * 2.5))
	local d = self.dead
	local hop = math.abs(sin(ph)) * 0.55 * run
	local base = CFrame.new(pos + v3(0, kind.hip * (1 - d * 0.62) + hop + self.kick * 0.6, 0))
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(sin(ph + 0.6) * 0.13 * run, 0, d * 1.45 + sin(self.time * 40) * self.kick * 0.1)
	self.chest = base.Position
	local list = self.pieces
	if #list < 6 then
		return
	end
	local function put(i: number, cf: CFrame)
		table.insert(parts, list[i].part)
		table.insert(cfs, cf * list[i].offset)
	end
	put(1, base * CFrame.new(0, sin(self.time * 2) * 0.03, 0))
	local nod = -sin(ph + 0.4) * 0.16 * run - self.graze * 0.95 + sin(self.time * 1.7) * 0.05 + d * 0.5
	put(2, base * CFrame.new(kind.head) * CFrame.Angles(nod, sin(self.time * 0.6) * 0.3 * (1 - run) * (1 - d), 0))
	for i, at in kind.legs do
		-- A gallop: the front pair leads the back pair.
		local lead = if i <= 2 then 0 else 2.4
		local pair = if i % 2 == 0 then 0.5 else 0
		local swing = sin(ph + lead + pair) * 0.85 * run - d * (if i <= 2 then -0.4 else 0.4)
		put(2 + i, base * CFrame.new(at) * CFrame.Angles(swing, 0, d * (if i % 2 == 0 then 0.2 else -0.2)))
	end
	self.rim.FillTransparency = 1 - self.kick * 0.6
end

function Wildlife.destroy(self: Wildlife)
	self.model:Destroy()
end

return Wildlife
