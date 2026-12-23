--!strict
-- The cockpit, seen from the seat. It hangs in front of your eyes and turns with the machine: the sticks do what
-- your hands do, every gauge shows a true value, and each part you wear is a module plugged into the dashboard
-- in the paint of the foe it came from. What it shows is not on the HUD in this view.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Art = require(script.Parent.Parent.Art)
local Cab = require(ReplicatedStorage.Shared.Sim.Cab)
local CabParts = require(script.Parent.CabParts)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Graft = require(ReplicatedStorage.Shared.Sim.Graft)
local Parts = require(script.Parent.Parts)
local Pilot = require(script.Parent.Pilot)
local Rig = require(script.Parent.Rig)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Cockpit = {}

local at = CFrame.new
local rot = CFrame.Angles
local V = Vector3.new
local WHITE = Color3.new(1, 1, 1)
local PANEL = CabParts.Panel
local ARM = 0.42 -- your arms next to the size of an avatar

type Item = { mesh: BasePart, off: CFrame, cf: CFrame }
type Module = {
	slot: Cab.Slot,
	home: CFrame, -- in the cab
	empty: Item,
	blank: Item,
	ring: Item,
	body: Item?,
	glow: Item?,
	paint: Color3,
	kick: number,
	flash: number,
	since: number, -- when it was plugged in or knocked out
	falling: { Item }?,
}

local me = Players.LocalPlayer
local folder: Folder? = nil
local fixed: { Item } = {}
local items: { [string]: Item } = {}
local modules: { [string]: Module } = {}
local slots: { Cab.Slot } = {}
local arms: Pilot.Arms? = nil
local drawnRig: Rig.Rig? = nil
local drawnParts: any = nil
local up = false -- on screen now

local gauge: { [string]: any } = {}
local lamp: PointLight
local sparks: ParticleEmitter

local bootAt = -100
local pullAt, dashAt = -100, -100
local hullShown, hullSeen, cracks = 0, 1, 0
local tilt, turn = Vector2.zero, Vector2.zero
local squeeze = 0
local sway, swayVel, lastVel = Vector2.zero, Vector2.zero, Vector3.zero
local yawWas, lag = 0, 0
local shake = 0

local moveParts: { BasePart } = {}
local moveTo: { CFrame } = {}

-- ---------------------------------------------------------------- building
local function item(name: string, cf: CFrame, tint: Color3?): Item?
	local t = Parts.get(name)
	if t == nil then
		return nil
	end
	local m = t:Clone()
	m.Anchored = true
	m.CanCollide, m.CanQuery, m.CanTouch = false, false, false
	m.CastShadow = false
	m.Color = tint or WHITE
	m.Parent = folder
	return { mesh = m, off = at((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero), cf = cf }
end

local function plate(size: Vector3, cf: CFrame, color: Color3?): Item
	local p = Instance.new("Part")
	p.Size = size
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch = false, false, false
	p.CastShadow = false
	p.Transparency = if color then 0 else 1
	p.Color = color or WHITE
	p.Material = Enum.Material.SmoothPlastic
	p.Parent = folder
	return { mesh = p, off = CFrame.identity, cf = cf }
end

-- Everything flat on the panel is one sheet of decals: dial faces, the counter, the scope, the stencils.
local PX = 320
local function frame(parent: Instance, x: number, y: number, w: number, h: number, color: Color3?): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.BorderSizePixel = 0
	f.BackgroundTransparency = if color then 0 else 1
	f.BackgroundColor3 = color or WHITE
	f.Parent = parent
	return f
end
local function round(f: Frame): Frame
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0.5, 0)
	c.Parent = f
	return f
end
local function ring(f: Frame, thick: number, color: Color3)
	local s = Instance.new("UIStroke")
	s.Thickness = thick
	s.Color = color
	s.Parent = f
end
local function shrink(f: Frame, by: number)
	local s = Instance.new("UIScale")
	s.Scale = by
	s.Parent = f
end
local function word(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	px: number,
	color: Color3
): TextLabel
	local t = Instance.new("TextLabel")
	t.AnchorPoint = Vector2.new(0.5, 0.5)
	t.Position = UDim2.fromOffset(x, y)
	t.Size = UDim2.fromOffset(w, px * 1.3)
	t.BackgroundTransparency = 1
	t.FontFace = Art.Display
	t.TextSize = px
	t.TextColor3 = color
	t.Text = text
	t.Parent = parent
	return t
end

-- Where the gauges sit on the panel. What you glance at in a fight is in the upper row, right under the window.
local HULL, COUNT = V(-0.47, 0.215, 0), V(0.47, 0.2, 0)
local TAG, SCOPE, LAMP = V(-0.44, -0.12, 0), V(0, -0.09, 0), V(0.44, -0.12, 0)
local SMALL = 0.84 -- the scope and the counter, against the size they are drawn at
local function faces()
	local sheet = plate(V(2.6, 1, 0.01), PANEL * at(0, 0, 0.012))
	table.insert(fixed, sheet)
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PX
	gui.LightInfluence = 0.35
	gui.Brightness = 1
	gui.Parent = sheet.mesh
	local function px(p: Vector3): (number, number)
		return (p.X + 1.3) * PX, (0.5 - p.Y) * PX
	end
	-- hull
	local x, y = px(HULL)
	local d = round(frame(gui, x, y, 116, 116, Art.White))
	for i = 0, 10 do
		local a = Cab.needle(i / 10)
		local low = i / 10 <= Cab.Warn
		local tick = frame(
			d,
			58 - math.sin(a) * 47,
			58 - math.cos(a) * 47,
			if i % 5 == 0 then 6 else 4,
			if i % 5 == 0 then 18 else 12,
			if low then Art.Red else Art.Black
		)
		tick.Rotation = -math.deg(a)
	end
	word(d, "HULL", 58, 92, 80, 17, Art.Black)
	gauge.hullShade = round(frame(d, 58, 58, 118, 118, Art.Black))
	-- scope: you in the middle, looking up
	x, y = px(SCOPE)
	d = round(frame(gui, x, y, 128, 128, Art.White))
	shrink(d, SMALL)
	ring(round(frame(d, 64, 64, 84, 84)), 2, Art.Bone)
	ring(round(frame(d, 64, 64, 40, 40)), 2, Art.Bone)
	for _, a in { -29, 29 } do
		local line = frame(d, 64 + math.sin(math.rad(a)) * 31, 64 - math.cos(math.rad(a)) * 31, 2, 62, Art.Bone)
		line.Rotation = a
	end
	local you = frame(d, 64, 64, 12, 12, Art.YellowDeep)
	you.Rotation = 45
	gauge.blip = round(frame(d, 64, 30, 20, 20, Art.Red))
	ring(gauge.blip, 3, Art.Black)
	gauge.far = word(d, "", 64, 106, 90, 20, Art.Black)
	gauge.scopeShade = round(frame(d, 64, 64, 130, 130, Art.Black))
	-- height: three drums behind a window
	x, y = px(COUNT)
	word(gui, "HEIGHT", x, y - 45, 140, 17, Art.White)
	local box = frame(gui, x, y, 150, 72, Art.Black)
	shrink(box, SMALL)
	ring(box, 4, Art.White)
	gauge.drums = {}
	for i = 1, 3 do
		local win = frame(box, ({ 24, 64, 110 })[i], 36, 36, 60, if i == 3 then Art.Yellow else Art.White)
		win.ClipsDescendants = true
		local strip = frame(win, 18, 0, 36, 60 * 11)
		strip.AnchorPoint = Vector2.new(0.5, 0)
		for n = 0, 10 do
			word(strip, tostring(n % 10), 18, 30 + n * 60, 44, 46, Art.Black)
		end
		gauge.drums[i] = strip
	end
	round(frame(box, 87, 62, 9, 9, Art.Yellow))
	word(box, "m", 138, 50, 20, 20, Art.White)
	gauge.countShade = frame(box, 75, 36, 150, 72, Art.Black)
	-- whose seat this is
	x, y = px(TAG)
	local tag = frame(gui, x, y, 118, 62, Art.Yellow)
	word(tag, "PILOT", 59, 16, 110, 15, Art.Black)
	local name = word(tag, string.upper(me.DisplayName), 59, 41, 106, 20, Art.Black)
	name.TextScaled = true
	x, y = px(LAMP)
	word(gui, "DANGER", x, y - 36, 110, 14, Art.White)
end

-- Built once, a few parts per frame while the climb starts, so that pressing V costs nothing.
local built = false
local function build(rest: () -> ())
	local f = Instance.new("Folder")
	f.Name = "Cab"
	folder = f
	for _, name in { "cabdash", "cabframe" } do
		local i = item(name, CFrame.identity)
		if i then
			i.mesh.Name = name
			table.insert(fixed, i)
		end
	end
	local hood = item("cabhood", CFrame.identity, Art.Yellow)
	if hood then
		table.insert(fixed, hood)
	end
	for _, p in { HULL, SCOPE } do
		local i = item("cabbezel", PANEL * at(p))
		if i then
			if p == SCOPE then
				i.mesh.Size *= Vector3.new(1.1 * SMALL, 1.1 * SMALL, 1)
			end
			table.insert(fixed, i)
		end
	end
	local dome = item("cabdome", PANEL * at(LAMP) * rot(math.pi / 2, 0, 0))
	if dome then
		table.insert(fixed, dome)
	end
	rest()
	faces()
	local function moving(key: string, name: string, tint: Color3?)
		rest()
		local i = item(name, CFrame.identity, tint)
		if i then
			items[key] = i
		end
	end
	moving("needle", "cabneedle", Art.Red)
	moving("dome", "cabdomeglow", Art.RedDeep)
	moving("stickL", "cabstick")
	moving("stickR", "cabstick")
	moving("lever", "cablever")
	moving("throttle", "cabthrottle")
	moving("nut", "cabnut")
	items.string = plate(V(0.01, 1, 0.01), CFrame.identity, Art.Bone)
	items.finger = plate(V(0.085, 0.075, 0.17), CFrame.identity, WHITE)
	for i, spot in CabParts.Cracks do
		moving("crack" .. i, "cabcrackglow" .. i)
		local c = items["crack" .. i]
		if c then
			c.cf = spot
			c.mesh.Transparency = 1
		end
	end
	for _, socket in Cab.Order do
		rest()
		local home = CabParts.Slots[socket]
		local empty, blank = item("cabslot", home), item("cabblank", home)
		local glow = item("cabslotglow", home, Art.Yellow)
		if empty and blank and glow then
			table.insert(fixed, empty)
			table.insert(fixed, blank)
			table.insert(fixed, glow)
			modules[socket] = {
				slot = { socket = socket, state = "blank" },
				home = home,
				empty = empty,
				blank = blank,
				ring = glow,
				paint = Art.Yellow,
				kick = 0,
				flash = 0,
				since = -100,
			}
		end
	end
	local bulb = plate(V(0.1, 0.1, 0.1), at(0, 0.1, -0.9))
	table.insert(fixed, bulb)
	lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 232, 206)
	lamp.Range = 5
	lamp.Shadows = false
	lamp.Parent = bulb.mesh
	local wire = plate(V(0.1, 0.1, 0.1), PANEL * at(0.75, 0.3, 0.1))
	table.insert(fixed, wire)
	sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.LightEmission = 1
	sparks.LightInfluence = 0
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 226, 150), Art.Orange)
	sparks.Size = NumberSequence.new(0.07, 0)
	sparks.Lifetime = NumberRange.new(0.25, 0.6)
	sparks.Speed = NumberRange.new(1.2, 3)
	sparks.SpreadAngle = Vector2.new(70, 70)
	sparks.Acceleration = V(0, -7, 0)
	sparks.EmissionDirection = Enum.NormalId.Back
	sparks.Enabled = false
	sparks.Parent = wire.mesh
	built = true
end

function Cockpit.prepare()
	local from = os.clock()
	while not Parts.Ready and os.clock() - from < 20 do
		task.wait(0.1)
	end
	if folder or not Parts.Ready then
		return
	end
	local n = 0
	build(function()
		n += 1
		if n % 3 == 0 then
			task.wait()
		end
	end)
	local home: any = folder
	arms = arms or Pilot.arms(me.UserId, ARM, home)
end

-- ---------------------------------------------------------------- what you wear
local GLOW: { [string]: Color3 } = {
	rail = Color3.fromRGB(150, 240, 255),
	arc = Color3.fromRGB(236, 150, 255),
	mortar = Color3.fromRGB(255, 190, 90),
	blaster = Color3.fromRGB(255, 240, 170),
}

local function worn(rig: Rig.Rig): { [string]: Cab.Worn }
	local out: { [string]: Cab.Worn } = {}
	for _, p in rig.parts do
		local socket, id = p:GetAttribute("Socket"), p:GetAttribute("BlockId")
		if type(socket) == "string" and type(id) == "string" and GLOW[id] and p.Parent == rig.model then
			out[socket] = { gun = id, paint = tostring(p:GetAttribute("Paint") or "") }
		end
	end
	return out
end

local function take(list: { Item })
	for _, i in list do
		i.mesh:Destroy()
	end
end

local function plug(m: Module, slot: Cab.Slot, now: number, quiet: boolean)
	if m.body then
		take({ m.body })
	end
	if m.glow then
		take({ m.glow })
	end
	local gun = slot.gun or "blaster"
	local coat = if slot.paint and slot.paint ~= "" then Defs.paint(slot.paint) else nil
	m.paint = if coat then Defs.color(coat.color) else Art.Yellow
	m.body = item("mod" .. gun, m.home, m.paint)
	m.glow = item("mod" .. gun .. "glow", m.home, GLOW[gun])
	m.since = if quiet then now - 10 else now
	m.flash = if quiet then 0 else 1.6
end

local function rewire(rig: Rig.Rig, now: number)
	local after = Cab.slots(worn(rig), Graft.Sockets)
	local first = drawnRig ~= rig
	local changes = Cab.changes(if first then {} else slots, after)
	for _, s in after do
		local m = modules[s.socket]
		if m then
			m.slot = s
			m.blank.mesh.Transparency = if s.state == "blank" then 0 else 1
			m.empty.mesh.Transparency = if s.state == "blank" then 1 else 0
			if s.state ~= "on" and m.body and first then
				take({ m.body :: Item })
				take({ m.glow :: Item })
				m.body, m.glow = nil, nil
			end
		end
	end
	for _, c in changes do
		local m = modules[c.socket]
		if m and c.what == "plug" then
			plug(m, m.slot, now, first)
			if not first then
				Sfx.play("snap", { vol = 0.7 })
			end
		elseif m and m.body then
			if m.falling then
				take(m.falling)
			end
			m.falling = { m.body, m.glow :: Item }
			m.body, m.glow = nil, nil
			m.since = now
			sparks:Emit(14)
		end
	end
	slots = after
	drawnRig, drawnParts = rig, rig.parts
end

-- ---------------------------------------------------------------- what your hands do
-- The lamps come on one after the other. You can already move and shoot.
function Cockpit.boot()
	bootAt = os.clock()
	hullShown = 0
	local mine = bootAt
	for i = 0, 3 do
		task.delay(0.1 + i * 0.33, function()
			if bootAt == mine and up then
				Sfx.play("lamp", { step = i, vol = 0.8 })
			end
		end)
	end
end

function Cockpit.pull()
	if up and os.clock() - pullAt > 0.4 then
		pullAt = os.clock()
		Sfx.play("lever", { vol = 0.7 })
	end
end

function Cockpit.dash()
	if up then
		dashAt = os.clock()
	end
end

function Cockpit.leave()
	if up then
		up = false
		if folder then
			folder.Parent = nil
		end
	end
end

local function bump(t: number, out: number, hold: number, back: number): number
	if t < 0 then
		return 0
	elseif t < out then
		local e = t / out
		return 1 - (1 - e) ^ 3
	elseif t < out + hold then
		return 1
	end
	return math.clamp(1 - (t - out - hold) / back, 0, 1)
end

local function place(i: Item?, cf: CFrame)
	if i then
		table.insert(moveParts, i.mesh)
		table.insert(moveTo, cf * i.off)
	end
end

-- Your foe. Other players' foes are in yards of their own, far away.
local function foeOf(from: Vector3): Rig.Rig?
	local best: Rig.Rig?, near = nil, 500
	for _, r in Rig.All do
		if r.side == "foe" and r.model.Parent and r.model.Parent.Name ~= "Debris" and r.model:GetAttribute("Climb") then
			local d = (r.pos - from).Magnitude
			if d < near then
				best, near = r, d
			end
		end
	end
	return best
end

local STICK_L, STICK_R = CabParts.StickL, CabParts.StickR
local GRIP = 0.5
local LOW = 0.035 -- how far the whole cab sits under your line of sight

-- One frame. `eye` is where you sit, looking level along `yaw` and up along `pitch`.
function Cockpit.seated(eye: Vector3, yaw: number, pitch: number, rig: Rig.Rig, dt: number)
	local home = folder
	if home == nil or not built then
		return
	end
	local now = os.clock()
	if not up then
		up = true
		home.Parent = workspace
		yawWas = yaw
	end
	if rig ~= drawnRig or rig.parts ~= drawnParts then
		if rig ~= drawnRig then
			cracks, hullSeen = 0, 1
		elseif rig.parts ~= drawnParts then
			cracks = 0 -- a new set of parts comes with a repair
		end
		rewire(rig, now)
	else
		for _, s in slots do
			-- shot off: the module goes with it
			if s.state == "on" then
				local still = false
				for _, p in rig.parts do
					if p:GetAttribute("Socket") == s.socket and p.Parent == rig.model then
						still = true
						break
					end
				end
				if not still then
					rewire(rig, now)
					break
				end
			end
		end
	end
	table.clear(moveParts)
	table.clear(moveTo)

	-- The cab is bolted to the machine: it trails a fast turn a little, and stays lower than your eyes when you
	-- look up. It never rolls, so the horizon in the window is the real one.
	local spin = (yaw - yawWas) / math.max(dt, 1 / 240)
	yawWas = yaw
	lag += (math.clamp(-spin * 0.02, -0.05, 0.05) - lag) * (1 - math.exp(-dt * 10))
	shake = math.max(0, shake - dt * 4)
	local sit = math.clamp(pitch * 0.2, -0.03, 0.12)
	local jolt = math.sin(now * 70) * shake * 0.006
	local cab = CFrame.new(eye) * CFrame.fromOrientation(pitch - sit - LOW + jolt, yaw + lag, 0)

	local boot = now - bootAt
	local function lit(i: number): number
		return Cab.lit(i, boot)
	end
	for _, i in fixed do
		place(i, cab * i.cf)
	end

	-- gauges
	local hull = (rig.model:GetAttribute("Health") :: number?) or 1
	if hull < hullSeen - 0.004 then
		local n = Cab.crack(cracks, hullSeen, hull)
		if n > cracks then
			cracks = n
			sparks:Emit(26)
			shake = 1
		end
	end
	if hull < Cab.Warn and hullSeen >= Cab.Warn then
		Sfx.play("alarm", { vol = 0.6 })
	end
	hullSeen = hull
	hullShown += (hull * lit(2) - hullShown) * (1 - math.exp(-dt * 9))
	gauge.hullShade.BackgroundTransparency = 0.25 + 0.75 * lit(2)
	gauge.scopeShade.BackgroundTransparency = 0.25 + 0.75 * lit(3)
	gauge.countShade.BackgroundTransparency = 0.25 + 0.75 * lit(4)
	place(items.needle, cab * PANEL * at(HULL) * rot(0, 0, Cab.needle(hullShown) + math.sin(now * 50) * shake * 0.12))
	local danger = hull < Cab.Warn
	local dome = items.dome
	if dome then
		local on = danger and now % 0.7 < 0.42 or boot > 0.1 and boot < 0.5
		dome.mesh.Color = if on then Color3.fromRGB(255, 74, 48) else Art.RedDeep
		dome.mesh.Material = if on then Enum.Material.Neon else Enum.Material.SmoothPlastic
		place(dome, cab * PANEL * at(LAMP) * rot(math.pi / 2, 0, 0))
	end
	lamp.Brightness = lit(1) * (if danger and now % 0.7 < 0.42 then 0.9 else 0.7)
	lamp.Color = if danger and now % 0.7 < 0.42 then Color3.fromRGB(255, 120, 90) else Color3.fromRGB(255, 232, 206)
	local cell = rig.k * 2
	local drums = Cab.drums(cell * 6.55)
	for i, strip in gauge.drums do
		(strip :: Frame).Position = UDim2.fromOffset(18, -60 * drums[i])
	end
	local foe = foeOf(rig.pos)
	local blip = gauge.blip :: Frame
	blip.Visible = foe ~= nil
	if foe then
		local rel = CFrame.fromOrientation(0, yaw, 0):VectorToObjectSpace(foe.pos - rig.pos)
		local x, y = Cab.blip(rel.X, -rel.Z, 220)
		blip.Position = UDim2.fromOffset(64 + x * 50, 64 - y * 50)
		local far = `{math.floor(Vector2.new(rel.X, rel.Z).Magnitude + 0.5)} m`
		if gauge.far.Text ~= far then
			gauge.far.Text = far
		end
	elseif gauge.far.Text ~= "" then
		gauge.far.Text = ""
	end

	-- modules
	for i, socket in Cab.Order do
		local m = modules[socket]
		if m then
			local on = lit(4 + i)
			local ringMesh = m.ring.mesh
			local ask = m.slot.state == "next" and on > 0
			ringMesh.Transparency = if ask and now % 0.9 < 0.55 then 0 else 1
			m.kick *= math.exp(-dt * 14)
			m.flash = math.max(0, m.flash - dt * 5)
			local body, glow = m.body, m.glow
			if body and glow then
				-- Slammed in: comes from your side of the panel and overshoots a hair.
				local t = math.clamp((now - m.since) / 0.28, 0, 1)
				local out = (1 - t) ^ 3 * 0.7 + m.kick * 0.05
				local cf = cab * m.home * at(0, (1 - t) * 0.12, out)
				place(body, cf)
				place(glow, cf)
				local gun = m.slot.gun or "blaster"
				glow.mesh.Material = if on > 0 then Enum.Material.Neon else Enum.Material.SmoothPlastic
				glow.mesh.Color = Art.GunDark:Lerp(
					GLOW[gun]:Lerp(WHITE, math.min(1, m.flash)),
					on * (0.72 + 0.28 * math.min(1, m.flash))
				)
			end
			local fall = m.falling
			if fall then
				local t = now - m.since
				if t > 0.7 then
					take(fall)
					m.falling = nil
				else
					local cf = cab * at(0, -4.5 * t * t, 0.7 * t) * m.home * rot(t * 5, t * 1.5, t * 3)
					fall[2].mesh.Color = Art.GunDark
					fall[2].mesh.Material = Enum.Material.SmoothPlastic
					place(fall[1], cf)
					place(fall[2], cf)
				end
			end
		end
	end

	-- glass
	for i in CabParts.Cracks do
		local c = items["crack" .. i]
		if c then
			c.mesh.Transparency = if i <= cracks then 0.35 else 1
			place(c, cab * c.cf)
		end
	end

	-- sticks, levers, hands
	local soft = 1 - math.exp(-dt * 16)
	tilt = tilt:Lerp(Rig.Drive.walk, soft)
	turn = turn:Lerp(Rig.Drive.turn, soft)
	squeeze += ((if Rig.Drive.fire then 1 else 0) - squeeze) * (1 - math.exp(-dt * 24))
	local buzz = if Rig.Drive.fire then math.sin(now * 55) * 0.006 else 0
	local left = cab * STICK_L * rot(-tilt.Y * 0.3, 0, -tilt.X * 0.3)
	local right = cab * STICK_R * rot(-turn.Y * 0.3, 0, -turn.X * 0.34) * at(0, buzz, 0)
	place(items.stickL, left)
	place(items.stickR, right)
	local pulled = bump(now - pullAt - 0.09, 0.12, 0.12, 0.3)
	local lever = cab * CabParts.Lever * rot(0.72 * pulled - 0.16, 0, 0)
	place(items.lever, lever)
	local shoved = bump(now - dashAt, 0.07, 0.25, 0.35)
	place(items.throttle, cab * CabParts.Throttle * rot(0.45 - 1.05 * shoved, 0, 0))
	if arms == nil or Pilot.better(arms, me.UserId) then
		if arms then
			arms.body.model:Destroy()
		end
		arms = Pilot.arms(me.UserId, ARM, home)
	end
	local a = arms
	if a then
		local reach = bump(now - pullAt, 0.09, 0.3, 0.16)
		local grip = (left * at(0, GRIP, 0.02)).Position:Lerp((lever * at(0, 0.44, 0.03)).Position, reach)
		local trigger = (right * at(0, GRIP, 0.02 + squeeze * 0.012)).Position
		Pilot.poseArms(a, cab * CabParts.Chest, 0.92, { Left = grip, Right = trigger }, moveParts, moveTo)
		local hand = Pilot.hand(a, "Right")
		local finger = items.finger
		finger.mesh.Color = hand.Color
		place(finger, right * at(-0.02, 0.63, -0.1) * rot(-0.15 - squeeze * 0.75, 0, 0) * at(0, 0, -0.03))
	end

	-- A nut on a string. It feels the steps and the turns, so your eyes do not have to.
	local vel = CFrame.fromOrientation(0, yaw, 0):VectorToObjectSpace(rig.vel)
	local push = (vel - lastVel) / math.max(dt, 1 / 240)
	lastVel = vel
	local drive = Vector2.new(-math.clamp(push.X, -90, 90) * 0.09 - spin * 1.1, math.clamp(push.Z, -90, 90) * 0.09)
	swayVel += (drive - sway * 34 - swayVel * 1.7) * dt
	swayVel += Vector2.new(if math.sin(rig.phase) > 0 then 1 else -1, 0.5) * math.clamp(-rig.bobVel, 0, 6) * dt * 1.6
	sway += swayVel * dt
	sway = Vector2.new(math.clamp(sway.X, -0.9, 0.9), math.clamp(sway.Y, -0.9, 0.9))
	local hook = cab * CabParts.Hook
	local hang = CFrame.new(hook.Position) * CFrame.fromOrientation(0, yaw, 0) * rot(sway.Y, 0, sway.X)
	local rope = items.string
	rope.mesh.Size = V(0.008, CabParts.String, 0.008)
	place(rope, hang * at(0, -CabParts.String / 2, 0))
	place(items.nut, hang * at(0, -CabParts.String + 0.01, 0))

	workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
end

function Cockpit.fired(rig: Rig.Rig, key: number)
	if not up or rig ~= drawnRig then
		return
	end
	for _, p in rig.parts do
		if p:GetAttribute("Key") == key then
			local m = modules[tostring(p:GetAttribute("Socket"))]
			if m then
				m.kick = math.min(1.4, m.kick + 1)
				m.flash = 1.2
			end
			return
		end
	end
end

return Cockpit
