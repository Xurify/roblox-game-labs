--!strict
--[[ Shelf: what you see of the kids' own things and of what lies on the shelves (the rules: Shared/Sim/Shelf). Ride tells it
everything. A thing glides from one place to the next; before it falls it rocks on its shelf, then it drops into the aisle.
  Shelf.new(kit) -> shelf
  shelf:set(snapshot?)                   what the server says. nil: nothing on this trip
  shelf:step(dt, stand, seated, tool)    stand(rider) -> CFrame? where its feet are; seated(rider) -> seat? when it sits there;
                                         tool(id) -> Model? the extinguisher with this number
  shelf:name(id) -> string?              what a paw shows: "kite_fam_01"
  shelf:reach(user, item?, thing?) -> Vector3?     what this one has just put up or taken down: both paws go there ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)

local Shelf = {}
Shelf.__index = Shelf
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi = math.sin, math.pi

-- how a thing lies on the floor and on a lap, and how it is carried by its kid
type Look = { floor: CFrame, lap: CFrame, arms: CFrame }
local LAP = cf(0, 0.2, -1) * ang(-0.12, 0, 0)
-- something big that a kid has got back stands on the floor before its knees, or it would hide the face
local KNEES = cf(0, -1.6, -1.75)
local LOOK: { [string]: Look } = {
	kite = { floor = cf(0, 0.12, 0.9) * ang(-pi / 2, 0, 0), lap = KNEES, arms = cf(0.5, 0.5, -0.75) },
	ring = { floor = cf(0, 0.36, 1) * ang(-pi / 2, 0, 0), lap = KNEES, arms = cf(0, 0.2, -0.85) },
	pack = { floor = cf(0, 0.1, 0), lap = KNEES, arms = cf(0, 0.3, -1.05) },
	teddy = { floor = cf(0, 0.08, 0), lap = LAP, arms = cf(0, 0.75, -0.8) },
	satchel = {
		floor = cf(0, 0.08, 0),
		lap = cf(0, 0.42, -1.02) * ang(-0.32, 0, 0),
		arms = cf(0, 0.75, -0.75),
	},
	blanket = { floor = cf(0, 0.08, 0), lap = LAP, arms = LAP },
	extinguisher = { floor = cf(0, 0.3, 0) * ang(0, 0, pi / 2), lap = LAP, arms = LAP },
}
local SIZE: { [string]: number } = { blanket = 1.5, satchel = 1.3 }

type Rec = {
	th: any,
	model: Model?,
	tool: number?,
	making: boolean?,
	drawn: Model?,
	at: CFrame?, -- where it is drawn now
	fall: number?, -- how fast it falls
	rock: number,
	goes: number?, -- it has left the list: it goes out with this rider
}

function Shelf.new(kit: any): any
	return setmetatable({
		kit = kit,
		list = {} :: { [number]: Rec },
		stands = {} :: { [number]: boolean },
		moved = {} :: { any },
	}, Shelf)
end

local function nameOf(th: any): string
	return if th.tool then th.what else th.what .. "_" .. (th.home or "lantern")
end
local function remove(self: any, id: number)
	local r: Rec? = self.list[id]
	self.list[id] = nil
	if not r then
		return
	end
	if r.tool then
		-- the extinguisher belongs to the trip. It hangs at its hook again
		if r.model then
			r.model:PivotTo(cf(BusPlan.THINGS[1]) * ang(0, 1.3, 0))
		end
	elseif r.model then
		r.model:Destroy()
	end
end
function Shelf.set(self: any, now: any?)
	local seen: { [number]: boolean } = {}
	table.clear(self.moved)
	for _, th in if now then now.list else {} do
		seen[th.id] = true
		local r: Rec? = self.list[th.id]
		if r and nameOf(r.th) ~= nameOf(th) then
			remove(self, th.id) -- another trip counts from one again
			r = nil
		end
		if not r then
			self.list[th.id] = { th = th, tool = th.ext, rock = 0 }
			if th.where == "shelf" then
				table.insert(self.moved, { user = th.by, what = th.what, id = th.id, at = BusPlan.SHELVES[th.n] })
			end
			continue
		end
		local was = r.th
		if was.where ~= th.where then
			local n = if was.where == "shelf" then was.n elseif th.where == "shelf" then th.n else nil
			if n and (was.where == "paw" or th.where == "paw" or th.where == "lap") then
				table.insert(
					self.moved,
					{ user = was.by or th.by, what = th.what, id = th.id, at = BusPlan.SHELVES[n] }
				)
			end
			if was.where == "shelf" and th.where == "floor" then
				r.fall = 0
				self.kit.sound("put_back", BusPlan.SHELVES[was.n])
			elseif was.where == "paw" and th.where == "shelf" and r.at then
				-- up it comes over the lip
				r.at = nil
			end
		end
		if th.shaky and not was.shaky then
			self.kit.sound("body_creak", BusPlan.SHELVES[th.n])
		end
		r.th, r.goes = th, nil
	end
	for id, r in self.list do
		if not seen[id] and not r.goes then
			local th = r.th
			if th.where == "shelf" and th.tool then
				table.insert(self.moved, { what = th.what, till = os.clock() + 0.3, at = BusPlan.SHELVES[th.n] })
			end
			if (th.where == "lap" or th.where == "seat") and th.owner and not r.tool then
				r.goes = if th.where == "lap" then th.n else th.owner
			else
				remove(self, id)
			end
		end
	end
	table.clear(self.stands)
	for _, id in if now then now.stands else {} do
		self.stands[id] = true
	end
end
function Shelf.name(self: any, id: number?): string?
	local r: Rec? = if id then self.list[id] else nil
	return if r then nameOf(r.th) else nil
end
function Shelf.reach(self: any, user: number, item: string?, thing: number?): Vector3?
	for _, m in self.moved do
		if m.user == user and (item == nil or string.sub(item, 1, 4) == "own_" and m.id == thing) then
			return m.at
		elseif m.till and os.clock() < m.till and item == m.what then
			return m.at -- a tool that was up there a moment ago
		end
	end
	return nil
end
function Shelf.at(self: any, th: any): Vector3?
	local r: Rec? = self.list[th.id]
	return if r and r.at then r.at.Position else nil
end
function Shelf.model(self: any, th: any): Model?
	local r: Rec? = self.list[th.id]
	return if r then r.model else nil
end

local function onShelf(n: number): CFrame
	local at = BusPlan.SHELVES[n]
	return CFrame.lookAt(at, v3(0, at.Y, at.Z))
end
-- where it belongs now. nil: in somebody's paws, or its kid cannot be seen
local function target(r: Rec, stand: (number) -> CFrame?, seated: (number) -> number?): (CFrame?, boolean)
	local th = r.th
	local look = LOOK[th.what] or LOOK.pack
	if r.goes then
		local at = stand(r.goes)
		return at and at * look.arms, true
	elseif th.where == "shelf" then
		-- the flat kite leans against the wall
		return onShelf(th.n) * (if th.what == "kite" then cf(0, 0, 0.3) * ang(0.12, 0, 0) else CFrame.identity), false
	elseif th.where == "floor" then
		return cf(th.at) * ang(0, th.id * 1.9, 0) * look.floor, false
	elseif th.where == "lap" then
		local n = seated(th.n)
		if n then
			return BusPlan.SEATS[n].at * look.lap, false
		end
		local at = stand(th.n)
		return at and at * look.arms, true
	elseif th.where == "seat" then
		-- its kid brings it along, and puts it down when it is at its row
		local at = if th.owner then stand(th.owner) else nil
		if at and math.abs(at.Position.Z - BusPlan.SEATS[th.n].at.Position.Z) > 3.2 then
			return at * look.arms, true
		end
		local side = if BusPlan.SEATS[th.n].at.Position.X < 0 then -1 else 1
		return BusPlan.SEATS[th.n].at * cf(0, 0, 0.1) * ang(0, side * 0.45, 0), false
	end
	return nil, false
end
local function make(self: any, id: number, r: Rec)
	r.making = true
	task.spawn(function()
		local ok, made = pcall(self.kit.things, nameOf(r.th))
		r.making = false
		if not ok or typeof(made) ~= "Instance" then
			return
		end
		local m = made :: Model
		if self.list[id] ~= r then
			m:Destroy()
			return
		end
		pcall(m.ScaleTo, m, SIZE[r.th.what] or 1)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			end
		end
		r.model = m
	end)
end
function Shelf.step(
	self: any,
	dt: number,
	stand: (number) -> CFrame?,
	seated: (number) -> number?,
	tool: (number) -> Model?
)
	for id, r in self.list do
		if r.tool then
			r.model = tool(r.tool)
		elseif not r.model and not r.making then
			make(self, id, r)
		end
		local to, walks = target(r, stand, seated)
		if not to then
			if r.goes then
				remove(self, id) -- it is out of sight, with its kid
			elseif r.model and not r.tool and r.model.Parent then
				r.model.Parent = nil
			end
			r.at = nil
			continue
		end
		local m = r.model
		if not m then
			continue
		end
		local at: CFrame = r.at or (if r.th.where == "shelf" then to * cf(0, 0.8, -0.9) else to)
		local still = false
		if r.fall then
			r.fall += dt * 60
			local y = at.Position.Y - r.fall * dt
			local k = 1 - math.exp(-dt * 7)
			local flat = at:Lerp(to, k)
			if y <= to.Position.Y then
				r.fall, at = nil, to
			else
				at = cf(flat.Position.X, y, flat.Position.Z) * flat.Rotation
			end
		elseif walks then
			at = to
		else
			at = at:Lerp(to, 1 - math.exp(-dt * 13))
			still = r.at ~= nil
				and r.drawn == m
				and (at.Position - to.Position).Magnitude < 0.004
				and not r.th.shaky
				and r.rock < 0.01
		end
		r.rock += ((if r.th.shaky then 1 else 0) - r.rock) * (1 - math.exp(-dt * 6))
		if not still or not m.Parent then
			-- it rocks to and fro and comes closer to the edge
			local t = os.clock()
			m:PivotTo(at * cf(0, 0, -0.45 * r.rock) * ang(sin(t * 9) * 0.1 * r.rock, 0, sin(t * 13) * 0.17 * r.rock))
		end
		r.at, r.drawn = at, m
		if not r.tool and m.Parent ~= self.kit.parent then
			m.Parent = self.kit.parent
		end
	end
end

return Shelf
