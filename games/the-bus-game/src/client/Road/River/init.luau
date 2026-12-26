--!strict
--!native
--[[ RIVER: the bridge is gone, so the bus swims. The road runs down a hill to a wide grey river with one beam of sun on it,
through a ford, and then there is no road any more. On the left stand the two ends of the old bridge, a lamp still burning on each.
Everything here lies at its true height on the map (Shore.luau). The bus itself goes down and up: River.height says where its
floor is, and Road's `sink` lifts the whole map past it. Road.setSink only tells us when it begins to swim.
Read by client/Water: land.surface(road) -> height of the water seen from the bus, 0 to 1 how much it swims. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Brush = require(script.Parent.Parent.Kit.Brush)
local Homes = require(Kit.Homes)
local Stones = require(Kit.Stones)
local Weave = require(Kit.Weave)
local Types = require(script.Parent.Types)
local Green = require(script.Parent.Hill.Green)
local Far = require(script.Parent.Hill.Far)
local Shore = require(script.Shore)
local Things = require(script.Things)
local Solid = require(script.Parent.Parent.Solid)
local Pictures = require(script.Parent.Parent.Water.Pictures)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, clamp = math.pi, math.sin, math.clamp
local tone = Homes.tone
local GLOW = c(168, 116, 62)
local TILE = 16
local WATER = Shore.WATER
local BRIDGE = -74 -- so far to the left
local SUN = v3(0.34, 0.5, -0.8).Unit

local kit: { [string]: MeshPart } = {}
local giant: Content? = nil
-- what people bump into where the bus stands beside it
local SOLID: { [string]: boolean } =
	{ kerb = true, post = true, lamp = true, tree = true, poplar = true, bush = true, barrier = true, boat = true }
local function finish(name: string, b: Carve.Builder?, o: Mesh.BuildOptions?, behind: number?): MeshPart?
	if not b then
		return nil
	end
	local q: Mesh.BuildOptions = table.clone(o or { smooth = 30 } :: Mesh.BuildOptions)
	q.name = name
	if q.material == nil and q.of ~= "leaf" and not string.find(name, "^cat") then
		Brush.paint(b, { strokes = (behind == nil or behind < 300) and not string.find(name, "^bell") }) -- what is far away only gets its light and shade
	end
	local part = b:build(q)
	if part then
		part.Name = name
		part:SetAttribute("Behind", behind)
		if SOLID[string.match(name, "^%a+") or name] and not string.find(name, "Lit") then
			Solid.mark(part, b)
		end
		kit[name] = part
	end
	return part
end
local NEON: Mesh.BuildOptions = { material = Enum.Material.Neon, color = GLOW }
local LEAF: Mesh.BuildOptions = { smooth = 60, of = "leaf", uv = 8 }
local LEAVES = { c(196, 168, 92), c(150, 156, 92), c(206, 140, 84) }

-- wet stones, dark in the gutters, no kerb: the river takes a little of it every year
local ROAD: { { any } } = {
	{ -15.6, -3.2, c(104, 100, 86) },
	{ -14.2, -1.95, c(142, 134, 108) },
	{ -12.6, -1.86, c(120, 112, 112) },
	{ -10.4, -1.7, c(172, 156, 158) },
	{ -7, -1.6, c(218, 200, 194) },
	{ -3, -1.54, c(186, 168, 164) },
	{ 0, -1.5, c(176, 160, 152) },
	{ 3, -1.54, c(186, 168, 164) },
	{ 7, -1.6, c(218, 200, 194) },
	{ 10.4, -1.7, c(172, 156, 158) },
	{ 12.6, -1.86, c(120, 112, 112) },
	{ 14.2, -1.95, c(142, 134, 108) },
	{ 15.6, -3.2, c(104, 100, 86) },
}

-- how the bus stands on its road, or swims
local ride: any = { swims = 0, from = 0, want = 0, t = 1, long = 6, began = Shore.FORD, height = 0, bob = 0 }
local function reset()
	ride.swims, ride.from, ride.want, ride.t, ride.height, ride.bob = 0, 0, 0, 1, 0, 0
end
local function lengthOf(t: Types.Context): number
	return t.path.pieces[1].length
end
local function onRoad(s: number, L: number): CFrame
	local y0, y1 = Shore.road(s - 6, L), Shore.road(s + 6, L)
	return cf(0, Shore.road(s, L), 0) * ang(math.atan2(y1 - y0, 12), 0, 0)
end

local land: any = nil
land = {
	name = "RIVER",
	sky = {
		zenith = c(74, 92, 136),
		mid = c(150, 160, 182),
		horizon = c(255, 226, 186),
		ground = c(142, 150, 172),
		stars = 0,
		clouds = 0.78,
		cloudLight = c(255, 236, 212),
		cloudDark = c(104, 114, 146),
		glowAt = v3(0.36, 0.1, -1),
		glow = c(255, 238, 196),
		seed = 41,
	},
	light = {
		sun = SUN,
		clock = 15,
		latitude = 24,
		moon = 1.75,
		moonColor = c(255, 226, 184),
		ambient = c(88, 94, 116),
		outdoor = c(150, 153, 168),
		exposure = 0.06,
		density = 0.3,
		haze = 1.1,
		air = c(206, 206, 210),
		decay = c(140, 150, 180),
		mist = c(226, 224, 222),
		contrast = 0.12,
		saturation = 0.1,
		tint = c(252, 250, 246),
		bloom = 0.32,
		shine = 0.7,
		storm = {
			sun = v3(-0.5, 0.8, 0.3).Unit,
			moon = 0.8,
			moonColor = c(160, 190, 170),
			ambient = c(58, 68, 78),
			outdoor = c(88, 106, 110),
			density = 0.36,
			haze = 1.7,
			air = c(76, 94, 96),
			decay = c(54, 72, 80),
			saturation = -0.18,
			tint = c(232, 248, 240),
		},
	},
	style = function()
		return { sharp = 0.0007, steep = 0 }
	end,
	rain = c(190, 208, 214),
	moon = { dir = v3(-1, 0.3, -0.3), size = 0 },
	road = ROAD,
	post = c(120, 88, 74),
	deep = -4,
	load = function()
		local jobs: { () -> () } = {}
		local function job(f: () -> ())
			table.insert(jobs, f)
		end
		local cobbles, field, leaf = Stones.street(), Weave.meadow(), Weave.leaves()
		job(function()
			local b = Mesh.new()
			local poses = {}
			for i = 0, 3 do
				poses[i + 1] = cf(0, 0, (0.5 - i / 3) * (TILE + 1.2))
			end
			Carve.ribbon(b, poses, ROAD, 0.08)
			Carve.dress(finish("street", b, { smooth = 80, uv = TILE, of = "matt", reflectance = 0.05 }), cobbles)
			for i = 1, 2 do
				local k = Mesh.new()
				local rng = Random.new(i * 5)
				for j = 0, 5 do
					for _, s in { -1, 1 } do
						if rng:NextNumber() > 0.22 then
							k:box(
								v3(1.1, 0.95, rng:NextNumber(2, 2.6)),
								0.18,
								cf(s * 13.6, -1.95 + rng:NextNumber(-0.15, 0.1), -7 + j * 2.7)
									* ang(
										rng:NextNumber(-0.05, 0.05),
										rng:NextNumber(-0.1, 0.1),
										rng:NextNumber(-0.1, 0.1)
									),
								tone(c(206, 196, 184), rng:NextNumber(0.76, 1.02))
							)
						end
					end
				end
				finish("kerb" .. i, k)
			end
		end)
		local L = Shore.LEG
		for i = -4, L // Things.LONG + 9 do
			job(function()
				Carve.dress(
					finish(
						"land" .. i,
						Things.ground(i * Things.LONG, L),
						{ smooth = 70, of = "matt", uv = Weave.FIELD },
						300
					),
					field
				)
			end)
		end
		for i = 1, 2 do
			job(function()
				finish("span" .. i, Things.span(i, false), { smooth = 20 }, 300)
				finish("stub" .. i, Things.span(i + 4, true), { smooth = 20 }, 300)
				local b, g = Things.post(i)
				finish("post" .. i, b, { smooth = 50 })
				finish("post" .. i .. "Lit", g, NEON)
				local r, l = Things.roof(i, ({ c(196, 104, 84), c(112, 130, 158) })[i])
				finish("roof" .. i, r, nil, 220)
				finish("roof" .. i .. "Lit", l, NEON, 220)
			end)
		end
		job(function()
			local b, h = Things.heron()
			finish("heron", b, { smooth = 60 })
			finish("heronHead", h, { smooth = 60 })
			local o, l = Things.boat()
			finish("boat", o, { smooth = 50 })
			finish("boatLit", l, NEON)
			local p, g = Homes.lampPost()
			finish("lamp", p)
			finish("lampLit", g, NEON)
		end)
		for i = 1, 3 do
			job(function()
				finish("reeds" .. i, Things.reeds(i), { smooth = 0 })
				Carve.dress(finish("tree" .. i, Green.tree(i + 6, LEAVES[i], false), LEAF, 200), leaf)
				Carve.dress(finish("poplar" .. i, Green.poplar(i + 3, LEAVES[i % 3 + 1]), LEAF, 220), leaf)
				Carve.dress(finish("bush" .. i, Green.bush(i + 4, LEAVES[(i + 1) % 3 + 1]), LEAF), leaf)
			end)
		end
		job(function()
			local b, g = Things.barrier()
			finish("barrier", b)
			finish("barrierLit", g, { material = Enum.Material.Neon, color = c(170, 60, 44) })
			finish("tuft1", Green.tuft(3, { c(250, 244, 226), c(250, 206, 110) }), { smooth = 0 })
			finish("tuft2", Green.tuft(6, { c(172, 144, 204), c(236, 226, 244) }), { smooth = 0 })
			finish("tuft3", Green.tuft(9, { c(226, 116, 90), c(250, 214, 150) }), { smooth = 0 })
		end)
		for i, o in
			{
				{ rx = 92, rz = 88, h = 52, seed = 13, homes = 10, trees = 18 },
				{ rx = 84, rz = 78, h = 38, seed = 25, homes = 8, trees = 20 },
				{ rx = 70, rz = 84, h = 46, seed = 38, homes = 11, trees = 16 },
			} :: { Green.Knoll }
		do
			job(function()
				local b, g, wood = Green.knoll(o)
				Carve.dress(finish("knoll" .. i, b, { smooth = 50, of = "matt", uv = Weave.FIELD / 2 }, 420), field)
				finish("knoll" .. i .. "Wood", wood, LEAF, 420)
				finish("knoll" .. i .. "Lit", g, NEON, 420)
			end)
		end
		job(function()
			local b, g, d, h = Far.bell()
			Carve.dress(finish("bellHill", h, { of = "matt", uv = Weave.FIELD }), field)
			finish("bell", b)
			finish("bellLit", g, NEON)
			finish("bellDusk", d, NEON)
		end)
		giant = Pictures.giant()
		for i = 0, Far.SECTORS - 1 do
			job(function()
				finish(
					"ring" .. i,
					Far.ring(
						i,
						{
							{
								r = 1330,
								base = 118,
								wave = 60,
								top = c(150, 162, 190),
								foot = c(196, 200, 212),
								rough = 0.4,
							},
							{
								r = 1080,
								base = 66,
								wave = 44,
								top = c(122, 138, 164),
								foot = c(182, 190, 206),
								rough = 0.6,
							},
							{
								r = 860,
								base = 30,
								wave = 30,
								top = c(100, 118, 132),
								foot = c(166, 176, 192),
								rough = 0.8,
							},
						} :: { any }
					),
					{ smooth = 60 }
				)
			end)
		end
		Types.all(jobs)
	end,
	layers = {
		{
			every = TILE,
			ahead = 520,
			behind = 170,
			slot = function(t: Types.Context)
				local at = onRoad(t.s, lengthOf(t))
				if at.Y > -12 then
					local o: Types.Options = { ground = true }
					t.put(kit.street, at, nil, nil, o)
					t.put(kit["kerb" .. (t.i % 2 + 1)], at, nil, nil, o)
				end
			end,
		},
		{
			every = Things.LONG,
			ahead = 900,
			behind = 320,
			slot = function(t: Types.Context)
				t.put(kit["land" .. t.i], cf(0, (t.i % 2) * 0.03, 0), nil, nil, { ground = true })
			end,
		},
		{
			-- the old bridge: it stands on both banks, and has no middle
			every = Things.SPAN,
			ahead = 1000,
			behind = 320,
			slot = function(t: Types.Context)
				local L = lengthOf(t)
				local k = t.s / L
				local first, last = 0.41, 0.82
				if k < 0.12 or k > 1.02 or (k > first and k < last) then
					return
				end
				local step = Things.SPAN / L
				local at = cf(BRIDGE, WATER, 0)
				local o: Types.Options = { ground = true, wide = 10 }
				local broken = (k > first - step and k < first) or (k >= last and k < last + step)
				if k > first then
					at *= ang(0, pi, 0)
				end
				t.put(kit[(if broken then "stub" else "span") .. (t.i % 2 + 1)], at, nil, nil, o)
				if broken then
					local lamp = at * cf(-6.5, Things.DECK - 0.2, 1) * ang(0.09, if k > first then 0 else pi, 0)
					t.put(kit.lamp, lamp, 1.15, nil, o)
					t.put(
						kit.lampLit,
						lamp,
						1.15,
						nil,
						{ ground = true, lamp = v3(2.9, 11, 0), lampColor = c(255, 196, 120) }
					)
				end
			end,
		},
		{
			-- the hills of the town are islands now, every window lit
			every = 236,
			far = true,
			ahead = 1300,
			behind = 420,
			slot = function(t: Types.Context)
				local o: Types.Options = { ground = true }
				local rng = t.rng
				for _, s in { -1, 1 } do
					local n = (t.i + (if s > 0 then 1 else 0)) % 3 + 1
					local x = s * (if s > 0 then rng:NextNumber(250, 330) else rng:NextNumber(330, 420))
					local at = cf(x, WATER - 8, rng:NextNumber(-40, 40)) * ang(0, if s > 0 then 0 else pi, 0)
					local size = rng:NextNumber(0.85, 1.25)
					t.put(kit["knoll" .. n], at, size, c(226, 230, 244), o)
					t.put(kit["knoll" .. n .. "Lit"], at, size, nil, o)
					t.put(kit["knoll" .. n .. "Wood"], at, size, c(226, 230, 244), o)
				end
			end,
		},
		{
			-- where the old road went on to the bridge
			every = 300,
			ahead = 500,
			behind = 60,
			slot = function(t: Types.Context)
				if t.i == 1 then
					local L = lengthOf(t)
					local at = cf(-26, Shore.ground(-26, t.s, L), 0) * ang(0, 0.5, 0)
					t.put(kit.barrier, at)
					t.put(kit.barrierLit, at)
				end
			end,
		},
		{
			-- posts with lanterns along the way over the water
			every = 92,
			ahead = 620,
			behind = 120,
			slot = function(t: Types.Context)
				local k = t.s / lengthOf(t)
				if k < 0.29 or k > 0.87 then
					return
				end
				for _, s in { -1, 1 } do
					local n = t.rng:NextInteger(1, 2)
					local at = cf(s * (24 + t.rng:NextNumber(0, 3)), WATER, t.rng:NextNumber(-6, 6) + s * 18)
						* ang(t.rng:NextNumber(-0.06, 0.06), if s > 0 then pi else 0, t.rng:NextNumber(-0.06, 0.06))
					t.put(kit["post" .. n], at)
					t.put(kit["post" .. n .. "Lit"], at, nil, nil, { lamp = v3(2.2, 7 + n, 0) })
				end
			end,
		},
		{
			-- what lives here now
			every = 118,
			ahead = 760,
			behind = 230,
			slot = function(t: Types.Context)
				local k = t.s / lengthOf(t)
				if k < 0.36 or k > 0.84 then
					return
				end
				local rng = t.rng
				local kind = t.i % 4
				if kind == 0 or kind == 2 then
					local n = t.i % 2 + rng:NextInteger(0, 1)
					n = clamp(n, 1, 2)
					local at = cf(
						(if kind == 0 then 1 else -1) * rng:NextNumber(52, 66) - (if kind == 0 then 0 else 60),
						WATER,
						0
					) * ang(0.04, rng:NextNumber(-0.7, 0.7) + pi / 2, 0.05)
					t.put(kit["roof" .. n], at, nil, nil, { wide = 14 })
					t.put(kit["roof" .. n .. "Lit"], at, nil, nil, { wide = 14 })
				elseif kind == 1 then
					local phase = rng:NextNumber(0, 6)
					local function move(_: number, time: number): CFrame
						return cf(0, sin(time * 1.1 + phase) * 0.25, 0)
							* ang(sin(time * 0.9 + phase) * 0.05, time * 0.05 + phase, sin(time * 1.3) * 0.07)
					end
					local at = cf(rng:NextNumber(34, 44), WATER + 0.2, 0)
					t.put(kit.boat, at, 1.2, nil, { move = move })
					t.put(kit.boatLit, at, 1.2, nil, { move = move })
				end
				-- crowns of drowned trees
				for _ = 1, 3 do
					local s = if rng:NextNumber() < 0.6 then 1 else -1
					local x = s * rng:NextNumber(if s > 0 then 80 else 110, 230)
					t.put(
						kit["tree" .. rng:NextInteger(1, 3)],
						cf(x, WATER - rng:NextNumber(7, 10), rng:NextNumber(-50, 50)),
						rng:NextNumber(1.1, 1.6)
					)
				end
				if rng:NextNumber() < 0.7 then
					t.put(kit["poplar" .. rng:NextInteger(1, 3)], cf(rng:NextNumber(70, 150), WATER - 9, 40), 1.3)
				end
			end,
		},
		{
			-- herons on their own posts. When the bus comes near they all turn their heads together
			every = 152,
			ahead = 520,
			behind = 90,
			slot = function(t: Types.Context)
				local k = t.s / lengthOf(t)
				if k < 0.38 or k > 0.84 then
					return
				end
				local s = if t.i % 2 == 0 then 1 else -1
				for j = 0, 1 do
					local at = cf(s * (27 + j * 7), WATER, 62 + j * 7) * ang(0, s * 0.5 + j * 0.4, 0)
					local n = j % 2 + 1
					t.put(kit["post" .. n], at * cf(0, -3.4, 0))
					local stand = at * cf(0.4, 4.4 + n, 0)
					t.put(kit.heron, stand, 1.15)
					t.put(kit.heronHead, stand * cf(0, 6.6, -0.6), 1.15, nil, {
						move = function(ahead: number, time: number): CFrame
							local look = Shore.ease(150, 90, ahead)
							local to = math.atan2(s * 27, clamp(ahead - 62, -60, 300)) * -1
							return ang(
								0,
								look * clamp(-to * 1.15, -1.9, 1.9) + sin(time * 0.6 + j) * 0.12 * (1 - look),
								0
							) * cf(0, look * 0.15, 0)
						end,
					})
				end
			end,
		},
		{
			-- the banks
			every = 26,
			ahead = 620,
			behind = 150,
			slot = function(t: Types.Context)
				local L = lengthOf(t)
				local rng = t.rng
				for _, s in { -1, 1 } do
					for j = 1, 3 do
						local x = s
							* (
								if j == 1
									then rng:NextNumber(18, 26)
									elseif j == 2 then rng:NextNumber(28, 70)
									else rng:NextNumber(70, 190)
							)
						local z = rng:NextNumber(-12, 12)
						local y = Shore.ground(x, t.s - z, L)
						local over = y - WATER
						if over > -4 and over < 0.7 and j < 3 then
							t.put(
								kit["reeds" .. rng:NextInteger(1, 3)],
								cf(x, math.max(y, WATER - 2) + 1.2, z) * ang(0, rng:NextNumber(0, 6), 0),
								rng:NextNumber(0.9, 1.3)
							)
						elseif over >= 1.4 then
							if j == 1 then
								for q = 1, 3 do
									local a, along = s * rng:NextNumber(16.6, 30), rng:NextNumber(-12, 12)
									t.put(
										kit["tuft" .. (t.i // 3 + q // 3) % 3 + 1],
										cf(a, Shore.ground(a, t.s - along, L), along) * ang(0, rng:NextNumber(0, 6), 0),
										rng:NextNumber(0.8, 1.2)
									)
								end
								if rng:NextNumber() < 0.55 then
									t.put(
										kit["bush" .. rng:NextInteger(1, 3)],
										cf(x, y - 0.3, z) * ang(0, rng:NextNumber(0, 6), 0),
										rng:NextNumber(0.6, 1)
									)
								end
							elseif s > 0 or rng:NextNumber() < 0.4 then
								local name = if rng:NextNumber() < 0.7 then "tree" else "poplar"
								t.put(
									kit[name .. rng:NextInteger(1, 3)],
									cf(x + s * 6, y - 0.6, z) * ang(0, rng:NextNumber(0, 6), 0),
									rng:NextNumber(0.9, 1.3),
									nil,
									{ wide = 7 }
								)
							end
						end
					end
				end
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "River"
		local rings: { MeshPart } = {}
		for i = 0, Far.SECTORS - 1 do
			local t = kit["ring" .. i]
			if t then
				local p = t:Clone()
				p.CastShadow = false
				p.Parent = folder
				table.insert(rings, p)
			end
		end
		local tower: { MeshPart } = {}
		for _, name in { "bellHill", "bell", "bellLit", "bellDusk" } do
			local t = kit[name]
			if t then
				local p = t:Clone()
				p.CastShadow = false
				p.Parent = folder
				table.insert(tower, p)
			end
		end
		reset()
		return {
			folder = folder,
			step = function(_: CFrame, _: number, _: number, _: number, axis: CFrame)
				local still = cf(0, axis.Y + WATER - 4, 0) * axis.Rotation
				for _, p in rings do
					p.CFrame = still * cf(p:GetAttribute("Offset") :: Vector3)
				end
				local at = still * cf(-250, -26, -840) * ang(0, 0.28, 0)
				for _, p in tower do
					p.CFrame = at * cf(p:GetAttribute("Offset") :: Vector3)
				end
			end,
		}
	end,
	-- something swims beside the bus for a while, and is longer than the bus. It does nothing. It only wanted to see
	moment = {
		at = 0.68,
		before = 340,
		after = 330,
		build = function()
			local model = Instance.new("Model")
			model.Name = "Giant"
			local p = Carve.part(model, v3(104, 0.05, 52), CFrame.identity, c(16, 34, 52))
			p.Transparency = 1
			p.CastShadow = false
			local d = Carve.decal(p, Enum.NormalId.Top, giant, c(8, 22, 38))
			return { model = model, part = p, decal = d }
		end,
		step = function(big: any, p: number, _: CFrame, time: number)
			local k = Shore.ease(0, 0.16, p) * (1 - Shore.ease(0.84, 1, p)) * ride.swims
			if not big.decal then
				big.decal = Carve.decal(big.part, Enum.NormalId.Top, giant, c(8, 22, 38))
			end
			if big.decal then
				big.decal.Transparency = 1 - k * 0.86
			end
			-- comes up from behind on the right, overtakes us below the windows, and crosses ahead of the driver
			local function at(q: number): Vector3
				return v3(40 - 110 * Shore.ease(0.42, 0.85, q), 0, 110 - 270 * q)
			end
			big.part.CFrame = CFrame.lookAt(at(p), at(p + 0.02))
				* cf(sin(time * 0.7) * 1.5, WATER - ride.height + ride.bob + 0.36, 0)
				* ang(0, pi / 2 + sin(time * 1.5) * 0.05, 0)
		end,
	},
	each = function(road: any, scene: any, d: number, dt: number)
		local L = scene.path.pieces[1].length
		if ride.scene ~= scene then
			reset()
			ride.scene = scene
		end
		if road.sinkTo ~= 0 or road.sinkT < 1 then
			-- the lever has been pulled
			local want = if road.sinkTo < -1 then 1 else 0
			if want ~= ride.want or ride.t >= 1 then
				ride.from, ride.want, ride.t, ride.long = ride.swims, want, 0, math.max(road.sinkFor, 0.01)
				ride.began = ride.height
			end
		end
		if ride.t < 1 then
			ride.t = math.min(1, ride.t + dt / ride.long)
			ride.swims = ride.from + (ride.want - ride.from) * ride.t * ride.t * (3 - 2 * ride.t)
		end
		local k = ride.swims
		local ground = Shore.road(d, L)
		local y = ground
		if k > 0 then
			local from = if ride.want == 1 then math.max(ride.began, Shore.FORD) else ground
			y = from + (Shore.FLOAT - from) * k
			if ride.want == 0 or d > L * 0.8 then
				-- whoever pulls too late slides up the ramp on the floats, and stands on the wheels at the stop
				y = math.max(y, ground + 2.1 * k)
				y = ground + (y - ground) * clamp((L - d) / 70, 0, 1)
			end
		end
		ride.height = y
		ride.bob = (sin(road.time * 1.15) * 0.16 + sin(road.time * 0.71 + 1) * 0.12) * k
		road.sink = -y + ride.bob
		road.sinkTo, road.sinkT = 0, 1
	end,
}
-- for client/Water
function land.surface(road: any): (number, number)
	return road.sink + WATER, ride.swims
end
function land.leave(road: any)
	road.sink, road.sinkTo, road.sinkT = 0, 0, 1
	reset()
end
land.sun = SUN

return land
