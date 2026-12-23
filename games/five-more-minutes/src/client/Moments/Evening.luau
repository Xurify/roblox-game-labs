--!strict
--[[ The camera and the cloth of every change in the evening. One pose runs into the next; nothing is cut, nothing fades to black.
  Evening.build(origin, bed)                sews blanket, sheet and ropes (yields); bed = middle of your bed from the origin
  Evening.home(dt, room) -> CFrame, fov     the clock; before that the title, until Evening.begin()
  Evening.begin()                           leaves the title
  Evening.fall(from, t, long, bed, spot) -> CFrame, fov       falling asleep: under the blanket, through the sheet, out of the sky
  Evening.floor(t, long) -> 0..1            how far down the bed is on that way
  Evening.wake(from, t, long, spot, room, thing) -> CFrame, fov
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
	Net.sheet(1, Room.folder)
	Evening.built = true
end

-- ---------------------------------------------------------------- the title and the clock
local TITLE = CFrame.lookAt(Vector3.new(0.7, 10.4, 7.9), Vector3.new(0, 3, 1.25))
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
	local k = smoother(t / (DIVE + 0.1))
	local a = home.Position
	local b = (bed * CFrame.new(Net.GAP.X, Net.SHEET + Net.CLOSE, Net.GAP.Y)).Position
	local fall = math.max(0, t - DIVE + 0.1)
	local pos = Vector3.new(
		mix(a.X, b.X, k),
		mix(a.Y, b.Y, k ^ 1.25) - 0.5 * PULL * fall * fall * smooth(fall / 0.35),
		mix(a.Z, b.Z, k)
	)
	-- first into the tunnel under the blanket, then down onto the sheet
	local pitch = mix(rad(-7.3), rad(-24), smooth(t / 0.9)) + (PITCH - rad(-24)) * smoother((t - 0.62) / (DIVE - 0.6))
	return CFrame.new(pos) * CFrame.Angles(pitch, 0, 0)
end

local function under(q: number, light: number, cam: CFrame, t: number, wide: number)
	Quilt.set(q, t, 1)
	lantern.Parent = if light > 0.01 then workspace else nil
	lantern.CFrame = cam * CFrame.new(-1.2, 0.9, -0.2)
	-- close to the cloth it is a small light; over the ropes it is a lamp high above them
	glow.Brightness = mix(0.55, 4, wide) * light
	glow.Range = mix(9, 60, wide)
end

function Evening.fall(from: CFrame, t: number, long: number, body: Vector3, spot: Vector3): (CFrame, number)
	local now = os.clock()
	local s = t / long * LONG
	local path = down(from, s)
	-- the hem goes up as you come, passes over you at 0.75, and it is dark behind you
	local q = smooth((s - 0.04) / 1.2)
	local inside = s < DIVE + 0.02
	Room.show(inside)
	Net.sheet(1 - smooth((s - DIVE + 0.02) / 0.26), workspace)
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

return Evening
