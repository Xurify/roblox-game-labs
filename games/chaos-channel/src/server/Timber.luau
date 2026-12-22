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

export type Wall = { part: BasePart, home: CFrame, half: number, height: number }
export type Drop = { wall: Wall, side: number, by: any, at: number, landed: boolean, rising: boolean }

local walls: { Wall } = {}
local drops: { [Wall]: Drop } = {}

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
			})
		end
	end
end

-- The wall a mallet at `origin` reaches: the one in front of `target`, or the nearest one faced when there is none.
function Timber.find(origin: Vector3, forward: Vector3, target: Vector3?): (Wall?, number)
	local best: Wall?, side, near = nil, 0, math.huge
	for _, w in walls do
		if drops[w] or (w.home.Position - origin).Magnitude > w.half + CFG.Reach + 2 then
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

function Timber.push(w: Wall, side: number, by: any)
	drops[w] = { wall = w, side = side, by = by, at = os.clock(), landed = false, rising = false }
	w.part:SetAttribute("FallSide", side)
	w.part:SetAttribute("FellAt", Workspace:GetServerTimeNow())
end

local function stand(w: Wall)
	drops[w] = nil
	w.part.CFrame = w.home * CF(0, w.height / 2, 0)
	w.part.CanCollide = true
	w.part:SetAttribute("FellAt", nil)
end

function Timber.reset()
	for w in table.clone(drops) do
		stand(w)
	end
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

function Timber.step(onLand: (Drop) -> ())
	local now = os.clock()
	local land = Fall.landsAt(CFG)
	for w, d in table.clone(drops) do
		local t = now - d.at
		if not d.landed and t >= land then
			d.landed = true
			-- it lies there as a low platform
			w.part.CFrame = w.home
				* CF(0, 1.4 - w.part.Size.Z / 2, d.side * w.height / 2)
				* CFrame.Angles(math.pi / 2, 0, 0)
			onLand(d)
		elseif not d.rising and t >= land + CFG.DownSeconds then
			d.rising = true
			w.part.CanCollide = false
		elseif t >= land + CFG.DownSeconds + CFG.RaiseSeconds then
			stand(w)
		end
	end
end

return Timber
