--!strict
--!native
--[[ Held: what I carry, small and low at the right, in knitted gloves (the same ones that lie on the wheel).
  Held.load()                      carves the gloves and the blanket, once
  Held.set(item?, make, spilt?)    another thing or none: the old one is handed over, the new one comes up
  Held.step(cam, dt, walk, k)      walk = phase of the steps, k = 0..1 how fast I walk ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Move = require(script.Parent.Move)

local Held = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos = math.pi, math.sin, math.cos
local RED, DARK, CREAM, COAT, BRASS = c(196, 66, 54), c(206, 76, 60), c(240, 222, 186), c(40, 66, 98), c(222, 168, 78)

-- A hand around a rail that runs along X through 0,0,0; the arm comes from +Z and below. grip = radius of the rail
local function glove(s: number, grip: number): MeshPart?
	local b = Mesh.new()
	for i = 0, 3 do
		local x = s * (i - 1.5) * 0.155
		local r = grip - math.abs(i - 1.4) * 0.012
		local pts = {}
		for k = 0, 7 do
			local a = -0.5 + k / 7 * 3.5
			pts[k + 1] = v3(x + sin(a) * 0.01, sin(a) * r, cos(a) * r * 1.05)
		end
		b:tube(pts, 0.088, 9, if i % 2 == 0 then RED else DARK)
		b:blob(v3(0.176, 0.176, 0.176), 2, cf(pts[8]), if i % 2 == 0 then RED else DARK)
	end
	local up = grip - 0.17
	b:blob(v3(0.7, 0.36, 0.6), 3, cf(0, 0.1 + up * 0.7, 0.27 + up * 0.7) * ang(0.5, 0, 0), RED)
	b:tube({
		v3(-0.28 * s, 0.02, 0.36 + up),
		v3(-0.42 * s, 0.14 + up * 0.6, 0.2 + up * 0.6),
		v3(-0.5 * s, 0.17 + up, 0.03),
	}, 0.095, 9, RED)
	b:blob(v3(0.19, 0.19, 0.19), 2, cf(-0.5 * s, 0.17 + up, 0.03), RED)
	for k = 0, 1 do
		for i = 0, 4 do
			local x = (i - 2) * 0.115
			b:box(
				v3(0.055, 0.03, 0.07),
				0.01,
				cf(x, 0.275 + up * 0.7 - k * 0.03 - math.abs(i - 2) * 0.012, 0.24 + up * 0.7 + k * 0.12)
					* ang(0.42, 0, 0),
				CREAM
			)
		end
	end
	local arm = cf(0, -0.06, 0.5 + up) * ang(pi / 2 + 0.45, 0, 0)
	b:lathe({ v2(0.24, -0.04), v2(0.31, 0.02), v2(0.32, 0.2), v2(0.27, 0.27) }, 18, arm, CREAM)
	for i = 0, 11 do
		local a = i / 12 * 2 * pi
		b:box(
			v3(0.05, 0.22, 0.03),
			0.01,
			arm * cf(cos(a) * 0.32, 0.1, sin(a) * 0.32) * ang(0, -a + pi / 2, 0),
			c(214, 190, 150)
		)
	end
	b:lathe({ v2(0.36, 0.2), v2(0.42, 0.28), v2(0.46, 1.1), v2(0.56, 3.4), v2(0.3, 3.4) }, 20, arm, COAT)
	b:lathe({ v2(0.435, 0.34), v2(0.45, 0.4), v2(0.45, 0.46), v2(0.44, 0.5) }, 20, arm, BRASS)
	b:shade({ low = 0.8, high = 1.06, under = 0.24, grain = 0.14 })
	return b:build({ smooth = 60, name = "Glove", material = Enum.Material.Fabric })
end

-- a rolled patchwork blanket with two straps, along X
local function blanket(): MeshPart?
	local b = Mesh.new()
	local lie = cf(0, 0, 0) * ang(0, 0, pi / 2)
	local cloth =
		{ c(226, 85, 63), c(242, 186, 74), c(63, 134, 168), c(246, 231, 198), c(123, 160, 91), c(201, 111, 146) }
	-- patches: rings of short pieces, each a little puffed
	for ring = 0, 5 do
		for i = 0, 11 do
			local a = i / 12 * 2 * pi
			local colour = cloth[(ring * 2 + i * 5 + ring * i) % 6 + 1]
			local x = (ring - 2.5) * 0.27
			b:box(
				v3(0.262, 0.2, 0.06),
				0.028,
				cf(x, 0, 0) * ang(a + ring * 0.05, 0, 0) * cf(0, 0, 0.36) * ang(0, 0, 0),
				colour
			)
		end
	end
	b:lathe(
		{ v2(0, -0.78), v2(0.3, -0.8), v2(0.36, -0.74), v2(0.36, 0.74), v2(0.3, 0.8), v2(0, 0.78) },
		20,
		lie,
		c(226, 196, 150)
	)
	for _, s in { -1, 1 } do
		local spiral = {}
		for i = 0, 22 do
			local t = i / 22
			spiral[i + 1] = v3(s * 0.8, sin(t * 13) * (0.05 + t * 0.28), cos(t * 13) * (0.05 + t * 0.28))
		end
		b:tube(spiral, 0.03, 5, c(196, 78, 58))
		b:lathe(
			{ v2(0.415, -0.07), v2(0.43, -0.05), v2(0.43, 0.05), v2(0.415, 0.07) },
			20,
			cf(s * 0.42, 0, 0) * lie,
			c(120, 72, 44)
		)
		b:box(v3(0.17, 0.05, 0.16), 0.02, cf(s * 0.42, 0.3, 0.32) * ang(-0.82, 0, 0), BRASS)
	end
	b:shade({ low = 0.82, high = 1.05, under = 0.22, grain = 0.12 })
	return b:build({ smooth = 40, name = "Blanket", material = Enum.Material.Fabric })
end

type Bit = { part: BasePart, off: CFrame }
local templates: { [string]: Bit } = {}
local loading = false
local function keep(name: string, p: MeshPart?)
	if p then
		p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
		templates[name] = { part = p, off = cf((p:GetAttribute("Offset") :: Vector3?) or Vector3.zero) }
	end
end
function Held.load()
	if loading then
		return
	end
	loading = true
	keep("right", glove(1, 0.15))
	keep("left", glove(-1, 0.15))
	keep("wideR", glove(1, 0.38))
	keep("wideL", glove(-1, 0.38))
	keep("blanket", blanket())
end
-- the rolled blanket for others to see too
function Held.blanket(): Model?
	local t = templates.blanket
	if not t then
		return nil
	end
	local m = Instance.new("Model")
	m.Name = "Held"
	local p = t.part:Clone()
	p.CFrame = t.off
	p.Parent = m
	m.WorldPivot = CFrame.identity
	m:SetAttribute("Upright", true)
	return m
end

type Thing = { model: Model, item: string, age: number, going: number, spilt: boolean }
local mine: Thing? = nil
local old: Thing? = nil

-- how the hands hold it, seen from the thing itself
local GRIPS: { [string]: { { any } } } = {
	-- the handle of the cup is on the right, upright
	tea = { { "right", cf(0.66, -0.02, 0) * ang(0, 0, -pi / 2) * ang(0.25, 0, 0) } },
	blanket = { { "wideR", cf(0.42, 0, 0) * ang(0.5, 0, 0) }, { "wideL", cf(-0.42, 0, 0) * ang(0.5, 0, 0) } },
	-- hangs from the ring in the fist
	lamp = { { "right", cf(0, 0.92, 0) * ang(0.1, 0, 0) } },
}
-- where it is in front of the eyes, and how big
local AT: { [string]: { any } } = {
	tea = { cf(1.12, -0.98, -1.95) * ang(0.04, 0.35, 0), 0.4 },
	blanket = { cf(0.98, -1.06, -1.9) * ang(0.1, 0.3, 0.04), 0.5 },
	lamp = { cf(1.3, -0.98, -2.05) * ang(0, 0.2, 0), 0.42 },
}

function Held.set(item: string?, make: (string) -> Model, spilt: boolean?)
	if old then
		old.model:Destroy()
		old = nil
	end
	if mine then
		mine.going, mine.spilt = 0, spilt == true
		old = mine
		mine = nil
	end
	if not item then
		return
	end
	local m = make(item)
	m.Name = "Mine"
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CastShadow = false
			-- close to the eye nothing may glow like a lamp itself
			if item == "tea" and d.Material == Enum.Material.Neon then
				d.Material = Enum.Material.SmoothPlastic
				d.Color = Color3.fromHex("C2601C")
			end
		elseif d:IsA("PointLight") then
			d.Range, d.Brightness = 13, 1.1
		end
	end
	for _, g in GRIPS[item] or {} do
		local t = templates[g[1]]
		if t then
			local p = t.part:Clone()
			-- the hand is as big as a hand, whatever the thing measures
			p.CFrame = g[2] * t.off
			p.Parent = m
		end
	end
	m.WorldPivot = CFrame.identity
	local at = AT[item] or AT.tea
	m:ScaleTo(at[2])
	m.Parent = workspace.CurrentCamera
	mine = { model = m, item = item, age = 0, going = -1, spilt = false }
end

local lagX, lagY = Move.spring(0, 13, 0.6), Move.spring(0, 13, 0.6)
local hang = Move.spring(0, 6, 0.18)
local yaw0, pitch0 = 0, 0
local up = Move.spring(0, 13, 0.58)
function Held.step(cam: Camera, dt: number, walk: number, k: number)
	local a, b = mine, old
	if not a and not b then
		return
	end
	local view = cam.CFrame
	local pitch, yaw = view:ToOrientation()
	local dy = (yaw - yaw0 + pi) % (2 * pi) - pi
	local dp = pitch - pitch0
	yaw0, pitch0 = yaw, pitch
	local calm = Move.calm()
	-- the hands are a little late when I turn my head
	lagX.v += math.clamp(dy, -0.3, 0.3) * (if calm then 0 else 16)
	lagY.v += math.clamp(dp, -0.3, 0.3) * (if calm then 0 else 13)
	hang.v += math.clamp(dy, -0.3, 0.3) * (if calm then 0 else 34)
	local lx, ly = math.clamp(lagX:step(dt), -0.4, 0.4), math.clamp(lagY:step(dt), -0.3, 0.3)
	local h = math.clamp(hang:step(dt), -0.7, 0.7)
	local t = os.clock()
	local step = if calm then 0.3 else 1
	local bob = cf(cos(walk) * 0.05 * k * step, -math.abs(sin(walk)) * 0.06 * k * step + sin(t * 1.3) * 0.012, 0)
		* ang(sin(walk * 2) * 0.02 * k, 0, cos(walk) * 0.03 * k * step)
	-- on a narrow picture it comes closer to the middle, so that it is still seen
	local wide = math.min(1, cam.ViewportSize.X / math.max(1, cam.ViewportSize.Y) / 1.7)

	if a then
		a.age += dt
		up.to = 1
		if a.age <= dt then
			up.x, up.v = 0, 0
		end
		local u = up:step(dt)
		local at: CFrame = (AT[a.item] or AT.tea)[1]
		at = cf(at.X * wide, at.Y, at.Z) * at.Rotation
		local base = view
			* bob
			* cf(lx * 0.55, -ly * 0.5 - (1 - u) * 1.1, (1 - u) * 0.3)
			* at
			* ang((1 - u) * -0.7 - ly * 0.4, lx * 0.5, (1 - u) * 0.35)
		if a.item == "lamp" then
			-- it hangs from the hand and swings around the ring
			local s = 0.92 * AT.lamp[2]
			base = base * cf(0, s, 0) * ang(0, 0, h * 0.8 + sin(t * 1.9) * 0.03) * cf(0, -s, 0)
		elseif a.item == "tea" then
			-- the cup stays level, the tea does not like quick turns
			base = base * ang(0, 0, h * 0.25)
		end
		a.model:PivotTo(base)
	end
	if b then
		b.going += dt
		local g = b.going
		local at: CFrame = (AT[b.item] or AT.tea)[1]
		if g > 0.3 then
			b.model:Destroy()
			old = nil
			return
		end
		local e = g / 0.3
		local reach = sin(math.min(1, e * 1.25) * pi / 2)
		if b.spilt then
			b.model:PivotTo(view * at * cf(0, -e * e * 1.8, 0) * ang(e * 1.6, 0, e * 1.2))
		else
			-- held out to them
			b.model:PivotTo(view * at:Lerp(cf(0.25, -0.42, -2.9), reach) * cf(0, -math.max(0, e - 0.8) * 2, 0))
		end
	end
end

return Held
