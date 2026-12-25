--!strict
--!native
--[[ Walkie: Elfi's two toy walkie-talkies (docs/kyuti-story.md): chunky, yellow, scratched, a strip of tape with ELFI on both, and
on one of them, under the tape, a little label "for Nika" in her writing.
  Folk.thing("walkie"), Folk.thing("walkie_nika")   stands by itself, on a window sill for example. Foot at the pivot, front to -Z
  f:walkie(how?, nika?)     any figure with two paws: "carry" in one paw, "hands" on both open paws, "ear" against an ear, nil = none
  Walkie.crackle(at)        a soft crackle at a place, or f:crackle()
  Walkie.song(at, voice)    and one bar of the school song, hummed through it, or f:hums(voice) ]]
local Carve = require(script.Parent.Carve)
local Mesh = require(script.Parent.Kit.Mesh)
local Shape = require(script.Parent.Shape)
local Sounds = require(script.Parent.Sounds)

local Walkie = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, min, exp = math.sin, math.min, math.exp
local hex = Shape.hex

Walkie.HIGH = 0.56 -- the body without its antenna
local WIDE, DEEP = 0.36, 0.2

-- strokes of the letters she can write, in a box one high
local LETTER: { [string]: { { number } } } = {
	E = { { 0.5, 1, 0, 1, 0, 0, 0.52, 0 }, { 0, 0.52, 0.42, 0.52 } },
	L = { { 0, 1, 0, 0, 0.5, 0 } },
	F = { { 0.5, 1, 0, 1, 0, 0 }, { 0, 0.54, 0.4, 0.54 } },
	I = { { 0.1, 1, 0.1, 0 } },
	N = { { 0, 0, 0, 1, 0.5, 0.05, 0.5, 1 } },
	f = { { 0.42, 0.98, 0.22, 0.9, 0.18, 0 }, { 0, 0.56, 0.38, 0.56 } },
	o = { { 0.2, 0.56, 0.02, 0.4, 0.04, 0.1, 0.22, 0, 0.42, 0.14, 0.4, 0.46, 0.2, 0.56 } },
	r = { { 0.06, 0.56, 0.08, 0 }, { 0.08, 0.36, 0.2, 0.54, 0.36, 0.5 } },
	i = { { 0.08, 0.54, 0.08, 0 }, { 0.08, 0.8, 0.09, 0.84 } },
	k = { { 0.04, 0.98, 0.06, 0 }, { 0.38, 0.54, 0.07, 0.24, 0.4, 0 } },
	a = { { 0.38, 0.5, 0.14, 0.56, 0.02, 0.26, 0.14, 0, 0.36, 0.14, 0.38, 0.54, 0.42, 0 } },
}
-- at: the middle of the line, looks outwards along its -Z. Every letter is as crooked as those of an eight-year-old
local function write(b: Mesh.Builder, at: CFrame, text: string, high: number, r: number, c: Color3)
	local step: { [string]: number } = { I = 0.36, i = 0.3, [" "] = 0.4 }
	local long = 0
	for ch in string.gmatch(text, ".") do
		long += step[ch] or 0.68
	end
	local x = -long / 2 + 0.06
	for n, ch in string.split(text, "") do
		local tip = 0.05 * sin(n * 2.3)
		for _, line in LETTER[ch] or {} do
			local p = {}
			for i = 1, #line, 2 do
				-- seen from the front +X is on the left
				p[(i + 1) / 2] = at * v3(-(x + line[i] + tip * line[i + 1]) * high, (line[i + 1] - 0.5 + tip) * high, 0)
			end
			b:tube(p, r, 4, c)
		end
		x += step[ch] or 0.68
	end
end

function Walkie.carve(b: Mesh.Builder, nika: boolean)
	local yellow, dark, blue = hex("F4C02E"), hex("4A4652"), hex("4F8FB8")
	local front = -DEEP / 2
	local h = Walkie.HIGH
	-- round like a bar of soap, with a bumper of soft rubber at both ends, so that it may fall
	local function soap(y0: number, y1: number, grow: number, c: Color3)
		local rows = {}
		for i = 0, 10 do
			local t = math.cos(i / 10 * math.pi) -- close together at the ends, where it is round
			local k = 1 - 0.3 * math.abs(t) ^ 7
			rows[i + 1] = { (y0 + y1) / 2 + t * (y1 - y0) / 2, (WIDE + grow) * k, (DEEP + grow) * k, 0, 4.5 }
		end
		Carve.skin(b, Carve.slices(rows), 28, c)
	end
	soap(0.02, h - 0.02, 0, yellow)
	soap(0, 0.1, 0.035, hex("E8863A"))
	soap(h - 0.09, h, 0.035, hex("E8863A"))
	-- a short fat antenna with a ball on it, and a knob
	b:tube({ v3(-0.1, h - 0.03, 0.01), v3(-0.1, h + 0.2, 0.01) }, 0.042, 10, dark)
	b:blob(Vector3.one * 0.125, 2, cf(-0.1, h + 0.225, 0.01), hex("D9483A"))
	b:lathe({ v2(0.06, 0), v2(0.06, 0.06), v2(0.045, 0.075), v2(0, 0.075) }, 14, cf(0.09, h, 0), blue)
	-- the speaker: three round bars in a shallow plate. No holes in rows
	b:box(v3(0.27, 0.17, 0.03), 0.014, cf(0, 0.4, front - 0.004), hex("FFDD7A"))
	for i = -1, 1 do
		local y = 0.4 + i * 0.048
		b:tube({ v3(-0.09, y, front - 0.024), v3(0.09, y, front - 0.024) }, 0.013, 6, dark)
		b:blob(Vector3.one * 0.026, 1, cf(-0.09, y, front - 0.024), dark)
		b:blob(Vector3.one * 0.026, 1, cf(0.09, y, front - 0.024), dark)
	end
	-- the button to talk, on the side
	b:box(v3(0.05, 0.18, 0.1), 0.022, cf(WIDE / 2 + 0.008, 0.36, 0), hex("D9483A"))
	-- the tape: not quite straight, its ends go round the edges
	local tape = cf(0, 0.25, front - 0.009) * ang(0, 0, nika and -0.05 or 0.06)
	b:box(v3(WIDE - 0.05, 0.105, 0.012), 0.005, tape, hex("FBF1DA"))
	write(b, tape * cf(0, 0, -0.009), "ELFI", 0.068, 0.006, hex("3B4A7A"))
	if nika then
		local label = cf(0.015, 0.145, front - 0.009) * ang(0, 0, 0.07)
		b:box(v3(0.25, 0.08, 0.01), 0.004, label, hex("F7C9CF"))
		write(b, label * cf(0, 0, -0.007), "for Nika", 0.046, 0.0036, hex("8A3A52"))
	end
	-- scratches: thin pale lines, all short and all another way
	for _, s in
		{
			{ -0.145, 0.33, 0.05, 1.1 },
			{ 0.15, 0.2, 0.06, 0.5 },
			{ -0.13, 0.13, 0.045, -0.7 },
			{ 0.12, 0.11, 0.035, 1.9 },
		}
	do
		local mid, d = v3(s[1], s[2], front), v3(math.cos(s[4]), sin(s[4]), 0) * s[3] / 2
		b:tube({ mid - d, mid + d }, 0.0045, 4, hex("FFF0BE"))
	end
	for _, y in { 0.42, 0.2 } do
		b:tube({ v3(-0.06, y, -front), v3(0.03, y + 0.05, -front) }, 0.005, 4, hex("C99318"))
	end
	-- the clip behind
	b:box(v3(0.1, 0.26, 0.03), 0.013, cf(0, 0.34, -front + 0.03), dark)
	b:box(v3(0.1, 0.05, 0.06), 0.02, cf(0, 0.45, -front + 0.015), dark)
end

function Walkie.part(nika: boolean): BasePart?
	local b = Mesh.new()
	Walkie.carve(b, nika)
	b:shade({ low = 0.92, high = 1.04, grain = 0.02, under = 0.12 })
	return Shape.bake(b, { smooth = 50, material = Enum.Material.SmoothPlastic, reflectance = 0.02, name = "Walkie" })
end

-- ---------------------------------------------------------------- what it says
-- The school song: four short phrases, seconds after the first and how high. Every recording in it is one of the game's own
Walkie.SONG = { { 0, 1 }, { 0.98, 1.19 }, { 1.96, 1.33 }, { 2.94, 1.06 } } :: { { number } }
Walkie.BAR = 3.9
function Walkie.crackle(at: Vector3, volume: number?)
	Sounds.radio(at, volume or 0.3)
end
-- where: a function, because whoever holds it may walk on
function Walkie.song(where: () -> Vector3?, voice: string)
	local at = where()
	if not at then
		return
	end
	Walkie.crackle(at)
	for _, note in Walkie.SONG do
		task.delay(0.55 + note[1], function()
			local now = where()
			if now then
				Sounds.through(voice, now, note[2])
			end
		end)
	end
	task.delay(0.55 + Walkie.BAR, function()
		local now = where()
		if now then
			Walkie.crackle(now, 0.2)
		end
	end)
end

-- ---------------------------------------------------------------- in somebody's paws
export type Held = {
	how: string,
	nika: boolean,
	lean: number?,
	side: number?,
	shown: number?,
	at: CFrame?,
	noise: number,
	dt: number?,
}
-- has it a bowl over its head just now?
local function glazed(self: any): boolean
	return self.rig.capBall ~= nil
end
-- what the paws do. Comes after the wish and the small things, so it wins over both
function Walkie.hold(self: any, P: any, dt: number, sh: Vector3)
	local r: Held = self.radio
	local t: number = self.t
	r.noise, r.dt = math.max(0, r.noise - dt), dt
	if r.how == "hands" then
		-- shows it: both paws open below it, looks down at it and up at you
		local y = sh.Y - 0.44 + 0.015 * sin(t * 2)
		-- lean, -1 to 1: close to its own scarf, or held out to you
		local lean = r.lean or 0
		r.shown = (r.shown or 0) + (lean - (r.shown or 0)) * (1 - exp(-dt * 4))
		local out: number = r.shown or 0
		local reach = -1 - 0.14 * math.max(0, out) + 0.12 * math.max(0, -out)
		local across = 0.42 * (r.side or 0) * math.max(0, out)
		P.yaw += -0.5 * (r.side or 0) * math.max(0, out)
		y += 0.08 * math.max(0, -out) + 0.12 * math.max(0, out)
		P.L, P.R = v3(-0.17 + across, y, reach), v3(0.17 + across, y, reach)
		P.bow -= 0.05
		P.browUp = 0.5
		if (t + self.n) % 5 < 2.6 then
			P.gazeYaw, P.gazePitch = 0, if glazed(self) then -0.2 else -0.5
		else
			P.gazeCam = true
		end
	elseif r.how == "ear" then
		-- on its right side, beside the cheek; the head leans into it
		P.R = v3(sh.X + 0.36, sh.Y + 0.4, -0.14)
		P.roll -= 0.16
		P.yaw += 0.12
		if r.noise > 0 then
			P.browUp, P.shut = 0.9, 0
			P.mouth, P.open = "o", 0.25
		end
	else
		-- hangs from one paw
		P.R = v3(sh.X + 0.3, sh.Y - 0.5, -0.22)
	end
end
-- where it is then: after the arms, so that it lies in the paw that is really there
function Walkie.place(self: any)
	local r: Held = self.radio
	local J, rig = self.J, self.rig
	local body: CFrame = J.body
	local arm = J.foreR or J.armR
	local long: number = if J.foreR then rig.foreLong else rig.arm
	local paw = body:PointToObjectSpace(arm * v3(0, -long * 0.86, 0))
	local to: CFrame
	if r.how == "hands" then
		local other = body:PointToObjectSpace((J.foreL or J.armL) * v3(0, -long * 0.86, 0))
		-- leans back a little, so that one can read it from the aisle, and stays in front of scarf and bowl
		-- (a bowl begins far below the chin: there the antenna has to lean away from it)
		local mid = (paw + other) / 2
		to = if glazed(self)
			then cf(mid + v3(0, -0.02, -0.2)) * ang(-0.2, 0, 0)
			else cf(mid + v3(0, 0.06, -0.16)) * ang(0.2, 0, 0)
	elseif r.how == "ear" then
		local head = body:ToObjectSpace(J.head)
		to = cf(paw + v3(0.03, 0.06, 0)) * head.Rotation * ang(0.1, 1.25, 0.12) * cf(0, -0.3, -0.05)
	else
		to = cf(paw) * ang(0.12, 0, 0) * cf(0, -0.3, -0.12)
	end
	local was = r.at
	local now = if was and not self.fresh then was:Lerp(to, 1 - exp(-14 * min(r.dt or 0.016, 0.1))) else to
	r.at = now
	-- it shakes a little while it speaks
	local k = min(1, r.noise * 3) * 0.05
	J.walkie = body * now * ang(sin(self.t * 47) * k * 0.5, 0, sin(self.t * 39) * k)
end

return Walkie
