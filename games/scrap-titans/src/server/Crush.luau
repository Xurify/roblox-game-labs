--!strict
-- Small scenery never stops a titan: cars, barriers and tyre walls are trampled flat on contact
-- and stand up again once the spot has been quiet for a while.
local CollectionService = game:GetService("CollectionService")

local FxBus = require(script.Parent.FxBus)
local Mechs = require(script.Parent.Mechs)

local Crush = {}

local SOFT: { [string]: boolean } = { Car = true, Barrier = true, Tyres = true }
local REACH = 3.7 -- in cells from the middle of the mech: just past its feet
local QUIET = 40

type Soft = { part: BasePart, flatAt: number? }
local soft: { Soft } = {}
local nextStep = 0

-- Flat distance from a point to the footprint of a box.
local function gap(p: BasePart, pos: Vector3): number
	local l = p.CFrame:PointToObjectSpace(pos)
	local dx = math.max(0, math.abs(l.X) - p.Size.X / 2)
	local dz = math.max(0, math.abs(l.Z) - p.Size.Z / 2)
	return math.sqrt(dx * dx + dz * dz)
end

function Crush.init()
	for _, p in CollectionService:GetTagged("ScrapProp") do
		if p:IsA("BasePart") and SOFT[(p:GetAttribute("Kind") :: string?) or ""] then
			table.insert(soft, { part = p })
		end
	end
end

function Crush.step(now: number)
	if now < nextStep then
		return
	end
	nextStep = now + 0.08
	for _, s in soft do
		local p = s.part
		local near: Mechs.Mech? = nil
		for _, m in Mechs.byId do
			if m.alive and not m.isDummy and not m.isBoss and gap(p, m.root.Position) < REACH * m.cell then
				near = m
				break
			end
		end
		local flat = s.flatAt
		if near and flat == nil then
			s.flatAt = now
			p.CanCollide = false
			p.CanQuery = false
			p:SetAttribute("Crushed", true)
			FxBus.emit({ "crush", p.Position, p:GetAttribute("Kind") })
		elseif near then
			s.flatAt = now
		elseif flat and now - flat > QUIET then
			s.flatAt = nil
			p.CanCollide = true
			p.CanQuery = true
			p:SetAttribute("Crushed", nil)
		end
	end
end

return Crush
