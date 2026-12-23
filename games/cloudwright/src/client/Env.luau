--!strict
--!native
-- The place itself: dawn light, painted sky, the drifting cloud sea, Haven, the isles, the Storm Wall.
-- Everything here is scenery; the server owns the invisible colliders underneath.
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Mesh = require(script.Parent.Kit.Mesh)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local Scenery = require(script.Parent.Scenery)
local ShipArt = require(script.Parent.ShipArt)
local Sky = require(script.Parent.Kit.Sky)
local WorldGen = require(ReplicatedStorage.Shared.Sim.WorldGen)

local C = Color3.fromRGB
local V = Vector3.new
local sin, cos, pi = math.sin, math.cos, math.pi

local Env = {}
Env.ready = false
Env.SEED = 4242
Env.SeaLevel = 32
-- Ships at anchor; Fleet fades them like any other when they come between the camera and your deck.
Env.anchored = {} :: { { rig: any, ghost: number } }

local folder = Instance.new("Folder")
folder.Name = "Scenery"

type Mover = (t: number, dt: number, eye: Vector3) -> ()
local movers: { Mover } = {}
local bells: { [string]: { swing: number, vel: number } } = {}

------------------------------------------------------------------ light

local mood = { storm = 0, surge = 0, flash = 0 }
local weatherDirty = true
local atmosphere: Atmosphere
local grade: ColorCorrectionEffect
local bloom: BloomEffect

local function aimSun(want: Vector3)
	local best, bestClock, bestLat = -2, 7, 0
	for clock = 6.2, 17.8, 0.2 do
		Lighting.ClockTime = clock
		for lat = -80, 80, 8 do
			Lighting.GeographicLatitude = lat
			local d = Lighting:GetSunDirection():Dot(want)
			if d > best then
				best, bestClock, bestLat = d, clock, lat
			end
		end
	end
	Lighting.ClockTime = bestClock
	Lighting.GeographicLatitude = bestLat
end

local function light()
	for _, child in Lighting:GetChildren() do
		if child:IsA("PostEffect") or child:IsA("Atmosphere") or child:IsA("Sky") then
			child:Destroy()
		end
	end
	-- Low sun off the starboard bow: long warm rims, lilac shade.
	aimSun(V(0.72, 0.46, -0.3).Unit)
	Lighting.Brightness = 2.1
	Lighting.Ambient = C(150, 128, 148)
	Lighting.OutdoorAmbient = C(192, 166, 176)
	Lighting.ColorShift_Top = C(70, 36, 8)
	Lighting.ColorShift_Bottom = C(16, 8, 30)
	Lighting.EnvironmentDiffuseScale = 0.35
	Lighting.EnvironmentSpecularScale = 0.4
	Lighting.ExposureCompensation = 0
	Lighting.GlobalShadows = true
	Lighting.ShadowSoftness = 0.4

	atmosphere = Instance.new("Atmosphere")
	atmosphere.Density = 0.27
	atmosphere.Offset = 0.12
	atmosphere.Haze = 1.7
	atmosphere.Glare = 0.2
	atmosphere.Color = C(255, 222, 200)
	atmosphere.Decay = C(244, 196, 190)
	atmosphere.Parent = Lighting

	grade = Instance.new("ColorCorrectionEffect")
	grade.Saturation = 0.14
	grade.Contrast = 0.07
	grade.TintColor = C(255, 248, 240)
	grade.Parent = Lighting

	bloom = Instance.new("BloomEffect")
	bloom.Intensity = 0.34
	bloom.Size = 30
	bloom.Threshold = 1.35
	bloom.Parent = Lighting

	local rays = Instance.new("SunRaysEffect")
	rays.Intensity = 0.05
	rays.Spread = 0.7
	rays.Parent = Lighting
end

local function sky()
	local painted = Sky.paint({
		zenith = C(64, 104, 164),
		mid = C(168, 158, 196),
		horizon = C(255, 200, 158),
		ground = C(250, 204, 180),
		sun = V(0.62, 0.17, -0.77),
		sunColor = C(255, 226, 168),
		glow = 0.72,
		clouds = 0.5,
		cloudLight = C(255, 232, 206),
		cloudDark = C(196, 142, 172),
		cloudScale = 1.5,
		seed = 11,
		size = 384,
	})
	if painted then
		painted.CelestialBodiesShown = false
		painted.StarCount = 0
		painted.Parent = Lighting
	end
end

-- Weather follows the ship: 0 calm .. 1 deep in the gale; surge greens and darkens everything.
function Env.setMood(storm: number, surge: boolean)
	local s = if surge then 1 else 0
	if mood.storm ~= storm or mood.surge ~= s then
		mood.storm = storm
		mood.surge = s
		weatherDirty = true
	end
end

local shown = { storm = 0, surge = 0 }
function Env.storm(): number
	return math.clamp(shown.storm, 0, 1)
end
local function weather(dt: number)
	if not weatherDirty and mood.flash <= 0 then
		return
	end
	local k = math.min(1, dt * 0.7)
	shown.storm += (mood.storm - shown.storm) * k
	shown.surge += (mood.surge - shown.surge) * k
	mood.flash = math.max(0, mood.flash - dt * 4)
	if math.abs(mood.storm - shown.storm) < 1e-4 and math.abs(mood.surge - shown.surge) < 1e-4 and mood.flash <= 0 then
		shown.storm = mood.storm
		shown.surge = mood.surge
		weatherDirty = false
	end
	-- A surge turns the morning to rose and violet; only the Storm Wall itself goes slate blue.
	local s, r = math.clamp(shown.storm, 0, 1), math.clamp(shown.surge, 0, 1)
	atmosphere.Density = 0.27 + s * 0.1 + r * 0.02
	atmosphere.Color = C(255, 222, 200):Lerp(C(240, 186, 176), r):Lerp(C(126, 140, 178), s)
	atmosphere.Decay = C(244, 196, 190):Lerp(C(206, 140, 168), r):Lerp(C(64, 72, 118), s)
	Lighting.Brightness = 2.1 - s * 0.9 - r * 0.2 + mood.flash * 1.6
	Lighting.OutdoorAmbient = C(192, 166, 176):Lerp(C(162, 124, 184), r):Lerp(C(106, 112, 160), s)
	grade.TintColor = C(255, 248, 240):Lerp(C(255, 234, 246), r):Lerp(C(222, 234, 255), s)
	grade.Saturation = 0.14 + r * 0.06 - s * 0.1
end

------------------------------------------------------------------ helpers

local function put(t: MeshPart?, cf: CFrame, scale: number?, shadow: boolean?): MeshPart?
	if not t then
		return nil
	end
	local p = Mesh.place(t, cf, folder, scale)
	p.CastShadow = shadow == true
	return p
end

local function anchor(pos: Vector3): Part
	local p = Instance.new("Part")
	p.Size = V(1, 1, 1)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CFrame = CFrame.new(pos)
	p.Parent = folder
	return p
end

local function lamp(pos: Vector3, range: number, bright: number)
	local a = anchor(pos)
	local l = Instance.new("PointLight")
	l.Color = C(255, 184, 100)
	l.Range = range
	l.Brightness = bright
	l.Parent = a
end

-- Falling water: a glassy core with two streaked sheets sliding over it, and spray where it meets cloud.
local function waterfall(top: Vector3, out: Vector3, width: number, drop: number)
	local base = anchor(top)
	local side = out:Cross(Vector3.yAxis).Unit
	local function sheet(
		w: number,
		push: number,
		color: ColorSequence,
		tr: NumberSequence,
		tex: string?,
		speed: number,
		len: number
	)
		local a0 = Instance.new("Attachment")
		local a1 = Instance.new("Attachment")
		-- Attachment X runs along the flow so the beam's flat side faces outward.
		a0.CFrame = CFrame.fromMatrix(out * push, out, side:Cross(out).Unit, side)
		a1.CFrame = CFrame.fromMatrix(out * (9 + push) - V(0, drop, 0), -Vector3.yAxis, out, side)
		a0.Parent, a1.Parent = base, base
		local b = Instance.new("Beam")
		b.Attachment0, b.Attachment1 = a0, a1
		b.CurveSize0, b.CurveSize1 = 8, drop * 0.4
		b.Segments = 14
		b.Width0, b.Width1 = w, w * 1.35
		b.Color = color
		b.Transparency = tr
		b.LightInfluence = 0.75
		if tex then
			b.Texture = tex
			b.TextureLength = len
			b.TextureSpeed = speed
			b.TextureMode = Enum.TextureMode.Wrap
		end
		b.Parent = base
	end
	sheet(
		width * 0.5,
		0,
		ColorSequence.new(C(176, 222, 230), C(240, 238, 242)),
		NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(0.6, 0.55),
			NumberSequenceKeypoint.new(1, 1),
		}),
		nil,
		0,
		1
	)
	for i = 1, 3 do
		sheet(
			width * (1.5 - i * 0.25),
			0.4 * i,
			ColorSequence.new(C(255, 255, 255)),
			NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.15), NumberSequenceKeypoint.new(1, 0.6) }),
			"rbxasset://textures/particles/smoke_main.dds",
			1.1 + i * 0.35,
			9 + i * 5
		)
	end
	local spray = anchor(top + out * 9 - V(0, drop - 4, 0))
	local e = Instance.new("ParticleEmitter")
	e.Texture = "rbxasset://textures/particles/smoke_main.dds"
	e.Color = ColorSequence.new(C(255, 246, 236), C(226, 204, 226))
	e.LightInfluence = 0.7
	e.Size =
		NumberSequence.new({ NumberSequenceKeypoint.new(0, width * 0.5), NumberSequenceKeypoint.new(1, width * 1.7) })
	e.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 1) })
	e.Lifetime = NumberRange.new(2, 3.4)
	e.Rate = 6
	e.Speed = NumberRange.new(5, 10)
	e.SpreadAngle = Vector2.new(50, 50)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-20, 20)
	e.Parent = spray
end
Env.waterfall = waterfall

local function flag(pos: Vector3, color: Color3, long: number, phase: number)
	local a = anchor(pos)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Parent, a1.Parent = a, a
	local b = Instance.new("Beam")
	b.Attachment0, b.Attachment1 = a0, a1
	b.Color = ColorSequence.new(color, color:Lerp(C(255, 226, 180), 0.45))
	b.LightInfluence = 1
	b.Transparency = NumberSequence.new(0)
	b.Width0, b.Width1 = long * 0.26, 0.1
	b.Segments = 12
	b.FaceCamera = true
	b.Parent = a
	table.insert(movers, function(t: number, _: number, eye: Vector3)
		if (eye - pos).Magnitude > 900 then
			return
		end
		local s = t * 2.6 + phase
		a1.Position = V(-long * 0.9 + sin(s) * 0.6, sin(s * 1.3) * long * 0.12 - long * 0.06, cos(s * 0.8) * long * 0.2)
		b.CurveSize0 = sin(s * 1.7) * long * 0.3
		b.CurveSize1 = cos(s * 1.4) * long * 0.3
	end)
end

------------------------------------------------------------------ cloud sea

local function clouds()
	local drift = V(5, 0, -3)
	local size = Scenery.SeaTile
	local fine, coarse = Scenery.cloudSea(true), Scenery.cloudSea(false)
	local tiles: { { part: MeshPart, dx: number, dz: number } } = {}
	for dx = -3, 3 do
		for dz = -3, 3 do
			local near = math.max(math.abs(dx), math.abs(dz)) <= 1
			local part = put(if near then fine else coarse, CFrame.new(0, -500, 0))
			if part then
				table.insert(tiles, { part = part, dx = dx, dz = dz })
			end
		end
	end
	local offset = if fine then fine:GetAttribute("Offset") :: Vector3 else Vector3.zero

	-- Cumulus heaped on the sea, wrapped around the traveller. They keep clear of quays.
	local reach = 1500
	local touch = game:GetService("UserInputService").TouchEnabled
	type Puff = {
		wisps: { ParticleEmitter },
		near: boolean,
		part: MeshPart,
		home: Vector3,
		k: number,
		turn: CFrame,
		off: Vector3,
		full: Vector3,
		was: number,
	}
	local puffs: { Puff } = {}
	local rng = Rng.new(77)
	for i = 1, 84 do
		local kind = i % Scenery.PuffKinds + 1
		local t = Scenery.puff(kind)
		if t then
			local k = Rng.range(rng, 0.55, 1.5) * (if i % 9 == 0 then 1.9 else 1)
			local part = put(t, CFrame.new(0, -500, 0), k)
			if part then
				local offAt = ((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * k
				local wisps: { ParticleEmitter } = {}
				for _, crown in Scenery.crowns(kind) do
					local at = Instance.new("Attachment")
					at.Position = crown.at * k - offAt
					at.Parent = part
					local e = Instance.new("ParticleEmitter")
					e.Texture = "rbxasset://textures/particles/smoke_main.dds"
					e.LockedToPart = true
					e.Enabled = false
					e.Rate = if touch then 0.25 else 0.5
					e.Lifetime = NumberRange.new(9, 13)
					e.Speed = NumberRange.new(0.6, 2)
					e.SpreadAngle = Vector2.new(180, 180)
					e.Rotation = NumberRange.new(0, 360)
					e.RotSpeed = NumberRange.new(-4, 4)
					local w = math.min(crown.width * k, 100)
					e.Size = NumberSequence.new({
						NumberSequenceKeypoint.new(0, w * 0.55),
						NumberSequenceKeypoint.new(1, w * 1.05),
					})
					e.Transparency = NumberSequence.new({
						NumberSequenceKeypoint.new(0, 1),
						NumberSequenceKeypoint.new(0.3, 0.62),
						NumberSequenceKeypoint.new(0.7, 0.68),
						NumberSequenceKeypoint.new(1, 1),
					})
					e.Color = ColorSequence.new(C(255, 238, 226))
					e.LightInfluence = 0.6
					e.Parent = at
					table.insert(wisps, e)
				end
				table.insert(puffs, {
					wisps = wisps,
					near = false,
					part = part,
					home = V(Rng.range(rng, -reach, reach), Rng.range(rng, 0, 16) * k, Rng.range(rng, -reach, reach)),
					k = k,
					turn = CFrame.Angles(0, Rng.range(rng, 0, 6.28), 0),
					off = ((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * k,
					full = part.Size,
					was = 1,
				})
			end
		end
	end
	local clear: { { x: number, r: number, z: number, outerSq: number } } = {
		{ x = 30, r = 95, z = 330, outerSq = (95 + 90) ^ 2 },
	}
	for _, dock in Config.World.Docks :: { any } do
		local lay = WorldGen.dockLayout(dock)
		local cr = lay.isleR + 20
		table.insert(clear, { x = lay.isleX, r = cr, z = lay.isleZ + 40 * lay.scale, outerSq = (cr + 90) ^ 2 })
	end
	local frame = 0
	table.insert(movers, function(t: number, _: number, eye: Vector3)
		frame += 1
		local ox, oz = (drift.X * t) % size, (drift.Z * t) % size
		local cx = math.round((eye.X - ox) / size) * size + ox
		local cz = math.round((eye.Z - oz) / size) * size + oz
		local seaY = Env.SeaLevel + sin(t * 0.2) * 2
		for i, tile in tiles do
			local nearTile = math.max(math.abs(tile.dx), math.abs(tile.dz)) <= 1
			if nearTile or t < 1 or (i + frame) % 6 == 0 then
				tile.part.CFrame = CFrame.new(cx + tile.dx * size, seaY, cz + tile.dz * size) * CFrame.new(offset)
			end
		end
		local span = reach * 2
		local oddCycle = (frame // 3) % 2 == 1
		for i = 1 + frame % 3, #puffs, 3 do
			local p = puffs[i]
			local x = (p.home.X + drift.X * 1.6 * t - eye.X + reach) % span - reach
			local z = (p.home.Z + drift.Z * 1.6 * t - eye.Z + reach) % span - reach
			local dNearSq = x * x + z * z
			if oddCycle and t >= 1 and dNearSq > 900 * 900 then
				continue
			end
			local edge = math.clamp((reach - math.max(math.abs(x), math.abs(z))) / 260, 0.02, 1)
			local wx, wz = x + eye.X, z + eye.Z
			local sink = 0
			for _, c in clear do
				local dx, dz = wx - c.x, wz - c.z
				local dSq = dx * dx + dz * dz
				if dSq < c.outerSq then
					local d = math.sqrt(dSq)
					sink = math.max(sink, 1 - math.clamp((d - c.r) / 90, 0, 1))
				end
			end
			-- Bow to the hull that sails through.
			local dNear = math.sqrt(dNearSq)
			local low = math.clamp((Env.SeaLevel + 150 * p.k - eye.Y) / (55 * p.k), 0, 1)
			if low > 0 then
				-- All the way under before the eye could be inside one.
				local by = 1 - math.clamp((dNear - 85 * p.k - 25) / (70 * p.k + 60), 0, 1)
				sink = math.max(sink, low * by * by * (3 - 2 * by))
			end
			local near = dNear < 620 and edge > 0.95
			if near ~= p.near then
				p.near = near
				for _, e in p.wisps do
					e.Enabled = near
				end
			end
			if math.abs(edge - p.was) > 0.02 then
				p.was = edge
				p.part.Size = p.full * edge
			end
			p.part.CFrame = CFrame.new(wx, Env.SeaLevel + 6 + p.home.Y - sink * 110 * p.k + sin(t * 0.25 + i) * 3, wz)
				* p.turn
				* CFrame.new(p.off * edge)
		end
	end)
end

------------------------------------------------------------------ isles and docks

local function isle(x: number, y: number, z: number, r: number, kind: number, turn: number, shadow: boolean)
	local cf = CFrame.new(x, y, z) * CFrame.Angles(0, turn, 0)
	put(Scenery.isleRock(kind), cf, r / 100, shadow)
	put(Scenery.isleTop(kind), cf, r / 100, shadow)
end

local function grove(
	rng: any,
	cx: number,
	y: number,
	cz: number,
	r: number,
	count: number,
	size: number,
	avoid: ((number, number) -> boolean)?
)
	for i = 1, count do
		local a, d = Rng.range(rng, 0, 2 * pi), math.sqrt(Rng.range(rng, 0.03, 0.8)) * r
		local x, z = cx + cos(a) * d, cz + sin(a) * d
		if not avoid or not avoid(x, z) then
			local cf = CFrame.new(x, y, z) * CFrame.Angles(0, a * 3, 0)
			if i % 6 == 0 then
				put(Scenery.rock(), cf, size * Rng.range(rng, 0.6, 1.3), false)
			else
				put(Scenery.tree(Rng.int(rng, 1, 4)), cf, size * Rng.range(rng, 0.7, 1.25), true)
			end
		end
	end
end

local function turningBell(id: string, at: Vector3, scale: number)
	local part = put(Scenery.bell(), CFrame.new(at), scale, true)
	local state = { swing = 0, vel = 0 }
	bells[id] = state
	if part then
		local off = ((Scenery.bell() :: MeshPart):GetAttribute("Offset") :: Vector3) * scale
		table.insert(movers, function(t: number, dt: number, eye: Vector3)
			if (eye - at).Magnitude > 700 and math.abs(state.swing) < 0.001 and math.abs(state.vel) < 0.001 then
				return
			end
			state.vel += (-state.swing * 26 - state.vel * 0.9) * dt
			state.swing += state.vel * dt
			part.CFrame = CFrame.new(at) * CFrame.Angles(state.swing + sin(t * 0.9) * 0.03, 0, 0) * CFrame.new(off)
		end)
	end
end

function Env.ringBell(id: string)
	local b = bells[id]
	if b then
		b.vel += 5.2
	end
end

local function moored(loadout: any, hull: number, sail: number, at: CFrame, phase: number)
	local root = anchor(at.Position)
	root.CFrame = at
	local rig = ShipArt.sculpt(loadout, hull, sail, root, false)
	table.insert(Env.anchored, { rig = rig, ghost = 0 })
	table.insert(movers, function(t: number, dt: number, eye: Vector3)
		if (eye - at.Position).Magnitude > 900 then
			return
		end
		root.CFrame = at
			* CFrame.new(0, sin(t * 0.7 + phase) * 1.1, 0)
			* CFrame.Angles(sin(t * 0.5 + phase) * 0.012, 0, sin(t * 0.62 + phase) * 0.03)
		ShipArt.animate(rig, t + phase, dt, 0.12, sin(t * 0.3 + phase) * 0.2)
	end)
end

local function dock(def: any, index: number)
	local lay = WorldGen.dockLayout(def)
	local s = lay.scale
	local x, y, z = def.pos[1], def.pos[2], def.pos[3]
	local home = CFrame.new(x, y, z)
	local rng = Rng.new(900 + index)
	isle(lay.isleX, y, lay.isleZ, lay.isleR, (index - 1) % 3 + 1, index * 1.7, true)
	put(Scenery.quay(), home * CFrame.new(0, 1.5 - 1.5 * s, 0), s, true)
	turningBell(def.id, V(x, y + 1.5 + 21 * s, z + 31 * s), s * 1.15)

	local base = CFrame.new(lay.isleX, y, lay.isleZ)
	put(Scenery.tower(), base, s, true)
	local mill = Scenery.millSails()
	local sails = put(mill, base, s, true)
	if mill and sails then
		local off = (mill:GetAttribute("Offset") :: Vector3) * s
		local hub = base * CFrame.new(0, 92 * s, 18.5 * s)
		table.insert(movers, function(t: number, _: number, eye: Vector3)
			if (eye - hub.Position).Magnitude > 1400 then
				return
			end
			sails.CFrame = hub * CFrame.Angles(0, 0, t * 0.32 + index) * CFrame.new(off)
		end)
	end
	-- Lamp room: a warm glass heart and one slow sweeping beam.
	local heart = Instance.new("Part")
	heart.Shape = Enum.PartType.Ball
	heart.Material = Enum.Material.Neon
	heart.Color = C(255, 206, 122)
	heart.Size = Vector3.one * 9 * s
	heart.Anchored, heart.CanCollide, heart.CanQuery, heart.CanTouch, heart.CastShadow =
		true, false, false, false, false
	heart.CFrame = base * CFrame.new(0, 119.5 * s, 0)
	heart.Parent = folder
	local glow = Instance.new("PointLight")
	glow.Color = C(255, 190, 104)
	glow.Range = 60
	glow.Brightness = 2
	glow.Parent = heart
	for i = 0, 1 do
		local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
		a0.Parent, a1.Parent = heart, heart
		local ray = Instance.new("Beam")
		ray.Attachment0, ray.Attachment1 = a0, a1
		ray.Width0, ray.Width1 = 5 * s, 54 * s
		ray.FaceCamera = true
		ray.LightEmission = 0.8
		ray.LightInfluence = 0
		ray.Color = ColorSequence.new(C(255, 222, 156))
		ray.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.84),
			NumberSequenceKeypoint.new(0.4, 0.96),
			NumberSequenceKeypoint.new(1, 1),
		})
		ray.Segments = 12
		ray.Parent = heart
		table.insert(movers, function(t: number, _: number, eye: Vector3)
			if (eye - base.Position).Magnitude > 2200 then
				return
			end
			local a = t * 0.35 + i * pi + index
			a1.Position = V(cos(a), -0.05, sin(a)) * 270 * s
		end)
	end
	flag(base.Position + V(0, 151 * s, 0), C(216, 65, 47), 20 * s, index)

	-- Village around the tower.
	local spots = {
		{ -40, -14, 0.5, 1 },
		{ -30, 28, 0.9, 2 },
		{ 38, -18, -0.7, 3 },
		{ 44, 22, -1.1, 1 },
		{ -58, 14, 1.2, 3 },
		{ 6, -46, 3.1, 2 },
	}
	for i, p in spots do
		if s == 1 or i <= 4 then
			put(
				Scenery.cottage(p[4]),
				base * CFrame.new(p[1] * s, 0, p[2] * s) * CFrame.Angles(0, p[3], 0),
				(if s == 1 then 1 else 0.86),
				true
			)
		end
	end
	grove(rng, lay.isleX, y, lay.isleZ, lay.isleR * 0.95, if s == 1 then 30 else 14, 1, function(px, pz)
		local lx, lz = (px - lay.isleX) / s, (pz - lay.isleZ) / s
		if lx * lx + lz * lz < 30 * 30 or (math.abs(lx) < 20 and lz > 0) then
			return true
		end
		for _, p in spots do
			if (lx - p[1]) ^ 2 + (lz - p[2]) ^ 2 < 14 * 14 then
				return true
			end
		end
		return false
	end)
	for _, p in { { -28, 20 }, { 28, -26 }, { -12, 30 }, { 12, 30 } } do
		put(
			Scenery.lantern(),
			home * CFrame.new(p[1] * s, 1.5, p[2] * s) * CFrame.Angles(0, if p[1] < 0 then 0 else pi, 0),
			1,
			true
		)
	end
	lamp(V(x - 9 * s, y + 9, z + 28 * s), 34, 1.1)
	lamp(V(x + 26 * s, y + 9, z - 26 * s), 30, 0.9)
	for i, p in { { -12, 26, -2, 0.1 }, { 12, 26, -2, -0.1 } } do
		put(
			Scenery.bunting(),
			home * CFrame.new((p[1] :: number) * s * 1.6, 22 * s, 4 * s) * CFrame.Angles(0, pi / 2 + (i - 1.5) * 0.2, 0),
			s * 1.3,
			false
		)
	end
	local fall = def.pos[2] - Env.SeaLevel
	waterfall(V(lay.isleX - 66 * s, y - 1, lay.isleZ + 56 * s), V(-0.55, 0, 0.83).Unit, 15 * s, fall)
	waterfall(V(lay.isleX + 64 * s, y - 1, lay.isleZ + 56 * s), V(0.6, 0, 0.8).Unit, 11 * s, fall)
end

local function haven()
	-- The great wheel under the eastern fall, with outriggers of its own.
	local wheel = Scenery.waterWheel()
	local at = CFrame.new(84, 92, -34) * CFrame.Angles(0, -0.65, 0)
	local part = put(wheel, at, 1, true)
	if wheel and part then
		local off = wheel:GetAttribute("Offset") :: Vector3
		table.insert(movers, function(t: number, _: number, eye: Vector3)
			if (eye - at.Position).Magnitude > 900 then
				return
			end
			part.CFrame = at * CFrame.Angles(0, 0, -t * 0.5) * CFrame.new(off)
		end)
	end
	-- Satellite isles on rope bridges, and ships of every size at rest.
	local rng = Rng.new(31)
	isle(-168, 132, -78, 38, 2, 0.4, true)
	grove(rng, -168, 132, -78, 30, 9, 0.9)
	put(Scenery.cottage(2), CFrame.new(-166, 132, -66) * CFrame.Angles(0, 0.5, 0), 0.9, true)
	put(Scenery.bridge(), CFrame.lookAt(V(-76, 121, -100), V(-134, 132, -84)), 1, false)
	isle(172, 146, -150, 34, 3, 2, true)
	grove(rng, 172, 146, -150, 28, 9, 0.9)
	put(Scenery.bridge(), CFrame.lookAt(V(78, 121, -114), V(138, 146, -140)), 1.05, false)
	moored(
		{ Hull = 5, Rig = 5, Engine = 4, Cannons = 4, Winch = 3 },
		1,
		5,
		CFrame.new(-236, 138, -10) * CFrame.Angles(0, 0.8, 0),
		0
	)
	moored(
		{ Hull = 2, Rig = 1, Engine = 1, Cannons = 1, Winch = 1 },
		6,
		6,
		CFrame.new(128, 128, 14) * CFrame.Angles(0, -0.7, 0),
		2
	)
	moored(
		{ Hull = 3, Rig = 3, Engine = 2, Cannons = 2, Winch = 2 },
		2,
		4,
		CFrame.new(-196, 178, 8) * CFrame.Angles(0, 1, 0),
		4
	)
	moored(
		{ Hull = 1, Rig = 1, Engine = 1, Cannons = 1, Winch = 1 },
		3,
		3,
		CFrame.new(214, 184, -60) * CFrame.Angles(0, -1.2, 0),
		1
	)
	-- Kites on long lines over the village.
	for i, p in { V(-74, 214, -60), V(66, 236, -90) } do
		local tpl = Scenery.kite(i)
		local kite = put(tpl, CFrame.new(p), 1.5)
		local ground = anchor(V(p.X * 0.6, 122, -90 + i * 14))
		if tpl and kite then
			local g, k = Instance.new("Attachment"), Instance.new("Attachment")
			g.Parent, k.Parent = ground, kite
			local line = Instance.new("Beam")
			line.Attachment0, line.Attachment1 = g, k
			line.Width0, line.Width1 = 0.18, 0.18
			line.FaceCamera = true
			line.Color = ColorSequence.new(C(236, 216, 186))
			line.CurveSize0 = 10
			line.Parent = kite
			local off = (tpl:GetAttribute("Offset") :: Vector3) * 1.5
			table.insert(movers, function(t: number, _: number, eye: Vector3)
				if (eye - p).Magnitude > 1100 then
					return
				end
				local s = t * 0.6 + i * 2
				local q = p + V(sin(s) * 16, sin(s * 1.7) * 6, cos(s * 0.8) * 8)
				kite.CFrame = CFrame.new(q) * CFrame.Angles(-0.5, cos(s) * 0.4, sin(s) * -0.5) * CFrame.new(off)
			end)
		end
	end
end

local function isles()
	for i, d in WorldGen.islands(Config, Rng, Env.SEED) do
		local rng = Rng.new(i * 71)
		isle(d.x, d.y, d.z, d.r, i % 3 + 1, i * 2.3, false)
		grove(rng, d.x, d.y, d.z, d.r * 0.8, 5 + math.floor(d.r / 8), 1)
		if i % 3 == 1 then
			put(Scenery.cottage(i % 3 + 1), CFrame.new(d.x, d.y, d.z) * CFrame.Angles(0, i, 0), 0.9, false)
		end
		if d.y > 90 and i % 2 == 0 then
			local a = i * 1.3
			waterfall(
				V(d.x + cos(a) * d.r * 0.96, d.y - 1, d.z + sin(a) * d.r * 0.96),
				V(cos(a), 0, sin(a)),
				7,
				d.y - Env.SeaLevel
			)
		end
		task.wait()
	end
end

-- Two or three pale peaks that always stand on the skyline, however far you sail.
local function skyline()
	for i, spot in { { -0.68, 0.5, 1 }, { 0.36, 0.42, 2 }, { 1.7, 0.6, 1 }, { 3.0, 0.5, 2 }, { -2.1, 0.55, 2 } } do
		local dir = V(sin(spot[1]), 0, -cos(spot[1]))
		local part = put(Scenery.farIsle(spot[3]), CFrame.new(dir * 1500), spot[2])
		if part then
			local face = CFrame.lookAt(Vector3.zero, dir)
			table.insert(movers, function(t: number, _: number, eye: Vector3)
				local at = V(eye.X, Env.SeaLevel + 50 + 6 * sin(t * 0.1 + i), eye.Z) + dir * 1500
				part.CFrame = CFrame.new(at) * face
			end)
		end
	end
end

------------------------------------------------------------------ Storm Wall

local function stormWall()
	local radius = Config.World.StormWallRadius
	local count = 22
	local bolts: { { part: MeshPart, light: number } } = {}
	for i = 1, count do
		local a = i / count * 2 * pi + 0.07
		local x, z = sin(a) * (radius + 40), -cos(a) * (radius + 40)
		local k = 0.62 + 0.16 * sin(i * 2.7)
		put(Scenery.anvil(i % 2 + 1), CFrame.lookAt(V(x, Env.SeaLevel - 30, z), V(0, Env.SeaLevel - 30, 0)), k)
		if i % 2 == 0 then
			local bolt = put(
				Scenery.bolt(i % 3 + 1),
				CFrame.lookAt(V(sin(a) * (radius - 150), 40, -cos(a) * (radius - 150)), V(0, 40, 0)),
				1
			)
			if bolt then
				bolt.Transparency = 1
				table.insert(bolts, { part = bolt, light = 0 })
			end
		end
		task.wait()
	end
	local nextAt = 3
	table.insert(movers, function(t: number, dt: number, eye: Vector3)
		for _, b in bolts do
			if b.light > 0 then
				b.light -= dt * 3.4
				b.part.Transparency = if b.light <= 0
					then 1
					else math.clamp(1 - b.light * (0.6 + 0.4 * sin(t * 60)), 0, 1)
			end
		end
		if t > nextAt and #bolts > 0 then
			nextAt = t + 1.6 + math.random() * 5
			local b = bolts[math.random(1, #bolts)]
			b.light = 1
			local d = (b.part.Position - eye).Magnitude
			if d < 900 then
				mood.flash = 1 - d / 900
				weatherDirty = true
			end
			if Env.onThunder then
				Env.onThunder(b.part.Position, d)
			end
		end
	end)
end
Env.onThunder = nil :: ((Vector3, number) -> ())?

------------------------------------------------------------------ birds

local function birds()
	local wing = Scenery.birdWing()
	if not wing then
		return
	end
	local off = wing:GetAttribute("Offset") :: Vector3
	for f = 1, 4 do
		local flock: { { MeshPart } } = {}
		for _ = 1, 7 do
			local r = put(wing, CFrame.new(0, -500, 0), 1)
			local l = put(wing, CFrame.new(0, -500, 0), 1)
			if r and l then
				table.insert(flock, { r, l })
			end
		end
		local centre = ({ V(20, 176, 170), V(-60, 210, -90), V(300, 160, 200), V(-300, 230, -300) })[f]
		local radius = 90 + f * 46
		table.insert(movers, function(t: number, _: number, eye: Vector3)
			if (eye - centre).Magnitude > 1100 then
				return
			end
			for i, pair in flock do
				local row = i // 2
				local lag = row * 0.055
				local a = (t * 14 / radius) * (if f % 2 == 0 then 1 else -1)
					+ f * 2
					- lag * (if f % 2 == 0 then 1 else -1)
				local r = radius + (if i % 2 == 0 then row * 6 else -row * 6)
				local pos = centre + V(cos(a) * r, sin(t * 0.4 + i) * 5 + row * 1.4, sin(a) * r)
				local dir = V(-sin(a), 0, cos(a)) * (if f % 2 == 0 then 1 else -1)
				local cf = CFrame.lookAt(pos, pos + dir) * CFrame.Angles(0, 0, if f % 2 == 0 then -0.25 else 0.25)
				local beat = sin(t * 7 + i * 1.4) * (0.35 + 0.35 * sin(t * 0.7 + i))
				pair[1].CFrame = cf * CFrame.Angles(0, 0, beat) * CFrame.new(off)
				pair[2].CFrame = cf * CFrame.Angles(0, 0, pi - beat) * CFrame.Angles(pi, 0, 0) * CFrame.new(off)
			end
		end)
	end
end

------------------------------------------------------------------ the beast on the horizon

export type Beast = {
	pose: (path: (number) -> Vector3, s: number, scale: number) -> (),
	show: (boolean) -> (),
	destroy: () -> (),
	parts: { BasePart },
}

-- A leviathan strung along a path. `s` is the head's distance in studs; the body follows behind it.
function Env.beast(scale: number, parent: Instance?, segments: number?): Beast?
	local head, fin, body, tail = Scenery.levHead(), Scenery.levBody(true), Scenery.levBody(false), Scenery.levTail()
	if not head or not fin or not body or not tail then
		return nil
	end
	local count = segments or 9
	local parts: { BasePart } = {}
	local offs: { Vector3 } = {}
	local sizes: { number } = {}
	for i = 0, count + 1 do
		local t: MeshPart = if i == 0 then head elseif i == count + 1 then tail elseif i == 2 or i == 6 then fin else body
		local girth = if i == 0
			then 1
			else math.min(1.16, 0.96 + i * 0.09) * (1 - math.max(0, i - 3) / (count + 1) * 0.86)
		local p = Mesh.place(t, CFrame.new(0, -600, 0), parent or folder, scale * girth)
		p.CastShadow = false
		parts[i + 1] = p
		offs[i + 1] = ((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
		sizes[i + 1] = girth
	end
	return {
		parts = parts,
		pose = function(path, s, k)
			local at = s
			for i, p in parts do
				local girth = sizes[i]
				local step = 15.2 * scale * girth
				local q = path(at)
				local ahead = path(at + 6 * scale)
				if (ahead - q).Magnitude > 0.01 then
					p.CFrame = CFrame.lookAt(q, ahead) * CFrame.new(offs[i] * scale * girth * k)
				end
				at -= if i == 1 then 7.4 * scale else step
			end
		end,
		show = function(on)
			for _, p in parts do
				p.Transparency = if on then 0 else 1
			end
		end,
		destroy = function()
			for _, p in parts do
				p:Destroy()
			end
		end,
	}
end

local function wanderer()
	local beast = Env.beast(3.4)
	if not beast then
		return
	end
	table.insert(movers, function(t: number)
		beast.pose(function(s: number)
			local a = s / 1050 - 0.75
			return V(sin(a) * 1050, 108 + sin(s * 0.0065) * 66, -cos(a) * 1050)
		end, t * 16 + 500, 1)
	end)
end

------------------------------------------------------------------ start

local clock = 0
function Env.time(): number
	return clock
end

-- Yields until the opening view exists; everything farther away keeps arriving afterwards.
function Env.build(progress: (number) -> ())
	folder.Parent = workspace
	light()
	local steps: { () -> () } = {
		sky,
		clouds,
		function()
			dock(Config.World.Docks[1], 1)
		end,
		haven,
		birds,
	}
	local done = 0
	for _, step in steps do
		task.spawn(function()
			local ok, err = pcall(step)
			if not ok then
				warn("[Cloudwright] scenery: " .. tostring(err))
			end
			done += 1
			progress(done / #steps)
		end)
	end
	RunService:BindToRenderStep("CloudwrightEnv", Enum.RenderPriority.Camera.Value + 8, function(dt)
		clock += dt
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		for _, move in movers do
			move(clock, dt, eye)
		end
		weather(dt)
	end)
	local deadline = os.clock() + 9
	while done < #steps and os.clock() < deadline do
		task.wait()
	end
	Env.ready = true
	-- Throttle background scenery mesh baking once play is ready to reveal so distant islands never stall a frame.
	Mesh.pace = 0.003
	task.spawn(function()
		for _, step in
			{
				wanderer,
				stormWall,
				skyline,
				isles,
				function()
					for i = 2, #Config.World.Docks do
						dock(Config.World.Docks[i], i)
						task.wait()
					end
				end,
			} :: { any }
		do
			local ok, err = pcall(step)
			if not ok then
				warn("[Cloudwright] scenery: " .. tostring(err))
			end
		end
	end)
end

Env.folder = folder

return Env
