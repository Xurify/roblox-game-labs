--!strict
-- The moment outside. Somebody lets go of your neck and runs to the fire, you turn round, and there is the open door with a
-- dark house behind it. You hear your own dolls walk in there. The camera stays yours: you can look about at any time.
--   Porch.begin(world, face)     you are outside. face: somebody just jumped off your back, look at them first
--   Porch.door()                 turn round to the open door
--   Porch.listen()               from now on you hear them walk
--   Porch.pour(n, from, to, done)     "Stop": n buttons fly into the jar, which fills from `from` to `to` (0 to 60)
--   Porch.look(dt)               every frame, after the camera
--   Porch.stop()                 the camera is as always again
--   Porch.isOn()
local GuiService = game:GetService("GuiService")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Hands = require(script.Parent.Hands)
local Sewing = require(script.Parent.Kit.Sewing)
local Sound = require(script.Parent.Sound)
local Things = require(script.Parent.House.Things)

local Porch = {}
local v3, cf = Vector3.new, CFrame.new
local pi = math.pi

type Walker = { at: Vector3, way: Vector3, next: number, left: number, gait: number }
type Stage = {
	world: any,
	from: Vector2, -- pitch, yaw: where the look was when it began to turn
	to: Vector2,
	at: number,
	over: number,
	mine: Vector2, -- what you turned yourself
	lean: Vector2,
	last: Vector2?,
	eye: Vector3?, -- the server moves you a few studs: the eye glides there
	since: number,
	facing: boolean, -- looks at the door
	pointer: boolean,
	walkers: { Walker },
}
local on: Stage? = nil

function Porch.isOn(): boolean
	return on ~= nil
end

local function wrap(a: number): number
	return (a + pi) % (2 * pi) - pi
end
local function ease(k: number): number
	k = math.clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end

local function turnTo(s: Stage, pitch: number, yaw: number, over: number)
	local p, y = workspace.CurrentCamera.CFrame:ToOrientation()
	s.from = Vector2.new(p, y)
	s.to = Vector2.new(pitch, yaw)
	s.at = os.clock()
	s.over = if GuiService.ReducedMotionEnabled then 0 else over
	s.mine = Vector2.zero
	s.last = Vector2.new(p, y)
end

function Porch.begin(world: any, face: boolean)
	local cam = workspace.CurrentCamera
	local where = cam.CFrame
	Hands.face(where.Position, where.Position + where.LookVector)
	local s: Stage = {
		world = world,
		from = Vector2.zero,
		to = Vector2.zero,
		at = 0,
		over = 0,
		mine = Vector2.zero,
		lean = Vector2.zero,
		last = nil,
		eye = where.Position,
		since = os.clock(),
		facing = false,
		pointer = false,
		walkers = {},
	}
	on = s
	local _, yaw = where:ToOrientation()
	-- down the steps, with the fire on the left of the picture
	local aim = 0.3
	if face and math.abs(wrap(yaw - aim)) < 1.9 then
		turnTo(s, -0.2, yaw + wrap(aim - yaw), 0.4)
	else
		Porch.door()
	end
end

function Porch.door()
	local s = on
	if not s or s.facing then
		return
	end
	s.facing = true
	local _, yaw = workspace.CurrentCamera.CFrame:ToOrientation()
	-- over the left shoulder, past the fire
	local by = wrap(pi - yaw)
	if by < -0.6 then
		by += 2 * pi
	end
	turnTo(s, -0.055, yaw + by, 0.3 + 0.12 * math.abs(by))
end

function Porch.listen()
	local s = on
	if not s then
		return
	end
	s.pointer = true
	local w = s.world
	local door = w.origin + v3(w.plan.start.x, 0, 0)
	for _, l in w.lines do
		for _, d in l.dolls do
			if d.inside and #s.walkers < 5 then
				-- they are far off in there; what comes to the door is the sound of it
				local to = (w.origin + d.pos - door) * v3(1, 0, 1)
				local far = math.clamp(8 + to.Magnitude * 0.13, 9, 22)
				local dir = if to.Magnitude > 1 then to.Unit else v3(0, 0, 1)
				table.insert(s.walkers, {
					at = door + v3(dir.X * far * 0.8, 1, math.max(5, dir.Z * far)),
					way = v3(math.random() - 0.5, 0, math.random() - 0.5).Unit,
					next = os.clock() + math.random() * 0.8,
					left = math.random(4, 9),
					gait = 0.42 + math.random() * 0.1,
				})
			end
		end
	end
end

function Porch.stop()
	on = nil
end

function Porch.look(dt: number)
	local s = on
	local cam = workspace.CurrentCamera
	if not s or cam.CameraType ~= Enum.CameraType.Custom then
		return
	end
	local t = os.clock()
	local at = cam.CFrame
	local p, y = at:ToOrientation()
	local last = s.last
	-- what mouse, thumb or stick turned since the last frame
	if last then
		local dp, dy = p - last.X, wrap(y - last.Y)
		local free = s.pointer
			and Sewing.key() == "E"
			and not UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
		if not free and math.abs(dy) < 1.2 then
			s.mine = Vector2.new(math.clamp(s.mine.X + dp, -1.1, 1.1), s.mine.Y + dy)
		end
	end
	-- with a free pointer the look follows it a little
	local lean = Vector2.zero
	if s.pointer and Sewing.key() == "E" then
		local v = cam.ViewportSize
		local m = UserInputService:GetMouseLocation()
		if m.X >= 0 and m.X <= v.X and m.Y >= 0 and m.Y <= v.Y then
			lean = Vector2.new(-(m.Y / v.Y - 0.5) * 0.22, -(m.X / v.X - 0.5) * 0.5)
		end
	end
	s.lean += (lean - s.lean) * math.min(1, dt * 4)
	local k = if s.over > 0 then ease((t - s.at) / s.over) else 1
	local pitch = s.from.X + (s.to.X - s.from.X) * k + s.mine.X + s.lean.X
	local yaw = s.from.Y + (s.to.Y - s.from.Y) * k + s.mine.Y + s.lean.Y
	pitch = math.clamp(pitch, -1.3, 1.3)
	local eye = at.Position
	local was = s.eye
	if was then
		local g = ease((t - s.since) / 0.4)
		if g >= 1 or (was - eye).Magnitude > 24 then
			s.eye = nil
		else
			eye = was:Lerp(eye, g)
		end
	end
	cam.CFrame = cf(eye) * CFrame.fromOrientation(pitch, yaw, 0)
	local lp, ly = cam.CFrame:ToOrientation()
	s.last = Vector2.new(lp, ly)
	-- the door pulls a little
	local since = t - s.at
	cam.FieldOfView = if s.facing
			and s.pointer
			and not GuiService.ReducedMotionEnabled
		then Hands.FOV - 5 * ease(since / 7)
		else Hands.FOV
	for _, w in s.walkers do
		if t > w.next then
			w.left -= 1
			if w.left <= 0 then
				-- stands still where you stood still
				w.left = math.random(4, 10)
				w.next = t + 0.7 + math.random() * 1.6
				w.way = v3(math.random() - 0.5, 0, math.random() - 0.5).Unit
			else
				w.next = t + w.gait
			end
			w.at += w.way * 0.9
			Sound.at("doll", w.at, 1, 1)
		end
	end
end

function Porch.pour(n: number, from: number, to: number, done: () -> ())
	local s = on
	if not s or n <= 0 then
		done()
		return
	end
	s.walkers = {}
	s.pointer = false
	local front = s.world.front
	local jar: CFrame = front.jarAt
	local eye = workspace.CurrentCamera.CFrame.Position
	local look = CFrame.lookAt(eye, jar.Position + v3(-1.2, 0.9, 0))
	local pitch, yaw = look:ToOrientation()
	local _, was = workspace.CurrentCamera.CFrame:ToOrientation()
	turnTo(s, pitch, was + wrap(yaw - was), 0.45)
	local many = math.clamp(n, 1, 30)
	local gap = math.min(0.08, 1.1 / many)
	local mouth = (jar * cf(0, 2.1, 0)).Position
	local parts: { { part: BasePart, at: number, from: Vector3, spin: number, down: boolean } } = {}
	local t0 = os.clock()
	local folder = Instance.new("Folder")
	folder.Name = "Pouring"
	folder.Parent = front.folder
	for i = 1, many do
		local p = Things.put("button", folder, cf(0, -500, 0), 0.62, Sewing.gold)
		p.CastShadow = false
		table.insert(parts, {
			part = p,
			at = 0.25 + (i - 1) * gap,
			from = Vector3.zero,
			spin = math.random() * 6,
			down = false,
		})
	end
	-- a full jar is a new paint: then it starts from the bottom again
	local top = if to < from then 60 else to
	local down = 0
	local c: RBXScriptConnection
	c = RunService.RenderStepped:Connect(function()
		local t = os.clock() - t0
		front:lid(math.clamp(t / 0.25, 0, 1))
		for _, b in parts do
			local k = (t - b.at) / 0.46
			if k >= 1 then
				if not b.down then
					b.down = true
					down += 1
					b.part.CFrame = cf(0, -500, 0)
					Sound.at("jarone", mouth, 1.3, 0, 0.86 + 0.5 * down / many)
					front:fill(math.round(from + (top - from) * down / many))
				end
			elseif k > 0 then
				if b.from == Vector3.zero then
					local cam = workspace.CurrentCamera.CFrame
					b.from = cam * v3(-1.5 + math.random() * 0.5, -0.75 + math.random() * 0.4, -2.2)
				end
				local at = b.from:Lerp(mouth, k) + v3(0, math.sin(k * pi) * 1.4, 0)
				Things.moveTo(b.part, cf(at) * CFrame.Angles(t * 9 + b.spin, b.spin, t * 5))
			end
		end
		if t > 0.25 + many * gap + 0.46 + 0.35 then
			c:Disconnect()
			front:lid(0)
			front:fill(to)
			folder:Destroy()
			done()
		end
	end)
end

return Porch
