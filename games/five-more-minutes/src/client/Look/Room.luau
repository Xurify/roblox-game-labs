--!strict
--[[ The bedroom, and the big alarm clock in it. Studs from the middle of the floor; the camera looks towards -z.
  Room.build(origin)
  Room.show(on)                     Room.hole(k)      0 = floor, 1 = open where the beds go through
  Room.beds(slots)                  { [slot] = true }: a bed for each
  Room.bed(slot, floor?)            moves a bed: height of what it stands on, nil = back in the room
  Room.guest(on)                    somebody lives under your bed
  Room.clock                        { face: CFrame (front = -z towards you), radius, hand(seconds), marks(best, next), ring(k) }
  Room.at(x, y, z) -> CFrame ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = script.Parent
local Config = require(ReplicatedStorage.Shared.Config)
local Place = require(ReplicatedStorage.Shared.Place)
local Make = require(Look.Make)

local Room = {}

local rgb, V, C, A = Color3.fromRGB, Vector3.new, CFrame.new, CFrame.Angles
local FABRIC, WOOD, NEON = Enum.Material.SmoothPlastic, Enum.Material.WoodPlanks, Enum.Material.Neon
local pi = math.pi

local folder = Instance.new("Folder")
folder.Name = "Room"
Room.folder = folder
Room.origin = Vector3.zero

function Room.at(x: number, y: number, z: number): CFrame
	return CFrame.new(Room.origin + V(x, y, z))
end

local function wall(size: Vector3, x: number, y: number, z: number, c: Color3, m: Enum.Material): Part
	local p = Instance.new("Part")
	p.Size = size
	p.CFrame = Room.at(x, y, z)
	p.Color = c
	p.Material = m
	p.Anchored = true
	Make.quiet(p)
	p.Parent = folder
	return p
end

local floors: { BasePart } = {}
local beds: { [number]: { model: Model, floor: number } } = {}
local guest = Make.figure("Guest")

local function bed(slot: number): Model
	local m = Make.figure("Bed")
	local w = rgb(150, 104, 74)
	local quilt = ({ rgb(120, 146, 206), rgb(204, 128, 118), rgb(126, 172, 142), rgb(206, 172, 110) })[slot]
	local top = Place.Mattress
	Make.part(m, "block", V(6, 1, 10), C(0, 0.9, 0), w, Enum.Material.Wood)
	Make.part(m, "block", V(5.7, 0.9, 9.7), C(0, 1.8, 0), rgb(244, 238, 226), FABRIC)
	Make.part(m, "block", V(6.4, 4.6, 0.5), C(0, 2.3, -5.1), w, Enum.Material.Wood)
	Make.part(m, "rod", V(6.4, 1, 1), C(0, 4.6, -5.1), w, Enum.Material.Wood)
	Make.part(m, "block", V(6.3, 2.2, 0.5), C(0, 1.1, 5.1), w, Enum.Material.Wood)
	Make.part(m, "ball", V(4, 1.2, 2.2), C(0, top + 0.35, -3.5) * A(-0.35, 0, 0), rgb(250, 246, 238), FABRIC)
	-- the quilt, in squares, over your legs
	for i = 0, 2 do
		for j = 0, 3 do
			Make.part(
				m,
				"block",
				V(2.06, 0.75, 1.62),
				C(-2.05 + i * 2.05, top + 0.32, -0.6 + j * 1.6),
				if (i + j) % 2 == 0 then quilt else quilt:Lerp(rgb(250, 244, 232), 0.55),
				FABRIC
			)
		end
	end
	for _, s in { -1, 1 } do
		Make.part(m, "block", V(0.35, 1.3, 6.5), C(s * 3.05, top - 0.35, 1.9), quilt, FABRIC)
	end
	return m
end

local clock = {
	face = CFrame.identity,
	radius = 1.9,
	body = Make.figure("AlarmClock"),
	pivot = Make.figure("Hand"),
	best = Make.figure("Best"),
	next = Make.figure("Next"),
}
Room.clock = clock

function Room.angle(seconds: number): number
	return seconds / 210 * 2 * pi
end

local function buildClock()
	local stool = rgb(170, 118, 80)
	wall(V(3.4, 0.4, 3), -5.2, 2, 6.2, stool, Enum.Material.Wood)
	for _, x in { -1.3, 1.3 } do
		for _, z in { -1.1, 1.1 } do
			wall(V(0.35, 1.9, 0.35), -5.2 + x, 0.95, 6.2 + z, stool, Enum.Material.Wood)
		end
	end
	-- its front looks at you: +z, a little to the middle and up
	clock.face = Room.at(-5.2, 4.75, 6.6) * A(0, 0.32, 0) * A(-0.1, 0, 0)
	local m = clock.body
	local red, gold = rgb(200, 74, 66), rgb(246, 206, 118)
	local r = clock.radius
	local flat = A(0, pi / 2, 0)
	Make.part(m, "rod", V(1.3, r * 2 + 0.55, r * 2 + 0.55), C(0, 0, -0.7) * flat, red)
	Make.part(m, "rod", V(0.12, r * 2 + 0.1, r * 2 + 0.1), C(0, 0, 0) * flat, rgb(252, 244, 224))
	for _, s in { -1, 1 } do
		Make.part(m, "ball", V(1.5, 1.2, 1.3), C(s * 1.15, 2.45, -0.7) * A(0, 0, s * -0.5), gold)
		Make.part(m, "rod", V(0.9, 0.35, 0.35), C(s * 1.2, -2.2, -0.7) * A(0, 0, pi / 2 + s * 0.5), gold)
	end
	Make.part(m, "ball", V(0.55, 0.9, 0.55), C(0, 2.6, -0.7), gold)
	for s = Config.AlarmMin, Config.AlarmMax, Config.AlarmStep do
		local a = Room.angle(s)
		local big = s % 30 == 0
		Make.part(
			m,
			"block",
			V(if big then 0.13 else 0.08, if big then 0.4 else 0.22, 0.05),
			C(math.sin(a) * (r - 0.3), math.cos(a) * (r - 0.3), 0.09) * A(0, 0, -a),
			rgb(80, 60, 70)
		)
	end
	-- numbers
	local plate = Instance.new("Part")
	plate.Size = V(r * 2, r * 2, 0.05)
	plate.Transparency = 1
	Make.quiet(plate)
	plate.CastShadow = false
	Make.weld(m, plate, C(0, 0, 0.09) * A(0, pi, 0))
	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	gui.PixelsPerStud = 100
	gui.LightInfluence = 0.4
	gui.Parent = plate
	for s = 30, 180, 30 do
		local a = Room.angle(s)
		local l = Instance.new("TextLabel")
		l.AnchorPoint = Vector2.new(0.5, 0.5)
		l.Position = UDim2.fromScale(0.5 + math.sin(a) * 0.27, 0.5 - math.cos(a) * 0.27)
		l.Size = UDim2.fromOffset(90, 44)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextSize = 40
		l.TextColor3 = rgb(80, 60, 70)
		l.Text = Config.clock(s)
		l.Parent = gui
	end
	Make.move(m, clock.face)
	m.Parent = folder
	local h = clock.pivot
	Make.part(h, "block", V(0.2, 1.5, 0.12), C(0, 0.62, 0.2), rgb(200, 74, 66))
	local knob = Make.part(h, "ball", V(0.62, 0.62, 0.3), C(0, 1.42, 0.24), rgb(255, 120, 90), NEON)
	knob.Name = "Knob"
	Make.part(h, "rod", V(0.22, 0.5, 0.5), C(0, 0, 0.2) * flat, rgb(80, 60, 70))
	h.Parent = folder
	Make.part(clock.best, "ball", V(0.34, 0.34, 0.3), C(0, r + 0.12, 0.1), rgb(80, 60, 70))
	Make.part(clock.next, "ball", V(0.42, 0.42, 0.34), C(0, r + 0.12, 0.1), rgb(255, 214, 110), NEON)
	Room.hand(Config.AlarmMin)
	Room.marks(0, 0)
end

local shake = 0
function Room.hand(seconds: number)
	Make.move(clock.pivot, clock.face * A(0, 0, -Room.angle(seconds)))
end
-- a dark pin at your best, a golden one at the next mark
function Room.marks(best: number, next: number)
	clock.best.Parent = if best > 0 then folder else nil
	clock.next.Parent = if next > 0 then folder else nil
	Make.move(clock.best, clock.face * A(0, 0, -Room.angle(best)))
	Make.move(clock.next, clock.face * A(0, 0, -Room.angle(next)))
end
function Room.ring(k: number)
	shake = k
end

function Room.build(origin: Vector3)
	Room.origin = origin + V(0, Place.RoomY, 0)
	local s = Place.Room
	local paper, dark = rgb(112, 92, 128), rgb(128, 86, 62)
	-- the floor is made of rows, the ones under the beds can open
	for i = 0, 9 do
		local p = wall(
			V(3.05, 0.6, s.Z + 6),
			-s.X / 2 + 1.5 + i * 3,
			-0.3,
			1.5,
			if i % 2 == 0 then dark else dark:Lerp(rgb(90, 60, 46), 0.35),
			WOOD
		)
		table.insert(floors, p)
	end
	wall(V(s.X, s.Y, 0.5), 0, s.Y / 2, -s.Z / 2, paper, FABRIC)
	for _, x in { -1, 1 } do
		wall(V(0.5, s.Y, s.Z + 8), x * s.X / 2, s.Y / 2, 2, paper:Lerp(rgb(60, 50, 80), 0.15), FABRIC)
	end
	wall(V(s.X, 0.5, s.Z + 8), 0, s.Y, 2, rgb(96, 82, 110), FABRIC)
	wall(V(s.X, 1.1, 0.7), 0, 0.55, -s.Z / 2 + 0.3, rgb(226, 214, 196), Enum.Material.Wood)
	-- the window
	wall(V(6.4, 5.4, 0.2), 7.5, 8, -s.Z / 2 + 0.3, rgb(28, 36, 84), NEON)
	for _, f in
		{
			{ 6.8, 0.4, 0, 2.7 },
			{ 6.8, 0.4, 0, -2.7 },
			{ 0.4, 5.8, 3.2, 0 },
			{ 0.4, 5.8, -3.2, 0 },
			{ 0.2, 5.4, 0, 0 },
			{ 6.4, 0.2, 0, 0 },
		}
	do
		wall(V(f[1], f[2], 0.4), 7.5 + f[3], 8 + f[4], -s.Z / 2 + 0.45, rgb(226, 214, 196), Enum.Material.Wood)
	end
	for i = 0, 8 do
		local star = wall(
			V(0.14, 0.14, 0.1),
			5 + (i * 0.71) % 5.2,
			5.8 + (i * 1.37) % 4.4,
			-s.Z / 2 + 0.42,
			rgb(255, 246, 214),
			NEON
		)
		star.CastShadow = false
	end
	-- the lamp, on its own little table, and the plant that is always thirsty
	wall(V(2.4, 2.6, 2.4), -4.7, 1.3, -10, rgb(150, 104, 74), Enum.Material.Wood)
	local shade = Make.figure("Lamp")
	Make.part(shade, "rod", V(1.4, 0.4, 0.4), C(0, 0.7, 0) * A(0, 0, pi / 2), rgb(200, 150, 100))
	local bulb = Make.part(shade, "ball", V(2.6, 1.9, 2.6), C(0, 2.1, 0), rgb(255, 214, 150), NEON)
	bulb.CastShadow = false
	Make.light(bulb, rgb(255, 196, 128), 2.3, 34, true)
	Make.move(shade, Room.at(-4.7, 2.6, -10))
	shade.Parent = folder
	local fill = wall(V(0.2, 0.2, 0.2), 0, 11, 9, paper, FABRIC)
	fill.Transparency = 1
	Make.light(fill, rgb(255, 206, 160), 0.75, 34)
	wall(V(1.7, 1.5, 1.7), 12.6, 0.75, -9.8, rgb(196, 112, 84), Enum.Material.Brick)
	local plant = Make.figure("Plant")
	for i = 0, 6 do
		local a = i / 7 * 2 * pi
		Make.part(
			plant,
			"ball",
			V(0.7, 2.6, 0.25),
			C(math.cos(a) * 0.5, 1.3, math.sin(a) * 0.5) * A(math.sin(a) * 0.45, 0, -math.cos(a) * 0.45),
			rgb(104, 164, 104),
			FABRIC
		)
	end
	Make.move(plant, Room.at(12.6, 1.4, -9.8))
	plant.Parent = folder
	Room.plant = plant
	-- a rug
	local rug = wall(V(0.12, 13, 13), 0, 0.05, 6.5, rgb(206, 172, 130), FABRIC)
	rug.Shape = Enum.PartType.Cylinder
	rug.CFrame = Room.at(0, 0.05, 6.5) * A(0, 0, pi / 2)
	table.insert(floors, rug)
	buildClock()
	-- two eyes and a pair of mittens under the first bed
	for _, x in { -0.7, 0.7 } do
		Make.part(guest, "ball", V(0.5, 0.16, 0.1), C(x, 0.75, 0), rgb(255, 236, 190), NEON)
		Make.part(guest, "ball", V(1.3, 0.7, 1.2), C(x * 2.4, 0.35, 0.9), rgb(236, 224, 214), FABRIC)
	end
end
Room.plant = nil :: Model?

function Room.show(on: boolean)
	folder.Parent = if on then workspace else nil
end

function Room.hole(k: number)
	for _, p in floors do
		p.Transparency = k
	end
end

function Room.beds(slots: { [number]: boolean })
	for slot = 1, Config.Players do
		if slots[slot] and not beds[slot] then
			local m = bed(slot)
			beds[slot] = { model = m, floor = Place.RoomY }
			Room.bed(slot)
		elseif not slots[slot] and beds[slot] then
			beds[slot].model:Destroy()
			beds[slot] = nil
		end
	end
end

function Room.bed(slot: number, floor: number?)
	local b = beds[slot]
	if b then
		b.floor = floor or Place.RoomY
		b.model.Parent = if floor then workspace else folder
		Make.move(b.model, CFrame.new(Room.origin - V(0, Place.RoomY, 0) + Place.Beds[slot] + V(0, b.floor, 0)))
	end
end

function Room.guest(on: boolean, slot: number)
	guest.Parent = if on then folder else nil
	Make.move(guest, Room.at(Place.Beds[slot].X, 0, Place.Beds[slot].Z + 5.6))
end

-- the clock trembles when it rings, the eyes under the bed blink
function Room.step(t: number)
	if clock.body.Parent then
		local w = shake * math.sin(t * 60) * 0.05
		Make.move(clock.body, clock.face * CFrame.new(w, 0, 0) * A(0, 0, w))
	end
	if guest.Parent then
		local blink = if (t % 4.7) < 0.14 then 1 else 0
		for _, p in guest:GetChildren() do
			if p:IsA("BasePart") and p.Material == NEON then
				p.LocalTransparencyModifier = blink
			end
		end
	end
end

return Room
