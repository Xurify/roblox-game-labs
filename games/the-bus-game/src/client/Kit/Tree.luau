--!strict
--!native
--[[ Tree: one way to make every trunk and every crown of the game.
  Tree.trunk(b, points, thick, sides, col, o)   a trunk along points: thick(t) is its radius. o.roots: how many run out into the
                                                ground, o.foot: how far. One side is warm and one is plum, a few broad flat
                                                strokes run along it. Never grain, that was noise from the road
  Tree.limb(b, points, from, to, col)           a branch in the same tones
  Tree.ivy(b, at, high, wide, col, long, seed)  leaves on a wall
  Tree.crown(b, lumps, o)                       a crown out of lumps { at, size, col }: a body in the colour of its shade, covered
                                                with sprigs of three broad leaves that hang over each other like tiles.
                                                o.leaf: how long a leaf is, o.thin: fewer of them (far away), o.seed
A mesh of leaves takes 9,000 triangles and no more: every corner looks its own way, and the engine counts those.
From near one reads leaves, from far one soft shape with three tones. All leaves point down and outwards: in all directions they
are a thistle, and one leaf lighter than those round it is a crumb (docs/look.md). ]]
local Leaf = require(script.Parent.Leaf)
local Mesh = require(script.Parent.Mesh)

local Tree = {}
type B = Mesh.Builder
export type Lump = { at: Vector3, size: Vector3, col: Color3? }
export type Crown = { col: Color3, leaf: number?, thin: number?, seed: number?, body: number? }
export type Trunk = { roots: number?, foot: number?, seed: number? }

local v3 = Vector3.new
local cos, sin, pi, clamp, noise, sqrt = math.cos, math.sin, math.pi, math.clamp, math.noise, math.sqrt

local PLUM, AMBER = Color3.fromRGB(116, 92, 128), Color3.fromRGB(206, 158, 118)
local SHADE = Color3.fromRGB(92, 92, 108)
local WARM = v3(-0.8, 0, -0.6) -- where the sun of the hill stands

local function times(c: Color3, k: number): Color3
	return Color3.new(math.min(1, c.R * k), math.min(1, c.G * k), math.min(1, c.B * k))
end
function Tree.bark(col: Color3, out: Vector3): Color3
	local k = out:Dot(WARM)
	return if k > 0 then col:Lerp(AMBER, k * 0.3) else col:Lerp(PLUM, -k * 0.55)
end

-- rings along a path that keep their sides: a stroke of paint must not wind round the trunk
local function frames(points: { Vector3 }): { CFrame }
	local out: { CFrame } = {}
	for i, p in points do
		local dir = (points[math.min(i + 1, #points)] - points[math.max(i - 1, 1)]).Unit
		local side = dir:Cross(if math.abs(dir.Z) > 0.95 then Vector3.xAxis else Vector3.zAxis).Unit
		out[i] = CFrame.fromMatrix(p, side, dir)
	end
	return out
end
local function bark(
	b: B,
	points: { Vector3 },
	sides: number,
	col: Color3,
	seed: number,
	away: (number, number) -> number
)
	local at = frames(points)
	local n = #points
	local function corner(i: number, k: number): Vector3
		local a = k / sides * 2 * pi
		return at[i] * (v3(cos(a), 0, sin(a)) * away(i, a))
	end
	for k = 0, sides - 1 do
		local a = (k + 0.5) / sides * 2 * pi
		for i = 1, n - 1 do
			local out = at[i]:VectorToWorldSpace(v3(cos(a), 0, sin(a)))
			-- a stroke is one side wide and several rings long
			local s = noise(k * 2.3 + seed, i * 0.33, seed * 1.7)
			local c = times(Tree.bark(col, out), if s > 0.1 then 1.13 elseif s < -0.16 then 0.87 else 1)
			local p, q = b:vert(corner(i, k), c), b:vert(corner(i, k + 1), c)
			local r, w = b:vert(corner(i + 1, k + 1), c), b:vert(corner(i + 1, k), c)
			b:quad(p, w, r, q)
		end
	end
end

function Tree.trunk(b: B, points: { Vector3 }, thick: (number) -> number, sides: number, col: Color3, o: Trunk?)
	local q: Trunk = o or {}
	local roots, foot, seed = q.roots or 5, q.foot or 1.5, q.seed or 1
	local n, low = #points, points[1].Y
	bark(b, points, sides, col, seed, function(i, a)
		local r = thick((i - 1) / (n - 1))
		-- it widens before it goes into the ground, most where a root runs out
		local flare = math.exp(-(points[i].Y - low) / (thick(0) * 1.7))
		return r
			* (1 + flare * (0.3 + foot * math.max(0, cos(a * roots + seed)) ^ 2))
			* (1 + 0.05 * sin(a * 3 + i * 0.5 + seed))
	end)
end
function Tree.limb(b: B, points: { Vector3 }, from: number, to: number, col: Color3, sides: number?)
	local n = #points
	bark(b, points, sides or 6, col, points[n].X + points[n].Z, function(i)
		return from + (to - from) * (i - 1) / (n - 1)
	end)
end

-- three broad leaves on one stem. down: where they hang, out: away from the crown
local FAN = { { 0, 1 }, { -0.85, 0.8 }, { 0.85, 0.8 } }
local function sprig(b: B, at: Vector3, out: Vector3, down: Vector3, long: number, col: Color3)
	local side = down:Cross(out)
	for i, q in FAN do
		local a, l = q[1], q[2] * long
		local way = down * cos(a) + side * sin(a)
		local over = way:Cross(out) * l * 0.36
		local from = at + out * (0.02 * i)
		local c = if i == 1 then times(col, 1.035) else col
		local p, t =
			b:vert(from - way * l * 0.1, times(c, 0.95)), b:vert(from + way * l + out * l * 0.12, times(c, 1.05))
		local e, f =
			b:vert(from + way * l * 0.34 + over + out * l * 0.08, c),
			b:vert(from + way * l * 0.34 - over + out * l * 0.08, c)
		if i > 1 then
			b:quad(p, e, t, f)
			continue
		end
		-- the one in the middle is round: that is where one looks
		local g, h =
			b:vert(from + way * l * 0.72 + over * 0.72 + out * l * 0.12, c),
			b:vert(from + way * l * 0.72 - over * 0.72 + out * l * 0.12, c)
		b:quad(p, e, g, t)
		b:quad(p, t, h, f)
	end
end

function Tree.crown(b: B, lumps: { Lump }, o: Crown)
	local seed, long, body = o.seed or 1, o.leaf or 1.1, o.body or 1
	local low: number = math.huge
	local high: number = -math.huge
	for _, l in lumps do
		low = math.min(low, l.at.Y - l.size.Y / 2)
		high = math.max(high, l.at.Y + l.size.Y / 2)
	end
	local mid, half = (low + high) / 2, (high - low) / 2
	-- how light a place is: the way it looks counts more than how high it is, or the lumps would melt into one ball
	local function tone(col: Color3, p: Vector3, d: Vector3): Color3
		local k = d.Y * 0.8 + (p.Y - mid) / half * 0.35 + d:Dot(WARM) * 0.16 - 0.06
		return Leaf.tone(col, k)
	end
	-- where two lumps meet it is darker and cooler: from far that is what tells them apart
	local function fold(p: Vector3, n: number): number
		local near: number = 9
		for m, other in lumps do
			if m ~= n then
				near = math.min(near, ((p - other.at) / (other.size / 2)).Magnitude)
			end
		end
		return clamp((near - 0.94) / 0.34, 0, 1)
	end
	for n, l in lumps do
		local col = l.col or o.col
		local r = l.size / 2
		local from = #b.p + 1
		b:blob(
			l.size * 0.94,
			body,
			CFrame.new(l.at) * CFrame.Angles(0, n + seed, 0),
			col,
			Mesh.rough(0.05, 1.7, seed + n)
		)
		for i = from, #b.p do
			local d = (b.p[i] - l.at) / r
			b.c[i] = times(tone(col, b.p[i], d.Unit), 0.9)
		end
		-- as many sprigs as cover it, whatever its size
		local area = 4 * pi * (((r.X * r.Y) ^ 1.6 + (r.X * r.Z) ^ 1.6 + (r.Y * r.Z) ^ 1.6) / 3) ^ (1 / 1.6)
		local count = math.floor(area / (long * long * 0.62) * (o.thin or 1))
		for i = 1, count do
			local y = 1 - (i - 0.5) / count * 2
			local f, a = sqrt(1 - y * y), i * 2.39996 + n
			local d = v3(cos(a) * f, y, sin(a) * f)
			local p = l.at + d * r
			local open = fold(p, n)
			if open <= 0 then
				continue
			end
			local out = (d / r).Unit
			local shake = noise(i * 1.37, n * 3.1, seed + 0.5)
			local down = v3(0, -1, 0) - out * -out.Y
			if down.Magnitude < 0.25 then
				down = v3(cos(a), 0, sin(a)) - out * (cos(a) * out.X + sin(a) * out.Z)
			end
			down = down.Unit
			local over = down:Cross(out)
			local t = shake * 1.5
			down = down * cos(t) + over * sin(t)
			sprig(
				b,
				p,
				out,
				down,
				long * (1 + noise(i * 0.77, seed, n) * 0.5),
				times(tone(col, p, out):Lerp(SHADE, 0.2 * (1 - open)), (0.84 + 0.16 * open) * (1 + shake * 0.08))
			)
		end
	end
end

-- leaves flat on a wall: at stands on the foot of the wall and looks out of it (its z), wide(t) is half its width at t of high
function Tree.ivy(b: B, at: CFrame, high: number, wide: (number) -> number, col: Color3, long: number, seed: number)
	local out = at.ZVector
	local area = 0
	for i = 0, 9 do
		area += wide((i + 0.5) / 10) * 2 * high / 10
	end
	local n = math.floor(area / (long * long * 0.6))
	for i = 1, n do
		-- from the top down, so that each hangs over the next
		local t = 1 - (i - 0.5) / n
		local x = ((i * 0.618034) % 1 * 2 - 1) * wide(t) + noise(i * 1.3, seed, 2) * long
		local shake = noise(i * 1.7, seed, 5)
		local down = (at:VectorToWorldSpace(v3(shake * 0.9, -1, 0))).Unit
		sprig(
			b,
			at * v3(x, t * high, 0.1 + 0.22 * math.abs(shake)),
			(out + v3(0, 0.25, 0)).Unit,
			down,
			long * (1 + shake * 0.4),
			times(Leaf.tone(col, t * 1.5 - 0.8), 1 + shake * 0.08)
		)
	end
end

return Tree
