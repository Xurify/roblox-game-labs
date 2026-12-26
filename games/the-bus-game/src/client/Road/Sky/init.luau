--!strict
--!native
--[[ SKY: the storm has carried the town up (trips 16 to 20). A sea of clouds in the last sun, and pieces of the same town on it: a
corner with three houses, one house of the high street alone with the ground it stood on, washing between neighbours. The street
is only there where the bus stands; SkyWay (shared rules) says where. Between two streets it flies.
Like RIVER the bus itself does not move: `road.sink` lowers the map. road.lift = studs above the street, road.room = room for
the balloon, 0 to 1. Client/Flight gives both to the bus, and road.fire (0 to 1) says how high it can fly. ]]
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
local Things = require(script.Things)
local Solid = require(script.Parent.Parent.Solid)
local SkyWay = require(game:GetService("ReplicatedStorage").Shared.Sim.SkyWay)
local Surface = require(script.Parent.Parent.Kit.Surface)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, cos, clamp = math.pi, math.sin, math.cos, math.clamp
local ease, TILE = Things.ease, Things.TILE
local GLOW = c(168, 116, 62)
local SEA = -128 -- the clouds below the streets
local SIDE = 11 -- tiles of clouds along each side of the sea
local LAWN = -2.02 -- meadow beside the street

local kit: { [string]: MeshPart } = {}
local SOLID: { [string]: boolean } = { kerb = true, lamp = true, tree = true, bush = true, fence = true }
local function finish(name: string, b: Carve.Builder?, o: Mesh.BuildOptions?, behind: number?): MeshPart?
	if not b then
		return nil
	end
	local q: Mesh.BuildOptions = table.clone(o or { smooth = 30 } :: Mesh.BuildOptions)
	q.name = name
	q.priority = 1 -- it is only carved when the next road goes there. Behind all the rest of the start it came too late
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
local SOFT: Mesh.BuildOptions = { smooth = 180, of = "paint" }

-- the same cobbles as in the town. Closed at the sides: one sees them from beside and below
local ROAD: { { any } } = {
	{ -15.7, -2.9, c(140, 112, 104) },
	{ -14.6, -1.95, c(166, 146, 124) },
	{ -12.6, -1.86, c(150, 130, 132) },
	{ -10.4, -1.7, c(202, 176, 176) },
	{ -7, -1.6, c(236, 210, 202) },
	{ -3, -1.54, c(212, 186, 180) },
	{ 0, -1.5, c(202, 176, 170) },
	{ 3, -1.54, c(212, 186, 180) },
	{ 7, -1.6, c(236, 210, 202) },
	{ 10.4, -1.7, c(202, 176, 176) },
	{ 12.6, -1.86, c(150, 130, 132) },
	{ 14.6, -1.95, c(166, 146, 124) },
	{ 15.7, -2.9, c(140, 112, 104) },
}

-- ---------------------------------------------------------------- where the streets are
type Way = { streets: { SkyWay.Street }, from: number, length: number }
local function wayOf(piece: any): { SkyWay.Street }
	return Types.streets[piece.seed] or SkyWay.streets({ seconds = piece.length / SkyWay.SPEED })
end
-- what hangs at s of the whole path: "solid", "loose" or nothing, and how far it is to the nearest end of that street
local function at(path: any, s: number): (string?, number)
	for i, p in path.pieces do
		local on = s - p.from
		if (on >= 0 or i == 1) and (on < p.length or i == #path.pieces) then
			for _, q in wayOf(p) do
				if on >= q.from and on <= q.to then
					return if q.solid then "solid" else "loose", math.min(on - q.from, q.to - on)
				end
			end
			return nil, SkyWay.gap(wayOf(p), on)
		end
	end
	return nil, 0
end

-- the part of the street at Lou's where the balloon is up: no lamps and trees that it would hit
local function upright(path: any, s: number): boolean
	for _, p in path.pieces do
		local on = s - p.from
		for _, q in wayOf(p) do
			if q.shut and on >= q.from and on <= q.to and (on < q.shut[1] - 20 or on > q.shut[2] + 20) then
				return on > -300 and on < p.length + 60
			end
		end
	end
	return false
end

local function bobbing(rng: Random, high: number, slow: number): (number, number) -> CFrame
	local phase = rng:NextNumber(0, 6)
	return function(_: number, time: number): CFrame
		return cf(0, sin(time * slow + phase) * high, 0)
			* ang(sin(time * slow * 0.7 + phase) * 0.012, 0, cos(time * slow * 0.8 + phase) * 0.012)
	end
end

local land: any = nil
land = {
	name = "SKY",
	sky = {
		zenith = c(50, 70, 142),
		mid = c(150, 134, 192),
		horizon = c(255, 206, 160),
		ground = c(240, 196, 184),
		stars = 0.55,
		clouds = 0.22,
		cloudLight = c(255, 226, 204),
		cloudDark = c(150, 126, 182),
		glowAt = v3(0.42, 0.05, -1),
		glow = c(255, 232, 180),
		seed = 77,
	},
	light = {
		sun = v3(0.52, 0.42, -0.62).Unit,
		clock = 18,
		latitude = 24,
		moon = 2,
		moonColor = c(255, 214, 160),
		ambient = c(112, 96, 122),
		outdoor = c(176, 154, 174),
		exposure = 0.04,
		density = 0.19,
		haze = 0.75,
		air = c(232, 200, 204),
		decay = c(222, 180, 184),
		mist = c(244, 220, 216),
		contrast = 0.1,
		saturation = 0.14,
		tint = c(255, 250, 246),
		bloom = 0.34,
		shine = 0.7,
		storm = {
			sun = v3(-0.5, 0.8, 0.3).Unit,
			moon = 0.9,
			moonColor = c(160, 184, 190),
			ambient = c(62, 66, 88),
			outdoor = c(92, 100, 122),
			density = 0.36,
			haze = 1.7,
			air = c(86, 94, 112),
			decay = c(58, 66, 90),
			saturation = -0.14,
			tint = c(232, 244, 248),
		},
	},
	style = function()
		return { sharp = 0.0008, steep = 0 }
	end,
	rain = c(190, 200, 224),
	moon = { dir = v3(-1, 0.42, -0.5), size = 90 },
	road = ROAD,
	post = c(132, 92, 78),
	deep = -9,
	load = function()
		local jobs: { () -> () } = {}
		local function job(f: () -> ())
			table.insert(jobs, f)
		end
		local cobbles, felt, leaf = Stones.street(), Weave.felt(), Weave.leaves()
		job(function()
			local b = Mesh.new()
			local poses = {}
			for i = 0, 3 do
				poses[i + 1] = cf(0, 0, (0.5 - i / 3) * (TILE + 0.4))
			end
			Carve.ribbon(b, poses, ROAD, 0.08)
			Carve.dress(finish("street", b, { smooth = 80, uv = TILE, of = "matt", reflectance = 0.03 }), cobbles)
		end)
		for i = 1, 3 do
			job(function()
				Carve.dress(finish("under" .. i, Things.under(i), { smooth = 50, of = "matt", uv = 10 }), felt)
				finish("loose" .. i, Things.loose(i * 7, 0.16), { smooth = 30, of = "matt" })
				finish("torn" .. i, Things.torn(i * 5), { smooth = 30, of = "matt" })
			end)
		end
		for i = 1, 2 do
			job(function()
				-- kerb stones with a low wall of the high street here and there
				local k = Mesh.new()
				local rng = Random.new(i * 5)
				for j = 0, 5 do
					for _, s in { -1, 1 } do
						k:box(
							v3(1.1, 0.9, rng:NextNumber(2.3, 2.6)),
							0.18,
							cf(s * 14, -1.95 + rng:NextNumber(-0.1, 0.06), -6.7 + j * 2.67)
								* ang(
									rng:NextNumber(-0.03, 0.03),
									rng:NextNumber(-0.05, 0.05),
									rng:NextNumber(-0.05, 0.05)
								),
							Homes.tone(c(222, 206, 196), rng:NextNumber(0.82, 1.03))
						)
					end
				end
				finish("kerb" .. i, k)
			end)
			job(function()
				Carve.dress(
					finish(
						"ground" .. i,
						Things.island({ rx = 88, rz = 92, deep = 74, seed = i * 4 + 1, flat = 0.82 }),
						{ smooth = 60, of = "matt", uv = 22 },
						200
					),
					felt
				)
			end)
		end
		job(function()
			local b, g = Things.store()
			finish("store", b, { smooth = 30, of = "matt" }, 260)
			finish("storeLit", g, NEON, 260)
		end)
		for i = 1, 4 do
			job(function()
				local b, g = Things.quarter(i * 11, ({ 3, 4, 2, 5 })[i], ({ 34, 40, 27, 46 })[i])
				Carve.dress(finish("quarter" .. i, b, { smooth = 45, of = "matt", uv = 16 }, 220), felt)
				finish("quarter" .. i .. "Lit", g, NEON, 220)
			end)
			job(function()
				local b, g = Things.alone(i * 3 + 1)
				finish("alone" .. i, b, { smooth = 40 }, 160)
				finish("alone" .. i .. "Lit", g, NEON, 160)
				Carve.dress(finish("root" .. i, Things.root(i * 3), { smooth = 45, of = "matt", uv = 12 }, 160), felt)
			end)
		end
		for i = 1, 3 do
			job(function()
				finish("sea" .. i, Things.sea(i), SOFT, 420)
			end)
			job(function()
				finish("cloud" .. i, Things.cloud(i * 9), SOFT, 260)
				Carve.dress(
					finish(
						"tree" .. i,
						Green.tree(i + 6, ({ c(206, 150, 86), c(158, 164, 88), c(212, 132, 96) })[i], false),
						LEAF,
						160
					),
					leaf
				)
				Carve.dress(
					finish(
						"bush" .. i,
						Green.bush(i + 4, c(150, 160, 86), if i == 2 then c(240, 160, 160) else nil),
						LEAF
					),
					leaf
				)
				finish(
					"tuft" .. i,
					Green.tuft(
						i * 3,
						{ ({ c(250, 244, 226), c(172, 144, 204), c(226, 116, 90) })[i], c(250, 214, 150) }
					),
					{ smooth = 0 }
				)
				finish("washing" .. i, Homes.washing(i * 4), { smooth = 40 })
			end)
		end
		job(function()
			finish("fence", Green.fence(4, c(238, 222, 196)))
			local p, g = Homes.lampPost()
			finish("lamp", p)
			finish("lampLit", g, NEON)
			finish("birds", Things.birds(), { smooth = 0 })
		end)
		job(function()
			local b, g, d, h = Far.bell()
			finish("bellHill", h)
			finish("bell", b)
			finish("bellLit", g, NEON)
			finish("bellDusk", d, NEON)
			finish(
				"bellUnder",
				Things.island({ rx = 262, rz = 262, deep = 230, seed = 3.3, flat = 0.9 }),
				{ smooth = 60, of = "matt" }
			)
		end)
		job(function()
			local b, f, t, l = Things.whale()
			finish("whale", b, SOFT)
			finish("whaleFin", f, SOFT)
			finish("whaleTail", t, SOFT)
			finish("whaleLid", l, SOFT)
		end)
		Types.all(jobs)
	end,
	layers = {
		{
			-- the street, whole or in pieces
			every = TILE,
			ahead = 620,
			behind = 170,
			slot = function(t: Types.Context)
				local kind, inside = at(t.path, t.s)
				local o: Types.Options = { ground = true }
				if kind == "solid" then
					t.put(kit.street, CFrame.identity, nil, nil, o)
					t.put(kit["kerb" .. (t.i % 2 + 1)], CFrame.identity, nil, nil, o)
					t.put(kit["under" .. (t.i % 3 + 1)], CFrame.identity, nil, nil, o)
					if inside < TILE then
						-- which end is it
						local before = at(t.path, t.s - TILE)
						local turn = if before == "solid" then 0 else pi
						t.put(kit["torn" .. (t.i % 3 + 1)], ang(0, turn, 0) * cf(0, 0, -TILE / 2), nil, nil, o)
					end
				elseif kind == "loose" then
					t.put(
						kit["loose" .. t.rng:NextInteger(1, 3)],
						CFrame.identity,
						nil,
						nil,
						{ ground = true, move = bobbing(t.rng, 0.12, 1.1) }
					)
				elseif inside < 72 then
					-- some of it did not get any further. It sinks away under the bus and trembles
					local k = inside / 72
					local place = cf(t.rng:NextNumber(-12, 12) * k, -2 - 13 * k, 0)
						* ang(
							t.rng:NextNumber(-0.2, 0.2) * k,
							t.rng:NextNumber(-0.7, 0.7) * k,
							t.rng:NextNumber(-0.25, 0.25) * k
						)
					t.put(
						kit["loose" .. t.rng:NextInteger(1, 3)],
						place,
						1 - k * 0.35,
						nil,
						{ ground = true, move = bobbing(t.rng, 0.5, 0.8) }
					)
				end
			end,
		},
		{
			-- the ground below a whole street
			every = 78,
			ahead = 760,
			behind = 220,
			slot = function(t: Types.Context)
				for i, p in t.path.pieces do
					for n, q in wayOf(p) do
						local first, last = math.max(q.from, if i == 1 then -300 else 0), math.min(q.to, p.length)
						if i < #t.path.pieces and q.to > p.length then
							last = p.length + SkyWay.STAND
						elseif i > 1 and q.from < 0 then
							continue -- it belongs to the stop before
						elseif q.to > p.length then
							last = p.length + 200
						end
						if not q.solid then
							continue
						end
						local kind = if q.to > p.length and i < #t.path.pieces then Types.stops[p.seed] else nil
						local mid = p.from + p.length
						local here = mid >= t.s - 39 and mid < t.s + 39
						if (kind == "rescue" or kind == "shelter") and kit.store then
							-- this one is on the roof of the big store, and the store has its cellar with it
							if here then
								local roof = cf(-Things.STORE.street, LAWN - 1.1, t.s - mid)
								t.put(kit.store, roof, 1, nil, { ground = true })
								t.put(kit.storeLit, roof, 1, nil, { ground = true })
								t.put(
									kit.ground1,
									roof * cf(0, 4 - Things.STORE.high, 0),
									v3(1.5, 0.9, 1.36),
									nil,
									{ ground = true }
								)
							end
							-- the lawn beside the street is still there, or it would lie on tar
						elseif kind and kind ~= "wreck" and here then
							-- the garden and the hills behind the house belong to the same piece of earth
							t.put(
								kit.ground2,
								cf(122, LAWN - 8, t.s - mid),
								v3(1.22, 1.15, 1.3),
								nil,
								{ ground = true }
							)
						end
						local parts = math.max(1, math.ceil((last - first - 40) / 150))
						for j = 1, parts do
							local s = p.from + first + (last - first) * (j - 0.5) / parts
							if s >= t.s - 39 and s < t.s + 39 then
								local stop = q.to > p.length or q.from < 0
								local wide = if stop then 1.12 else 0.66
								t.put(
									kit["ground" .. ((n + j) % 2 + 1)],
									cf(if stop then 16 else 3, LAWN - (j % 2) * 0.04, t.s - s)
										* ang(0, if j % 2 == 0 then pi else 0, 0),
									v3(wide, 1, (last - first) / parts / 178 * (if parts > 1 then 1.35 else 1.08)),
									nil,
									{ ground = true }
								)
							end
						end
					end
				end
			end,
		},
		{
			-- what grows along a whole street
			every = 22,
			ahead = 560,
			behind = 130,
			slot = function(t: Types.Context)
				local kind, inside = at(t.path, t.s)
				if kind ~= "solid" or inside < 10 then
					return
				end
				local rng = t.rng
				local wide = upright(t.path, t.s)
				for _, s in { -1, 1 } do
					if not wide and (t.i + (if s > 0 then 1 else 0)) % 3 == 0 then
						local place = cf(s * 16.8, LAWN, 0) * ang(0, if s > 0 then pi else 0, 0)
						t.put(kit.lamp, place, 1.1)
						t.put(kit.lampLit, place, 1.1, nil, { lamp = v3(2.9, 10.6, 0), lampColor = c(255, 196, 120) })
					elseif not wide and rng:NextNumber() < 0.62 then
						local x = s * rng:NextNumber(24, 28)
						t.put(
							kit["tree" .. rng:NextInteger(1, 3)],
							cf(x, LAWN - 0.4, rng:NextNumber(-6, 6)) * ang(0, rng:NextNumber(0, 6), 0),
							rng:NextNumber(0.75, 1.05),
							nil,
							{ wide = 6 }
						)
					end
					for _ = 1, 2 do
						local place = cf(s * rng:NextNumber(17, 32), LAWN - 0.1, rng:NextNumber(-10, 10))
							* ang(0, rng:NextNumber(0, 6), 0)
						t.put(
							kit[(if rng:NextNumber() < 0.75 then "tuft" else "bush") .. rng:NextInteger(1, 3)],
							place,
							rng:NextNumber(0.7, 1.05)
						)
					end
				end
			end,
		},
		{
			-- the houses across the street. On the right a stop brings its own
			every = 34,
			ahead = 700,
			behind = 170,
			slot = function(t: Types.Context)
				local kind, inside = at(t.path, t.s)
				if kind ~= "solid" or inside < 30 then
					return
				end
				local rng = t.rng
				for _, s in { -1, 1 } do
					if s > 0 and t.i % 2 == 0 then
						continue
					end
					local m = rng:NextInteger(1, 4)
					local place = cf(
						s * (rng:NextNumber(37, 42) + (if upright(t.path, t.s) then 9 else 0)),
						LAWN - 0.1,
						0
					) * ang(0, -s * pi / 2 + rng:NextNumber(-0.08, 0.08), 0)
					local o: Types.Options = { wide = 11 }
					t.put(kit["alone" .. m], place, 1.12, nil, o)
					t.put(kit["alone" .. m .. "Lit"], place, 1.12, nil, o)
				end
			end,
		},
		{
			-- the town itself, at all heights. Near ones pass the windows
			every = 84,
			ahead = 1000,
			behind = 260,
			slot = function(t: Types.Context)
				local kind = at(t.path, t.s)
				local rng = t.rng
				-- the big store is wider than any street: nothing else may hang there
				for i, p in t.path.pieces do
					local stop = Types.stops[p.seed]
					if
						i < #t.path.pieces
						and (stop == "rescue" or stop == "shelter")
						and math.abs(p.from + p.length - t.s) < Things.STORE.z + 60
					then
						return
					end
				end
				for _, s in { -1, 1 } do
					local n = t.i + (if s > 0 then 2 else 0)
					local clear = if kind == "solid" then 74 else 0
					local float = bobbing(rng, rng:NextNumber(0.5, 1.4), rng:NextNumber(0.25, 0.5))
					local o: Types.Options = { move = float, wide = 30 }
					if n % 3 == 0 then
						local at2 = cf(
							s * (rng:NextNumber(58, 84) + clear),
							rng:NextNumber(-16, 14),
							rng:NextNumber(-20, 20)
						) * ang(0, s * -pi / 2 + rng:NextNumber(-0.5, 0.5), rng:NextNumber(-0.05, 0.05))
						local m = n // 3 % 4 + 1
						t.put(kit["alone" .. m], at2, 1.15, nil, o)
						t.put(kit["alone" .. m .. "Lit"], at2, 1.15, nil, o)
						t.put(kit["root" .. m], at2 * cf(0, 0.15, 1), 1.15, nil, o)
						if rng:NextNumber() < 0.6 then
							-- the neighbours have tied their houses together, and what is a rope good for
							t.put(kit["washing" .. (n % 3 + 1)], at2 * cf(24, 9, 2), 1, nil, o)
						end
					elseif n % 3 == 1 then
						local at2 = cf(
							s * (rng:NextNumber(112, 190) + clear * 0.6),
							rng:NextNumber(-46, 18),
							rng:NextNumber(-30, 30)
						) * ang(0, rng:NextNumber(0, 6), 0)
						local m = rng:NextInteger(1, 4)
						t.put(kit["quarter" .. m], at2, rng:NextNumber(0.95, 1.3), nil, o)
						local lit = t.put(kit["quarter" .. m .. "Lit"], at2, nil, nil, o)
						if lit then
							lit.part.Size = kit["quarter" .. m .. "Lit"].Size
						end
					end
				end
			end,
		},
		{
			-- further out, up to the edge of what one sees
			every = 170,
			far = true,
			ahead = 1500,
			behind = 420,
			slot = function(t: Types.Context)
				local rng = t.rng
				for _, s in { -1, 1 } do
					local m = rng:NextInteger(1, 4)
					local place = cf(s * rng:NextNumber(270, 620), rng:NextNumber(-70, 95), rng:NextNumber(-60, 60))
						* ang(0, rng:NextNumber(0, 6), 0)
					local size = rng:NextNumber(1.1, 1.9)
					t.put(kit["quarter" .. m], place, size, c(232, 222, 240), { ground = true })
					t.put(kit["quarter" .. m .. "Lit"], place, size, nil, { ground = true })
				end
			end,
		},
		{
			-- clouds beside the way, and now and then one that the bus has to fly through the edge of
			every = 118,
			far = true,
			ahead = 1300,
			behind = 330,
			slot = function(t: Types.Context)
				local rng = t.rng
				for _, s in { -1, 1 } do
					local far = rng:NextNumber()
					local drift = rng:NextNumber(1.5, 4)
					local phase = rng:NextNumber(0, 6)
					t.put(
						kit["cloud" .. rng:NextInteger(1, 3)],
						cf(s * (96 + far * far * 480), rng:NextNumber(-88, -22) + far * 60, rng:NextNumber(-40, 40))
							* ang(0, rng:NextNumber(0, 6), 0),
						rng:NextNumber(0.8, 1.5) + far * 1.6,
						nil,
						{
							ground = true,
							move = function(_: number, time: number): CFrame
								return cf(sin(time * 0.06 + phase) * drift * 3, 0, 0)
							end,
						}
					)
				end
			end,
		},
		{
			every = 330,
			ahead = 900,
			behind = 120,
			slot = function(t: Types.Context)
				local s = if t.i % 2 == 0 then 1 else -1
				local phase = t.rng:NextNumber(0, 6)
				t.put(
					kit.birds,
					cf(s * t.rng:NextNumber(60, 110), t.rng:NextNumber(18, 40), 0) * ang(0, 0.6 * s, 0),
					0.8,
					nil,
					{
						ground = true,
						move = function(ahead: number, time: number): CFrame
							return cf(s * (160 - ahead) * 0.16, sin(time * 0.7 + phase) * 3, 0)
						end,
					}
				)
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "Sky"
		local tower: { MeshPart } = {}
		for _, name in { "bellHill", "bellUnder", "bell", "bellLit", "bellDusk" } do
			local t = kit[name]
			if t then
				local p = t:Clone()
				p.CastShadow = false
				p.Parent = folder
				table.insert(tower, p)
			end
		end
		-- the sea lies still on the map: always the same tiles, and the one that is left behind goes on ahead
		local sea: { BasePart }, places = {}, {}
		for i = 0, SIDE - 1 do
			for j = 0, SIDE - 1 do
				local t = kit["sea" .. ((i * 5 + j * 3 + i * j) % 3 + 1)]
				if t then
					local p = t:Clone()
					p.CastShadow = false
					p.Parent = folder
					table.insert(sea, p)
					table.insert(places, { i, j, p:GetAttribute("Offset") })
				end
			end
		end
		local frames: { CFrame } = table.create(#sea, CFrame.identity)
		return {
			folder = folder,
			step = function(frame: CFrame, _: number, _: number, time: number, axis: CFrame)
				local here = frame:PointToObjectSpace(Vector3.zero) / Things.SEA
				for n, q in places do
					local i = q[1] + SIDE * math.round((here.X - q[1]) / SIDE)
					local j = q[2] + SIDE * math.round((here.Z - q[2]) / SIDE)
					frames[n] = frame * cf(v3(i * Things.SEA, SEA, j * Things.SEA) + q[3])
				end
				workspace:BulkMoveTo(sea, frames, Enum.BulkMoveMode.FireCFrameChanged)
				-- the town hall hill came up too. It turns a little, like a ship at anchor
				local still = cf(0, axis.Y, 0) * axis.Rotation
				local place = still
					* cf(-430, 26 + sin(time * 0.13) * 5, -1060)
					* ang(0, 0.3 + sin(time * 0.05) * 0.06, sin(time * 0.11) * 0.012)
				for _, p in tower do
					local down = if p.Name == "bellUnder" then cf(0, 1, 0) else CFrame.identity
					p.CFrame = place * down * cf(p:GetAttribute("Offset") :: Vector3)
				end
			end,
		}
	end,
	-- a cloud that swims beside the bus, looks in at every window, and is content
	moment = {
		at = 0.5,
		before = 420,
		after = 420,
		build = function()
			local model = Instance.new("Model")
			model.Name = "Whale"
			local big: any = { model = model }
			for _, name in { "whale", "whaleFin", "whaleTail", "whaleLid" } do
				local t = kit[name]
				if t then
					local p = t:Clone()
					p.CastShadow = false
					p.Parent = model
					big[name] = p
				end
			end
			local eye = Instance.new("Part")
			eye.Shape = Enum.PartType.Ball
			eye.Anchored, eye.CanCollide, eye.CanQuery, eye.CanTouch, eye.CastShadow = true, false, false, false, false
			eye.Size = Vector3.one * 5
			eye.Color = c(54, 40, 72)
			Surface.put(eye, "sweet")
			eye.Reflectance = 0.06
			eye.Parent = model
			local shine = eye:Clone()
			shine.Size = Vector3.one * 1.3
			shine.Color = c(255, 250, 240)
			Surface.put(shine, "glow")
			shine.Parent = model
			big.eye, big.shine = eye, shine
			return big
		end,
		step = function(big: any, p: number, place: CFrame, time: number)
			-- rises out of the sea of clouds on the right, keeps up with us for a while, and goes down again
			local up = ease(0, 0.3, p) * (1 - ease(0.72, 1, p))
			local flat = cf(place.Position) * place.Rotation
			local along = 420 - 840 * p -- it is as fast as we are
			local at2 = flat
				* cf(92 - 26 * up, -108 + 104 * up + sin(time * 0.6) * 2.4, along - 60 * ease(0.2, 0.8, p) + 40)
				* ang(
					(ease(0, 0.3, p) - ease(0, 0.12, p)) * 0.25 - ease(0.72, 0.95, p) * 0.3,
					0.05,
					sin(time * 0.4) * 0.05
				)
			local function set(name: string, where: CFrame)
				local q = big[name]
				if q then
					q.CFrame = where * cf(q:GetAttribute("Offset") :: Vector3)
				end
			end
			set("whale", at2)
			set("whaleFin", at2 * cf(-16, -8, -22) * ang(0, 0, 0.3 + sin(time * 0.9) * 0.28))
			set("whaleTail", at2 * cf(0, 9, 74) * ang(sin(time * 0.9 - 1) * 0.3, 0, 0) * cf(0, 0, 10))
			local eye = at2 * cf(-20.2, 0.5, -44)
			big.eye.CFrame = eye
			big.shine.CFrame = eye * cf(-2.1, 1.1, -0.9)
			-- it blinks slowly, like a cat that likes you
			local shut = math.max(ease(0.9, 1, sin(time * 0.8)), 1 - ease(0.2, 0.34, p))
			local lid = big.whaleLid
			if lid then
				lid.CFrame = eye * cf(-0.9, 3.4 - shut * 2.9, 0) * cf(lid:GetAttribute("Offset") :: Vector3)
			end
		end,
	},
	each = function(road: any, scene: any, _: number, dt: number)
		local p = scene.path.pieces[scene.piece]
		local way = wayOf(p)
		local s = road.distance
		local high = SkyWay.height(way, s, road.fire)
		-- a bus that has to stand where no street is gets one from below: land.raise
		local soft = 1 - math.exp(-dt * 6)
		road.lift = (road.lift or 0)
			+ (high - (road.lift or 0)) * (if math.abs(high - (road.lift or 0)) > 4 then soft else 1)
		-- they never jump, also when a street has just come up
		local out = SkyWay.spread(way, s)
		road.room = (road.room or 0) + clamp(out - (road.room or 0), -dt * 1.8, dt * 1.8)
		local k = clamp(road.lift / 6, 0, 1)
		local time = road.time
		road.sink = -road.lift + (sin(time * 0.9) * 0.34 + sin(time * 0.53 + 1) * 0.3) * k
		road.sinkTo, road.sinkT = 0, 1
	end,
}
-- the stones come up one after the other, the ones under the bus first
function land.raise(road: any, piece: any, dist: number, put: (MeshPart?, number, CFrame, any, any) -> ())
	local way, new = SkyWay.raise(wayOf(piece), dist)
	if not way or not new then
		return
	end
	Types.streets[piece.seed] = way
	local began = road.time
	local function up(far: number): (number, number) -> CFrame
		local late = math.abs(far) / SkyWay.STAND * 0.45
		return function(_: number, time: number): CFrame
			return cf(0, -34 * (1 - ease(0, 1, (time - began - late) / 0.8)), 0)
		end
	end
	local long = new.to - new.from
	put(
		kit.ground1,
		(new.from + new.to) / 2,
		cf(0, LAWN, 0),
		v3(0.42, 0.7, long / 178 * 1.08),
		{ ground = true, move = up(0) }
	)
	local n = math.max(1, math.round(long / TILE))
	for i = 1, n do
		local s = new.from + (i - 0.5) * long / n
		local o: Types.Options = { ground = true, move = up(s - dist) }
		put(kit.street, s, CFrame.identity, nil, o)
		put(kit["kerb" .. (i % 2 + 1)], s, CFrame.identity, nil, o)
		put(kit["under" .. (i % 3 + 1)], s, CFrame.identity, nil, o)
		if i == 1 or i == n then
			put(kit["torn" .. (i % 3 + 1)], s, ang(0, if i == n then 0 else pi, 0) * cf(0, 0, -TILE / 2), nil, o)
		end
	end
end
function land.leave(road: any)
	road.sink, road.sinkTo, road.sinkT = 0, 0, 1
	road.lift, road.room, road.fire = 0, 0, nil
end

return land
