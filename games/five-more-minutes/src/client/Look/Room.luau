--!strict
--[[ The bedroom, and the big alarm clock in it. Studs from the middle of the floor; the camera looks towards -z.
  Room.prepare()                    makes the shapes, once (yields)
  Room.build(origin)
  Room.show(on)                     Room.floor(k, bed)   0 = boards in place, 1 = all of them have floated away, nearest first
  Room.front(k)                     the soft light from where you look
  Room.lamp(k)                      0 dark .. 1 on
  Room.beds(slots)                  { [slot] = true }: a bed for each
  Room.bed(slot, floor?)            moves a bed: height of what it stands on, nil = back in the room
  Room.cover(slot, on)              the plain blanket on a bed
  Room.see(slot, k)                 1 = the bed is there, 0 = not yet (the way up)
  Room.guest(on)                    somebody lives under your bed
  Room.clock                        { face: CFrame (front = +z towards you), radius, hand(seconds), marks(best, next), ring(k) }
  Room.alarmClock(k) -> Model, Model      a clock k times as big, and its hand (the one at the end of the dream)
  Room.at(x, y, z) -> CFrame ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = script.Parent
local Config = require(ReplicatedStorage.Shared.Config)
local Place = require(ReplicatedStorage.Shared.Place)
local Attic = require(Look.Attic)
local Cloth = require(Look.Cloth)
local Make = require(Look.Make)
local Mesh = require(Look.Parent.Kit.Mesh)

local Room = {}

type B = Mesh.Builder
local rgb, V, V2, C, A = Color3.fromRGB, Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, sqrt = math.pi, math.sin, math.cos, math.abs, math.sqrt
local shape, sew = Make.shape, Make.sew

local CREAM, INK, GOLD, RED = rgb(255, 243, 220), rgb(64, 48, 62), rgb(250, 200, 96), rgb(214, 74, 66)
local HONEY, WALNUT = rgb(224, 156, 104), rgb(150, 98, 72)
local WALL = rgb(98, 150, 164)

local folder = Instance.new("Folder")
folder.Name = "Room"
Room.folder = folder
Room.origin = Vector3.zero

function Room.at(x: number, y: number, z: number): CFrame
	return CFrame.new(Room.origin + V(x, y, z))
end
local function stand(key: string, x: number, y: number, z: number, turn: number?, colour: Color3?): MeshPart?
	local p = Make.copy(key, Room.at(x, y, z) * A(0, turn or 0, 0), folder)
	if p and colour then
		p.Color = colour
	end
	return p
end

-- ---------------------------------------------------------------- shapes
local function star(r: number, cf: CFrame, b: B, c: Color3, deep: number?)
	local out = {}
	for i = 0, 9 do
		local a = pi / 2 + i * pi / 5
		local q = if i % 2 == 0 then r else r * 0.46
		table.insert(out, V2(cos(a) * q, sin(a) * q))
	end
	b:extrude(out, deep or 0.12, 0.03, cf, c)
end
Room.star = star

-- a cushion, 2 x 2 wide: plump in the middle, thin at the seam, with ears. Used on the bed and as the mountains of the dream.
-- stuff: cut from this cloth of the quilt (Cloth.cell); otherwise the picture is laid over it from the sides
local function cushion(b: B, piping: Color3, ears: number, round: number, stuff: number?)
	local n = if stuff then 24 else 30
	local function spot(i: number, j: number, side: number): (Vector3, Color3)
		local s, t = i / n * 2 - 1, j / n * 2 - 1
		local h = ((1 - abs(s) ^ 2.6) * (1 - abs(t) ^ 2.6)) ^ 0.44
		local tip = 1 - round * s * s * t * t
		local x = s * (1 - ears * (1 - t * t) * abs(s) ^ 3) * tip
		local z = t * (1 - ears * (1 - s * s) * abs(t) ^ 3) * tip
		-- pulled together along the seam, a hollow where a head lay
		local edge = math.max(abs(s), abs(t))
		local along = if abs(s) > abs(t) then t else s
		local pucker = sin(along * 17 + side * 2 + sin(along * 5) * 2)
			* 0.036
			* math.clamp((edge - 0.45) * 2.4, 0, 1)
			* h
		local crease = math.noise(s * 2.2 + side, t * 2.2, 4) * 0.13 * h
			+ math.noise(s * 4.6, t * 4.6, side * 3) * 0.05 * h
		local hollow = if side == 1 then 0.1 * math.exp(-((s - 0.1) ^ 2 + (t + 0.12) ^ 2) * 5) else 0
		local k = 0.68 + 0.32 * h ^ 0.6 + pucker * 1.4
		return V(x, side * (h * (0.52 + crease - hollow) + pucker), z), Color3.new(k * 0.97, k * 0.98, k)
	end
	for side = -1, 1, 2 do
		if stuff then
			local m = n // 4
			for j = 0, n - 1 do
				for i = 0, n - 1 do
					local cell = Cloth.cell(stuff, false, i // m, j // m, 0)
					local ids = {}
					for q = 0, 3 do
						local dx, dz = q % 2, q // 2
						local p, c = spot(i + dx, j + dz, side)
						local id = b:vert(p, c)
						b.u[id] = cell((i % m + dx) / m, (j % m + dz) / m)
						ids[q + 1] = id
					end
					if side == 1 then
						b:quad(ids[1], ids[3], ids[4], ids[2])
					else
						b:quad(ids[1], ids[2], ids[4], ids[3])
					end
				end
			end
		else
			local base = #b.p
			for j = 0, n do
				for i = 0, n do
					local p, c = spot(i, j, side)
					b:vert(p, c)
				end
			end
			for j = 0, n - 1 do
				for i = 0, n - 1 do
					local q = base + j * (n + 1) + i + 1
					if side == 1 then
						b:quad(q, q + n + 1, q + n + 2, q + 1)
					else
						b:quad(q, q + 1, q + n + 2, q + n + 1)
					end
				end
			end
		end
	end
	local rim = {}
	for side = 0, 3 do
		for i = 0, 11 do
			local t = i / 12 * 2 - 1
			local tip = 1 - round * t * t
			local e = (1 - ears * (1 - t * t)) * tip
			t *= tip
			local p = if side == 0
				then V(t, 0, -e)
				elseif side == 1 then V(e, 0, t)
				elseif side == 2 then V(-t, 0, e)
				else V(-e, 0, -t)
			table.insert(rim, p)
		end
	end
	table.insert(rim, rim[1])
	local from = #b.p
	b:tube(rim, 0.03, 6, piping)
	if stuff then
		Make.cord(b, from, 6)
	end
end

-- turned on a lathe: no corners
local function turned(points: { Vector2 }): { Vector2 }
	local flat = {}
	for _, p in points do
		table.insert(flat, V(p.X, p.Y, 0))
	end
	local out = {}
	for _, p in Mesh.curve(flat, 4) do
		table.insert(out, V2(math.max(p.X, 0), p.Y))
	end
	return out
end

-- the blanket: the same squares as the land, a fortieth of the size
Room.QUILT = V(0, 2.72, 2) -- from the middle of the bed: the corner where squares (0, 0), (-1, -1) meet
local WAIST = -0.75 -- up to here you are under it, sitting and lying
local function legs(x: number, z: number): number
	local side = math.clamp(1 - (abs(x) / 2.15) ^ 2.6, 0, 1)
	local foot = math.clamp((3.15 - z) / 1.0, 0, 1)
	local between = 1 - 0.12 * math.exp(-(x * x) / 0.05) * math.clamp(z + 0.3, 0, 1)
	return 1.42 * side ^ 0.8 * (foot * foot * (3 - 2 * foot)) * between * (0.94 + 0.06 * sin(z * 3.1 + x))
end
local function blanket(b: B)
	local n = 8 -- cells in one square
	for j = -4, 3 do
		for i = -4, 3 do
			local tint, print, big, seams = Cloth.square(i, j)
			for cz = 0, n - 1 do
				for cx = 0, n - 1 do
					local cell = Cloth.cell(print, big, cx * 4 // n, cz * 4 // n, seams, 2)
					local a0, b0 = (cx * 4 / n) % 1, (cz * 4 / n) % 1
					local ids = {}
					for k = 0, 3 do
						local dx, dz = k % 2, k // 2
						local u, w = i + (cx + dx) / n, j + (cz + dz) / n
						local puff = 0.13 * sqrt(abs(sin(u * pi) * sin(w * pi)))
						local x, z = u, w + 2
						local y = 2.6 + puff + math.noise(u * 0.7, w * 0.7, 3) * 0.12
						if j + cz / n + 2 >= WAIST then
							y += legs(x, z)
						end
						local over = math.max(abs(u) - 2.9, 0)
						if over > 0 then -- hangs down at the sides, in slow folds
							local drop = over * over / (over + 0.16)
							y -= drop * 1.18
							x = math.sign(u) * (3.0 + 0.16 * sqrt(over) + sin(w * 2.7 + i) * 0.1 * over)
						end
						local foot = math.max(z - 4.95, 0)
						if foot > 0 then
							local drop = foot * foot / (foot + 0.16)
							y -= drop * 1.18
							z = 5.05 + 0.16 * sqrt(foot) + sin(u * 2.9) * 0.11 * foot
						end
						local id = b:vert(V(x, y, z), tint)
						b.u[id] = cell(a0 + dx * 4 / n, b0 + dz * 4 / n)
						ids[k + 1] = id
					end
					b:tri(ids[1], ids[3], ids[2])
					b:tri(ids[2], ids[3], ids[4])
				end
			end
		end
	end
	local hem = {}
	for i = 0, 24 do
		local x = -2.3 + i / 24 * 4.6
		table.insert(hem, V(x, 2.7 + legs(x, WAIST), WAIST - 0.02))
	end
	local from = #b.p
	b:tube(hem, 0.085, 7, rgb(255, 188, 146))
	Make.cord(b, from, 7)
end

local BRASS = rgb(236, 176, 84)
local function clockShapes()
	shape("clockbody", "paint", function(b)
		b:lathe({
			V2(0, -1.6),
			V2(1.1, -1.55),
			V2(1.75, -1.35),
			V2(2.14, -0.95),
			V2(2.32, -0.4),
			V2(2.36, 0),
			V2(2.33, 0.18),
			V2(2.23, 0.29),
			V2(2.12, 0.27),
			V2(2.08, 0.1),
			V2(2.0, -0.1),
			V2(0, -0.1),
		}, 72, A(pi / 2, 0, 0), RED)
		b:lathe(
			{ V2(0, -0.28), V2(0.17, -0.26), V2(0.2, 0), V2(0.17, 0.26), V2(0, 0.28) },
			14,
			C(0, 3, -0.7) * A(0, 0, pi / 2),
			RED
		)
	end, 40, 6)
	-- enamel: smooth, with a printed ring, a red mark at every quarter and a small moon
	shape("clockface", nil, function(b)
		local flat = A(pi / 2, 0, 0)
		b:lathe({ V2(1.95, 0.0), V2(1.9, 0.05), V2(1.2, 0.075), V2(0, 0.08) }, 64, flat, rgb(255, 246, 222))
		local navy = rgb(52, 62, 128)
		b:lathe({ V2(1.86, 0.06), V2(1.86, 0.075), V2(1.83, 0.075), V2(1.83, 0.06) }, 64, flat, navy, true)
		b:lathe({ V2(0.7, 0.07), V2(0.7, 0.09), V2(0.675, 0.09), V2(0.675, 0.07) }, 48, flat, navy, true)
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			star(0.055, C(sin(a) * 0.53, cos(a) * 0.53, 0.085), b, rgb(230, 170, 70), 0.02)
		end
		for s = Config.AlarmMin, Config.AlarmMax, Config.AlarmStep do
			if s % 30 ~= 0 then
				local a = Room.angle(s)
				b:box(V(0.08, 0.3, 0.05), 0.015, C(sin(a) * 1.5, cos(a) * 1.5, 0.08) * A(0, 0, -a), RED)
			end
		end
	end, 40, 6)
	shape("clockbrass", nil, function(b)
		local z = A(pi / 2, 0, 0)
		b:lathe({
			V2(2.13, 0.1),
			V2(2.13, 0.27),
			V2(2.08, 0.34),
			V2(2.0, 0.34),
			V2(1.95, 0.27),
			V2(1.94, 0.1),
			V2(1.94, 0),
		}, 72, z, BRASS, true)
		for _, s in { -1, 1 } do
			local at = C(s * 1.2, 2.28, -0.7) * A(0, 0, s * -0.5)
			b:lathe({ V2(0.09, -0.3), V2(0.09, 0.3) }, 10, at, BRASS)
			b:lathe({
				V2(0, 0.34),
				V2(0.72, 0.28),
				V2(0.92, 0.24),
				V2(0.94, 0.34),
				V2(0.84, 0.68),
				V2(0.52, 0.98),
				V2(0.16, 1.1),
				V2(0.12, 1.12),
				V2(0.16, 1.2),
				V2(0, 1.3),
			}, 28, at, BRASS)
			b:lathe(
				{ V2(0, 0), V2(0.2, 0.02), V2(0.16, 0.2), V2(0.24, 0.95), V2(0, 1) },
				14,
				C(s * 1.35, -2.55, -0.7) * A(0, 0, s * 0.5),
				BRASS
			)
		end
		b:tube(
			Mesh.curve(
				{ V(-1.6, 3.1, -0.7), V(-1.0, 3.95, -0.7), V(0, 4.2, -0.7), V(1.0, 3.95, -0.7), V(1.6, 3.1, -0.7) },
				6
			),
			0.1,
			9,
			BRASS
		)
		b:tube({ V(0, 2.1, -0.7), V(0, 2.95, -0.7) }, 0.07, 8, BRASS)
	end, 40, 6)
	shape("clockhandle", "paint", function(b)
		b:extrude(
			{ V2(0.1, -0.36), V2(0.15, 0.2), V2(0.07, 0.8), V2(-0.07, 0.8), V2(-0.15, 0.2), V2(-0.1, -0.36) },
			0.1,
			0.03,
			C(0, 0, 0.17),
			RED
		)
		b:lathe({ V2(0, 0.12), V2(0.27, 0.12), V2(0.24, 0.24), V2(0.1, 0.3), V2(0, 0.3) }, 20, A(pi / 2, 0, 0), INK)
	end, 40, 6)
	shape("clockknob", "glow", function(b)
		b:blob(V(0.46, 0.46, 0.34), 2, C(0, 0.92, 0.24), rgb(255, 122, 78))
	end, 80, 3)
end

local function tied(k: number): number
	local q = (k - 0.62) / 0.16
	return math.exp(-q * q)
end
local function curl(u: number, tie: number): number
	return cos(u * pi * 11) * (0.2 - tie * 0.08)
end
local jobs: { () -> () } = {
	clockShapes,
	function()
		shape("cushion", "linen", function(b)
			cushion(b, rgb(226, 230, 250), 0.085, 0)
		end, 80, 1.1)
		shape("cushionstripe", "ticking", function(b)
			cushion(b, rgb(255, 150, 120), 0.085, 0)
		end, 80, 1.1)
		-- the same, rounder: you can walk close to them
		shape("mount", "linen", function(b)
			cushion(b, rgb(255, 206, 150), 0.03, 0.15)
		end, 80, 0.9)
		shape("mountstripe", "ticking", function(b)
			cushion(b, rgb(255, 160, 130), 0.03, 0.15)
		end, 80, 0.9)
		shape("mountcalico", "quilt", function(b)
			cushion(b, rgb(216, 92, 96), 0.03, 0.15, 4)
		end, 80)
		shape("mountvelvet", "quilt", function(b)
			cushion(b, rgb(255, 220, 160), 0.03, 0.15, 3)
		end, 80)
		shape("mountknit", "quilt", function(b)
			cushion(b, rgb(255, 240, 220), 0.03, 0.15, 2)
		end, 80)
	end,
	function()
		shape("mountain", "linen", function(b)
			cushion(b, rgb(255, 206, 150), 0.045, 0.1)
		end, 80, 0.2)
		shape("mountainstripe", "ticking", function(b)
			cushion(b, rgb(255, 160, 130), 0.045, 0.1)
		end, 80, 0.34)
		shape("blanket", "quilt", blanket, 80)
	end,
	function()
		shape("headboard", "wood", function(b)
			local top = { V2(-3.35, 1), V2(3.35, 1), V2(3.35, 4.3) }
			for i = 1, 13 do
				local a = pi * i / 14
				table.insert(top, V2(cos(a) * 3.35, 4.3 + sin(a) * 1.75))
			end
			table.insert(top, V2(-3.35, 4.3))
			b:extrude(top, 0.45, 0.1, C(0, 0, -5.15), HONEY)
			local inner = { V2(-2.7, 2), V2(2.7, 2), V2(2.7, 4.15) }
			for i = 1, 11 do
				local a = pi * i / 12
				table.insert(inner, V2(cos(a) * 2.7, 4.15 + sin(a) * 1.35))
			end
			table.insert(inner, V2(-2.7, 4.15))
			b:extrude(inner, 0.2, 0.08, C(0, 0, -4.9), HONEY:Lerp(CREAM, 0.25))
			local post = turned({
				V2(0.3, 0),
				V2(0.34, 0.3),
				V2(0.26, 0.55),
				V2(0.3, 2.6),
				V2(0.3, 4.55),
				V2(0.4, 4.78),
				V2(0.25, 4.98),
				V2(0.36, 5.1),
				V2(0.5, 5.42),
				V2(0.4, 5.76),
				V2(0.02, 5.92),
			})
			for _, x in { -3.35, 3.35 } do
				b:lathe(post, 22, C(x, 0, -5.15), HONEY)
			end
			b:shade({ low = 0.75, high = 1.05, grain = 0.03 })
		end, 40, 4)
		shape("bedframe", "wood", function(b)
			for _, x in { -2.88, 2.88 } do
				b:lathe(
					turned({ V2(0.2, 0), V2(0.34, 0.5), V2(0.26, 1.1), V2(0.34, 2.0), V2(0.02, 2.25) }),
					16,
					C(x, 0, 4.7),
					HONEY
				)
			end
			b:box(V(6.2, 0.9, 9.9), 0.1, C(0, 1.35, 0), HONEY)
			b:shade({ low = 0.75, high = 1.05, grain = 0.03 })
		end, 40, 4)
		shape("bedstar", "paint", function(b)
			star(0.62, C(0, 4.55, -4.78), b, GOLD, 0.16)
		end)
	end,
	function()
		shape("sheet", "linen", function(b)
			-- the mattress, and the sheet folded back over the blanket
			local rings = {}
			for i = 0, 8 do
				local k = i / 8
				local z = 4.75 - k * 9.6
				table.insert(rings, Mesh.ring(C(0, 2.1, z), 5.9, 0.95, 28, 6))
			end
			b:loft(rings, CREAM)
			local fold = {}
			for i = 0, 30 do
				local u = -3.95 + i / 30 * 7.9
				local over = math.max(abs(u) - 2.9, 0)
				local drop = over * over / (over + 0.16)
				local x = if over > 0 then math.sign(u) * (3.05 + 0.18 * sqrt(over)) else u
				local y = 2.78 - drop * 1.18 + math.noise(u, 7, 1) * 0.06
				local ring = {}
				for j = 1, 8 do
					local a = -j / 8 * 2 * pi
					local out = V(
						if over > 0.1 then math.sign(u) * sin(a) * 0.09 else 0,
						if over > 0.1 then 0 else sin(a) * 0.11,
						cos(a) * 0.62
					)
					table.insert(ring, 1, V(x, y, -2.05 + sin(u * 1.9) * 0.05) + out)
				end
				table.insert(fold, ring)
			end
			b:loft(fold, CREAM)
		end, 70, 3)
	end,
	function()
		shape("lampbase", "paint", function(b)
			local c = rgb(92, 150, 156)
			b:lathe({
				V2(0, 0),
				V2(0.72, 0),
				V2(0.78, 0.1),
				V2(0.52, 0.24),
				V2(0.56, 0.4),
				V2(0.68, 0.66),
				V2(0.74, 0.94),
				V2(0.68, 1.2),
				V2(0.48, 1.45),
				V2(0.24, 1.6),
				V2(0.16, 1.75),
				V2(0.15, 2.1),
				V2(0, 2.1),
			}, 32, nil, { HONEY, HONEY, HONEY, c, c, c, c, c, c, c, GOLD, GOLD, GOLD })
			b:tube({ V(0.5, 2.0, 0.6), V(0.52, 1.35, 0.62) }, 0.025, 5, GOLD)
			b:blob(V(0.16, 0.2, 0.16), 1, C(0.52, 1.28, 0.62), GOLD)
		end, 60, 4)
		shape("lampshade", "glow", function(b)
			local rings, cols = {}, {}
			for i = 0, 6 do
				local k = i / 6
				local ring = {}
				for j = 1, 72 do
					local a = -j / 72 * 2 * pi
					local r = (1.72 - k * 0.72 - sin(k * pi) * 0.1) * (1 + 0.022 * cos(a * 24))
					table.insert(ring, V(cos(a) * r, 1.75 + k * 1.9, sin(a) * r))
				end
				table.insert(rings, ring)
				table.insert(cols, rgb(255, 206, 132):Lerp(rgb(255, 170, 96), abs(k - 0.4)))
			end
			b:loft(rings, cols, false, false)
			local band = {}
			for j = 0, 40 do
				local a = j / 40 * 2 * pi
				table.insert(band, V(cos(a) * 1.74, 1.77, sin(a) * 1.74))
			end
			b:tube(band, 0.07, 6, rgb(226, 104, 80))
			for i, p in band do
				if i % 2 == 0 then
					b:blob(V(0.15, 0.24, 0.15), 1, C(p - V(0, 0.18, 0)), rgb(226, 104, 80))
				end
				band[i] = V(p.X * 0.575, 3.66, p.Z * 0.575)
			end
			b:tube(band, 0.05, 6, rgb(226, 104, 80))
		end, 60, 2)
	end,
	function()
		shape("bedside", "wood", function(b)
			local c = HONEY:Lerp(CREAM, 0.12)
			b:box(V(2.7, 0.24, 2.6), 0.08, C(0, 2.5, 0), c)
			b:box(V(2.3, 1.0, 2.2), 0.06, C(0, 1.9, 0), HONEY)
			b:box(V(1.8, 0.62, 0.1), 0.04, C(0, 1.9, 1.12), c)
			b:blob(V(0.24, 0.24, 0.24), 1, C(0, 1.9, 1.24), GOLD)
			b:box(V(2.2, 0.16, 2.1), 0.05, C(0, 0.6, 0), HONEY)
			for _, x in { -1, 1 } do
				for _, z in { -0.95, 0.95 } do
					b:lathe({ V2(0, 0), V2(0.11, 0), V2(0.19, 0.7), V2(0.17, 1.5), V2(0, 1.5) }, 10, C(x, 0, z), HONEY)
				end
			end
			-- books below
			b:box(V(1.5, 0.26, 1.2), 0.04, C(-0.1, 0.82, 0.2) * A(0, 0.12, 0), rgb(196, 92, 84))
			b:box(V(1.3, 0.24, 1.1), 0.04, C(0, 1.08, 0.25) * A(0, -0.16, 0), rgb(92, 140, 150))
			b:shade({ low = 0.75, high = 1.05 })
		end, 40, 3)
		shape("stool", "wood", function(b)
			b:lathe(
				{ V2(0, 1.84), V2(1.86, 1.84), V2(1.98, 1.96), V2(1.96, 2.12), V2(1.84, 2.2), V2(0, 2.2) },
				32,
				nil,
				HONEY
			)
			for i = 0, 3 do
				local a = pi / 4 + i * pi / 2
				b:tube({ V(cos(a) * 1.2, 1.9, sin(a) * 1.2), V(cos(a) * 1.6, 0, sin(a) * 1.6) }, 0.17, 10, HONEY)
			end
			b:tube({ V(-1, 0.8, -1), V(1, 0.8, 1) }, 0.1, 8, HONEY)
			b:tube({ V(1, 0.8, -1), V(-1, 0.8, 1) }, 0.1, 8, HONEY)
			b:shade({ low = 0.7, high = 1.05 })
		end, 40, 3)
	end,
	function()
		shape("board", "wood", function(b)
			b:box(V(2.95, 0.5, 6.1), 0.07, C(0, -0.25, 0), rgb(255, 255, 255))
		end, 30, 5)
		shape("rug", "knit", function(b)
			local cols = {
				rgb(226, 104, 80),
				CREAM,
				rgb(104, 142, 190),
				CREAM,
				GOLD,
				CREAM,
				rgb(226, 104, 80),
				CREAM,
				rgb(104, 142, 190),
				CREAM,
				GOLD,
				CREAM,
			}
			local prof, c = { V2(0, 0.1) }, { cols[1] }
			for i = 1, #cols do
				local r0 = (i - 1) * 0.48
				for _, q in { { 0.03, 0.07 }, { 0.14, 0.19 }, { 0.34, 0.19 }, { 0.45, 0.07 } } do
					table.insert(prof, 1, V2(r0 + q[1], q[2]))
					table.insert(c, 1, cols[i])
				end
			end
			table.insert(prof, 1, V2(#cols * 0.48 + 0.04, 0))
			table.insert(c, 1, CREAM)
			b:lathe(prof, 48, nil, c)
		end, 60, 1.6)
	end,
	function()
		shape("wall", "paper", function(b)
			b:box(V(30, 14, 0.5), 0.02, nil, rgb(255, 255, 255))
		end, 20, 8)
		shape("panels", "paint", function(b)
			local c = rgb(255, 236, 208)
			b:box(V(30, 3.4, 0.3), 0.04, C(0, 1.7, 0), c)
			for i = 0, 9 do
				b:box(V(2.3, 2, 0.14), 0.09, C(-13.5 + i * 3, 1.85, 0.19), c:Lerp(rgb(236, 206, 176), 0.5))
			end
			b:box(V(30, 0.3, 0.6), 0.1, C(0, 3.45, 0.12), c)
			b:box(V(30, 0.5, 0.45), 0.08, C(0, 0.25, 0.12), c)
			b:shade({ low = 0.72, high = 1.03, grain = 0.02 })
		end, 30, 6)
		shape("lid", "paint", function(b)
			for i = 0, 11 do
				b:box(V(1.45, 0.3, 28), 0.06, C(-8.25 + i * 1.5, 0, 0), CREAM:Lerp(rgb(236, 214, 190), (i * 5 % 7) / 7))
			end
		end, 30, 7)
		shape("beam", "wood", function(b)
			b:box(V(0.8, 0.9, 27), 0.12, nil, WALNUT)
		end, 30, 5)
	end,
	function()
		-- a window in the slope, snow on its lower edge
		shape("skylight", "paint", function(b)
			local c = rgb(255, 238, 212)
			for _, q in
				{
					{ 0, -3.1, 5.4, 0.5 },
					{ 0, 3.1, 5.4, 0.5 },
					{ -2.5, 0, 0.5, 6.4 },
					{ 2.5, 0, 0.5, 6.4 },
					{ 0, 0, 0.2, 6 },
					{ 0, 0.2, 5, 0.2 },
				}
			do
				b:box(V(q[3], if q[3] < 0.3 or q[4] < 0.3 then 0.2 else 0.5, q[4]), 0.07, C(q[1], 0, q[2]), c)
			end
			b:tube({ V(-0.5, -0.25, 2.8), V(0, -0.5, 2.75), V(0.5, -0.25, 2.8) }, 0.07, 6, GOLD)
		end, 30, 3)
		shape("skypane", nil, function(b)
			local low, high = rgb(74, 74, 178), rgb(20, 26, 96)
			local a, e = b:vert(V(-2.5, 0, -3.1), high), b:vert(V(2.5, 0, -3.1), high)
			local c, d = b:vert(V(-2.5, 0, 3.1), low), b:vert(V(2.5, 0, 3.1), low)
			b:quad(a, e, d, c)
			for i = 1, 26 do
				local x, z = (i * 0.618 % 1) * 4.6 - 2.3, (i * 0.7548 % 1) * 5.2 - 2.9
				star(0.05 + (i * 0.38 % 1) ^ 3 * 0.2, C(x, -0.03, z) * A(-pi / 2, 0, i), b, rgb(255, 246, 214), 0.02)
			end
		end)
		shape("snow", "linen", function(b)
			for i = 0, 8 do
				b:blob(
					V(1.3, 0.5, 0.8 + 0.7 * abs(sin(i * 2.1))),
					2,
					C(-2.1 + i * 0.53, -0.02, 2.75 - 0.2 * abs(sin(i * 2.1))),
					rgb(222, 232, 255)
				)
			end
		end, 80, 3)
		-- a round window: the night outside, roofs, a thin moon
		shape("nightsky", nil, function(b)
			local mid = b:vert(V(0, 0, 0), rgb(46, 62, 150))
			local last
			for i = 0, 40 do
				local a = -i / 40 * 2 * pi
				local y = sin(a) * 2.8
				local id = b:vert(V(cos(a) * 2.8, y, 0), rgb(112, 108, 196):Lerp(rgb(18, 26, 92), (y + 2.8) / 5.6))
				if last then
					b:tri(mid, id, last)
				end
				last = id
			end
		end)
		shape("roofs", nil, function(b)
			local dark = rgb(22, 26, 66)
			for _, h in { { -1.9, 1.2, -1.35 }, { -0.7, 1.4, -1.05 }, { 0.7, 1.2, -1.45 }, { 1.8, 1.1, -1.15 } } do
				local x, w, y = h[1], h[2], h[3]
				local low = -sqrt(math.max(0.1, 7.5 - (abs(x) + w / 2) ^ 2))
				b:extrude(
					{ V2(x - w / 2, low), V2(x + w / 2, low), V2(x + w / 2, y), V2(x, y + 0.5), V2(x - w / 2, y) },
					0.05,
					0.01,
					C(0, 0, 0.05),
					dark
				)
			end
		end)
		shape("nightlights", nil, function(b)
			for i = 0, 16 do
				local a, r = i * 2.4, 0.5 + (i * 0.618 % 1) * 2
				local y: number = sin(a) * r + 0.7
				if y > -0.3 and y * y + (cos(a) * r) ^ 2 < 6.2 then
					star(0.05 + (i % 3) * 0.03, C(cos(a) * r, y, 0.06), b, rgb(255, 246, 214), 0.02)
				end
			end
			local out: { Vector2 } = {}
			for i = 0, 12 do
				local a = -pi * 0.62 + i / 12 * pi * 1.24
				table.insert(out, V2(cos(a) * 0.62, sin(a) * 0.62))
			end
			-- crescent: two half rings, joined in pieces, because it is not star-shaped
			for i = 1, #out - 1 do
				local p, q = out[i], out[i + 1]
				local corners: { Vector2 } =
					{ p, q, V2(q.X * 0.62 + 0.03, q.Y * 0.98), V2(p.X * 0.62 + 0.03, p.Y * 0.98) }
				local ids = {}
				for _, w in corners do
					table.insert(ids, b:vert(V(w.X * 0.9 - 0.9, w.Y * 0.9 + 1.0, 0.07), rgb(255, 240, 200)))
				end
				b:quad(ids[1], ids[2], ids[3], ids[4])
			end
			for _, w in { { -1.75, -1.55 }, { -0.55, -1.3 }, { 0.8, -1.65 }, { -0.85, -1.75 } } do
				b:box(V(0.16, 0.2, 0.02), 0.005, C(w[1], w[2], 0.09), rgb(255, 196, 96))
			end
		end)
		shape("windowframe", "paint", function(b)
			local ringed = {}
			for i = 0, 48 do
				local a = i / 48 * 2 * pi
				table.insert(ringed, V(cos(a) * 2.95, sin(a) * 2.95, 0.1))
			end
			b:tube(ringed, 0.3, 8, CREAM)
			b:box(V(0.18, 5.8, 0.18), 0.05, C(0, 0, 0.16), CREAM)
			b:box(V(5.8, 0.18, 0.18), 0.05, C(0, 0, 0.16), CREAM)
			b:box(V(4.4, 0.3, 1.1), 0.1, C(0, -3.15, 0.4), CREAM)
		end, 50, 6)
		shape("curtain", "linen", function(b)
			-- gathered at the top, tied at the side, falls again
			local rings = {}
			for i = 0, 18 do
				local k = i / 18
				local tie: number = tied(k)
				local wide = 2.5 * (1 - tie * 0.72) * (0.86 + k * 0.2)
				local shift = tie * 0.75 + k * 0.1
				local ring = {}
				for j = 0, 23 do
					local u = j / 23
					local fold = curl(u, tie)
					table.insert(ring, V(-shift + (u - 0.5) * wide, 3.9 - k * 8.2, 0.45 + fold))
				end
				for j = 23, 0, -1 do
					local u = j / 23
					local fold = curl(u, tie)
					table.insert(ring, V(-shift + (u - 0.5) * wide, 3.9 - k * 8.2, 0.37 + fold))
				end
				table.insert(rings, ring)
			end
			b:loft(rings, rgb(236, 112, 88), false, false)
			b:shade({ low = 0.72, high = 1.04, grain = 0.04, tint = rgb(90, 40, 80) })
			local tie = {}
			for i = 0, 18 do
				local a = i / 18 * 2 * pi
				table.insert(tie, V(-0.8 + cos(a) * 0.48, -1.18 + cos(a) * 0.14, 0.42 + sin(a) * 0.36))
			end
			b:tube(tie, 0.09, 6, GOLD)
		end, 60, 3)
		shape("rod", "paint", function(b)
			b:tube({ V(-4.7, 0, 0), V(4.7, 0, 0) }, 0.11, 10, HONEY)
			for _, s in { -1, 1 } do
				b:blob(V(0.46, 0.46, 0.46), 2, C(s * 4.8, 0, 0), GOLD)
			end
		end)
	end,
	function()
		shape("flag", "felt", function(b)
			b:extrude(
				{ V2(0.56, 0.72), V2(-0.56, 0.72), V2(-0.52, -0.3), V2(0, -0.78), V2(0.52, -0.3) },
				0.07,
				0.03,
				nil,
				rgb(255, 255, 255)
			)
			Make.dashes(b, {
				V(-0.46, 0.6, 0.05),
				V(-0.43, -0.24, 0.05),
				V(0, -0.64, 0.05),
				V(0.43, -0.24, 0.05),
				V(0.46, 0.6, 0.05),
			}, CREAM, 0.018, 0.1, 0.07)
		end, 40, 1.6)
		shape("slipper", "felt", function(b)
			local c = rgb(226, 104, 80)
			b:lathe(
				{ V2(0, 0), V2(0.42, 0), V2(0.45, 0.1), V2(0.42, 0.16), V2(0, 0.16) },
				18,
				C(0, 0, 0) * CFrame.fromMatrix(Vector3.zero, V(1, 0, 0), V(0, 1, 0), V(0, 0, 1.9)),
				rgb(250, 226, 190)
			)
			b:blob(V(0.92, 0.72, 1.05), 2, C(0, 0.24, 0.32), c, function(d)
				return if d.Y < -0.2 then 0.7 else 1
			end)
			b:blob(V(0.34, 0.34, 0.34), 1, C(0, 0.62, 0.4), CREAM)
		end, 70, 1.6)
		shape("stickers", "glow", function(b)
			for i = 0, 11 do
				local u, v = -11 + (i * 0.618 % 1) * 22, (i * 0.38 % 1) * 5.6
				star(0.2 + (i % 3) * 0.1, C(u, 0, v) * A(pi / 2, 0, i), b, rgb(222, 240, 190), 0.05)
			end
		end)
	end,
	function()
		shape("pot", "paint", function(b)
			local c = rgb(222, 116, 84)
			b:lathe({
				V2(0, 0),
				V2(0.72, 0),
				V2(0.92, 1.1),
				V2(1.06, 1.12),
				V2(1.08, 1.45),
				V2(0.94, 1.46),
				V2(0.9, 1.25),
				V2(0, 1.25),
			}, 26, nil, { c, c, c, CREAM, CREAM, CREAM, rgb(84, 58, 50), rgb(84, 58, 50) })
		end, 40, 5)
		shape("leaves", "felt", function(b)
			for i = 0, 9 do
				local a = i * 2.4
				local long = 1.7 + (i % 4) * 0.4
				local lean = 0.35 + (i % 3) * 0.28
				local rings = {}
				for k = 0, 9 do
					local t = k / 9
					local out = lean * t * t * long * 0.9 + t * 0.2
					local at = C(cos(a) * out, t * long * (1 - lean * 0.35 * t), sin(a) * out)
						* A(0, -a, 0)
						* A(0, 0, -lean * t * 1.3)
					table.insert(
						rings,
						Mesh.ring(
							at * A(pi / 2, 0, 0),
							0.13,
							0.72 * sin(math.clamp(t * 0.92 + 0.08, 0, 1) * pi) + 0.05,
							8
						)
					)
				end
				b:loft(rings, rgb(120, 178, 108):Lerp(rgb(70, 146, 120), (i % 5) / 5))
			end
			b:shade({ low = 0.65, high = 1.1, grain = 0.04 })
		end, 70, 2)
	end,
	function()
		shape("guesthand", "felt", function(b)
			b:blob(V(1.35, 0.75, 1.3), 2, nil, rgb(255, 240, 226))
			b:blob(V(0.5, 0.5, 0.75), 2, C(0.62, 0.1, 0.05) * A(0, 0.5, 0), rgb(255, 240, 226))
		end, 80, 1.6)
		shape("guesteye", "glow", function(b)
			b:blob(V(0.5, 0.26, 0.12), 2, nil, rgb(255, 228, 160), function(d)
				return if d.Y > 0.1 then 0.55 else 1
			end)
		end, 60, 1.6)
	end,
}
function Room.angle(seconds: number): number
	return seconds / 210 * 2 * pi
end

function Room.prepare(step: (() -> ())?)
	for _, fn in jobs do
		fn()
		if step then
			step()
		end
	end
	Attic.prepare()
end

-- ---------------------------------------------------------------- the clock
function Room.alarmClock(k: number): (Model, Model)
	local m, h = Make.figure("AlarmClock"), Make.figure("Hand")
	local size = V(k, k, k)
	sew(m, "clockbody", nil, size)
	sew(m, "clockface", nil, size)
	local brass = sew(m, "clockbrass", nil, size)
	if brass then
		brass.Reflectance = 0.12 -- real metal has nothing to mirror in here and turns brown
	end
	sew(h, "clockhandle", nil, size)
	local knob = sew(h, "clockknob", nil, size)
	if knob then
		knob.Name = "Knob"
		knob.CastShadow = false
	end
	local r = 1.9 * k
	local plate = Instance.new("Part")
	plate.Name = "Numbers"
	plate.Size = V(r * 2, r * 2, 0.05)
	plate.Transparency = 1
	Make.quiet(plate)
	plate.CastShadow = false
	Make.weld(m, plate, C(0, 0, 0.115 * k) * A(0, pi, 0))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100 / k
	gui.LightInfluence = 0.8
	gui.MaxDistance = 2000
	gui.Parent = plate
	for s = 30, 180, 30 do
		local a = Room.angle(s)
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5 + sin(a) * 0.365, 0.5 - cos(a) * 0.365)
		l.Size = UDim2.fromOffset(100, 50)
		l.BackgroundTransparency = 1
		l.FontFace = Font.new("rbxasset://fonts/families/ComicNeueAngular.json", Enum.FontWeight.Bold)
		l.TextSize = 54
		l.TextColor3 = INK
		l.Text = Config.clock(s)
		l.Parent = gui
	end
	return m, h
end

local clock = {
	face = CFrame.identity,
	radius = 1.9,
	body = Make.figure("AlarmClock"),
	pivot = Make.figure("Hand"),
	best = Make.figure("Best"),
	next = Make.figure("Next"),
}
Room.clock = clock

local shake = 0
function Room.hand(seconds: number)
	Make.move(clock.pivot, clock.face * A(0, 0, -Room.angle(seconds)))
end
-- a dark pin at your best, a golden one at the next mark
function Room.marks(best: number, next: number)
	clock.best.Parent = if best > 0 then folder else nil
	clock.next.Parent = if next > 0 then folder else nil
	Make.move(clock.best, clock.face * A(0, 0, -Room.angle(best)))
	Make.move(clock.next, clock.face * A(0, 0, -Room.angle(next)))
end
function Room.ring(k: number)
	shake = k
end

-- ---------------------------------------------------------------- the floor
type Board = { part: BasePart, home: CFrame, spin: Vector3, away: Vector3, far: number }
local boards: { Board } = {}
local moving: { BasePart } = {}
local places: { CFrame } = {}
local function layFloor()
	local n = 0
	for row = 0, 9 do
		local x = -13.5 + row * 3
		local z = -14 - (row * 2.6 % 5)
		while z < 17 do
			n += 1
			local p = stand("board", x, 0, z + 3.05)
			if p then
				p.Color = WALNUT:Lerp(HONEY, 0.15 + (n * 0.618 % 1) * 0.5)
				local a = n * 2.4
				table.insert(boards, {
					part = p,
					home = p.CFrame,
					spin = V(sin(a) * 1.5, cos(a * 1.7) * 0.8, sin(a * 2.3) * 1.5),
					away = V(x * 0.7, -1, (z + 3) * 0.7),
					far = 0,
				})
			end
			z += 6.15
		end
	end
	local rug = stand("rug", 0, 0, 7)
	if rug then
		table.insert(boards, { part = rug, home = rug.CFrame, spin = V(0.5, 0.6, -0.3), away = V(0, -1.4, 6), far = 0 })
	end
	for i, b in boards do
		moving[i], places[i] = b.part, b.home
	end
end
local apart = 0
function Room.floor(k: number, bed: Vector3)
	if k == apart then
		return
	end
	apart = k
	for i, b in boards do
		local rel = b.home.Position - (Room.origin + bed)
		local wait = math.min(math.sqrt(rel.X * rel.X + rel.Z * rel.Z) / 26, 0.62)
		local q = math.clamp((k * 1.62 - wait), 0, 1)
		local drop = q * q
		places[i] = CFrame.new(b.away * V(0.5, 46, 0.5) * drop)
			* b.home
			* A(b.spin.X * q * 1.6, b.spin.Y * q * 1.6, b.spin.Z * q * 1.6)
		b.part.Transparency = math.clamp((q - 0.72) / 0.28, 0, 1)
	end
	workspace:BulkMoveTo(moving, places, Enum.BulkMoveMode.FireCFrameChanged)
end

-- ---------------------------------------------------------------- beds
local beds: { [number]: { model: Model, floor: number, seen: number } } = {}
local guest = Make.figure("Guest")
local function bed(slot: number): Model
	local m = Make.figure("Bed")
	sew(m, "headboard")
	sew(m, "bedframe")
	sew(m, "bedstar")
	sew(m, "sheet")
	local q = sew(m, "blanket")
	if q then
		q.Name = "Blanket"
		q.DoubleSided = true
	end
	local a = sew(
		m,
		if slot % 2 == 1 then "cushion" else "cushionstripe",
		C(-0.2, 2.95, -3.85) * A(-0.6, 0.06, 0),
		V(2.15, 1.35, 1.25)
	)
	local b = sew(m, "cushionstripe", C(0.5, 3.55, -4.3) * A(-0.95, -0.16, 0.06), V(1.7, 1.2, 1.15))
	for _, p in { a, b } do
		if p then
			p.Color = CREAM
		end
	end
	return m
end

local wanted: { [number]: boolean }? = nil
local built = false
function Room.beds(slots: { [number]: boolean })
	if not built then -- who is there is known before anything is sewn
		wanted = slots
		return
	end
	for slot = 1, Config.Players do
		if slots[slot] and not beds[slot] then
			beds[slot] = { model = bed(slot), floor = Place.RoomY, seen = 1 }
			Room.bed(slot)
		elseif not slots[slot] and beds[slot] then
			beds[slot].model:Destroy()
			beds[slot] = nil
		end
	end
end
function Room.bed(slot: number, floor: number?)
	local b = beds[slot]
	if b then
		b.floor = floor or Place.RoomY
		b.model.Parent = if floor then workspace else folder
		Make.move(b.model, CFrame.new(Room.origin - V(0, Place.RoomY, 0) + Place.Beds[slot] + V(0, b.floor, 0)))
	end
end
function Room.see(slot: number, k: number)
	local b = beds[slot]
	if b and b.seen ~= k then
		b.seen = k
		for _, p in b.model:GetChildren() do
			if p:IsA("BasePart") and p.Name ~= "Root" then
				p.Transparency = 1 - (if p.Name == "Blanket" then k else math.clamp(k * 2 - 1, 0, 1))
			end
		end
	end
end
-- the plain blanket of a bed; on your own lies Moments/Quilt
function Room.cover(slot: number, on: boolean)
	local b = beds[slot]
	local q = b and b.model:FindFirstChild("Blanket")
	if q and q:IsA("BasePart") then
		q.LocalTransparencyModifier = if on then 0 else 1
	end
end
function Room.guest(on: boolean, slot: number)
	guest.Parent = if on then folder else nil
	Make.move(guest, Room.at(Place.Beds[slot].X, 0, Place.Beds[slot].Z + 5.6))
end

-- ---------------------------------------------------------------- everything else
local flags: { { part: Model, at: CFrame, seed: number } } = {}
local banner = Instance.new("Folder")
banner.Name = "Garland"
Room.garland = banner -- the name of the game on a string; .Parent = nil takes it down
local function garland()
	local FLAG = { rgb(226, 98, 78), rgb(92, 138, 186), rgb(238, 182, 88), rgb(108, 160, 128) }
	local n = 0
	banner.Parent = folder
	for row, words in { "SET THE", "ALARM" } do
		local a = if row == 1 then V(-7.1, 12.6, -11.7) else V(-5.6, 10.35, -11.7)
		local b = if row == 1 then V(3.7, 12.6, -11.7) else V(2.2, 10.35, -11.7)
		local function hang(k: number): Vector3
			return a:Lerp(b, k) - V(0, sin(k * pi) * 0.6, 0)
		end
		Make.shape("string" .. row, nil, function(q)
			local line = {}
			for i = 0, 24 do
				table.insert(line, hang(i / 24))
			end
			q:tube(line, 0.05, 6, CREAM)
			for _, p in { a, b } do
				q:blob(V(0.2, 0.2, 0.2), 1, C(p), GOLD)
			end
		end)
		Make.copy("string" .. row, Room.at(0, 0, 0), banner)
		for i = 1, #words do
			local ch = words:sub(i, i)
			if ch ~= " " then
				n += 1
				local k = (i - 0.5) / #words
				local m = Make.figure("Flag")
				local p = sew(m, "flag", C(0, -0.8, 0), V(1.14, 1.14, 1.14))
				if p then
					p.Color = FLAG[n % #FLAG + 1]
				end
				local plate = Instance.new("Part")
				plate.Size = V(1.3, 1.4, 0.02)
				plate.Transparency = 1
				Make.quiet(plate)
				plate.CastShadow = false
				Make.weld(m, plate, C(0, -0.72, 0.08) * A(0, pi, 0))
				local gui = Instance.new("SurfaceGui")
				gui.Face = Enum.NormalId.Front
				gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
				gui.PixelsPerStud = 90
				gui.LightInfluence = 0.75
				gui.Parent = plate
				local l = Instance.new("TextLabel")
				l.BackgroundTransparency = 1
				l.Size = UDim2.fromScale(1, 1)
				l.FontFace = Font.new("rbxasset://fonts/families/FredokaOne.json")
				l.TextSize = 98
				l.TextColor3 = CREAM
				l.Text = ch
				l.Parent = gui
				local at = CFrame.new(hang(k)) * A(0, 0, (0.5 - k) * -0.3)
				m.Parent = banner
				table.insert(flags, { part = m, at = Room.at(0, 0, 0) * at, seed = (i + row * 3) * 0.9 })
			end
		end
	end
end

local lampLight: PointLight? = nil
local lampSkin: SurfaceAppearance? = nil
local fillLight: PointLight? = nil
local lampK = 1
function Room.lamp(k: number)
	if k ~= lampK then
		lampK = k
		if lampLight then
			lampLight.Brightness = 1.55 * k
		end
		if fillLight then
			fillLight.Brightness = 0.42 * k
		end
		if lampSkin then
			(lampSkin :: any).EmissiveStrength = 0.02 + 0.8 * k
		end
	end
end

local frontLight: SpotLight? = nil
-- the light from where you look; 0 only the lamp
function Room.front(k: number)
	if frontLight and math.abs(frontLight.Brightness - 0.9 * k) > 0.004 then
		frontLight.Brightness = 0.9 * k
	end
end
function Room.build(origin: Vector3)
	Room.origin = origin + V(0, Place.RoomY, 0)
	local s = Place.Room
	layFloor()
	stand("wall", 0, s.Y / 2, -s.Z / 2, 0, WALL)
	stand("panels", 0, 0, -s.Z / 2 + 0.35)
	for _, x in { -1, 1 } do
		stand("wall", x * s.X / 2, s.Y / 2, 1.4, -x * pi / 2, WALL:Lerp(rgb(70, 104, 140), 0.35))
		stand("panels", x * (s.X / 2 - 0.35), 0, 1.4, -x * pi / 2)
	end
	-- an attic: the ceiling comes down at both sides, on beams
	for _, q in { { 0, s.Y, 17.6, 0 }, { -11.8, 11.35, 8.6, 0.69 }, { 11.8, 11.35, 8.6, -0.69 } } do
		local p = Make.copy("lid", Room.at(q[1], q[2], 1.4) * A(0, 0, q[4]), folder)
		if p then
			p.Size *= V(q[3] / 17.6, 1, 1)
			p.Color = rgb(192, 150, 122)
		end
	end
	for _, x in { -8.5, 8.5 } do
		stand("beam", x, s.Y - 0.35, 1.4)
	end
	local cross = Make.copy("beam", Room.at(0, s.Y - 0.5, -10.2) * A(0, pi / 2, 0), folder)
	if cross then
		cross.Size *= V(1, 1, 0.64)
	end
	local st = stand("stickers", 0, s.Y - 0.2, -7)
	if st then
		st.CastShadow = false
	end
	for _, k in { "skylight", "skypane", "snow" } do
		local up = if k == "skylight" then -0.22 elseif k == "skypane" then -0.17 else -0.19
		local p = Make.copy(k, Room.at(11.8, 11.35, -4.4) * A(0, 0, -0.69) * C(0.6, up, 0) * A(0, pi / 2, 0), folder)
		if p and k ~= "skylight" then
			p.CastShadow = false
			if k == "skypane" then
				p.Material = Enum.Material.Neon
				p.DoubleSided = true
			end
		end
	end
	-- the window
	local wx, wy, wz = 8.2, 7.9, -s.Z / 2 + 0.3
	for _, k in { "nightsky", "roofs", "nightlights" } do
		local p = stand(k, wx, wy, wz)
		if p then
			p.Material = Enum.Material.Neon
			p.CastShadow = false
			if k == "nightlights" then
				p.DoubleSided = true
			end
		end
	end
	stand("windowframe", wx, wy, wz)
	stand("rod", wx, wy + 3.95, wz + 0.6)
	stand("curtain", wx - 3.4, wy + 0.1, wz + 0.1)
	local other = Make.shape("curtain2", "linen", function(b)
		-- the same, the other way round
		local rings = {}
		for i = 0, 18 do
			local k = i / 18
			local tie: number = tied(k)
			local wide = 2.5 * (1 - tie * 0.72) * (0.86 + k * 0.2)
			local shift = tie * 0.75 + k * 0.1
			local ring = {}
			for j = 0, 47 do
				local front = j < 24
				local u: number = if front then j / 23 else (47 - j) / 23
				local fold = curl(u, tie)
				table.insert(ring, V(shift + (u - 0.5) * wide, 3.9 - k * 8.2, (if front then 0.45 else 0.37) + fold))
			end
			table.insert(rings, ring)
		end
		b:loft(rings, rgb(236, 112, 88), false, false)
		b:shade({ low = 0.72, high = 1.04, grain = 0.04, tint = rgb(90, 40, 80) })
		local tie = {}
		for i = 0, 18 do
			local a = i / 18 * 2 * pi
			table.insert(tie, V(0.8 + cos(a) * 0.48, -1.18 + cos(a) * 0.14, 0.42 + sin(a) * 0.36))
		end
		b:tube(tie, 0.09, 6, GOLD)
	end, 60, 3)
	if other then
		stand("curtain2", wx + 3.4, wy + 0.1, wz + 0.1)
	end
	local beam = Instance.new("Part")
	beam.Size = V(0.2, 0.2, 0.2)
	beam.Transparency = 1
	beam.Anchored = true
	Make.quiet(beam)
	beam.CFrame = CFrame.lookAt(Room.at(wx, wy, wz + 1).Position, Room.at(3, 0, 4).Position)
	beam.Parent = folder
	local moonlight = Instance.new("SpotLight")
	moonlight.Color = rgb(130, 160, 255)
	moonlight.Brightness = 2.2
	moonlight.Range = 30
	moonlight.Angle = 62
	moonlight.Parent = beam
	-- the lamp on its little table
	stand("bedside", -5.2, 0, -9.6)
	stand("lampbase", -5.2, 2.62, -9.8)
	local shade = stand("lampshade", -5.2, 2.62, -9.8)
	if shade then
		shade.CastShadow = false
		shade.DoubleSided = true
		lampSkin = shade:FindFirstChildOfClass("SurfaceAppearance")
		lampLight = Make.light(shade, rgb(255, 196, 136), 1.55, 40, true)
	end
	local fill = Instance.new("Part")
	fill.Size = V(0.2, 0.2, 0.2)
	fill.Anchored = true
	fill.Transparency = 1
	Make.quiet(fill)
	fill.CFrame = Room.at(-1, 11, 10)
	fill.Parent = folder
	fillLight = Make.light(fill, rgb(255, 214, 186), 0.42, 36)
	-- soft light from where you look: faces, the clock and what you brought home would be dark against the lamp
	local front = Instance.new("SpotLight")
	front.Color = rgb(255, 226, 200)
	front.Brightness = 0.9
	front.Range = 46
	front.Angle = 74
	front.Face = Enum.NormalId.Front
	front.Parent = fill
	frontLight = front
	fill.CFrame = CFrame.lookAt(Room.at(5, 10.5, 15.5).Position, Room.at(-1.5, 3, -3).Position)
	-- the plant that is always thirsty
	stand("pot", 12.4, 0, -9.6)
	local plant = Make.figure("Plant")
	sew(plant, "leaves")
	Make.move(plant, Room.at(12.4, 1.2, -9.6))
	plant.Parent = folder
	Room.plant = plant
	stand("slipper", 4.1, 0, 0.6, pi + 0.3)
	stand("slipper", 5.1, 0, 0.2, pi - 0.1)
	garland()
	Attic.build(Room.at, folder)
	-- the clock, on its stool, looks at you
	stand("stool", -5.2, 0, 6.2, 0.4)
	clock.face = Room.at(-5.2, 4.98, 6.6) * A(0, 0.32, 0) * A(-0.1, 0, 0)
	clock.body, clock.pivot = Room.alarmClock(1)
	clock.body.Parent = folder
	clock.pivot.Parent = folder
	Make.move(clock.body, clock.face)
	Make.shape("pinbest", "paint", function(b)
		b:blob(V(0.36, 0.36, 0.3), 2, C(0, 2.2, 0.32), INK)
	end)
	Make.shape("pinnext", "glow", function(b)
		star(0.34, C(0, 2.2, 0.36), b, rgb(255, 214, 110), 0.16)
	end)
	sew(clock.best, "pinbest")
	sew(clock.next, "pinnext")
	Room.hand(Config.AlarmMin)
	Room.marks(0, 0)
	-- somebody lives under your bed
	for _, x in { -1, 1 } do
		sew(guest, "guesteye", C(x * 0.62, 0.95, -0.1))
		sew(guest, "guesthand", C(x * 1.7, 0.4, 0.75), V(x, 1, 1):Abs())
	end
	for _, b in boards do
		b.part.CastShadow = false
	end
	built = true
	if wanted then
		Room.beds(wanted)
	end
end
Room.plant = nil :: Model?

function Room.show(on: boolean)
	folder.Parent = if on then workspace else nil
end

-- the clock trembles when it rings, the eyes under the bed blink, the little flags move in the draught
function Room.step(t: number)
	Attic.step(t)
	if clock.body.Parent and shake > 0 then
		local w = shake * sin(t * 60) * 0.05
		Make.move(clock.body, clock.face * CFrame.new(w, 0, 0) * A(0, 0, w))
	end
	for _, f in flags do
		Make.move(f.part, f.at * A(sin(t * 1.1 + f.seed) * 0.05 + 0.04, 0, sin(t * 0.8 + f.seed * 1.3) * 0.03))
	end
	if guest.Parent then
		local blink = if (t % 4.7) < 0.14 then 1 else 0
		for _, p in guest:GetChildren() do
			if p:IsA("BasePart") and p.Name == "guesteye" then
				p.LocalTransparencyModifier = blink
			end
		end
	end
end

return Room
