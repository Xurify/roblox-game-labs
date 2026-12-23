--!strict
-- Set walls are only painted flats: hit one with a mallet and it goes over on whoever is behind it.
-- The server owns the push, the landing and who was under it; clients draw it from the wall's attributes.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local Fall = require(ReplicatedStorage.Shared.Sim.Fall)

local Timber = {}
local CFG = Config.Timber
local V3, CF = Vector3.new, CFrame.new

export type Wall = { part: BasePart, home: CFrame, half: number, height: number, card: boolean }
-- one push and everything it takes with it
export type Chain = { by: any, count: number, open: number, struck: { [any]: boolean } }
export type Drop = {
	wall: Wall,
	side: number,
	by: any,
	at: number,
	cfg: Fall.Cfg,
	chain: Chain,
	link: number,
	nexts: { { wall: Wall, side: number, at: number } },
	landed: boolean,
	rising: boolean,
}

local walls: { Wall } = {}
local drops: { [Wall]: Drop } = {}
local ajar: { [Wall]: boolean } = {} -- upright again, but somebody is standing in it

function Timber.init()
	for _, inst in CollectionService:GetTagged("SetProp") do
		local kind = inst:GetAttribute("Kind")
		if inst:IsA("BasePart") and type(kind) == "string" and CFG.Kinds[kind] then
			inst:SetAttribute("Home", inst.CFrame)
			table.insert(walls, {
				part = inst,
				home = inst.CFrame * CF(0, -inst.Size.Y / 2, 0),
				half = inst.Size.X / 2,
				height = inst.Size.Y,
				card = kind == "Count",
			})
		end
	end
end

function Timber.cards(): { Instance }
	local out: { Instance } = {}
	for _, w in walls do
		if w.card then
			table.insert(out, w.part)
		end
	end
	return out
end

-- The wall a mallet at `origin` reaches: the one in front of `target`, or the nearest one faced when there is none.
function Timber.find(origin: Vector3, forward: Vector3, target: Vector3?, cardsOnly: boolean?): (Wall?, number)
	local best: Wall?, side, near = nil, 0, math.huge
	for _, w in walls do
		if drops[w] or (w.home.Position - origin).Magnitude > w.half + CFG.Reach + 2 or (cardsOnly and not w.card) then
			continue
		end
		local a = w.home:PointToObjectSpace(origin)
		local s = Fall.push(a.X, a.Z, w.half, CFG.Reach)
		if not s then
			continue
		end
		if target then
			local b = w.home:PointToObjectSpace(target)
			if not Fall.between(a.X, a.Z, b.X, b.Z, w.half) then
				continue
			end
		elseif (w.home:VectorToObjectSpace(forward)).Z * s < 0.3 then
			continue
		end
		if math.abs(a.Z) < near then
			best, side, near = w, s, math.abs(a.Z)
		end
	end
	return best, side
end

-- Standing walls this one will fall against, and when it gets to them.
local function against(w: Wall, side: number, cfg: Fall.Cfg): { { wall: Wall, side: number, at: number } }
	local out = {}
	local way = w.home:VectorToWorldSpace(V3(0, 0, side))
	for _, o in walls do
		if o == w or drops[o] or (o.home.Position - w.home.Position).Magnitude > w.height + 4 then
			continue
		end
		local p = w.home:PointToObjectSpace(o.home.Position)
		local across = o.home:VectorToObjectSpace(way).Z
		local gap = p.Z * side
		local touch = if gap > 1 then Fall.touches(cfg, w.height, gap) else nil
		if touch and math.abs(across) > 0.7 and math.abs(p.X) < math.max(w.half, o.half) then
			table.insert(out, { wall = o, side = if across > 0 then 1 else -1, at = os.clock() + touch })
		end
	end
	return out
end

local function topple(w: Wall, side: number, chain: Chain, link: number)
	local cfg = Fall.timing(CFG, w.card, link)
	local d: Drop = {
		wall = w,
		side = side,
		by = chain.by,
		at = os.clock(),
		cfg = cfg,
		chain = chain,
		link = link,
		nexts = {},
		landed = false,
		rising = false,
	}
	drops[w] = d
	ajar[w] = nil
	d.nexts = against(w, side, cfg)
	chain.count += 1
	chain.open += 1
	w.part:SetAttribute("FallSide", side)
	w.part:SetAttribute("Link", link)
	w.part:SetAttribute("FellAt", Workspace:GetServerTimeNow())
end

function Timber.push(w: Wall, side: number, by: any)
	topple(w, side, { by = by, count = 0, open = 0, struck = {} }, 0)
end

-- Solid again only once nobody stands in it, or it would throw them across the set.
local people = OverlapParams.new()
people.MaxParts = 60
local function clear(w: Wall): boolean
	local box = w.home * CF(0, w.height / 2, 0)
	for _, p in Workspace:GetPartBoundsInBox(box, w.part.Size + V3(1, 0, 1.4), people) do
		local model = p:FindFirstAncestorWhichIsA("Model")
		if model and model:FindFirstChildOfClass("Humanoid") then
			return false
		end
	end
	return true
end

local function stand(w: Wall)
	drops[w] = nil
	w.part.CFrame = w.home * CF(0, w.height / 2, 0)
	w.part.CanCollide = false
	ajar[w] = true
	w.part:SetAttribute("FellAt", nil)
end

local function shut()
	for w in ajar do
		if clear(w) then
			ajar[w] = nil
			w.part.CanCollide = true
		end
	end
end

function Timber.reset()
	for w in table.clone(drops) do
		stand(w)
	end
	shut()
end

function Timber.under(d: Drop, pos: Vector3): boolean
	local p = d.wall.home:PointToObjectSpace(pos)
	return Fall.under(p.X, p.Z, d.side, d.wall.half, d.wall.height)
end

-- A wall on its way down over this spot, and the way out from under it.
function Timber.escape(pos: Vector3): Vector3?
	for w, d in drops do
		if not d.landed and Timber.under(d, pos) then
			local p = w.home:PointToObjectSpace(pos)
			local wide = w.half - math.abs(p.X)
			local deep = w.height - p.Z * d.side
			local out = if wide < deep
				then V3(if p.X >= 0 then w.half + 6 else -w.half - 6, 0, p.Z)
				else V3(p.X, 0, d.side * (w.height + 6))
			local world: Vector3 = w.home:PointToWorldSpace(out)
			return world
		end
	end
	return nil
end

function Timber.step(onLand: (Drop) -> (), onRun: (Chain) -> ())
	if next(drops) == nil and next(ajar) == nil then
		return
	end
	local now = os.clock()
	shut()
	if next(drops) == nil then
		return
	end
	for w, d in table.clone(drops) do
		local t = now - d.at
		local land = Fall.landsAt(d.cfg)
		for i = #d.nexts, 1, -1 do
			local n = d.nexts[i]
			if now >= n.at then
				table.remove(d.nexts, i)
				if not drops[n.wall] then
					topple(n.wall, n.side, d.chain, d.link + 1)
				end
			end
		end
		if not d.landed and t >= land then
			d.landed = true
			-- it lies there as a low platform
			if w.card then
				local hinge = w.home * CF(0, 0.05, d.side * 0.8)
				w.part.CFrame = hinge
					* CFrame.Angles(d.side * (d.cfg.Rest or 0), 0, 0)
					* CF(0, w.height / 2 - 0.05, -d.side * 0.8)
			else
				w.part.CFrame = w.home
					* CF(0, 1.4 - w.part.Size.Z / 2, d.side * w.height / 2)
					* CFrame.Angles(math.pi / 2, 0, 0)
			end
			onLand(d)
			d.chain.open -= 1
			if d.chain.open == 0 and #d.nexts == 0 then
				onRun(d.chain)
			end
		elseif not d.rising and t >= land + CFG.DownSeconds then
			d.rising = true
			w.part.CanCollide = false
		elseif t >= land + CFG.DownSeconds + CFG.RaiseSeconds then
			stand(w)
		end
	end
end

return Timber
