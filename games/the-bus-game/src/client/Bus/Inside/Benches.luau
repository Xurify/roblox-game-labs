--!strict
--!native
--[[ Benches: nine of them, for two, along both walls. Local frame: the foot of the bench on the floor under the middle of the
cushion, X along the wall, -Z into the aisle. Three kinds of cloth, so no two neighbours match. Benches 7 to 9 fold up against
the wall until somebody has bought the extra seats. ]]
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
local WIDE = 5.5
local TOP: number = BusPlan.SEAT_Y
local HINGE = cf(0, TOP - 0.62, 1.05)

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
	b:box(v3(WIDE, 0.2, 2.45), 0.06, cf(0, TOP - 0.62, 0), C.honey)
	for i, x in { -1.38, 1.38 } do
		Carve.cushion(b, v3(2.68, 0.62, 2.5), cf(x, TOP - 0.28, -0.04), base:Lerp(C.navy, (i - 1) * 0.07), 5.5, 24)
		-- piping around the top
		local pipe = {}
		for k, q in Carve.rounded(-1.27, 1.27, -1.18, 1.18, 0.4, 3) do
			pipe[k] = v3(x + q.X, TOP - 0.13, -0.04 + q.Y)
		end
		table.insert(pipe, pipe[1])
		b:tube(pipe, 0.045, 5, C.mustard)
		-- a button that pulls the middle down
		b:lathe({ v2(0.13, 0), v2(0.1, 0.05), v2(0, 0.06) }, 8, cf(x, TOP - 0.01, 0), C.brass)
	end
	local up = ang(-pi / 2, 0, 0)
	if kind == 1 then
		Art.patch(b, cf(-1.95, TOP + 0.02, -0.4) * up * ang(0, 0, 0.2), 0.8, 0.75, C.coral, C.cream, 2)
	elseif kind == 2 then
		Art.patch(b, cf(1.9, TOP + 0.02, -0.3) * up * ang(0, 0, -0.14), 0.95, 0.7, C.mustard, C.coral, 1)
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
	b:box(v3(WIDE - 0.3, 0.16, 1.9), 0.04, cf(0, 0.08, 0.2), C.bark)
	b:box(v3(WIDE - 0.1, 0.86, 2.1), 0.07, cf(0, 0.58, 0.16), C.oak)
	for i, x in { -1.32, 1.32 } do
		local out = if kind == i then 0.12 else 0 -- one that never shuts
		b:box(v3(2.3, 0.6, 0.14), 0.05, cf(x, 0.58, -0.92 - out), C.honey)
		b:box(v3(2.0, 0.36, 0.05), 0.02, cf(x, 0.58, -1.0 - out), C.oak)
		-- a brass shell to pull it
		b:lathe({ v2(0.2, 0), v2(0.17, 0.08), v2(0.05, 0.13) }, 10, cf(x, 0.6, -1.02 - out) * Art.FACE, C.brass)
	end
end

local function back(kind: number, folding: boolean): Mesh.Builder
	local b = Mesh.new()
	local base = ({ C.teal, C.petrol, C.moss })[kind]
	local lean = cf(0, 2.86, 1.16) * ang(-0.1, 0, 0)
	b:box(v3(WIDE, 2.5, 0.16), 0.05, cf(0, 2.72, 1.34), C.oak)
	for i, x in { -1.38, 1.38 } do
		Carve.cushion(
			b,
			v3(2.66, 0.44, 1.84),
			lean * cf(x, 0, 0) * ang(pi / 2, 0, 0),
			base:Lerp(C.navy, (2 - i) * 0.07),
			5,
			24
		)
		-- quilted: a row of buttons with creases
		for _, q in { v2(-0.72, 0.28), v2(0, -0.22), v2(0.72, 0.28) } do
			local at = lean * cf(x + q.X, q.Y, -0.21)
			b:lathe({ v2(0.1, 0), v2(0.08, 0.04), v2(0, 0.05) }, 8, at * Art.FACE, C.brass)
			for k = 0, 2 do
				b:box(
					v3(0.02, 0.24, 0.02),
					0.005,
					at * ang(0, 0, k * 2.1 + 0.5) * cf(0, 0.19, 0.0),
					base:Lerp(C.iron, 0.45)
				)
			end
		end
	end
	local front = lean * cf(0, 0, -0.23)
	if kind == 1 then
		Art.patch(b, front * cf(1.95, 0.1, 0) * ang(0, 0, 0.12), 0.95, 0.85, C.mustard, C.coral, 1)
	elseif kind == 2 then
		Art.patch(b, front * cf(-1.75, -0.1, 0) * ang(0, 0, -0.1), 1.0, 0.9, C.coral, C.cream, 2)
	else
		Art.patch(b, front * cf(-0.85, 0.2, 0) * ang(0, 0, 0.16), 0.85, 0.75, C.cream, C.teal, 3)
		Art.patch(b, front * cf(2.0, -0.2, 0) * ang(0, 0, -0.2), 0.7, 0.8, C.plum, C.mustard, 2)
	end
	-- the rail along the top, polished by hands, with brass ends
	b:tube({ v3(-WIDE / 2, 3.96, 1.24), v3(WIDE / 2, 3.96, 1.24) }, 0.13, 8, C.honey)
	for s = -1, 1, 2 do
		b:lathe(
			{ v2(0.17, 0), v2(0.18, 0.12), v2(0.1, 0.2), v2(0.13, 0.28), v2(0, 0.36) },
			10,
			cf(s * (WIDE / 2 - 0.06), 3.96, 1.24) * ang(0, 0, -s * pi / 2),
			C.brass
		)
		-- the side: a cheek of wood with a brass arm
		if not folding then
			b:extrude({
				v2(-1.2, 0.1),
				v2(1.36, 0.1),
				v2(1.36, 3.7),
				v2(0.98, 3.7),
				v2(0.72, 2.75),
				v2(-0.7, 2.3),
				v2(-1.14, 1.9),
			}, 0.16, 0.05, cf(s * (WIDE / 2 + 0.02), 0, 0) * ang(0, -pi / 2, 0), C.oak)
		end
	end
	if not folding then
		box(b, kind)
	end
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
	while left > 0 do
		task.wait()
	end
	local list: { Bench } = {}
	for n = 1, 9 do
		local s = BusPlan.SEATS[n * 2]
		local p = s.at.Position
		local at = cf(p.X, 0, BusPlan.ROW_Z[s.row]) * s.at.Rotation
		local key = ((s.row * 2 + (if s.side == "L" then 0 else 1)) % 3 + 1) .. tostring(n > 6)
		local b = backs[key]
		if b then
			Mesh.place(b, at, model).Name = "Bench" .. n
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

function Benches.step(list: { Bench }, dt: number, now: boolean?)
	for _, b in list do
		if b.k ~= b.want and b.seat then
			b.k = if now then b.want else b.k + math.clamp(b.want - b.k, -dt * 1.6, dt * 1.6)
			local t = b.k * b.k * (3 - 2 * b.k)
			-- a little bounce when it hits the floor
			local up = (1 - t) * 1.5
			local lies = b.at * cf(0, 0, -0.62 * (1 - t)) * HINGE * ang(up, 0, 0) * HINGE:Inverse()
			b.seat.CFrame = lies * b.off
			if b.note then
				b.note.CFrame = lies * b.noteAt
			end
		end
	end
end

return Benches
