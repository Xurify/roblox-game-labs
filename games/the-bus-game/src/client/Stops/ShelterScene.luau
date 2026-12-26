--!strict
--[[ ShelterScene: how the first stop looks. A small crooked shelter with a tin roof and one warm lamp, in the rain, in high
grass, with pools of water that show it a second time. Far behind it something very large goes by.
  Scene.build(place, spots, seed, rain) -> Scene    slowly, while the bus is still driving
  Scene.arrived(scene)                              from now on things move by themselves
  Scene.leaving(scene)                              nothing moves any more; the road rolls it away
  Scene.step(scene, dt) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Rng = require(ReplicatedStorage.Shared.Sim.Rng)
local Road = script.Parent.Parent.Road
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Carve = require(Road.Kit.Carve)
local Drops = require(Road.Drops)
local Pools = require(Road.Pools)
local Green = require(script.Parent.ShelterGreen)
local Make = require(script.Parent.ShelterCarve)
local Snail = require(script.Parent.ShelterSnail)

local Scene = {}
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, noise = math.sin, math.cos, math.noise
local c = Color3.fromRGB
local Surface = require(script.Parent.Parent.Kit.Surface)
local Mat = Enum.Material
local G, HOME = BusPlan.GROUND, Make.HOME
local WARM = c(255, 184, 104)
local CLEAR = Color3.new(1, 1, 1)
local CLOUD = cf(50, 46, -20)

-- ---------------------------------------------------------------- shapes, carved once and kept
local made: { [string]: MeshPart | false } = {}
local water: { MeshPart }? = nil

local function carve()
	local jobs: { { any } } = {}
	local function job(name: string, make: () -> MeshPart?)
		if made[name] == nil then
			table.insert(jobs, { name, make })
		end
	end
	for name, r in Make.RECIPES do
		job(name, function()
			local part = r.make():build(r.o)
			local picture = if r.dress then Make.strokes() elseif r.turf then Green.turf() else nil
			return if picture then Carve.dress(part, picture) else part
		end)
	end
	for _, name in Make.UNDER do
		job(name .. "Under", function()
			local r = Make.RECIPES[name]
			return Pools.flip(r.make(), 0):build({ smooth = r.o.smooth })
		end)
	end
	for _, set in { Snail.big(), Snail.small() } do
		for name, make in set do
			job(name, make)
		end
	end
	if not water then
		table.insert(jobs, {
			"",
			function(): MeshPart?
				local floor, film = Make.ground()
				local a = floor:build({ smooth = 60, uv = 18, name = "Ground" })
				local b = film:build({ smooth = 60, name = "Film" })
				if a and b then
					Carve.dress(a, Green.turf())
					Pools.wet(b, 0.42)
					water = { a, b }
				end
				return nil
			end,
		})
	end
	-- three at a time, one shape in a frame: the bus is still driving
	local next_, busy = 1, 0
	for _ = 1, 3 do
		busy += 1
		task.spawn(function()
			while jobs[next_] do
				local j = jobs[next_]
				next_ += 1
				local ok, part = pcall(j[2])
				if not ok then
					warn("[Shelter] " .. j[1] .. ": " .. tostring(part))
				elseif j[1] ~= "" then
					made[j[1]] = part or false
				end
				task.wait()
			end
			busy -= 1
		end)
	end
	while busy > 0 do
		task.wait()
	end
end

-- ---------------------------------------------------------------- the scene
type Blade = { part: BasePart, at: CFrame, off: CFrame, x: number, z: number, near: boolean }
type Small = { parts: { BasePart }, offs: { CFrame }, at: CFrame, run: number, shy: number, pace: number }
export type Scene = {
	place: Model,
	t: number,
	moves: boolean,
	grass: { Blade },
	turn: number,
	hang: { { any } }, -- part, offset from the hook, mirrored?
	hook: CFrame,
	lights: { { any } }, -- light, power, seed
	swing: { { any } }, -- part, offset, hook
	big: { parts: { BasePart }, offs: { CFrame }, at: CFrame, eyes: { { any } } }?,
	small: { Small },
	flies: { { any } },
	under: Model?,
	sheets: { { any } },
	wind: number,
}

local function light(p: BasePart, class: string, range: number, power: number, color: Color3?): any
	local l = Instance.new(class :: any) :: any
	power, l.Color = Surface.lamp(power, color or WARM)
	l.Range = range
	l.Brightness = power
	l.Shadows = false
	l.Parent = p
	return l
end
local function neon(parent: Instance, size: Vector3, at: CFrame, color: Color3, shape: Enum.PartType?): Part
	local p = Carve.part(parent, size, at, color, Mat.Neon)
	p.CastShadow = false
	if shape then
		p.Shape = shape
	end
	return p
end

function Scene.build(place: Model, spots: { any }, seed: number, rain: number): Scene
	carve()
	local rng = Rng.new(seed + 3)
	local s: Scene = {
		place = place,
		t = rng:next() * 40,
		moves = false,
		grass = {},
		turn = 0,
		hang = {},
		hook = HOME * cf(-3.9, 10, 0),
		lights = {},
		swing = {},
		big = nil,
		small = {},
		flies = {},
		under = nil,
		sheets = {},
		wind = 0,
	}
	local function put(name: string, at: CFrame, scale: number?): MeshPart?
		local t = made[name]
		return if t then Mesh.place(t :: MeshPart, at, place, scale) else nil
	end
	local function lamp(l: any, wild: number?)
		table.insert(s.lights, { l, l.Brightness, #s.lights * 5.1, wild or 0.06 })
	end

	-- the land and the water in it
	if water then
		for _, t in water do
			Mesh.place(t, CFrame.identity, place)
		end
	end
	local wide = put("wide", CFrame.identity)
	if wide then
		wide.CastShadow = false
	end

	-- the shelter, and the same one upside down in the water
	for _, name in { "walls", "bench", "roof" } do
		put(name, HOME)
		local u = put(name .. "Under", HOME)
		if u then
			u.CastShadow = false
		end
	end
	put("barrel", HOME * cf(-7.6, 0, 11.3))
	Carve.solid(place, v3(1, 10, 18), HOME * cf(0, 5, 0))
	Carve.solid(place, v3(3.4, 2.2, 17), HOME * cf(-1.8, 1, 0))
	Carve.solid(place, v3(6.4, 5, 1), HOME * cf(-3.2, 2.5, -9))
	Carve.solid(place, v3(6.4, 5, 1), HOME * cf(-3.2, 2.5, 9))
	Carve.solid(place, v3(2.4, 4, 2.4), HOME * cf(-7.6, 2, 11.3))
	local poster = Carve.part(place, v3(0.05, 3.1, 2.4), HOME * cf(-0.5, 5.9, -2.6) * ang(0.05, 0, 0.06), CLEAR)
	Carve.decal(poster, Enum.NormalId.Left, Make.poster())

	-- the lamp hangs from a hook and swings: everything that belongs to it goes along
	local function hang(p: BasePart?, off: CFrame)
		if p then
			table.insert(s.hang, { p, off })
		end
	end
	local shade = put("lamp", s.hook)
	hang(shade, if shade then s.hook:ToObjectSpace(shade.CFrame) else CFrame.identity)
	local bulb = neon(place, Vector3.one * 1.05, s.hook * cf(0, -2.35, 0), c(255, 206, 134), Enum.PartType.Ball)
	hang(bulb, cf(0, -2.35, 0))
	local down = light(bulb, "SpotLight", 30, 3.4)
	down.Face, down.Angle, down.Shadows = Enum.NormalId.Bottom, 140, true
	lamp(down)
	lamp(light(bulb, "PointLight", 34, 1.5))
	Drops.halo(bulb, 11, c(255, 176, 92), 0.62)
	local low = Pools.under(bulb, G)
	low.Name = "LampUnder"
	low.Parent = place

	-- the sign on its bent pole
	local pole = cf(23.4, G, -4.6) * ang(0, 0.25, 0)
	put("pole", pole)
	Carve.solid(place, v3(0.7, 10, 0.7), pole * cf(0, 5, 0))
	local arm = pole * cf(-0.1, 11.8, -2.4)
	local plate = put("plate", arm)
	if plate then
		table.insert(s.swing, { plate, arm:ToObjectSpace(plate.CFrame), arm })
	end
	local face = Carve.part(place, v3(0.32, 2.7, 2.7), arm * cf(0, -2.1, 0), CLEAR)
	face.Transparency = 1
	for _, side in { Enum.NormalId.Left, Enum.NormalId.Right } do
		Carve.decal(face, side, Make.sign())
	end
	table.insert(s.swing, { face, cf(0, -2.1, 0), arm })

	-- a path of stones, one of them in the water
	for i, q in
		{
			{ 18.6, -17.4, 1 },
			{ 21.4, -15.6, 2 },
			{ 24.4, -17.2, 3 },
			{ 27, -15.4, 1 },
			{ 26.4, -27.6, 2 },
			{ 30.6, -33.4, 1 },
			{ 35, -39, 3 },
			{ 39.4, -45, 2 },
			{ 26.4, -3.4, 1 },
			{ 30, 4.2, 3 },
			{ 35, 11, 2 },
			{ 38.4, 17.8, 1 },
			{ 41, 1.4, 2 },
			{ 48.4, 3.6, 3 },
		}
	do
		put("stone" .. q[3], cf(q[1], G + 0.1, q[2]) * ang(0, i * 1.3, 0), 0.92 + rng:next() * 0.16)
	end

	-- trees lean away from the sea; the left stays open
	for _, t in
		{
			{ 52, 9, 1.1 },
			{ 60, -3, 0.8 },
			{ 66, 24, 1.35 },
			{ 47, -41, 0.62 },
			{ 24, 24, 0.95 },
			{ 40, 38, 1.2 },
			{ 84, 6, 1.45 },
			{ 96, 34, 1.7 },
			{ 58, 60, 1.5 },
			{ 104, -14, 1.2 },
			{ 30, 66, 1.2 },
			{ 27, -78, 0.9 },
			{ 80, -96, 1 },
		}
	do
		local y = G + Make.land(t[1], t[2])
		put("tree", cf(t[1], y, t[2]) * ang(0, 0.5 + rng:next() * 0.7, 0), t[3])
		Carve.solid(place, v3(2.4 * t[3], 10, 2.4 * t[3]), cf(t[1], G + 5, t[2]))
	end
	for _, r in { { 50, -30, 0.5 }, { 18, 12, 0.42 }, { 72, 12, 0.8 }, { 60, -46, 0.6 } } do
		put("rock", cf(r[1], G, r[2]) * ang(0, rng:next() * 6, 0), r[3])
		Carve.solid(place, v3(7, 6, 6) * r[3], cf(r[1], G + 2.6 * r[3], r[2]))
	end

	-- high grass, in drifts. Not on the way, not in the water, not on the feet of somebody who waits
	local wet = Make.wet
	local tried, set = 0, 0
	while set < 175 and tried < 900 do
		tried += 1
		local x = 16 + rng:next() ^ 1.5 * 92
		local z = -84 + rng:next() * 132
		local ok = noise(x * 0.06, z * 0.06, 5.5) + rng:next() * 0.5 > 0.12 and wet(x, z) < -0.12
		if (x > 24.4 and x < 36.4 and math.abs(z + 17) < 11.4) or (x < 30 and math.abs(z + 16.4) < 5.2) then
			ok = false
		end
		if math.abs(z + 16) < 14 and x < 21 then
			ok = false
		end
		for _, q in spots do
			if q.what ~= "bench" and (x - q.x) ^ 2 + (z - q.z) ^ 2 < 26 then
				ok = false
			end
		end
		if ok then
			set += 1
			local kind = if rng:next() < 0.46 then 1 elseif rng:next() < 0.6 then 2 else 3
			local at = cf(x, G + Make.land(x, z), z) * ang(0, rng:next() * 6.28, 0)
			local p = put("grass" .. kind, at, 0.85 + rng:next() * 0.55)
			if p then
				p.CastShadow = false
				table.insert(
					s.grass,
					{ part = p, at = at, off = at:ToObjectSpace(p.CFrame), x = x, z = z, near = x < 62 }
				)
			end
		end
	end

	-- short grass where you walk, pebbles where the water begins
	local a = Make.NEAR
	for x = a.x0 + 4.5, a.x1 - 1, 3.3 do
		for z = a.z0 + 2, a.z1 - 1, 3.3 do
			local px, pz = x + (rng:next() - 0.5) * 2.4, z + (rng:next() - 0.5) * 2.4
			local w = wet(px, pz)
			if w < -0.42 and Make.bare(px, pz) < 0.5 and noise(px * 0.12, pz * 0.12, 9) > -0.34 then
				local p =
					put("mat" .. rng:int(1, 3), cf(px, G, pz) * ang(0, rng:next() * 6.28, 0), 0.85 + rng:next() * 0.4)
				if p then
					p.CastShadow = false
				end
			end
		end
	end
	for _ = 1, 700 do
		local x, z = a.x0 + 4 + rng:next() * 46, a.z0 + 4 + rng:next() * 70
		local w = wet(x, z)
		if w > -0.12 and w < 0.02 and noise(x * 0.4, z * 0.4, 2) > 0.16 then
			local p = put(
				"pebbles" .. rng:int(1, 3),
				cf(x, G - 0.02, z) * ang(0, rng:next() * 6.28, 0),
				0.7 + rng:next() * 0.5
			)
			if p then
				p.CastShadow = false
			end
		end
	end

	-- whoever waits farther away has a small light
	for _, q in spots do
		if q.what ~= "bench" then
			local at = cf(q.x, G, q.z) * ang(0, math.pi / 2 + q.face, 0)
			if q.what == "box" then
				put("box", at * cf(0, 0, 3.6))
				Carve.solid(place, v3(5, 10, 5), at * cf(0, 5, 3.6))
				local tube = neon(place, v3(2.6, 0.3, 2.6), at * cf(0, 8.4, 3.6), c(255, 226, 170))
				lamp(light(tube, "PointLight", 22, 2), 0.3)
			elseif q.what == "rock" then
				put("rock", at * cf(0, 0, 4.4))
				Carve.solid(place, v3(8, 6, 5), at * cf(0, 3, 4.6))
			else
				put("tree", at * cf(0, 0, 3), 1.05)
				Carve.solid(place, v3(2.4, 10, 2.4), at * cf(0, 5, 3))
			end
			put("stone1", at * cf(0, 1.2, 0.2), 1)
			put("stone2", at * cf(0, 0.5, 0.2), 1.1)
			put("lantern", at * cf(3, 0, -1))
			local glow = neon(place, v3(0.62, 0.72, 0.62), at * cf(2.1, 2.5, -1), c(255, 206, 134), Enum.PartType.Ball)
			lamp(light(glow, "PointLight", 26, 2.4))
			Drops.halo(glow, 6, c(255, 176, 92), 0.55)
		end
	end

	-- one cloud, and it rains only under it. The wind pushes the rain away from the sea
	put("cloud", CLOUD)
	local k = 0.6 + rain * 0.6
	local lean = v3(0.05, 0, 0.13)
	for _, r in
		{
			-- between the bus and the roof. Not right on the path: a drop before the eye is as wide as a door
			{ 15.4, -30.5, 9.4, 15, 300 },
			{ 15.4, -11.5, 9.4, 11, 230 },
			{ 28.6, 0, 15, 17, 240 },
			{ 28.6, -43, 15, 20, 240 },
			{ 48, -21, 24, 70, 420 },
			{ 18, 26, 14, 36, 160 },
		}
	do
		Drops.fall(place, cf(r[1], 34, r[2]), v3(r[3], 1, r[4]), r[5] * k, lean)
	end
	-- before the bus, in the headlamps
	Drops.fall(place, cf(-1, 34, -50), v3(24, 1, 44), 420 * k, lean)
	-- mist over the wet land, so that the far things stand behind it
	Drops.mist(place, cf(96, G + 5, -30), v3(40, 3, 130), 1.3, 44, c(92, 116, 206))
	Drops.mist(place, cf(168, G + 9, -70), v3(40, 6, 160), 1, 66, c(100, 122, 214))
	-- off the edge of the roof, on the roof, in the water
	Drops.fall(place, HOME * cf(-10.7, 8.8, 0), v3(0.3, 0.4, 21), 46 * k)
	Drops.fall(place, HOME * cf(-3.7, 9.4, 11.2), v3(9, 0.4, 0.3), 12 * k)
	Drops.fall(place, HOME * cf(-3.7, 9.4, -11.2), v3(9, 0.4, 0.3), 12 * k)
	Drops.splash(place, HOME * cf(-4.6, 10.7, 0) * ang(0, 0, 0.16), v3(11, 0.1, 21), 90 * k)
	Drops.splash(place, cf(22, G + 0.2, 2), v3(16, 0.1, 22), 40 * k)
	Drops.splash(place, cf(20, G + 0.2, -29), v3(14, 0.1, 14), 40 * k)
	Drops.rings(place, cf(22.4, G + 0.03, -16), v3(9, 0.05, 6), 20 * k, 1.3)
	Drops.rings(place, HOME * cf(-10.7, 0.03, 1), v3(0.4, 0.05, 9), 16 * k, 1)
	for _, q in { { 17, -29, 6, 3 }, { 20, -2.5, 6, 2.6 }, { 33, 3, 6, 3 }, { 41, -36, 6, 3 } } do
		Drops.rings(place, cf(q[1], G + 0.03, q[2]), v3(q[3], 0.05, q[4]), 7 * k, 1.1)
	end
	Drops.rings(place, HOME * cf(-7.6, 2.36, 11.3), v3(0.8, 0.05, 0.8), 3, 0.6)

	-- two moths at the lamp
	for i = 1, 3 do
		local wings = {}
		for w = 1, 2 do
			wings[w] = Carve.part(place, v3(0.2, 0.02, 0.26), cf(0, -80, 0), c(126, 92, 82))
			wings[w].CastShadow = false
		end
		table.insert(s.flies, { wings[1], wings[2], i * 2.1 })
	end

	-- small snails on the stones, all on their way to the light
	for i, q in
		{
			{ 18.4, -13.2, -1.9 },
			{ 21.6, -15.4, -1.2 },
			{ 24.2, -17.4, -1.8 },
			{ 26, -6.6, -2.4 },
			{ 25.6, -26.6, -1.1 },
		}
	do
		local size = 0.9 + (i % 3) * 0.35
		local at = cf(q[1], G + (if i == 2 or i == 3 then 0.32 else 0.02), q[2]) * ang(0, q[3], 0)
		local one: Small = { parts = {}, offs = {}, at = at, run = 0, shy = 0, pace = 0.1 + rng:next() * 0.08 }
		for _, e in
			{
				{ "smallBody", CFrame.identity },
				{ "smallShell", CFrame.identity },
				{ "smallEye", cf(-0.09, 0.34, -0.6) * ang(-0.2, 0, 0.3) },
				{ "smallEye", cf(0.09, 0.34, -0.6) * ang(-0.2, 0, -0.3) },
			} :: { { any } }
		do
			local pose = at * cf((e[2] :: CFrame).Position * size) * (e[2] :: CFrame).Rotation
			local p = put(e[1], pose, size)
			if p then
				table.insert(one.parts, p)
				table.insert(one.offs, (at:ToObjectSpace(p.CFrame)))
			end
		end
		table.insert(s.small, one)
	end

	-- and the big one
	local at = cf(236, G + 1.4, -70)
	local big: any = { parts = {}, offs = {}, at = at, eyes = {} }
	for _, name in { "bigFoot", "bigShell", "bigHouse", "bigLit" } do
		local p = put(name, at)
		if p then
			p.CastShadow = false
			table.insert(big.parts, p)
			table.insert(big.offs, (at:ToObjectSpace(p.CFrame)))
		end
	end
	for i, e in Snail.EYES do
		local p = put("bigEye", at * e)
		if p then
			p.CastShadow = false
			table.insert(big.eyes, { p, e, (at * e):ToObjectSpace(p.CFrame), i })
		end
	end
	s.big = big
	return s
end

function Scene.arrived(s: Scene)
	s.moves = true
	local under = Pools.bus(G)
	under.Parent = s.place
	s.under = under
	-- the wide water of the landscape would lie between our pools and what they show: cut a hole into it
	for _, d in workspace:GetDescendants() do
		if d:IsA("Part") and d.Size.X > 2000 and d.Size.Z > 2000 and not d:IsDescendantOf(s.place) then
			local at, size = d.CFrame, d.Size
			local X0, X1, Z0, Z1 = 14.6, 190, -100, 70
			local copies: { BasePart } = {}
			local function piece(x0: number, x1: number, z0: number, z1: number)
				local p = d:Clone()
				p.Size = v3(x1 - x0, size.Y, z1 - z0)
				p.CFrame = cf((x0 + x1) / 2, at.Y, (z0 + z1) / 2)
				p.Parent = d.Parent
				table.insert(copies, p)
			end
			piece(X1, 1024, -1024, 1024)
			piece(X0, X1, -1024, Z0)
			piece(X0, X1, Z1, 1024)
			d.Size = v3(X0 + 1024, size.Y, 2048)
			d.CFrame = cf((X0 - 1024) / 2, at.Y, 0)
			table.insert(s.sheets, { d, at, size, copies } :: { any })
		end
	end
end

local function mend(s: Scene)
	for _, q in s.sheets do
		q[1].Size, q[1].CFrame = q[3], q[2]
		for _, p in q[4] do
			p:Destroy()
		end
	end
	s.sheets = {}
	if s.under then
		s.under:Destroy()
		s.under = nil
	end
end

function Scene.leaving(s: Scene)
	s.moves = false
	mend(s)
end
Scene.destroy = mend

-- a gust runs over the grass, away from the sea
local function gust(x: number, z: number, t: number): number
	local wave = sin(x * 0.11 + z * 0.17 - t * 2.1)
	return wave * 0.5 + 0.5 + noise(x * 0.3, z * 0.3, t * 0.9) * 0.35
end

function Scene.step(s: Scene, dt: number)
	dt = math.min(dt, 0.1)
	s.t += dt
	local t = s.t
	for _, l in s.lights do
		l[1].Brightness = l[2] * (1 + noise(t * 2.3, l[3]) * l[4] * 2)
	end
	if not s.moves then
		return
	end
	local parts: { BasePart }, goals: { CFrame } = {}, {}
	local function move(p: BasePart, at: CFrame)
		table.insert(parts, p)
		table.insert(goals, at)
	end
	local blow = 0.5 + 0.5 * noise(t * 0.16, 3.3) + math.max(0, sin(t * 0.37)) * 0.5

	-- grass: the near half moves in every frame that counts, the far half takes turns
	s.turn = (s.turn + 1) % 4
	for i, b in s.grass do
		if i % 4 == s.turn or (b.near and i % 2 == s.turn % 2) then
			local lean = gust(b.x, b.z, t) * (0.1 + blow * 0.2)
			move(b.part, cf(b.at.Position) * ang(lean * 0.5, 0, -lean) * b.at.Rotation * b.off)
		end
	end
	-- the lamp and what hangs on it
	local a, d = sin(t * 1.7) * (0.05 + blow * 0.07), sin(t * 1.27 + 1) * (0.04 + blow * 0.04)
	local pose = s.hook * ang(a, 0, d)
	for _, h in s.hang do
		move(h[1], pose * h[2])
	end
	for _, w in s.swing do
		move(w[1], w[3] * ang(0, 0, sin(t * 1.9 + 2) * (0.06 + blow * 0.16)) * w[2])
	end
	-- moths
	for _, f in s.flies do
		local q = t * 1.9 + f[3]
		local mid = pose
			* v3(
				cos(q) * (1.5 + noise(q, 1) * 1.2),
				-2.6 + noise(q * 0.9, 4) * 1.8,
				sin(q * 1.13) * (1.5 + noise(q, 7) * 1.2)
			)
		local body = cf(mid) * ang(0, -q, 0)
		local flap = sin(t * 46 + f[3]) * 0.9
		move(f[1], body * ang(0, 0, flap) * cf(-0.1, 0, 0))
		move(f[2], body * ang(0, 0, -flap) * cf(0.1, 0, 0))
	end
	-- snails: they stop and pull in their eyes when somebody comes near
	local cam = workspace.CurrentCamera.CFrame.Position
	for _, one in s.small do
		local here = one.at.Position
		local near = (v3(cam.X, 0, cam.Z) - v3(here.X, 0, here.Z)).Magnitude < 5.4
		one.shy += math.clamp((if near then 1 else 0) - one.shy, -dt * 0.7, dt * 5)
		if not near then
			one.run += dt * one.pace
		end
		local base = one.at * cf(0, 0, -math.min(one.run, 4))
		for i, p in one.parts do
			local off = one.offs[i]
			if i > 2 then
				off = off
					* cf(0, -0.36 * one.shy, 0.12 * one.shy)
					* ang(sin(t * 1.3 + i * 2) * 0.12, 0, sin(t + i) * 0.1)
			elseif i == 2 then
				off = cf(0, -0.08 * one.shy, -0.1 * one.shy) * off
			end
			move(p, base * off)
		end
	end
	local big = s.big
	if big then
		big.at *= cf(0, 0, -dt * 1.5)
		local rock_ = big.at * ang(sin(t * 0.5) * 0.008, 0, sin(t * 0.36) * 0.012)
		for i, p in big.parts do
			move(p, (if i == 1 then big.at else rock_) * big.offs[i])
		end
		for _, e in big.eyes do
			local q = t * 0.42 + e[4] * 1.7
			move(e[1], big.at * e[2] * ang(sin(q) * 0.12, 0, cos(q * 0.8) * 0.13) * e[3])
		end
	end
	workspace:BulkMoveTo(parts, goals, Enum.BulkMoveMode.FireCFrameChanged)
end

return Scene
