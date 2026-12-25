--!strict
--!native
--[[ Ship: the aliens' ship and its pilot (docs/kyuti-story.md, "The aliens are real"). Small, round, a bit like a tea cup with a lid,
with a row of warm lamps; behind the glass sits somebody no bigger than our kids, with dark button eyes, two soft feelers and one of our
caps, the wrong way round. Nothing about them is frightening: they are polite.
  Ship.load()             carves it, may wait
  Ship.new(parent) -> ship?       model.PivotTo is not used: ship:place(cf). Its foot is the pivot, the pilot looks along -Z
  ship:step(dt)           bobs, the pilot looks about
  ship:wave(seconds)  ship:blink(times)  ship:beam(length?)  ship:destroy() ]]
local Craft = require(script.Parent.Parent.Places.Kit.Craft)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Ship = {}
Ship.__index = Ship
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local pi, sin, cos, exp = math.pi, math.sin, math.cos, math.exp
local c = Color3.fromRGB
type B = Mesh.Builder

local SHELL, SHELL2, CREAM, CORAL = c(126, 176, 188), c(96, 146, 164), c(250, 236, 208), c(226, 110, 90)
local BRASS, WARM = c(226, 176, 88), c(255, 214, 128)
local SKIN, BELLY, BLUSH, DARK = c(186, 160, 222), c(226, 208, 242), c(244, 160, 176), c(48, 38, 52)
Ship.LAMPS = 10
Ship.R = 5.2 -- half its width
local SEAT = cf(0, 3.3, -0.5)
local SHOULDER = v3(0.82, 1.2, -0.12) -- inside the round body, or one sees where the arm begins

local function hull(b: B)
	b:lathe({
		v2(0, 0.5),
		v2(1.5, 0.55),
		v2(3, 1),
		v2(4.5, 1.9),
		v2(5.1, 2.7),
		v2(5.2, 3.1),
		v2(5, 3.5),
		v2(4.2, 3.95),
		v2(3.5, 4.2),
		v2(3.3, 4.25),
	}, 40, nil, { SHELL2, SHELL2, SHELL2, SHELL, SHELL, CREAM, CREAM, SHELL, SHELL, SHELL })
	-- the floor of the cabin and a padded rim
	b:lathe({ v2(3.3, 4.25), v2(3.1, 3.9), v2(2.9, 3.5), v2(0, 3.4) }, 32, nil, CORAL)
	local rim = {}
	for i = 0, 36 do
		local a = i / 36 * 2 * pi
		rim[i + 1] = v3(cos(a) * 3.36, 4.26, sin(a) * 3.36)
	end
	b:tube(rim, 0.2, 9, CORAL)
	-- a patch somebody has sewn on
	local patch = ang(0, 0.62, 0) * cf(0, 3.78, -4.6) * ang(1.06, 0, 0)
	b:box(v3(1.5, 1.2, 0.12), 0.06, patch, CREAM)
	for i = 0, 3 do
		for _, y in { -0.48, 0.48 } do
			b:box(v3(0.2, 0.06, 0.05), 0.02, patch * cf(-0.52 + i * 0.35, y, -0.08), CORAL)
		end
	end
	-- three short legs with round feet
	for i = 0, 2 do
		local a = i / 3 * 2 * pi + pi / 2
		local d = v3(cos(a), 0, sin(a))
		b:tube({ d * 2.7 + v3(0, 0.95, 0), d * 3.2 + v3(0, 0.2, 0) }, 0.2, 9, BRASS)
		b:blob(v3(0.95, 0.42, 0.95), 2, cf(d * 3.25 + v3(0, 0.14, 0)), CORAL)
	end
	-- sockets of the lamps
	for i = 0, Ship.LAMPS - 1 do
		local a = i / Ship.LAMPS * 2 * pi
		b:blob(v3(0.9, 0.9, 0.9), 2, cf(cos(a) * 4.95, 2.6, sin(a) * 4.95), BRASS)
	end
	-- on top a little button to pull the lid offb:lathe({ v2(0.5, 9.2), v2(0.42, 9.4), v2(0.16, 9.5), v2(0.16, 9.7), v2(0.36, 9.86), v2(0.32, 10.1), v2(0, 10.24) }, 16, nil, BRASS)
end
local function lid(b: B)
	local pts = {}
	for i = 0, 12 do
		local a = i / 12 * pi / 2
		pts[i + 1] = v2(cos(a) * 3.3 + (if i == 12 then -3.3 * cos(a) else 0), 4.3 + sin(a) * 5)
	end
	b:lathe(pts, 32, nil, c(214, 238, 240))
end
local function lamps(b: B)
	for i = 0, Ship.LAMPS - 1 do
		local a = i / Ship.LAMPS * 2 * pi
		b:blob(v3(0.74, 0.74, 0.74), 2, cf(cos(a) * 5.24, 2.6, sin(a) * 5.24), WARM)
	end
	b:lathe({ v2(1.35, 0.5), v2(1.1, 0.4), v2(0, 0.38) }, 20, nil, WARM)
end

-- the pilot. The foot of the body is the pivot
local function pilotBody(b: B)
	b:blob(v3(2.05, 1.9, 1.8), 3, cf(0, 0.78, 0), SKIN)
	b:blob(v3(1.35, 1.3, 0.6), 3, cf(0, 0.74, -0.68), BELLY)
	-- the scarf of a kid that is long at home again
	local ring = {}
	for i = 0, 20 do
		local a = i / 20 * 2 * pi
		ring[i + 1] = v3(cos(a) * 0.74, 1.6 + 0.04 * sin(a * 3), sin(a) * 0.68)
	end
	b:tube(ring, 0.2, 9, CORAL)
	b:tube(Mesh.curve({ v3(0.4, 1.56, -0.66), v3(0.5, 1.1, -0.98), v3(0.46, 0.62, -1) }, 4), 0.17, 8, CORAL)
	local H = cf(0, 2.66, 0)
	b:blob(v3(2.6, 2.16, 2.2), 4, H, SKIN)
	b:blob(v3(1.7, 1.06, 0.7), 3, H * cf(0, -0.36, -0.78), BELLY)
	for _, e in { -1, 1 } do
		-- button eyes with two lights, as all of ours have
		local at = H * cf(e * 0.56, 0.06, -0.94) * ang(-0.04, -e * 0.42, 0)
		b:blob(v3(0.54, 0.68, 0.24), 3, at, DARK)
		b:blob(v3(0.19, 0.22, 0.08), 2, at * cf(-0.1, 0.16, -0.12), c(255, 255, 255))
		b:blob(v3(0.09, 0.1, 0.05), 2, at * cf(0.1, -0.15, -0.115), c(255, 255, 255))
		b:tube(
			Mesh.curve({ at * v3(-0.17, 0.5, -0.02), at * v3(0, 0.57, -0.05), at * v3(0.17, 0.5, -0.02) }, 4),
			0.035,
			6,
			c(120, 92, 150)
		)
		b:blob(v3(0.46, 0.26, 0.1), 2, H * cf(e * 0.94, -0.36, -0.68) * ang(0, -e * 0.86, 0), BLUSH)
		-- feelers with a soft ball
		b:tube(
			Mesh.curve({ H * v3(e * 0.6, 0.86, 0), H * v3(e * 0.86, 1.42, -0.06), H * v3(e * 1.24, 1.6, -0.2) }, 5),
			0.085,
			8,
			SKIN
		)
		b:blob(v3(0.42, 0.42, 0.42), 2, H * cf(e * 1.32, 1.62, -0.24), c(250, 196, 120))
	end
	b:tube(
		Mesh.curve({ H * v3(-0.2, -0.36, -1.13), H * v3(0, -0.45, -1.16), H * v3(0.2, -0.36, -1.13) }, 5),
		0.04,
		7,
		DARK
	)
	-- one of our caps (Folk/Dress), from Lantern House, the wrong way round: the ends of the ribbon hang in front
	local cap = H * cf(0.04, 1, 0.04) * ang(0.06, pi, 0.1)
	b:lathe({
		v2(0.78, -0.1),
		v2(0.8, 0.12),
		v2(0.92, 0.18),
		v2(1.05, 0.3),
		v2(1.07, 0.42),
		v2(0.98, 0.54),
		v2(0.72, 0.62),
		v2(0.3, 0.66),
		v2(0, 0.66),
	}, 28, cap, c(229, 141, 26))
	b:lathe({ v2(0.8, -0.14), v2(0.84, -0.1), v2(0.84, 0.12), v2(0.8, 0.16) }, 28, cap, CREAM)
	for e = -1, 1, 2 do
		b:box(v3(0.2, 0.42, 0.04), 0.015, cap * cf(e * 0.13, -0.2, 0.88) * ang(-0.12, 0, e * 0.24), CREAM)
	end
	b:blob(v3(0.3, 0.3, 0.3), 2, cap * cf(0, 0.74, 0), CREAM)
end
-- one arm, hangs down from its shoulder. A soft mitten without fingers
local function arm(b: B)
	b:tube(Mesh.curve({ v3(0, 0.05, 0), v3(0.1, -0.4, 0), v3(0.04, -0.86, -0.06) }, 5), function(t)
		return 0.24 - 0.05 * t
	end, 10, SKIN)
	b:blob(v3(0.5, 0.5, 0.5), 2, nil, SKIN) -- round where it begins
	b:blob(v3(0.52, 0.56, 0.46), 2, cf(0.03, -0.98, -0.07), SKIN)
end
-- one stud high, wide at its foot. It hangs from the pivot
local function beam(b: B)
	b:lathe({ v2(1, -1), v2(0.62, -0.5), v2(0.3, 0) }, 28, nil, c(255, 236, 170))
end

local PIECES: { [string]: { any } } = {
	Hull = { "soft", hull },
	Lid = { "glass", lid },
	Lamps = { "glow", lamps },
	Pilot = { "soft", pilotBody },
	Arm = { "soft", arm },
	Beam = { "glow", beam },
}
local made: { [string]: MeshPart } = {}
local busy = false
function Ship.load(): boolean
	while busy do
		task.wait()
	end
	busy = true
	for name, q in PIECES do
		if not made[name] then
			local ok, p = pcall(Craft.piece, "Ship" .. name, q[1], q[2])
			if ok and p then
				made[name] = p
			end
		end
	end
	busy = false
	for name in PIECES do
		if not made[name] then
			return false
		end
	end
	return true
end

function Ship.new(parent: Instance): any
	if not Ship.load() then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Ship"
	m.WorldPivot = CFrame.identity
	local self = setmetatable({
		model = m,
		at = cf(0, 80, -400),
		t = 0,
		scale = 1,
		waves = 0,
		blinks = 0,
		blinkAt = 0,
		up = 0, -- the arm that waves
		light = 0,
		long = nil :: number?,
		beamK = 0,
		parts = {} :: { [string]: MeshPart },
	}, Ship) :: any
	for name, t in made do
		local p = Mesh.place(t, CFrame.identity, m)
		p.Name = name
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		if name == "Lid" then
			p.Transparency, p.CastShadow = 0.72, false
		elseif name == "Beam" then
			p.Transparency, p.CastShadow = 1, false
		elseif name == "Lamps" then
			p.CastShadow = false
		end
		self.parts[name] = p
	end
	-- the arm that does not wave
	local other = Mesh.place(made.Arm, CFrame.identity, m)
	other.Anchored, other.CanCollide, other.CanQuery, other.CanTouch = true, false, false, false
	self.parts.Rest = other
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness = WARM, 34, 2
	l.Parent = self.parts.Lamps
	self.lamp = l
	-- somebody has to be seen in there, also at night
	local i = Instance.new("PointLight")
	i.Color, i.Range, i.Brightness, i.Shadows = c(255, 232, 200), 9, 1.4, false
	i.Parent = self.parts.Pilot
	m.Parent = parent
	return self
end

function Ship.place(self: any, at: CFrame)
	self.at = at
end
function Ship.wave(self: any, seconds: number)
	self.waves = seconds
end
function Ship.blink(self: any, times: number)
	self.blinks, self.blinkAt = times, self.t
end
function Ship.beam(self: any, long: number?)
	self.long = long
end
local function put(self: any, name: string, at: CFrame, size: Vector3?)
	local p: MeshPart = self.parts[name]
	local t = made[if name == "Rest" then "Arm" else name]
	local k: number = self.scale
	local s = size or v3(k, k, k)
	local off = t:GetAttribute("Offset") :: Vector3
	p.Size = t.Size * s
	p.CFrame = at * cf(off * s)
end
function Ship.step(self: any, dt: number)
	self.t += dt
	local t: number, k: number = self.t, self.scale
	local at: CFrame = self.at * cf(0, sin(t * 1.3) * 0.3 * k, 0) * ang(sin(t * 0.9) * 0.035, 0, sin(t * 1.1) * 0.045)
	put(self, "Hull", at)
	put(self, "Lid", at)
	put(self, "Lamps", at)
	-- the lamps breathe; when it says hello they go off and on
	local on = 1
	if self.blinks > 0 then
		local n = (t - self.blinkAt) / 0.56
		on = if n % 1 < 0.45 then 0 else 1
		if n >= self.blinks then
			self.blinks = 0
		end
	end
	self.light += (on - self.light) * (1 - exp(-dt * 26))
	self.parts.Lamps.Color = c(96, 84, 78):Lerp(Color3.new(1, 1, 1), self.light)
	self.lamp.Brightness = 2.2 * self.light + 0.1 * sin(t * 2)
	self.waves = math.max(0, self.waves - dt)
	self.up += ((if self.waves > 0 then 1 else 0) - self.up) * (1 - exp(-dt * 7))
	local seat = at * cf(SEAT.Position * k) * ang(0, sin(t * 0.7) * 0.22 * (1 - self.up), sin(t * 1.7) * 0.03)
	put(self, "Pilot", seat)
	local swing = sin(t * 9) * 0.34 * self.up
	-- at rest both paws lie before it: hanging down they would go through the floor of the cabin
	local up: number = self.up
	put(self, "Arm", seat * cf(SHOULDER * k) * ang(0.85 - 1.1 * up, 0, 0.55 + up * 2 + swing))
	put(self, "Rest", seat * cf(v3(-SHOULDER.X, SHOULDER.Y, SHOULDER.Z) * k) * ang(0.85, 0, -0.55))
	local long: number? = self.long
	self.beamK += ((if long then 1 else 0) - self.beamK) * (1 - exp(-dt * 5))
	local p: MeshPart = self.parts.Beam
	p.Transparency = 1 - 0.28 * self.beamK
	if self.beamK > 0.01 then
		local w = 3.4 * k
		put(self, "Beam", self.at * cf(0, 0.4 * k, 0), v3(w, long or self.was or 1, w))
		self.was = long or self.was
	end
end
function Ship.destroy(self: any)
	self.model:Destroy()
end

return Ship
