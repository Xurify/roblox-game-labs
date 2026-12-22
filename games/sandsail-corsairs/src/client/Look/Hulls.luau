--!strict
--!native
-- Hulls: the sculpted parts of every sand-walker. Dhow hulls with painted eyes, patchwork sails,
-- insect legs, guns, and the bits that upgrades bolt on. Deck-local space: +Y up, bow at -Z, deck top 0.5.
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Ink = require(script.Parent.Ink)

local Hulls = {}
type B = Mesh.Builder
local V, C, K = Vector3.new, Color3.fromRGB, Ink.C

export type Spec = {
	w: number,
	l: number,
	band: Color3, -- painted strake
	band2: Color3,
	wood: Color3,
	keel: Color3,
	cap: Color3,
	eye: Color3,
	prow: string, -- "scroll" | "tusk" | "horn" | "shell"
	bow: number, -- overhang ahead of the deck
	depth: number,
	legs: number, -- pairs
	leg1: Color3,
	leg2: Color3,
	patches: boolean?,
}

Hulls.specs = {
	corsair = {
		w = 18,
		l = 40,
		band = K.saffron,
		band2 = K.teal,
		wood = C(204, 122, 82),
		keel = C(120, 62, 74),
		cap = K.cream,
		eye = K.teal,
		prow = "scroll",
		bow = 13,
		depth = 7,
		legs = 3,
		leg1 = K.indigo,
		leg2 = C(238, 124, 82),
	},
	raider = {
		w = 12,
		l = 28,
		band = C(66, 40, 68),
		band2 = C(214, 62, 62),
		wood = C(150, 62, 66),
		keel = C(66, 36, 62),
		cap = K.bone,
		eye = C(255, 210, 70),
		prow = "tusk",
		bow = 9,
		depth = 5.5,
		legs = 2,
		leg1 = C(74, 44, 74),
		leg2 = C(206, 66, 62),
		patches = true,
	},
	-- raiders come in three shapes; the server keeps one hit box for all of them
	raider_broad = {
		w = 19,
		l = 30,
		band = C(206, 112, 48),
		band2 = C(66, 40, 68),
		wood = C(168, 92, 62),
		keel = C(74, 42, 58),
		cap = K.bone,
		eye = C(255, 210, 70),
		prow = "shell",
		bow = 6,
		depth = 8,
		legs = 3,
		leg1 = C(74, 44, 74),
		leg2 = C(214, 120, 58),
		patches = true,
	},
	raider_tall = {
		w = 11,
		l = 38,
		band = C(214, 62, 62),
		band2 = K.bone,
		wood = C(92, 48, 78),
		keel = C(48, 28, 54),
		cap = C(255, 210, 70),
		eye = C(255, 90, 70),
		prow = "horn",
		bow = 15,
		depth = 5.5,
		legs = 3,
		leg1 = C(74, 44, 74),
		leg2 = C(206, 66, 62),
	},
	escort = {
		w = 14,
		l = 32,
		band = C(46, 64, 128),
		band2 = C(255, 199, 114),
		wood = C(116, 98, 150),
		keel = C(52, 40, 86),
		cap = C(255, 214, 140),
		eye = C(255, 120, 80),
		prow = "horn",
		bow = 11,
		depth = 6.5,
		legs = 3,
		leg1 = C(52, 48, 104),
		leg2 = C(130, 116, 176),
	},
	caravan = {
		w = 24,
		l = 56,
		band = C(236, 104, 84),
		band2 = K.cream,
		wood = C(232, 172, 92),
		keel = C(140, 78, 72),
		cap = C(120, 70, 92),
		eye = C(120, 70, 92),
		prow = "shell",
		bow = 10,
		depth = 9,
		legs = 4,
		leg1 = C(158, 88, 92),
		leg2 = C(244, 186, 108),
	},
} :: { [string]: Spec }

local function lerp(a: number, b: number, t: number): number
	return a + (b - a) * t
end

-- half width, rail height, keel height, z at station t (0 stern .. 1 bow tip)
local function station(s: Spec, t: number): (number, number, number, number)
	local z = lerp(s.l / 2 + 2.5, -s.l / 2 - s.bow, t)
	local hw = s.w / 2 + 0.5
	local k = math.clamp((t - 0.6) / 0.4, 0, 1)
	hw *= (1 - k ^ 2.3) ^ 0.75
	hw *= lerp(0.8, 1, math.clamp(t / 0.16, 0, 1) ^ 0.7)
	local rail = 3.3 + 3.1 * math.clamp(1 - t / 0.2, 0, 1) ^ 1.5 + 6.5 * math.clamp((t - 0.62) / 0.38, 0, 1) ^ 2
	local keel = -s.depth + 3.4 * math.clamp(1 - t / 0.25, 0, 1) ^ 1.6 + (s.depth + 4.5) * k ^ 1.7
	return hw, rail, math.min(keel, rail - 1), z
end

local FORM = { { 0, 0.97 }, { 0.06, 1.03 }, { 0.3, 1.04 }, { 0.36, 1.0 }, { 0.58, 0.9 }, { 0.8, 0.62 }, { 1, 0.05 } }

local function strakeColor(s: Spec, row: number): Color3
	if row == 1 then
		return s.cap
	elseif row == 2 then
		-- a zigzag of the second colour runs along the painted band near the bow
		return s.band
	elseif row == 3 then
		return s.band2
	elseif row == 4 then
		return s.wood
	elseif row == 5 then
		return s.wood:Lerp(s.keel, 0.3)
	end
	return s.keel
end

local function skinPoint(s: Spec, t: number, v: number, side: number, out: number): Vector3
	local hw, rail, keel, z = station(s, t)
	local f = FORM[#FORM][2]
	for i = 1, #FORM - 1 do
		if v >= FORM[i][1] and v <= FORM[i + 1][1] then
			f = lerp(FORM[i][2], FORM[i + 1][2], (v - FORM[i][1]) / (FORM[i + 1][1] - FORM[i][1]))
			break
		end
	end
	return V(side * (hw * f + out), lerp(rail, keel, v), z)
end

local STEPS = 22

function Hulls.hull(kind: string): () -> MeshPart?
	local s = Hulls.specs[kind]
	return function()
		local b = Mesh.new()
		local rng = Random.new(#kind * 91)
		-- outer skin, strake by strake so the paint has clean edges
		for _, side in { -1, 1 } do
			for row = 1, #FORM - 1 do
				local prev: { number }? = nil
				for i = 0, STEPS do
					local t = i / STEPS
					local col = strakeColor(s, row)
					if s.patches and row >= 4 and rng:NextNumber() < 0.2 then
						col = if rng:NextNumber() < 0.5 then K.woodPale else C(196, 96, 64)
					end
					local cur = {
						b:vert(skinPoint(s, t, FORM[row][1], side, 0), col),
						b:vert(skinPoint(s, t, FORM[row + 1][1], side, 0), col),
					}
					if prev then
						if side == 1 then
							b:quad(prev[1], prev[2], cur[2], cur[1])
						else
							b:quad(prev[1], cur[1], cur[2], prev[2])
						end
					end
					prev = cur
				end
			end
			-- bulwark top and inner skin
			local prev: { number }? = nil
			for i = 0, STEPS - 1 do
				local t = i / STEPS
				local hw, rail, keel, z = station(s, t)
				local ix = math.max(0.02, hw - 0.9)
				local foot = keel + (rail - keel) * 0.42
				local low = if foot > 0.6 then foot - 0.1 else 0.5
				local cur = {
					b:vert(skinPoint(s, t, 0, side, 0), s.cap),
					b:vert(V(side * ix, rail, z), s.cap),
					b:vert(V(side * ix, rail - 0.1, z), s.wood:Lerp(K.plum, 0.25)),
					b:vert(
						V(side * math.min(ix, if foot > 0.6 then hw * 0.84 else ix), math.min(rail - 0.2, low), z),
						s.wood:Lerp(K.plum, 0.45)
					),
				}
				if prev then
					for _, k in { 1, 3 } do
						if side == 1 then
							b:quad(prev[k], cur[k], cur[k + 1], prev[k + 1])
						else
							b:quad(prev[k], prev[k + 1], cur[k + 1], cur[k])
						end
					end
				end
				prev = cur
			end
		end
		-- transom: closes the stern with a warm cabin window
		do
			local fan = {}
			for _, side in { 1, -1 } do
				for r = 1, #FORM do
					local row = if side == 1 then r else #FORM + 1 - r
					table.insert(fan, b:vert(skinPoint(s, 0, FORM[row][1], side, 0), s.wood))
				end
			end
			local _, rail, keel, z = station(s, 0)
			local mid = b:vert(V(0, (rail + keel) / 2, z), s.wood)
			for i = 1, #fan do
				b:tri(mid, fan[i], fan[i % #fan + 1])
			end
			local ww = s.w * 0.16
			for _, x in { -1, 0, 1 } do
				b:box(V(ww + 0.7, 3.2, 0.5), 0.12, CFrame.new(x * ww * 1.5, rail - 3.1, z + 0.1), s.cap)
				b:box(V(ww, 2.5, 0.5), 0.1, CFrame.new(x * ww * 1.5, rail - 3.1, z + 0.28), C(255, 214, 120))
			end
			b:box(V(s.w * 0.9, 0.7, 0.9), 0.15, CFrame.new(0, rail + 0.2, z), s.band2)
			b:box(V(s.w * 0.78, 0.6, 0.7), 0.15, CFrame.new(0, rail - 5.2, z + 0.1), s.band)
		end
		-- deck planks
		do
			-- the floor climbs with the keel at the bow, so it never pokes out below
			local function floorAt(t: number): (number, number, number)
				local hw, rail, keel, z = station(s, t)
				local y = math.max(0.58, keel + (rail - keel) * 0.42)
				return hw * (if y > 0.6 then 0.86 else 1), y, z
			end
			local pw = 2
			local n = math.ceil(s.w / pw)
			local tones = { C(236, 194, 150), C(222, 176, 136), C(244, 204, 160), C(214, 166, 130) }
			for j = 0, n - 1 do
				local x0, x1 = -s.w / 2 + j * pw + 0.06, -s.w / 2 + (j + 1) * pw - 0.06
				local prev: { number }? = nil
				local tone = tones[(j * 7) % 4 + 1]
				for i = 0, STEPS - 2 do
					local hw, fy, z = floorAt(i / STEPS)
					local lim = math.max(0, hw - 0.6)
					if (i + j * 5) % 9 == 0 then
						tone = tones[rng:NextInteger(1, 4)]
						prev = nil
						if i > 0 then
							local hw0, yp, zp = floorAt((i - 1) / STEPS)
							local l0 = math.max(0, hw0 - 0.6)
							prev = {
								b:vert(V(math.clamp(x0, -l0, l0), yp, zp - 0.12), tone),
								b:vert(V(math.clamp(x1, -l0, l0), yp, zp - 0.12), tone),
							}
						end
					end
					local a, e = math.clamp(x0, -lim, lim), math.clamp(x1, -lim, lim)
					local cur = { b:vert(V(a, fy, z), tone), b:vert(V(e, fy, z), tone) }
					if prev and e - a > 0.02 then
						b:quad(prev[1], prev[2], cur[2], cur[1])
					end
					prev = cur
				end
			end
			-- dark underlay gives the plank gaps their ink
			local prev: { number }? = nil
			for i = 0, STEPS - 1 do
				local hw, fy, z = floorAt(i / STEPS)
				local hx = math.max(0, hw - 0.5)
				local cur = { b:vert(V(-hx, fy - 0.08, z), K.plumDeep), b:vert(V(hx, fy - 0.08, z), K.plumDeep) }
				if prev then
					b:quad(prev[1], prev[2], cur[2], cur[1])
				end
				prev = cur
			end
		end
		-- drawn seams along the strakes
		for _, side in { -1, 1 } do
			for _, v in { 0.36, 0.58, 0.8 } do
				local prev: { number }? = nil
				for i = 0, STEPS - 1 do
					local t = i / STEPS
					local wob = 0.05 * math.sin(i * 1.7 + v * 20)
					local p = skinPoint(s, t, v + wob * 0.08, side, 0.07)
					local cur = { b:vert(p + V(0, 0.1 + wob, 0), K.ink), b:vert(p - V(0, 0.1 - wob, 0), K.ink) }
					if prev then
						if side == 1 then
							b:quad(prev[1], prev[2], cur[2], cur[1])
						else
							b:quad(prev[1], cur[1], cur[2], prev[2])
						end
					end
					prev = cur
				end
			end
			-- painted chevrons on the band
			for i = 1, math.floor(s.l / 4.4) do
				local t0 = i / (s.l / 4.4 + 3)
				local dt = 0.03
				local a = b:vert(skinPoint(s, t0 - dt, 0.29, side, 0.08), s.band2)
				local c = b:vert(skinPoint(s, t0 + dt, 0.29, side, 0.08), s.band2)
				local d = b:vert(skinPoint(s, t0, 0.13, side, 0.08), s.band2)
				if side == 1 then
					b:tri(a, c, d)
				else
					b:tri(a, d, c)
				end
			end
			-- the painted eye: every walker looks where it is going
			local te = 0.8
			local size = s.w / 18
			local at = skinPoint(s, te, 0.42, side, 0.16)
			local ahead = skinPoint(s, te + 0.05, 0.42, side, 0.16)
			local below = skinPoint(s, te, 0.55, side, 0.16)
			local fx = (ahead - at).Unit
			local fy = (at - below).Unit
			local fz = fx:Cross(fy).Unit * side
			fz = if fz.X * side < 0 then -fz else fz
			local function disc(rx: number, ry: number, off: Vector3, lift: number, col: Color3, almond: boolean?)
				local m = b:vert(at + off + fz * lift, col)
				local ring = {}
				for q = 0, 15 do
					local an = q / 16 * math.pi * 2
					local x, y = math.cos(an) * rx, math.sin(an) * ry
					if almond then
						y *= 1 - math.abs(math.cos(an)) ^ 3 * 0.55
					end
					table.insert(ring, b:vert(at + off + fx * x + fy * y + fz * lift, col))
				end
				for q = 1, 16 do
					local r1, r2 = ring[q], ring[q % 16 + 1]
					local nrm = (b.p[r1] - b.p[m]):Cross(b.p[r2] - b.p[m])
					if nrm:Dot(fz) > 0 then
						b:tri(m, r1, r2)
					else
						b:tri(m, r2, r1)
					end
				end
			end
			disc(3.1 * size, 1.9 * size, V(0, 0, 0), 0.1, K.ink, true)
			disc(2.7 * size, 1.55 * size, V(0, 0, 0), 0.2, K.cream, true)
			disc(1.15 * size, 1.25 * size, fx * 0.5 * size, 0.3, s.eye)
			disc(0.62 * size, 0.72 * size, fx * 0.62 * size, 0.4, K.ink)
			disc(0.24 * size, 0.24 * size, (fx * 0.9 + fy * 0.34) * size, 0.5, K.cream)
		end
		-- prow
		local _, tipRail, _, tipZ = station(s, 1)
		local tip = V(0, tipRail - 1.2, tipZ + 1.4)
		if s.prow == "scroll" then
			local path = {}
			for i = 0, 16 do
				local a = i / 16
				local ang = -0.5 + a * 5.2
				local r = 3.4 * (1 - a * 0.62)
				table.insert(path, tip + V(0, 3.2 + math.sin(ang) * r + a * 0.6, -2.4 - math.cos(ang) * r + 2.6))
			end
			table.insert(path, 1, tip + V(0, -2.2, 1.8))
			b:tube(path, function(t: number)
				return 1.15 - 0.75 * t
			end, 8, K.saffron)
			b:lathe(
				{ Vector2.new(1.3, -0.4), Vector2.new(1.45, 0), Vector2.new(1.3, 0.4) },
				8,
				CFrame.new(tip + V(0, 0.6, 0.6)) * CFrame.Angles(math.rad(-25), 0, 0),
				K.cream
			)
		elseif s.prow == "tusk" then
			for _, side in { -1, 1 } do
				b:tube(
					Mesh.curve({
						tip + V(side * 1.2, -1.6, 3),
						tip + V(side * 3.2, -1.8, -1),
						tip + V(side * 3, 0.6, -4.6),
						tip + V(side * 1.2, 3.2, -6),
					}, 4),
					function(t: number)
						return 0.95 * (1 - t) + 0.06
					end,
					7,
					K.bone
				)
			end
			b:tube({ tip + V(0, -0.6, 1), tip + V(0, 2.2, -1), tip + V(0, 5.6, -0.4) }, function(t: number)
				return 0.9 * (1 - t) + 0.05
			end, 7, C(214, 62, 62))
		elseif s.prow == "horn" then
			b:tube(
				Mesh.curve({ tip + V(0, -1.5, 2), tip + V(0, 1.5, -2.5), tip + V(0, 6, -4), tip + V(0, 10, -2.4) }, 5),
				function(t: number)
					return 1.5 * (1 - t) + 0.05
				end,
				8,
				C(255, 199, 114)
			)
		else
			b:lathe({
				Vector2.new(0, -2.4),
				Vector2.new(2.2, -1.6),
				Vector2.new(3, 0),
				Vector2.new(2.4, 1.4),
				Vector2.new(0, 2.4),
			}, 12, CFrame.new(tip) * CFrame.Angles(math.rad(-90), 0, 0), C(236, 104, 84))
			for _, side in { -1, 1 } do
				b:tube(
					Mesh.curve({ tip + V(side, 1, -1), tip + V(side * 2.4, 5, -3), tip + V(side * 5, 7, -6) }, 5),
					function(t: number)
						return 0.35 * (1 - t * 0.7)
					end,
					6,
					K.ink
				)
				b:blob(V(1.3, 1.3, 1.3), 1, CFrame.new(tip + V(side * 5, 7, -6)), K.saffron)
			end
		end
		-- gun ports, hips and cleats
		for i = 1, s.legs do
			local z = Hulls.legZ(s, i, s.legs)
			for _, side in { -1, 1 } do
				b:lathe({
					Vector2.new(0, -0.6),
					Vector2.new(1.7, -0.5),
					Vector2.new(2, 0.3),
					Vector2.new(1.5, 1.2),
					Vector2.new(0, 1.5),
				}, 10, CFrame.new(side * (s.w / 2 - 0.9), -3.2, z) * CFrame.Angles(0, 0, side * math.rad(-90)), K.brass)
			end
		end
		if kind == "caravan" then
			-- a great domed cargo shell, segmented like a beetle
			for i = 0, 3 do
				local z = 14 - i * 8.6
				local r = 9.6 - math.abs(i - 1.3) * 0.9
				local pts = {}
				for q = 0, 6 do
					local a = q / 6 * math.pi / 2
					table.insert(pts, Vector2.new(math.cos(a) * r, math.sin(a) * r * 0.92 + 0.5))
				end
				local start = #b.p
				b:lathe(pts, 14, CFrame.new(0, 0, 0), if i % 2 == 0 then C(236, 104, 84) else C(247, 150, 90))
				for q = start + 1, #b.p do
					local p = b.p[q]
					b.p[q] = V(p.X, p.Y, p.Z * 0.62 + z)
				end
			end
		end
		return Ink.done(b, { line = 0.17, name = "Hull", smooth = 40, low = 0.8 })
	end
end

function Hulls.legZ(s: Spec, i: number, pairs: number): number
	return (i - (pairs + 1) / 2) * (s.l * 0.64 / math.max(1, pairs - 1))
end

-- Rigging: mast, yard, crow's nest, shrouds. n decides which mast of the set it is.
function Hulls.mast(height: number, nest: boolean, wide: number, col: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		Ink.pole(b, V(0, 0, 0), V(0, height, 0), 0.85, 0.42, col, 9)
		for _, y in { 1.2, height * 0.45, height * 0.8 } do
			b:lathe({
				Vector2.new(0.8, y - 0.35),
				Vector2.new(1.05, y - 0.2),
				Vector2.new(1.05, y + 0.2),
				Vector2.new(0.7, y + 0.35),
			}, 9, nil, K.brass)
		end
		Ink.pole(b, V(-wide / 2 - 1.4, height * 0.9 - 0.8, -0.9), V(0, height * 0.93, -0.9), 0.25, 0.48, K.woodDark, 7)
		Ink.pole(b, V(0, height * 0.93, -0.9), V(wide / 2 + 1.4, height * 0.9 - 0.8, -0.9), 0.48, 0.25, K.woodDark, 7)
		if nest then
			b:lathe({
				Vector2.new(0.4, height * 0.96),
				Vector2.new(2, height * 0.985),
				Vector2.new(2.3, height * 0.985 + 1.7),
				Vector2.new(2.05, height * 0.985 + 1.7),
				Vector2.new(1.8, height * 0.985 + 0.3),
				Vector2.new(0, height * 0.985 + 0.3),
			}, 10, nil, K.saffron)
		end
		b:lathe(
			{ Vector2.new(0, height + 0.9), Vector2.new(0.55, height + 0.3), Vector2.new(0, height - 0.4) },
			8,
			nil,
			K.brass
		)
		for _, side in { -1, 1 } do
			for _, z in { -3, 3 } do
				b:tube({ V(side * wide * 0.46, 2.4, z), V(side * 0.3, height * 0.82, 0) }, 0.09, 4, K.ink)
			end
			for q = 1, 5 do
				local t = q / 7
				local a = V(side * wide * 0.46, 2.4, -3):Lerp(V(side * 0.3, height * 0.82, 0), t)
				local e = V(side * wide * 0.46, 2.4, 3):Lerp(V(side * 0.3, height * 0.82, 0), t)
				b:tube({ a, e }, 0.07, 4, K.ink)
			end
		end
		return Ink.done(b, { line = 0.11, name = "Mast" })
	end
end

export type Cloth = { c1: Color3, c2: Color3, c3: Color3, torn: boolean?, emblem: string?, mark: Color3? }

-- A patchwork square sail hanging from y=0 down to -h, belly toward -Z (depth 1 at full).
function Hulls.sail(w: number, h: number, cloth: Cloth, seed: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local rng = Random.new(seed)
		local NX, NY = 14, 12
		local belly = w * 0.26
		local function at(u: number, v: number, off: number): Vector3
			local half = w / 2 * lerp(0.92, 1.12, v)
			local x = (u - 0.5) * 2 * half
			local z = -belly * math.sin(math.pi * math.clamp(v * 0.9 + 0.1, 0, 1)) * (1 - ((u - 0.5) * 2) ^ 2 * 0.75)
			local y = -h * v + (if v >= 0.999 then math.sin(u * math.pi) * h * 0.1 else 0)
			return V(x, y, z + off)
		end
		local patch: { [number]: Color3 } = {}
		for _ = 1, 3 do
			local gx, gy = rng:NextInteger(0, 6), rng:NextInteger(0, 3)
			patch[gx * 10 + gy] = if rng:NextNumber() < 0.5 then cloth.c3 else cloth.c1:Lerp(K.plum, 0.25)
		end
		local hole: { [number]: boolean } = {}
		if cloth.torn then
			for _ = 1, 5 do
				hole[rng:NextInteger(1, NX - 2) * 100 + rng:NextInteger(4, NY - 1)] = true
			end
		end
		for i = 0, NX - 1 do
			for j = 0, NY - 1 do
				if hole[i * 100 + j] then
					continue
				end
				local stripe = math.floor(i / 2)
				local col = if stripe % 2 == 0 then cloth.c1 else cloth.c2
				col = patch[stripe * 10 + math.floor(j / 3)] or col
				local u0, u1, v0, v1 = i / NX, (i + 1) / NX, j / NY, (j + 1) / NY
				local v1a, v1b = v1, v1
				if cloth.torn and j == NY - 1 then
					v1a += (i % 2) * 0.09
					v1b += ((i + 1) % 2) * 0.09
				end
				local shade = col:Lerp(K.plum, 0.1 * (j / NY))
				local f = { at(u0, v0, 0), at(u1, v0, 0), at(u1, v1b, 0), at(u0, v1a, 0) }
				local ids = {}
				for q = 1, 4 do
					ids[q] = b:vert(f[q], shade)
				end
				b:quad(ids[1], ids[2], ids[3], ids[4]) -- faces -Z
				local dark = shade:Lerp(K.plum, 0.3)
				for q = 1, 4 do
					ids[q] = b:vert(f[q] + V(0, 0, 0.32), dark)
				end
				b:quad(ids[1], ids[4], ids[3], ids[2])
			end
		end
		-- emblem laid over the belly, both sides
		local mark = cloth.mark or K.cream
		local function shape(points: { Vector2 }, col: Color3, lift: number)
			for _, face in { -1, 1 } do
				local off = if face < 0 then -lift else 0.32 + lift
				local mid = b:vert(at(0.5 + points[1].X, 0.46 + points[1].Y, off), col)
				local ring = {}
				for q = 2, #points do
					ring[q - 1] = b:vert(at(0.5 + points[q].X, 0.46 + points[q].Y, off), col)
				end
				for q = 1, #ring do
					local x, y = ring[q], ring[q % #ring + 1]
					local n = (b.p[x] - b.p[mid]):Cross(b.p[y] - b.p[mid])
					if n.Z * face > 0 then
						b:tri(mid, x, y)
					else
						b:tri(mid, y, x)
					end
				end
			end
		end
		local asp = w / h
		local function poly(n: number, r: (number) -> number, cx: number, cy: number): { Vector2 }
			local pts = { Vector2.new(cx, cy) }
			for q = 0, n - 1 do
				local a = q / n * math.pi * 2
				local rr = r(q)
				table.insert(pts, Vector2.new(cx + math.cos(a) * rr / asp, cy + math.sin(a) * rr))
			end
			return pts
		end
		if cloth.emblem == "sun" then
			shape(
				poly(24, function(q)
					return if q % 2 == 0 then 0.3 else 0.21
				end, 0, 0),
				K.ink,
				0.1
			)
			shape(
				poly(24, function(q)
					return if q % 2 == 0 then 0.265 else 0.185
				end, 0, 0),
				mark,
				0.18
			)
			shape(
				poly(16, function()
					return 0.135
				end, 0, 0),
				K.ink,
				0.26
			)
			shape(
				poly(16, function()
					return 0.11
				end, 0, 0),
				K.coral,
				0.34
			)
		elseif cloth.emblem == "skull" then
			-- horned beetle skull
			shape(
				poly(16, function(q)
					return if q >= 9 and q <= 15 then 0.24 else 0.2
				end, 0, 0),
				mark,
				0.12
			)
			for _, sx in { -1, 1 } do
				shape(
					poly(10, function()
						return 0.07
					end, sx * 0.09 / asp * 1.2, 0.0),
					K.ink,
					0.24
				)
				shape({
					Vector2.new(sx * 0.2 / asp, -0.2),
					Vector2.new(sx * 0.1 / asp, -0.14),
					Vector2.new(sx * 0.22 / asp, -0.08),
					Vector2.new(sx * 0.36 / asp, -0.24),
					Vector2.new(sx * 0.26 / asp, -0.36),
					Vector2.new(sx * 0.26 / asp, -0.24),
				}, mark, 0.12)
			end
			shape({
				Vector2.new(0, 0.2),
				Vector2.new(-0.1 / asp, 0.13),
				Vector2.new(0.1 / asp, 0.13),
				Vector2.new(0.06 / asp, 0.3),
				Vector2.new(-0.06 / asp, 0.3),
			}, mark, 0.12)
		end
		-- sheets from the lower corners
		return Ink.done(b, { line = 0.13, name = "Sail", smooth = 50, flat = true })
	end
end

-- Legs. Femur and tibia run along -Z from their joint; lengths match Walkers.A and Walkers.B.
function Hulls.femur(len: number, c1: Color3, c2: Color3, thick: number, guard: boolean?, spikes: boolean?)
	return function(): MeshPart?
		local b = Mesh.new()
		b:tube({ V(0, 0, 0.6), V(0, 0.25, -len * 0.25), V(0, 0.3, -len * 0.6), V(0, 0, -len) }, function(t: number)
			return thick * (0.75 + 0.55 * math.sin(math.clamp(t * 1.25, 0, 1) * math.pi) - 0.15 * t)
		end, 9, c1)
		b:lathe({
			Vector2.new(0, -thick * 1.1),
			Vector2.new(thick * 0.95, -thick * 0.7),
			Vector2.new(thick * 1.15, 0),
			Vector2.new(thick * 0.95, thick * 0.7),
			Vector2.new(0, thick * 1.1),
		}, 10, CFrame.new(0, 0, -len) * CFrame.Angles(0, 0, math.pi / 2), K.brass)
		b:lathe({
			Vector2.new(thick * 1.1, -0.25),
			Vector2.new(thick * 1.42, 0),
			Vector2.new(thick * 1.1, 0.25),
		}, 10, CFrame.new(0, 0.28, -len * 0.42) * CFrame.Angles(math.pi / 2, 0, 0), c2)
		if guard then
			b:box(V(thick * 2.6, 0.6, 5), 0.25, CFrame.new(0, thick * 1.35, -len * 0.72), K.saffron)
			b:box(V(thick * 1.6, 0.6, 3.4), 0.25, CFrame.new(0, thick * 1.75, -len * 0.72), K.cream)
		end
		if spikes then
			for i = 1, 3 do
				local z = -len * (0.25 + i * 0.18)
				b:tube({ V(0, thick, z), V(0, thick + 1.8, z + 0.7) }, function(t: number)
					return 0.4 * (1 - t) + 0.03
				end, 5, K.bone)
			end
		end
		return Ink.done(b, { line = 0.13, name = "Femur" })
	end
end

function Hulls.tibia(len: number, c1: Color3, c2: Color3, thick: number)
	return function(): MeshPart?
		local b = Mesh.new()
		b:tube({ V(0, 0, 0.2), V(0, 0.8, -len * 0.3), V(0, 0.5, -len * 0.7), V(0, 0, -len + 1.4) }, function(t: number)
			return thick * (1 - 0.62 * t)
		end, 8, c2)
		b:lathe({
			Vector2.new(thick * 0.95, -0.4),
			Vector2.new(thick * 1.12, 0),
			Vector2.new(thick * 0.9, 0.4),
		}, 9, CFrame.new(0, 0.75, -len * 0.3) * CFrame.Angles(math.pi / 2, 0, 0), c1)
		b:lathe({
			Vector2.new(thick * 0.62, -0.3),
			Vector2.new(thick * 0.8, 0),
			Vector2.new(thick * 0.6, 0.3),
		}, 9, CFrame.new(0, 0.5, -len * 0.7) * CFrame.Angles(math.pi / 2, 0, 0), c1)
		-- three-toed foot, a snowshoe for sand
		for i = -1, 1 do
			local a = i * math.rad(120)
			local d = V(math.sin(a), math.cos(a), 0)
			b:tube(
				{ V(0, 0, -len + 2.2), d * 1.2 + V(0, 0, -len + 1.2), d * 2.7 + V(0, 0, -len + 0.2) },
				function(t: number)
					return 0.55 - 0.3 * t
				end,
				6,
				K.ink
			)
		end
		return Ink.done(b, { line = 0.12, name = "Tibia" })
	end
end

function Hulls.gun(barrel: Color3, ring: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		-- fires along +X; pivot at the trunnion
		b:lathe({
			Vector2.new(0, -2.2),
			Vector2.new(0.35, -2.1),
			Vector2.new(0.42, -1.7),
			Vector2.new(0.92, -1.5),
			Vector2.new(0.98, -0.6),
			Vector2.new(0.78, 0.6),
			Vector2.new(0.68, 2.4),
			Vector2.new(0.98, 2.75),
			Vector2.new(0.98, 3.2),
			Vector2.new(0.6, 3.2),
			Vector2.new(0.55, 2.2),
			Vector2.new(0, 2.2),
		}, 12, CFrame.Angles(0, 0, -math.pi / 2), barrel)
		for _, y in { -1, 0.7 } do
			b:lathe({
				Vector2.new(0.85, y - 0.2),
				Vector2.new(1.08, y),
				Vector2.new(0.85, y + 0.2),
			}, 12, CFrame.Angles(0, 0, -math.pi / 2), ring)
		end
		for _, z in { -1, 1 } do
			b:box(V(3, 1.1, 0.4), 0.1, CFrame.new(-0.4, -0.75, z * 0.95), K.woodDark)
			for _, x in { -1.4, 0.7 } do
				b:lathe({
					Vector2.new(0, -0.2),
					Vector2.new(0.55, -0.18),
					Vector2.new(0.55, 0.18),
					Vector2.new(0, 0.2),
				}, 10, CFrame.new(x, -1.2, z * 1.25) * CFrame.Angles(math.pi / 2, 0, 0), K.wood)
			end
		end
		return Ink.done(b, { line = 0.1, name = "Gun" })
	end
end

-- Brass-bound port on the outside of the bulwark; +X points outboard.
function Hulls.port(col: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		b:lathe({
			Vector2.new(1.15, -0.5),
			Vector2.new(1.75, -0.4),
			Vector2.new(1.75, 0.35),
			Vector2.new(1.35, 0.5),
			Vector2.new(1.15, 0.1),
			Vector2.new(0, 0.1),
		}, 10, CFrame.Angles(0, 0, -math.pi / 2), col)
		for i = 1, #b.p do
			if math.sqrt(b.p[i].Y ^ 2 + b.p[i].Z ^ 2) < 1.2 then
				b.c[i] = K.ink
			end
		end
		return Ink.done(b, { line = 0.09, name = "Port" })
	end
end

function Hulls.wheel(): MeshPart?
	local b = Mesh.new()
	-- spins about Z
	local ring = {}
	for i = 0, 24 do
		local a = i / 24 * math.pi * 2
		table.insert(ring, V(math.cos(a) * 1.75, math.sin(a) * 1.75, 0))
	end
	b:tube(ring, 0.2, 6, K.woodDark)
	for i = 0, 7 do
		local a = i / 8 * math.pi * 2
		local d = V(math.cos(a), math.sin(a), 0)
		b:tube({ d * 0.2, d * 1.7, d * 2.45 }, function(t: number)
			return if t > 0.7 then 0.2 else 0.12
		end, 6, if i == 0 then K.coral else K.saffron)
	end
	b:lathe(
		{ Vector2.new(0, -0.35), Vector2.new(0.5, -0.2), Vector2.new(0.5, 0.2), Vector2.new(0, 0.35) },
		10,
		CFrame.Angles(math.pi / 2, 0, 0),
		K.brass
	)
	return Ink.done(b, { line = 0.08, name = "Wheel" })
end

function Hulls.helm(): MeshPart?
	local b = Mesh.new()
	b:lathe({
		Vector2.new(0, 0),
		Vector2.new(1.3, 0),
		Vector2.new(1.1, 0.5),
		Vector2.new(0.55, 0.9),
		Vector2.new(0.5, 2.6),
		Vector2.new(0.9, 3),
		Vector2.new(0.9, 3.5),
		Vector2.new(0, 3.8),
	}, 9, nil, K.wood)
	return Ink.done(b, { line = 0.09, name = "Helm" })
end

function Hulls.lamp(c: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		Ink.pole(b, V(0, -2, 0), V(0, 2, 0), 0.22, 0.18, K.iron, 6)
		Ink.lantern(b, V(0, 2, 0), 1.25)
		b:lathe({ Vector2.new(0.55, 2.2), Vector2.new(0.75, 2.8), Vector2.new(0.55, 3.3) }, 8, nil, c)
		return Ink.done(b, { line = 0.07, name = "ShipLamp", flat = true })
	end
end

-- Deck cargo: the pile grows with the Hold tier (1..4).
function Hulls.stack(n: number): () -> MeshPart?
	return function()
		local b = Mesh.new()
		local rng = Random.new(n * 31)
		local spots = {
			{ -2.6, 0, 2.2 },
			{ 0.1, 0, 2.6 },
			{ 2.7, 0, 2 },
			{ -1.4, 2.4, 1.9 },
			{ 1.3, 2.4, 2.1 },
			{ 0, 4.6, 1.8 },
		}
		for i = 1, math.min(6, n + math.floor(n / 2)) do
			local s = spots[i]
			local cf = CFrame.new(s[1], s[2] + s[3] / 2, rng:NextNumber(-0.4, 0.4))
				* CFrame.Angles(0, rng:NextNumber(-0.25, 0.25), 0)
			if i % 3 == 2 then
				Ink.barrel(b, cf * CFrame.new(0, -s[3] / 2, 0), 1.05, s[3], K.teal)
			else
				Ink.crate(b, cf, V(s[3], s[3], s[3]))
			end
		end
		return Ink.done(b, { line = 0.09, name = "Stack" })
	end
end

-- Hull tier: scale plates down the flank (mirrored), then a ram.
function Hulls.armor(kind: string, level: number): () -> MeshPart?
	return function()
		local s = Hulls.specs[kind]
		local b = Mesh.new()
		for _, side in { -1, 1 } do
			for i = 0, 8 do
				local t = 0.12 + i * 0.062
				local p = skinPoint(s, t, 0.5, side, 0.35)
				b:box(
					V(0.6, 3, 2.9),
					0.25,
					CFrame.new(p) * CFrame.Angles(math.rad(8), 0, side * math.rad(10)),
					if i % 2 == 0 then K.saffron else K.brass
				)
			end
		end
		if level >= 2 then
			local _, _, keel, z = station(s, 0.93)
			b:tube({ V(0, keel, z + 3), V(0, keel - 0.6, z - 3), V(0, keel + 0.6, z - 9) }, function(t: number)
				return 1.5 * (1 - t) + 0.08
			end, 8, K.cream)
		end
		return Ink.done(b, { line = 0.1, name = "Armor" })
	end
end

function Hulls.flag(c1: Color3, c2: Color3): () -> MeshPart?
	return function()
		local b = Mesh.new()
		for _, side in { 1, -1 } do
			local prev: { number }? = nil
			for i = 0, 9 do
				local t = i / 9
				local x = t * 7
				local z = math.sin(t * 6) * 0.7 * t + side * 0.07
				local h = 1.5 * (1 - 0.75 * t)
				local cur = {
					b:vert(V(x, h, z), c1),
					b:vert(V(x, 0, z), c1),
					b:vert(V(x, 0, z), c2),
					b:vert(V(x, -h, z), c2),
				}
				if prev then
					for _, k in { 1, 3 } do
						if side == 1 then
							b:quad(prev[k], prev[k + 1], cur[k + 1], cur[k])
						else
							b:quad(prev[k], cur[k], cur[k + 1], prev[k + 1])
						end
					end
				end
				prev = cur
			end
		end
		return Ink.done(b, { line = 0.09, name = "Flag", flat = true })
	end
end

return Hulls
