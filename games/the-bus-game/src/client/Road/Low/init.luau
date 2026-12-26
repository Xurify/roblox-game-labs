--!strict
--!native
--[[ LOW: the wrong side of town, in the blue half hour after sunset. Tall houses bow over a wet street, mist lies on the stones
like milk, one lamp every 60 studs and not all of them work. You see 120 studs. Nothing happens, and it keeps not happening.

One leg, in parts of its length (AT): the railway bridge swallows the bus, three uncanny things wait far apart (which ones, the
seed says), the old kiln bends over the street and looks at you, then the houses on the right end and somebody very tall walks
behind the roofs, as fast as you drive, past the moon. At the crossing he lets you go first. Washing hangs over the road twice.
Everything here is worked out from the seed and the distance, so everybody on the bus sees the same.
Things that can be heard call Ears.hear(name, at): low_arch, low_drip, low_curtain, low_lamp, low_swing, low_phone, low_pickup,
low_hat, low_supper. ]]
local Kit = script.Parent.Kit
local Mesh = require(Kit.Mesh)
local Carve = require(Kit.Carve)
local Brush = require(script.Parent.Parent.Kit.Brush)
local Paint = require(Kit.Paint)
local Stones = require(Kit.Stones)
local Weave = require(Kit.Weave)
local House = require(Kit.House)
local Ears = require(script.Parent.Ears)
local Heaven = require(script.Parent.Heaven)
local Look = require(script.Parent.Look)
local Path = require(script.Parent.Path)
local Types = require(script.Parent.Types)
local Houses = require(script.Houses)
local Things = require(script.Things)
local Solid = require(script.Parent.Parent.Solid)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local c = Color3.fromRGB
local pi, sin, clamp = math.pi, math.sin, math.clamp
local WHITE = Color3.new(1, 1, 1)
local tone = House.tone
local GLOW = c(176, 118, 60)
local AMBER = c(255, 184, 104)
local WALK, LOW = -1.44, -2.1
local TILE = 16
local FRONT = 20.2 -- the fronts of the houses
local AT = {
	arch = 0.2,
	line = 0.28,
	one = 0.35,
	kiln = 0.44,
	two = 0.52,
	open = 0.555, -- from here to the crossing no houses stand on the right: you see over the roofs
	crossing = 0.7,
	other = 0.76,
	three = 0.83,
	bins = 0.92,
}
local UNCANNY = { "curtain", "swing", "phone", "supper", "lamp", "hats", "coat" }
local BIG = 1.5 -- the stranger
local AHEAD = 240 -- so far in front of the bus he walks

local kit: { [string]: MeshPart } = {}
local wide: { [string]: number } = {}
local tall: { [string]: Houses.Tall } = {}
local cobbles: Content?, brick: Content? = nil, nil

-- what people bump into where the bus stands beside it
local SOLID: { [string]: boolean } = { wall = true, tree = true, lamp = true, bins = true, phone = true, kiln = true }
local function finish(name: string, b: Carve.Builder, o: Mesh.BuildOptions?, behind: number?): MeshPart?
	if #b.f == 0 then
		return nil
	end
	-- a mesh takes a limited number of corners: large ones become two parts, `name` and `name .. "More"`
	if #b.f // 3 > 14000 then
		local one, two = Carve.halves(b)
		finish(name .. "More", two, o, behind)
		b = one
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
		if SOLID[name] then
			Solid.mark(part, b)
		end
		kit[name] = part
	end
	return part
end
local NEON: Mesh.BuildOptions = { material = Enum.Material.Neon, color = GLOW }

local PATH, KERB = c(108, 108, 140), c(150, 152, 186)
local ROAD = {
	{ -19.8, LOW, c(60, 62, 92) },
	{ -19.7, WALK, PATH },
	{ -13, WALK, KERB },
	{ -12.9, -1.8, c(70, 72, 100) },
	{ -10.4, -1.7, c(112, 114, 146) },
	{ -7, -1.62, c(156, 160, 194) },
	{ -3, -1.54, c(126, 128, 164) },
	{ 0, -1.5, c(112, 116, 150) },
	{ 3, -1.54, c(126, 128, 164) },
	{ 7, -1.62, c(156, 160, 194) },
	{ 10.4, -1.7, c(112, 114, 146) },
	{ 12.9, -1.8, c(70, 72, 100) },
	{ 13, WALK, KERB },
	{ 19.7, WALK, PATH },
	{ 19.8, LOW, c(60, 62, 92) },
}

local function straight(long: number, n: number): { CFrame }
	local poses = {}
	for i = 0, n do
		poses[i + 1] = cf(0, 0, (0.5 - i / n) * long)
	end
	return poses
end
local function walk(seed: number): Carve.Builder
	local b = Mesh.new()
	local rng = Random.new(seed)
	for i = 0, 4 do
		local z = -TILE / 2 + 1.6 + i * 3.2
		for _, s in { -1, 1 } do
			b:box(
				v3(1, 0.9, 3.26),
				0.15,
				cf(s * 13.4, WALK - 0.41, z) * ang(0, rng:NextNumber(-0.02, 0.02), 0),
				tone(KERB, rng:NextNumber(0.74, 1))
			)
			for k = 0, 1 do
				b:box(
					v3(3.1, 0.5, 3.24),
					0.07,
					cf(s * (15.5 + k * 3.14), WALK - 0.27 + rng:NextNumber(-0.05, 0.04), z)
						* ang(rng:NextNumber(-0.012, 0.012), 0, rng:NextNumber(-0.012, 0.012)),
					tone(PATH, rng:NextNumber(0.7, 1.08))
				)
			end
		end
	end
	return b
end

local function halo(streak: boolean): Content?
	return Paint.image(128, if streak then 64 else 128, function(px: number, py: number)
		local x, y = px / 64 - 1, py / (if streak then 32 else 64) - 1
		local a
		if streak then
			-- a lamp in wet stones: drawn out towards you, broken by the joints
			local wave = math.noise(px * 0.13, 2.5, 1) * 0.3
			local k = math.exp(-((y + wave) * 2.6) ^ 2) * math.max(0, 1 - math.abs(x)) ^ 0.9
			a = k * clamp(0.72 + math.noise(px * 0.3, y * 0.6, 7) * 1.1, 0, 1)
		else
			local d = math.sqrt(x * x + y * y)
			a = math.max(0, 1 - d) ^ 2.3 * 0.7
		end
		return 1, 0.76 + a * 0.16, 0.44 + a * 0.3, a
	end)
end

-- ---------------------------------------------------------------- what stands where, worked out once for every leg
type Spot = { s: number, side: number, what: string, k: number?, name: string? }
type Plan = { spots: { Spot }, from: number, length: number }
local plans: { [any]: { [number]: Plan } } = setmetatable({} :: any, { __mode = "k" }) :: any

local function layout(seed: number, from: number, length: number, skip: number, real: boolean): Plan
	local spots: { Spot } = {}
	local rng = Random.new(seed * 31 + 7)
	local taken: { [number]: { { number } } } = { [-1] = {}, [1] = {} }
	local function keep(side: number, s: number, half: number)
		table.insert(taken[side], { s - half, s + half })
	end
	local function at(part: number): number
		return from + part * length
	end
	local function add(what: string, side: number, s: number, k: number?)
		table.insert(spots, { s = s, side = side, what = what, k = k })
	end
	local shy = -1
	if real and length > 500 then
		add("arch", 1, at(AT.arch))
		add("line", 1, at(AT.line), seed)
		add("line", 1, at(AT.other), seed + 2)
		add("kiln", -1, at(AT.kiln))
		add("crossing", 1, at(AT.crossing))
		add("bins", -1, at(AT.bins))
		add("bins", -1, at(0.27))
		for _, side in { -1, 1 } do
			keep(side, at(AT.arch), 28)
			keep(side, at(AT.crossing), 17)
		end
		local open, shut = at(AT.open), at(AT.crossing) - 17
		keep(1, (open + shut) / 2, (shut - open) / 2)
		for i = 0, math.floor((shut - open) / 40) - 1 do
			add("wall", 1, shut - 20 - i * 40)
			if i % 2 == 1 or i == 0 then
				add("tree", 1, shut - 12 - i * 40, i)
			end
		end
		keep(-1, at(AT.kiln), 19)
		for i, part in { AT.one, AT.two, AT.three } do
			local what = UNCANNY[(seed + (i - 1) * 2) % #UNCANNY + 1]
			add(what, 1, at(part), seed // #UNCANNY)
			if what == "curtain" or what == "hats" or what == "supper" then
				keep(1, at(part), (if what == "supper" then 15 else 13) / 2 + 1)
			elseif what == "swing" then
				keep(1, at(part), 13)
			elseif what == "lamp" then
				shy = math.floor(at(part) / 60 + 0.5)
			end
		end
	end
	-- the lamps: one every 60, on alternating sides, every third one dead
	for i = math.ceil(from / 60), math.floor((from + length - 1) / 60) do
		local side = if i % 2 == 0 then 1 else -1
		local s, free = i * 60, true
		for _, q in { AT.arch, AT.crossing } do
			free = free and not (real and math.abs(at(q) - s) < 30)
		end
		if free then
			add(
				if i == shy then "shy" elseif i == shy - 1 then "sly" elseif i % 3 == 1 then "dead" else "lamp",
				side,
				s
			)
		end
	end
	-- the houses fill what is left, every one of the eight before one comes again
	for _, side in { -1, 1 } do
		table.sort(taken[side], function(a: { number }, b: { number })
			return a[1] < b[1]
		end)
		local s = from + skip + (if side > 0 or skip > 0 then 0 else 5)
		local n = (seed * 3 + (if side > 0 then 0 else 4)) % #Houses.ALL
		local turn = if seed % 2 == 0 then 3 else 5
		while s < from + length - 4 do
			local name = "tall" .. n % #Houses.ALL + 1
			local w = wide[name] or 11
			local hit: { number }? = nil
			for _, q in taken[side] do
				if s + w > q[1] and s < q[2] then
					hit = q
					break
				end
			end
			if hit then
				s = hit[2]
			else
				table.insert(spots, { s = s + w / 2, side = side, what = "house", name = name })
				s += w + (if rng:NextNumber() < 0.22 then rng:NextNumber(2.4, 4.4) else rng:NextNumber(0.1, 0.8))
				n += turn
			end
		end
	end
	return { spots = spots, from = from, length = length }
end

-- The road ahead is always furnished 420 studs beyond the end of the last leg. When the next leg is hung on, those houses are
-- already there: so its first stretch belongs to the plan `behind the end` of the leg before, and its own begins at OWN.
local OWN = 440
local function planAt(path: Path.Path, seed: number, s: number): Plan
	local list = plans[path]
	if not list then
		list = {}
		plans[path] = list
	end
	local n = 0
	for i, p in path.pieces do
		if s >= p.from + (if i > 1 then OWN else 0) then
			n = i
		end
	end
	local p = path.pieces[n]
	-- plans of legs have even numbers, what lies behind their ends odd ones
	local key = if p and s >= p.from + p.length then n * 2 + 1 else n * 2
	local found = list[key]
	if not found then
		if n == 0 then
			found = layout(seed + 5, -600, 600, 0, false)
		elseif key % 2 == 1 then
			found = layout(p.seed + 9, p.from + p.length, 900, 0, false)
		else
			found = layout(p.seed, p.from, p.length, if n > 1 then OWN + 6 else 0, true)
		end
		list[key] = found
	end
	return found
end

-- ---------------------------------------------------------------- putting it up
type Put = Types.Context
local heard = Ears.hear
-- calls once when the bus is nearer than `near`
local function once(near: number, name: string): (ahead: number) -> ()
	local done = false
	return function(ahead: number)
		if not done and ahead < near then
			done = true
			if ahead > near - 40 then
				heard(name)
			end
		end
	end
end

local function lay(t: Put, name: string, at: CFrame, size: number?, tint: Color3?, o: Types.Options)
	for _, more in { "", "More" } do
		if kit[name .. more] then
			t.put(kit[name .. more], at, size, tint, o)
		end
	end
end
local function front(side: number, out: number?): CFrame
	return cf(side * (FRONT + (out or 0)), WALK - 0.1, 0) * ang(0, if side > 0 then -pi / 2 else pi / 2, 0)
end
-- the same house in another colour is another house
local WASH = { WHITE, c(255, 226, 214), c(214, 232, 236), c(255, 240, 206), c(226, 214, 246), c(218, 238, 214) }
local function house(t: Put, name: string, side: number, along: number, size: number, half: number)
	local at = front(side)
	local o: Types.Options = { wide = half, along = along }
	local wash = WASH[t.rng:NextInteger(1, #WASH)]
	lay(t, name, at, size, wash, o)
	for _, skin in { "Trim", "Lit", "Room" } do
		lay(t, name .. skin, at, size, nil, o)
	end
end

local function place(t: Put, q: Spot)
	local along = q.s - t.s
	local what, side = q.what, q.side
	if what == "house" then
		local name = q.name :: string
		house(t, name, side, along, 1, (wide[name] or 11) * 0.4)
		if name == "tall1" then
			t.put(kit.some, front(side), nil, nil, { wide = 5, along = along })
		end
	elseif what == "lamp" or what == "dead" or what == "shy" or what == "sly" then
		local at = cf(side * 18.4, WALK, 0) * ang(0, if side > 0 then pi else 0, 0)
		local lean = if what == "dead" then ang(0, 0.3, side * 0.09) else ang(0, 0, 0)
		if not t.put(kit.lamp, at * lean, nil, nil, { wide = 1, along = along }) or what == "dead" then
			return
		end
		local by: ((number, number) -> number)? = nil
		if what == "shy" then
			-- it goes out just before you get there
			local sound = once(56, "low_lamp")
			by = function(ahead: number, time: number): number
				sound(ahead)
				if ahead > 56 then
					return 1
				elseif ahead > 47 then
					return if sin(time * 47) > 0 then 0.8 else 0
				end
				return 0
			end
		elseif what == "sly" then
			-- and this one has been dark all the time, until you are past it
			by = function(ahead: number, _: number): number
				return if ahead < -8 then clamp((-8 - ahead) / 5, 0, 1) else 0
			end
		end
		t.put(kit.lampLit, at, nil, nil, {
			wide = 1,
			along = along,
			lamp = Things.LAMP,
			lampColor = AMBER,
			glow = if by then { from = 0, by = by } else nil,
		})
	elseif what == "arch" then
		lay(t, "arch", CFrame.identity, nil, nil, { along = along, ground = true })
	elseif what == "line" then
		local phase = t.rng:NextNumber(0, 6)
		local function sway(ahead: number, time: number): CFrame
			local wild = Look.gloom
			return ang(
				sin(time * (0.8 + wild * 4) + phase) * (0.03 + wild * 0.3) + math.exp(-((ahead + 6) / 22) ^ 2) * 0.24,
				0,
				0
			)
		end
		t.put(kit["line" .. ((q.k or 0) % 2 + 1)], cf(0, 30, 0), nil, nil, { along = along, wide = 1, move = sway })
		-- three of them look down the street. This one looks at you
		t.put(kit.odd, cf(3.6, 27.1, 0), nil, nil, {
			along = along,
			wide = 1,
			move = function(ahead: number, time: number): CFrame
				local turn = math.atan2(-3.6, ahead)
				return sway(ahead, time) * ang(0, turn, 0)
			end,
		})
	elseif what == "kiln" then
		local at = cf(-36, LOW, 0)
		local o: Types.Options = { wide = 13, along = along }
		t.put(kit.kiln, at, nil, nil, o)
		t.put(kit.kilnLit, at, nil, nil, o)
		-- wherever you are, it faces you
		local function look(ahead: number, time: number): CFrame
			local x = 36 - Things.NECK.X
			local flatly = math.sqrt(x * x + ahead * ahead)
			return ang(0, math.atan2(x, ahead), 0) * ang(math.atan2(30, flatly) * 0.8, 0, sin(time * 0.7) * 0.03)
		end
		t.put(kit.head, at * cf(Things.NECK), nil, nil, { wide = 13, along = along, move = look })
		t.put(kit.eye, at * cf(Things.NECK), nil, nil, {
			wide = 13,
			along = along,
			move = look,
			lamp = v3(1, -4, 3),
			lampColor = AMBER,
			glow = {
				from = 0,
				by = function(_: number, time: number): number
					return if time % 6.1 < 0.2 then 0 else 1
				end,
			},
		})
	elseif what == "crossing" then
		t.put(kit.side, CFrame.identity, nil, nil, { along = along, wide = 1 })
		t.put(kit.side, ang(0, pi, 0), nil, nil, { along = along, wide = 1 })
		for _, z in { -11, 11 } do
			local at = cf(66, WALK, z) * ang(0, pi, 0)
			t.put(kit.lamp, at, nil, nil, { along = along, wide = 1 })
			t.put(kit.lampLit, at, nil, nil, { along = along, wide = 1, lamp = Things.LAMP, lampColor = AMBER })
		end
	elseif what == "wall" then
		t.put(kit.wall, cf(20.4, 0, 0), nil, nil, { along = along, wide = 1 })
	elseif what == "tree" then
		t.put(
			kit.tree,
			cf(30 + (q.k or 0) % 3 * 5, LOW, 0) * ang(0, t.rng:NextNumber(0, 6), 0),
			t.rng:NextNumber(0.62, 0.9),
			nil,
			{ along = along, wide = 1 }
		)
	elseif what == "bins" then
		local at = cf(-17.2, WALK, 0) * ang(0, pi / 2, 0)
		t.put(kit.bins, at, nil, nil, { along = along, wide = 1 })
		t.put(kit.binsLit, at, nil, nil, { along = along, wide = 1 })
	elseif what == "curtain" then
		house(t, "curtain", side, along, 1, 6)
		local h = tall.curtain
		if h then
			local at = front(side) * cf(h.warp(v3(2, 21.3, 0)) + v3(0, 0, 0.42))
			local sound = once(60, "low_curtain")
			t.put(kit.peek, at, nil, nil, {
				along = along,
				wide = 6,
				glow = {
					from = 0,
					by = function(ahead: number): number
						sound(ahead)
						return if ahead > 60 then 1 else 0
					end,
				},
			})
			t.put(kit.whole, at, nil, nil, {
				along = along,
				wide = 6,
				move = function(ahead: number, _: number): CFrame
					local k = clamp((60 - ahead) / 30, 0, 1)
					return ang(sin(k * 14) * 0.08 * (1 - k), 0, 0)
				end,
				glow = {
					from = 0,
					by = function(ahead: number): number
						return if ahead > 60 then 0 else 1
					end,
				},
			})
		end
	elseif what == "swing" then
		local at = cf(33, WALK, 0)
		t.put(kit.frame, at, nil, nil, { along = along, wide = 8 })
		local sound = once(54, "low_swing")
		t.put(kit.seat, at * cf(0, 12, 0), nil, nil, {
			along = along,
			wide = 8,
			move = function(ahead: number, time: number): CFrame
				sound(ahead)
				local k = if ahead < -34 then clamp((-34 - ahead) / 30, 0, 1) else clamp((ahead - 48) / 6, 0, 1)
				return ang(0, 0, sin(time * 1.9) * 0.62 * k)
			end,
		})
	elseif what == "phone" then
		local at = cf(17, WALK, 0) * ang(0, -pi / 2, 0)
		local start, done = once(150, "low_phone"), once(-8, "low_pickup")
		local function ring(ahead: number, time: number): CFrame
			start(ahead)
			done(ahead)
			local on = ahead > -8 and time % 2.6 < 1.3
			return if on then cf(sin(time * 63) * 0.05, 0, 0) * ang(0, 0, sin(time * 57) * 0.006) else CFrame.identity
		end
		t.put(kit.phone, at, nil, nil, { along = along, wide = 2, move = ring })
		t.put(kit.phoneLit, at, nil, nil, {
			along = along,
			wide = 2,
			move = ring,
			lamp = v3(0, 9, 2),
			lampColor = c(255, 206, 150),
			glow = {
				from = 0,
				by = function(ahead: number, time: number): number
					return if ahead > -8 and time % 2.6 < 1.3 then 0.7 + 0.3 * sin(time * 30) else 0.55
				end,
			},
		})
		-- it stops when you have passed: somebody has taken it off the hook
		t.put(kit.handset, at, nil, nil, {
			along = along,
			wide = 2,
			move = function(ahead: number, time: number): CFrame
				if ahead > -8 then
					return ring(ahead, time) * cf(-0.3, 6.9, -0.7)
				end
				return cf(-0.3, 6.4, 0.6) * ang(0, 0, sin(time * 2.4) * 0.3) * cf(0, -4, 0) * ang(0, 0, 1.4)
			end,
		})
	elseif what == "supper" then
		house(t, "supper", side, along, 1, 7)
		t.put(kit.warm, front(side) * cf(0, 0, 2.4), nil, nil, {
			along = along,
			wide = 7,
			lamp = v3(0, 5.4, 2.6),
			lampColor = c(255, 176, 96),
			glow = {
				from = 0,
				by = function()
					return 0.35
				end,
			},
		})
	elseif what == "hats" then
		house(t, "tall1", side, along, 1, 6)
		local o: Types.Options = { along = along, wide = 6 }
		t.put(kit.heads, front(side), nil, nil, o)
		if (q.k or 0) % 2 == 0 then
			t.put(kit.head9, front(side), nil, nil, o)
		end
	elseif what == "coat" then
		local at = cf(17, WALK, 0)
		t.put(kit.lamp, cf(18.4, WALK, -3) * ang(0, pi, 0), nil, nil, { along = along, wide = 1 })
		t.put(kit.lampLit, cf(18.4, WALK, -3) * ang(0, pi, 0), nil, nil, {
			along = along,
			wide = 1,
			lamp = Things.LAMP,
			lampColor = AMBER,
		})
		if (q.k or 0) % 3 ~= 2 then
			t.put(kit.coat, at * ang(0, -0.5, 0), 1.24, nil, { along = along, wide = 1 })
		end
	end
end

-- ---------------------------------------------------------------- light in the mist, and the stranger
type Glint = { gui: BillboardGui, image: ImageLabel, part: Part, streak: Part, wet: ImageLabel }
local glints: { Glint } = {}
local stranger: { [string]: MeshPart } = {}
local dark, inArch, hatHeard, moonFor = 0, false, nil :: any, nil :: any
local MOON = 600 -- so far away: behind every roof, but in front of the thickest mist
local moonDir, moon = v3(0.45, 0.3, -1).Unit, nil :: Part?

local function each(road: any, scene: any, d: number, _: number)
	local frame: CFrame = cf(0, road.sink, 0) * road.frame
	local path: Path.Path = scene.path
	-- a soft ball of light round every lamp, and its picture in the wet stones
	local n = 0
	for _, item in scene.lamps do
		local ahead = item.s - d
		if ahead > -90 and ahead < 460 and n < #glints then
			local on = if item.glow then item.shown else 1
			if on > 0.02 then
				n += 1
				local g = glints[n]
				local pos = (frame * item.base * cf(item.lamp :: Vector3)).Position
				local eye = item.template == kit.eye
				local faint = item.template == kit.warm or item.template == kit.phoneLit
				local far = clamp((pos.Magnitude - 30) / 330, 0, 1)
				g.part.CFrame = cf(pos)
				local size = (if eye then 30 else 22) * (1 + far * 0.9)
				if math.abs(g.gui.Size.X.Scale - size) > 0.6 then
					g.gui.Size = UDim2.fromScale(size, size)
				end
				g.image.ImageTransparency = 1 - on * (1 - far) ^ 1.3 * (if faint then 0.45 else 0.8)
				-- where the eye of the driver sees the lamp in the road
				local floor = (frame * path:pose(item.s)).Position.Y - 1.6
				local up, over = math.max(pos.Y - floor, 1), 7.4
				local k = over / (over + up)
				local p = v3(-5, 0, -18):Lerp(v3(pos.X, 0, pos.Z), k)
				local long = clamp((v3(pos.X, 0, pos.Z) - p).Magnitude * 0.62, 10, 70)
				local s = item.s - ahead * (1 - k)
				local ground = frame * path:pose(math.min(s, item.s))
				local see = ahead > 4 and pos.Z < -30
				g.streak.CFrame = if see
					then CFrame.fromMatrix(
						v3(p.X, (ground * v3(clamp(p.X, -12, 12), -1.45, 0)).Y, p.Z),
						ground.RightVector,
						ground.UpVector
					)
					else cf(0, 9000, 0)
				g.streak.Size = v3(5.4, 0.05, long)
				g.wet.ImageTransparency = 1 - on * (1 - far) * 0.62
			end
		end
	end
	for i = 1, #glints do
		local on = i <= n
		if glints[i].gui.Enabled ~= on then
			glints[i].gui.Enabled = on
		end
		if not on then
			glints[i].streak.CFrame = cf(0, 9000, 0)
		end
	end

	local piece = path.pieces[scene.piece]
	if not piece then
		return
	end
	-- the moon stands where the hat of the stranger will pass in front of it
	if moonFor ~= piece then
		moonFor = piece
		moonDir = path:stand(piece.from + piece.length * (AT.crossing - 0.12)).Rotation * v3(0.47, 0.3, -1).Unit
	end
	if moon then
		local look = road.frame.LookVector
		moon.CFrame = cf(ang(0, math.atan2(-look.X, -look.Z), 0) * moonDir * MOON)
	end
	-- inside the bridge it is dark, for one second
	local arch = piece.from + piece.length * AT.arch
	local into = Things.ARCH.long + 6 - math.abs(arch - 16 - d)
	local want = clamp(into / 11, 0, 1)
	if want ~= dark then
		dark = want
		Look.dark(want)
	end
	if (want > 0.5) ~= inArch then
		inArch = want > 0.5
		heard(if inArch then "low_arch" else "low_drip")
	end

	-- he walks behind the roofs as fast as you drive, and waits at the crossing until you are through
	local cross = piece.from + piece.length * AT.crossing
	local on = (d - piece.from) / piece.length
	local there = on > 0.42 and d < cross + 120
	local body = stranger.body
	if body and there then
		local s = math.min(d + AHEAD, cross)
		local stands = clamp((d + AHEAD - cross) / 70, 0, 1)
		stands = stands * stands * (3 - 2 * stands)
		local come = 1 - clamp((on - 0.42) / 0.07, 0, 1)
		local step = s * 0.055
		local bob = math.abs(sin(step)) * 2.4 * (1 - stands)
		local bow = clamp((d + 195 - cross) / 40, 0, 1) * (1 - clamp((d - cross - 30) / 40, 0, 1))
		bow = bow * bow * (3 - 2 * bow)
		local base = frame
			* path:stand(s)
			* cf(94 - stands * 24 + come * 90, LOW + bob - come * 12, 0)
			* ang(0, pi + stands * pi / 2, 0)
			* ang(bow * 0.2, 0, sin(step) * 0.05 * (1 - stands))
		local function set(name: string, pose: CFrame)
			local p = stranger[name]
			if p then
				p.CFrame = pose * cf((p:GetAttribute("Offset") :: Vector3) * BIG)
			end
		end
		set("body", base)
		set("eyes", base)
		set("left", base * cf(-4.4 * BIG, 45.6 * BIG, 0) * ang(sin(step) * 0.3 * (1 - stands), 0, -0.06))
		local arm = base
			* cf(4.4 * BIG, 45.6 * BIG, 0)
			* ang(-sin(step) * 0.3 * (1 - stands) - bow * 0.3, 0, 0.06 + bow * 2.3)
		set("right", arm)
		-- the hat is on his head, or in his hand
		local head = base * cf(0, 56.4 * BIG, 0)
		local hand = arm * cf(0.4 * BIG, -21.6 * BIG, 1.8 * BIG) * ang(pi, 0, 0.3) * cf(-3 * BIG, 0, 0)
		local up = clamp(bow * 1.6 - 0.5, 0, 1)
		set("hat", head:Lerp(hand, up * up * (3 - 2 * up)))
		if bow > 0.3 and hatHeard ~= piece then
			hatHeard = piece
			heard("low_hat", base.Position)
		end
	elseif body and body.CFrame.Position.Y < 5000 then
		for _, p in stranger do
			p.CFrame = cf(0, 9000, 0)
		end
	end
end

local land: Types.Land = {
	name = "LOW",
	sky = {
		zenith = c(58, 64, 104),
		mid = c(104, 104, 146),
		horizon = c(186, 166, 194),
		ground = c(118, 116, 156),
		stars = 160,
		clouds = 0.5,
		cloudLight = c(160, 148, 182),
		cloudDark = c(74, 76, 116),
		glowAt = v3(0.3, 0, -1),
		glow = c(222, 172, 178),
		seed = 41,
	},
	dark = {
		zenith = c(66, 80, 94),
		mid = c(98, 114, 122),
		horizon = c(152, 164, 158),
		ground = c(92, 106, 114),
		stars = 0,
		clouds = 0.9,
		cloudLight = c(136, 150, 150),
		cloudDark = c(54, 66, 80),
		seed = 43,
	},
	light = {
		sun = v3(-0.42, 0.62, 0.5).Unit,
		clock = 9,
		latitude = -20,
		moon = 1.3,
		moonColor = c(178, 178, 226),
		ambient = c(66, 60, 82),
		outdoor = c(116, 114, 152),
		exposure = 0.2,
		density = 0.48,
		haze = 2.2,
		air = c(156, 146, 182),
		decay = c(112, 102, 146),
		mist = c(156, 150, 186),
		contrast = 0.05,
		saturation = -0.08,
		tint = c(250, 246, 255),
		bloom = 0.5,
		shine = 0.55,
		storm = {
			moon = 0.95,
			moonColor = c(158, 190, 190),
			ambient = c(58, 64, 74),
			outdoor = c(98, 112, 122),
			exposure = 0.2,
			density = 0.52,
			haze = 2.4,
			air = c(124, 140, 146),
			decay = c(86, 98, 110),
			mist = c(130, 144, 148),
			contrast = 0.06,
			saturation = -0.14,
			tint = c(240, 250, 248),
		},
	},
	style = function()
		return { sharp = 0.0058, steep = 0.05 }
	end,
	lampLight = 2.4,
	rain = c(180, 196, 216),
	moon = { dir = v3(0, 1, 0), size = 0 }, -- it has its own, nearer one: see `each`
	weather = { kind = "milk", color = c(150, 152, 204), rate = 1 },
	road = ROAD,
	post = c(80, 70, 92),
	dress = function()
		return cobbles
	end,
	each = each,
	load = function()
		cobbles, brick = Stones.street(), Weave.brick()
		local jobs: { () -> () } = {}
		local function job(f: () -> ())
			table.insert(jobs, f)
		end
		local BRICK: Mesh.BuildOptions = { smooth = 30, of = "matt", uv = 9 }
		-- doors and bricks were painted so dark that they were black in the fog: the darkest keep a plum or a brown now
		local function readable(_: Vector3, col: Color3): Color3
			local deep = math.clamp(1 - (col.R * 0.3 + col.G * 0.59 + col.B * 0.11) / 0.34, 0, 1)
			local k = 1 + 0.7 * deep
			return Color3.new(
				math.min(col.R * k + 0.035 * deep, 1),
				math.min(col.G * k + 0.025 * deep, 1),
				math.min(col.B * k + 0.04 * deep, 1)
			)
		end
		local function build(name: string, h: Houses.Tall)
			wide[name], tall[name] = h.wide, h
			h.wall:paint(readable)
			h.b:paint(readable)
			local wall = finish(name, h.wall, BRICK)
			if wall then
				Solid.mark(wall, h.wall)
			end
			Carve.dress(wall, brick)
			finish(name .. "Trim", h.b, { smooth = 30, of = "matt" })
			if #h.lit.f > 0 then
				finish(name .. "Lit", h.lit, NEON)
			end
		end
		job(function()
			local b = Mesh.new()
			Carve.ribbon(b, straight(TILE + 1.6, 4), table.move(ROAD, 4, #ROAD - 3, 1, {}), 0.09)
			Carve.dress(finish("street", b, { smooth = 80, uv = TILE, reflectance = 0.1, of = "stone" }), cobbles)
			finish("walk1", walk(3))
			finish("walk2", walk(8))
			for i = 1, 3 do
				finish("puddle" .. i, Things.puddle(i), { smooth = 180, color = c(120, 124, 172), reflectance = 0.62 })
			end
			local yard = Mesh.new()
			Carve.ribbon(yard, straight(66, 5), {
				{ -300, LOW - 1, c(70, 72, 108) },
				{ -60, LOW, c(62, 64, 98) },
				{ -19.4, LOW + 0.1, c(74, 76, 110) },
			}, 0.12)
			Carve.ribbon(yard, straight(66, 5), {
				{ 19.4, LOW + 0.1, c(74, 76, 110) },
				{ 60, LOW, c(62, 64, 98) },
				{ 300, LOW - 1, c(70, 72, 108) },
			}, 0.12)
			finish("yard", yard, { smooth = 60, of = "matt" }, 160)
			-- the side street at the crossing
			local side = Mesh.new()
			Carve.ribbon(side, {
				cf(19, 0, 0) * ang(0, -pi / 2, 0),
				cf(60, 0, 0) * ang(0, -pi / 2, 0),
				cf(140, 0, 0) * ang(0, -pi / 2, 0),
			}, {
				{ -11, WALK - 0.05, KERB },
				{ -10.9, -1.8, c(70, 72, 100) },
				{ -4, -1.6, c(146, 150, 186) },
				{ 4, -1.6, c(146, 150, 186) },
				{ 10.9, -1.8, c(70, 72, 100) },
				{ 11, WALK - 0.05, KERB },
			}, 0.1)
			Carve.dress(finish("side", side, { smooth = 60, uv = TILE, reflectance = 0.1 }), cobbles)
		end)
		for i, make in Houses.ALL do
			job(function()
				build("tall" .. i, make())
			end)
		end
		job(function()
			build("curtain", Houses.curtain())
			local h, room = Houses.supper()
			build("supper", h)
			finish("supperRoom", room, { smooth = 30 })
			finish("warm", Things.lamp(), nil)
		end)
		job(function()
			local all, one, some = Mesh.new(), Mesh.new(), Mesh.new()
			local h = Houses.ALL[1]()
			for i = 1, 9 do
				Houses.head(if i == 9 then one else all, Houses.shelf(i) * cf(0, 0, 1.5), i)
			end
			-- on other evenings only a few of them are at home
			for _, i in { 2, 4, 6, 7 } do
				Houses.head(some, Houses.shelf(i) * cf(0, 0, 1.5), i + 1)
			end
			for _, b in { all, one, some } do
				Carve.warp(b, h.warp)
			end
			finish("some", some, { smooth = 50 })
			finish("heads", all, { smooth = 50 })
			finish("head9", one, { smooth = 50 })
		end)
		for i = 1, 3 do
			job(function()
				local b, g = Houses.back(i * 7, ({ 46, 58, 52 })[i])
				finish("back" .. i, b, { smooth = 20, of = "matt" }, 220)
				finish("back" .. i .. "Lit", g, NEON, 220)
			end)
		end
		job(function()
			finish("wall", Things.wall(), { smooth = 40, of = "matt" })
			finish("tree", Things.tree(), { smooth = 60, of = "matt" })
			finish("arch", Things.arch(), { smooth = 40, of = "matt" }, 200)
		end)
		job(function()
			local b, lit, head, eye = Things.kiln()
			finish("kiln", b, { smooth = 40, of = "matt" }, 200)
			finish("kilnLit", lit, NEON, 200)
			finish("head", head, { smooth = 40, of = "matt" }, 200)
			finish("eye", eye, { material = Enum.Material.Neon, color = c(204, 140, 72) }, 200)
		end)
		job(function()
			local b, g = Things.lamp()
			finish("lamp", b)
			finish("lampLit", g, NEON)
			for i = 1, 2 do
				finish("line" .. i, Things.line(i))
			end
			finish("odd", Things.odd())
		end)
		job(function()
			local b, g = Things.bins()
			finish("bins", b, { smooth = 50 })
			finish("binsLit", g, { material = Enum.Material.Neon, color = c(150, 124, 66) })
			local p, l, h = Things.phone()
			finish("phone", p)
			finish("phoneLit", l, NEON)
			finish("handset", h, { smooth = 60 })
			finish("frame", Things.frame())
			finish("seat", Things.seat())
			finish("coat", Things.coat(), { smooth = 60 })
			local whole, peek = Things.curtain()
			finish("whole", whole, { smooth = 80 })
			finish("peek", peek, { smooth = 80 })
		end)
		job(function()
			for name, b in Things.stranger() do
				finish(name .. "He", b, if name == "eyes" then NEON else { smooth = 60 })
			end
		end)
		Types.all(jobs)
	end,
	layers = {
		{
			every = TILE,
			ahead = 420,
			behind = 190,
			slot = function(t)
				local o: Types.Options = { ground = true }
				t.put(kit.street, CFrame.identity, nil, nil, o)
				t.put(kit["walk" .. t.rng:NextInteger(1, 2)], CFrame.identity, nil, nil, o)
				if t.i % 3 ~= 1 then
					local s = if t.rng:NextNumber() < 0.5 then 1 else -1
					t.put(
						kit["puddle" .. t.rng:NextInteger(1, 3)],
						cf(s * 12.6, -1.79, 0) * ang(0, if s > 0 then 0 else pi, 0),
						nil,
						nil,
						o
					)
				end
			end,
		},
		{
			every = 40,
			ahead = 460,
			behind = 200,
			slot = function(t)
				t.put(kit.yard, cf(0, (t.i % 2) * 0.03, 0), nil, nil, { ground = true })
			end,
		},
		{
			-- the rows behind, both sides, two deep
			every = 62,
			ahead = 440,
			behind = 170,
			slot = function(t)
				for _, s in { -1, 1 } do
					for row = 0, 1 do
						local k = t.rng:NextInteger(1, 3)
						-- nobody stands in the side street
						local list = planAt(t.path, t.seed, t.s)
						local to = t.s - list.from - list.length * AT.crossing
						-- and beside the open stretch they are low, so that you can see who walks behind them
						local low = s > 0 and to > -0.18 * list.length and to < 48
						if not (s > 0 and to > -70 and to < 48) then
							local at = cf(s * (62 + row * 56), LOW, t.rng:NextNumber(-6, 6))
								* ang(0, if s > 0 then -pi / 2 else pi / 2, 0)
							local size = (0.82 + row * 0.55) * t.rng:NextNumber(0.9, 1.1) * (if low then 0.5 else 1)
							local o: Types.Options = { wide = 30 }
							if t.put(kit["back" .. k], at, size, nil, o) then
								t.put(kit["back" .. k .. "Lit"], at, size, nil, o)
							end
						end
					end
				end
			end,
		},
		{
			every = 20,
			ahead = 420,
			behind = 170,
			slot = function(t)
				for _, q in planAt(t.path, t.seed, t.s - 10).spots do
					if q.s >= t.s - 10 and q.s < t.s + 10 then
						place(t, q)
					end
				end
			end,
		},
	},
	statics = function()
		local folder = Instance.new("Folder")
		folder.Name = "Mist"
		for name, _ in Things.stranger() do
			local p = kit[name .. "He"]
			if p then
				local q = p:Clone()
				q.Size *= BIG
				q.CastShadow = false
				q.CFrame = cf(0, 9000, 0)
				q.Parent = folder
				stranger[if name == "arm" then "left" else name] = q
				if name == "arm" then
					local r = q:Clone()
					r.Parent = folder
					stranger.right = r
				end
			end
		end
		moon = Heaven.moon(folder, 330)
		local shine = moon and moon:FindFirstChildOfClass("BillboardGui")
		if shine then
			shine.Brightness = 2.6
		end
		for i = 1, 9 do
			local function ghost(size: Vector3): Part
				local p = Carve.part(folder, size, cf(0, 9000, 0), WHITE)
				p.Transparency = 1
				p.CastShadow = false
				return p
			end
			local part, streak = ghost(Vector3.one * 0.2), ghost(v3(4, 0.05, 20))
			local gui = Instance.new("BillboardGui")
			gui.LightInfluence = 0
			gui.Brightness = 1.4
			gui.MaxDistance = math.huge
			gui.Size = UDim2.fromScale(22, 22)
			gui.ResetOnSpawn = false
			gui.Adornee = part
			gui.Enabled = false
			gui.Parent = part
			local image = Instance.new("ImageLabel")
			image.BackgroundTransparency = 1
			image.Size = UDim2.fromScale(1, 1)
			image.Parent = gui
			local flat = Instance.new("SurfaceGui")
			flat.Face = Enum.NormalId.Top
			flat.LightInfluence = 0
			flat.Brightness = 1.2
			flat.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
			flat.CanvasSize = Vector2.new(256, 64)
			flat.ResetOnSpawn = false
			flat.Adornee = streak
			flat.Parent = streak
			local wet = Instance.new("ImageLabel")
			wet.BackgroundTransparency = 1
			wet.Size = UDim2.fromScale(1, 1)
			wet.Parent = flat
			glints[i] = { gui = gui, image = image, part = part, streak = streak, wet = wet }
		end
		task.spawn(function()
			local ball, streak = halo(false), halo(true)
			for _, g in glints do
				if ball then
					(g.image :: any).ImageContent = ball
				end
				if streak then
					(g.wet :: any).ImageContent = streak
				end
			end
		end)
		return { folder = folder, step = function() end }
	end,
}

return land
