--!strict
--!native
--[[ Tools: what more than one repair uses: a lantern to see by, nuts and sparks, a post at the kerb with somebody on it. ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Paints = require(script.Parent.Parent.Bus.Paints)
local Fx = require(script.Parent.Fx)

local Tools = {}
local v3, v2, cf, ang, c = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local C = Paints.colour
type B = Mesh.Builder
Tools.kit = {} :: { [string]: MeshPart }
local kit = Tools.kit

-- a lathe that stays open at both ends. Kit/Mesh closes them with a lid, and the lid hides what is behind a rim
function Tools.band(b: B, profile: { Vector2 }, sides: number, at: CFrame, color: any)
	local rings: { { Vector3 } } = {}
	for r, p in profile do
		local ring: { Vector3 } = table.create(sides, Vector3.zero)
		for i = 1, sides do
			local t = -i / sides * 2 * pi
			ring[i] = at * v3(cos(t) * p.X, p.Y, sin(t) * p.X)
		end
		rings[r] = ring
	end
	b:loft(rings, color, false, false)
end
function Tools.lantern(b: B)
	b:lathe({ v2(0, 0), v2(0.52, 0), v2(0.56, 0.12), v2(0.4, 0.26), v2(0.36, 0.34) }, 16, nil, C.coral)
	b:lathe(
		{ v2(0.4, 1.22), v2(0.5, 1.28), v2(0.34, 1.5), v2(0.18, 1.62), v2(0.16, 1.74), v2(0, 1.78) },
		16,
		nil,
		C.coral
	)
	for i = 0, 3 do
		local a = i * pi / 2 + 0.5
		b:tube({
			v3(cos(a) * 0.4, 0.24, sin(a) * 0.4),
			v3(cos(a) * 0.48, 0.76, sin(a) * 0.48),
			v3(cos(a) * 0.4, 1.28, sin(a) * 0.4),
		}, 0.035, 5, C.iron)
	end
	local loop = {}
	for i = 0, 10 do
		local a = i / 10 * pi
		loop[i + 1] = v3(cos(a) * 0.5, 1.3 + sin(a) * 0.95, sin(a) * 0.16)
	end
	b:tube(loop, 0.045, 5, C.iron)
end
-- a post at the kerb, and on it a snail in a rain cap who has seen everything
function Tools.post(b: B)
	b:tube({ v3(0, -0.4, 0), v3(0.05, 1.8, 0.02), v3(0, 3.5, 0) }, function(t)
		return 0.27 - t * 0.05
	end, 9, c(150, 108, 74))
	b:lathe({ v2(0.24, 3.4), v2(0.33, 3.46), v2(0.3, 3.62), v2(0, 3.7) }, 12, nil, c(178, 134, 92))
	for i = 1, 3 do
		b:lathe(
			{ v2(0.27, 0), v2(0.29, 0.02), v2(0.29, 0.24), v2(0.27, 0.26) },
			10,
			cf(0.03, 0.7 + i * 0.62, 0),
			if i % 2 == 1 then C.cream else C.coral
		)
	end
end
function Tools.snail(b: B)
	local skin, shell = c(206, 160, 122), c(226, 128, 74)
	b:tube({ v3(0, 0.08, -0.55), v3(0, 0.12, -0.1), v3(0, 0.14, 0.32), v3(0, 0.42, 0.56), v3(0, 0.6, 0.6) }, function(t)
		return 0.05 + 0.13 * sin(math.min(1, t * 1.9 + 0.08) * pi / 2)
	end, 9, skin)
	b:blob(v3(0.18, 0.17, 0.2), 1, cf(0, 0.62, 0.62), skin)
	for _, x in { -1, 1 } do
		b:tube({ v3(0.08 * x, 0.7, 0.68), v3(0.15 * x, 0.98, 0.78) }, 0.03, 5, skin)
		b:blob(Vector3.one * 0.085, 1, cf(0.15 * x, 1.02, 0.79), c(250, 244, 226))
		b:blob(Vector3.one * 0.045, 1, cf(0.155 * x, 1.03, 0.85), c(46, 34, 44))
	end
	-- the shell: a spiral that gets thinner towards its middle
	local path, cols = {}, {}
	for i = 0, 26 do
		local k = i / 26
		local a = k * 4.6 * pi - 0.9
		local r = 0.36 * (1 - k * 0.92)
		path[i + 1] = v3(k * 0.13, 0.52 + sin(a) * r, -0.12 - cos(a) * r)
		cols[i + 1] = shell:Lerp(c(250, 208, 138), k)
	end
	for _, side in { -1, 1 } do
		local p = {}
		for i, q in path do
			p[i] = v3(q.X * side, q.Y, q.Z)
		end
		b:tube(p, function(t)
			return 0.16 * (1 - t * 0.72)
		end, 8, cols)
	end
	-- a yellow rain hood, like everybody's
	b:lathe(
		{ v2(0.27, 0), v2(0.25, 0.06), v2(0.17, 0.1), v2(0.15, 0.2), v2(0, 0.26) },
		12,
		cf(0, 0.72, 0.58) * ang(0.1, 0, 0),
		c(248, 190, 52)
	)
end
function Tools.nut(b: B, r: number, long: number, at: CFrame?)
	local o = at or CFrame.identity
	local hex = {}
	for i = 0, 5 do
		local a = i / 6 * 2 * pi
		hex[i + 1] = v2(cos(a) * r, sin(a) * r)
	end
	b:extrude(hex, long, 0.04, o, C.brass)
	b:lathe(
		{ v2(r * 0.5, 0), v2(r * 0.42, 0.02), v2(0, 0.021) },
		10,
		o * cf(0, 0, -long / 2) * ang(-pi / 2, 0, 0),
		C.dark
	)
end

local loading, loaded = false, false
function Tools.load()
	if loading then
		while not loaded do
			task.wait()
		end
		return
	end
	loading = true
	local function make(name: string, fill: (B) -> (), smooth: number?, o: any?)
		local b = Mesh.new()
		fill(b)
		b:shade({ low = 0.78, high = 1.08, under = 0.2, grain = 0.05 })
		local opt = o or {}
		opt.smooth, opt.name = smooth or 45, name
		kit[name] = b:build(opt) :: any
	end
	make("lantern", Tools.lantern)
	local g = Mesh.new()
	g:lathe({ v2(0, 0.3), v2(0.33, 0.3), v2(0.4, 0.74), v2(0.32, 1.24), v2(0, 1.24) }, 16)
	kit.flame = g:build({ smooth = 80, name = "Flame", material = Enum.Material.Neon, color = c(168, 118, 66) }) :: any
	make("post", Tools.post)
	make("snail", Tools.snail, 60)
	make("nut", function(b)
		Tools.nut(b, 0.21, 0.22)
	end, 25, { reflectance = 0.08 })
	loaded = true
end

-- a lantern that stands on the ground and gives a warm light to work by
function Tools.light(props: any, at: CFrame, on: boolean?): any
	local body = props:add(kit.lantern, at, on)
	local flame = props:add(kit.flame, at, on)
	flame.part.CastShadow = false
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = c(255, 180, 96), 15, 0, false
	l.Parent = flame.part
	local self = { body = body, flame = flame, light = l, k = 0, t = 0 }
	function self.step(dt: number, want: number)
		self.t += dt
		self.k += (want - self.k) * math.min(1, dt * 5)
		l.Brightness = self.k * (0.85 + math.noise(self.t * 5, 1) * 0.3)
		flame.part.Color = c(60, 46, 42):Lerp(c(168, 118, 66), self.k)
	end
	return self
end
-- nobody sees it, nobody walks through it: without it one stood with one's head inside the kettle (seen in a real trip)
function Tools.fence(box: Instance, list: { { Vector3 } }): { Part }
	local parts: { Part } = {}
	for i, l in list do
		local p = Fx.part(box, l[1], CFrame.new(l[2]), Color3.new(1, 1, 1))
		p.Name, p.Transparency, p.CanCollide = "Fence", 1, true
		parts[i] = p
	end
	return parts
end
function Tools.glint(box: Instance, at: Vector3, n: number?, dir: Vector3?)
	Fx.fling(box, {
		n = n or 12,
		at = at,
		speed = { 7, 14 },
		cone = 0.8,
		dir = dir or v3(1, 0.7, 0),
		size = { 0.1, 0.24 },
		flat = v3(1, 0.3, 1),
		color = { c(236, 178, 84), c(252, 226, 160), c(208, 132, 52) },
		life = { 0.4, 0.8 },
		fall = 26,
		shape = "chip",
		spin = 12,
	})
end
function Tools.dust(box: Instance, at: Vector3, n: number?, wide: number?)
	Fx.fling(box, {
		n = n or 10,
		at = at,
		spread = v3(wide or 2, 0.2, wide or 2),
		speed = { 3, 7 },
		cone = 0.9,
		size = { 0.6, 1.3 },
		color = { c(244, 228, 208), c(226, 206, 190) },
		clear = 0.35,
		life = { 0.5, 0.9 },
		drag = 3,
		grow = 1.5,
		shape = "smoke",
	})
end
return Tools
