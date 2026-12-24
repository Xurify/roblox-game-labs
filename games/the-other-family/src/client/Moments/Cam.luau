--!strict
--[[ The only place that moves the camera. It always goes on from where it is, with the speed it has.

  Cam.base = function() -> (CFrame, fov)      your eyes; the camera sits there unless it is on its way
  Cam.way({ { t, at, yaw, pitch, fov }, ... }, idle?)   flies through these poses and rests at the last one
  Cam.home(seconds)     back to your eyes, wherever they are by then. You can look around meanwhile
  Cam.keep()            your eyes are about to be put somewhere else: the camera does not jump, it follows
  Cam.shift(from, to, scale)   the same picture in another place (small frame to big frame)
  Cam.rate              1; more = the way goes faster, after a key was pressed
  Cam.hold(seconds)     everything stops for a moment ]]
local Curve = require(script.Parent.Curve)
local Watch = require(script.Parent.Parent.Watch)

export type Key = { t: number, at: Vector3, yaw: number, pitch: number, fov: number }

local Cam = {
	base = function(): (CFrame, number)
		return CFrame.identity, 70
	end,
	rate = 1,
	want = 1,
	idle = 0,
	time = 0,
}

local eye = workspace.CurrentCamera
local now = { 0, 0, 0, 0, 0, 70 } -- x y z yaw pitch fov
local speed = { 0, 0, 0, 0, 0, 0 }
local way: ((number) -> ({ number }, { number }))? = nil
local length, clock = 0, 0
local off = { 0, 0, 0, 0, 0, 0 } -- how far the camera still is from your eyes
local fast = { 0, 0, 0, 0, 0, 0 }
local stiff = 9
local keep = false
local held = 0
local idleT = 0

local function near(a: number, b: number): number -- a turned by whole turns until it is close to b
	return b + (a - b + math.pi) % (2 * math.pi) - math.pi
end

function Cam.way(keys: { Key }, idle: number?)
	local times, poses = { 0 }, { table.clone(now) }
	local yaw = now[4]
	for _, k in keys do
		yaw = near(k.yaw, yaw)
		table.insert(times, k.t)
		table.insert(poses, { k.at.X, k.at.Y, k.at.Z, yaw, k.pitch, k.fov })
	end
	way = Curve.new(times, poses, table.clone(speed))
	length, clock = times[#times], 0
	Cam.idle, idleT = idle or 0, 0
	Cam.rate, Cam.want = 1, 1
end
function Cam.away(): boolean
	return way ~= nil
end
function Cam.left(): number
	return if way then math.max(0, length - clock) else 0
end

local function pose(): { number }
	local cf, fov = Cam.base()
	local x, y = cf:ToOrientation()
	return { cf.X, cf.Y, cf.Z, y, x, fov }
end

function Cam.home(seconds: number?)
	way = nil
	stiff = 5.6 / (seconds or 0.5)
	keep = true
end
function Cam.keep()
	keep = true
end
function Cam.hold(seconds: number)
	held = math.max(held, seconds)
end
function Cam.isHeld(): boolean
	return held > 0
end

function Cam.shift(from: CFrame, to: CFrame, scale: number)
	local turn = to.Rotation * from.Rotation:Inverse()
	local p = to * (from:PointToObjectSpace(Vector3.new(now[1], now[2], now[3])) * scale)
	local v = turn * Vector3.new(speed[1], speed[2], speed[3]) * scale
	local look = turn * (CFrame.Angles(0, now[4], 0) * CFrame.Angles(now[5], 0, 0)).LookVector
	now[1], now[2], now[3] = p.X, p.Y, p.Z
	speed[1], speed[2], speed[3] = v.X, v.Y, v.Z
	now[4] = near(math.atan2(-look.X, -look.Z), now[4])
	if Watch.trace then
		table.insert(Watch.trace, { shift = scale })
	end
end

function Cam.step(dt: number)
	Cam.time += dt
	Cam.rate += (Cam.want - Cam.rate) * (1 - math.exp(-9 * dt))
	local roll = 0
	local new = table.clone(now)
	if held > 0 then
		held -= dt
		local slow = dt * 0.06
		for c = 1, 6 do
			new[c] += speed[c] * slow
		end
		eye.CFrame = CFrame.new(new[1], new[2], new[3]) * CFrame.Angles(0, new[4], 0) * CFrame.Angles(new[5], 0, 0)
		now = new
		keep = true -- goes on from here
		return
	end
	local f = way
	if f then
		clock += dt * Cam.rate
		local p = f(math.min(clock, length))
		if Cam.idle > 0 and clock > length then
			-- hardly alive: swings in slowly, so the speed starts at nothing
			idleT += dt
		end
		local soft = 1 - math.exp(-idleT * 0.4)
		new = p
		new[1] += math.sin(idleT * 0.31) * Cam.idle * soft
		new[2] += math.sin(idleT * 0.23) * Cam.idle * 0.25 * soft
	else
		local b = pose()
		local cf = Cam.base()
		local _, _, z = cf:ToOrientation()
		roll = z
		if keep then
			keep = false
			for c = 1, 6 do
				off[c] = now[c] - b[c]
				fast[c] = speed[c]
			end
			off[4] = (off[4] + math.pi) % (2 * math.pi) - math.pi
		end
		-- a spring without swinging, solved exactly, so it is the same at 15 and at 240 frames
		local e = math.exp(-stiff * dt)
		for c = 1, 6 do
			local k = fast[c] + stiff * off[c]
			off[c], fast[c] = (off[c] + k * dt) * e, (fast[c] - stiff * k * dt) * e
			new[c] = b[c] + off[c]
		end
		new[4] = near(new[4], now[4])
	end
	for c = 1, 6 do
		speed[c] = if dt > 0.0001 then (new[c] - now[c]) / dt else speed[c]
	end
	now = new
	eye.CFrame = CFrame.new(new[1], new[2], new[3])
		* CFrame.Angles(0, new[4], 0)
		* CFrame.Angles(new[5], 0, 0)
		* CFrame.Angles(0, 0, roll)
	eye.FieldOfView = new[6]
	if Watch.trace then
		table.insert(Watch.trace, { dt = dt, p = table.clone(new), roll = roll, away = f ~= nil })
	end
end

-- the very first picture
function Cam.put(k: Key)
	now = { k.at.X, k.at.Y, k.at.Z, k.yaw, k.pitch, k.fov }
	speed = { 0, 0, 0, 0, 0, 0 }
	Cam.way({ { t = 0.05, at = k.at, yaw = k.yaw, pitch = k.pitch, fov = k.fov } }, 0)
end

return Cam
