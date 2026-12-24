--!strict
--!native
--[[ Body: houses that look like the family who lives in them. A flat face stands at z = 0 (all doors are in it), and behind it
a round body runs back, covered with quills or feathers.
  local d = Body.of(edge, top, rings)    edge(y) = half the width of the face; rings = { { z, wider } ... } front to back
  Body.shell(b, d, col)    Body.quills(b, d, o)    Body.feathers(b, d, o)    Body.rim(b, d, r, col)    d.at(u, z) ]]
local Client = script.Parent.Parent.Parent
local Carve = require(Client.Road.Kit.Carve)
local Craft = require(script.Parent.Craft)
local House = require(script.Parent.House)

local Body = {}
local v3, v2, cf = Vector3.new, Vector2.new, CFrame.new
local pi, sin, cos = math.pi, math.sin, math.cos
local vary, hash = Craft.vary, House.hash
type B = Craft.B

export type Shape = {
	pts: { Vector2 }, -- the outline, from the left foot over the top to the right foot
	long: number,
	rings: { { number } },
	at: (u: number, z: number) -> (Vector3, Vector3, Vector3), -- place, outward, along the outline
	edge: (y: number) -> number,
	top: number,
}

function Body.of(edge: (y: number) -> number, top: number, rings: { { number } }): Shape
	local half: { Vector2 } = {}
	for i = 0, 40 do
		-- closer together where the outline turns
		local y = top * sin(i / 40 * pi / 2)
		half[i + 1] = v2(math.max(0, edge(y)), y)
	end
	half[#half] = v2(0, top)
	local pts: { Vector2 } = {}
	for _, p in half do
		table.insert(pts, v2(-p.X, p.Y))
	end
	for i = #half - 1, 1, -1 do
		table.insert(pts, half[i])
	end
	local sums: { number } = { 0 }
	for i = 2, #pts do
		sums[i] = sums[i - 1] + (pts[i] - pts[i - 1]).Magnitude
	end
	local long = sums[#sums]
	local function line(u: number): (Vector2, Vector2)
		local k = math.clamp(u, 0, 1) * long
		for i = 2, #pts do
			if sums[i] >= k or i == #pts then
				local d = pts[i] - pts[i - 1]
				return pts[i - 1] + d * ((k - sums[i - 1]) / math.max(d.Magnitude, 1e-6)), d.Unit
			end
		end
		return pts[1], v2(1, 0)
	end
	local function wide(z: number): number
		for i = 1, #rings - 1 do
			local a, d = rings[i], rings[i + 1]
			if z <= a[1] and z >= d[1] then
				local t = (a[1] - z) / math.max(a[1] - d[1], 1e-6)
				return a[2] + (d[2] - a[2]) * t
			end
		end
		return if z > rings[1][1] then rings[1][2] else rings[#rings][2]
	end
	local function place(u: number, z: number): Vector3
		local p = line(u)
		local s = wide(z)
		return v3(p.X * s, p.Y * (1 + (s - 1) * 0.62), z)
	end
	local function at(u: number, z: number): (Vector3, Vector3, Vector3)
		local p = place(u, z)
		local a = place(math.min(u + 0.008, 1), z) - place(math.max(u - 0.008, 0), z)
		local d = place(u, z - 0.6) - place(u, z + 0.6)
		-- going over the top from left to right, and backwards: outward is up
		local out = d:Cross(a)
		return p, if out.Magnitude > 1e-6 then out.Unit else v3(0, 0, -1), a.Unit
	end
	return { pts = pts, long = long, rings = rings, at = at, edge = edge, top = top }
end

function Body.shell(b: B, d: Shape, col: Color3)
	local n = 36
	local rows: { { number } } = {}
	local z0, z1 = d.rings[1][1], d.rings[#d.rings][1]
	local m = math.ceil((z0 - z1) / 1.6)
	for j = 0, m do
		local z = z0 + (z1 - z0) * j / m
		rows[j] = {}
		for i = 0, n do
			rows[j][i] = b:vert((d.at(i / n, z)), vary(col, 0.9 + hash(i, j) * 0.2))
		end
	end
	for j = 0, m - 1 do
		for i = 0, n - 1 do
			local _, out = d.at((i + 0.5) / n, z0 + (z1 - z0) * (j + 0.5) / m)
			Carve.face(b, rows[j][i], rows[j][i + 1], rows[j + 1][i + 1], rows[j + 1][i], out)
		end
		Craft.rest()
	end
end

-- a thick round lip around the face
function Body.rim(b: B, d: Shape, r: number, z: number, col: Color3, grow: number?)
	local path = {}
	for i = 0, 40 do
		local p = d.at(i / 40, 0)
		local k = grow or 1
		path[i + 1] = v3(p.X * k, p.Y * (1 + (k - 1) * 0.62), z)
	end
	b:tube(path, r, 7, col)
end

export type Cover = {
	cols: { Color3 },
	tip: Color3?,
	step: number?,
	row: number?,
	long: number?,
	from: number?,
	to: number?,
	thick: number?,
}
-- quills: dark at the root, pale at the tip, combed back
function Body.quills(b: B, d: Shape, o: Cover)
	local step, row = o.step or 1.7, o.row or 1.9
	local z0, z1 = o.from or d.rings[1][1], o.to or d.rings[#d.rings][1]
	local rows = math.floor((z0 - z1) / row)
	local tip = o.tip or Color3.fromRGB(250, 230, 190)
	for j = 0, rows do
		Craft.rest()
		local z = z0 - j * row
		local s = 1
		for i = 1, #d.rings - 1 do
			if z <= d.rings[i][1] and z >= d.rings[i + 1][1] then
				s = d.rings[i][2]
			end
		end
		local n = math.max(5, math.floor(d.long * s / step))
		for i = 0, n do
			local h1, h2 = hash(i * 3.7, j * 1.9), hash(j * 5.3, i * 2.1)
			local p, out, along = d.at((i + 0.5 * (j % 2) + (h1 - 0.5) * 0.5) / n, z + (h2 - 0.5) * row * 0.7)
			if p.Y < 0.3 then
				continue
			end
			local dir = (
				out * (if j == 0 then 0.95 else 0.72)
				+ v3(0, 0.12, if j == 0 then 0.25 else -0.62)
				+ along * (h1 - 0.5) * 0.5
			).Unit
			local l = (o.long or 3.6) * (0.75 + h2 * 0.55)
			local r = (o.thick or 0.62) * (0.8 + h1 * 0.4)
			local side = dir:Cross(v3(0.31, 0.2, 0.93)).Unit
			local up = side:Cross(dir)
			local root = o.cols[1 + math.floor(h1 * #o.cols * 0.999)]
			local rings: { { number } } = {}
			for q, e in { { -0.5, 1, 0 }, { l * 0.55, 0.62, 0.35 }, { l * 0.8, 0.34, 1 } } do
				rings[q] = {}
				for k = 0, 3 do
					local a = k / 4 * 2 * pi
					rings[q][k] = b:vert(
						p + dir * e[1] + (side * cos(a) + up * sin(a)) * r * e[2],
						vary(root:Lerp(tip, e[3]), 0.94 + h2 * 0.12)
					)
				end
			end
			local top = b:vert(p + dir * l, tip)
			for k = 0, 3 do
				local a = (k + 0.5) / 4 * 2 * pi
				local face = side * cos(a) + up * sin(a)
				local m = (k + 1) % 4
				Carve.face(b, rings[1][k], rings[1][m], rings[2][m], rings[2][k], face)
				Carve.face(b, rings[2][k], rings[2][m], rings[3][m], rings[3][k], face)
				Carve.tri(b, rings[3][k], rings[3][m], top, face)
			end
		end
	end
end

-- feathers: round shingles that point backwards
function Body.feathers(b: B, d: Shape, o: Cover)
	local step, row = o.step or 1.7, o.row or 1.5
	local z0, z1 = o.from or d.rings[1][1], o.to or d.rings[#d.rings][1]
	local rows = math.floor((z0 - z1) / row)
	for j = rows, 0, -1 do
		Craft.rest()
		local z = z0 - (j + 0.4) * row
		local probe = d.at(0.001, z)
		local s = math.abs(probe.X) / math.max(math.abs(d.pts[1].X), 1)
		local n = math.max(6, math.floor(d.long * math.max(s, 0.2) / step))
		for i = 0, n do
			local h1, h2 = hash(i * 3.7, j * 1.9), hash(j * 5.3, i * 2.1)
			local p, out, along = d.at((i + 0.5 * (j % 2)) / n, z)
			if p.Y < 0.2 then
				continue
			end
			local back = along:Cross(out)
			if back.Z > 0 then
				back = -back
			end
			local right = out:Cross(back)
			local col = o.cols[1 + math.floor(h1 * #o.cols * 0.999)]
			House.tile(
				b,
				CFrame.fromMatrix(p + out * 0.18, right, out, back) * CFrame.Angles(-0.13 - h2 * 0.05, 0, 0),
				d.long * math.max(s, 0.2) / n * 1.04,
				row * 1.45,
				0.2,
				vary(col, 0.9 + h2 * 0.18),
				true
			)
		end
	end
end

-- the face: one rendered wall with holes for windows and doors
function Body.face(b: B, d: Shape, holes: { House.Hole }, paint: (x: number, y: number) -> Color3)
	House.skin(b, cf(0, 0, 0), 0, d.top - 0.05, function(y)
		local e = math.max(d.edge(y), 0.02)
		return -e, e
	end, holes, paint, 1.5)
end

return Body
