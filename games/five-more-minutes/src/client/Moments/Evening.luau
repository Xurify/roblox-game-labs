--!strict
--[[ The camera and the cloth of every change in the evening. One pose runs into the next; nothing is cut, nothing fades to black.
  Evening.build(origin, bed)                sews blanket, sheet and ropes (yields); bed = middle of your bed from the origin
  Evening.home(dt, room) -> CFrame, fov     the clock; before that the title, until Evening.begin()
  Evening.begin()                           leaves the title
  Evening.fall(from, t, long, bed, spot) -> CFrame, fov       falling asleep: under the blanket, through the sheet, out of the sky
  Evening.floor(t, long) -> 0..1            how far down the bed is on that way
  Evening.wake(from, t, long, spot, room, thing) -> CFrame, fov
  Evening.join(phase, leap, cf, dt) -> CFrame     no jump of place or speed when the phase or `leap` changes; the last thing before the lens
  Evening.titled: boolean                   the title is still up
Times inside are written for a way of 5.5 s and stretch with the real one. ]]
local Client = script.Parent.Parent
local Eye = require(Client.Eye)
local Net = require(script.Parent.Net)
local Quilt = require(script.Parent.Quilt)
local Room = require(Client.Look.Room)

local Evening = {}
Evening.titled = true
Evening.built = false
Evening.height = nil :: number? -- 0 dream .. 1 room, when light and air must not follow the height of the camera

local clamp, rad = math.clamp, math.rad
local function smooth(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function smoother(k: number): number
	k = clamp(k, 0, 1)
	return k * k * k * (k * (k * 6 - 15) + 10)
end
local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end

local lies = 0 -- 0 you sit under the blanket, 1 you lie
local bed = CFrame.identity -- middle of your bed, on the floor of the room
local lantern = Instance.new("Part") -- the lamp, seen from under the blanket
lantern.Name = "Lantern"
lantern.Anchored, lantern.CanCollide, lantern.CanQuery, lantern.CanTouch = true, false, false, false
lantern.Transparency, lantern.Size = 1, Vector3.one * 0.2
local glow = Instance.new("PointLight")
glow.Color, glow.Shadows = Color3.fromRGB(255, 176, 96), false
glow.Parent = lantern

function Evening.build(origin: Vector3, at: Vector3, floor: number)
	bed = CFrame.new(origin + at + Vector3.new(0, floor, 0))
	Quilt.build(bed)
	Quilt.set(0, 0, 0)
	Quilt.show(Room.folder)
	Net.build(bed)
	Net.sheet(0)
	Evening.built = true
end

-- ---------------------------------------------------------------- the title and the clock
local TITLE = CFrame.lookAt(Vector3.new(0.7, 10.5, 8.5), Vector3.new(0, 3.1, 0.62))
local left = 0
function Evening.begin()
	if Evening.titled then
		Evening.titled = false
		left = 0
	end
end
function Evening.home(dt: number, room: Vector3): (CFrame, number)
	left += dt
	Evening.height = nil
	local home = Eye.home(room)
	local k = if Evening.titled then 0 else smoother(left / 1.25)
	Room.front(0.22 + 0.78 * k) -- the title is lit by the lamp alone
	local cf = home
	if k < 1 then
		local t = os.clock()
		local drift = CFrame.new(math.sin(t * 0.21) * 0.12, math.sin(t * 0.17) * 0.08, 0)
		cf = (bed * TITLE * drift):Lerp(home, k)
	end
	return cf, Eye.HOME
end

-- ---------------------------------------------------------------- falling asleep
local LONG = 5.5
local DIVE = 1.5 -- until the sheet fills the picture
local PULL = 72 -- how it falls after that
local PITCH = rad(-88)

function Evening.floor(t: number, long: number): number
	local s = clamp((t / long * LONG - 1.42) / (LONG * 0.95 - 1.42), 0, 1)
	return 1 - (1 - s) ^ 2.4
end

-- from the clock down under the blanket until the sheet is all you see, and on through it
local function down(home: CFrame, t: number): CFrame
	local k, low = smoother(t / 1.34), smoother(t / (DIVE + 0.08))
	local a = home.Position
	local b = (bed * CFrame.new(Net.GAP.X, Net.SHEET + Net.CLOSE, Net.GAP.Y)).Position
	local fall = math.max(0, t - DIVE + 0.1)
	local pos = Vector3.new(
		mix(a.X, b.X, k),
		mix(a.Y, b.Y, low) - 0.5 * PULL * fall * fall * smooth(fall / 0.35),
		mix(a.Z, b.Z, k)
	)
	-- first into the tunnel under the blanket, then down onto the sheet
	local pitch = mix(rad(-7.3), rad(-24), smooth(t / 0.9)) + (PITCH - rad(-24)) * smoother((t - 0.78) / (DIVE - 0.74))
	return CFrame.new(pos) * CFrame.Angles(pitch, 0, 0)
end

local function under(q: number, light: number, cam: CFrame, t: number, wide: number)
	Quilt.set(q, t, lies)
	lantern.Parent = if light > 0.01 then workspace else nil
	lantern.CFrame = cam * CFrame.new(-1.2, 0.9, -0.2)
	-- close to the cloth it is a small light; over the ropes it is a lamp high above them
	glow.Brightness = mix(0.4, 1.7, wide) * light
	glow.Range = mix(9, 60, wide)
end

function Evening.fall(from: CFrame, t: number, long: number, body: Vector3, spot: Vector3): (CFrame, number)
	local now = os.clock()
	local s = t / long * LONG
	local path = down(from, s)
	-- the hem goes up as you come, passes over you at 0.75, and it is dark behind you
	local q = smooth((s - 0.04) / 1.2)
	local inside = s < DIVE + 0.02
	lies = math.max(lies, smooth(s / 0.5))
	Room.show(inside)
	Net.sheet(smooth((s - 0.7) / 0.25) * (1 - smooth((s - DIVE + 0.02) / 0.26)), workspace)
	Net.ropes(s > DIVE - 0.1 and s < 3.2)
	under(
		if inside then q else 1,
		smooth((s - 0.45) / 0.5) * (1 - smooth((s - 2.3) / 0.6)),
		path,
		now,
		smooth((s - DIVE + 0.05) / 0.2)
	)
	Evening.height = if s < DIVE - 0.2
		then 1
		else 1 - 0.45 * smooth((s - DIVE + 0.2) / 0.5) - 0.55 * smooth((s - 2.2) / 2)
	-- out of the sky, round behind your bed, to where you walk from
	local k = clamp(s / LONG, 0, 1)
	local far = smoother((s - 2) / (LONG - 2.1))
	local seat = body:Lerp(spot, smoother((s - 3.6) / (LONG - 3.6)))
	local orbit = CFrame.new(seat)
		* CFrame.fromOrientation(mix(-1.15, -0.2, far), math.sin(smooth((s - 1.8) / (LONG - 1.8)) * math.pi) * 0.75, 0)
		* CFrame.new(0, 0, mix(46, Eye.far, far))
	local cf = path:Lerp(orbit, smoother((s - 1.95) / 1.9))
	return cf, mix(Eye.HOME, Eye.FOV, smooth((k - 0.1) / 0.5))
end

-- ---------------------------------------------------------------- waking
-- With something in your hands (5 s): the land is pulled through your hands, you go up through the sheet, the blanket is thrown
-- back, and you sit there holding it. Without: the corners of her blanket are over your eyes; they open on your own room.
Evening.GATHER = 1.55 -- all of the land is in your hands
Evening.SEAT = 2.75 -- from here on your body sits in bed, unseen until the blanket goes
Evening.LIVE = 4.35 -- the thing begins to live

function Evening.since(t: number, long: number, held: boolean): number
	return t / math.max(long, 0.1) * (if held then 5 else 2.8)
end
function Evening.pull(s: number): number -- how much of the land has gone through
	return smooth(s / Evening.GATHER) ^ 1.7
end
-- where you hang while the land goes: a little up, then after the camera
function Evening.body(s: number, start: Vector3): Vector3
	local up = start + Vector3.new(0, 7 * smooth(s / 1.4), 0)
	local gap = (bed * CFrame.new(Net.GAP.X, Net.SHEET + Net.CLOSE, Net.GAP.Y)).Position
	local back = math.max(0, 3 - s)
	local along = Vector3.new(gap.X, gap.Y - 0.5 * PULL * back * back - 15 - 40 * math.max(0, s - 2.1) ^ 2, gap.Z)
	return up:Lerp(along, smoother((s - 1) / 1.25))
end

function Evening.wake(from: CFrame, s: number, start: Vector3, room: Vector3, held: boolean): (CFrame, number)
	local home = Eye.home(room)
	if not held then
		-- behind the cloth: nobody sees how far it is
		local k = smoother((s - 0.42) / 0.95)
		Evening.height = smooth((s - 0.5) / 0.4)
		Room.show(s > 1.24) -- when you are nearly there: the floor on the way would stick through the cloth
		return from:Lerp(home, k), mix(Eye.FOV, Eye.HOME, k)
	end
	local now = os.clock()
	-- behind you, going up and looking down
	local body = Evening.body(s, start)
	local turn = smoother(s / 1.6)
	local _, yaw = from:ToOrientation()
	local orbit = CFrame.new(body + Vector3.new(0, 2, 0))
		* CFrame.fromOrientation(mix(-0.2, -1.05, turn), yaw * (1 - turn), 0)
		* CFrame.new(0, 0, Eye.far + 11 * smooth(s / 1.2))
	local first = (from + (body - start)):Lerp(orbit, smoother(s / 0.9))
	-- up through the ropes, until they are the sheet again
	local gap = (bed * CFrame.new(Net.GAP.X, Net.SHEET + Net.CLOSE, Net.GAP.Y)).Position
	local back = math.max(0, 3 - s)
	local through = CFrame.new(gap - Vector3.new(0, 0.5 * PULL * back * back * smooth(back / 0.35), 0))
		* CFrame.Angles(PITCH, 0, 0)
	local cf = first:Lerp(through, smoother((s - 0.95) / 1.15))
	-- and out from under the blanket, back to the clock
	local out = smoother((s - 2.98) / 1.36)
	if out > 0 then
		local a, b = gap, home.Position
		local pos = Vector3.new(mix(a.X, b.X, out), mix(a.Y, b.Y, smoother((s - 2.98) / 1.1)), mix(a.Z, b.Z, out))
		local pitch = mix(PITCH, rad(-20), smoother((s - 2.98) / 0.72))
			+ (rad(-7.3) + rad(20)) * smoother((s - 3.4) / 0.95)
		cf = CFrame.new(pos) * CFrame.Angles(pitch, 0, 0)
	end
	local inside = s > 2.96
	lies = 1 - smooth((s - 3) / 0.7)
	Room.show(inside)
	Net.sheet(smooth((s - 2.7) / 0.24) * (1 - smooth((s - 3.08) / 0.2)), workspace)
	Net.ropes(s > 1.2 and s < 3)
	local light = smooth((s - 1.6) / 0.5) * (1 - smooth((s - 3.3) / 0.5))
	under(if inside then 1 - smooth((s - 3.04) / 1.15) else 1, light, cf, now, 1 - smooth((s - 2.72) / 0.22))
	Evening.height = if s < 2.8 then 0.55 * smooth((s - 0.6) / 1.5) else mix(0.55, 1, smooth((s - 2.8) / 0.2))
	return cf, mix(Eye.FOV, Eye.HOME, smooth((s - 2.6) / 1.4))
end

-- back at the clock: everything of the journey is put away
function Evening.rest(legs: number, dt: number)
	lies += (legs - lies) * math.min(1, dt * 9)
	Evening.height = nil
	Quilt.set(0, os.clock(), lies)
	Net.ropes(false)
	Net.sheet(0) -- the coarse sheet is only for close by; the bed has its own
	lantern.Parent = nil
end

-- Every change goes through here: whatever pose comes next, the camera leaves with the place and the speed it had.
local lastPhase, lastLeap, last, before, speed = "", 0, CFrame.identity, CFrame.identity, Vector3.zero
local gapPos, gapRot, since = Vector3.zero, CFrame.identity, 9
local run = Vector3.zero
-- `leap` counts whatever else moves you at once: being held, let go, put somewhere
function Evening.join(phase: string, leap: number, cf: CFrame, dt: number): CFrame
	if phase ~= lastPhase or leap ~= lastLeap then
		if lastPhase ~= "" then
			gapPos, gapRot = last.Position - cf.Position, cf.Rotation:Inverse() * last.Rotation
			run, since = speed, 0
		end
		lastPhase, lastLeap = phase, leap
	end
	if since < 1 then
		since += dt
		local k = 1 - smoother(since / 0.8)
		cf = CFrame.new(cf.Position + gapPos * k + run * since * (1 - smooth(since / 0.9)))
			* cf.Rotation
			* CFrame.new():Lerp(gapRot, k)
	end
	before, last = last, cf
	speed = (last.Position - before.Position) / math.max(dt, 1e-3)
	return cf
end

return Evening
