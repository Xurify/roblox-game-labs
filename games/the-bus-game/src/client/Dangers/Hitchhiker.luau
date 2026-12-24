--!strict
--[[ The Hitchhiker: very tall, very polite, an umbrella upside down and a sign with the name of a kid who is on your bus.
Do not stop.
  right: the hat is lifted, and round the next bend the same person stands at the other kerb, waving. Nobody saw how.
  kind:  a cocoa out of the door while you pass. From then on it stands there with the mug in its hand, in a warm light, and the
         sign says what lies ahead of you.
  wrong: one long step onto the roof. Until the next stop a face comes down at another window every few seconds, upside down, and
         knocks. At the stop it gets off, thanks everybody and walks away. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Words = require(ReplicatedStorage.Shared.Words) :: any
local Fx = require(script.Parent.Parent.Trouble.Fx)
local Puppet = require(script.Parent.Puppet) :: any

local Him = {}
Him.__index = Him
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin = math.pi, math.sin
local G = BusPlan.GROUND

-- cardboard with the name on it, held in front of the chest
local function sign(id: string, name: string?): Model
	local m = Instance.new("Model")
	local p = Fx.part(m, v3(2.24, 1.34, 0.03), CFrame.identity, Color3.fromRGB(206, 164, 112))
	p.Transparency = 1
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 150
	gui.LightInfluence = 1
	gui.MaxDistance = 260
	gui.Adornee = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.AnchorPoint, l.Position = Vector2.new(0.5, 0.5), UDim2.fromScale(0.5, 0.5)
	l.Size, l.Rotation = UDim2.fromScale(0.94, 0.9), -1.6
	l.Font = Enum.Font.PermanentMarker
	l.TextColor3 = Color3.fromRGB(58, 34, 40)
	l.TextWrapped, l.RichText = true, true
	l.TextSize = 38
	if name then
		local upper = string.upper(name)
		local text = Words.get(id, { KID = upper })
		l.Text = (string.gsub(text, upper, '<font size="74">' .. upper .. "</font>", 1))
	else
		-- a warning: every word of it counts
		l.TextSize = 52
		l.Text = Words.get(id)
	end
	l.Parent = gui
	gui.Parent = p
	m.WorldPivot = CFrame.identity
	return m
end

local WINDOWS = { 6, 2, 8, 4, 9, 1 }

function Him.new(kit: any, d: any, box: Instance): any
	local self: any = setmetatable({}, Him)
	self.kit, self.box, self.d = kit, box, d
	self.dist = d.dist or Fx.dist(kit) + 330
	self.t, self.mode, self.side = 0, "wait", 1
	-- a street lamp that is not quite working stands somewhere behind: an outline first, a face much later
	local p = Fx.part(box, Vector3.one * 0.1, cf(0, -400, 0), Color3.new(1, 1, 1))
	p.Transparency = 1
	local l = Instance.new("PointLight")
	l.Color, l.Range, l.Brightness, l.Shadows = Color3.fromRGB(196, 206, 255), 17, 0, false
	l.Parent = p
	self.lamp, self.light = p, l
	return self
end
-- the mug sits in the hand that asked for a lift, upright whatever the arm does, and it steams
local HAND = v3(0.1, -1.78, 0)
local function mug(him: any)
	him.joints = function(J: any, root: CFrame)
		local hand = (J.foreR or root) * HAND
		J.cup = cf(hand) * root.Rotation * cf(0, 0.12, -0.3)
	end
	him:hold("mug", "cup", CFrame.identity, Vector3.one * 2)
	him:hold("cocoa", "cup", CFrame.identity, Vector3.one * 2)
	him.steam = 0
end
local function steam(self: any, him: any, dt: number)
	if not him.steam then
		return
	end
	him.steam -= dt
	local J = him.f.J
	if him.steam < 0 and J and J.cup and J.cup.Position.Magnitude < 90 then
		him.steam = 0.3
		local way = v3(0, 1.4, Fx.speed(self.kit))
		Fx.fling(self.box, {
			n = 1,
			at = J.cup * v3(0, 0.6, 0),
			-- it goes back with the road like everything out there
			dir = way,
			speed = { way.Magnitude, way.Magnitude },
			cone = 0.02,
			size = { 0.3, 0.46 },
			color = { Color3.fromRGB(255, 240, 220) },
			life = { 0.9, 1.4 },
			grow = 2.2,
			clear = 0.45,
			shape = "smoke",
		})
	end
end
function Him.sign(self: any)
	-- the radio hums. The lamps think about it for half a second
	self.kit.sound("danger_hitch_hum", BusPlan.RADIO.Position)
	Fx.blink(self.kit, 0.45)
	task.spawn(function()
		local him = Puppet.new(self.kit, self.box, "hitchhiker", 1)
		if self.gone then
			him:destroy()
			return
		end
		local kid: string? = self.d.kid
		local f: any = him.f
		if self.d.kind then
			-- a friend: the mug of last time in its hand, and a warning instead of a name
			mug(him)
			if self.d.warn and Words.has(self.d.warn) then
				f:card(sign(self.d.warn))
			end
		elseif kid and Words.has(kid) then
			local name: string = Words.get(kid)
			-- everybody reads the same sentence
			local n = (#name * 7 + string.byte(name)) % 6 + 1
			f:card(sign("dng_hit_s" .. n, name))
		end
		self.him = him
	end)
end
-- the kid whose name it is, or anybody
local function speaker(self: any): (any, boolean)
	local s = self.kit.state()
	local any_: any = nil
	for _, r in if s then s.riders else {} do
		if r.rider.kid == self.d.kid then
			return r.rider.id, true
		end
		any_ = any_ or r.rider.id
	end
	return any_, false
end
function Him.here(self: any)
	if self.d.kind then
		self.kit.sound("danger_hitch_friend", v3(16, 4, -120))
		return
	end
	self.kit.sound("danger_hitch_seen", v3(16, 4, -120))
	local who, own = speaker(self)
	if who then
		self.kit.say("dng_hit_k" .. (if own then 1 else 2), who)
	end
end
-- somebody holds a cocoa out of the door; or it is a friend already, and waves from far away
function Him.kind(self: any, warn: string?)
	local f = self.him and self.him.f
	if self.d.kind then
		if f then
			f:wave(6)
			if warn and warn ~= self.d.warn and Words.has(warn) then
				f:card(sign(warn))
			end
		end
		return
	end
	self.warm, self.d.kind = true, true
	self.kit.sound("danger_hitch_cocoa", v3(14, 4, -16))
	if f then
		f:card(nil)
		mug(self.him)
	end
	Fx.fling(self.box, {
		n = 8,
		at = BusPlan.DOOR.Position + v3(5, 5, -3),
		spread = v3(1, 1, 1),
		speed = { 1, 3 },
		cone = 0.5,
		size = { 0.3, 0.7 },
		color = { Color3.fromRGB(255, 232, 196), Color3.fromRGB(250, 214, 168) },
		life = { 0.8, 1.4 },
		fall = -2,
		grow = 1.7,
		clear = 0.3,
		shape = "smoke",
	})
end
function Him.right(self: any)
	self.mode, self.t = "passed", 0
	if self.him then
		self.him.f:wave(3)
	end
end
function Him.wrong(self: any)
	self.mode, self.t, self.visit = "climb", 0, 0
	self.kit.sound("danger_hitch_step", v3(16, 4, -20))
end
function Him.step(self: any, dt: number): boolean?
	self.t += dt
	local him, t = self.him, self.t
	if not him then
		return self.mode ~= "wait" and t > 10
	end
	local frame = Fx.frame(self.kit, self.dist)
	local mode: string = self.mode
	if mode == "wait" or mode == "passed" or mode == "again" then
		local s: number = self.side
		local home = frame * cf(s * 15.6, G, -16)
		him:place(home * ang(0, s * (pi / 2 + 0.3), 0))
		if mode == "again" and home.Position.Z > -60 and not self.waved then
			self.waved = true
			him.f:wave(5)
		end
		him:step(dt)
		steam(self, him, dt)
		self.lamp.CFrame = home * cf(s * 2.4, 9, -2)
		local near = math.clamp((150 + home.Position.Z) / 50, 0, 1)
		local blink = if math.noise(self.t * 6, 3) > 0.34 then 0.15 else 1
		if self.d.kind then
			-- a good lamp for a good friend
			self.light.Color, blink = Color3.fromRGB(255, 190, 110), 1.1
		end
		self.light.Brightness = 2.2 * near * blink
		if mode == "passed" and self.d.kind and home.Position.Z > 60 then
			return true
		elseif mode == "passed" and home.Position.Z > 46 and t > 0.8 then
			-- it stood behind you. It stands in front of you
			self.dist, self.side, self.mode, self.t = Fx.dist(self.kit) + 210, -1, "again", 0
			self.kit.sound("danger_hitch_again", nil)
		elseif mode == "again" and (home.Position.Z > 60 or t > 16) then
			return true
		end
		return false
	end
	-- on the roof
	local state = self.kit.state()
	local over = state == nil or state.phase ~= "road"
	if mode == "climb" then
		-- one step, much too long for a person
		local k = Fx.ease(t / 1.1)
		local from, to = cf(15.6, G, -18) * ang(0, pi / 2, 0), cf(3, BusPlan.HEIGHT + 0.4, -8) * ang(0, pi, 0)
		if not self.stepped then
			self.stepped = true
			him:place(from)
		end
		him:step(dt, from:Lerp(to, k) * cf(0, sin(k * pi) * 5, 0) * from:Inverse())
		if t > 1.1 then
			self.mode, self.t = "roof", 0
			self.kit.sound("danger_hitch_roof", v3(3, 13, -8))
			local inside = self.kit.bus and self.kit.bus.inside
			if inside and inside.hop then
				inside:hop(1)
			end
			Fx.fling(self.box, {
				n = 14,
				at = v3(2, 12, -8),
				spread = v3(8, 0.2, 10),
				dir = v3(0, -1, 0),
				speed = { 0, 2 },
				size = { 0.08, 0.2 },
				color = { Color3.fromRGB(226, 206, 176) },
				life = { 0.7, 1.2 },
				fall = 14,
				floor = 0,
				shape = "chip",
			})
		end
	elseif mode == "roof" then
		if over then
			self.mode, self.t = "leave", 0
			him:place(cf(14, G, -30) * ang(0, pi / 2, 0))
			him.f:wave(4)
			return false
		end
		-- a visit takes 5 s: down, look, three knocks, up again
		local n = math.floor(t / 5)
		local u = t - n * 5
		if n ~= self.visit then
			self.visit = n
		end
		local at: CFrame
		if n % 3 == 0 then
			-- first of all the driver: to the right of the mirror and of the post in the windscreen, turned to the wheel
			at = cf(4.3, 0, -25) * ang(0, pi - 0.6, 0)
		else
			local w = BusPlan.WINDOWS[WINDOWS[n % #WINDOWS + 1]].at
			at = cf(w.Position.X + math.sign(w.Position.X) * 1.7, 0, w.Position.Z) * w.Rotation
		end
		local down = Fx.over(u / 0.7, 1.2) * (1 - Fx.ease((u - 3.9) / 0.5))
		-- its own place is upright with its feet at 0; hanging, the feet are above the roof and the face is at the window
		local up = cf(at.Position) * at.Rotation
		if self.shown ~= n then
			self.shown = n
			him:place(up)
		end
		local top = (if n % 3 == 0 then 15.9 else 15.3) + (1 - down) * 7
		local sway = sin(t * 2.4) * 0.04
		-- chin up, turned at the neck, or the brim of the hat hides the eyes
		local chin = cf(0, 7.4, 0) * ang(0.45, 0, 0) * cf(0, -7.4, 0)
		him:step(dt, up * cf(0, top, 0) * ang(0, 0, pi + sway) * chin * up:Inverse())
		for i, when in { 1.5, 2, 2.5 } do
			if u >= when and u - dt < when then
				self.kit.sound("danger_knock", at.Position + v3(0, 7, 0), 0.7 + i * 0.1)
			end
		end
	else
		-- off again, with thanks
		him:step(dt)
		return t > 7 or (state ~= nil and state.phase == "road" and t > 1)
	end
	return false
end
function Him.destroy(self: any)
	self.gone = true
	if self.him then
		self.him:destroy()
	end
end

return Him
