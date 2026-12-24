--!strict
--[[ Peek: the aliens in the Lost and Found box. They hold on to the edge and look out, one eye each; whoever comes close
makes them duck, and then the first eye comes up again. `box` = the middle of the opening, looking to the aisle. ]]
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, clamp, min, exp = math.sin, math.clamp, math.min, math.exp

local Peek = {}
Peek.__index = Peek

-- where each one stands: x, z, how much it turns, how high it gets
local SPOT = {
	{ { 0, 0, 0, 0 } },
	{ { -0.6, 0.04, 0.1, 0 }, { 0.6, 0, -0.1, -0.12 } },
	{ { -0.74, 0, 0.12, -0.12 }, { 0.74, 0, -0.12, -0.2 }, { 0, 0.55, 0, 0.72 } },
	{ { -0.74, 0, 0.12, -0.12 }, { 0.74, 0, -0.12, -0.2 }, { -0.1, 0.55, 0, 0.72 }, { 0.12, 0.6, 0, 0.72 } },
}
local HOMES = { "fam_09", "fam_02", "lantern", "fam_01" }
local DEEP = 1.7 -- from the opening to the ground

function Peek.new(Folk: any, parent: Instance, box: CFrame, n: number): any
	local self = setmetatable({
		folk = Folk,
		parent = parent,
		box = box,
		list = {} :: { any },
		t = 0,
		scare = 0,
		open = 1,
	}, Peek)
	self:set(n)
	return self
end

function Peek.set(self: any, n: number)
	n = clamp(n, 0, 4)
	while #self.list > n do
		local last = table.remove(self.list)
		last.f:destroy()
	end
	while #self.list < n do
		local i = #self.list + 1
		local f = self.folk.new(self.parent, "alien", 1, { home = HOMES[i] })
		f.nextBit = 1e9
		table.insert(self.list, { f = f, up = 0, v = 0, wait = 0.4 + i * 0.3, next = 3 + i * 1.7 })
		self:step(0)
	end
end
-- the lid: 0 shut, 1 open. Below 0.4 they stay down
function Peek.lid(self: any, k: number)
	self.open = k
end

function Peek.step(self: any, dt: number)
	self.t += dt
	local cam = workspace.CurrentCamera
	local eye = if cam then cam.CFrame.Position else Vector3.zero
	local near = (eye - self.box.Position).Magnitude < 4.5
	self.scare = if near then 1.2 else math.max(0, self.scare - dt)
	for i, w in self.list do
		local f = w.f
		local spot = SPOT[#self.list][i]
		w.next -= dt
		if w.next < 0 then
			-- down for a moment, just so
			w.next = f.rng:NextNumber(5, 11)
			w.wait = f.rng:NextNumber(0.5, 1.6)
			if f.rng:NextNumber() < 0.4 then
				f:giggle()
			end
		end
		if i > 2 and #self.list > 3 and (i == 3) ~= (self.t % 9 < 4.5) then
			-- four are too many for one edge: the last two take turns
			w.wait = math.max(w.wait, 0.1)
		end
		w.wait -= dt
		local want = 1
		if self.open < 0.4 or w.wait > 0 then
			want = 0
		elseif self.scare > 0 then
			-- only the eye
			want = 0.55 + 0.1 * sin(self.t * 2 + i)
		end
		w.v += ((want - w.up) * 90 - w.v * 11) * min(dt, 0.05)
		w.up += w.v * min(dt, 0.05)
		local up = clamp(w.up, 0, 1.15)
		-- low in the box they make themselves flat
		local y = -DEEP + 0.42 * up + spot[4] * up
		f.crouch = 1 - 0.42 * (1 - min(up, 1)) ^ 1.2
		f.root = self.box * cf(spot[1], y, spot[2] + 0.62) * ang(0, spot[3], 0)
		f.rim = self.box * v3(spot[1], 0.02, -0.02)
		f.rimSide = self.box.RightVector
		f.grip = exp(-math.max(0, 0.7 - up) * 8)
		f:step(dt)
	end
end

function Peek.destroy(self: any)
	self:set(0)
end

return Peek
