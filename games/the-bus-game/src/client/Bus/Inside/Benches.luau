--!strict
--!native
--[[ Benches: nine of them, for two, in rows on both sides of the aisle, all looking ahead. Local frame: the foot of the bench on
the floor under the middle of the cushion, X across the bus, -Z ahead. Each bench is two stuffed chairs of leather
in a walnut shell, with an arm between them. Whoever sits behind it has a leather pocket. The back ends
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
-- one leather for the whole bus, so that caps, bags and scarves are what is colourful
local LEATHER = Color3.fromRGB(34, 92, 62)
local DARK = LEATHER:Lerp(Color3.new(), 0.2)
local PIPING = Color3.fromRGB(236, 218, 182)
local THREAD = Color3.fromRGB(226, 184, 104)
local WALNUT = Color3.fromRGB(118, 75, 53)
local RAIL = Color3.fromRGB(156, 100, 66)
local DEEP = Color3.fromRGB(62, 41, 35)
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

-- a thick strip of stuffed leather along a path: flat below, round above. up(i) = away from the shell, there it is `deep` thick
local function bolster(
	b: Mesh.Builder,
	path: { Vector3 },
	ups: { Vector3 },
	wide: number,
	deep: { number },
	color: Color3
)
	local rings: { { Vector3 } } = {}
	local n = #path
	for i, p in path do
		local to = (path[math.min(i + 1, n)] - path[math.max(i - 1, 1)]).Unit
		local ring = {}
		for k = 0, 6 do
			local a = k / 6 * pi
			local x = -math.cos(a) * wide / 2
			ring[k + 1] = p + v3(x, 0, 0) + ups[i] * (deep[i] * math.sin(a) ^ 0.7)
		end
		-- a loft wants its rings to run against the clock, seen from where it goes
		local turn = (ring[4] - ring[1]):Cross(ring[7] - ring[4])
		if turn:Dot(to) < 0 then
			for k = 1, 3 do
				ring[k], ring[8 - k] = ring[8 - k], ring[k]
			end
		end
		rings[i] = ring
	end
	b:loft(rings, color)
end

-- how one place is divided from its inner to its outer edge: a firm roll on both sides, four soft channels between them
local ROLL, CHANNEL = 0.3, 0.41
local function strips(): { { x: number, wide: number, roll: boolean } }
	local out = { { x = 0.2 + ROLL / 2, wide = ROLL, roll = true } }
	for i = 1, 4 do
		table.insert(out, { x = 0.2 + ROLL + (i - 0.5) * CHANNEL, wide = CHANNEL, roll = false })
	end
	table.insert(out, { x = 0.2 + ROLL * 1.5 + 4 * CHANNEL, wide = ROLL, roll = true })
	return out
end

-- the crest of the school, stitched with thick thread. Looks to -Z of `at`
local function crest(b: Mesh.Builder, at: CFrame, size: number)
	local line = {}
	for i, q in
		{
			v2(-0.5, 0.5),
			v2(0, 0.58),
			v2(0.5, 0.5),
			v2(0.48, -0.05),
			v2(0.28, -0.42),
			v2(0, -0.62),
			v2(-0.28, -0.42),
			v2(-0.48, -0.05),
			v2(-0.5, 0.5),
		}
	do
		line[i] = at * v3(q.X * size, q.Y * size, 0)
	end
	b:tube(line, size * 0.055, 4, THREAD)
	Art.star(b, at * cf(0, size * 0.03, 0), size * 0.3, 5, THREAD, 0.02)
end

-- the seat: two chairs side by side on one board, with a low arm between them. For the folding ones the pivot is the hinge
local function seat(folding: boolean): Mesh.Builder
	local b = Mesh.new()
	b:box(v3(WIDE, 0.2, 2.45), 0.05, cf(0, TOP - 0.62, 0), WALNUT)
	local line, ups = { v2(1.12, -0.09), v2(0.3, -0.06), v2(-0.6, -0.06) }, { v2(0, 1), v2(0, 1), v2(0, 1) }
	for i = 1, 6 do -- round over the front edge
		local a = i / 6 * pi / 2
		table.insert(line, v2(-0.83 - 0.34 * math.sin(a), -0.4 + 0.34 * math.cos(a)))
		table.insert(ups, v2(-math.sin(a), math.cos(a)))
	end
	table.insert(line, v2(-1.17, -0.52))
	table.insert(ups, v2(-1, 0))
	for side = -1, 1, 2 do
		b:box(v3(2.2, 0.44, 2.28), 0.08, cf(side * 1.31, TOP - 0.31, 0.01), DARK)
		for _, s in strips() do
			local path, up, deep = {}, {}, {}
			for i, q in line do
				path[i] = v3(side * s.x, TOP + q.Y, q.X)
				up[i] = v3(0, ups[i].Y, ups[i].X)
				deep[i] = if s.roll then 0.17 else 0.1
			end
			bolster(b, path, up, s.wide, deep, if s.roll then DARK else LEATHER)
		end
		-- piping where the cushion meets the board
		b:tube({
			v3(side * 0.2, TOP - 0.55, -1.27),
			v3(side * 1.3, TOP - 0.55, -1.3),
			v3(side * 2.42, TOP - 0.55, -1.27),
		}, 0.04, 5, PIPING)
	end
	-- the arm: walnut below, a pad on top
	b:box(v3(0.3, 0.6, 1.7), 0.05, cf(0, TOP - 0.2, 0.2), WALNUT)
	Carve.cushion(b, v3(0.38, 0.2, 1.75), cf(0, TOP + 0.17, 0.2), LEATHER, 5, 14)
	if folding then
		-- what you see when it is up: a clean board and two short legs
		b:box(v3(WIDE - 0.3, 0.08, 2.2), 0.03, cf(0, TOP - 0.74, 0), WALNUT)
		crest(b, cf(0, TOP - 0.8, 0) * ang(-pi / 2, 0, 0), 0.9)
		-- a raised frame, a step lighter: folded up it is the largest thing beside the aisle
		for s = -1, 1, 2 do
			b:box(v3(WIDE - 0.5, 0.05, 0.16), 0.02, cf(0, TOP - 0.79, s * 0.98), RAIL)
			b:box(v3(0.16, 0.05, 1.8), 0.02, cf(s * (WIDE / 2 - 0.33), TOP - 0.79, 0), RAIL)
		end
		for _, x in { -2.2, 2.2 } do
			b:box(v3(0.24, 0.94, 0.24), 0.05, cf(x, 0.5, -0.9), WALNUT)
			b:tube({ v3(x, 0.55, -0.85), v3(x, 0.95, 0.4) }, 0.06, 6, DARK)
		end
	end
	return b
end

local function box(b: Mesh.Builder)
	-- a closed base on a dark foot. The warm air of the seat heating comes out of the slots
	b:box(v3(WIDE - 0.2, 0.16, 1.9), 0.04, cf(0, 0.08, 0.2), C.bark)
	b:box(v3(WIDE, 0.86, 2.1), 0.05, cf(0, 0.58, 0.16), WALNUT)
	for _, x in { -1.3, 1.3 } do
		b:box(v3(2.0, 0.42, 0.06), 0.03, cf(x, 0.5, -0.9), DEEP)
		for i = -4, 4 do
			b:box(v3(0.1, 0.28, 0.08), 0.03, cf(x + i * 0.2, 0.5, -0.92), WALNUT)
		end
	end
end

-- the back of one place, stuffed like the cushion. It stands up like the back of a chair of its own
local function pad(b: Mesh.Builder, side: number)
	local low = TOP - 0.2
	for _, s in strips() do
		local x = math.min(s.x, HALF - 0.17)
		local high = edge(x) - 0.12
		local path, up, deep = {}, {}, {}
		for i, k in { 0, 0.18, 0.45, 0.72, 0.9, 1 } do
			path[i] = LEAN * v3(side * x, low + (high - low) * k, -0.08)
			up[i] = LEAN:VectorToWorldSpace(v3(0, 0, -1))
			-- thick in the small of the back and again where the head leans
			deep[i] = ({ 0.3, 0.38, 0.34, 0.4, 0.34, 0.1 })[i] + (if s.roll then 0.08 else 0)
		end
		bolster(b, path, up, s.wide, deep, if s.roll then DARK else LEATHER)
	end
	local pipe = {}
	for i = 0, 8 do
		local x = 0.2 + (HALF - 0.32) * (i / 8)
		pipe[i + 1] = LEAN * v3(side * x, edge(x) - 0.07, -0.14)
	end
	b:tube(pipe, 0.045, 5, PIPING)
	-- a small headrest pad with the crest on it
	Carve.cushion(b, v3(1.15, 0.2, 0.62), LEAN * cf(side * 1.31, HIGH - 0.52, -0.46) * ang(pi / 2, 0, 0), DARK, 5, 16)
	crest(b, LEAN * cf(side * 1.31, HIGH - 0.52, -0.57), 0.4)
end

-- a flat leather pocket on the back, for the place behind. What is in it looks out at the top
local function pocket(b: Mesh.Builder, x: number, what: number)
	local inside = LEAN * cf(x, 1.5, 0.13)
	if what == 1 then -- a picture book
		b:box(v3(0.86, 1.2, 0.07), 0.02, inside * cf(-0.1, 0.62, 0) * ang(0, 0, 0.05), C.petrol)
		Art.star(b, inside * cf(-0.14, 1.06, 0.04) * ang(0, pi, 0.05), 0.11, 5, C.mustard, 0.02)
	elseif what == 2 then -- a letter that was never posted
		b:box(v3(1.0, 1.16, 0.05), 0.015, inside * cf(0.08, 0.6, 0) * ang(0, 0, -0.04), C.cream)
		b:box(v3(0.2, 0.2, 0.02), 0.005, inside * cf(0.44, 1.02, 0.03) * ang(0, 0, -0.04), C.coral)
	else -- three crayons
		for i, col in { C.coral, C.teal, C.mustard } do
			local at = inside * cf(i * 0.22 - 0.44, 0.02, 0.02) * ang(0, 0, 0.1 - i * 0.05)
			b:lathe({ v2(0.075, 0), v2(0.075, 1.02 + i * 0.07), v2(0, 1.2 + i * 0.07) }, 5, at, col)
		end
	end
	b:box(v3(1.7, 0.92, 0.1), 0.045, LEAN * cf(x, 1.92, 0.21), LEATHER)
	b:tube({ LEAN * v3(x - 0.83, 2.38, 0.21), LEAN * v3(x + 0.83, 2.38, 0.21) }, 0.05, 6, PIPING)
	Carve.stitches(
		b,
		LEAN * v3(x - 0.74, 1.54, 0.265),
		LEAN * v3(x + 0.74, 1.54, 0.265),
		LEAN.ZVector,
		THREAD,
		0.028,
		0.14
	)
end

local function back(kind: number, folding: boolean): Mesh.Builder
	local b = Mesh.new()
	-- the shell, from the floor to the shoulders, and a rail round it
	local top = along(16)
	local outline = { v2(-HALF, 0.05), v2(HALF, 0.05) }
	for i = #top, 1, -1 do
		table.insert(outline, top[i])
	end
	b:extrude(outline, 0.16, 0.03, LEAN, WALNUT)
	local rail = { LEAN * v3(-HALF, 0.1, 0) }
	for _, q in top do
		table.insert(rail, LEAN * v3(q.X, q.Y, 0))
	end
	table.insert(rail, LEAN * v3(HALF, 0.1, 0))
	b:tube(rail, 0.13, 8, RAIL)
	for i, side in { -1, 1 } do
		pad(b, side)
		pocket(b, side * 1.2, (kind + i) % 3 + 1)
	end
	b:box(v3(HALF * 2 - 0.1, 0.24, 0.1), 0.03, LEAN * cf(0, 0.18, 0.11), C.bark)
	-- the back is framed like the panels of the walls, so that it is no slab
	for _, y in { 0.62, 1.28 } do
		b:box(v3(HALF * 2 - 0.7, 0.05, 0.03), 0.005, LEAN * cf(0, y, 0.09), THREAD)
	end
	for s = -1, 1, 2 do
		b:box(v3(0.05, 0.7, 0.03), 0.005, LEAN * cf(s * (HALF - 0.35), 0.95, 0.09), THREAD)
	end
	for s = -1, 1, 2 do
		if folding then
			b:box(v3(0.2, 0.26, 0.5), 0.05, cf(s * 2.1, TOP - 0.72, 0.98), WALNUT) -- what the hinge is screwed to
		else
			-- the side: a walnut cheek with a stuffed arm on it
			local at = cf(s * (HALF + 0.04), 0, 0) * ang(0, -pi / 2, 0)
			b:extrude({
				v2(-1.2, 0.1),
				v2(1.26, 0.1),
				v2(1.34, 2.5),
				v2(0.8, 2.36),
				v2(-0.7, 2.2),
				v2(-1.14, 1.9),
			}, 0.12, 0.02, at, WALNUT)
			b:tube(
				Mesh.curve({
					at * v3(-1.2, 1.7, 0),
					at * v3(-1.1, 2.02, 0),
					at * v3(-0.74, 2.2, 0),
					at * v3(0.6, 2.33, 0),
					at * v3(1.3, 2.48, 0),
				}, 3),
				0.13,
				8,
				LEATHER
			)
		end
	end
	if not folding then
		box(b)
	end
	return b
end

-- a loop over the shoulder of the back beside the aisle, wrapped in leather where everybody holds on. In the frame of the
-- shell, for a bench on the left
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
	b:tube(path, 0.085, 8, RAIL)
	local grip = {}
	for i = 5, 11 do
		grip[i - 4] = path[i]
	end
	b:tube(grip, 0.115, 10, LEATHER)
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
				local b = seat(folding)
				b:shade({ low = 0.74, high = 1.08, under = 0.3, grain = 0.03 })
				local q = b:build({ smooth = 60, name = "Seat", uv = 2.4, of = "leather" })
				if q then
					seats[key] = { part = q, off = cf(q:GetAttribute("Offset") :: Vector3), size = q.Size }
				end
			end)
			job(function()
				local b = back(kind, folding)
				b:shade({ low = 0.72, high = 1.08, under = 0.3, grain = 0.03 })
				backs[key] = b:build({ smooth = 55, name = "Bench", uv = 2.4, of = "leather" }) -- smooth, no weave: it is leather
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
