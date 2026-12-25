--!strict
--[[ Rig: the one camera of the game. Roblox's own camera keeps working all the time and stays the player's real head; what
is SHOWN is that head, or a track, plus a rest that runs out (Sim/Glide). So every change of picture takes over place and
speed, also when somebody is put somewhere else by the server, sits down, climbs the ladder or leaves a third person view.

  Rig.before()                 before Roblox's camera: gives it its own head back
  Rig.after(dt)                after it: shows the picture. Everything that reads the camera comes later
  Rig.track(fn, seconds)       show fn(t) instead of the head: 7 numbers x y z pitch yaw roll fov. nil = back to the head
  Rig.owns(fn)                 is that track still the one that is shown
  Rig.turn(at, seconds)        turns the head to a place. The mouse keeps working meanwhile
  Rig.notice(at, seconds)      a gentle pull towards something. Ends as soon as the player looks around alone
  Rig.push(a, side)            what the bus does to a body: a = studs/s2 forwards, side = -1..1 in a bend
  Rig.nod(k)                   one small jolt
  Rig.way = fn(from, to)       a change of place that must not go straight on: how far to the side in the middle of it, or nil
  Rig.head, Rig.shown          where the head is, and what is on the screen ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Hands = require(script.Parent.Parent.Hands)

local Rig = {}
local abs, clamp, exp, rad = math.abs, math.clamp, math.exp, math.rad

export type Source = (number) -> { number }

Rig.head = CFrame.new(0, 5, -10)
Rig.shown = Rig.head
Rig.fov = Hands.FOV -- of what is on the screen
Rig.calm = false -- somebody asked for less movement
Rig.slow = 0 -- how much of the picture is not the head yet, 0 to 1
Rig.outside = false -- the picture is not what anybody sees: my paws and the button signs do not belong into it

local follow = Glide.follow(7, { [4] = true, [5] = true, [6] = true })
local source: Source? = nil
local sourceT = 0
local written: CFrame? = nil
local headAt: Vector3? = nil
local now = table.create(7, 0)
local flow = table.create(7, 0)
local wantTurn: Vector3? = nil
local turnFor = 0.5
local notice: { at: Vector3 | () -> Vector3?, left: number, mine: CFrame? }? = nil

-- the body: it nods when the bus brakes and leans in a bend
local nod, nodV, roll, rollV = 0, 0, 0, 0
local pushA, pushSide = 0, 0

function Rig.pose(at: Vector3, look: Vector3, tilt: number?, fov: number?, out: { number }?): { number }
	local o = out or table.create(7, 0)
	local d = look - at
	o[1], o[2], o[3] = at.X, at.Y, at.Z
	o[4] = math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z))
	o[5] = math.atan2(-d.X, -d.Z)
	o[6] = tilt or 0
	o[7] = fov or Hands.FOV
	return o
end

function Rig.track(fn: Source?, seconds: number)
	source, sourceT = fn, 0
	follow:switch(seconds)
end
-- is this still the track that is shown? Whoever took the picture gives it back only as long as it is theirs
function Rig.owns(fn: Source): boolean
	return source == fn
end
function Rig.tracking(): boolean
	return source ~= nil
end

function Rig.turn(at: Vector3, seconds: number)
	wantTurn, turnFor = at, seconds
	notice = nil
end
function Rig.notice(at: (Vector3 | () -> Vector3?)?, seconds: number?)
	notice = if at then { at = at, left = seconds or 2, mine = nil } else nil
end

function Rig.push(a: number, side: number)
	pushA, pushSide = a, side
end
function Rig.nod(k: number)
	nodV += k * (if Rig.calm then 0.1 else 1)
end

-- around something that stands in between, like the back of the driver's seat
Rig.way = nil :: ((Vector3, Vector3) -> Vector3?)?
local bow, bowT, bowFor = Vector3.zero, 1, 1

local function toward(from: CFrame, at: Vector3): CFrame
	local d = at - from.Position
	local yaw = math.atan2(-d.X, -d.Z)
	local pitch = clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -1.3, 1.3)
	return CFrame.new(from.Position) * CFrame.fromOrientation(pitch, yaw, 0)
end

function Rig.before(dt: number)
	local cam = workspace.CurrentCamera
	if cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local w = written
	local head = Rig.head
	if w and cam.CFrame ~= w then
		-- somebody else turned the picture (a stop, a test): the head turns by the same amount
		local p, y = cam.CFrame:ToOrientation()
		local wp, wy = w:ToOrientation()
		local hp, hy = head:ToOrientation()
		head = CFrame.new(head.Position) * CFrame.fromOrientation(clamp(hp + p - wp, -1.35, 1.35), hy + y - wy, 0)
	end
	local turn = wantTurn
	if turn then
		wantTurn = nil
		head = toward(head, turn)
		if not source then
			-- here and not in Rig.turn: the rest has to begin in the same frame as the new direction
			follow:switch(turnFor)
		end
	end
	local n = notice
	if n then
		n.left -= dt
		local mine = n.mine
		if mine and mine.LookVector:Dot(head.LookVector) < 0.99999 then
			notice = nil -- the player looks somewhere: leave them alone
		else
			local at = n.at
			local p: Vector3? = if type(at) == "function" then at() else at
			if p and n.left > 0 and (p - head.Position).Magnitude < 2.6 then
				n.mine = head -- it walks past right in front of my nose: do not spin round after it
			elseif p and n.left > 0 then
				local goal = toward(head, p)
				local k = (1 - exp(-dt * 3.2)) * math.min(1, n.left * 2)
				local hp, hy = head:ToOrientation()
				local gp, gy = goal:ToOrientation()
				gy = Glide.near(hy, gy)
				head = CFrame.new(head.Position) * CFrame.fromOrientation(hp + (gp - hp) * k, hy + (gy - hy) * k, 0)
				n.mine = head
			else
				notice = nil
			end
		end
	end
	Rig.head = head
	cam.CFrame = head
end

function Rig.after(dt: number)
	dt = clamp(dt, 1e-4, 0.1)
	local cam = workspace.CurrentCamera
	local head = cam.CFrame
	if cam.CameraType ~= Enum.CameraType.Custom then
		-- somebody else has the camera. We only remember it, so that we can take over softly
		local p, y, r = head:ToOrientation()
		now[1], now[2], now[3], now[4], now[5], now[6], now[7] = head.X, head.Y, head.Z, p, y, r, cam.FieldOfView
		follow.rest, follow.fresh = false, false
		table.clear(follow.x)
		table.clear(follow.v)
		for i = 1, 7 do
			follow.x[i], follow.v[i] = 0, 0
		end
		follow:show(now, dt)
		follow:switch(0.5)
		Rig.shown, written, headAt = head, nil, nil
		return
	end
	-- the head was put somewhere else: sat down, stood up, climbed, was called in
	local at = head.Position
	local before = headAt
	headAt = at
	if before and not source then
		local far = (at - before).Magnitude
		if far > 0.8 + 20 * dt then -- nobody walks that fast
			-- a slower change that is still on its way keeps its time
			local left = if follow.rest then 4.744 / follow.w else 0
			local seconds = math.max(clamp(0.36 + far * 0.012, 0.42, 1.2), left)
			local side = Rig.way and Rig.way(Rig.shown.Position, at)
			if side then
				seconds = math.max(seconds, 0.7)
				bow, bowT, bowFor = side, 0, seconds
			end
			follow:switch(seconds)
		end
	end
	Rig.head = head

	local s = source
	local speed: { number }? = nil
	if s then
		local a = s(sourceT)
		if follow.fresh then
			-- how fast the track is where it begins
			local x = table.clone(a)
			local b = s(sourceT + 0.02)
			for i = 1, 7 do
				flow[i] = (b[i] - x[i]) / 0.02
			end
			speed = flow
			a = x
		end
		table.move(a, 1, 7, 1, now)
		sourceT += dt
	else
		local p, y = head:ToOrientation()
		now[1], now[2], now[3], now[4], now[5], now[6], now[7] = at.X, at.Y, at.Z, p, y, 0, Hands.FOV
	end
	if bowT < bowFor then
		bowT += dt
		local k = math.sin(math.min(bowT / bowFor, 1) * math.pi) ^ 2
		now[1] += bow.X * k
		now[2] += bow.Y * k
		now[3] += bow.Z * k
	end
	local v = follow:show(now, dt, speed)

	-- a body in a bus: damped less than critical, so that it comes back once after the brake
	local soft = if Rig.calm then 0.1 else 1
	local goal = clamp(pushA / 60, -1, 1) * rad(2.1) * soft
	local n = math.max(1, math.ceil(dt / 0.02))
	for _ = 1, n do
		local h = dt / n
		nodV += ((goal - nod) * 52 - nodV * 5.4) * h
		nod += nodV * h
		rollV += ((-pushSide * rad(0.9) * soft - roll) * 30 - rollV * 6) * h
		roll += rollV * h
	end
	local inBus = if s then 0 else 1
	Rig.slow += (inBus - Rig.slow) * (1 - exp(-dt * 4))
	local k = Rig.slow
	local out = if s and Rig.outside then 1 else 0
	Hands.outside += (out - Hands.outside) * (1 - exp(-dt * (if out == 1 then 9 else 4)))

	local shown = CFrame.new(v[1], v[2], v[3]) * CFrame.fromOrientation(v[4], v[5], v[6])
	if abs(nod) > 1e-5 or abs(roll) > 1e-5 then
		-- the nod goes to the front of the bus, wherever I look
		local axis = shown:VectorToObjectSpace(Vector3.xAxis)
		shown = (shown + Vector3.new(roll * 1.2, -abs(nod) * 1.2, nod * 5) * k)
			* CFrame.fromAxisAngle(axis, nod * k)
			* CFrame.Angles(0, 0, roll * k * shown.LookVector.Z * -1)
	end
	if shown ~= head then
		cam.CFrame = shown
	end
	cam.FieldOfView = v[7]
	written = cam.CFrame
	Rig.shown, Rig.fov = cam.CFrame, v[7]
	-- what I hold comes along
	if Hands.shown then
		Hands.shown(cam.CFrame * head:Inverse())
	end
end

-- Straight into a picture, without a way there: only behind the wet glass or in the dark
function Rig.place()
	follow.started = false
end

function Rig.speed(): number
	local v = follow.speed
	return math.sqrt(v[1] * v[1] + v[2] * v[2] + v[3] * v[3])
end
function Rig.resting(): boolean
	return not follow.rest and source == nil
end
-- no other moment has the picture. My own view may still be on its way: a moment takes over from there, at that speed
function Rig.free(): boolean
	return source == nil
end

return Rig
