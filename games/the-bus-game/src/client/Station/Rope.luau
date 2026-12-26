--!strict
--!native
--[[ Rope: a hose that hangs between two points, swings when one of them moves, lies on the ground when it is long enough, and
swallows while petrol runs through it. All points are in the frame of the station (y = 0 is the ground).
  Rope.new(parent, frame, n, radius, colour) -> rope      n pieces
  rope:lay(a, b, long)                 hangs still between a and b
  rope:step(dt, a, b, long, flow)      rope:draw(base) ]]
local Surface = require(script.Parent.Parent.Kit.Surface)

local Rope = {}
Rope.__index = Rope
local v3 = Vector3.new

function Rope.new(parent: Instance, _: CFrame, n: number, r: number, col: Color3): any
	local self: any = setmetatable({ n = n, r = r, p = {}, was = {}, rods = {}, balls = {}, t = 0, thick = {} }, Rope)
	local function part(shape: Enum.PartType, size: Vector3): Part
		local p = Instance.new("Part")
		p.Name = "Hose"
		p.Shape = shape
		p.Size = size
		p.Color = col
		Surface.put(p, "plain")
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
		p.CastShadow = shape == Enum.PartType.Cylinder
		p.Parent = parent
		return p
	end
	for i = 1, n do
		self.rods[i] = part(Enum.PartType.Cylinder, v3(0.5, r * 2, r * 2))
		if i < n then
			self.balls[i] = part(Enum.PartType.Ball, Vector3.one * r * 2)
		end
	end
	return self
end

function Rope.lay(self: any, a: Vector3, b: Vector3, long: number)
	for i = 0, self.n do
		local t = i / self.n
		self.p[i] = a:Lerp(b, t) - v3(0, math.sin(t * math.pi) * long * 0.4, 0)
		self.was[i] = self.p[i]
	end
	for _ = 1, 90 do
		self:step(1 / 60, a, b, long, false)
	end
end

function Rope.step(self: any, dt: number, a: Vector3, b: Vector3, long: number, flow: boolean)
	local n, p, was = self.n, self.p, self.was
	self.t += dt
	self.flow = flow
	local each = long / n
	-- small equal steps, so that it moves the same at 30 and at 240 frames
	self.left = math.min((self.left or 0) + dt, 0.05)
	while self.left >= 1 / 120 do
		self.left -= 1 / 120
		for i = 1, n - 1 do
			local q = p[i]
			local v = (q - was[i]) * 0.985
			was[i] = q
			q += v - v3(0, 62 / 14400, 0)
			if q.Y < self.r + 0.12 then
				q = v3(q.X - v.X * 0.5, self.r + 0.12, q.Z - v.Z * 0.5)
			end
			p[i] = q
		end
		p[0], p[n] = a, b
		for _ = 1, 10 do
			for i = 0, n - 1 do
				local d = p[i + 1] - p[i]
				local m = d.Magnitude
				if m > 1e-4 then
					local e = d * ((m - each) / m)
					if i == 0 then
						p[1] -= e
					elseif i == n - 1 then
						p[i] += e
					else
						p[i] += e * 0.5
						p[i + 1] -= e * 0.5
					end
				end
			end
		end
	end
	p[0], p[n] = a, b
end

function Rope.draw(self: any, base: CFrame)
	local n, p, r = self.n, self.p, self.r
	local parts: { BasePart }, at: { CFrame } = {}, {}
	for i = 1, n do
		local a, b = p[i - 1], p[i]
		local rod = self.rods[i]
		-- a gulp travels from the pump to the bus
		local k = 1
		if self.flow then
			local x = (i / n - self.t * 0.9) % 0.5
			k = 1 + 0.55 * math.exp(-((x - 0.25) / 0.055) ^ 2)
		end
		local long = (b - a).Magnitude
		if math.abs(long - (rod:GetAttribute("L") or 0)) > 0.01 or k ~= (self.thick[i] or 0) then
			rod.Size = v3(long, r * 2 * k, r * 2 * k)
			rod:SetAttribute("L", long)
			self.thick[i] = k
			if self.balls[i] then
				self.balls[i].Size = Vector3.one * r * 2 * k
			end
		end
		table.insert(parts, rod)
		table.insert(
			at,
			base * CFrame.lookAt((a + b) / 2, b + v3(0, 1e-4, 0), Vector3.xAxis) * CFrame.Angles(0, math.pi / 2, 0)
		)
		if self.balls[i] then
			table.insert(parts, self.balls[i])
			table.insert(at, base * CFrame.new(b))
		end
	end
	workspace:BulkMoveTo(parts, at, Enum.BulkMoveMode.FireCFrameChanged)
end

return Rope
