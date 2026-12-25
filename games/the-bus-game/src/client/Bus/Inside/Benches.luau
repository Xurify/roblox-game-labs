--!strict
--!native
--[[ Benches: nine of them, for two, in rows on both sides of the aisle, all looking ahead. Local frame: the foot of the bench on
the floor under the middle of the cushion, X across the bus, -Z ahead. Three kinds of cloth, so no two neighbours match.
The back is a wooden shell with two round humps; whoever sits behind it has a net pocket and what kids have drawn there. It ends
at BusPlan.BENCH.TOP, or it would hide a kid. The cushions of benches 7 to 9 are up against their backs until somebody has
bought the extra seats. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(script.Parent.Art)

local Benches = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local pi = math.pi
local C = Art.colour
local WIDE = BusPlan.BENCH.WIDE - 0.4 -- between the cheeks
local TOP: number = BusPlan.SEAT_Y
local HINGE = cf(0, TOP - 0.62, 1.05)
local LEAN = cf(0, 0, 1.22) * ang(0.06, 0, 0) -- the shell of the back leans a little; its middle is z = 0 in there
local HALF = BusPlan.BENCH.WIDE / 2 - 0.13 -- the rail round the shell is 0.13 thick
local HIGH = BusPlan.BENCH.TOP - 0.14
local HUMP = 1.15 -- the highest point of each place, from the middle

-- the upper edge of the back: two humps, a dip between them, round shoulders
local function edge(x: number): number
	local a = math.abs(x)
	if a < HUMP then
		return HIGH - 0.09 * (1 + math.cos(a / HUMP * pi))
	end
	return HIGH - 1 + math.sqrt(math.max(0, 1 - ((a - HUMP) / (HALF - HUMP)) ^ 2))
end
-- along it from the left shoulder to the right one, closer together where it bends
local function along(n: number): { Vector2 }
	local out = {}
	for i = 0, n do
		local x = math.sin((i / n - 0.5) * pi) * HALF
		out[i + 1] = v2(x, edge(x))
	end
	return out
end

local function worn(b: Mesh.Builder)
	-- the front edge of the cushion is lighter where legs rub, the corners are dark
	b:paint(function(p: Vector3, col: Color3): Color3
		local rub = math.clamp(1 - math.abs(p.Z + 1.2) * 2.4, 0, 1) * math.clamp((p.Y - 1.1) * 3, 0, 1)
		rub *= 0.5 + math.noise(p.X * 1.4, p.Y, 3) * 0.9
		return col:Lerp(C.cream, math.clamp(rub, 0, 1) * 0.28)
	end)
end

-- the seat: two cushions on a board. For the folding ones the pivot is the hinge
local function seat(kind: number, folding: boolean): Mesh.Builder
	local b = Mesh.new()
	local base = ({ C.teal, C.petrol, C.moss })[kind]
	b:box(v3(WIDE, 0.2, 2.45), 0.05, cf(0, TOP - 0.62, 0), C.honey)
	for i, x in { -1.2, 1.2 } do
		Carve.cushion(b, v3(2.38, 0.62, 2.5), cf(x, TOP - 0.28, -0.04), base:Lerp(C.navy, (i - 1) * 0.07), 5.5, 18)
		-- piping around the top
		local pipe = {}
		for k, q in Carve.rounded(-1.15, 1.15, -1.21, 1.21, 0.36, 3) do
			pipe[k] = v3(x + q.X, TOP - 0.13, -0.04 + q.Y)
		end
		table.insert(pipe, pipe[1])
		b:tube(pipe, 0.045, 4, C.mustard)
		-- a button that pulls the middle down
		b:lathe({ v2(0.13, 0), v2(0.1, 0.05), v2(0, 0.06) }, 8, cf(x, TOP - 0.01, 0), C.brass)
	end
	local up = ang(-pi / 2, 0, 0)
	if kind == 1 then
		Art.patch(b, cf(-1.75, TOP + 0.02, -0.4) * up * ang(0, 0, 0.2), 0.8, 0.75, C.coral, C.cream, 2)
	elseif kind == 2 then
		Art.patch(b, cf(1.7, TOP + 0.02, -0.3) * up * ang(0, 0, -0.14), 0.95, 0.7, C.mustard, C.coral, 1)
	else
		Art.patch(b, cf(0.75, TOP + 0.02, -0.5) * up * ang(0, 0, 0.1), 0.72, 0.8, C.rose, C.plum, 3)
	end
	if folding then
		-- what you see when it is up: slats, two short legs, and what somebody has drawn there with chalk
		local chalk = C.cream
		local function line(points: { Vector2 })
			local path = {}
			for i, q in points do
				path[i] = v3(q.X, TOP - 0.83, -q.Y)
			end
			b:tube(path, 0.03, 4, chalk)
		end
		if kind == 1 then -- a house and a tree
			line({ v2(-0.7, -0.6), v2(-0.7, 0.1), v2(-0.1, 0.6), v2(0.5, 0.1), v2(0.5, -0.6), v2(-0.7, -0.6) })
			line({ v2(-0.2, -0.6), v2(-0.2, -0.15), v2(0.1, -0.15), v2(0.1, -0.6) })
			line({ v2(1.2, -0.6), v2(1.2, 0), v2(0.9, 0.2), v2(1.2, 0.65), v2(1.5, 0.2), v2(1.2, 0) })
		elseif kind == 2 then -- a boat on waves
			line({ v2(-0.8, -0.1), v2(-0.5, -0.5), v2(0.5, -0.5), v2(0.8, -0.1), v2(-0.8, -0.1) })
			line({ v2(0, -0.1), v2(0, 0.75), v2(0.55, 0.05) })
			line({ v2(-1.5, -0.65), v2(-1.2, -0.5), v2(-0.9, -0.7), v2(-0.6, -0.6) })
			line({ v2(0.7, -0.65), v2(1, -0.5), v2(1.3, -0.7), v2(1.6, -0.55) })
		else -- a fish that smiles
			line({
				v2(-0.9, 0),
				v2(-0.3, 0.42),
				v2(0.4, 0.2),
				v2(1.0, -0.35),
				v2(1.0, 0.4),
				v2(0.4, -0.15),
				v2(-0.3, -0.42),
				v2(-0.9, 0),
			})
			line({ v2(-0.8, -0.1), v2(-0.62, -0.16), v2(-0.52, -0.08) })
			line({ v2(-0.5, 0.14), v2(-0.42, 0.1) })
		end
		for i = -2, 2 do
			b:box(v3(0.7, 0.1, 2.2), 0.03, cf(i * 1.05, TOP - 0.76, 0), C.oak)
		end
		for _, x in { -2.2, 2.2 } do
			b:box(v3(0.24, 0.94, 0.24), 0.05, cf(x, 0.5, -0.9), C.oak)
			b:tube({ v3(x, 0.55, -0.85), v3(x, 0.95, 0.4) }, 0.06, 6, C.brass)
		end
	end
	return b
end

local function box(b: Mesh.Builder, kind: number)
	-- a chest under the seat with two drawers, on a dark foot
	b:box(v3(WIDE - 0.2, 0.16, 1.9), 0.04, cf(0, 0.08, 0.2), C.bark)
	b:box(v3(WIDE, 0.86, 2.1), 0.05, cf(0, 0.58, 0.16), C.oak)
	for i, x in { -1.18, 1.18 } do
		local out = if kind == i then 0.12 else 0 -- one that never shuts
		b:box(v3(2.14, 0.6, 0.14), 0.05, cf(x, 0.58, -0.92 - out), C.honey)
		b:box(v3(1.84, 0.36, 0.05), 0.02, cf(x, 0.58, -1.0 - out), C.oak)
		-- a brass shell to pull it
		b:lathe({ v2(0.2, 0), v2(0.17, 0.08), v2(0.05, 0.13) }, 10, cf(x, 0.6, -1.02 - out) * Art.FACE, C.brass)
	end
end

-- the cloth of one place: as round as the shell behind it, thick in the middle
local function pad(b: Mesh.Builder, side: number, color: Color3)
	local x0, x1, low = 0.05, HALF - 0.1, TOP - 0.2
	local ring: { Vector2 } = {}
	for _, q in { v2(x0 + 0.12, low), v2(1.2, low - 0.03), v2(x1 - 0.12, low), v2(x1, low + 0.14) } do
		table.insert(ring, q)
	end
	for i = 0, 10 do
		local x = x1 + (x0 - x1) * (0.5 - 0.5 * math.cos(i / 10 * pi))
		table.insert(ring, v2(x, math.max(low + 0.3, edge(x + 0.03) - 0.13)))
	end
	table.insert(ring, v2(x0, low + 0.14))
	local mid = v2((x0 + x1) / 2, (low + HIGH) / 2)
	local n = #ring
	local rings: { { Vector3 } } = {}
	for k, q in
		{
			{ 0.97, 0.02 },
			{ 1, -0.14 },
			{ 1, -0.26 },
			{ 0.92, -0.39 },
			{ 0.6, -0.465 },
			{ 0.04, -0.48 },
		}
	do
		local row = table.create(n, Vector3.zero)
		for i = 1, n do
			-- towards -Z a ring runs the other way round; the left place is the right one in a glass
			local p = ring[if side > 0 then n + 1 - i else i]
			local o = mid + (p - mid) * q[1]
			row[i] = LEAN * v3(o.X * side, o.Y, q[2])
		end
		rings[k] = row
	end
	b:loft(rings, color)
	local pipe = {}
	for i, q in ring do
		pipe[i] = LEAN * v3((mid.X + (q.X - mid.X) * 0.985) * side, mid.Y + (q.Y - mid.Y) * 0.985, -0.3)
	end
	pipe[n + 1] = pipe[1]
	b:tube(pipe, 0.045, 3, C.mustard)
end

-- a pocket of string on the back, for the place behind. What is in it leans against the wood
local function pocket(b: Mesh.Builder, x: number, what: number)
	local W, low, high = 0.86, 1.46, 2.42
	local function on(u: number, v: number): Vector3
		-- u from -1 to 1, v from 0 below to 1 above
		local belly = (1 - u * u) * (0.35 + 0.65 * v)
		return LEAN * v3(x + u * W, low + (high - low) * v - 0.1 * v * (1 - u * u), 0.1 + 0.15 * belly)
	end
	for i = -2, 2 do
		for _, slant in { -0.55, 0.55 } do
			local u = i / 2.4
			local to = math.clamp(u + slant, -1, 1)
			local v = 1 - math.abs(to - u) / 0.55 -- one that meets the side ends there
			b:tube({ on(u, 1), on((u + to) / 2, (1 + v) / 2), on(to, v) }, 0.022, 3, C.cream)
		end
	end
	local brim = {}
	for i = 0, 6 do
		brim[i + 1] = on(i / 3 - 1, 1)
	end
	b:tube(brim, 0.045, 4, C.coral)
	for s = -1, 1, 2 do
		b:tube({ on(s, 0), on(s, 1) }, 0.035, 3, C.cream)
		b:box(Vector3.one * 0.15, 0.03, cf(on(s, 1)) * ang(0, 0, pi / 4), C.honey)
	end
	local inside = LEAN * cf(x, low, 0.13)
	if what == 1 then -- a picture book
		b:box(v3(0.86, 1.2, 0.07), 0.02, inside * cf(-0.1, 0.62, 0) * ang(0, 0, 0.07), C.petrol)
		Art.star(b, inside * cf(-0.14, 1.06, 0.04) * ang(0, pi, 0.07), 0.11, 5, C.mustard, 0.02)
	elseif what == 2 then -- a letter that was never posted
		b:box(v3(1.0, 1.16, 0.05), 0.015, inside * cf(0.08, 0.6, 0) * ang(0, 0, -0.06), C.cream)
		b:box(v3(0.2, 0.2, 0.02), 0.005, inside * cf(0.44, 1.02, 0.03) * ang(0, 0, -0.06), C.coral)
	else -- three crayons
		for i, col in { C.coral, C.teal, C.mustard } do
			local at = inside * cf(i * 0.22 - 0.44, 0.02, 0.02) * ang(0, 0, 0.1 - i * 0.05)
			b:lathe({ v2(0.075, 0), v2(0.075, 1.02 + i * 0.07), v2(0, 1.2 + i * 0.07) }, 5, at, col)
		end
	end
end

local function back(kind: number, folding: boolean): Mesh.Builder
	local b = Mesh.new()
	local base = ({ C.teal, C.petrol, C.moss })[kind]
	-- the shell, from the floor to the humps, and the rail that hands have polished
	local top = along(16)
	local outline = { v2(-HALF, 0.05), v2(HALF, 0.05) }
	for i = #top, 1, -1 do
		table.insert(outline, top[i])
	end
	b:extrude(outline, 0.16, 0.03, LEAN, C.oak)
	local rail = { LEAN * v3(-HALF, 0.1, 0) }
	for _, q in top do
		table.insert(rail, LEAN * v3(q.X, q.Y, 0))
	end
	table.insert(rail, LEAN * v3(HALF, 0.1, 0))
	b:tube(rail, 0.13, 6, C.honey)
	for i, side in { -1, 1 } do
		pad(b, side, base:Lerp(C.navy, (2 - i) * 0.07))
		-- quilted: three buttons with creases
		for _, q in { v2(-0.55, 2.62), v2(0, 2.2), v2(0.55, 2.62) } do
			local at = LEAN * cf(side * 1.2 + q.X, q.Y, -0.465)
			b:lathe({ v2(0.1, 0), v2(0, 0.055) }, 7, at * Art.FACE, C.brass)
			for k = 0, 1 do
				b:box(
					v3(0.02, 0.24, 0.02),
					0.005,
					at * ang(0, 0, k * 3 + 0.5) * cf(0, 0.19, 0.0),
					base:Lerp(C.iron, 0.45)
				)
			end
		end
		pocket(b, side * 1.2, (kind + i) % 3 + 1)
	end
	local front = LEAN * cf(0, 2.35, -0.475)
	if kind == 1 then
		Art.patch(b, front * cf(1.7, -0.2, 0) * ang(0, 0, 0.12), 0.8, 0.75, C.mustard, C.coral, 1)
	elseif kind == 2 then
		Art.patch(b, front * cf(-1.6, -0.2, 0) * ang(0, 0, -0.1), 0.85, 0.8, C.coral, C.cream, 2)
	else
		Art.patch(b, front * cf(-0.8, -0.2, 0) * ang(0, 0, 0.16), 0.7, 0.65, C.cream, C.teal, 3)
		Art.patch(b, front * cf(1.7, -0.25, 0) * ang(0, 0, -0.2), 0.65, 0.7, C.plum, C.mustard, 2)
	end
	-- behind: boards below, a shelf for the pockets, and above them somebody has drawn with chalk
	b:box(v3(HALF * 2 - 0.1, 0.2, 0.12), 0.03, LEAN * cf(0, 1.36, 0.12), C.honey)
	b:box(v3(HALF * 2 - 0.1, 0.24, 0.1), 0.03, LEAN * cf(0, 0.18, 0.11), C.bark)
	for i = -2, 2 do
		b:box(v3(0.05, 0.96, 0.02), 0.005, LEAN * cf(i * 0.95, 0.78, 0.08), C.bark)
	end
	local function line(points: { Vector2 })
		local path = {}
		for i, q in points do
			path[i] = LEAN * v3(q.X, q.Y - 0.12, 0.085)
		end
		b:tube(path, 0.022, 3, C.cream)
	end
	if kind == 1 then -- the sun
		line({ v2(-1.42, 2.98), v2(-1.27, 2.84), v2(-1.07, 2.84), v2(-0.92, 2.98), v2(-1.42, 2.98) })
		for i = -1, 1 do
			line({ v2(-1.17 + i * 0.22, 3.05), v2(-1.17 + i * 0.3, 3.18) })
		end
	elseif kind == 2 then -- a snail
		line({ v2(0.8, 2.8), v2(1.6, 2.8), v2(1.72, 2.98), v2(1.66, 3.08) })
		line({ v2(1.42, 2.8), v2(1.42, 3.0), v2(1.22, 3.1), v2(1.04, 2.98), v2(1.12, 2.86), v2(1.26, 2.94) })
	else -- a fish
		line({ v2(-1.6, 2.96), v2(-1.3, 3.1), v2(-0.86, 2.84), v2(-0.86, 3.08), v2(-1.3, 2.82), v2(-1.6, 2.96) })
	end
	for s = -1, 1, 2 do
		if folding then
			b:box(v3(0.2, 0.26, 0.5), 0.05, cf(s * 2.1, TOP - 0.72, 0.98), C.honey) -- what the hinge is screwed to
		else
			-- the side: a cheek of wood with a round arm
			local at = cf(s * (HALF + 0.04), 0, 0) * ang(0, -pi / 2, 0)
			b:extrude({
				v2(-1.2, 0.1),
				v2(1.26, 0.1),
				v2(1.34, 2.5),
				v2(0.8, 2.36),
				v2(-0.7, 2.2),
				v2(-1.14, 1.9),
			}, 0.12, 0.02, at, C.oak)
			b:tube(
				Mesh.curve(
					{ at * v3(-1.16, 1.86, 0), at * v3(-0.74, 2.2, 0), at * v3(0.6, 2.33, 0), at * v3(1.3, 2.48, 0) },
					2
				),
				0.085,
				5,
				C.honey
			)
		end
	end
	if not folding then
		box(b, kind)
	end
	return b
end

-- a loop of wood over the shoulder of the back beside the aisle, with wool round it where everybody holds on. In the frame of
-- the shell, for a bench on the left
local function handle(): Mesh.Builder
	local b = Mesh.new()
	local path = Mesh.curve({
		v3(1.3, edge(1.3), 0),
		v3(1.68, HIGH + 0.06, 0),
		v3(2.1, HIGH + 0.2, 0),
		v3(2.42, HIGH + 0.02, 0),
		v3(2.5, HIGH - 0.41, 0),
		v3(HALF, HIGH - 0.96, 0),
	}, 3)
	b:tube(path, 0.085, 6, C.honey)
	local wool = {}
	for i = 5, 11 do
		wool[i - 4] = path[i]
	end
	b:tube(wool, 0.115, 8, C.coral)
	return b
end

export type Bench = {
	n: number,
	at: CFrame,
	seat: BasePart?,
	off: CFrame,
	k: number, -- 1 down, 0 folded up
	want: number,
	folding: boolean,
	row: number,
	side: string,
	note: Part?, -- tape on the underside: what you see of it while it is folded up
	noteAt: CFrame,
}

function Benches.build(model: Model): { Bench }
	local seats: { [string]: Art.Loose? }, backs: { [string]: MeshPart? } = {}, {}
	local loop: MeshPart? = nil
	local left = 0
	local function job(fn: () -> ())
		left += 1
		task.spawn(function()
			local ok, err = pcall(fn)
			if not ok then
				warn("[Inside] " .. tostring(err))
			end
			left -= 1
		end)
	end
	for kind = 1, 3 do
		for _, folding in { false, true } do
			local key = kind .. tostring(folding)
			job(function()
				local b = seat(kind, folding)
				b:shade({ low = 0.62, high = 1.08, under = 0.35, grain = 0.1 })
				worn(b)
				local q = b:build({ smooth = 48, name = "Seat", uv = 1.5 })
				if q then
					Carve.dress(q, Art.weave())
					seats[key] = { part = q, off = cf(q:GetAttribute("Offset") :: Vector3), size = q.Size }
				end
			end)
			job(function()
				local b = back(kind, folding)
				b:shade({ low = 0.6, high = 1.08, under = 0.35, grain = 0.1 })
				backs[key] = Carve.dress(b:build({ smooth = 42, name = "Bench", uv = 1.5 }), Art.weave())
			end)
		end
	end
	job(function()
		local b = handle()
		b:shade({ low = 0.86, high = 1.06, under = 0.15, grain = 0.08 })
		loop = b:build({ smooth = 60, name = "Grab" })
	end)
	while left > 0 do
		task.wait()
	end
	local list: { Bench } = {}
	for n = 1, 9 do
		local s = BusPlan.SEATS[n * 2]
		local side = if s.side == "L" then -1 else 1
		local at = cf(side * BusPlan.BENCH.X, 0, BusPlan.ROW_Z[s.row])
		local key = ((s.row * 2 + (if s.side == "L" then 0 else 1)) % 3 + 1) .. tostring(n > 6)
		local b = backs[key]
		if b then
			Mesh.place(b, at, model).Name = "Bench" .. n
		end
		if loop then
			-- a flat loop: turned round it fits the other side
			Mesh.place(loop, at * LEAN * ang(0, if side < 0 then 0 else pi, 0), model).Name = "Grab" .. n
		end
		local q = seats[key]
		local part: BasePart? = nil
		if q then
			local placed = Mesh.place(q.part :: MeshPart, at, model)
			placed.Name = "Seat" .. n
			part = placed
		end
		-- a bench that is folded up looks broken: Lou's tape says what it is (Benches.tag)
		local noteAt = CFrame.identity
		if q and n > 6 then
			noteAt = CFrame.lookAlong(v3(0, q.off.Y - q.size.Y / 2 - 0.03, -0.35), -Vector3.yAxis, -Vector3.zAxis)
		end
		list[n] = {
			n = n,
			at = at,
			seat = part,
			off = if q then q.off else CFrame.identity,
			k = 1,
			want = 1,
			folding = n > 6,
			row = s.row,
			side = s.side,
			noteAt = noteAt,
		}
	end
	return list
end

-- make(cframe) sticks a note on the wall and gives it back
function Benches.tag(list: { Bench }, make: (CFrame) -> Part)
	for _, b in list do
		if b.folding and not b.note then
			b.note = make(b.at * b.noteAt)
			b.k = if b.k == b.want then b.k + 0.01 else b.k -- the next step puts it where the bench is
		end
	end
end

-- the red button of the panel: every cushion hops, one after the other. nil = all of them lie still again
function Benches.bounce(list: { Bench }, t: number?)
	for _, b in list do
		if b.seat and b.k == 1 then
			local up = if t then math.abs(math.sin(t * 7 + b.n * 0.9)) * 0.3 * math.min(1, t * 3) else 0
			b.seat.CFrame = b.at * cf(0, up, 0) * b.off
		end
	end
end

function Benches.step(list: { Bench }, dt: number, now: boolean?)
	for _, b in list do
		if b.k ~= b.want and b.seat then
			b.k = if now then b.want else b.k + math.clamp(b.want - b.k, -dt * 1.6, dt * 1.6)
			local t = b.k * b.k * (3 - 2 * b.k)
			-- a little bounce when it hits the floor
			local up = (1 - t) * 1.5
			local lies = b.at * cf(0, 0, -0.72 * (1 - t)) * HINGE * ang(up, 0, 0) * HINGE:Inverse()
			b.seat.CFrame = lies * b.off
			if b.note then
				b.note.CFrame = lies * b.noteAt
			end
		end
	end
end

return Benches
