--!strict
--!native
--[[ Paws: what you see of yourself: two yellow sleeves with your own paws, five small buttons on the left one, what you carry, and
the edge of your hood. They hang from the camera, small and near, so that no bench cuts through them.

  Paws.kit                  set by the glue
  Paws.item(item?)  Paws.work(job?)  Paws.wheel(steer, slow)  Paws.arms(on)  Paws.courage(k, top)  Paws.curl(on)
  Paws.sticky(seconds)  Paws.point()  Paws.step(camera, dt) ]]
local client = script.Parent.Parent
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Art = require(client.Bus.Inside.Art)
local Paint = require(client.Road.Kit.Paint)
local Animals = require(script.Parent.Animals)
local Coat = require(script.Parent.Coat)
local Figure = require(script.Parent.Figure)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos, abs, exp = math.pi, math.sin, math.cos, math.abs, math.exp
local clamp = math.clamp
local SIZE = 0.32 -- how big a sleeve is near the eye
local NEAR = 0.6 -- all of it is drawn this much smaller and nearer: the same picture, but it hardly ever meets a door
local WHEEL = 0.66 -- and out at the wheel
local FORE = Figure.FORE
local RIM = 1.25

local Paws: any = { kit = nil, item_ = nil }

type Bit = { part: BasePart, off: Vector3, base: Vector3 }
type Arm = {
	s: number,
	upper: Bit,
	fore: Bit,
	cuff: Bit,
	paw: Bit,
	shut: Bit, -- the same paw around something
	grip: CFrame?, -- how it lies while it holds something
	closed: number,
	goo: Bit?,
	at: Vector3, -- the wrist, in the space of the camera
	vel: Vector3,
	from: Vector3, -- the elbow
	turn: CFrame,
	size: number,
}
local arms: { Arm }? = nil
local buttons: { Bit } = {}
local strap: Bit? = nil
local model: Model? = nil
local worn: string? = nil -- which animal and stripe the paws belong to
local making = false
local me = { k = 100, top = 100, shown = 100, round = false, drive = 0, steer = 0, open = false }
local item: string? = nil
local how: { any }? = nil
local held: Model? = nil
local wish = 0
local job: string? = nil
local seen = 0 -- the buttons of courage are looked at so long
local gooey = 0
local take = 0 -- a reach forward when something new is in the paw
local flinch = 0
local time, walkT, walk = 0, 0, 0
local lastAt: Vector3? = nil
local lastLook: CFrame? = nil
local lagX, lagY = 0, 0

-- what I carry: where it is (parts of the half picture across and up, studs away), how big, how it is turned, one paw or two
type Hold = {
	x: number,
	y: number,
	z: number,
	k: number,
	turn: CFrame,
	two: boolean,
	grip: Vector3,
	other: Vector3,
	thumb: Vector3?, -- where the thumb points, in the space of the camera. Up when nothing is said
}
local HOLD: { [string]: Hold } = {
	cocoa = {
		x = 0.42,
		y = -0.66,
		z = -1.12,
		k = 0.54,
		turn = ang(-0.12, 0.25, 0),
		two = false,
		grip = v3(0.235, 0.0, 0),
		other = Vector3.zero,
	},
	bread = {
		x = 0.44,
		y = -0.78,
		z = -1.12,
		k = 0.36,
		turn = ang(0.2, 0.5, 0),
		two = false,
		grip = v3(0.16, 0.06, 0.05),
		other = Vector3.zero,
	},
	blanket = {
		x = 0.16,
		y = -1.02,
		z = -1.15,
		k = 0.56,
		turn = ang(0.34, 0.12, 0),
		two = true,
		grip = v3(0.29, 0.1, 0.04),
		other = v3(-0.29, 0.1, 0.04),
	},
	wet = {
		x = 0.1,
		y = -0.74,
		z = -1.15,
		k = 0.4,
		turn = ang(0.25, 0.1, 0),
		two = true,
		grip = v3(0.27, 0.08, 0.04),
		other = v3(-0.27, 0.08, 0.04),
	},
	mop = {
		x = 0.62,
		y = -1.75,
		z = -1.35,
		k = 0.46,
		turn = ang(-0.16, 0.2, -0.2),
		two = false,
		grip = v3(0.02, 0.98, 0.1),
		other = Vector3.zero,
	},
	extinguisher = {
		x = 0.5,
		y = -1.24,
		z = -1.25,
		k = 0.5,
		turn = ang(0.1, 0.25, 0.04),
		two = false,
		grip = v3(0.06, 0.72, 0.1),
		other = Vector3.zero,
		thumb = v3(-0.35, 0.25, -1),
	},
	part = {
		x = 0.12,
		y = -1.3,
		z = -1.35,
		k = 0.46,
		turn = ang(0.2, 0.2, 0),
		two = true,
		grip = v3(0.4, 0.3, 0.04),
		other = v3(-0.4, 0.3, 0.04),
	},
	plank = {
		x = 0.3,
		y = -1.0,
		z = -1.3,
		k = 0.3,
		turn = ang(0.1, 1.2, 0),
		two = true,
		grip = v3(0.3, 0.02, 0.04),
		other = v3(-0.42, 0.02, 0.04),
	},
	can = {
		x = 0.5,
		y = -1.2,
		z = -1.25,
		k = 0.42,
		turn = ang(0.1, 0.3, 0),
		two = false,
		grip = v3(0.04, 0.4, 0.08),
		other = Vector3.zero,
	},
}
HOLD.broom, HOLD.cork, HOLD.nozzle = HOLD.mop, HOLD.bread, HOLD.can

-- ---------------------------------------------------------------- making them
local function bit(template: MeshPart?, parent: Instance, k: number, color: Color3?): Bit
	local part: BasePart = if template then template:Clone() else Instance.new("Part")
	if not template then
		part.Transparency = 1
	elseif color then
		part.Color = color
	end
	part.Anchored, part.CanCollide, part.CanTouch, part.CanQuery, part.CastShadow = true, false, false, false, false
	part.CFrame = cf(0, -400, 0)
	part.Parent = parent
	return { part = part, off = ((part:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * k, base = part.Size * k }
end
local function mine(): (string, number)
	local kit = Paws.kit
	local state = kit and kit.state()
	if state then
		for _, m in state.crew do
			if m.user == kit.me.UserId then
				return m.animal, m.stripe
			end
		end
	end
	return "bear", 1
end
Paws.mine = mine
local function dress()
	local animal, stripe = mine()
	local key = animal .. stripe
	if key == worn or making then
		return
	end
	making = true
	task.spawn(function()
		local ok, err = pcall(function()
			local name = if Animals.SPEC[animal] then animal else "bear"
			local set, coat = Animals.get(name), Coat.get()
			local m = Instance.new("Model")
			m.Name = "MyPaws"
			local band = Art.STRIPES[stripe] or Art.STRIPES[1]
			local list: { Arm } = {}
			for i, s in { -1, 1 } do
				list[i] = {
					s = s,
					upper = bit(coat.upper, m, Figure.THICK),
					fore = bit(coat.fore, m, Figure.THICK),
					cuff = bit(coat.cuff, m, Figure.THICK, band),
					paw = bit(if s > 0 then set.right else set.left, m, Animals.SPEC[name].paw),
					shut = bit(if s > 0 then set.rightShut else set.leftShut, m, Animals.SPEC[name].paw),
					grip = nil,
					closed = 0,
					goo = nil,
					at = v3(s * 0.8, -1.4, -1),
					vel = Vector3.zero,
					from = v3(s * 1.2, -1.6, -0.6),
					turn = CFrame.identity,
					size = SIZE,
				}
			end
			table.clear(buttons)
			strap = bit(coat.strap, m, 1)
			for i = 1, 5 do
				buttons[i] = bit(coat.button, m, 0.36)
			end
			m.Parent = Paws.kit.parent
			if model then
				model:Destroy()
			end
			model, arms = m, list
		end)
		if not ok then
			warn("[Crew] paws: " .. tostring(err))
		end
		worn, making = key, false
	end)
end

-- ---------------------------------------------------------------- the hood, seen from inside: folds of lining, a thick rim, a cord
local gui: ScreenGui? = nil
local hood: ImageLabel? = nil
local open = 3.2 -- how far its hole is spread; at 1 you look through a hole
local openV = 0
local function hoodPicture(): Content?
	return Art.once("hood", function()
		local w, h = 384, 216
		return Paint.image(w, h, function(px: number, py: number)
			local x, y = (px - w / 2) / (w / 2), (py - h / 2) / (h / 2)
			local a = math.atan2(y, x)
			local wave = sin(a * 14 + sin(a * 3) * 1.4)
			local r = ((abs(x) / 0.44) ^ 2.3 + (abs(y) / 0.56) ^ 2.3) ^ (1 / 2.3)
			local d = r - 1 - wave * 0.022
			-- a soft shadow before the cloth begins
			if d < 0 then
				return 0.1, 0.05, 0.04, 0.5 * Paint.smooth(-0.24, 0, d) ^ 2
			end
			local rim = Paint.smooth(0.2, 0.17, d)
			local round = math.sqrt(math.max(0, 1 - ((d - 0.09) / 0.1) ^ 2))
			local fold = 0.5 + 0.5 * wave
			local deep = clamp(1 - (d - 0.18) * 0.62, 0.2, 1)
			local lining = (0.5 + 0.5 * fold) * deep
			local cr, cg, cb = 0.82 * lining, 0.47 * lining, 0.15 * lining
			local lit = 0.52 + 0.5 * round * (0.8 - y * 0.25)
			cr, cg, cb = cr + (0.99 * lit - cr) * rim, cg + (0.76 * lit - cg) * rim, cb + (0.2 * lit - cb) * rim
			-- the cord in the seam behind the rim, a stitch every few degrees
			local cord = Paint.smooth(0.04, 0.014, abs(d - 0.215)) * (0.76 + 0.24 * sin(a * 48))
			cr, cg, cb = cr + (0.96 - cr) * cord, cg + (0.88 - cg) * cord, cb + (0.72 - cb) * cord
			local seam = Paint.smooth(0.022, 0.006, abs(d - 0.06)) * Paint.smooth(-0.3, 0.1, sin(a * 40))
			cr, cg, cb = cr + (1 - cr) * seam * 0.6, cg + (0.94 - cg) * seam * 0.6, cb + (0.78 - cb) * seam * 0.6
			return cr, cg, cb, 0.5 + 0.5 * Paint.smooth(0, 0.035, d)
		end)
	end)
end
local function makeHood()
	local g = Instance.new("ScreenGui")
	g.Name, g.IgnoreGuiInset, g.ResetOnSpawn, g.DisplayOrder, g.Enabled = "Hood", true, false, 1, false
	g.ScreenInsets = Enum.ScreenInsets.None
	local label = Instance.new("ImageLabel")
	label.BackgroundTransparency = 1
	label.AnchorPoint = Vector2.new(0.5, 0.5)
	label.Position = UDim2.fromScale(0.5, 0.5)
	label.Size = UDim2.fromScale(3, 3)
	label.Parent = g
	gui, hood = g, label
	local home = Paws.kit.me:FindFirstChildOfClass("PlayerGui")
	g.Parent = home
	task.spawn(function()
		(label :: any).ImageContent = hoodPicture()
	end)
end

-- ---------------------------------------------------------------- what the glue tells
function Paws.item(new: string?)
	item = new
	wish += 1
	local mineNow = wish
	if held then
		held:Destroy()
		held = nil
	end
	how = if new then HOLD[new] :: any else nil
	take = 1
	if not new or not how or not Paws.kit then
		return
	end
	task.spawn(function()
		local make: any = Paws.item_
		local m: Model? = if make then (make :: any)(Paws.kit, new) else nil
		if not m then
			return
		end
		if wish ~= mineNow then
			m:Destroy()
			return
		end
		pcall(m.ScaleTo, m, (how :: any).k * NEAR)
		for _, p in m:GetDescendants() do
			if p:IsA("BasePart") then
				p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			end
		end
		m.Parent = Paws.kit.parent
		held = m
	end)
end
-- Ride calls this one and `sticky` as methods, the others as plain functions: both ways are right
function Paws.work(a: any, b: any?)
	local new = if a == Paws then b else a
	job = if type(new) == "string" then new else nil
	-- who lays planks over the mud has one in the paws
	local state = Paws.kit and Paws.kit.state()
	local planks = job == "work" and state ~= nil and state.work ~= nil and state.work.id == "mud"
	if planks and not item then
		Paws.item("plank")
	elseif not planks and item == "plank" then
		Paws.item(nil)
	end
end
function Paws.wheel(steer: number, _: boolean?)
	me.steer = steer
end
function Paws.arms(on: boolean)
	me.open = on
end
function Paws.courage(k: number, top: number)
	if k <= me.k - 12 then
		flinch = 1
	end
	if math.abs(k - me.k) >= 4 then
		seen = 2.6
	end
	me.k, me.top = k, top
end
function Paws.curl(on: boolean)
	me.round = on
	openV = if on then -14 else 12
end
function Paws.sticky(a: any, b: any?)
	gooey = tonumber(if a == Paws then b else a) or 0
end
-- a paw goes out to a thing and comes back: with it, when there is something to take
local out: { at: Vector3, t: number, long: number }? = nil
function Paws.reach(at: Vector3, long: number?)
	out = { at = at, t = 0, long = long or 0.42 }
end
-- where the work is, while a button is held
local workAt: Vector3? = nil
function Paws.workAt(at: Vector3?)
	workAt = at
end
local pointing = 0
function Paws.point()
	pointing = 0.9
end

-- ---------------------------------------------------------------- one frame
local parts: { BasePart }, frames: { CFrame } = {}, {}
local function place(b: Bit, at: CFrame, k: number, stretch: number?)
	local size = b.base * k
	if stretch then
		size *= v3(1, stretch, 1)
	end
	if (b.part.Size - size).Magnitude > 0.0015 then
		b.part.Size = size
	end
	table.insert(parts, b.part)
	table.insert(frames, at * cf(b.off * k * v3(1, stretch or 1, 1)))
end

local function stepHood(dt: number)
	if not Paws.kit then
		return
	end
	if not gui then
		makeHood()
	end
	-- below 40 it creeps in from the edges, at most a fifth of the picture; as a ball you look out through the hole
	local fear = clamp((40 - me.k) / 40, 0, 1)
	local to = if me.round then 1.06 elseif me.k < 40 then 2.62 - 0.46 * fear else 3.3
	openV += ((to - open) * (if me.round then 210 else 60) - openV * (if me.round then 17 else 11)) * dt
	open = clamp(open + openV * dt, 0.7, 3.6)
	local g, label = gui, hood
	if g and label then
		g.Enabled = open < 2.9
		local breath = if me.round or me.k < 40 then sin(time * 2.4) * 0.012 else 0
		local shake = if me.round or me.k < 40 then sin(time * 43) * 0.0016 * (0.4 + fear) else 0
		label.Size = UDim2.fromScale(open * (1 + breath), open * (1 - breath))
		label.Position = UDim2.fromScale(0.5 + shake, 0.5 + sin(time * 1.2) * 0.006)
	end
end

-- the wrist of a paw that holds something at `grip`: as far behind it as the palm is long
local function wristAt(grip: Vector3, from: Vector3, thumb: Vector3, s: number, size: number): Vector3
	local y = (from - grip).Unit
	local z = -(thumb - y * thumb:Dot(y)).Unit
	return grip - (y:Cross(z) * Animals.HOLD.X * s + y * Animals.HOLD.Y) * size * 1.08
end

function Paws.step(camera: Camera, dt: number)
	if dt <= 0 then
		return
	end
	time += dt
	stepHood(dt)
	dress()
	local both, m = arms, model
	if not both or not m then
		return
	end
	local cam = camera.CFrame
	local tall = math.tan(math.rad(camera.FieldOfView) / 2)
	local view = camera.ViewportSize
	-- a very wide picture (a phone) keeps the paws near its middle half
	local wide = tall * math.min(view.X / math.max(view.Y, 1), 1.95)
	-- steps
	local at = cam.Position
	local moved = if lastAt then ((at - lastAt) * v3(1, 0, 1)).Magnitude else 0
	lastAt = at
	if moved < 3 then
		walkT += moved / 3.6 * pi
	end
	walk += (clamp(moved / math.max(dt, 1e-3) / 13, 0, 1) - walk) * (1 - exp(-dt * 9))
	-- they come a little later than the look
	if lastLook then
		local rx, ry = lastLook:ToObjectSpace(cam):ToOrientation()
		lagX = clamp(lagX + ry * 0.55, -0.24, 0.24)
		lagY = clamp(lagY + rx * 0.5, -0.2, 0.2)
	end
	lastLook = cam
	lagX *= exp(-dt * 9)
	lagY *= exp(-dt * 9)
	take = math.max(0, take - dt * 3.2)
	flinch = math.max(0, flinch - dt * 1.6)
	pointing = math.max(0, pointing - dt)
	seen = math.max(0, seen - dt)
	if out then
		out.t += dt
		if out.t > out.long then
			out = nil
		end
	end
	-- a place in the world as my arm reaches it: never longer than the arm, never through my own nose
	local function reachTo(at_: Vector3, s: number): Vector3
		local p = cam:PointToObjectSpace(at_)
		if p.Z > -0.4 then
			p = v3(p.X, p.Y, -0.4)
		end
		-- not further than an arm reaches: a stretched sleeve looks like a hose
		local q = p.Unit * clamp(p.Magnitude, 1.2, 1.6)
		-- each paw stays on its own side and below the middle: a sleeve never fills the picture
		return v3(s * math.max(q.X * s, 0.1), math.min(q.Y, -0.2), math.min(q.Z, -1))
	end
	gooey = math.max(0, gooey - dt)
	local kit = Paws.kit
	local state = kit and kit.state()
	local driving = state ~= nil and state.driver == kit.me.UserId and not me.round
	local wheel = kit and kit.bus and kit.bus.inside and kit.bus.inside.wheel
	-- only once I sit there: on the way to the seat the sleeves would lie across the cab with nobody in them
	local seat = BusPlan.DRIVER.Position
	local sits = v3(cam.X - seat.X, 0, cam.Z - seat.Z).Magnitude < 1.9
	me.drive += ((if driving and wheel and sits then 1 else 0) - me.drive) * (1 - exp(-dt * (if sits then 8 else 30)))
	local shake = if me.k < 40 then 0.012 * (1 - me.k / 60) else 0
	-- out at the wheel everything is where it really is
	local g = NEAR + (1 - NEAR) * me.drive
	local function world(at_: CFrame): CFrame
		return cam * (at_.Rotation + at_.Position * g)
	end
	table.clear(parts)
	table.clear(frames)
	-- a place on the picture: x and y in halves of it, `far` studs away
	local function spot(x: number, y: number, far: number): Vector3
		return v3(x * wide * far, y * tall * far, -far)
	end
	local kind = if job then string.match(job, "^%a+") else nil
	local h: any = if held then how :: any else nil
	-- what I hold
	local thing: any = nil
	if h then
		local up, side, tilt = 0, 0, CFrame.identity
		if kind == "drink" then
			local k = 0.5 + 0.5 * sin(time * 3)
			up, side, tilt = 0.62, -0.42, ang(-0.5 - 0.35 * k, 0, 0)
		elseif kind == "mess" then
			side, tilt = sin(time * 7) * 0.16 - 0.2, ang(0, 0, sin(time * 7 + 0.6) * 0.16)
		elseif item == "plank" then
			-- lifted and pushed into its place, again and again
			local push = 0.5 + 0.5 * sin(time * 5.2)
			up, tilt = 0.08 - push * 0.14, ang(-0.12 * push, 0, 0)
		elseif kind == "fire" then
			side, up = sin(time * 41) * 0.012 - 0.12, 0.12 + sin(time * 37) * 0.012
		end
		local p = spot(h.x + side, h.y + up, -h.z)
		p += v3(sin(walkT) * 0.02 * walk - lagX * 0.6, -abs(cos(walkT)) * 0.028 * walk + lagY * 0.6, 0)
		p += v3(0, -0.5 * take * take, 0)
		thing = cf(p) * ang(lagY * 0.5, lagX * 0.7, sin(walkT) * 0.03 * walk) * h.turn * tilt
	end
	for _, a in both do
		local s = a.s
		-- empty paws are out of the picture. The left sleeve comes up when my courage changes, and stays while it is low
		local look = s < 0 and (seen > 0 or me.k < 30)
		local to = if look then spot(-0.56, -0.62 + sin(time * 1.4) * 0.008, 1.16) else spot(s * 0.62, -1.75, 1.05)
		local from: any = to + v3(s * 0.34, -0.4, 0.42)
		local grips = false
		local thumbs: Vector3 = v3(0, 1, 0)
		local turn = CFrame.identity
		local size = SIZE
		local stiff = 160
		if thing and h and (s > 0 or h.two) then
			local grip = if s > 0 then h.grip else h.other
			to = thing * grip
			from = to + v3(s * 0.3, -0.42, 0.5)
			to = wristAt(to, from, h.thumb or v3(0, 1, 0), s, SIZE)
			from = to + v3(s * 0.3, -0.42, 0.5)
			stiff = 420
			grips = true
			if h.thumb then
				thumbs = h.thumb :: any
			end
		elseif item == "alien" or item == "kid" then
			-- one paw on each side of it
			to = spot(s * 0.34 + 0.06, -0.62 + sin(time * (if item == "alien" then 12 else 1.5) + s) * 0.012, 1.5)
			from = to + v3(s * 0.42, -0.4, 0.5)
		end
		if me.open and not thing then
			to = spot(s * 0.56, -0.42 + sin(time * 4 + s) * 0.02, 1.25)
			from = to + v3(s * 0.34, -0.42, 0.36)
			turn = ang(0, s * 0.7, 0)
		end
		if gooey > 0 and not thing then
			to = spot(s * 0.44, -0.5 + sin(time * 9 + s) * 0.012, 1.2)
			from = to + v3(s * 0.32, -0.44, 0.4)
		end
		if pointing > 0 and s > 0 and not thing then
			to = spot(0.24, -0.34, 1.42)
			from = to + v3(0.36, -0.42, 0.5)
		end
		if kind and kind ~= "drink" and not (thing and (s > 0 or item == "plank")) then
			local k = sin(time * 9 + (if s > 0 then 0 else pi))
			local there = workAt and reachTo(workAt :: Vector3, s)
			if kind == "sing" then
				to = spot(s * 0.5, -0.4 + sin(time * 2.6 + s) * 0.12, 1.2)
			elseif kind == "mess" then
				-- on the floor, round and round
				to = (there or spot(0, -0.8, 1.6)) + v3(cos(time * 8) * 0.16 + s * 0.12, 0, sin(time * 8) * 0.12)
			elseif kind == "lamp" or kind == "window" or kind == "curtain" or kind == "lever" then
				if s > 0 then
					to = (there or spot(0.16, -0.06, 1.35)) + v3(sin(time * 12) * 0.03, 0, 0)
				end
				grips = s > 0
			elseif kind == "up" then
				local p = 0.5 + 0.5 * sin(time * 4)
				to = (there or spot(0, -0.5, 1.4)) + v3(s * (0.16 + p * 0.14), p * 0.12, 0)
			elseif kind == "kid" or kind == "stay" then
				-- a pat
				to = (there or spot(0, -0.5, 1.4)) + v3(s * 0.2, if s > 0 then abs(sin(time * 4)) * 0.09 else -0.05, 0)
			elseif kind == "fire" then
				to = if s < 0 then spot(0.14, -0.6 + k * 0.02, 1.2) else to
			else
				local p = sin(time * 5.2)
				to = (there or spot(0, -0.46, 1.4)) + v3(s * 0.15, -p * 0.05, p * 0.12)
				grips = true
			end
			from = to + v3(s * 0.52, -0.5, 0.36)
		end
		local o = out
		if o and not driving and (s > 0 or item == "alien" or item == "kid") then
			-- quick out, a little slower back, and it closes when it is there
			local q = o.t / o.long
			local far = if q < 0.42 then 1 - (1 - q / 0.42) ^ 3 else 1 - ((q - 0.42) / 0.58) ^ 2
			local goal = reachTo(o.at, s)
			to = to:Lerp(goal, far)
			from = from:Lerp(goal + v3(s * 0.44, -0.46, 0.46), far)
			stiff = 900
			grips = grips and q > 0.5 or q > 0.36
		end
		-- my own steps, my look, my fear
		to += v3(-lagX + sin(time * 47) * shake, lagY + abs(cos(walkT)) * -0.014 * walk, flinch * 0.12)
		from += v3(-lagX * 0.6, lagY * 0.6, 0)
		if me.round then
			to = spot(s * 0.3, -1.7, 1.1)
			from = to + v3(s * 0.3, -0.4, 0.3)
		end
		if me.drive > 0.02 and wheel then
			-- ten to two, and they turn with the rim. Whoever holds the horn or the lever lets go with the right one
			local home: CFrame = wheel.home
			local rim = home * ang(0, 0, -me.steer * 1.5) * ang(0, 0, s * -0.92) * cf(0, RIM + 0.02, 0.16)
			local far = cam:PointToObjectSpace((rim * cf(s * 0.16, -0.12, 0.34)).Position)
			local el = cam:PointToObjectSpace(home.Position + v3(s * 2.2, -1.9, 2.7))
			local k = me.drive
			-- whoever turns round to the kids leaves the paws on the wheel: out of the picture
			local away = 1 - clamp((cam.LookVector:Dot((home.Position - cam.Position).Unit) - 0.3) / 0.3, 0, 1)
			far, el = far / g + v3(0, -2.5, 0) * away, el / g + v3(0, -2.5, 0) * away
			far = v3(far.X, far.Y, math.min(far.Z, -0.8))
			local along: Vector3 = cam:VectorToObjectSpace(rim.RightVector * -s)
			far = wristAt(far, el, along, s, WHEEL / g)
			if k > 0.5 then
				grips, thumbs = true, along
			end
			to, from = to:Lerp(far, k), from:Lerp(el, k)
			size = (SIZE * g + (WHEEL - SIZE * g) * k) / g
			stiff = if k > 0.9 then 900 else 300
			turn = turn:Lerp(ang(-0.5, s * 0.35, 0), k)
		end
		-- a spring, so that every change of mind is one movement
		local damp = 2 * math.sqrt(stiff) * 0.82
		local n = math.max(1, math.ceil(dt / 0.012))
		local sub = dt / n
		for _ = 1, n do
			a.vel += ((to - a.at) * stiff - a.vel * damp) * sub
			a.at += a.vel * sub
		end
		if (a.at - to).Magnitude > 3 then
			a.at, a.vel = to, Vector3.zero
		end
		a.from = a.from:Lerp(from, 1 - exp(-dt * 16))
		a.turn = a.turn:Lerp(turn, 1 - exp(-dt * 12))
		a.size += (size - a.size) * (1 - exp(-dt * 14))
		local w, small = a.at, a.size
		local k = small * g
		local dir = (a.from - w).Unit
		-- the sleeve lies so that its buttons look at me
		local back = v3(s * 0.35, -0.75, -0.5)
		local e = w + dir * FORE * small
		local F = world(Figure.aim(e, w, back))
		place(a.fore, F, k)
		place(a.cuff, F, k)
		-- the upper half goes on to my shoulder, however far that is: nobody sees where a sleeve ends
		local shoulder = v3(s * 0.62, -1.0, 0.35)
		if me.drive > 0.02 and wheel then
			-- at the wheel I sit still and only my head turns: the arms stay where they are
			local sat = cam:PointToObjectSpace(wheel.home.Position + v3(s * 1.15, -0.9, 3.3))
			shoulder = shoulder:Lerp(sat / g, me.drive)
		end
		local long = (shoulder - e).Magnitude
		place(a.upper, world(Figure.aim(shoulder, e, back)), k, math.max(1, long / (0.98 * small)))
		local P = F * cf(0, -FORE * k, 0) * a.turn
		if grips then
			-- the thumb where it belongs, the fingers away from the elbow, and the bar in the middle of the palm
			local back_ = -dir
			local z = -(thumbs - back_ * thumbs:Dot(back_)).Unit
			local y = -back_
			a.grip = CFrame.fromMatrix(w, y:Cross(z), y, z)
		else
			a.grip = nil
		end
		a.closed += ((if grips then 1 else 0) - a.closed) * (1 - exp(-dt * 24))
		local lies = a.grip
		if lies then
			P = world(lies)
		end
		local shut = a.closed > 0.5
		place(if shut then a.shut else a.paw, P, k)
		place(if shut then a.paw else a.shut, cam * cf(0, -60, 0), k)
		if gooey > 0 then
			if not a.goo then
				a.goo = bit(Figure.goo(), m, 1.05)
			end
			place(a.goo :: Bit, P * cf(0, -0.02, 0), k)
		elseif a.goo then
			a.goo.part:Destroy()
			a.goo = nil
		end
		if s < 0 then
			me.shown += (me.k - me.shown) * (1 - exp(-dt * 5))
			local on = F * ang(0, 0.16, 0) * cf(0, 0, -0.35 * k)
			if strap then
				place(strap :: Bit, on, k)
			end
			for i, b in buttons do
				place(b, on * cf(0, Coat.STRAP[i] * k, -0.03 * k), k)
				local beat = if me.k < 40 then 0.72 + 0.28 * sin(time * 9) else 1
				Figure.shine(b.part, i, me.shown, me.top, beat)
			end
		end
	end
	if thing and held then
		held:PivotTo(world(thing))
	end
	workspace:BulkMoveTo(parts, frames, Enum.BulkMoveMode.FireCFrameChanged)
end

return Paws
