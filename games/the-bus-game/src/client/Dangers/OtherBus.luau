--!strict
--[[ The Other Bus: ours, only dark, and everybody in it waves at the same speed. Honk twice.
  right: its lights go on for a moment, as if somebody had woken up, and it turns away.
  wrong: it stays and waves, longer than is polite, and then it drives on in front of us. ]]
local Fx = require(script.Parent.Parent.Trouble.Fx)
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Pieces = require(script.Parent.Pieces)

local It = {}
It.__index = It
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, pi = math.sin, math.pi
local c = Color3.fromRGB
local NIGHT, GLASS, WARM = c(158, 146, 196), c(104, 92, 140), c(226, 172, 104)
local WINDOWS, SIDE = { -10.4, -4.6, 1.2, 7 }, 7.24
local X = -27

function It.new(kit: any, _: any, box: Instance): any
	local self: any = setmetatable({}, It)
	self.kit, self.box = kit, box
	self.t, self.mode, self.lit, self.z, self.x, self.turn = 0, "near", 0, 96, X, 0
	return self
end
function It.sign(self: any)
	self.kit.sound("danger_otherbus", v3(X, 3, 40))
	task.spawn(function()
		Pieces.load({
			"BusBody",
			"BusTrim",
			"BusFrames",
			"BusPanes",
			"BusLamp",
			"BusBulb",
			"BusWheel",
			"Rider",
			"RiderArm",
			"Bag",
		})
		if self.gone then
			return
		end
		local parts: { any } = {}
		local function add(name: string, at: CFrame, color: Color3?): any
			local p = Pieces.put(name, self.box)
			if p then
				if color then
					p.part.Color = color
				end
				table.insert(parts, { p, at })
			end
			return p
		end
		for _, name in { "BusBody", "BusTrim", "BusFrames" } do
			add(name, CFrame.identity, NIGHT)
		end
		self.panes = add("BusPanes", CFrame.identity, GLASS)
		self.bulbs = {}
		for _, e in { -1, 1 } do
			add("BusLamp", cf(e * 4.8, 4.6, -18.3), NIGHT)
			table.insert(self.bulbs, add("BusBulb", cf(e * 4.8, 4.6, -18.3), c(60, 56, 80)))
			for _, z in { -9.6, 10.4 } do
				add("BusWheel", cf(e * 7.1, 2.2, z), NIGHT)
			end
		end
		-- its right side looks at us
		self.arms = {}
		for _, z in WINDOWS do
			add("Rider", cf(SIDE + 0.3, 6.9, z) * ang(0, pi / 2, 0))
			local arm = Pieces.put("RiderArm", self.box)
			if arm then
				table.insert(self.arms, { arm, cf(SIDE + 0.5, 6.9, z - 0.9) })
			end
		end
		local s = self.kit.state()
		local mode = if s then s.mode else nil
		if mode == "air" or mode == "dive" then
			add("Bag", CFrame.identity)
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
-- on the sea it swims as deep as its wheels are high
function It.low(_: any): number
	local state = (require :: any)(script.Parent.Parent.Ride).now().state
	return if state and state.water == "boat" then (BusPlan.WATER_Y :: any).boat - 1.7 else -1.5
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
	local base = cf(self.x, self:low() + bob, self.z) * ang(0, self.turn, sin(os.clock() * 1.1) * 0.012)
	for _, p in self.parts do
		Pieces.move(p[1], base * p[2])
	end
	-- all at the same speed
	local wave = sin(os.clock() * 5) * 0.55
	for _, a in self.arms do
		Pieces.move(a[1], base * a[2] * ang(wave, 0, -0.18))
	end
	if self.panes then
		self.panes.part.Color = GLASS:Lerp(WARM, self.lit)
	end
	for _, b in self.bulbs do
		b.part.Color = c(60, 56, 80):Lerp(c(255, 232, 176), self.lit)
	end
	self.lamp.CFrame = base * cf(SIDE + 4, 7, -4)
	self.light.Brightness = 1.6 * self.lit
	return mode ~= "near" and mode ~= "here" and t > 6.5
end
function It.destroy(self: any)
	self.gone = true
end

return It
