--!strict
-- What hangs in the frames. Most are paintings. One on every floor is a photograph of the room you have just left,
-- with you in it, taken from behind. In one painting somebody stands at the end of a hall, a little nearer every time.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local HouseSim = require(Shared.Sim.House)
local Make = require(script.Parent.House.Make)
local Paint = require(script.Parent.Kit.Paint)

local Pictures = {}
local W, H = 96, 120
local abs, sin, cos, sqrt = math.abs, math.sin, math.cos, math.sqrt
local smooth = Paint.smooth
type Ink = { number }
local function mix(a: Ink, b: Ink, k: number): Ink
	return { a[1] + (b[1] - a[1]) * k, a[2] + (b[2] - a[2]) * k, a[3] + (b[3] - a[3]) * k }
end
local function inside(e: number, soft: number): number
	return 1 - smooth(-soft, soft, e)
end
local NIGHT, DUSK, WARM, PALE = { 0.08, 0.11, 0.22 }, { 0.24, 0.32, 0.46 }, { 0.98, 0.74, 0.4 }, { 0.9, 0.86, 0.76 }
local DARK, RED, UMBER = { 0.05, 0.05, 0.09 }, { 0.6, 0.2, 0.17 }, { 0.36, 0.24, 0.17 }

-- x from -0.5 to 0.5, y from -0.62 (bottom) to 0.62 (top)
local works: { (number, number) -> Ink } = {
	-- the house, one window lit
	function(x, y)
		local c = mix(DUSK, NIGHT, smooth(-0.2, 0.6, y))
		c = mix(c, PALE, inside(sqrt((x - 0.24) ^ 2 + (y - 0.38) ^ 2) - 0.09, 0.006))
		local hill = -0.3 + 0.08 * cos(x * 4)
		c = mix(c, { 0.12, 0.2, 0.2 }, inside(y - hill, 0.01))
		local body = math.max(abs(x + 0.06) - 0.15, abs(y + 0.02) - 0.26)
		local roof = math.max(y - 0.42, 0.24 - y, abs(x + 0.06) - (0.42 - y) * 1.1)
		c = mix(c, DARK, inside(math.min(body, roof), 0.006))
		c = mix(c, WARM, inside(math.max(abs(x + 0.12) - 0.022, abs(y - 0.12) - 0.036), 0.004))
		return c
	end,
	-- a chair, nobody on it
	function(x, y)
		local c = mix({ 0.42, 0.3, 0.24 }, { 0.62, 0.54, 0.4 }, smooth(-0.3, 0.5, y + x * 0.3))
		c = mix(c, UMBER, inside(y + 0.26, 0.01))
		local seat = math.max(abs(x) - 0.14, abs(y + 0.16) - 0.02)
		local back = math.max(abs(abs(x) - 0.12) - 0.016, abs(y - 0.06) - 0.24)
		local bars = math.max(abs(x) - 0.12, math.min(abs(y - 0.24) - 0.03, abs(y - 0.1) - 0.018))
		local legs = math.max(abs(abs(x) - 0.12) - 0.014, abs(y + 0.3) - 0.14)
		local shade = sqrt(((x - 0.1) / 2.4) ^ 2 + (y + 0.44) ^ 2) - 0.07
		c = mix(c, DARK, inside(shade, 0.03) * 0.5)
		return mix(c, DARK, inside(math.min(seat, back, bars, legs), 0.005))
	end,
	-- fruit, with the glue showing
	function(x, y)
		local c = mix({ 0.12, 0.1, 0.12 }, { 0.3, 0.22, 0.18 }, smooth(0.5, -0.2, y))
		c = mix(c, { 0.4, 0.26, 0.18 }, inside(y + 0.2, 0.006))
		for i, f in
			{
				{ -0.17, -0.1, 0.13, RED },
				{ 0.16, -0.11, 0.12, { 0.8, 0.56, 0.2 } },
				{ 0, -0.02, 0.14, { 0.44, 0.52, 0.22 } },
			}
		do
			local fx, fy, r, ink = f[1] :: number, f[2] :: number, f[3] :: number, f[4] :: Ink
			local d = sqrt((x - fx) ^ 2 + (y - fy) ^ 2)
			local lit = 0.55 + 0.6 * math.clamp((-(x - fx) + (y - fy)) / r * 0.7, -0.6, 0.8)
			c = mix(c, { ink[1] * lit, ink[2] * lit, ink[3] * lit }, inside(d - r, 0.006))
			c = mix(c, PALE, inside(sqrt((x - fx - 0.02 * i) ^ 2 + ((y - fy + r) * 2) ^ 2) - 0.03, 0.006) * 0.9)
		end
		return c
	end,
	-- a sitter with a wooden face, asleep
	function(x, y)
		local c = mix({ 0.16, 0.12, 0.12 }, { 0.32, 0.24, 0.19 }, inside(sqrt(x * x + (y - 0.1) ^ 2) - 0.3, 0.2))
		c = mix(c, { 0.1, 0.13, 0.17 }, inside(sqrt((x / 1.15) ^ 2 + (y + 0.56) ^ 2) - 0.36, 0.008))
		c = mix(c, PALE, inside(math.max(abs(x) - 0.055, abs(y + 0.2) - 0.05), 0.01) * 0.8)
		c = mix(c, { 0.78, 0.6, 0.46 }, inside(sqrt((x / 0.78) ^ 2 + (y - 0.04) ^ 2) - 0.19, 0.008))
		c = mix(c, { 0.18, 0.12, 0.1 }, inside(math.max(sqrt((x / 0.85) ^ 2 + (y - 0.09) ^ 2) - 0.21, 0.12 - y), 0.01))
		-- the grain runs down it, the light comes from the left
		local on = inside(sqrt((x / 0.78) ^ 2 + (y - 0.04) ^ 2) - 0.185, 0.008)
			* (1 - inside(math.max(sqrt((x / 0.85) ^ 2 + (y - 0.09) ^ 2) - 0.21, 0.12 - y), 0.01))
		local grain = 0.5 + 0.5 * sin((x + 0.012 * sin(y * 22)) * 150)
		local wood = mix({ 0.86, 0.64, 0.42 }, { 0.5, 0.31, 0.18 }, smooth(-0.1, 0.17, x))
		c = mix(c, mix(wood, { 0.42, 0.25, 0.14 }, grain * 0.22), on)
		for s = -1, 1, 2 do
			local ex = (x - s * 0.066) / 0.04
			local lid = abs(y - 0.035 + 0.024 * (1 - ex * ex)) - 0.0065
			c = mix(c, DARK, inside(math.max(lid, abs(ex) * 0.04 - 0.04), 0.004) * on)
			c = mix(
				c,
				{ 0.8, 0.36, 0.26 },
				inside(sqrt((x - s * 0.085) ^ 2 + (y + 0.035) ^ 2) - 0.02, 0.014) * 0.5 * on
			)
		end
		local mouth = math.max(abs(y + 0.078 - x * x * 7) - 0.005, abs(x) - 0.035)
		c = mix(c, { 0.3, 0.12, 0.08 }, inside(mouth, 0.004) * on)
		return mix(c, { 0.66, 0.44, 0.27 }, inside(sqrt(x * x + (y + 0.02) ^ 2) - 0.014, 0.004) * on)
	end,
	-- a bare tree and what hangs from it
	function(x, y)
		local c = mix({ 0.5, 0.5, 0.46 }, { 0.3, 0.38, 0.46 }, smooth(-0.4, 0.6, y))
		c = mix(c, { 0.26, 0.3, 0.28 }, inside(y + 0.34 + 0.03 * sin(x * 9), 0.006))
		local e = math.max(abs(x + 0.03 * sin(y * 6)) - 0.035 + y * 0.03, -0.36 - y, y - 0.3)
		for i = 0, 6 do
			local y0 = -0.02 + i * 0.05
			local s = if i % 2 == 0 then 1 else -1
			local t = math.clamp((x * s) / 0.36, 0, 1)
			e = math.min(
				e,
				math.max(abs(y - y0 - t * 0.2 - 0.04 * sin(t * 6)) - 0.014 * (1 - t) - 0.003, -x * s, x * s - 0.36)
			)
		end
		c = mix(c, DARK, inside(e, 0.005))
		return mix(c, RED, inside(sqrt((x - 0.22) ^ 2 + (y - 0.02) ^ 2) - 0.03, 0.005))
	end,
}
-- doors within doors, and somebody at the far end. near: 0 far away, 1 at the front
local function hall(near: number): (number, number) -> Ink
	return function(x, y)
		local c: Ink = { 0.1, 0.09, 0.12 }
		local v = y + 0.06
		local d = math.max(abs(x) / 0.62, abs(v) / 0.9)
		local ring = math.log(math.max(d, 0.03) / 0.03) * 1.15
		local lit = 0.35 + 0.65 * smooth(0, 3, ring)
		local wall = abs(x) / 0.62 > abs(v) / 0.9
		local base: Ink = if wall
			then { 0.42, 0.24, 0.2 }
			elseif v < 0 then { 0.34, 0.24, 0.16 }
			else { 0.5, 0.44, 0.36 }
		c = mix(c, base, lit)
		c = mix(c, PALE, inside(abs(ring % 1 - 0.5) - 0.09, 0.03) * lit * 0.85)
		c = mix(c, WARM, inside(d - 0.045, 0.01))
		local s = 0.05 + near * 0.32
		local fy = v + s * 0.35
		local head = sqrt(x * x + (fy - s * 0.95) ^ 2) - s * 0.21
		local body = math.max(abs(x) - s * 0.3 + math.max(0, fy - s * 0.5) * 0.35, fy - s * 0.78, -s * 0.75 - fy)
		return mix(c, DARK, inside(math.min(head, body), 0.004))
	end
end

local cache: { [string]: Content } = {}
local function painting(name: string, fn: (number, number) -> Ink): Content?
	if not cache[name] then
		local img = Paint.image(W, H, function(px, py)
			local x, y = px / W - 0.5, (0.5 - py / H) * 1.25
			local c = fn(x, y)
			-- brushwork, and varnish gone brown at the edges
			local k = 0.9
				+ math.noise(px * 0.5, py * 0.14, 2) * 0.16
				+ math.noise(px * 0.06, py * 0.06, 7) * 0.12
				- smooth(0.3, 0.62, math.max(abs(x), abs(y) * 0.8)) * 0.35
			return math.clamp(c[1] * k, 0, 1), math.clamp(c[2] * k, 0, 1), math.clamp(c[3] * k * 0.95, 0, 1), 1
		end)
		if img then
			cache[name] = img
		end
	end
	return cache[name]
end

local shown = 0 -- floors seen in this visit: the figure in the hall keeps coming
local photo: { frame: any, done: boolean }? = nil
local room, before = 0, 0

function Pictures.enter(b: any)
	shown += 1
	room, before, photo = 0, 0, nil
	local frames = b.frames
	task.spawn(function()
		for i, f in frames do
			local k = (i + b.house.seed) % (#works + 1)
			local img
			if k == #works or (i == 1 and shown % 2 == 0) then
				local near = math.min((shown - 1) // 2, 5)
				img = painting("hall" .. near, hall(near / 5))
			else
				img = painting("work" .. k, works[k + 1])
			end
			if f.part.Parent then
				Make.decal(f.part, Enum.NormalId.Front, img, Color3.new(1, 1, 1))
			end
			task.wait()
		end
	end)
end

-- Puts the room you came from into a frame, seen from high in a corner, with you walking out of it.
local function develop(b: any, frame: any, old: number)
	local r = b.house.rooms[old]
	local folder = b.rooms[old]
	local me = Players.LocalPlayer.Character
	if not r or not folder or not me then
		return
	end
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Photograph"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 90
	gui.LightInfluence = 0.6
	gui.Brightness = 1.1
	gui.ResetOnSpawn = false
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BackgroundColor3 = Color3.fromRGB(20, 18, 22)
	view.BorderSizePixel = 0
	view.Ambient = Color3.fromRGB(176, 164, 150)
	view.LightColor = Color3.fromRGB(250, 226, 192)
	view.LightDirection = Vector3.new(-0.4, -1, 0.5)
	view.ImageColor3 = Color3.fromRGB(236, 206, 164)
	view.Parent = gui
	local world = Instance.new("WorldModel")
	world.Parent = view
	local copy = folder:Clone()
	for _, d in copy:GetDescendants() do
		if d:IsA("Light") or d:IsA("SurfaceGui") then
			d:Destroy()
		end
	end
	copy.Parent = world
	-- you, from behind, near the middle, on your way to where you are now
	local mid = Vector3.new((r.x + r.w / 2) * 10, 0, (r.z + r.d / 2) * 10)
	local to = frame.part.Position - b.origin
	local dir = (Vector3.new(to.X, 0, to.Z) - mid) * Vector3.new(1, 0, 1)
	-- along the longer side, so that the whole room is in the picture
	dir = if r.w >= r.d
		then Vector3.new(if dir.X >= 0 then 1 else -1, 0, 0)
		else Vector3.new(0, 0, if dir.Z >= 0 then 1 else -1)
	local long = math.max(r.w, r.d) * 5
	local spot = mid + dir * math.min(long * 0.3, 8)
	local root = me:FindFirstChild("HumanoidRootPart") :: BasePart?
	local was = me.Archivable
	me.Archivable = true
	local you = me:Clone()
	me.Archivable = was
	for _, d in you:GetDescendants() do
		if d:IsA("BaseScript") or d:IsA("Sound") or d:IsA("ForceField") then
			d:Destroy()
		elseif d:IsA("BasePart") then
			d.LocalTransparencyModifier = 0
			d.Anchored = true
		end
	end
	local high = if root then root.Position.Y - b.origin.Y else 3
	you:PivotTo(CFrame.lookAlong(b.origin + spot + Vector3.new(0, high, 0), dir))
	you.Parent = world
	local cam = Instance.new("Camera")
	local eye = mid - dir * (math.min(long, 17) - 1.6) + Vector3.new(0, 7.6, 0) + dir:Cross(Vector3.yAxis) * 2.2
	cam.CFrame = CFrame.lookAt(b.origin + eye, b.origin + spot + Vector3.new(0, 3, 0))
	cam.FieldOfView = 44
	cam.Parent = view
	view.CurrentCamera = cam
	local d = frame.part:FindFirstChildOfClass("Decal")
	if d then
		d:Destroy()
	end
	gui.Adornee = frame.part
	-- a ViewportFrame on a wall is only drawn when it hangs under PlayerGui
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	frame.part.Destroying:Connect(function()
		gui:Destroy()
	end)
end

-- at: where you are in the house, five times a second
function Pictures.step(b: any, at: Vector3)
	local r = HouseSim.roomAt(b.house, at.X, at.Z)
	if not r or r.id == room then
		return
	end
	before, room = room, r.id
	if photo or before == 0 or r.kind == "court" then
		return
	end
	local old = b.house.rooms[before]
	if not old or old.closed or old.kind == "entry" then
		return
	end
	for _, f in b.frames do
		if f.room == room then
			photo = { frame = f, done = true }
			local from = before
			task.spawn(develop, b, f, from)
			return
		end
	end
end

-- Paints ahead of time, while the title is open.
function Pictures.load()
	for i, fn in works do
		painting("work" .. (i - 1), fn)
		task.wait(0.05)
	end
	painting("hall0", hall(0))
end

return Pictures
