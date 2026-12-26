--!strict
--!native
--[[ Craft: one place = a handful of meshes, one for each surface. You carve pieces into it, light them with painted lamps, and
get finished parts. Nothing here knows the game.
  local s = Craft.set()
  s:put("wood", function(b) b:box(...) end, at, { low = 0.8 })   a piece, shaded on its own, then added
  s:lamp(at, 12, WARM, 1)       light that is painted on everything around it (costs nothing while playing)
  s:warp(fn)                    makes what has been carved so far crooked
  s:build("Name") -> { [surface]: MeshPart }  slowly, a few thousandths of a second in each frame
The surface "inner" is for rooms behind windows: it shines by itself, so a room looks warm in any weather. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Client = script.Parent.Parent.Parent
local Walls = require(ReplicatedStorage.Shared.Sim.Walls)
local Mesh = require(Client.Kit.Mesh)
local Pace = require(Client.Kit.Pace)
local Carve = require(Client.Road.Kit.Carve)
local Weave = require(Client.Road.Kit.Weave)
local Brush = require(Client.Kit.Brush)

local Craft = {}
Craft.__index = Craft

export type B = Mesh.Builder
type Lamp = { at: Vector3, r: number, col: Color3, k: number }
export type Set = typeof(setmetatable(
	{} :: {
		list: { [string]: { B } },
		lamps: { Lamp },
		order: { string },
		posts: { Vector3 },
		panes: { { any } }, -- { frame, wide, high } of every window: one of them lights up when the bus has gone
		near: { Vector3 }?, -- the box that lamps with shadows reach: what is in it gets its own meshes
	},
	Craft
))

local Mat = Enum.Material
local MATS: { [string]: Mesh.BuildOptions } = {
	wood = { of = "wood", uv = 6, smooth = 32 },
	boards = { of = "boards", uv = 7, smooth = 32 },
	plain = { of = "plain", smooth = 38 },
	soft = { of = "plain", smooth = 80 },
	-- wool and feathers: takes no shine. Plastic made a scarf look like a balloon
	felt = { of = "wool", uv = 3, smooth = 80 },
	stone = { of = "stone", uv = 9, smooth = 34 },
	cobble = { of = "cobble", uv = 8, smooth = 40 },
	brick = { of = "brick", uv = 9, smooth = 30 },
	plaster = { of = "matt", uv = 10, smooth = 34 },
	metal = { of = "metal", uv = 6, smooth = 40 },
	leaf = { of = "leaf", smooth = 70 },
	turf = { of = "leaf", smooth = 70, uv = Weave.FIELD },
	glow = { material = Mat.Neon, smooth = 40 },
	inner = { material = Mat.Neon, smooth = 40 },
	glass = { of = "sweet", smooth = 20, reflectance = 0.12 },
	water = { of = "sweet", smooth = 60, reflectance = 0.25 },
}
local MOST = 14000 -- triangles in one mesh; the engine refused 17,000 ("Normal count above limit")
-- what gets light edges, a cool foot and strokes (Kit/Brush): what stands and is made by hand
local PAINTED = { wood = true, boards = true, plain = true, stone = true, brick = true, plaster = true, metal = true }
local LEAVES = 9000 -- every corner of a leaf looks its own way: 14,000 of them were refused, and all green was missing

-- ---------------------------------------------------------------- not too much in one frame
Craft.rest = Pace.rest

-- A builder that does not waste triangles: an edge you cannot see (thin bars, slats, pickets) is not rounded
local BOX = Mesh.box
local function lean(self: B, size: Vector3, bevel: number, at: CFrame?, col: Color3?)
	local thin = math.min(size.X, size.Y, size.Z)
	BOX(self, size, if thin < 0.34 or bevel < 0.09 then math.min(bevel, 0.05) else bevel, at, col)
end
function Craft.new(): B
	local b = Mesh.new();
	(b :: any).box = lean
	return b
end

function Craft.set(): Set
	return setmetatable({ list = {}, lamps = {}, order = {}, posts = {}, panes = {} }, Craft)
end

-- the builder of a surface, for carving straight into it
function Craft.on(self: Set, key: string): B
	local l = self.list[key]
	if not l then
		l = { Craft.new() }
		self.list[key] = l
		table.insert(self.order, key)
	end
	return l[1]
end

function Craft.put(self: Set, key: string, make: (B) -> (), at: CFrame?, shade: Mesh.Shade?)
	Craft.rest()
	local b = Craft.new()
	make(b)
	local o: Mesh.Shade = if shade then table.clone(shade) else { low = 0.86, high = 1.04, under = 0.22 }
	o.grain = math.min(o.grain or 0, 0.015) -- speckles are noise, the brush does the rest
	b:shade(o)
	self:on(key):add(b, at)
end

-- adds a finished piece as it is
function Craft.lay(self: Set, key: string, b: B, at: CFrame?, tint: Color3?)
	Craft.rest()
	self:on(key):add(b, at, tint)
end

function Craft.lamp(self: Set, at: Vector3, r: number, col: Color3, k: number?)
	table.insert(self.lamps, { at = at, r = r, col = col, k = k or 1 })
end

-- moves everything carved after `from` (nil = everything). marks = Craft.mark(set)
function Craft.mark(self: Set): { [B]: number }
	local m: { [B]: number } = {}
	for _, l in self.list do
		for _, b in l do
			m[b] = #b.p
		end
	end
	return m
end
function Craft.warp(self: Set, fn: (Vector3) -> Vector3, from: { [B]: number }?)
	for _, l in self.list do
		for _, b in l do
			for i = (if from then (from[b] or 0) else 0) + 1, #b.p do
				b.p[i] = fn(b.p[i])
			end
			Craft.rest()
		end
	end
	for _, q in if from then {} else self.panes do
		q[1] = CFrame.new(fn(q[1].Position)) * q[1].Rotation
	end
end

local function normals(b: B): { Vector3 }
	local n = table.create(#b.p, Vector3.zero)
	for i = 1, #b.f, 3 do
		local x, y, z = b.f[i], b.f[i + 1], b.f[i + 2]
		local v = (b.p[y] - b.p[x]):Cross(b.p[z] - b.p[x])
		if v.Magnitude > 1e-6 then
			n[x] += v
			n[y] += v
			n[z] += v
		end
	end
	return n
end

-- how a colour looks when it shines by itself: Neon makes every colour louder
function Craft.self(col: Color3, k: number): Color3
	local g = col.R * 0.3 + col.G * 0.55 + col.B * 0.15
	return Color3.new(
		math.clamp((g + (col.R - g) * 0.72) * k, 0, 1),
		math.clamp((g + (col.G - g) * 0.72) * k, 0, 1),
		math.clamp((g + (col.B - g) * 0.72) * k, 0, 1)
	)
end

local function shine(b: B, lamps: { Lamp }, own: boolean)
	local n = if #lamps > 0 then normals(b) else nil
	for i, p in b.p do
		local col = b.c[i]
		local r, g, l = 0, 0, 0
		if n then
			local dir = n[i]
			if dir.Magnitude > 1e-6 then
				dir = dir.Unit
			end
			for _, lamp in lamps do
				local d = lamp.at - p
				local m = d.Magnitude
				if m < lamp.r then
					local f = (1 - m / lamp.r) ^ 1.5 * lamp.k
					if m > 0.4 then
						f *= math.clamp(dir:Dot(d / m) * 0.7 + 0.4, 0.05, 1)
					end
					r += lamp.col.R * f
					g += lamp.col.G * f
					l += lamp.col.B * f
				end
			end
		end
		if own then
			-- a room: dim by itself, as bright as its lamp makes it
			col = Color3.new(
				math.clamp(col.R * (0.34 + r), 0, 1),
				math.clamp(col.G * (0.27 + g), 0, 1),
				math.clamp(col.B * (0.27 + l), 0, 1)
			)
			b.c[i] = Craft.self(col, 0.72)
		elseif r + g + l > 0 then
			b.c[i] = Color3.new(
				math.clamp(col.R * (1 + r) + r * 0.1, 0, 1),
				math.clamp(col.G * (1 + g) + g * 0.08, 0, 1),
				math.clamp(col.B * (1 + l) + l * 0.05, 0, 1)
			)
		end
		if i % 400 == 0 then
			Craft.rest()
		end
	end
end

-- cuts a builder that has too many triangles for one mesh
local function split(b: B, most: number): { B }
	if #b.f <= most * 3 then
		return { b }
	end
	local out = {}
	local n = math.ceil(#b.f / 3 / most)
	local each = math.ceil(#b.f / 3 / n) * 3
	for from = 1, #b.f, each do
		local part = Mesh.new()
		local map: { [number]: number } = {}
		for i = from, math.min(from + each - 1, #b.f) do
			local v = b.f[i]
			local id = map[v]
			if not id then
				id = part:vert(b.p[v], b.c[v])
				map[v] = id
			end
			table.insert(part.f, id)
		end
		table.insert(out, part)
		Craft.rest()
	end
	return out
end

--[[ A lamp with shadows draws every mesh that reaches into its light six times, all of it, also the far end of the hall.
So what stands within reach (lo to hi) becomes meshes of its own. Cut only between whole boards and boxes: no seam anywhere. ]]
local function reach(b: B, lo: Vector3, hi: Vector3): { B }
	local n = #b.p
	local up = table.create(n, 0) -- the board each corner belongs to
	for i = 1, n do
		up[i] = i
	end
	local function root(i: number): number
		while up[i] ~= i do
			up[i] = up[up[i]]
			i = up[i]
		end
		return i
	end
	for i = 1, #b.f, 3 do
		local x = root(b.f[i])
		up[root(b.f[i + 1])] = x
		up[root(b.f[i + 2])] = x
		if i % 900 == 1 then
			Craft.rest()
		end
	end
	local from: { [number]: Vector3 }, to: { [number]: Vector3 } = {}, {}
	for i, p in b.p do
		local r = root(i)
		from[r] = if from[r] then from[r]:Min(p) else p
		to[r] = if to[r] then to[r]:Max(p) else p
		if i % 900 == 0 then
			Craft.rest()
		end
	end
	local out = { Mesh.new(), Mesh.new() }
	local map: { [number]: number } = {}
	for i = 1, #b.f do
		local v = b.f[i]
		local r = root(v)
		local a, z = from[r], to[r]
		local near = a.X < hi.X and z.X > lo.X and a.Y < hi.Y and z.Y > lo.Y and a.Z < hi.Z and z.Z > lo.Z
		local part = out[if near then 1 else 2]
		local id = map[v]
		if not id then
			id = part:vert(b.p[v], b.c[v])
			map[v] = id
		end
		table.insert(part.f, id)
		if i % 900 == 0 then
			Craft.rest()
		end
	end
	return out
end

--[[ The evening sun shines straight at every house. Pale paint would burn out and look like yellow light everywhere, so no
colour here is lighter than CEIL: the light is a guest, not the paint. ]]
Craft.TONE, Craft.CEIL = 0.88, 0.7
local function tone(b: B)
	local ceil, k = Craft.CEIL, Craft.TONE
	for i, col in b.c do
		local r, g, l = col.R * k, col.G * k, col.B * k
		local top = math.max(r, g, l)
		if top > ceil * 0.8 then
			-- soft shoulder
			local over = top - ceil * 0.8
			local q = (ceil * 0.8 + over * (ceil * 0.2) / (over + ceil * 0.2)) / top
			r, g, l = r * q, g * q, l * q
		end
		b.c[i] = Color3.new(r, g, l)
	end
end

-- what people walk through without noticing: the ground, grass, light and air
local AIR = { turf = true, glow = true, glass = true, inner = true, water = true }
-- marks on a floor of squares where the carved things stand, between knee and head
function Craft.solid(self: Set, g: Walls.Walls, floor: number, knee: number, head: number)
	for key, l in self.list do
		if not AIR[key] then
			-- grass is painted with the leaves: only what reaches the hip is a bush
			g:mark(l[1].p, l[1].f, floor + (if key == "leaf" then 1.9 else knee), floor + head, Craft.rest)
		end
	end
end

export type Made = { parts: { MeshPart }, triangles: number, count: string, posts: { Vector3 } }
function Craft.build(self: Set, name: string): Made
	local out: Made = { parts = {}, triangles = 0, count = "", posts = self.posts }
	local jobs: { () -> () } = {}
	local made: { [number]: MeshPart } = {}
	local slots = 0
	for _, key in self.order do
		local whole = self.list[key][1]
		out.count ..= string.format("%s %.1fk  ", key, #whole.f / 3000)
		if PAINTED[key] then
			Brush.paint(whole)
		end
		-- the lawn goes on beside the road, where nothing is dimmed: a line would show
		if key ~= "glow" and key ~= "glass" and key ~= "inner" and key ~= "turf" then
			tone(whole)
		end
		if key ~= "glow" and key ~= "glass" and key ~= "water" then
			shine(whole, self.lamps, key == "inner")
		end
		Craft.rest()
		local pieces: { B } = {}
		for _, half in if self.near then reach(whole, self.near[1], self.near[2]) else { whole } do
			for _, b in split(half, if key == "leaf" then LEAVES else MOST) do
				table.insert(pieces, b)
			end
		end
		for i, b in pieces do
			if #b.f == 0 then
				continue
			end
			slots += 1
			local slot = slots
			table.insert(jobs, function()
				local o = table.clone(MATS[key] or MATS.plain)
				o.name = name .. "_" .. key .. i
				local part = b:build(o)
				if not part then
					return
				end
				part.CFrame = CFrame.new(part:GetAttribute("Offset") :: Vector3)
				out.triangles += #b.f / 3
				if key == "turf" then
					Carve.dress(part, Weave.meadow())
				elseif key == "glass" then
					part.Transparency = 0.8
					part.CastShadow = false
				elseif key == "water" then
					part.Transparency = 0.25
					part.CastShadow = false
				elseif key == "glow" or key == "inner" then
					part.CastShadow = false
					part:SetAttribute("Glow", true)
				end
				made[slot] = part
			end)
			Craft.rest()
		end
	end
	Craft.together(jobs)
	for i = 1, slots do
		if made[i] then
			table.insert(out.parts, made[i])
		end
	end
	return out
end

-- Several at once: while the engine bakes one piece, the next is already being made. Comes back when all are done
function Craft.together(jobs: { () -> () })
	local left = #jobs
	local wrong: string? = nil
	for _, job in jobs do
		task.spawn(function()
			local ok, why = pcall(job)
			if not ok then
				wrong = tostring(why)
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	if wrong then
		error(wrong, 0)
	end
end

-- a single thing that moves by itself: its origin is its hinge
-- first: before all that waits in the queue, because somebody is looking at the place where it belongs
function Craft.piece(name: string, key: string, make: (B) -> (), shade: Mesh.Shade?, first: boolean?): MeshPart?
	Craft.rest()
	local b = Craft.new()
	make(b)
	if key ~= "glow" then
		b:shade(shade or { low = 0.86, high = 1.04, under = 0.22, grain = 0.06 })
		tone(b)
	end
	local o = table.clone(MATS[key] or MATS.plain)
	o.name = name
	o.priority = if first then 1 else nil
	local part = b:build(o)
	if part and key == "glow" then
		part.CastShadow = false
		part:SetAttribute("Glow", true)
	end
	return part
end

-- ---------------------------------------------------------------- colours
function Craft.vary(col: Color3, k: number): Color3
	return Color3.new(math.clamp(col.R * k, 0, 1), math.clamp(col.G * k, 0, 1), math.clamp(col.B * k, 0, 1))
end

return Craft
