--!strict
--!native
--[[ Mirror: the long mirror over the windscreen. It really shows the bus: a small stage with a copy of every bench and of
everybody who sits or stands in there, seen from high up at the front.
The stage cheats. In a true mirror rows 3, 4 and 5 would shrink into one heap; here each row stands so far back that all five
have the same distance on the glass. So the ten places (five rows, two sides) can be told apart on a phone. Left stays left.

  local mirror = Mirror.new(parent, inside?)
  mirror:show(models)            everybody in the bus; it copies new ones and forgets the rest
  mirror:eye(at, seconds)        a green eye over that place, larger than a head, and green light on seat and wall
  mirror:paw(at, stripe)         a paw in that colour hangs over that place for some seconds
  mirror:pick(screen) -> Vector3?   which seat somebody means who taps the glass
  mirror:lamp(row, k)            how bright that row is
  mirror:benches(open)           as Inside
  mirror:sky(color), mirror:dark(k)   behind the windows; dark 1 = the storm is right behind
  mirror:storm(look)             its two lights in the back window, and its head once it shows itself (Sim/Bear)
  mirror:seen(camera), mirror:step(dt, camera) ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Surface = require(script.Parent.Parent.Kit.Surface)

local client = script.Parent.Parent
local TweenService = game:GetService("TweenService")
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Paint = require(client.Road.Kit.Paint)
local Art = require(script.Parent.Inside.Art)
local Inside = require(script.Parent.Inside)

local Mirror = {}
Mirror.__index = Mirror

local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local C = Art.colour
local WIDE, TALL = 5.2, 1.86 -- the glass
local PX = 120 -- pixels for each stud of the glass
local EVERY = 1 / 24 -- the picture is renewed this often, not with every frame
Mirror.SIZE = v2(WIDE + 0.3, TALL + 0.3) -- with the frame

-- ---------------------------------------------------------------- the stage
-- The camera stands at 0,CAM_Y,0 and looks to +Z. Row 1 is 30 studs away, the others so that 1/d falls evenly
local CAM_Y, HALF = 7.1, 2.8
local FAR: { number } = {}
for r = 1, 5 do
	FAR[r] = 30 / (1 - 0.157 * (r - 1))
end
local LENS = 5.05 -- focal length in heights of the glass: a long lens
local HORIZON = 0.45 -- the vanishing point, up from the middle, in heights of the glass
local FOV = math.deg(2 * math.atan(0.5 / LENS))
local EYE = cf(0, CAM_Y, 0) * ang(0, math.pi, 0) * ang(-math.atan(HORIZON / LENS), 0, 0)

local function stageZ(z: number): number
	local rows: { number } = BusPlan.ROW_Z
	if z <= rows[1] + HALF then
		return FAR[1] + (z - rows[1])
	end
	for r = 2, 5 do
		local a, b = rows[r - 1] + HALF, rows[r] - HALF
		if z < b then
			local t = (z - a) / (b - a)
			return (FAR[r - 1] + HALF) * (1 - t) + (FAR[r] - HALF) * t
		elseif z <= rows[r] + HALF then
			return FAR[r] + (z - rows[r])
		end
	end
	return FAR[5] + (z - rows[5])
end

-- a place in the bus -> on the glass, 0 to 1 from the upper left corner; and how big one stud is there, in heights of the glass
local function onGlass(p: Vector3): (Vector2, number)
	local q = EYE:PointToObjectSpace(v3(-p.X, p.Y, stageZ(p.Z)))
	local s = LENS / -q.Z
	return v2(0.5 + q.X * s * TALL / WIDE, 0.5 - q.Y * s), s
end
Mirror.onGlass = onGlass

local function flip(at: CFrame): CFrame
	local x, y, z, r00, r01, r02, r10, r11, r12, r20, r21, r22 = at:GetComponents()
	return CFrame.new(-x, y, z, r00, -r01, -r02, -r10, r11, r12, -r20, r21, r22)
end
-- where a part of the bus stands on the stage: mirrored, and moved back with its row (it keeps its shape)
local function stage(at: CFrame, z: number?): CFrame
	local from = z or at.Position.Z
	return flip(at) + v3(0, 0, stageZ(from) - from)
end

local function rowOf(z: number): number
	local best, near = 1, math.huge
	for row, at in BusPlan.ROW_Z :: { number } do
		if math.abs(at - z) < near then
			best, near = row, math.abs(at - z)
		end
	end
	return best
end

-- ---------------------------------------------------------------- pictures
-- One big eye, wet and round, with a light in it. Never friendly, never bad: caught
local function eyePicture(): Content?
	return Art.once("mirrorEye", function()
		local n = 160
		local smooth = Paint.smooth
		return Paint.image(n, n, function(px: number, py: number)
			local x, y = (px - n / 2) / (n / 2), (py - n / 2) / (n / 2)
			local r = math.sqrt(x * x + y * y)
			local halo = smooth(1, 0.5, r) ^ 1.5 * 0.85
			local cr, cg, cb, a = 0.36, 1, 0.38, halo
			-- an almond: two arcs that meet
			local rim = math.abs(y) - 0.5 * math.max(0, 1 - (x / 0.74) ^ 2) ^ 0.62
			local inside = smooth(0.02, -0.02, rim)
			if math.abs(x) < 0.78 and inside > 0 then
				local ir = math.sqrt(x * x + (y * 1.02) ^ 2)
				local r1, g1, b1 = 0.9, 1, 0.78 -- white of the eye, a little green
				local iris = smooth(0.4, 0.36, ir)
				local ring = 0.55 + 0.45 * smooth(0.12, 0.36, ir) + math.noise(math.atan2(y, x) * 4, 3) * 0.2
				r1, g1, b1 =
					r1 + (0.16 * ring - r1) * iris, g1 + (0.92 * ring - g1) * iris, b1 + (0.3 * ring - b1) * iris
				local slit = smooth(0.03, -0.01, math.abs(x) - 0.12 * math.max(0, 1 - (y / 0.38) ^ 2) ^ 0.5)
				r1, g1, b1 = r1 * (1 - slit * 0.96), g1 * (1 - slit * 0.86), b1 * (1 - slit * 0.9)
				local light = smooth(0.1, 0.06, math.sqrt((x + 0.17) ^ 2 + (y + 0.19) ^ 2))
				r1, g1, b1 = r1 + (1 - r1) * light, g1 + (1 - g1) * light, b1 + (1 - b1) * light
				cr, cg, cb = cr + (r1 - cr) * inside, cg + (g1 - cg) * inside, cb + (b1 - cb) * inside
				a = math.max(a, inside)
			end
			local line = smooth(0.075, 0.03, math.abs(rim - 0.03)) * (if math.abs(x) < 0.82 then 1 else 0)
			cr, cg, cb = cr * (1 - line * 0.93), cg * (1 - line * 0.72), cb * (1 - line * 0.8)
			a = math.max(a, line)
			return cr, cg, cb, a
		end)
	end)
end

-- An arrow that points down, white with a dark edge; the colour comes from the stripe
local function pawPicture(): Content?
	return Art.once("mirrorPaw", function()
		local n = 128
		return Paint.image(n, n, function(px: number, py: number)
			local x, y = (px - n / 2) / (n / 2), (py - n / 2) / (n / 2)
			-- a shaft and a head: the head gets narrower toward its tip
			local shaft = math.max(math.abs(x) - 0.2, math.abs(y + 0.36) - 0.36)
			local head = math.max(-0.02 - y, (math.abs(x) * 0.78 + (y - 0.72) * 0.62))
			local d = math.min(shaft, head)
			local a = Paint.smooth(0.13, 0.09, d)
			local k = Paint.smooth(0.05, 0.01, d)
			return 0.08 + 0.92 * k, 0.08 + 0.92 * k, 0.1 + 0.9 * k, a
		end)
	end)
end

local function nightPicture(): Content?
	return Art.once("mirrorNight", function()
		return Paint.image(128, 48, function(px: number, py: number)
			local t = py / 48
			local star = if math.noise(px * 0.93, py * 0.91, 3) > 0.42 then 0.35 else 0
			local hill = Paint.smooth(-1, 1, py - (37 + math.sin(px * 0.13) * 4 + math.sin(px * 0.31) * 2))
			local r, g, b = 0.36 + t * 0.6 + star, 0.44 + t * 0.4 + star, 0.62 + t * 0.12 + star
			return r * (1 - hill * 0.7), g * (1 - hill * 0.66), b * (1 - hill * 0.55), 1
		end)
	end)
end

type Copy = { from: BasePart, to: BasePart, color: Color3, clear: number }
type Figure = { model: Model, clone: Model, parts: { Copy }, lit: number, count: number, odd: number }
type Mark = {
	group: Frame,
	wash: ImageLabel?,
	face: ImageLabel,
	seat: Vector3,
	size: number,
	age: number,
	life: number,
	eye: boolean,
}
export type Mirror = typeof(setmetatable(
	{} :: {
		glass: Part,
		gui: SurfaceGui,
		view: ViewportFrame,
		world: WorldModel,
		marks: Frame,
		list: { Mark },
		figures: { [Model]: Figure },
		rows: { { { part: BasePart, color: Color3 } } },
		night: ImageLabel,
		bands: UIGradient,
		light: { number },
		clock: number,
		dirty: boolean,
		inside: any,
		copies: { [number]: BasePart },
	},
	Mirror
))

local function frameOf(parent: Instance, home: CFrame)
	local b = Mesh.new()
	local path = {}
	local points = Carve.rounded(-WIDE / 2, WIDE / 2, -TALL / 2, TALL / 2, 0.42, 7)
	for i, q in points do
		local before, after = points[(i - 2) % #points + 1], points[i % #points + 1]
		local t = (after - before).Unit
		path[i] = { p = home * v3(q.X, q.Y, 0), u = home:VectorToWorldSpace(v3(t.Y, -t.X, 0)), v = home.LookVector }
	end
	-- a slim frame: brass outside, a thin line of dark wood at the glass
	Carve.sweep(
		b,
		path,
		{ v2(0, 0.05), v2(0.03, 0.13), v2(0.1, 0.16), v2(0.15, 0.1), v2(0.16, 0), v2(0.12, -0.16), v2(0, -0.16) },
		C.brass,
		true
	)
	Carve.sweep(b, path, Carve.bar(-0.04, 0.02, 0.03, 0.09, 0.01), C.bark, true)
	-- the corners of the square glass, covered from the front
	for c, q in { v2(1, -1), v2(1, 1), v2(-1, 1), v2(-1, -1) } do
		local id = b:vert(home * v3(q.X * WIDE / 2, q.Y * TALL / 2, -0.055), C.brass)
		for s = 1, 7 do
			local i = (c - 1) * 8 + s
			local p1, p2 = points[i], points[i + 1]
			Carve.tri(
				b,
				id,
				b:vert(home * v3(p1.X, p1.Y, -0.055), C.brass),
				b:vert(home * v3(p2.X, p2.Y, -0.055), C.brass),
				home.LookVector
			)
		end
	end
	-- two short arms up to the board, a knob at each side to turn it
	for s = -1, 1, 2 do
		local from = home * v3(s * 1.5, TALL / 2 + 0.1, 0.1)
		b:tube(
			Mesh.curve({ from, from + v3(0, 0.45, -0.25), v3(from.X, 10.2, -22.6), v3(from.X, 12.3, -22.7) }, 4),
			0.07,
			7,
			C.brass
		)
		Art.knob(b, home * cf(s * (WIDE / 2 + 0.14), 0, 0) * ang(0, s * -math.pi / 2, 0), 0.12, C.coral)
	end
	b:shade({ low = 0.86, high = 1.08, grain = 0.05 })
	Art.set(b, parent, "MirrorFrame", { smooth = 60, reflectance = 0.06 })
end

-- floor, walls with windows, the back: as little as the picture needs. One mesh for each row, so that a row can go dark
local function wallsOf(world: Instance): { { { part: BasePart, color: Color3 } } }
	local rows: { { { part: BasePart, color: Color3 } } } = {}
	local wood, plank, cream = C.oak, C.honey, Color3.fromRGB(238, 214, 170)
	for r = 1, 5 do
		rows[r] = {}
		task.spawn(function()
			local b = Mesh.new()
			local z0 = if r == 1 then FAR[1] - 14 else (FAR[r - 1] + FAR[r]) / 2
			local z1 = if r == 5 then FAR[5] + 8 else (FAR[r] + FAR[r + 1]) / 2
			local function box(x: number, y: number, w: number, h: number, a: number, e: number, col: Color3)
				b:box(v3(w, h, e - a), 0.02, cf(x, y, (a + e) / 2), col)
			end
			for i = -5, 5 do
				box(i * 1.6, -0.1, 1.56, 0.2, z0, z1, plank:Lerp(wood, 0.2 + (i % 2) * 0.22))
			end
			box(0, 0.03, 5.2, 0.06, z0, z1, C.coral)
			box(-2.25, 0.05, 0.3, 0.06, z0, z1, C.cream)
			box(2.25, 0.05, 0.3, 0.06, z0, z1, C.cream)
			for s = -1, 1, 2 do
				box(s * 8.8, 2.2, 0.4, 4.4, z0, z1, wood)
				box(s * 8.8, 10.8, 0.4, 3.6, z0, z1, cream)
				box(s * 8.7, 4.45, 0.7, 0.3, z0, z1, plank)
				box(s * 8.8, 6.7, 0.4, 5, z0, FAR[r] - 2.5, cream)
				box(s * 8.8, 6.7, 0.4, 5, FAR[r] + 2.5, z1, cream)
				for e = -1, 1, 2 do
					box(s * 8.6, 6.7, 0.5, 5, FAR[r] + e * 2.6 - 0.2, FAR[r] + e * 2.6 + 0.2, wood)
					box(s * 8.45, 6.8, 0.2, 4.8, FAR[r] + e * 2.35 - 0.14, FAR[r] + e * 2.35 + 0.14, C.coral)
				end
			end
			if r == 5 then
				b:box(v3(17.6, 5, 0.4), 0.02, cf(0, 2.1, z1), wood)
				b:box(v3(17.6, 9, 0.4), 0.02, cf(0, 9.1, z1 + 0.05), cream)
				b:box(v3(17.6, 0.3, 0.7), 0.02, cf(0, 4.7, z1 - 0.1), plank)
				-- the yellow round door at the end of the aisle, and the long window over it
				local function disc(x: number, y: number, r_: number, out: number, col: Color3)
					b:lathe(
						{ v2(r_, 0), v2(r_, 0.12), v2(0, 0.14) },
						20,
						cf(x, y, z1 - 0.2 - out) * ang(-math.pi / 2, 0, 0),
						col
					)
				end
				disc(0, 2.7, 2.1, 0, plank)
				disc(0, 2.7, 1.8, 0.12, C.teal)
				disc(0, 2.7, 1.35, 0.24, C.mustard)
				for i, col in { C.oak, Color3.fromRGB(70, 90, 132) } do
					local r_, out = if i == 1 then 1.3 else 1, (i - 1) * 0.12
					disc(-1.6, 6.2, r_, out, col)
					disc(1.6, 6.2, r_, out, col)
					b:box(v3(3.2, r_ * 2, 0.12), 0.01, cf(0, 6.2, z1 - 0.26 - out), col) -- lower than in the bus, or the glass cuts it off
				end
				-- left in the bus is left in the glass: the flip has x turned round
				b:box(v3(3.8, 2.9, 2.4), 0.1, cf(6.4, 1.5, z1 - 1.6), C.teal)
				b:lathe({ v2(1.2, 0), v2(1.2, 1.4), v2(0.5, 2.6), v2(0, 2.8) }, 14, cf(6.4, 3, z1 - 1.6), C.copper)
				b:box(v3(3.2, 2.6, 3.6), 0.2, cf(-6.6, 1.3, z1 - 2.4), C.moss)
			end
			b:shade({ low = 0.8, high = 1.05, under = 0.1, grain = 0.08 })
			local part = b:build({ smooth = 25, name = "Stage" .. r })
			if part then
				part.CFrame = cf(part:GetAttribute("Offset") :: Vector3)
				part.Parent = world
				table.insert(rows[r], { part = part :: BasePart, color = Color3.new(1, 1, 1) })
			end
		end)
	end
	return rows
end

function Mirror.new(parent: Instance, room: any?, _: any?): Mirror
	-- the bus hands over other things than it did once; the room itself knows its benches
	local inside: any = if room and typeof(room) == "table" and (room :: any).bench then room else Inside.last
	local at: Vector3 = BusPlan.MIRROR.Position
	-- a little lower and further forward than the plan says, so that a driver who looks at the road has all of it in view
	local spot = at + v3(-0.45, -0.5, -0.95)
	local eye = BusPlan.DRIVER.Position + v3(0.3, 3.0, 0.4)
	-- turned to the driver only a little: seen from the wheel its edges stay straight
	local home = CFrame.lookAt(spot, spot + v3(0, 0, 1):Lerp((eye - spot).Unit, 0.35)) * ang(0, 0, 0.012)
	local glass = Carve.part(parent, v3(WIDE, TALL, 0.06), home, Color3.fromRGB(30, 34, 52))
	glass.Name = "MirrorGlass"
	glass.CastShadow = false
	-- from outside you see its back through the windscreen: a painted board, no black hole
	local back =
		Carve.part(parent, v3(WIDE - 0.08, TALL - 0.08, 0.08), home * cf(0, 0, 0.08), Color3.fromRGB(196, 98, 58))
	back.Name = "MirrorBack"
	back.CastShadow = false
	Surface.put(back, "wood")
	task.spawn(frameOf, parent, home)

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = PX
	gui.LightInfluence = 0
	gui.Brightness = 1.15
	gui.MaxDistance = 80
	gui.Name = "Mirror"
	gui.ClipsDescendants = true
	-- the engine draws a stage on a wall only when it hangs under PlayerGui
	gui.ResetOnSpawn = false
	gui.Adornee = glass
	gui.Parent = (Players.LocalPlayer :: Player):WaitForChild("PlayerGui", 20)
	local night = Instance.new("ImageLabel")
	night.Name = "Night"
	night.Size = UDim2.fromScale(1.3, 1)
	night.Position = UDim2.fromScale(-0.15, 0)
	night.BackgroundColor3 = Color3.fromRGB(70, 86, 128)
	night.BorderSizePixel = 0
	night.ImageColor3 = Color3.fromRGB(150, 170, 220)
	night.ZIndex = 1
	night.Parent = gui
	local view = Instance.new("ViewportFrame")
	view.Size = UDim2.fromScale(1, 1)
	view.BorderSizePixel = 0
	view.BackgroundTransparency = 1
	view.ZIndex = 2
	view.Ambient = Color3.fromRGB(190, 164, 146)
	view.LightColor = Color3.fromRGB(255, 216, 164)
	view.LightDirection = v3(0.2, -1, 0.6)
	view.Parent = gui
	-- Colours do not reach a part that wears a picture, so the dark comes from in front: one band for each row
	local shade = Instance.new("Frame")
	shade.Name = "Shade"
	shade.Size = UDim2.fromScale(1, 1)
	shade.BorderSizePixel = 0
	shade.BackgroundColor3 = Color3.fromRGB(7, 9, 28)
	shade.ZIndex = 3
	shade.Parent = gui
	local bands = Instance.new("UIGradient")
	bands.Rotation = 90
	bands.Transparency = NumberSequence.new(1)
	bands.Parent = shade
	local marks = Instance.new("Frame")
	marks.Name = "Marks"
	marks.Size = UDim2.fromScale(1, 1)
	marks.BackgroundTransparency = 1
	marks.ZIndex = 4
	marks.Parent = gui
	task.spawn(function()
		(night :: any).ImageContent = nightPicture()
		eyePicture()
		pawPicture()
		Art.glow()
	end)
	local world = Instance.new("WorldModel")
	Surface.bare(world)
	world.Parent = view
	local cam = Instance.new("Camera")
	cam.FieldOfView = FOV
	cam.CFrame = EYE
	cam.Parent = view
	view.CurrentCamera = cam

	local rows = wallsOf(world)
	local copies: { [number]: BasePart } = {}
	local model: Instance? = if inside
			and typeof(inside) == "table"
			and (inside :: any).model
		then (inside :: any).model
		else nil
	if model then
		for n = 1, 9 do
			local row = BusPlan.SEATS[n * 2].row
			for _, name in { "Bench", "Seat", "Grab" } do
				local p = model:FindFirstChild(name .. n)
				if p and p:IsA("BasePart") then
					local q = p:Clone()
					q.CFrame = stage(p.CFrame, BusPlan.ROW_Z[row])
					q.Parent = world
					if name == "Seat" then
						copies[n] = q
					end
					table.insert(rows[row], { part = q, color = q.Color })
				end
			end
		end
	end
	return setmetatable({
		glass = glass,
		gui = gui,
		view = view,
		world = world,
		marks = marks,
		list = {},
		figures = {},
		rows = rows,
		night = night,
		bands = bands,
		light = { 1, 1, 1, 1, 1 },
		clock = 0,
		dirty = true,
		inside = inside,
		copies = copies,
	}, Mirror)
end

-- Who is in the bus right now. Give it every model that stands or sits in there; it copies new ones and forgets the rest.
-- breath and fog on the glass: a pale sheet with drops that have run down. Off: a paw goes over it from left to right
local fogged: Content? = nil
function Mirror.mist(self: any, on: boolean)
	local pane = self.pane
	if not pane then
		if not on then
			return
		end
		pane = Instance.new("ImageLabel")
		pane.Name = "Mist"
		pane.Size = UDim2.fromScale(1, 1)
		pane.BackgroundTransparency = 1
		pane.BorderSizePixel = 0
		pane.ScaleType = Enum.ScaleType.Stretch
		pane.ZIndex = 9
		pane.ImageTransparency = 1
		local wipe = Instance.new("UIGradient")
		wipe.Name = "Wipe"
		wipe.Parent = pane
		pane.Parent = self.gui
		self.pane = pane
		task.spawn(function()
			fogged = fogged
				or Paint.image(208, 74, function(x, y)
					local k = 0.9 + math.noise(x * 0.03, y * 0.05, 4) * 0.16
					-- a few drops ran down and left a clear line behind
					for i = 1, 6 do
						local at = 14 + i * 29 + math.noise(i * 3.7, y * 0.05) * 5
						local from, to = 6 + i * 7 % 23, 34 + i * 17 % 34
						if y > from and y < to and math.abs(x - at) < 1.7 then
							k *= 0.35
						end
					end
					local c = 0.86 + math.noise(x * 0.05, y * 0.05, 9) * 0.06
					return c * 0.95, c * 0.99, c, math.clamp(k, 0, 0.97)
				end)
			pane.ImageContent = fogged
		end)
	end
	local wipe = pane:FindFirstChild("Wipe") :: UIGradient
	if on then
		wipe.Transparency = NumberSequence.new(0)
		wipe.Offset = Vector2.zero
		TweenService:Create(pane, TweenInfo.new(2.5), { ImageTransparency = 0 }):Play()
	else
		pane.ImageTransparency = 0
		wipe.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.49, 1),
			NumberSequenceKeypoint.new(0.51, 0),
			NumberSequenceKeypoint.new(1, 0),
		})
		wipe.Offset = Vector2.new(-0.55, 0)
		local t =
			TweenService:Create(wipe, TweenInfo.new(0.5, Enum.EasingStyle.Sine), { Offset = Vector2.new(0.55, 0) })
		t.Completed:Once(function(how)
			if how == Enum.PlaybackState.Completed then
				pane.ImageTransparency = 1
			end
		end)
		t:Play()
	end
end

function Mirror.show(self: Mirror, models: { Model })
	local keep: { [Model]: boolean } = {}
	for _, m in models do
		keep[m] = true
		-- somebody took a cup, put on a hat or fell asleep: a new copy. A blink comes and goes and is not worth one
		local had = self.figures[m]
		if had then
			if had.count == #m:GetChildren() then
				had.odd = 0
			elseif had.odd == 0 then
				had.odd = os.clock()
			elseif os.clock() - had.odd > 0.35 then
				had.clone:Destroy()
				self.figures[m] = nil
			end
		end
		if not self.figures[m] then
			local archivable = m.Archivable
			m.Archivable = true
			local clone = m:Clone()
			m.Archivable = archivable
			local parts: { Copy } = {}
			local from: { Instance }, to: { Instance } = m:GetDescendants(), clone:GetDescendants()
			-- a clone keeps the order, except for things that cannot be cloned
			if #from ~= #to then
				local list: { Instance } = {}
				for _, d in from do
					if d.Archivable then
						table.insert(list, d)
					end
				end
				from = list
			end
			for i, d in to do
				local source = from[i]
				if d:IsA("BasePart") and source and source:IsA("BasePart") then
					d.Anchored = true
					table.insert(parts, { from = source, to = d, color = source.Color, clear = source.Transparency })
				end
			end
			for _, d in to do
				if
					d:IsA("LuaSourceContainer")
					or d:IsA("Light")
					or d:IsA("ParticleEmitter")
					or d:IsA("Sound")
					or d:IsA("JointInstance")
					or d:IsA("Constraint")
					or d:IsA("BillboardGui")
					or d:IsA("Trail")
					or d:IsA("Highlight")
				then
					d:Destroy()
				end
			end
			clone.Parent = self.world
			self.figures[m] = { model = m, clone = clone, parts = parts, lit = -1, count = #m:GetChildren(), odd = 0 }
			self.dirty = true
		end
	end
	for m, f in self.figures do
		if not keep[m] then
			f.clone:Destroy()
			self.figures[m] = nil
			self.dirty = true
		end
	end
end

local DIM = Color3.fromRGB(58, 62, 104)
local function dim(c: Color3, k: number): Color3
	local d = DIM:Lerp(Color3.new(1, 1, 1), k)
	return Color3.new(c.R * d.R, c.G * d.G, c.B * d.B)
end

function Mirror.lamp(self: Mirror, row: number, k: number)
	local old = self.light[row]
	if not old or old == k or (math.abs(old - k) < 0.02 and k ~= 0 and k ~= 1) then
		return
	end
	self.light[row] = k
	for _, r in self.rows[row] do
		r.part.Color = dim(r.color, k)
	end
	-- row 5 is at the top of the glass, row 1 at the bottom
	local keys: { NumberSequenceKeypoint } = {}
	local function key(at: number, lit: number)
		table.insert(keys, NumberSequenceKeypoint.new(math.clamp(at, 0, 1), 0.22 + 0.78 * math.clamp(lit, 0, 1)))
	end
	key(0, self.light[5])
	for r = 5, 1, -1 do
		local at = onGlass(v3(0, 3, BusPlan.ROW_Z[r]))
		key(math.clamp(at.Y, 0.02, 0.96), self.light[r])
	end
	key(1, self.light[1])
	self.bands.Transparency = NumberSequence.new(keys)
	self.dirty = true
end

function Mirror.sky(self: Mirror, color: Color3)
	self.night.ImageColor3 = color:Lerp(Color3.new(1, 1, 1), 0.35)
end
function Mirror.dark(self: Mirror, k: number)
	self.night.ImageTransparency = k * 0.94
	self.night.BackgroundColor3 = Color3.fromRGB(70, 86, 128):Lerp(Color3.fromRGB(6, 8, 14), k)
end

-- In the window at the back: two lamps far away, higher from trip to trip, and in the end ears round them
function Mirror.storm(self: Mirror, look: any)
	local me: any = self
	local z = FAR[5] + 7.3
	local b = me.bear
	if not b then
		local function ball(name: string, size: number, color: Color3, neon: boolean): BasePart
			local p = Carve.part(me.world, Vector3.one * size, cf(0, 8, z), color)
			p.Shape, p.Name, p.Transparency = Enum.PartType.Ball, name, 1
			Surface.put(p, if neon then "glow" else "plain")
			return p :: BasePart
		end
		local fur = Color3.fromRGB(150, 118, 160)
		b = {
			eyes = {
				ball("StormEye", 0.42, Color3.fromRGB(255, 206, 120), true),
				ball("StormEye", 0.42, Color3.fromRGB(255, 206, 120), true),
			},
			head = {
				ball("StormHead", 1.7, fur, false),
				ball("StormEar", 0.8, fur, false),
				ball("StormEar", 0.8, fur, false),
			},
			key = "",
		}
		me.bear = b
	end
	-- a new picture only when something in it has changed
	local function r(x: number): number
		return math.floor(x * 24 + 0.5) / 24
	end
	local eyes, open, up, body = r(look.eyes), r(look.open), r(look.up), r(look.body)
	local key = eyes .. " " .. open .. " " .. up .. " " .. body
	if key == b.key then
		return
	end
	b.key = key
	local y = 5.75 + up * 0.6
	for i, p in b.eyes do
		local s = if i == 1 then -1 else 1
		p.Size = v3(0.42, math.max(0.42 * open, 0.05), 0.3)
		p.CFrame = cf(s * (0.3 + 0.16 * body), y, z - 0.5 - body * 0.9)
		p.Transparency = 1 - eyes
	end
	for i, p in b.head do
		p.CFrame = if i == 1
			then cf(0, y - 0.35 - (1 - body) * 1.4, z)
			else cf((i * 2 - 5) * 0.72, y + 0.62 - (1 - body) * 1.6, z)
		p.Transparency = if body > 0.02 then 0 else 1
	end
	self.dirty = true
end

-- the old bus calls this for things that are bought; here it only asks for a new picture
function Mirror.part(self: Mirror, _: string, _: boolean)
	self.dirty = true
end

-- ---------------------------------------------------------------- the eye and the paw
-- the nearest seat; places in the aisle keep their own
local function seatAt(p: Vector3): Vector3
	if math.abs(p.X) < 4.4 then
		return v3(p.X, 0, p.Z)
	end
	local best, near = p, 4
	for n = 1, 18 do
		local s: Vector3 = BusPlan.SEATS[n].at.Position
		local d = (s - v3(p.X, s.Y, p.Z)).Magnitude
		if d < near then
			best, near = s, d
		end
	end
	return best
end

function Mirror.mark(self: Mirror, at: Vector3, life: number, eye: boolean, color: Color3): Mark
	local seat = seatAt(at)
	local spot, stud = onGlass(v3(seat.X, 3.5, seat.Z))
	-- never smaller than a sixth of the glass, or a phone loses it
	local size = math.max(stud * 1.7 * (if eye then 1.95 else 1.5), if eye then 0.29 else 0.22) * TALL * PX
	local group = Instance.new("Frame")
	group.BackgroundTransparency = 1
	group.AnchorPoint = v2(0.5, 0.5)
	-- the whole eye stays on the glass, also over the two places right in front
	local edge = size * 0.46 / (WIDE * PX)
	group.Position = UDim2.fromScale(math.clamp(spot.X, edge, 1 - edge), math.clamp(spot.Y, 0.14, 0.84))
	group.Size = UDim2.fromOffset(size, size)
	group.ZIndex = 4
	group.Parent = self.marks
	local wash: ImageLabel? = nil
	if eye then
		-- green light on the seat, the wall and the neighbour
		local w = Instance.new("ImageLabel")
		w.BackgroundTransparency = 1
		w.AnchorPoint = v2(0.5, 0.5)
		w.Position = UDim2.fromScale(0.5, 0.55)
		w.Size = UDim2.fromScale(2.3, 2.3)
		w.ImageColor3 = Color3.fromRGB(70, 255, 96);
		(w :: any).ImageContent = Art.glow()
		w.ZIndex = 4
		w.Parent = group
		wash = w
	end
	local face = Instance.new("ImageLabel")
	face.BackgroundTransparency = 1
	face.AnchorPoint = v2(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.fromScale(1, 0)
	face.ImageColor3 = color;
	(face :: any).ImageContent = if eye then eyePicture() else pawPicture()
	face.ZIndex = 5
	face.Parent = group
	local m: Mark =
		{ group = group, wash = wash, face = face, seat = seat, size = size, age = 0, life = life, eye = eye }
	table.insert(self.list, m)
	return m
end

function Mirror.eye(self: Mirror, at: Vector3, seconds: number?)
	self:mark(at, seconds or 2, true, Color3.new(1, 1, 1))
end

function Mirror.paw(self: Mirror, at: Vector3, stripe: number)
	-- one paw for each colour, the newest
	local color = Art.STRIPES[stripe] or C.cream
	for i = #self.list, 1, -1 do
		local m = self.list[i]
		if not m.eye and m.face.ImageColor3 == color then
			m.group:Destroy()
			table.remove(self.list, i)
		end
	end
	self:mark(at, 4, false, color)
end

local function stepMarks(self: Mirror, dt: number)
	for i = #self.list, 1, -1 do
		local m = self.list[i]
		m.age += dt
		local t, left = m.age, m.life - m.age
		if left <= 0 then
			m.group:Destroy()
			table.remove(self.list, i)
			continue
		end
		if m.eye then
			-- it opens, looks left and right, blinks once and shuts
			local open = math.min(1, t / 0.14) * math.min(1, left / 0.16)
			local blink = math.abs(t - m.life * 0.58)
			if blink < 0.09 then
				open *= blink / 0.09
			end
			local pop = 1 + 0.22 * math.exp(-t * 9) * math.cos(t * 26)
			m.face.Size = UDim2.fromScale(pop, pop * (0.08 + 0.92 * open))
			m.face.Position = UDim2.fromScale(0.5 + math.sin(t * 3.4) * 0.03, 0.5)
			if m.wash then
				local beat = 0.24 + 0.1 * math.sin(t * 9)
				m.wash.ImageTransparency = 1 - (1 - beat) * math.min(1, t / 0.1) * math.min(1, left / 0.3)
			end
		else
			local k = math.min(1, t / 0.18)
			local pop = k * (1 + 0.35 * math.exp(-t * 7) * math.sin(t * 20))
			m.face.Size = UDim2.fromScale(pop, pop)
			m.face.Rotation = math.sin(t * 3) * 7
			m.face.ImageTransparency = 1 - math.min(1, left / 0.25)
		end
	end
end

-- Which seat somebody means who taps or clicks the glass. nil when it was beside the glass
function Mirror.pick(self: Mirror, screen: Vector2): Vector3?
	local cam = workspace.CurrentCamera
	if not cam then
		return nil
	end
	local ray = cam:ViewportPointToRay(screen.X, screen.Y)
	local home = self.glass.CFrame
	local from, dir = home:PointToObjectSpace(ray.Origin), home:VectorToObjectSpace(ray.Direction)
	if dir.Z <= 0 then
		return nil
	end
	local hit = from + dir * (-from.Z / dir.Z)
	-- a thumb is wide: a little beside the frame still counts
	if math.abs(hit.X) > WIDE / 2 + 0.3 or math.abs(hit.Y) > TALL / 2 + 0.3 then
		return nil
	end
	-- looking at its front (-Z), right is local -X
	local uv = v2(0.5 - hit.X / WIDE, 0.5 - hit.Y / TALL)
	local best: Vector3?, near = nil, math.huge
	for n = 1, 18 do
		local s: Vector3 = BusPlan.SEATS[n].at.Position
		local p = onGlass(v3(s.X, 3.2, s.Z))
		local d = ((p - uv) * v2(WIDE, TALL)).Magnitude
		if d < near then
			best, near = s + v3(0, 1.6, 0), d
		end
	end
	return best
end

-- True while this camera can see the glass
function Mirror.seen(self: Mirror, camera: Camera): boolean
	local at = self.glass.CFrame
	local eye = camera.CFrame.Position
	if (eye - at.Position):Dot(at.LookVector) < 0.5 or math.abs(eye.X) > 9 or math.abs(eye.Z) > 25 or eye.Y > 12.4 then
		return false
	end
	for _, q in { 0, -0.4, 0.4 } do
		local _, on = camera:WorldToViewportPoint(at * v3(q * WIDE, 0, 0))
		if on then
			return true
		end
	end
	return false
end

function Mirror.step(self: Mirror, dt: number, camera: Camera)
	stepMarks(self, dt)
	self.clock += dt
	if self.clock < EVERY or (not self.dirty and not self:seen(camera)) then
		return
	end
	self.clock = 0
	self.dirty = false
	-- benches that fold
	if self.inside then
		for n = 7, 9 do
			local copy, b = self.copies[n], (self.inside :: any).bench[n]
			if copy and b and b.seat then
				copy.CFrame = stage(b.seat.CFrame, b.at.Position.Z)
			end
		end
	end
	for _, f in self.figures do
		local first = f.parts[1]
		if not first then
			continue
		end
		local z = (f.model.PrimaryPart or first.from).Position.Z
		local back = v3(0, 0, stageZ(z) - z)
		local lit = self.light[rowOf(z)]
		local tint = math.abs(lit - f.lit) > 0.02
		f.lit = if tint then lit else f.lit
		for _, p in f.parts do
			p.to.CFrame = flip(p.from.CFrame) + back
			if tint then
				p.to.Color = dim(p.color, lit)
			end
			if p.from.Transparency ~= p.clear then
				p.clear = p.from.Transparency
				p.to.Transparency = p.clear
			end
			if p.from.Size ~= p.to.Size then
				p.to.Size = p.from.Size
			end
		end
	end
end

function Mirror.destroy(self: Mirror)
	self.gui:Destroy()
	self.glass:Destroy()
end

return Mirror
