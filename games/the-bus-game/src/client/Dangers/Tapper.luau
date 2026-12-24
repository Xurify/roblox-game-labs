--!strict
--[[ The Tapper: a gentleman who has lost one glove runs beside the bus and knocks, three times, slowly. Draw the curtain.
  right: he understands. He lifts his hat, falls behind and bows to every window he passes.
  wrong: he leans in over the sill, looks left, looks right, and sneezes. So much snow. He is terribly sorry.
  kind:  a dry blanket out of the window. He wraps it round his shoulders, bows as deep as he can, and falls behind. The next time he
         comes in his blanket and only taps the song on the glass, swaying. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Puppet = require(script.Parent.Puppet) :: any

local Him = {}
Him.__index = Him
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
-- a blanket for a child, twice as large: round his shoulders and closed under the bow tie
local function wrap(him: any)
	him:hold("wrapped", "body", cf(0, 1.96, -0.02), v3(1.62, 1.6, 1.12))
end
local sin, abs = math.sin, math.abs
local GLASS = 2.2

function Him.new(kit: any, d: any, box: Instance): any
	local self: any = setmetatable({}, Him)
	self.kit, self.box = kit, box
	self.n = d.n or 3
	local at = d.at or BusPlan.WINDOWS[self.n].at.Position
	self.side, self.z = math.sign(at.X), at.Z
	self.t, self.mode, self.slide, self.run = 0, "near", 0, 0
	self.friend = d.kind == true
	return self
end
function Him.window(self: any): Vector3
	return v3(self.side * 8.9, 6.7, self.z)
end
function Him.sign(self: any)
	Fx.blink(self.kit, 0.4)
	-- the three knocks belong to the figure: 1.5, 2.3 and 3.1 s after it begins
	task.spawn(function()
		local him = Puppet.new(self.kit, self.box, "tapper", 1)
		if self.gone then
			him:destroy()
			return
		end
		him.f.glass = GLASS
		if self.friend then
			-- he has kept it
			wrap(him)
		else
			him.f:tap(true)
		end
		him.shade = 0.7
		self.him = him
	end)
end
function Him.here(self: any)
	self.mode, self.t = "here", 0
	if self.him then
		self.him.f:tap(true)
	end
end
-- his breath stays on the pane only as long as he stands at it
local function clean(f: any)
	if f.fog then
		f.fog.Parent = nil
	end
end
function Him.right(self: any)
	if self.mode == "warm" then
		return -- somebody was kind: that end is already playing
	end
	if self.mode == "song" then
		self.mode, self.t = "bye", 0
		if self.him then
			self.him.f:tap(false)
			clean(self.him.f)
		end
		return
	end
	self.mode, self.t = "sorry", 0
	self.kit.sound("danger_tapper_oh", self:window())
	if self.him then
		self.him.f:tap(false)
		clean(self.him.f)
	end
end
function Him.wrong(self: any)
	self.mode, self.t = "in", 0
	self.kit.sound("danger_tapper_in", self:window())
	if self.him then
		self.him.f:tap(false)
		clean(self.him.f)
	end
end
-- somebody has handed him a blanket, or he is here again as a friend
function Him.kind(self: any)
	local f = self.him and self.him.f
	if self.friend then
		self.mode, self.t = "song", 0
		if f then
			f:tap(true)
			f.round = 1.1
		end
		return
	end
	self.mode, self.t = "warm", 0
	self.kit.sound("danger_tapper_warm", self:window())
	if f then
		f:tap(false)
		clean(f)
		wrap(self.him)
		-- the hat goes up
		f.round = 4
	end
	Fx.fling(self.box, {
		n = 9,
		at = self:window() + v3(self.side * 1.2, -1, 0),
		spread = v3(0.6, 1, 1.4),
		speed = { 1, 3 },
		cone = 0.6,
		size = { 0.4, 0.8 },
		color = { Color3.fromRGB(255, 228, 184), Color3.fromRGB(255, 206, 150) },
		life = { 0.8, 1.4 },
		fall = -3,
		grow = 1.6,
		clear = 0.3,
		shape = "smoke",
	})
end
function Him.step(self: any, dt: number): boolean?
	self.t += dt
	local him, t, mode = self.him, self.t, self.mode :: string
	if not him then
		return mode ~= "near" and mode ~= "here" and t > 6
	end
	-- he runs. Up here nobody would think so
	local speed = Fx.speed(self.kit)
	self.run += dt * (if speed > 4 then 8.5 else 2)
	local bob = abs(sin(self.run)) * (if speed > 4 then 0.22 else 0.03)
	local out, low, tip = 0, 0, 0
	if mode == "near" then
		-- comes up out of the dark, first the hat
		-- and there it stays: a hat, two eyes over the sill, a finger
		local k = Fx.ease(t / 1.5)
		out, low = (1 - k) * 1.6, 2.1 + (1 - k) * 3.4
	elseif mode == "here" then
		low = 2.1 * (1 - Fx.over(t / 0.9, 1))
	elseif mode == "sorry" then
		-- the hat stays up for every window he passes
		local u: number = him.f.round
		him.f.round = if u < 4 or u >= 6 then 4 else math.min(u, 5)
		self.slide += dt * math.clamp((t - 0.7) * 7, 0, 12)
		out = math.min(1, t) * 0.8
	elseif mode == "warm" then
		-- first he looks at it, then he bows, hat in hand, deeper than he should, and has to run after the bus
		local u: number = him.f.round
		him.f.round = if u < 4 or u >= 6 then 4 else math.min(u, 5)
		low = 0.5
		tip = -0.2 * Fx.ease((t - 0.9) / 0.5) * (1 - Fx.ease((t - 2.5) / 0.6))
		out = 0.2 + 1.9 * Fx.ease((t - 0.7) / 0.5)
		self.slide += dt * math.clamp((t - 3.4) * 9, 0, 18)
	elseif mode == "song" then
		-- tap tap tap, tap tap tap: the song of the bus, twice as fast as he knocks
		local u: number = him.f.round
		him.f.round = if u > 3.45 then 1.1 else u + dt * 0.9
		low = 1.2 * (1 - Fx.over(t / 0.7, 1))
		self.sway = sin(t * 4.2) * 0.075
		self.note = (self.note or 0) - dt
		if self.note < 0 then
			self.note = 0.42
			self.kit.sound("danger_tapper_song", self:window(), 0.8)
			Fx.fling(self.box, {
				n = 1,
				at = self:window() + v3(-self.side * 0.7, -0.6, 0),
				spread = v3(0.2, 0.6, 2.6),
				dir = v3(-self.side * 0.8, 1, 0),
				speed = { 1.2, 2.2 },
				cone = 0.2,
				size = { 0.7, 0.95 },
				color = { Color3.fromRGB(226, 108, 74), Color3.fromRGB(44, 132, 134), Color3.fromRGB(240, 180, 70) },
				life = { 1.4, 2 },
				spin = 0,
				flat = v3(0.62, 1, 0.16),
				turn = ang(0, -self.side * math.pi / 2, 0) * ang(0, 0, sin(t * 7) * 0.25),
				shape = "note",
			})
		end
	elseif mode == "bye" then
		self.slide += dt * math.clamp((t - 0.6) * 9, 0, 16)
	elseif mode == "in" then
		-- over the sill, looks round, breathes in, and
		if t < 2.7 then
			tip = Fx.over(t / 0.7, 0.8) * 0.66
			if t > 1.7 then
				tip -= Fx.ease((t - 1.7) / 0.9) * 0.3 + sin(t * 26) * 0.012
			end
		elseif t < 4.4 then
			if not self.sneezed then
				self.sneezed = true
				self:sneeze()
			end
			tip = 0.36 + 0.52 * math.exp(-(t - 2.7) * 1.6) * math.min(1, (t - 2.7) * 14)
		else
			tip = 0.4 * (1 - Fx.ease((t - 4.4) / 0.8))
			self.slide += dt * math.clamp((t - 5.4) * 16, 0, 26)
		end
	end
	local feet = v3(self.side * (8.9 + GLASS + out), BusPlan.GROUND + bob - low, self.z + self.slide)
	local floor = CFrame.lookAt(feet, feet - v3(self.side, 0, 0))
	him:place(floor)
	local to: CFrame? = nil
	if tip > 0.001 then
		-- he bends at the sill
		local sill = cf(self.side * 9.6, 4.2, self.z)
		to = cf(-self.side * tip * 1.1, tip * 0.5, 0) * sill * ang(0, 0, self.side * tip) * sill:Inverse()
	end
	if mode == "song" or tip < -0.001 then
		-- he sways from his feet, or bows away from the pane
		to = floor * ang(tip, 0, if mode == "song" then self.sway else 0) * floor:Inverse()
	end
	him:step(dt, to)
	return self.slide > 74 or t > 14 and mode ~= "here" and mode ~= "near" and mode ~= "song"
end
function Him.sneeze(self: any)
	local at = v3(self.side * 6.4, 6.6, self.z)
	self.kit.sound("danger_tapper_sneeze", at)
	Fx.fling(self.box, {
		n = 46,
		at = at,
		spread = v3(0.6, 0.8, 0.8),
		dir = v3(-self.side, 0.12, 0),
		speed = { 9, 30 },
		cone = 0.42,
		size = { 0.12, 0.34 },
		color = { Color3.fromRGB(246, 250, 255), Color3.fromRGB(214, 232, 248), Color3.fromRGB(255, 255, 255) },
		life = { 1.6, 3.4 },
		fall = 4,
		drag = 1.9,
		floor = 0.02,
		bounce = 0,
		shape = "drop",
		spin = 2,
	})
	Fx.fling(self.box, {
		n = 9,
		at = at,
		dir = v3(-self.side, 0.2, 0),
		speed = { 6, 16 },
		cone = 0.4,
		size = { 0.8, 1.7 },
		color = { Color3.fromRGB(226, 236, 246) },
		life = { 0.7, 1.3 },
		drag = 2.6,
		grow = 1.7,
	})
	local inside = self.kit.bus and self.kit.bus.inside
	if inside and inside.hop then
		inside:hop(1.4)
	end
	Fx.blink(self.kit, 0.3)
end
function Him.destroy(self: any)
	self.gone = true
	if self.him then
		self.him:destroy()
	end
end

return Him
