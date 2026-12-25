--!strict
--!native
--[[ Pane: a lit window without a room behind it: warm, brightest where the lamp hangs, and somebody's shadow on the blind.
Costs 60 triangles instead of 2,400, so a house can have thirty of them.
  Pane.lit(b, at, w, h, { lamp, warm, who, seed })     b goes to the surface "glow"
  Pane.who(b, at, kind, size, col)                     a shadow of a kid, flat, its waist at the origin ]]
local Client = script.Parent.Parent.Parent
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(script.Parent.Craft)

local Pane = {}
local v3, v2, cf = Vector3.new, Vector2.new, CFrame.new
local pi, sin, cos = math.pi, math.sin, math.cos
local c = Color3.fromRGB
type B = Craft.B

Pane.SHADE = c(116, 62, 34)

-- a flat outline, seen from +Z
function Pane.flat(b: B, pts: { Vector2 }, at: CFrame, col: Color3)
	local mid = Vector2.zero
	for _, p in pts do
		mid += p / #pts
	end
	local m = b:vert(at * v3(mid.X, mid.Y, 0), col)
	local ids = {}
	for i, p in pts do
		ids[i] = b:vert(at * v3(p.X, p.Y, 0), col)
	end
	local out = at:VectorToWorldSpace(Vector3.zAxis)
	for i = 1, #pts do
		Carve.tri(b, m, ids[i], ids[i % #pts + 1], out)
	end
end
function Pane.oval(
	b: B,
	x: number,
	y: number,
	rx: number,
	ry: number,
	at: CFrame,
	col: Color3,
	turn: number?,
	n: number?
)
	local pts = {}
	local k = n or 12
	local t = turn or 0
	for i = 1, k do
		local a = i / k * 2 * pi
		local px, py = cos(a) * rx, sin(a) * ry
		pts[i] = v2(x + px * cos(t) - py * sin(t), y + px * sin(t) + py * cos(t))
	end
	Pane.flat(b, pts, at, col)
end

local EARS: { [string]: (b: B, at: CFrame, col: Color3) -> () } = {
	hare = function(b, at, col)
		Pane.oval(b, -0.24, 2.35, 0.15, 0.62, at, col, 0.12)
		Pane.oval(b, 0.3, 2.2, 0.15, 0.62, at, col, -0.5)
	end,
	fox = function(b, at, col)
		for _, e in { -1, 1 } do
			Pane.oval(b, e * 0.4, 2.14, 0.2, 0.34, at, col, -e * 0.3)
		end
		Pane.oval(b, 0.82, 0.8, 0.26, 0.62, at, col, -0.3)
	end,
	hedgehog = function(b, at, col)
		local pts = {}
		for i = 0, 27 do
			local a = i / 28 * 2 * pi
			local r = if i % 2 == 0 then 0.98 else 0.72
			pts[i + 1] = v2(cos(a) * r, 1.42 + sin(a) * r)
		end
		Pane.flat(b, pts, at, col)
	end,
	duckling = function(b, at, col)
		Pane.oval(b, 0.66, 1.42, 0.34, 0.13, at, col)
		Pane.oval(b, -0.05, 2.12, 0.08, 0.26, at, col, 0.4)
	end,
	goldfish = function(b, at, col)
		for _, e in { -1, 1 } do
			Pane.oval(b, e * 0.78, 1.5, 0.34, 0.16, at, col, e * 0.35)
		end
		Pane.oval(b, 0, 2.08, 0.14, 0.3, at, col)
	end,
	pufferfish = function(b, at, col)
		for i = 0, 6 do
			local a = (0.1 + i / 6 * 0.8) * pi
			Pane.oval(b, cos(a) * 0.68, 1.42 + sin(a) * 0.66, 0.1, 0.1, at, col)
		end
		for _, e in { -1, 1 } do
			Pane.oval(b, e * 0.72, 1.36, 0.22, 0.13, at, col, e * 0.3)
		end
	end,
	seahorse = function(b, at, col)
		for i = -1, 1 do
			Pane.oval(b, i * 0.24, 2.1 - math.abs(i) * 0.06, 0.1, 0.24, at, col, -i * 0.35)
		end
		Pane.oval(b, 0.66, 1.3, 0.24, 0.12, at, col)
	end,
	shark = function(b, at, col)
		Pane.oval(b, 0.06, 2.16, 0.24, 0.42, at, col, 0.3)
		for _, e in { -1, 1 } do
			Pane.oval(b, e * 0.74, 1.34, 0.22, 0.12, at, col, -e * 0.35)
		end
	end,
	mouse = function(b, at, col)
		Pane.oval(b, -0.52, 1.98, 0.36, 0.36, at, col)
		Pane.oval(b, 0.52, 1.98, 0.36, 0.36, at, col)
	end,
	cat = function(b, at, col)
		for _, e in { -1, 1 } do
			Pane.flat(b, { v2(e * 0.62, 1.6), v2(e * 0.56, 2.38), v2(e * 0.1, 1.98) }, at, col)
		end
	end,
	owl = function(b, at, col)
		for _, e in { -1, 1 } do
			Pane.flat(b, { v2(e * 0.7, 1.7), v2(e * 0.76, 2.24), v2(e * 0.2, 2) }, at, col)
		end
	end,
	cow = function(b, at, col)
		for _, e in { -1, 1 } do
			Pane.oval(b, e * 0.78, 1.5, 0.3, 0.16, at, col, -e * 0.5)
			Pane.oval(b, e * 0.36, 2.02, 0.1, 0.13, at, col)
		end
	end,
	frog = function(b, at, col)
		Pane.oval(b, -0.36, 2.02, 0.25, 0.25, at, col)
		Pane.oval(b, 0.36, 2.02, 0.25, 0.25, at, col)
	end,
}
function Pane.who(b: B, at: CFrame, kind: string, size: number, col: Color3?)
	local k = col or Pane.SHADE
	-- one after the other, a hair further out, so that no two faces lie in each other
	local function f(i: number): CFrame
		return at * cf(0, 0, i * 0.02)
	end
	local s = CFrame.identity
	local small = Craft.new()
	Pane.oval(small, 0, 0.35, 0.62, 0.8, s, k)
	Pane.oval(small, 0, 1.42, 0.62, 0.6, s, k)
	local e = EARS[kind]
	if e then
		e(small, s, k)
	end
	for i, p in small.p do
		small.p[i] = f(1) * (p * size)
	end
	b:add(small)
end

export type Lit = { lamp: Vector2?, warm: Color3?, who: string?, seed: number?, k: number?, blind: number? }
function Pane.lit(b: B, at: CFrame, w: number, h: number, o: Lit?)
	local q: Lit = o or {}
	local lamp = q.lamp or v2(0.1 * w, 0.18 * h)
	local warm = q.warm or c(255, 208, 134)
	local k = q.k or 1
	local n, m = 4, 5
	local ids: { { number } } = {}
	for j = 0, m do
		ids[j] = {}
		for i = 0, n do
			local x, y = (i / n - 0.5) * w, (j / m - 0.5) * h
			local d = (v2(x, y) - lamp).Magnitude / math.max(w, h)
			local t = math.clamp(1.12 - d * 1.15, 0.36, 1) * k
			ids[j][i] = b:vert(
				at * v3(x, y, 0),
				Color3.new(
					math.min(warm.R * (0.34 + t * 0.66), 1),
					math.min(warm.G * (0.2 + 0.8 * t) * (0.72 + t * 0.28), 1),
					math.min(warm.B * (0.06 + 0.94 * t * t), 1)
				)
			)
		end
	end
	local out = at:VectorToWorldSpace(Vector3.zAxis)
	for j = 0, m - 1 do
		for i = 0, n - 1 do
			Carve.face(b, ids[j][i], ids[j][i + 1], ids[j + 1][i + 1], ids[j + 1][i], out)
		end
	end
	local who = q.who
	if who then
		local size = math.min(w * 0.42, h * 0.3)
		Pane.who(b, at * cf((((q.seed or 1) * 0.37) % 1 - 0.5) * w * 0.3, -h * 0.5 + size * 0.2, 0.02), who, size)
	end
end

return Pane
