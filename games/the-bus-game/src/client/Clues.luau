--!strict
--[[ Clues: what you see of a fake that gets bolder and of its small mistakes (the rules: Shared/Sim/Bold, Sim/Tells). Ride tells it
everything; which kid is a fake it only knows from what everybody may see.
  Clues.new(kit) -> clues
  clues:slip(f, sign, seconds)     "feeler" comes up out of the cap, "patch": a flap of paper hangs from its cheek, "tail"
  clues:flicker(n, seconds?)       a lamp stutters. nil: it stops
  clues:whisper(f?, at, to?, seconds)  leans to the kid beside it. Without a figure: a thing that rattles
  clues:front(f, what)             it stands at the "wheel" or in the "door". front(nil): no longer
  clues:ail(f, want?)              what tells "cold" from "sick" in the face: a blue nose with a drop, or two red cheeks
  clues:step(dt, lit)              lit(n) -> is this lamp on in the rules? ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Shape = require(script.Parent.Folk.Shape)
local Mesh = require(script.Parent.Folk.Kit.Mesh)
local Frost = require(script.Parent.Folk.Frost)
local Folk = require(script.Parent.Folk)

local Clues = {}
Clues.__index = Clues
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos = math.sin, math.cos
local hex = Shape.hex
-- the jelly of the fakes (Folk/Grown/Alien) and the paper their disguise is made of
local TOP, MID, SPOT, PAPER, BACK = hex("B9F07C"), hex("5FCBA0"), hex("E4FFB4"), hex("FFF6E0"), hex("E9C98A")

local kept: { [string]: BasePart } = {}
local function once(key: string, make: () -> BasePart?): (BasePart?, CFrame)
	local part = kept[key]
	if not part then
		local new = make()
		if not new then
			return nil, cf()
		end
		kept[key], part = new, new
	end
	return part:Clone(), cf((part:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
end

-- a soft stalk with a knob, bent to one side. Its foot is at 0,0,0
local function feeler(): BasePart?
	local b = Mesh.new()
	b:tube({ v3(0, 0, 0), v3(0.05, 0.34, 0), v3(-0.02, 0.62, -0.02), v3(-0.2, 0.86, -0.05) }, function(t: number)
		return 0.085 - 0.035 * t
	end, 10, MID)
	b:blob(v3(0.34, 0.32, 0.34), 3, cf(-0.24, 0.98, -0.06), TOP)
	Shape.gloss(b, 0, v3(-0.24, 0.98, -0.06), v3(0.34, 0.32, 0.34), 0.5)
	return Shape.shine(b, "Feeler", 0.08)
end
-- a window of jelly in the cheek, and the paper that covered it hangs down from its lower edge and curls
local function patch(): BasePart?
	local b = Mesh.new()
	b:blob(v3(0.3, 0.3, 0.06), 3, cf(), TOP)
	b:blob(v3(0.09, 0.08, 0.03), 2, cf(0.05, 0.05, -0.03), SPOT)
	for i = 0, 4 do
		local k = i / 4
		b:box(
			v3(0.27 - k * 0.08, 0.075, 0.02),
			0.008,
			cf(0, -0.14 - k * 0.2, -0.04 - sin(k * 2.6) * 0.12) * ang(-0.5 - k * 1.6, 0, 0.06),
			if i % 2 == 0 then PAPER else BACK
		)
	end
	return Shape.shine(b, "Patch", 0.05)
end
-- comes round from behind the back and curls up at its side
local function tail(): BasePart?
	local b = Mesh.new()
	local way = {}
	for i = 0, 9 do
		local k = i / 9
		table.insert(way, v3(0.35 + sin(k * 3) * 0.55, -0.1 + k * k * 0.9, 0.42 - k * 0.75 + cos(k * 5) * 0.05))
	end
	b:tube(way, function(t: number)
		return 0.13 * (1 - t) + 0.05
	end, 10, MID)
	b:blob(v3(0.2, 0.2, 0.2), 2, cf(way[10]), TOP)
	return Shape.shine(b, "Tail", 0.08)
end

-- the stand-in figures of Plain cannot do everything
local function does(f: any, name: string, ...: any)
	local act = f and f[name]
	if type(act) == "function" then
		act(f, ...)
	end
end

-- a round red cheek with a paler rim and three small lines across it, as one draws them
local function cheek(): BasePart?
	local b = Mesh.new()
	b:blob(v3(0.34, 0.27, 0.05), 3, cf(), hex("F08A78"))
	b:blob(v3(0.25, 0.19, 0.05), 3, cf(0, 0, -0.012), hex("DE4B3F"))
	for i = -1, 1 do
		b:box(v3(0.022, 0.12, 0.02), 0.008, cf(i * 0.06, 0, -0.035) * ang(0, 0, -0.4), hex("A82E2A"))
	end
	return Shape.shine(b, "Cheek", 0.03)
end

function Clues.new(kit: any): any
	return setmetatable({ kit = kit, slips = {}, faces = {}, lamps = {}, talks = {}, stands = nil :: any }, Clues)
end

function Clues.slip(self: any, f: any, sign: string, seconds: number)
	local rig = f.rig
	if not rig or self.slips[f] then
		return
	end
	self.slips[f] = { t = 0, all = seconds }
	task.spawn(function()
		local part: BasePart?, off: CFrame, joint: string = nil, cf(), "head"
		if sign == "feeler" then
			part, off = once("feeler", feeler)
			off = cf(0.16, 1.24, 0.04) * off
		elseif sign == "patch" then
			part, off = once("patch", patch)
			local skull = rig.eyes and rig.eyes.skull
			off = (if skull then Shape.spot(skull, 0.4, 0.4, 0.01) else cf(0.4, 0.4, -0.5)) * off
		else
			part, off = once("tail", tail)
			joint = "body"
		end
		local slip = self.slips[f]
		if not part or not slip or f.gone then
			self.slips[f] = nil
			return
		end
		slip.piece, slip.off, slip.full = f:add(part, joint, off), off, part.Size
		self.kit.sound("folk_puff", f:head().Position, 0.35)
	end)
end
-- Folk.drop would take everything off that hangs on the same joint
local function takeOff(f: any, piece: any)
	local i = table.find(f.pieces, piece)
	if i then
		table.remove(f.pieces, i)
		piece.part:Destroy()
		for _, copy in piece.copies do
			copy:Destroy()
		end
		f.parts = nil
	end
end
function Clues.ail(self: any, f: any, want: string?)
	local have = self.faces[f]
	if have and have.want == want or not have and not want or not f.rig then
		return
	end
	if have then
		self.faces[f] = nil
		for _, piece in have.pieces do
			takeOff(f, piece)
		end
	end
	if not want then
		return
	end
	local face = { want = want, pieces = {} }
	self.faces[f] = face
	task.spawn(function()
		local list: { { part: BasePart?, off: CFrame } } = {}
		if want == "cold" and f.rig.tip then
			local nose = Frost.nose(f.rig, false)
			table.insert(list, { part = nose, off = cf((nose:GetAttribute("Offset") :: Vector3?) or Vector3.zero) })
		elseif want == "sick" then
			local skull = f.rig.eyes and f.rig.eyes.skull
			for side = -1, 1, 2 do
				local part, off = once("cheek", cheek)
				local at = if skull then Shape.spot(skull, side * 0.42, 0.42, 0.012) else cf(side * 0.42, 0.42, -0.5)
				table.insert(list, { part = part, off = at * off })
			end
		end
		for _, x in list do
			if x.part and self.faces[f] == face and not f.gone then
				local piece: any = f:add(x.part, "head", x.off)
				table.insert(face.pieces, piece)
			end
		end
	end)
end
local function stepSlips(self: any, dt: number)
	for f, s in self.slips do
		if f.gone or f.was then
			self.slips[f] = nil
			continue
		end
		if not s.piece then
			continue
		end
		s.t += dt
		-- up with a wobble, away quickly, before it thinks anybody has seen it
		local k = math.clamp(s.t / 0.35, 0, 1) * math.clamp((s.all - s.t) / 0.2, 0, 1)
		s.piece.base = s.full * math.max(0.02, k)
		f.sized = true
		s.piece.off = s.off * ang(0, 0, sin(s.t * 9) * 0.05)
		if s.t > s.all then
			takeOff(f, s.piece)
			self.slips[f] = nil
		end
	end
end

function Clues.flicker(self: any, n: number, seconds: number?)
	self.lamps[n] = seconds and { t = 0, all = seconds, next = 0, on = true } or nil
	if not seconds then
		self.ends = n
	end
end
local function stepLamps(self: any, dt: number, lit: (number) -> boolean)
	local inside = self.kit.bus and self.kit.bus.inside
	if not inside or not inside.lamp then
		return
	end
	if self.ends then
		inside:lamp(self.ends, if lit(self.ends) then 1 else 0)
		self.ends = nil
	end
	for n, l in self.lamps do
		l.t += dt
		if l.t > l.all or not lit(n) then
			self.lamps[n] = nil
			inside:lamp(n, if lit(n) then 1 else 0)
		elseif l.t > l.next then
			l.on = not l.on
			-- slowly at first, then faster and faster
			l.next = l.t + (if l.on then 0.55 - 0.35 * l.t / l.all else 0.12)
			inside:lamp(n, if l.on then 1 else 0.25)
			if not l.on then
				self.kit.sound("lamps_flicker", BusPlan.LAMPS[n], 0.5)
			end
		end
	end
end

function Clues.whisper(self: any, f: any?, at: Vector3, seconds: number)
	Folk.glance(at, seconds)
	table.insert(self.talks, { f = f, at = at, t = 0, all = seconds, next = 0 })
	does(f, "talk", seconds)
end
function Clues.front(self: any, f: any?, what: string?)
	self.stands = if f then { f = f, what = what, next = 0, t = 0 } else nil
end
local function stepTalks(self: any, dt: number)
	for i = #self.talks, 1, -1 do
		local w = self.talks[i]
		w.t += dt
		if w.t > w.all or w.f and w.f.gone then
			table.remove(self.talks, i)
		elseif w.t > w.next then
			w.next = w.t + 0.9
			self.kit.sound(if w.f then "kid_murmur" else "alien_squeak", w.at, 0.6)
		end
	end
	local s = self.stands
	if s then
		s.t += dt
		if s.f.gone then
			self.stands = nil
		elseif s.t > s.next then
			s.next = s.t + 2.6
			if s.what == "wheel" then
				self.kit.sound("mischief_honk", BusPlan.DRIVER.Position)
			else
				self.kit.sound("door_creak", BusPlan.IN)
			end
			does(s.f, "giggle")
		end
	end
end

function Clues.step(self: any, dt: number, lit: (number) -> boolean)
	stepSlips(self, dt)
	for f in self.faces do
		if f.gone then
			self.faces[f] = nil
		end
	end
	stepLamps(self, dt, lit)
	stepTalks(self, dt)
end
-- a new trip: whatever was going on is over
function Clues.clear(self: any)
	self.lamps, self.talks, self.stands, self.slips = {}, {}, nil, {}
	self.faces = {}
end

return Clues
