--!strict
-- Footprints. Everybody's own steps lie on the floor as cream shoe soles; the ones a doll is about to step on
-- glow red, brightest at its feet. The prints of your last run stay as faint chalk.
--   Prints.load()                         carve the sole (yields)
--   local p = Prints.new(parent, origin)  origin = the house's corner in the world
--   p.height = function(x, z): number     how high the floor is there (rugs); set it from the house
--   p.dark = true                         prints glow by themselves (night 4)
--   p:walk(owner, t, x, z, yaw, rim?)     call with every sample of a walk, t = seconds since that owner's doorstep.
--                                         Puts a print down every 1.75 studs. rim: a friend's shirt colour
--   p:feed(owner, list, rim?)             the same for a list { { t, x, z, yaw } }
--   p:step(times)                         times = { [owner] = { t1, t2, ... } }: where on that owner's walk each doll
--                                         is now (now - began - 15 k). Call every frame or every other one
--   p:round(owner, walk, path, upto)      prints near a hole in the floor move to where the dolls walk now: path[i] instead
--                                         of walk[i], as far as row `upto`. Call it every frame. p:again(owner): a new hole
--   p:nearest(x, z, reach): Print?        your nearest print, for setting the trap: { x, z, yaw, t, owner }
--   p:chalk(owner?)                       the walks so far become chalk (caught). Without an owner older chalk goes
--   p:trail(pts, colour?, glow?): { BasePart }     prints of nobody's walk now: { x, z } after { x, z }. Destroy them yourself
--   p:clear() / p:destroy()
local Mesh = require(script.Parent.Kit.Mesh)

local Prints = {}
Prints.__index = Prints
Prints.Apart = 1.75
Prints.Ahead = 3 -- seconds
local MOST = 760

local CREAM = Color3.fromRGB(232, 212, 170) -- lamps lift it to #F6E8C8
local RED, HOT = Color3.fromRGB(255, 52, 34), Color3.fromRGB(255, 84, 52)
local CHALK = Color3.fromRGB(172, 186, 222)
local v3, cf = Vector3.new, CFrame.new
local Mat = Enum.Material

export type Print = {
	x: number,
	z: number,
	yaw: number,
	t: number,
	owner: number,
	part: BasePart,
	lit: number,
	at: CFrame,
	first: { number }, -- x, z where you stepped
}
type Walk = { list: { Print }, left: boolean, x: number, z: number, rim: Color3?, done: number, row: number }
export type Prints = typeof(setmetatable(
	{} :: {
		folder: Folder,
		origin: Vector3,
		height: (number, number) -> number,
		dark: boolean,
		walks: { [number]: Walk },
		old: { BasePart },
		pool: { BasePart },
		lit: { [Print]: boolean },
		count: number,
	},
	Prints
))

local sole: MeshPart? = nil
function Prints.load()
	local b = Mesh.new()
	local rim = Color3.fromRGB(22, 26, 56)
	-- two flat pieces, ball and heel, each with a dark edge that keeps it readable on any floor. Toes at -z
	local function pad(cx: number, cz: number, w: number, d: number, toe: number, flat: number)
		local function ring(k: number, y: number, c: Color3): { number }
			local out = {}
			for i = 0, 17 do
				local a = i / 18 * 2 * math.pi
				local x, z = math.cos(a), math.max(math.sin(a), -flat)
				local wide = w / 2 * (1 - toe * z * 0.5) + k
				out[i + 1] = b:vert(v3(cx + x * wide, y, cz + z * (d / 2 + k)), c)
			end
			return out
		end
		local top, edge = ring(0, 0.03, Color3.new(1, 1, 1)), ring(0.005, 0.029, rim)
		local out, foot = ring(0.075, 0.022, rim), ring(0.085, 0, rim)
		local mid = b:vert(v3(cx, 0.03, cz), Color3.new(1, 1, 1))
		for i = 1, 18 do
			local j = i % 18 + 1
			b:tri(mid, top[j], top[i])
			b:quad(edge[i], edge[j], out[j], out[i])
			b:quad(out[i], out[j], foot[j], foot[i])
		end
	end
	pad(0, -0.3, 0.68, 1.16, 0.3, 1)
	pad(0, 0.6, 0.56, 0.62, -0.05, 0.45)
	sole = b:build({ smooth = 20, material = Mat.SmoothPlastic, name = "Print" })
end

function Prints.new(parent: Instance, origin: Vector3): Prints
	local folder = Instance.new("Folder")
	folder.Name = "Prints"
	folder.Parent = parent
	local self: Prints = setmetatable({
		folder = folder,
		origin = origin,
		height = function(_: number, _: number)
			return 0.02
		end,
		dark = false,
		walks = {},
		old = {},
		pool = {},
		lit = {},
		count = 0,
	}, Prints) :: any
	return self
end

local function take(self: Prints): BasePart?
	local p: BasePart? = table.remove(self.pool)
	if not p and self.count >= MOST then
		-- the oldest chalk goes first, then the oldest print of the longest walk
		p = table.remove(self.old, 1)
		if not p then
			local longest: Walk? = nil
			for _, w in self.walks do
				if not longest or #w.list > #longest.list then
					longest = w
				end
			end
			local gone = if longest then table.remove(longest.list, 1) else nil
			if gone then
				self.lit[gone] = nil
				p = gone.part
			end
		end
	end
	if not p then
		self.count += 1
		if sole then
			p = sole:Clone()
		else
			local plain = Instance.new("Part")
			plain.Size = v3(0.8, 0.03, 1.85)
			plain.TopSurface = Enum.SurfaceType.Smooth
			p = plain
		end
		local q = p :: BasePart
		q.Name = "Print"
		q.Anchored = true
		q.CanCollide, q.CanQuery, q.CanTouch, q.CastShadow = false, false, false, false
	end
	return p
end

local function plain(self: Prints, p: Print)
	p.part.CFrame = p.at
	p.part.Material = if self.dark then Mat.Neon else Mat.SmoothPlastic
	p.part.Color = if self.dark then CREAM:Lerp(Color3.new(), 0.45) else CREAM
end

local function away(self: Prints, part: BasePart)
	for _, c in part:GetChildren() do
		c:Destroy()
	end
	part.Parent = nil
	table.insert(self.pool, part)
end

function Prints.walk(self: Prints, owner: number, t: number, x: number, z: number, _yaw: number, rim: Color3?)
	local w = self.walks[owner]
	if not w then
		w = { list = {}, left = false, x = x, z = z, rim = rim, done = -1, row = 1 }
		self.walks[owner] = w
		return
	end
	local lx, lz = w.x, w.z
	local dx, dz = x - lx, z - lz
	local d = math.sqrt(dx * dx + dz * dz)
	if d < Prints.Apart then
		return
	end
	-- a jump (somebody was put somewhere else) leaves no trail
	w.x, w.z = x, z
	if d > 14 then
		return
	end
	local dir = math.atan2(-dx, -dz)
	local steps = math.floor(d / Prints.Apart)
	for i = 1, steps do
		local part = take(self)
		if not part then
			return
		end
		w.left = not w.left
		local k = i / steps
		local at = cf(lx + dx * k, 0, lz + dz * k) * CFrame.Angles(0, dir, 0) * cf(if w.left then -0.52 else 0.52, 0, 0)
		local px, pz = at.X, at.Z
		local pose = cf(self.origin + v3(px, self.height(px, pz) + 0.02, pz))
			* CFrame.Angles(0, dir + (if w.left then 0.1 else -0.1), 0)
		local p: Print = {
			x = px,
			z = pz,
			yaw = dir,
			t = t,
			owner = owner,
			part = part,
			lit = 0,
			at = pose,
			first = { px, pz },
		}
		part.Transparency = 0
		plain(self, p)
		if w.rim then
			local r = part:Clone()
			r:ClearAllChildren()
			r.Size *= v3(1.3, 1, 1.16)
			r.CFrame = pose * cf(0, -0.012, 0)
			r.Color = w.rim
			r.Material = Mat.Neon
			r.Parent = part
		end
		part.Parent = self.folder
		table.insert(w.list, p)
	end
end

function Prints.trail(self: Prints, pts: { { number } }, colour: Color3?, glow: boolean?): { BasePart }
	local out: { BasePart } = {}
	local mould = sole
	if not mould then
		return out
	end
	local travelled, left = 0, false
	for i = 2, #pts do
		local a, b = pts[i - 1], pts[i]
		local dx, dz = b[1] - a[1], b[2] - a[2]
		travelled += math.sqrt(dx * dx + dz * dz)
		if travelled < Prints.Apart then
			continue
		end
		travelled -= Prints.Apart
		left = not left
		local dir = math.atan2(-dx, -dz)
		local at = cf(b[1], 0, b[2]) * CFrame.Angles(0, dir, 0) * cf(if left then -0.52 else 0.52, 0, 0)
		local p = mould:Clone()
		p.Name = "Print"
		p.Anchored = true
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		p.Color = colour or (if glow then Color3.fromRGB(255, 214, 120) else CREAM)
		p.Material = if glow then Mat.Neon else Mat.SmoothPlastic
		p.CFrame = cf(self.origin + v3(at.X, self.height(at.X, at.Z) + 0.02, at.Z))
			* CFrame.Angles(0, dir + (if left then 0.1 else -0.1), 0)
		p.Parent = self.folder
		table.insert(out, p)
	end
	return out
end

function Prints.feed(self: Prints, owner: number, list: { { number } }, rim: Color3?)
	for _, r in list do
		self:walk(owner, r[1], r[2], r[3], r[4] or 0, rim)
	end
end

function Prints.step(self: Prints, times: { [number]: { number } })
	local want: { [Print]: number } = {}
	for owner, dolls in times do
		local w = self.walks[owner]
		if not w then
			continue
		end
		local list = w.list
		for _, t in dolls do
			-- first print after t
			local lo, hi = 1, #list + 1
			while lo < hi do
				local m = (lo + hi) // 2
				if list[m].t < t then
					lo = m + 1
				else
					hi = m
				end
			end
			for i = lo, #list do
				local p = list[i]
				local k = 1 - (p.t - t) / Prints.Ahead
				if k <= 0 then
					break
				end
				want[p] = math.max(want[p] or 0, math.ceil(k * 8) / 8)
			end
		end
	end
	for p in self.lit do
		if not want[p] then
			self.lit[p] = nil
			p.lit = 0
			plain(self, p)
		end
	end
	for p, k in want do
		if p.lit ~= k then
			p.lit = k
			self.lit[p] = true
			p.part.Material = Mat.Neon
			-- far ones are a deep red, the next ones to be stepped on almost orange
			p.part.Color = RED:Lerp(Color3.new(), 0.62 * (1 - k)):Lerp(HOT, math.max(0, k - 0.6) * 1.2)
			p.part.CFrame = p.at * cf(0, 0.05 * k, 0)
		end
	end
end

function Prints.again(self: Prints, owner: number)
	local w = self.walks[owner]
	if w then
		w.done, w.row = -1, 1
	end
end

function Prints.round(self: Prints, owner: number, walk: { { number } }, path: { { number } }, upto: number)
	local w = self.walks[owner]
	local last = walk[upto]
	if not w or not last then
		return
	end
	-- done: the time of the last print that was looked at (old prints may leave the front of the list)
	local list = w.list
	if #list == 0 or list[#list].t <= w.done then
		return
	end
	local i = #list
	while i > 1 and list[i - 1].t > w.done do
		i -= 1
	end
	while i <= #list and list[i].t <= last[1] do
		local p = list[i]
		w.done = p.t
		while w.row < upto and walk[w.row + 1][1] <= p.t do
			w.row += 1
		end
		local a, b = walk[w.row], path[w.row]
		local x, z = p.first[1] + b[2] - a[2], p.first[2] + b[3] - a[3]
		if math.abs(x - p.x) + math.abs(z - p.z) > 0.02 then
			p.x, p.z = x, z
			p.at = cf(self.origin + v3(x, self.height(x, z) + 0.02, z)) * p.at.Rotation
			local rim = p.part:FindFirstChildOfClass("MeshPart") or p.part:FindFirstChildOfClass("Part")
			if rim and rim:IsA("BasePart") then
				rim.CFrame = p.at * cf(0, -0.012, 0)
			end
			if self.lit[p] then
				p.lit = -1 -- lit again in its new place
			else
				plain(self, p)
			end
		end
		i += 1
	end
end

function Prints.nearest(self: Prints, x: number, z: number, reach: number, owner: number?): Print?
	local best: Print?, near = nil, reach
	for who, w in self.walks do
		if owner and who ~= owner then
			continue
		end
		for _, p in w.list do
			local d = math.sqrt((p.x - x) ^ 2 + (p.z - z) ^ 2)
			if d < near then
				best, near = p, d
			end
		end
	end
	return best
end

function Prints.chalk(self: Prints, owner: number?)
	if not owner then
		for _, p in self.old do
			away(self, p)
		end
		self.old = {}
	end
	for who, w in self.walks do
		if owner and who ~= owner then
			continue
		end
		for _, p in w.list do
			p.part:ClearAllChildren()
			p.part.CFrame = p.at * cf(0, -0.012, 0)
			p.part.Material = Mat.SmoothPlastic
			p.part.Color = CHALK
			p.part.Transparency = 0.78
			self.lit[p] = nil
			table.insert(self.old, p.part)
		end
		self.walks[who] = nil
	end
end

function Prints.clear(self: Prints)
	self:chalk()
	for _, p in self.old do
		away(self, p)
	end
	self.old = {}
end

function Prints.destroy(self: Prints)
	self.folder:Destroy()
	for _, p in self.pool do
		p:Destroy()
	end
	self.walks, self.old, self.pool, self.lit = {}, {}, {}, {}
end

Prints.cream, Prints.red = CREAM, RED
return Prints
