--!strict
--!native
--[[ Boss: Arthur Cole, who comes and checks on us (docs/people.md). A very tall, thin, strict heron in a grey coat with a
clipboard. Everything of him hops when the bus hops, except his head: the head has a place of its own in space, and the neck
only reaches from the coat to wherever that is. It goes round a corner first and ducks under every lamp.
f:start("write", 2.4) makes a tick. f.honest = false: an alien in his coat, and its head hops along.
look 1 = Arthur Cole. The others are the false one of Sim/Caller, each with one thing wrong that the crew has seen before: 2 a badge of
cardboard and tape like Benno's, 3 two rubber boots like the ones Benno wears for ears, 4 the green curl of the fakes. ]]
local Folk = script.Parent.Parent
local Mesh = require(Folk.Kit.Mesh)
local Carve = require(Folk.Carve)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Big = require(Folk.Big)
local hex, v2, v3, cf, ang = Shape.hex, Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, clamp, abs, max, min = math.sin, math.cos, math.pi, math.clamp, math.abs, math.max, math.min
local BLACK, WHITE = Shape.BLACK, Shape.WHITE

local FACE, NIGHT, PLUME, WING = hex("F3EFE7"), hex("2F3547"), hex("CFCDCB"), hex("8492AB")
local BEAK, BEAK2 = hex("EFA63A"), hex("C9702A")
local COAT, COAT2, BRASS = hex("8B919E"), hex("565C6B"), hex("E0B054")
local LEGS = hex("C98B4A")
local N = 18 -- pieces of neck

local E: Shape.Eyes = {
	x = 0.4,
	y = 0.62,
	z = -0.5,
	size = v3(0.3, 0.33, 0.2),
	turn = 0.62,
	iris = 0.82,
	tip = 0.02,
	plain = true,
}
local SKULL = Shape.skull(v3(1.24, 1.06, 1.46), cf(0, 0.52, 0), {
	Shape.bump(0, -0.12, -1, 0.14, 0.09), -- runs out into the beak
	Shape.bump(0, 0.55, 0.85, 0.08, 0.2),
	Shape.bump(0.8, 0.45, -0.45, 0.05, 0.06), -- the ridge over the eyes that makes him strict
	Shape.bump(-0.8, 0.45, -0.45, 0.05, 0.06),
})
E.skull = SKULL
E.z = Shape.front(SKULL, E.x, E.y) + 0.06

local function paint(d: Vector3): Color3
	-- white, with a dark band from above the eye to the back of the head
	local side = clamp((abs(d.X) - 0.26) * 6, 0, 1)
	local high = clamp((d.Y - 0.36 - max(0, -d.Z) * 0.18) * 9, 0, 1)
	local back = clamp((d.Z - 0.1) * 5, 0, 1)
	return FACE:Lerp(NIGHT, max(side, back) * high)
		:Lerp(hex("E8B9A0"), 0.5 * Shape.near(d, v3(0, -0.3, -0.95).Unit, 0.05))
end

local coat: Dress.Outfit = {
	cloth = "cord",
	base = COAT,
	second = COAT2,
	trim = COAT2,
	collar = "none",
	front = "buttons",
	button = BRASS,
	bare = true,
}
local BODY = {
	{ 2.34, 0.62, 0.6, 0.02 },
	{ 2.2, 0.92, 0.84, 0.02 },
	{ 1.9, 1.3, 1.1 },
	{ 1.3, 1.5, 1.34, -0.05 },
	{ 0.7, 1.44, 1.32, -0.05 },
	{ 0.0, 1.5, 1.42 },
	{ -0.9, 1.86, 1.78 },
	{ -0.98, 1.1, 1.0 },
}

-- half of the beak, from the face to the tip. up = 1 or -1
local function bill(b: Mesh.Builder, up: number, from: Vector3, long: number)
	local rows, colors = {}, {}
	for i = 0, 9 do
		local t = i / 9
		local w = 0.42 * (1 - t) ^ 0.8 + 0.035
		local h = (if up > 0 then 0.3 else 0.2) * (1 - t) ^ 0.7 + 0.03
		local p = from + v3(0, (if up > 0 then 0.03 - 0.1 * t * t else -0.05 + 0.05 * t), -long * t)
		rows[i + 1] = Mesh.ring(cf(p), w, h, 16, 2.4)
		colors[i + 1] = BEAK:Lerp(BEAK2, if up > 0 then t * 0.7 else 0.35 + t * 0.5)
	end
	b:loft(rows, colors, true, true)
end

local rig = Big.rig({
	trunk = BODY,
	hip = 3.05,
	neck = v3(0, 4.35, -0.35),
	shoulder = v3(0.68, 1.86, -0.02),
	arm = 1.02,
	foreLong = 1.0,
	leg = { x = 0.34, long = 1.52, shin = 1.53 },
	stride = 3.1,
	swing = 0.5,
	bob = 0.1,
	waddle = 0.03,
	lift = 1.0,
	bird = true,
	eyes = E,
	mouth = v3(0, 0.3, -0.8),
	mouthTip = 0,
	nose = v3(0, 0.4, -1.9),
	brow = v3(0.4, 0.95, Shape.front(SKULL, 0.4, 0.95) - 0.05),
	jaw = cf(0, 0.34, -0.5),
	gape = 0.2,
	face = 0.6,
	calm = 0.5,
	cardAt = cf(0, 1.5, -1.2),
	dangle = {
		curl = { parent = "head", at = cf(0, 0.92, 0.52), stiff = 40, damp = 4, gain = 1.2, side = 0 },
	},
})

local jobs: { [string]: Shape.Job } =
	Big.join(Big.face(E, "heron", hex("E8B22A"), hex("C9C6C4"), NIGHT, 0.085, paint), {
		head = {
			key = "heronhead",
			make = function()
				local b = Mesh.new()
				Shape.sculpt(b, SKULL.size, 4, SKULL.at, SKULL.bumps, paint)
				Shape.fur(b, hex("8E93A3"), 0.25)
				local from = #b.p
				bill(b, 1, v3(0, 0.42, -0.6), 1.55)
				for s = -1, 1, 2 do
					b:blob(v3(0.03, 0.03, 0.16), 1, cf(s * 0.145, 0.5, -0.98) * ang(0, s * 0.12, 0), hex("7A3F1E"))
				end
				b:tube({ v3(0, 0.6, -0.66), v3(0, 0.565, -1.0), v3(0, 0.5, -1.4) }, function(t)
					return 0.03 * (1 - t) + 0.006
				end, 5, WHITE:Lerp(BEAK, 0.35)) -- a line of light on its ridge
				Shape.plain(b, from)
				return Shape.felt(b, "Head")
			end,
		},
		jaw = {
			key = "heronjaw",
			make = function()
				local b = Mesh.new()
				bill(b, -1, v3(0, 0.02, -0.12), 1.4)
				b:blob(v3(0.2, 0.05, 0.85), 3, cf(0, 0.078, -0.46) * ang(-0.03, 0, 0), hex("C2574F"))
				Shape.plain(b, 0)
				return Shape.felt(b, "Jaw")
			end,
		},
		curl = {
			key = "heroncurl",
			make = function()
				local b = Mesh.new()
				for i, q in { { -0.12, 1.25, 0.1 }, { 0.1, 1.5, 0.0 }, { 0.0, 0.95, 0.2 } } do
					local path = Mesh.curve({
						v3(q[1], 0, -0.25),
						v3(q[1] * 1.2, 0.08 + q[3], q[2] * 0.35),
						v3(q[1] * 1.6, 0.02 + q[3] * 0.6, q[2] * 0.7),
						v3(q[1] * 2.2, -0.2 + q[3] * 0.4, q[2]),
					}, 5)
					b:tube(path, function(t)
						return 0.085 * (1 - t) ^ 0.6 + 0.008
					end, 8, NIGHT:Lerp(WING, 0.12 * i))
				end
				return Shape.felt(b, "Crest")
			end,
		},
		body = {
			key = "heronbody",
			make = function()
				local b = Mesh.new()
				local s = Dress.body(b, BODY, coat)
				b:shade({ low = 0.8, high = 1.05, grain = 0.03, under = 0.25 })
				local from = #b.p
				-- a stand-up collar, very stiff, and a thin tie
				Carve.sheet(b, 30, 3, COAT2, function(u, v)
					local a = (0.045 + u * 0.91) * 2 * pi
					local r = 0.5 + 0.11 * v
					return v3(sin(a) * r, 2.1 + v * 0.42 - 0.1 * v * max(0, -cos(a)), 0.02 - cos(a) * r * 0.95)
				end)
				local k = Dress.on(s, 2.0, 0, 0.05)
				b:blob(v3(0.2, 0.17, 0.12), 2, k * cf(0, 0.13, -0.05), hex("8E2F3A"))
				b:box(v3(0.2, 0.62, 0.04), 0.02, k * cf(0, -0.24, -0.02), hex("A83A44"))
				-- lapels
				for side = -1, 1, 2 do
					local edge = {}
					for i = 0, 8 do
						local t = i / 8
						edge[i + 1] = Dress.on(s, 2.16 - t * 0.98, side * (0.72 - 0.6 * t), 0.035)
					end
					Shape.strap(b, edge, 0.24, 0.05, COAT2)
					-- pockets with a flap
					local p = Dress.on(s, 0.35, side * 0.78, 0.03)
					b:box(v3(0.44, 0.14, 0.06), 0.025, p, COAT2)
					-- shoulder straps with one brass button: he is somebody
					b:box(v3(0.34, 0.06, 0.17), 0.025, cf(side * 0.52, 2.06, 0) * ang(0, 0, -side * 0.62), COAT2)
					b:blob(v3(0.09, 0.09, 0.09), 2, cf(side * 0.6, 2.03, 0), BRASS)
				end
				-- the badge of the bus company, polished
				local at = Dress.on(s, 1.62, 0.62, 0.05)
				b:lathe(
					{ v2(0, 0), v2(0.14, 0), v2(0.15, 0.025), v2(0.13, 0.05), v2(0, 0.055) },
					18,
					at * ang(-pi / 2, 0, 0),
					BRASS
				)
				b:box(v3(0.14, 0.08, 0.03), 0.02, at * cf(0, 0, -0.06), COAT2)
				for i = -1, 1, 2 do
					b:blob(v3(0.035, 0.035, 0.03), 1, at * cf(i * 0.04, -0.045, -0.06), COAT2)
				end
				-- grey tail feathers under the coat
				for i = -1, 1 do
					b:blob(
						v3(0.34, 0.95, 0.1),
						3,
						cf(i * 0.2, -0.75, 0.86) * ang(-0.35, 0, i * 0.18),
						WING:Lerp(NIGHT, 0.2 + 0.2 * abs(i))
					)
				end
				Shape.plain(b, from)
				return Shape.wear(b, "Coat", coat.cloth, 1.6)
			end,
		},
		arm = {
			key = "heronarm",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 1.02, 0.24, 0.2, 0.18, COAT)
				b:shade({ low = 0.92, high = 1.03, grain = 0.03, under = 0.1 })
				return Shape.wear(b, "Arm", coat.cloth, 1.6)
			end,
		},
		fore = {
			key = "heronfore",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 0.72, 0.19, 0.175, 0.18, COAT)
				b:shade({ low = 0.92, high = 1.03, grain = 0.03, under = 0.1 })
				local from = #b.p
				Shape.ring(b, -0.66, 0.175, 0.175, 0.05, COAT2, 0, 0, 7)
				-- three long feathers for fingers and one for a thumb
				for i = -1, 1 do
					b:blob(
						v3(0.1, 0.52 - abs(i) * 0.05, 0.17),
						3,
						cf(0, -0.93, i * 0.1) * ang(i * -0.16, 0, 0),
						WING:Lerp(WHITE, 0.12 - 0.06 * i)
					)
				end
				b:blob(v3(0.1, 0.3, 0.12), 2, cf(0, -0.82, -0.17) * ang(0.6, 0, 0), WING)
				Shape.plain(b, from)
				return Shape.wear(b, "Arm", coat.cloth, 1.6)
			end,
		},
		leg = {
			key = "heronleg",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 1.5, 0.2, 0.12, 0.1, LEGS)
				b:blob(Vector3.one * 0.27, 2, cf(0, -1.52, 0), LEGS:Lerp(BLACK, 0.12))
				return Shape.felt(b, "Leg")
			end,
		},
		shin = {
			key = "heronshin",
			make = function()
				local b = Mesh.new()
				Carve.limb(b, 1.4, 0.115, 0.09, 0.1, LEGS)
				for i = 0, 5 do -- rings, as on the leg of a bird
					Shape.ring(b, -0.3 - i * 0.18, 0.09, 0.09, 0.02, LEGS:Lerp(BLACK, 0.18), 0, 0, 5)
				end
				-- polished black galoshes for very long toes
				b:blob(v3(0.44, 0.24, 1.0), 3, cf(0, -1.42, -0.24), NIGHT, function(d)
					return 1 + 0.1 * max(0, -d.Z)
				end)
				b:blob(v3(0.46, 0.09, 1.03), 2, cf(0, -1.5, -0.24), BLACK:Lerp(NIGHT, 0.3))
				b:tube({ v3(-0.1, -1.31, -0.42), v3(0, -1.295, -0.48), v3(0.1, -1.31, -0.42) }, 0.018, 5, WHITE)
				return Shape.felt(b, "Shoe")
			end,
		},
		board = {
			key = "heronboard",
			make = function()
				local b = Mesh.new()
				b:box(v3(0.86, 1.14, 0.06), 0.025, cf(0, 0.36, 0), hex("8A5733"))
				b:box(v3(0.76, 0.98, 0.02), 0.008, cf(0, 0.32, -0.04), hex("FFFDF2"))
				b:box(v3(0.34, 0.1, 0.09), 0.03, cf(0, 0.86, -0.04), hex("B9BEC8"))
				b:lathe(
					{ v2(0.03, -0.03), v2(0.06, -0.03), v2(0.06, 0.03), v2(0.03, 0.03) },
					12,
					cf(0, 0.95, -0.03) * ang(pi / 2, 0, 0),
					hex("B9BEC8")
				)
				for i = 0, 4 do
					local y = 0.66 - i * 0.16
					b:tube(
						{ v3(-0.1, y, -0.053), v3(0.12, y + 0.006, -0.053), v3(0.32, y, -0.053) },
						0.011,
						4,
						hex("8C8FA0")
					)
					if i % 2 == 0 then
						b:tube(
							{ v3(-0.31, y + 0.01, -0.055), v3(-0.27, y - 0.035, -0.055), v3(-0.19, y + 0.06, -0.055) },
							0.015,
							5,
							hex("3F8F5A")
						)
					elseif i == 1 then
						b:tube(
							{ v3(-0.3, y + 0.045, -0.055), v3(-0.25, y, -0.055), v3(-0.2, y - 0.045, -0.055) },
							0.015,
							5,
							hex("D9443A")
						)
						b:tube(
							{ v3(-0.2, y + 0.045, -0.055), v3(-0.25, y, -0.055), v3(-0.3, y - 0.045, -0.055) },
							0.015,
							5,
							hex("D9443A")
						)
					end
				end
				return Shape.shine(b, "Board", 0.02)
			end,
		},
		pencil = {
			key = "heronpencil",
			make = function()
				local b = Mesh.new()
				b:tube({ v3(0, 0.34, 0), v3(0, -0.12, 0) }, 0.032, 6, hex("E9B230"))
				b:tube({ v3(0, -0.12, 0), v3(0, -0.2, 0) }, function(t)
					return 0.032 * (1 - t) + 0.006
				end, 6, hex("F1D3A2"))
				b:blob(Vector3.one * 0.02, 1, cf(0, -0.2, 0), BLACK)
				b:tube({ v3(0, 0.34, 0), v3(0, 0.41, 0) }, 0.034, 6, hex("E58A8A"))
				return Shape.shine(b, "Pencil", 0.03)
			end,
		},
	})
for i = 1, N do
	local t = (i - 1) / (N - 1)
	jobs["neck" .. i] = {
		key = "heronneck" .. i,
		make = function()
			local b = Mesh.new()
			local function thick(k: number): number
				return 0.36 - 0.13 * sin(min(1, k * 1.5) * pi / 2) + 0.05 * clamp((k - 0.75) * 4, 0, 1)
			end
			local r, r2 = thick(t), thick(min(1, t + 1 / (N - 1)))
			local c, c2 = PLUME:Lerp(FACE, t), PLUME:Lerp(FACE, min(1, t + 1 / (N - 1)))
			-- one skin with round ends: the next piece starts as thick as this one ends, so no step shows
			local line, tones = {}, {}
			for k = 0, 7 do
				local up = k > 3
				local w = if up then (k - 4) / 3 * pi / 2 else (k - 3) / 3 * pi / 2
				local size = if up then r2 else r
				line[k + 1] = v2(max(0, cos(w)) * size, (if up then 0.18 else 0) + sin(w) * size)
				tones[k + 1] = if up then c2 else c
			end
			b:lathe(line, 20, nil, tones)
			-- the dark dashes down the front
			for s = -1, 1, 2 do
				b:blob(v3(0.055, 0.15, 0.03), 2, cf(s * (0.05 + 0.012 * (i % 2)), 0.09, -r * 0.985), NIGHT)
			end
			if i <= 3 then -- the long feathers of the chest
				for s = -2, 2 do
					Carve.tuft(b, v3(s * 0.1, 0.05, -r * 0.85), v3(s * 0.08, -1, -0.25), 0.5, 0.075, c, WHITE)
				end
			end
			return Shape.felt(b, "Neck")
		end,
	}
end

local function curve(a: Vector3, b: Vector3, c: Vector3, d: Vector3, t: number): Vector3
	local u = 1 - t
	return a * (u * u * u) + b * (3 * u * u * t) + c * (3 * u * t * t) + d * (t * t * t)
end

local WRONG: { { [string]: Shape.Job } } = {
	{},
	{
		body_badge = {
			key = "heronpaperbadge",
			make = function()
				local b = Mesh.new()
				local s = Carve.flow(Carve.slices(BODY), 3)
				-- over the polished one of the company, and much bigger
				Dress.paperBus(b, Dress.on(s, 1.42, 0.5, 0.1) * ang(0, 0, 0.16), 2.1)
				return Shape.felt(b, "Badge")
			end,
		},
	},
	{
		shin_boot = {
			key = "heronrubber",
			make = function()
				local b = Mesh.new()
				b:lathe({
					v2(0, -1.44),
					v2(0.2, -1.42),
					v2(0.23, -1.3),
					v2(0.215, -0.9),
					v2(0.24, -0.72),
					v2(0.27, -0.66),
					v2(0.24, -0.62),
					v2(0, -0.62),
				}, 18, nil, hex("DB4A3E"))
				b:blob(v3(0.56, 0.42, 1.16), 3, cf(0, -1.36, -0.26), hex("DB4A3E"))
				b:blob(v3(0.6, 0.12, 1.2), 3, cf(0, -1.5, -0.26), hex("F4E8CE"))
				Shape.ring(b, -0.66, 0.235, 0.235, 0.03, hex("F4E8CE"), 0, 0, 6)
				return Shape.shine(b, "Boot", 0.08)
			end,
		},
	},
	{
		head_curl = {
			key = "herongreen",
			make = function()
				local b = Mesh.new()
				local path = Mesh.curve(
					{ v3(0, 0.95, -0.1), v3(-0.02, 1.2, -0.1), v3(-0.16, 1.4, -0.1), v3(-0.36, 1.42, -0.1) },
					4
				)
				b:tube(path, function(t)
					return 0.17 - 0.115 * t
				end, 10, hex("B9F07C"))
				b:blob(Vector3.one * 0.23, 3, cf(-0.42, 1.37, -0.1), hex("E4FFB4"))
				return Shape.shine(b, "Curl", 0.06)
			end,
		},
	},
}

return {
	{
		kind = "heron",
		voice = "owl",
		looks = #WRONG,
		rig = rig,
		long = { write = 2.4 },
		jobs = function(look: number)
			return if next(WRONG[look]) then Big.join(jobs, WRONG[look]) else jobs
		end,
		-- where his head is: in the space of his feet, not of his body
		headAt = function(self: any, head: CFrame, dt: number): CFrame
			if self.honest == false then
				return head
			end
			local root: CFrame = self.root
			local pace: number = self.pace or 0
			local want = v3(0, rig.hip + rig.neck.Y, rig.neck.Z)
			-- leans down a little to whoever he talks to
			want += v3(0, clamp(self.pitch.x, -0.6, 0) * 1.1, clamp(self.pitch.x, -0.6, 0) * 0.9)
			local lead = 0
			-- it waits in the air until the body has caught up, then it shoots forward
			if pace > 0.05 then
				local p = (self.phase / pi) % 1
				local k = if p < 0.78 then 0.5 - p / 0.78 else -0.5 + (p - 0.78) / 0.22
				want += v3(0, 0, -k * 0.95 * min(1, pace))
				-- round the corner first
				local job = self.todo[1]
				local points = job and job.points
				local a, b = points and points[self.index], points and points[self.index + 1]
				if a and b then
					local far = ((a - root.Position) * v3(1, 0, 1)).Magnitude
					local way = (b - a) * v3(1, 0, 1)
					if far < 3.4 and way.Magnitude > 0.5 then
						local e = 1 - far / 3.4
						local d = root:VectorToObjectSpace(way.Unit)
						want += v3(d.X, 0, d.Z) * 1.5 * e
						lead = math.atan2(-d.X, -d.Z) * 0.9 * e
					end
				end
			end
			local spot = self.spot
			if not spot or self.fresh then
				spot = { p = want, v = Vector3.zero, yaw = 0 }
				self.spot = spot
			end
			local n = math.ceil(dt / 0.01)
			for _ = 1, n do
				spot.v += ((want - spot.p) * 160 - spot.v * 24) * dt / n
				spot.p += spot.v * dt / n
			end
			spot.yaw += (lead - spot.yaw) * min(1, dt * 9)
			return cf(root * spot.p)
				* root.Rotation
				* CFrame.fromEulerAnglesYXZ(self.pitch.x * 0.9, self.yaw.x + spot.yaw, self.roll.x * 0.6)
		end,
		extra = function(self: any, P: any)
			local t: number = self.t
			-- strict, but not cross: brows down, eyes a little closed
			P.frown = max(P.frown, 0.35)
			P.browUp -= 0.15
			P.shut = max(P.shut, 0.16)
			local sh: Vector3 = rig.shoulder
			if self.holding or self.hugging or self.item then
				return
			end
			P.L = v3(-0.42, sh.Y - 0.62, -1.12)
			if self.waving > 0 then
				return
			end
			P.R = v3(0.5, sh.Y - 0.78, -0.92)
			if self.bit == "write" or (not self.bit and (t + self.n) % 9 < 1.7) then
				local w = t * 13
				P.R = v3(0.02 + 0.09 * sin(w), sh.Y - 0.3 + 0.05 * cos(w * 1.7), -1.4)
				P.quick = 300
				P.pitch -= 0.3
				P.gazeYaw, P.gazePitch = 0.2, -0.55
				P.frown = 0.6
			end
		end,
		after = function(self: any)
			local J = self.J
			local body: CFrame, head: CFrame = J.body, J.head
			local up, look = body.UpVector, body.LookVector
			local a, d = body * v3(0, 2.12, 0.02), head * v3(0, 0.2, 0.24)
			local b = a + up * 1.25 + look * 1.15
			local c = d - v3(0, 1.35, 0) - (head.LookVector * v3(1, 0, 1)) * 1.35
			-- even steps along the curve, so that no piece is squeezed
			local at, way, long = { a }, { 0 }, 0
			for i = 1, 30 do
				at[i + 1] = curve(a, b, c, d, i / 30)
				long += (at[i + 1] - at[i]).Magnitude
				way[i + 1] = long
			end
			local k = 1
			local last: Vector3 = a
			for i = 1, N do
				local s = long * i / N
				while k < 30 and way[k + 1] < s do
					k += 1
				end
				local p: Vector3 = at[k]:Lerp(at[k + 1], clamp((s - way[k]) / max(1e-4, way[k + 1] - way[k]), 0, 1))
				local y = (p - last).Unit
				local back = -look
				back = (back - y * back:Dot(y)).Unit
				J["neck" .. i] = CFrame.fromMatrix(last, y:Cross(back), y, back)
				last = p
			end
			-- the board leans against his arm so that he can read it; the pencil points at the paper
			J.board = cf(J.foreL * v3(0, -0.93, -0.02))
				* body.Rotation
				* ang(-0.78, -0.22, 0)
				* ang(0, pi, 0)
				* cf(0, 0, 0.06)
			J.pencil = cf(J.foreR * v3(0, -1.0, -0.08)) * body.Rotation * ang(0.75, 0, 0.45) * cf(0, 0.1, 0)
		end,
	},
}
