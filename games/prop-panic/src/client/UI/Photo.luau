--!strict
-- Photo: an instant picture of a corner of the house, taken through the Collector's eyes.
-- The server only remembers where he stood and where you stood; the picture is rebuilt from the real room.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Felt = require(script.Parent.Felt)
local ClearView = require(Client.House.ClearView)
local Collector = require(Client.House.Collector)
local Toy = require(script.Parent.Toy)

local Photo = {}
local V2, V3 = Vector2.new, Vector3.new
local off, scl = UDim2.fromOffset, UDim2.fromScale
local RGB = Color3.fromRGB

local REACH = 52
local FOV = 58
local DARK = RGB(58, 40, 96)
local SKIP = { Critters = true, Collectors = true, Bots = true, Decoys = true, Keys = true, HallDressing = true }

export type Shot = { m: string, k: string, s: string?, e: { number }, p: { number }, y: number, b: number? }

local function vec(t: any): Vector3?
	if type(t) ~= "table" then
		return nil
	end
	local x, y, z = tonumber(t[1]), tonumber(t[2]), tonumber(t[3])
	if x and y and z then
		return V3(x, y, z)
	end
	return nil
end

-- Where he stood, framed so the toy sits low in the picture and the room rises behind it.
local function frameOf(eyes: Vector3, toy: Vector3, tall: number): CFrame
	local flat = V3(toy.X - eyes.X, 0, toy.Z - eyes.Z)
	local dir = if flat.Magnitude > 0.2 then flat.Unit else V3(0, 0, -1)
	local d = math.clamp(flat.Magnitude, 6.2, 14)
	local at = V3(toy.X, toy.Y, toy.Z) - dir * d + V3(0, 4.6, 0)
	local middle = toy + V3(0, tall * 0.5, 0)
	local down = math.atan2(at.Y - middle.Y, d)
	local pitch = down - math.rad(9)
	return CFrame.lookAt(at, at + dir) * CFrame.Angles(-pitch, 0, 0)
end

-- The boo picture: both of them from the side, you close to the lens, him in the air behind you.
-- Whichever side of the room has space for the camera wins.
local function booFrame(toy: Vector3, him: Vector3): CFrame
	local to = V3(him.X - toy.X, 0, him.Z - toy.Z).Unit
	local middle = V3(toy.X, toy.Y, toy.Z):Lerp(V3(him.X, toy.Y, him.Z), 0.55)
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = CollectionService:GetTagged("PP_Wall")
	local best, far = -to, 0
	for _, deg in { 125, -125, 105, -105, 145, -145, 80, -80, 165 } do
		local way = CFrame.Angles(0, math.rad(deg), 0):VectorToWorldSpace(to)
		local hit = workspace:Raycast(middle + V3(0, 3, 0), way * 14.5, params)
		local free = if hit then hit.Distance - 0.8 else 13.5
		if free > far + 0.5 then
			best, far = way, free
		end
	end
	local at = middle + best * math.max(far, 8.5) + V3(0, 3.1, 0)
	return CFrame.lookAt(at, middle + V3(0, 4.9, 0))
end

local function skip(inst: Instance): boolean
	return SKIP[inst.Name] == true or inst:IsA("Camera") or inst:IsA("Terrain")
end

-- Everything solid he could see from there. Walks the tree in slices so the game never hitches.
local function gather(cam: CFrame, alive: () -> boolean): { BasePart }
	local found: { BasePart } = {}
	local people: { [Instance]: boolean } = {}
	for _, pl in Players:GetPlayers() do
		if pl.Character then
			people[pl.Character] = true
		end
	end
	local at, look = cam.Position, cam.LookVector
	local t = os.clock()
	local stack: { Instance } = { workspace }
	while #stack > 0 do
		local inst = table.remove(stack) :: Instance
		for _, c in inst:GetChildren() do
			if skip(c) or people[c] then
				continue
			end
			if c:IsA("BasePart") then
				local p = c :: BasePart
				if p.Transparency < 0.95 and p.LocalTransparencyModifier < 0.9 then
					local way = p.Position - at
					local r = p.Size.Magnitude / 2
					local ahead = way:Dot(look)
					if ahead > -r and way.Magnitude < REACH + r then
						local side = (way - look * ahead).Magnitude
						if side < math.max(0, ahead) * 0.95 + r then
							table.insert(found, p)
						end
					end
				end
			elseif #c:GetChildren() > 0 then
				table.insert(stack, c)
			end
		end
		if os.clock() - t > 0.003 then
			task.wait()
			if not alive() then
				return {}
			end
			t = os.clock()
		end
	end
	return found
end

local KEEP = { SpecialMesh = true, Decal = true, Texture = true, SurfaceAppearance = true }

-- Which way a toy looks in a picture: as it stood, but never with its face turned away from the lens.
local function turned(yaw: number, toy: Vector3, lens: Vector3, most: number): number
	local want = math.atan2(-(lens.X - toy.X), -(lens.Z - toy.Z))
	local diff = (yaw - want + math.pi) % (2 * math.pi) - math.pi
	return want + math.clamp(diff, -math.rad(most), math.rad(most))
end

-- Fills a ViewportFrame with the shot. Yields; safe to destroy the frame halfway.
function Photo.develop(view: ViewportFrame, shot: any): boolean
	local eyes, toy = vec(shot and shot.e), vec(shot and shot.p)
	if not eyes or not toy then
		return false
	end
	local function alive(): boolean
		return view.Parent ~= nil
	end
	local world = Instance.new("WorldModel")
	world.Parent = view
	local boo = shot.b ~= nil
	local model, pair = Toy.model(tostring(shot.k), { skin = shot.s, eyes = true })
	local tall = 3
	local yaw = tonumber(shot.y) or 0
	local set: CFrame?
	if boo then
		-- the two of them closer together than they were: every good picture cheats a little
		local way = V3(eyes.X - toy.X, 0, eyes.Z - toy.Z)
		way = if way.Magnitude > 0.5 then way.Unit * math.clamp(way.Magnitude, 5.4, 6.6) else V3(0, 0, 6)
		local him = toy + way
		local side = booFrame(toy, him)
		set = side
		local villain = Collector.figure("Collector", nil, 1)
		villain.WorldPivot = CFrame.new()
		for _, d in villain:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
			end
		end
		local lens = side.Position
		local look = V3(toy.X, 0, toy.Z):Lerp(V3(lens.X, 0, lens.Z), 0.4)
		villain:PivotTo(CFrame.lookAt(him + V3(0, 1.7, 0), V3(look.X, him.Y + 1.7, look.Z)))
		villain.Parent = world
		yaw = turned(math.atan2(-way.X, -way.Z), toy, lens, 40)
	else
		yaw = turned(yaw, toy, eyes, 32)
	end
	if model then
		-- a chair pressed against the wallpaper would lose its back in it
		local size = model:GetExtentsSize()
		toy = ClearView.offWalls(toy, math.max(size.X, size.Z) / 2 + 0.2)
		local spot = CFrame.new(toy) * CFrame.Angles(0, yaw, 0)
		tall = size.Y
		model.WorldPivot = CFrame.new()
		model:PivotTo(spot)
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") then
				d.Anchored = true
				d.LocalTransparencyModifier = 0
			end
		end
		-- looking straight up at him, holding its breath
		for _, e in pair do
			e.Size *= 1.12
		end
		model.Parent = world
	end
	local cam = set or frameOf(eyes, toy, tall)
	local camera = Instance.new("Camera")
	camera.FieldOfView = FOV
	camera.CFrame = cam
	camera.Parent = view
	view.CurrentCamera = camera
	local dir = cam.LookVector
	view.Ambient = RGB(118, 96, 150)
	view.LightColor = RGB(255, 226, 178)
	view.LightDirection = V3(dir.X, -0.75, dir.Z)
	local t = os.clock()
	for _, p in gather(cam, alive) do
		if not p.Parent then
			continue
		end
		-- a toy standing exactly here is one of us, already in the picture
		local flat = V3(p.Position.X - toy.X, 0, p.Position.Z - toy.Z).Magnitude
		if flat < 1 and p.Size.Magnitude < 14 and p.Position.Y > toy.Y + 0.3 then
			continue
		end
		-- right in front of the lens
		if (p.Position - cam.Position).Magnitude < 3.4 and p.Size.Magnitude < 16 then
			continue
		end
		local ok, copy = pcall(function(): any
			return p:Clone()
		end)
		if ok and copy then
			for _, c in copy:GetChildren() do
				if not KEEP[c.ClassName] then
					c:Destroy()
				end
			end
			copy.Anchored = true
			local far = math.clamp(((p.Position - toy).Magnitude - p.Size.Magnitude * 0.3 - 6) / 40, 0, 0.62)
			copy.Color = p.Color:Lerp(DARK, far)
			copy.LocalTransparencyModifier = 0
			copy.Parent = world
		end
		if os.clock() - t > 0.003 then
			task.wait()
			if not alive() then
				return false
			end
			t = os.clock()
		end
	end
	return true
end

-- Soft dark corners, warm middle: the light of one lantern.
local function vignette(parent: Instance)
	local l: any = Instance.new("ImageLabel")
	l.Name = "Lantern"
	l.BackgroundTransparency = 1
	l.Size = scl(1, 1)
	l.ZIndex = 4
	l.Parent = parent
	Felt.picture("photoLantern", 120, 100, l, function(x, y)
		local dx, dy = (x / 120 - 0.5) * 2, (y / 100 - 0.56) * 2
		local r = math.sqrt(dx * dx + dy * dy)
		local a = math.clamp((r - 0.52) / 0.86, 0, 1)
		a = a * a * (3 - 2 * a) * 0.86
		return 0.13, 0.07, 0.22, a
	end)
end

export type Print = {
	frame: Frame,
	view: ViewportFrame,
	reveal: (time: number) -> (),
	ready: () -> boolean,
}

-- A white-bordered print, `w` wide. The caption is written by hand underneath.
function Photo.print(parent: Instance, w: number, shot: any, caption: string?, instant: boolean?): Print
	local edge = math.floor(w * 0.055)
	local pw = w - edge * 2
	local ph = math.floor(pw * 0.82)
	local foot = if caption then math.floor(w * 0.25) else math.floor(w * 0.16)
	local h = edge + ph + foot
	local f = Felt.box(parent, "Print", off(w, h))
	Felt.cloth(f, w, h, RGB(255, 252, 244), { radius = 7, look = "paper", stitch = false, shadow = 10, seed = 9 })
	local pic = Felt.box(f, "Picture", off(pw, ph), off(edge, edge))
	pic.BackgroundTransparency = 0
	pic.BackgroundColor3 = RGB(44, 30, 66)
	pic.ClipsDescendants = true
	pic.ZIndex = 2
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Size = scl(1, 1)
	view.ZIndex = 2
	view.Parent = pic
	vignette(pic)
	local milk = Felt.box(pic, "Milk", scl(1, 1))
	milk.BackgroundTransparency = if instant then 1 else 0
	milk.BackgroundColor3 = RGB(70, 58, 78)
	milk.ZIndex = 6
	if caption then
		Felt.text(f, caption, math.max(26, math.floor(w * 0.078)), RGB(66, 48, 88), {
			font = Felt.Hand,
			size = off(w - edge * 2, foot - 6),
			position = off(edge, edge + ph + 1),
			wrap = true,
			fit = true,
			z = 3,
		})
	end
	local done = false
	task.spawn(function()
		Photo.develop(view, shot)
		done = true
	end)
	return {
		frame = f,
		view = view,
		ready = function()
			return done
		end,
		reveal = function(time: number)
			local limit = os.clock() + 2.5
			while not done and os.clock() < limit do
				task.wait()
			end
			-- shadows come first, then the colours
			view.ImageColor3 = RGB(96, 78, 120)
			Motion.tween(milk, time * 0.7, { BackgroundTransparency = 0.25 }, Enum.EasingStyle.Sine)
			task.wait(time * 0.45)
			Motion.tween(view, time * 0.55, { ImageColor3 = Color3.new(1, 1, 1) }, Enum.EasingStyle.Sine)
			Motion.tween(milk, time * 0.55, { BackgroundTransparency = 1 }, Enum.EasingStyle.Sine)
		end,
	}
end

-- Four paper corners waiting for a picture.
function Photo.corners(parent: Instance, w: number, h: number, color: Color3)
	for i = 0, 3 do
		local x, y = i % 2, i // 2
		local s = math.floor(math.min(w, h) * 0.2)
		local c = Felt.box(parent, "Corner", off(s, s), scl(x, y), V2(x, y))
		c.ClipsDescendants = true
		c.ZIndex = 3
		local t = Felt.box(c, "Tuck", off(s * 1.42, s * 1.42), scl(x, y), V2(0.5, 0.5))
		t.Rotation = 45
		t.BackgroundTransparency = 0
		t.BackgroundColor3 = color
		t.ZIndex = 3
	end
end

return Photo
