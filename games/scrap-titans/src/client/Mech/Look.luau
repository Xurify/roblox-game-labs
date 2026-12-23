--!strict
-- Decides which sculpted parts dress each build block, and in which paint.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Cab = require(ReplicatedStorage.Shared.Sim.Cab)
local Defs = require(ReplicatedStorage.Shared.Defs)
local Art = require(script.Parent.Parent.Art)
local Parts = require(script.Parent.Parts)

export type Block = {
	x: number,
	y: number,
	z: number,
	id: string,
	mut: string?,
	paint: string?,
	big: number?, -- drawn this many times larger
	seat: Vector3?, -- where it really sits, in cells
}
export type Pod = {
	kind: string, -- open | chest | doors | cage
	scale: number, -- the pilot, against the machine
	seat: Vector3, -- hips, from the middle of the chest block
}
export type Scheme = {
	main: Color3,
	second: Color3,
	gun: Color3,
	eye: Color3,
	head: string,
	pod: Pod?, -- the cabin, for machines with a pilot
	knee: number?, -- -1 for a machine whose knees bend backwards, like a bird's
}
export type Piece = {
	key: number, -- index of the block in the list handed in
	name: string,
	cf: CFrame, -- from the block centre
	tint: Color3,
	scale: number,
	group: string, -- torso | hips | armL | armR | head | thigh | shin | foot | spin | hatch
	side: number,
	glow: boolean,
	shell: boolean, -- swapped for bare frame when badly damaged
}

type Extra = { scale: number?, group: string?, tint: Color3?, glow: boolean?, shell: boolean? }

local Look = {}
Look.PodBack = 0.1 -- the pilot sits a little behind the middle of the chest
Look.Kind = "chest" -- which cabin: open | chest | doors | cage
Look.Doors = 0 -- 0 shut, 1 open
Look.Hinge = Vector3.new(0, 4.0, -1.8) -- where the windscreen turns, from the middle of the chest
Look.Crown = 3.4 -- the top of the pilot's head, from the middle of the chest; the ceiling is at 3.9
Look.Glass = 0.86 -- clear enough to see who sits behind it
Look.PodSink = 0.36 -- how deep the pilot's hips sit under the top of the chest, in pilot units

-- Gives a machine an open cockpit where the others have a head. `k` is its size, 1 is a cell of 2 studs.
function Look.crew(scheme: Scheme, k: number): Scheme
	local s = Cab.pilot(k) / k
	if Look.Kind == "open" then
		scheme.pod = { kind = "open", scale = s, seat = Vector3.new(0, 1 - Look.PodSink * s, Look.PodBack) }
	else
		s = Cab.inside(k) / k
		scheme.pod = {
			kind = Look.Kind,
			scale = s,
			seat = if Look.Kind == "cage"
				then Vector3.new(0, 1 - 0.45 * s, 0)
				else Vector3.new(0, Look.Crown - 3 * s, 0.05),
		}
	end
	return scheme
end

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end
local GUN = rgb(98, 106, 120)
local LIGHTGUN = rgb(150, 158, 170)
local LAMP = rgb(255, 246, 222) -- work lamps, white like those of a truck: nothing on you may look like eyes
local WARM, AMBER = rgb(255, 214, 150), rgb(255, 150, 40) -- the light in your cabin, and the beacon on its roof

local KITS: { [string]: { Color3 | string } } = {
	Scrapper = { rgb(255, 190, 46), rgb(247, 235, 207), "A" },
	Climber = { rgb(255, 190, 46), rgb(247, 235, 207), "A" },
	Longshot = { rgb(48, 108, 222), Art.White, "B" },
	Bruiser = { Art.Red, rgb(214, 204, 184), "C" },
	Bulwark = { rgb(92, 150, 84), rgb(222, 214, 190), "C" },
	Skirmisher = { rgb(255, 140, 50), Art.White, "A" },
	Crawler = { rgb(150, 124, 84), rgb(212, 196, 160), "B" },
	Shellback = { rgb(70, 140, 130), rgb(214, 210, 190), "C" },
	Ironclad = { rgb(120, 120, 134), rgb(228, 190, 90), "C" },
	Stormcoil = { rgb(126, 84, 190), Art.White, "A" },
	Glider = { rgb(80, 190, 214), Art.White, "B" },
	Strider = { rgb(210, 96, 60), rgb(230, 220, 200), "B" },
}
local HEADS = { "A", "B", "C" }

-- side: "own" | "ally" | "foe" | "none"
function Look.scheme(name: string, side: string): Scheme
	local kit = KITS[name]
	local seed = 0
	for i = 1, #name do
		seed = (seed * 31 + string.byte(name, i)) % 9973
	end
	local head = if kit then kit[3] :: string else HEADS[seed % 3 + 1]
	if side == "foe" then
		return {
			main = rgb(226, 48, 40),
			second = rgb(74, 78, 92),
			gun = rgb(70, 72, 84),
			eye = rgb(255, 128, 20),
			head = head,
		}
	elseif side == "ally" then
		return { main = rgb(44, 104, 224), second = rgb(232, 230, 224), gun = GUN, eye = rgb(70, 230, 255), head = head }
	end
	local list = { "Scrapper", "Longshot", "Bulwark", "Skirmisher", "Shellback", "Stormcoil", "Glider", "Strider" }
	local k = kit or KITS[list[seed % #list + 1]]
	return { main = k[1] :: Color3, second = k[2] :: Color3, gun = GUN, eye = rgb(70, 230, 255), head = head }
end

-- The five machines of the climb, by the paint they come in: the ending of their sculpts, their second colour,
-- the light in their eyes, their legs ("" are your own) and where the head sits.
type Kin = {
	ending: string,
	coat: Color3, -- the paint, a little calmer than in the shop
	second: Color3,
	eye: Color3,
	legs: string,
	head: Vector3,
	hips: string, -- the plate over the hip, "" for none
	knee: number?,
}
local KIN: { [string]: Kin } = {
	cobalt = {
		ending = "Pot",
		coat = rgb(66, 108, 172),
		second = rgb(240, 240, 232),
		eye = rgb(255, 176, 60),
		legs = "P",
		head = Vector3.new(0, 3.3, 0),
		hips = "",
	},
	plum = {
		ending = "Fuse",
		coat = rgb(130, 92, 152),
		second = rgb(196, 190, 206),
		eye = rgb(214, 150, 255),
		legs = "F",
		head = Vector3.new(0, 3.0, 0),
		hips = "hipballF",
	},
	ember = {
		ending = "Stove",
		coat = rgb(222, 88, 48),
		second = rgb(92, 86, 94),
		eye = rgb(255, 190, 70),
		legs = "B",
		head = Vector3.new(0, 2.5, -1.2),
		hips = "",
	},
	mint = {
		ending = "Hawk",
		coat = rgb(92, 192, 160),
		second = rgb(247, 238, 214),
		eye = rgb(255, 226, 70),
		legs = "C",
		head = Vector3.new(0, 3.5, -0.7),
		hips = "",
		knee = -1,
	},
	gold = {
		ending = "King",
		coat = rgb(134, 74, 42), -- old, dark bronze: your yellow is the only bright gold in the valley
		second = rgb(66, 128, 106),
		eye = rgb(255, 120, 60),
		legs = "K",
		head = Vector3.new(0, 3.9, -0.2),
		hips = "hipballK",
	},
}
local PULL = 0.7 -- arms are drawn this much closer to the body than their colliders
-- The guns on your shoulders and back are drawn smaller than the one big arm, and the one on your back stands
-- beside your head instead of over it.
local MOUNT = 0.68

local MAIN: { [string]: boolean } = {
	intake = true,
	pauldron = true,
	crest = true,
	hipball = true,
	shin = true,
	forearm = true,
	guard = true,
	plate = true,
	bulwark = true,
	tread = true,
	fork = true,
	hover = true,
	booster = true,
	thruster = true,
	spine = true,
}
local DARKS: { [string]: boolean } = { frame = true, belly = true, core = true }
local WHITE = Color3.new(1, 1, 1)

local function k3(x: number, y: number, z: number): string
	return x .. "," .. y .. "," .. z
end

-- The Colossus wears the players' own armour, moulded several times larger. Every block shows a
-- girder; big plates hang on single blocks, so a plate comes off when its block is shot out.
-- {name, scale, x, y, z in studs from the boss origin, livery}; x is mirrored for the left side.
local CELL = 4
local PLATES: { [string]: { { any } } } = {
	["0,9,-1"] = { { "hatch", 4.7, 0, 35, -5, 2 } },
	["2,9,-1"] = { { "intake", 4.8, 9.4, 35, -4.6, 1 } },
	["0,7,-1"] = { { "belly", 4.4, 0, 25.6, -6.4, 3 } },
	["2,7,-1"] = { { "flank", 4.3, 8.6, 25.6, -5.4, 1 } },
	["0,6,-1"] = { { "skirt", 4.4, 0, 19.2, -4, 2 } },
	["0,11,0"] = { { "headC", 6, 0, 47.4, -1, 1 } },
	["0,12,-2"] = { { "eyeC", 6, 0, 47.4, -1.2, 4 } },
	["0,8,0"] = { { "eyeB", 5.4, 0, 34.8, -5, 4 } },
	["5,9,0"] = { { "pauldron", 5.2, 22, 38, 2, 1 } },
	["5,10,0"] = { { "crest", 4, 22, 46, 2, 2 } },
	["5,5,0"] = { { "forearm", 5, 22, 25, 2, 1 } },
	["2,4,0"] = { { "thigh", 4.2, 6, 21, 0, 2 } },
	["2,2,0"] = { { "shin", 4.4, 6, 12, 0, 1 } },
	["2,0,0"] = { { "foot", 4, 6, 1.6, 0, 2 } },
	["0,9,3"] = { { "spine", 4.4, 0, 37, 14, 2 } },
	["2,9,3"] = { { "thruster", 4.4, 8.6, 38, 14, 1 } },
	["2,8,3"] = { { "jet", 4.4, 8.6, 38, 14, 4 } },
}
local LIVERY = { rgb(206, 48, 40), rgb(232, 218, 188), rgb(92, 84, 98), rgb(255, 176, 60) }
local function colossus(b: Block, put: (string, CFrame?, any) -> ())
	local here = Vector3.new(b.x, b.y, b.z) * CELL
	local side = if b.x < 0 then -1 else 1
	if b.id == "boss_armor" then
		local limb = b.y < 5 or math.abs(b.x) > 4
		if b.z == 3 then
			put(
				if b.y == 12 then "bosscap" else "bossplate",
				nil,
				{ scale = 2, tint = LIVERY[if b.y == 12 then 2 else 1] }
			)
		elseif limb then
			local mx, mz = if b.y < 5 then 6 else 22, if b.y < 5 then 0 else 2
			local pull = Vector3.new(mx * side - here.X, 0, mz - here.Z) * 0.34
			put("bossgirder", CFrame.new(pull), { scale = 2, tint = LIVERY[3] })
		else
			put("bossplate", nil, { scale = 2, tint = LIVERY[3] })
		end
	end
	for _, p in PLATES[k3(math.abs(b.x), b.y, b.z)] or {} do
		local nudge = if p[1] == "jet" and side < 0 then -1.06 else 0 -- the jet has no left-hand twin
		local at = Vector3.new(p[3] * side + nudge, p[4], p[5]) - here
		put(p[1], CFrame.new(at), { scale = p[2], tint = LIVERY[p[6]], glow = p[6] == 4 })
	end
end

function Look.pieces(blocks: { any }, scheme: Scheme): { Piece }
	local at: { [string]: Block } = {}
	local cx, cy, cz = 0, 2, 0
	for _, b in blocks do
		at[k3(b.x, b.y, b.z)] = b
		if b.id == "cockpit" then
			cx, cy, cz = b.x, b.y, b.z
		end
	end
	local function has(x: number, y: number, z: number): boolean
		return at[k3(x, y, z)] ~= nil
	end
	-- An arm swings only when its sole tie to the body is the shoulder joint.
	local arm = { [1] = has(cx + 2, cy, cz), [-1] = has(cx - 2, cy, cz) }
	for _, b in blocks do
		local dx = b.x - cx
		if math.abs(dx) == 2 and not (b.y == cy and b.z == cz) and b.y >= cy - 1 then
			arm[math.sign(dx)] = false
		end
	end
	local heart = at[k3(cx, cy, cz)]
	local whole = if heart
			and heart.id == "cockpit"
			and scheme.pod == nil
			and heart.paint
		then KIN[heart.paint :: string]
		else nil -- a machine that is a character from head to toe
	scheme.knee = if whole then whole.knee else nil
	local out: { Piece } = {}
	for i, b in blocks do
		local kin = if b.paint then KIN[b.paint :: string] else nil
		local dx, dy, dz = b.x - cx, b.y - cy, b.z - cz
		local ax = math.abs(dx)
		local side = if dx < 0 then -1 else 1
		local def = Defs.get(b.id)
		local kind = if def then def.kind else "frame"
		local group = "torso"
		if ax >= 2 and dy >= -1 and arm[side] then
			group = if side > 0 then "armR" else "armL"
		elseif dy <= -2 then
			group = "hips"
		end
		local tintOver: Color3? = nil
		if b.mut or (b.paint and b.paint ~= "stock" and b.paint ~= "hazard") then
			tintOver = (Defs.look(b.id, b.mut :: string?, b.paint :: string?))
			-- A gun or a head takes the paint of the machine it came from.
			local coat = if b.mut then nil else Defs.paint(tostring(b.paint))
			if coat and (kind == "weapon" or kind == "cockpit") then
				tintOver = Defs.color(coat.color)
			end
			if kin and not b.mut then
				tintOver = kin.coat
			end
		end
		local big = b.big or 1
		-- What is worn on a shoulder or the back, seen from the block it belongs to.
		local worn = CFrame.identity
		if b.big and ax <= 1 and dy >= 1 and scheme.pod then
			big *= MOUNT
			if ax == 0 then
				worn = CFrame.new(0, 4.86 + 1.36 * big - (3.8 + 1.1 * (b.big :: number)), -1.7) -- down on the roof
			else
				worn = CFrame.new(1.1 * side, -0.4, if kind == "weapon" then 0 else -0.62 * (b.big :: number))
			end
		elseif b.big and ax == 0 and dz == 2 and scheme.pod then
			worn = CFrame.new(0, -0.8, -0.3) -- the pack hangs low, under the window
		elseif group ~= "torso" and ax >= 3 then
			worn = CFrame.new(-PULL * side, 0, 0)
		end
		if ax == 0 and dy >= 2 and b.big and scheme.pod then
			continue -- the second pair of guns is part of the first
		end
		local function put(name: string, cf: CFrame?, extra: Extra?)
			local e: Extra = extra or {}
			local file = if side < 0 and Parts.sided(name) then name .. "L" else name
			local tint = e.tint
				or (if tintOver and not DARKS[name] then tintOver else nil)
				or (if MAIN[name] then scheme.main elseif DARKS[name] then scheme.gun else scheme.second)
			table.insert(out, {
				key = i,
				name = file,
				cf = if cf == nil
					then worn
					elseif big == 1 then worn * cf
					else worn * CFrame.new(cf.Position * big) * cf.Rotation,
				tint = tint,
				scale = (e.scale or 1) * big,
				group = e.group or group,
				side = side,
				glow = e.glow == true,
				shell = e.shell == true,
			})
		end
		local BACK = CFrame.Angles(0, math.pi, 0)
		local pod = scheme.pod
		local hulled = whole ~= nil or pod ~= nil and (pod.kind == "chest" or pod.kind == "doors")
		if hulled and ax <= 1 and (dy == 0 or dy == -1) and (dz == 0 or dz == -1) and kind ~= "cockpit" then
			continue -- the hull is one piece
		end
		local light = if kin then kin.eye else scheme.eye
		-- the sculpt itself, and whatever else is drawn for it: metal, leather, light
		local function set(name: string, cf: CFrame?, extra: Extra?)
			put(name, cf, extra)
			for _, more in { "works", "soft", "glow" } do
				if Parts.has(name .. more) then
					local e: Extra = extra or {}
					put(name .. more, cf, {
						group = e.group,
						scale = e.scale,
						glow = more == "glow",
						tint = if more == "glow" then light else WHITE,
					})
				end
			end
		end
		if kind == "cockpit" and whole then
			local coat = tintOver or scheme.main
			set("body" .. whole.ending, nil, { tint = coat })
			local lift = CFrame.new(whole.head)
			set("head" .. whole.ending, lift, { group = "head", tint = coat })
			put("eye" .. whole.ending, lift, { group = "head", glow = true, tint = whole.eye })
		elseif kind == "cockpit" and hulled and pod then
			put("hull", nil, { tint = tintOver or scheme.main })
			put("hulltrim", nil, { tint = scheme.second })
			-- the side plates come in the colours of whoever they came from; the face stays your own
			local function coat(x: number, y: number, plain: Color3): Color3
				local p = at[k3(b.x + x, b.y + y, b.z - 1)]
				return if p and p.id == "plate" and p.paint then (Defs.look(p.id, nil, p.paint)) else plain
			end
			for _, s in { "", "L" } do
				local x = if s == "" then 1 else -1
				put("yoke" .. s, nil, { tint = scheme.main })
				put("sideplate" .. s, nil, { tint = coat(x, -1, scheme.second) })
			end
			put("keel", nil, { tint = scheme.second })
			put("hullworks", nil, { tint = WHITE })
			put("hullsoft", nil, { tint = WHITE })
			put("hullglow", nil, { glow = true, tint = LAMP })
			put("hullglass", nil, { tint = rgb(190, 226, 235) })
			put("canopy", nil, { group = "hatch", tint = WHITE })
			put("canopyglass", nil, { group = "hatch", tint = rgb(190, 226, 235) })
			if pod.kind == "doors" then
				local lean = CFrame.Angles(0.28, 0, 0)
				local wide = Look.Doors
				put(
					"doorup",
					CFrame.new(0, 1.55, -2.3) * lean * CFrame.Angles(wide * 1.75, 0, 0),
					{ tint = scheme.main }
				)
				put(
					"doorlow",
					CFrame.new(0, -0.95, -2.95) * lean * CFrame.Angles(-wide * 1.9, 0, 0),
					{ tint = scheme.main }
				)
			end
			-- No head: enemies have faces, you have a person.
			put("cabinglow", nil, { glow = true, tint = WARM })
			put("beaconglow", nil, { glow = true, tint = AMBER })
			put("nameplate", CFrame.new(0, 0.3, -2.98) * CFrame.Angles(0.28, 0, 0), { tint = scheme.second })
			put("nameplate", CFrame.new(0, 0.7, 1.96) * BACK, { scale = 0.86, tint = scheme.second })
		elseif kind == "cockpit" then
			put("core")
			put("reactor", nil, { glow = true, tint = scheme.eye })
			if pod and pod.kind == "cage" and not has(b.x, b.y + 1, b.z) then
				local sit = CFrame.new(pod.seat)
				put("cage", sit, { scale = pod.scale, tint = tintOver or scheme.main })
				put("cagetrim", sit, { scale = pod.scale, tint = rgb(92, 98, 112) })
				put("cagedark", sit, { scale = pod.scale, tint = Color3.new(1, 1, 1) })
				put("cageglass", sit, { scale = pod.scale, tint = rgb(190, 226, 235) })
				put("cageglow", sit, { scale = pod.scale, glow = true, tint = scheme.eye })
			elseif pod and not has(b.x, b.y + 1, b.z) then
				local sit = CFrame.new(pod.seat)
				put("pod", sit, { scale = pod.scale, tint = tintOver or scheme.main })
				put("podhoop", sit, { scale = pod.scale, tint = scheme.second })
				put("podglass", sit, { scale = pod.scale, tint = Color3.new(1, 1, 1) })
				put("podglow", sit, { scale = pod.scale, glow = true, tint = scheme.eye })
			elseif not has(b.x, b.y + 1, b.z) then
				local lift = CFrame.new(0, 1.85, -0.1)
				put("head" .. scheme.head, lift, { group = "head", tint = tintOver or scheme.main })
				put("eye" .. scheme.head, lift, { group = "head", glow = true, tint = scheme.eye })
				if scheme.head == "A" then
					put("headworks", lift, { group = "head", tint = WHITE })
				end
			end
		elseif b.paint == "hazard" and b.id == "frame" and ax <= 1 then
			put(
				if dy == 1 then "perchworks" else "saddleworks",
				if dy == 1 and pod then CFrame.new(0.7 * side, 0, 0) else nil,
				{ tint = WHITE }
			) -- where a part is bolted on
		elseif b.big and b.id == "frame" and ax <= 1 then
			set("breech", nil, { tint = if pod then scheme.main else nil })
		elseif kin and b.id == "frame" and ax == 3 and dz == 0 and dy <= 0 then
			local top = dy == 0
			-- on you, a torn arm keeps its shoulder and its gun; the forearm between them gets your own paint
			set(
				(if top then "pauldron" else "forearm") .. kin.ending,
				nil,
				{ shell = true, tint = if pod and not top then scheme.main else nil }
			)
			for _, more in { "works", "soft" } do
				local extra = (if top then "arm" else "cuff") .. kin.ending .. more
				if Parts.has(extra) then
					put(extra, nil, { tint = WHITE })
				end
			end
		elseif kind == "frame" or kind == "armor" then
			local size = if b.id == "bulwark" then 1.13 elseif b.id == "plate" then 1.06 else 1
			local front, back = has(b.x, b.y, b.z - 1), has(b.x, b.y, b.z + 1)
			local name = if b.id == "frame" then "guard" else b.id
			local cf: CFrame? = nil
			local solid = true
			if ax == 2 and dy == 0 and dz == 0 then
				name, solid, size = "joint", false, 1
			elseif ax == 3 and dy == 0 and dz == 0 then
				name = "pauldron"
			elseif ax == 3 and dy == -1 and dz == 0 and not has(b.x, b.y - 1, b.z) then
				name = "forearm"
			elseif dy == 1 and ax == 3 and dz == 0 then
				name, cf = "crest", CFrame.new(0, -0.3, 0)
			elseif ax <= 1 and dz < 0 and not front then
				if dy == 0 then
					name = if ax == 0 then "hatch" else "intake"
				elseif dy == -1 then
					name = if ax == 0 then "belly" else "flank"
				elseif dy == -2 then
					name = "skirt"
				end
			elseif ax <= 1 and dz > 0 and not back then
				if dy == 0 and dz == 1 then
					name = if ax == 0 then "spine" else "thruster"
				elseif dy == -1 and dz == 1 then
					name = if ax == 0 then "lumbar" else "kidney"
				elseif dy == 0 or dy == -1 then
					name = "rack"
				elseif dy == -2 then
					name, cf = "skirt", BACK
				end
			elseif ax <= 1 and dy == 1 then
				name = "collar"
			elseif dz == 0 and ax <= 1 then
				if dy == 0 then
					name = "trap"
				elseif dy == -1 then
					name, solid = "frame", false
				elseif dy == -2 and ax == 0 then
					name = "pelvis"
				end
			end
			if name == "thruster" then
				put("jet", CFrame.new(0.12 * (side - 1), 0, 0), { glow = true, tint = rgb(255, 150, 50) })
			elseif name == "spine" then
				put("stacktip", nil, { glow = true, tint = rgb(255, 120, 40) })
			end
			put(name, cf, { scale = size, shell = solid, tint = if name == "joint" then WHITE else nil })
			if name == "pauldron" then
				put("armworks", cf, { tint = WHITE })
			elseif name == "forearm" or name == "pelvis" then
				put(name .. "works", cf, { tint = WHITE })
			end
		elseif kind == "leg" then
			local legs = if whole then whole.legs else ""
			local second = if whole then whole.second else scheme.second
			local main = tintOver or scheme.main
			local hip = if whole then whole.hips else "hipball"
			if hip ~= "" then
				put(hip, nil, { shell = true, tint = main })
			end
			for _, bone in { "thigh", "shin", "foot" } do
				put(
					bone .. legs,
					nil,
					{ group = bone, shell = bone ~= "foot", tint = if bone == "shin" then main else second }
				)
				local works = bone .. legs .. "works"
				put(if Parts.has(works) then works else bone .. "works", nil, { group = bone, tint = WHITE })
			end
		elseif kind == "wheel" then
			if b.id == "tread" then
				put("tread")
				if not has(b.x, b.y, b.z - 1) then
					put("nose", CFrame.new(0, 0, -1), { tint = scheme.gun })
				end
				if not has(b.x, b.y, b.z + 1) then
					put(
						"nose",
						CFrame.new(0, 0, 1) * CFrame.new(0, 0, 0) * CFrame.Angles(0, math.pi, 0),
						{ tint = scheme.gun }
					)
				end
			else
				put("fork")
				put("wheel", CFrame.new(0.35 * side, -0.4, 0), { group = "spin" })
			end
		elseif kind == "hover" then
			put("hover")
			put("hoverglow", nil, { glow = true, tint = scheme.eye })
		elseif kind == "booster" then
			put("booster")
		elseif kind == "weapon" then
			local lift = CFrame.new(0, if dy == 1 then 0.25 elseif ax >= 3 then -0.1 else 0, 0)
			-- the king's rail gun is a cannon, and a big blaster is a pair of guns instead of a fist
			local name = b.id
			if b.big and name == "rail" and b.paint == "gold" then
				name = "railKing"
			elseif name == "blaster" and (b.big and b.big > 1.2 or ax <= 1 and b.big) then
				name = "twin"
			end
			local tint = tintOver or (if name == "blaster" then scheme.second else LIGHTGUN)
			if name == "blaster" and whole then
				name = "hand" .. whole.ending
				tint = if whole.ending == "Pot" then rgb(206, 74, 58) else whole.second
			end
			local spark = if name == "arc" then rgb(190, 140, 255) else rgb(90, 220, 255)
			if b.big and ax <= 1 then
				lift = CFrame.identity
			end
			put(name, lift, { tint = tint })
			if Parts.has(name .. "works") then
				put(name .. "works", lift, { tint = WHITE })
			end
			if Parts.has(name .. "glow") then
				put(
					name .. "glow",
					lift,
					{ glow = true, tint = if name == "railKing" then rgb(255, 170, 70) else spark }
				)
			end
			if b.big and ax == 0 and dy == 1 then
				put("mast", nil, { tint = WHITE })
			end
		elseif kind == "logic" then
			put(b.id)
		elseif kind == "joint" then
			put("bossjoint", nil, { scale = 2, tint = Color3.new(1, 1, 1) })
			put("bossring", nil, { scale = 2, glow = true, tint = rgb(255, 132, 36) })
		elseif kind == "core" then
			put("core", nil, { scale = 2.2, tint = rgb(120, 116, 124) })
			put("reactor", nil, { scale = 2.4, glow = true, tint = rgb(255, 150, 40) })
		elseif kind == "cannon" and b.y < 11 then
			put("bosscannon", nil, { scale = 2.05, tint = rgb(120, 108, 112) })
		end
		if string.sub(b.id, 1, 5) == "boss_" then
			colossus(b, put)
		end
	end
	return out
end

-- Two-bone leg: hip and ankle in, frames for thigh, shin and foot out. `look` is the knee direction.
local THIGH, SHIN, ANKLE = 3.3, 3.5, 0.92
Look.Ankle = ANKLE
Look.Reach = THIGH + SHIN - 0.05
function Look.leg(hip: Vector3, ankle: Vector3, look: Vector3, scale: number?, bend: number?): (CFrame, CFrame)
	local k = scale or 1
	local upper, lower = THIGH * k, SHIN * k
	local d = ankle - hip
	local len = math.clamp(d.Magnitude, 0.6 * k, upper + lower - 0.02)
	local dir = if d.Magnitude > 0.01 then d.Unit else -Vector3.yAxis
	local a = (upper * upper - lower * lower + len * len) / (2 * len)
	local h = math.sqrt(math.max(0, upper * upper - a * a))
	local out = look - dir * look:Dot(dir)
	out = if out.Magnitude > 0.01 then out.Unit else Vector3.zAxis
	local knee = hip + dir * a + out * h * (bend or 1)
	local foot = hip + dir * len
	local function frame(from: Vector3, to: Vector3): CFrame
		local up = (from - to).Unit
		local right = look:Cross(up)
		right = if right.Magnitude > 0.01 then right.Unit else Vector3.xAxis
		return CFrame.fromMatrix(from, right, up, right:Cross(up))
	end
	return frame(hip, knee), frame(knee, foot)
end

-- A still model for cards and menus, standing at the origin and facing -Z.
function Look.statue(blocks: { any }, scheme: Scheme, pose: number?): Model
	local model = Instance.new("Model")
	local minY, core = math.huge, Vector3.new(0, 4, 0)
	local cellSize = if blocks[1] and string.sub(blocks[1].id, 1, 5) == "boss_" then CELL else 2
	local legs = false
	for _, b in blocks do
		minY = math.min(minY, b.y)
		if b.id == "leg" then
			legs = true
		end
		if b.id == "cockpit" then
			core = Vector3.new(b.x, b.y, b.z) * 2
		end
	end
	local floor = minY * 2 - (if legs then 5.9 else 2.2)
	local base = CFrame.new(0, -floor, 0)
	local pod = scheme.pod
	if pod then
		model:SetAttribute("Seat", base * CFrame.new(core + pod.seat))
	end
	for _, p in Look.pieces(blocks, scheme) do
		local t = Parts.get(p.name)
		if t then
			local b = blocks[p.key]
			local cell = CFrame.new((b.seat or Vector3.new(b.x, b.y, b.z)) * cellSize)
			local cf = base * cell * p.cf
			if p.group == "thigh" or p.group == "shin" or p.group == "foot" then
				local hip = (base * cell).Position
				local stance = (pose or 0.7) * p.side
				local ankle = Vector3.new(hip.X + 0.7 * p.side, ANKLE, hip.Z - stance)
				local thigh, shin = Look.leg(hip, ankle, Vector3.new(0.12 * p.side, 0, -1).Unit, 1, scheme.knee)
				cf = if p.group == "thigh"
					then thigh
					elseif p.group == "shin" then shin
					else CFrame.new(ankle) * CFrame.Angles(0, -0.12 * p.side, 0)
			elseif p.group == "armL" or p.group == "armR" then
				local pivot = base * CFrame.new(core + Vector3.new(4 * p.side, 0, 0))
				cf = pivot * CFrame.Angles(if p.side > 0 then 0.35 else 0.1, 0, 0.05 * p.side) * pivot:ToObjectSpace(cf)
			end
			local part = t:Clone()
			part.Size = t.Size * p.scale
			part.Color = p.tint
			if p.glow then
				part.Material = Enum.Material.Neon
			elseif string.sub(p.name, -5) == "glass" then
				part.Transparency = Look.Glass
			end
			part.CFrame = cf * CFrame.new(((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * p.scale)
			part.Anchored = true
			part:SetAttribute("K", p.key)
			part:SetAttribute("Glow", p.glow == true)
			part.Parent = model
		end
	end
	return model
end

return Look
