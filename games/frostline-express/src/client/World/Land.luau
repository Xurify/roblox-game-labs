--!strict
-- Land: the frozen country sliding past. A ring of long chunks is recycled; the train itself never moves.
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Mesh = require(Kit.Mesh)
local P = require(script.Parent.Parent.Art.Palette)

local V = Vector3.new
local CF = CFrame.new
local ANG = CFrame.Angles

local LENGTH = 120
local AHEAD = 4 -- chunks in front of and behind the middle one
local HIDE = CFrame.new(0, -4000, 0)

type Chunk = { kind: string, parts: { BasePart }, base: { CFrame }, x: number, live: boolean, lights: { Light } }

local Land = { speed = 0, distance = 0, inTunnel = false, tunnelQueued = 0 }
local root = Instance.new("Folder")
root.Name = "FrostlineLand"
local T: { [string]: MeshPart } = {}
local pool: { Chunk } = {}
local line: { Chunk } = {} -- from nose side (-x) to tail side (+x)
local track: { BasePart } = {}
local range: { BasePart } = {}
local snow: { ParticleEmitter } = {}
local rng = Random.new(11)
local dirty = true
local lastSnowSpeed = -1
local lastSnowBlizzard = -1
local lastSnowEnabled: boolean? = nil

local function place(name: string, cf: CFrame, list: { BasePart }, scale: number?): BasePart?
	local t = T[name]
	if not t then
		return nil
	end
	local p = Mesh.place(t, cf, root, scale or 1)
	p.CastShadow = false
	table.insert(list, p)
	return p
end

local function pines(list: { BasePart }, side: number, count: number, near: number, far: number, x0: number, x1: number)
	for _ = 1, count do
		local d = near + (far - near) * rng:NextNumber() ^ 1.3
		local name = ({ "pineA", "pineB", "pineC" })[rng:NextInteger(1, 3)]
		local lift = math.clamp((d - 30) / 60, 0, 1) * 10 - 1
		place(
			name,
			CF(rng:NextNumber(x0, x1), lift, side * d) * ANG(0, rng:NextNumber(0, 6), 0),
			list,
			rng:NextNumber(0.75, 1.25)
		)
	end
end

local function grounds(list: { BasePart }, name: string)
	place(name, CF(0, 0, 75), list)
	place(name, CF(0, 0, -75) * ANG(0, math.pi, 0), list)
end
local function poles(list: { BasePart })
	for _, x in { -30, 30 } do
		place("pole", CF(x, 0, -19), list)
	end
end

local makers: { [string]: (list: { BasePart }, lights: { Light }) -> () } = {
	forest = function(list)
		grounds(list, "groundA")
		pines(list, 1, 15, 36, 92, -58, 58)
		pines(list, -1, 15, 27, 88, -58, 58)
		poles(list)
	end,
	hills = function(list)
		grounds(list, "groundB")
		pines(list, 1, 9, 38, 80, -58, 58)
		pines(list, -1, 9, 30, 90, -58, 58)
		place("cliff", CF(6, 0, -84), list, 1.1)
		poles(list)
	end,
	cliffs = function(list)
		grounds(list, "groundA")
		place("cliff", CF(-10, -4, -46), list, 1)
		place("cliff", CF(20, -4, 74) * ANG(0, math.pi, 0), list, 1.25)
		pines(list, 1, 8, 36, 56, -58, 58)
		pines(list, -1, 5, 24, 32, -58, 58)
	end,
	lake = function(list)
		grounds(list, "groundLake")
		for _, s in { -1, 1 } do
			local ice = Instance.new("Part")
			ice.Anchored = true
			ice.CanCollide = false
			ice.CanQuery = false
			ice.CanTouch = false
			ice.CastShadow = false
			ice.Material = Enum.Material.Ice
			ice.Color = Color3.fromRGB(74, 112, 176)
			ice.Reflectance = 0.18
			ice.Size = V(120, 0.4, 100)
			ice.CFrame = CF(0, -1.5, s * 90)
			ice.Parent = root
			table.insert(list, ice)
			pines(list, s, 7, 120, 145, -58, 58)
			pines(list, s, 3, 30, 38, -58, 58)
		end
		poles(list)
	end,
	village = function(list, lights)
		grounds(list, "groundA")
		place("cottageA", CF(-34, 2, -52) * ANG(0, math.pi + 0.2, 0), list)
		place("cottageB", CF(-8, 3, -62) * ANG(0, math.pi - 0.15, 0), list)
		place("chapel", CF(26, 4, -66) * ANG(0, math.pi, 0), list)
		place("cottageA", CF(48, 2, -46) * ANG(0, math.pi - 0.3, 0), list, 0.9)
		place("cottageB", CF(-30, 3, 62) * ANG(0, 0.2, 0), list)
		place("cottageA", CF(8, 3, 66) * ANG(0, -0.1, 0), list, 1.1)
		pines(list, -1, 9, 74, 96, -58, 58)
		pines(list, 1, 10, 60, 96, -58, 58)
		poles(list)
		for _, at in { V(-34, 7, -42), V(26, 9, -52), V(-8, 8, 52) } do
			local p = Instance.new("Part")
			p.Anchored = true
			p.CanCollide = false
			p.CanQuery = false
			p.CanTouch = false
			p.Transparency = 1
			p.Size = V(1, 1, 1)
			p.CFrame = CFrame.new(at)
			local l = Instance.new("PointLight")
			l.Color = P.Amber
			l.Range = 30
			l.Brightness = 1
			l.Parent = p
			p.Parent = root
			table.insert(list, p)
			table.insert(lights, l)
		end
	end,
	gorge = function(list)
		place("gorge", CF(0, 0, 0), list)
		place("trestle", CF(0, 0, 0), list)
		pines(list, 1, 4, 30, 80, -59, -48)
		pines(list, -1, 4, 30, 80, 48, 59)
	end,
	tunnel = function(list)
		grounds(list, "groundB")
		place("tunnel", CF(0, 0, 0), list)
		place("cliff", CF(0, 14, 40) * ANG(0, math.pi, 0), list, 1.3)
		place("cliff", CF(0, 14, -40), list, 1.3)
		place("portal", CF(-60, 0, 0), list)
		place("portal", CF(60, 0, 0) * ANG(0, math.pi, 0), list)
	end,
}

local function make(kind: string): Chunk
	local parts: { BasePart } = {}
	local lights: { Light } = {}
	makers[kind](parts, lights)
	local base = {}
	for i, p in parts do
		base[i] = p.CFrame
		p.CFrame = HIDE
	end
	return { kind = kind, parts = parts, base = base, x = 0, live = false, lights = lights }
end

local lastKind = ""
local function take(want: string?): Chunk
	local options: { Chunk } = {}
	for _, c in pool do
		if not c.live and (if want then c.kind == want else (c.kind ~= "tunnel" and c.kind ~= lastKind)) then
			table.insert(options, c)
		end
	end
	if #options == 0 then
		for _, c in pool do
			if not c.live and c.kind ~= "tunnel" then
				table.insert(options, c)
			end
		end
	end
	local pick = options[rng:NextInteger(1, #options)]
	pick.live = true
	lastKind = pick.kind
	return pick
end

local moveParts: { BasePart } = {}
local moveTo: { CFrame } = {}
local function move(c: Chunk, x: number?)
	for i, p in c.parts do
		table.insert(moveParts, p)
		table.insert(moveTo, if x then CF(x, 0, 0) * c.base[i] else HIDE)
	end
end

-- the depot opens on a composed view: village lights behind the engine, forest around
local FIRST = { "forest", "village", "forest", "hills", "forest", "cliffs", "forest", "lake", "hills" }
local function opening()
	for i = -AHEAD, AHEAD do
		local c = take(FIRST[i + AHEAD + 1])
		c.x = i * LENGTH + 16 -- keeps the telegraph pole behind the engine, off the title lettering
		table.insert(line, c)
	end
end

-- Back at the depot: whatever the last voyage left beside the train, a tunnel included, goes away.
function Land.home()
	if #line == 0 then
		return
	end
	table.clear(moveParts)
	table.clear(moveTo)
	for _, c in line do
		c.live = false
		move(c, nil)
	end
	Workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
	table.clear(line)
	Land.tunnelQueued = 0
	opening()
	dirty = true
	Land.step(0, 0, 0)
end

-- A platform must never stand inside a tunnel or its cliffs.
function Land.tunnelNear(): boolean
	for _, c in line do
		if c.kind == "tunnel" and math.abs(c.x) < 3 * LENGTH then
			return true
		end
	end
	return false
end

function Land.build(templates: { [string]: MeshPart })
	T = templates
	for i, kind in
		{
			"forest",
			"forest",
			"forest",
			"village",
			"cliffs",
			"hills",
			"lake",
			"gorge",
			"forest",
			"hills",
			"village",
			"cliffs",
			"tunnel",
			"tunnel",
			"tunnel",
		}
	do
		table.insert(pool, make(kind))
		if i % 2 == 0 then
			task.wait()
		end
	end
	opening()
	for i = -7, 7 do
		place("track", CF(i * 60, 0, 0), track)
	end
	for _, s in { -1, 1 } do
		place("peaks", CF(0, 0, s * 560) * ANG(0, if s > 0 then 0 else math.pi, 0), range, 1)
	end
	for _, r in range do
		r.CanQuery = false
	end
	for _, s in { -1, 1 } do
		local p = Instance.new("Part")
		p.Anchored = true
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Transparency = 1
		p.Size = V(230, 1, 52)
		p.CFrame = CF(-20, 40, s * 36)
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.EmissionDirection = Enum.NormalId.Bottom
		e.Rate = 190
		e.Lifetime = NumberRange.new(3.6, 5)
		e.Speed = NumberRange.new(8, 13)
		e.SpreadAngle = Vector2.new(14, 14)
		e.Size = NumberSequence.new(0.34)
		e.Color = ColorSequence.new(P.Snow)
		e.LightEmission = 0.25
		e.LightInfluence = 0.3
		e.Transparency = NumberSequence.new(0.1, 0.4)
		e.Parent = p
		p.Parent = root
		table.insert(snow, e)
	end
	dirty = true
	Land.step(0, 0, 0)
	root.Parent = Workspace
end

-- Two tunnel chunks join the line just ahead of the engine's visible range.
function Land.queueTunnel()
	Land.tunnelQueued = 3
end

-- Under cover of a blackout, slide the tunnel over the train so a scare never plays against open snow.
function Land.enclose(rear: number)
	for i = 0, 2 do
		local want = rear - i * LENGTH
		local tube: Chunk?, near: Chunk? = nil, nil
		for _, c in line do
			if c.kind == "tunnel" and (not tube or math.abs(c.x - want) < math.abs(tube.x - want)) then
				tube = c
			end
			if not near or math.abs(c.x - want) < math.abs(near.x - want) then
				near = c
			end
		end
		if tube and near and near.kind ~= "tunnel" then
			tube.x, near.x = near.x, tube.x
		end
	end
	table.sort(line, function(a: Chunk, b: Chunk)
		return a.x < b.x
	end)
	dirty = true
end

function Land.step(dt: number, speed: number, blizzard: number)
	Land.speed = speed
	local d = speed * dt
	if d ~= 0 or dirty then
		dirty = false
		Land.distance += d
		table.clear(moveParts)
		table.clear(moveTo)
		for _, c in line do
			c.x += d
		end
		local last = line[#line]
		if last and last.x > (AHEAD + 0.5) * LENGTH then
			table.remove(line, #line)
			last.live = false
			move(last, nil)
			local fresh
			if Land.tunnelQueued > 0 then
				Land.tunnelQueued -= 1
				fresh = take("tunnel")
			else
				fresh = take(nil)
			end
			fresh.x = line[1].x - LENGTH
			table.insert(line, 1, fresh)
		end
		Land.inTunnel = false
		for _, c in line do
			move(c, c.x)
			if c.kind == "tunnel" and math.abs(c.x) < 60 then
				Land.inTunnel = true
			end
		end
		for i, t in track do
			table.insert(moveParts, t)
			table.insert(moveTo, CF((i - 8) * 60 + Land.distance % 60, 0, 0))
		end
		for i, r in range do
			local s = if i == 1 then -1 else 1
			table.insert(moveParts, r)
			table.insert(
				moveTo,
				CF(math.sin(Land.distance * 0.00016) * 220, 0, s * 560) * ANG(0, if s > 0 then 0 else math.pi, 0)
			)
		end
		Workspace:BulkMoveTo(moveParts, moveTo, Enum.BulkMoveMode.FireCFrameChanged)
	end
	local snowEnabled = not Land.inTunnel
	local speedChanged = math.abs(speed - lastSnowSpeed) > 0.05
	local blizzardChanged = math.abs(blizzard - lastSnowBlizzard) > 0.005
	if speedChanged or blizzardChanged or snowEnabled ~= lastSnowEnabled then
		lastSnowSpeed = speed
		lastSnowBlizzard = blizzard
		lastSnowEnabled = snowEnabled
		local accel = V(speed * 1.3 + blizzard * 26, -2, 0)
		local rate = 190 + blizzard * 320
		for _, e in snow do
			e.Acceleration = accel
			e.Rate = rate
			e.Enabled = snowEnabled
		end
	end
end

return Land
