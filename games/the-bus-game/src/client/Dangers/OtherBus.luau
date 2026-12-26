--!strict
--[[ The Other Bus: ours, only dark, and everybody in it waves at the same speed. Honk twice.
  right: its lights go on for a moment, as if somebody had woken up, and it turns away.
  wrong: it stays and waves, longer than is polite, and then it drives on in front of us. ]]
local Fx = require(script.Parent.Parent.Trouble.Fx)
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Pieces = require(script.Parent.Pieces)
local Surface = require(script.Parent.Parent.Kit.Surface)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local c = Color3.fromRGB
-- night blue and not black: a hole in the shape of a bus is no bus
local DARK, GLASS, WARM = c(128, 114, 188), c(48, 44, 82), c(255, 176, 92)
local SIDE = 8.8
local X = -27

function It.new(kit: any, _: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box = kit, box
	self.t, self.mode, self.lit, self.z, self.x, self.turn = 0, "near", 0, 96, X, 0
	return self
end
-- Our own bus once more, only in the colours of the night: the same body, rack, mirrors and smile, but nothing in it is lit. A loaf
-- with four windows looked like no bus at all. The parts come a few in each frame, nobody sees it yet
local function twin(self: any): boolean
	local ours = self.kit.parent:FindFirstChild("Bus")
	local shell = ours and ours:FindFirstChild("Shell")
	if not shell then
		return false
	end
	for i, p in shell:GetDescendants() do
		if self.gone then
			return false
		end
		if p:IsA("BasePart") and p.Transparency < 0.9 then
			local glass = p.Transparency > 0.05
			local lamp = p.Material == Enum.Material.Neon
			local q = p:Clone()
			for _, x in q:GetDescendants() do
				if not x:IsA("Texture") and not x:IsA("SurfaceAppearance") and not x:IsA("SpecialMesh") then
					x:Destroy()
				end
			end
			q.Anchored, q.CanCollide, q.CanTouch, q.CanQuery = true, false, false, false
			q.LocalTransparencyModifier = 0
			if lamp then
				q.Color = GLASS
				Surface.put(q, "plain")
				table.insert(self.bulbs, q)
			elseif not glass then
				q.Color = c(p.Color.R * DARK.R * 255, p.Color.G * DARK.G * 255, p.Color.B * DARK.B * 255)
			end
			q.CFrame = cf(0, -400, 0)
			q.Parent = self.box
			table.insert(self.body, q)
			table.insert(self.at, p.CFrame)
		end
		if i % 25 == 0 then
			task.wait()
		end
	end
	return true
end

function It.sign(self: any)
	self.kit.sound("danger_otherbus", v3(X, 3, 40))
	task.spawn(function()
		Pieces.load({ "Rider", "RiderArm", "Bag" })
		self.body, self.at, self.bulbs, self.panes = {} :: { BasePart }, {} :: { CFrame }, {}, {}
		local parts: { any } = {}
		if not twin(self) or self.gone then
			return
		end
		-- its right side looks at us: in every window one of them, before a blind that glows when they wake up
		self.arms = {}
		for _, w in BusPlan.WINDOWS do
			if w.side == "R" then
				local blind = Fx.part(self.box, v3(0.1, 4.2, 4.6), cf(0, -400, 0), GLASS)
				table.insert(self.panes, blind)
				table.insert(self.body, blind)
				table.insert(self.at, cf(SIDE - 1.9, 6.9, w.at.Z))
				local rider = Pieces.put("Rider", self.box)
				if rider then
					table.insert(parts, { rider, cf(SIDE - 0.9, 6.5, w.at.Z) * ang(0, pi / 2, 0) })
				end
				local arm = Pieces.put("RiderArm", self.box)
				if arm then
					table.insert(self.arms, { arm, cf(SIDE - 0.7, 6.5, w.at.Z - 0.9) })
				end
			end
		end
		local s = self.kit.state()
		local mode = if s then s.mode else nil
		if mode == "air" or mode == "dive" then
			local bag = Pieces.put("Bag", self.box)
			if bag then
				table.insert(parts, { bag, cf(0, 1.5, 0) })
			end
		end
		local lamp = Fx.part(self.box, Vector3.one * 0.1, cf(0, -400, 0), WARM)
		lamp.Transparency = 1
		local l = Instance.new("PointLight")
		l.Color, l.Range, l.Brightness = WARM, 26, 0
		l.Parent = lamp
		self.lamp, self.light = lamp, l
		self.parts = parts
	end)
end
function It.here(self: any)
	self.mode, self.t = "here", 0
end
function It.right(self: any)
	self.mode, self.t = "off", 0
	self.kit.sound("danger_other_off", v3(X, 5, self.z))
end
function It.wrong(self: any)
	self.mode, self.t = "stay", 0
	self.kit.sound("danger_other_on", v3(X, 5, self.z))
end
function It.step(self: any, dt: number): boolean?
	self.t += dt
	local t, mode = self.t, self.mode :: string
	if not self.parts then
		return mode ~= "near" and mode ~= "here" and t > 8
	end
	if mode == "near" or mode == "here" then
		-- it comes from behind, and then it is just there
		-- first beside the kids, then so far in front that whoever drives sees it, too
		local to = if mode == "here" and t > 2.6 then -40 else -3
		self.z += (to - self.z) * (1 - math.exp(-dt * (if to < -3 then 0.6 else 0.75)))
	elseif mode == "off" then
		self.lit = Fx.ease(t / 0.25) * (1 - Fx.ease((t - 2.4) / 1.4))
		self.turn = Fx.ease((t - 0.9) / 2.4) * 0.5
		self.x -= dt * 15 * Fx.ease((t - 0.9) / 2)
		self.z += dt * 13 * Fx.ease((t - 0.7) / 1.6)
	else
		self.z -= dt * 34 * Fx.ease((t - 2.6) / 2)
	end
	local bob = sin(os.clock() * 1.7) * 0.16
	local base = cf(self.x, bob, self.z) * ang(0, self.turn, sin(os.clock() * 1.1) * 0.012)
	local all = table.create(#self.at) :: { CFrame }
	for i, at in self.at do
		all[i] = base * at
	end
	workspace:BulkMoveTo(self.body, all, Enum.BulkMoveMode.FireCFrameChanged)
	for _, p in self.parts do
		Pieces.move(p[1], base * p[2])
	end
	-- all at the same speed
	local wave = sin(os.clock() * 5) * 0.55
	for _, a in self.arms do
		Pieces.move(a[1], base * a[2] * ang(wave, 0, -0.18))
	end
	for _, b in self.panes do
		b.Color = GLASS:Lerp(WARM, self.lit)
		Surface.put(b, if self.lit > 0.05 then "glow" else "paint")
	end
	for _, b in self.bulbs do
		b.Color = GLASS:Lerp(c(255, 232, 176), self.lit)
		Surface.put(b, if self.lit > 0.05 then "glow" else "plain")
	end
	self.lamp.CFrame = base * cf(SIDE + 4, 7, -4)
	self.light.Brightness = 1.6 * self.lit
	return mode ~= "near" and mode ~= "here" and t > 6.5
end
function It.destroy(self: any)
	self.gone = true
end

return It
