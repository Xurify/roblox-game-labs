--!strict
--[[ Everything that lies in the dream: pillows, folds, the lamp of your room as the moon, and the things.
  Dreamland.prepare()                   sews everything once, early
  Dreamland.show(land, origin)          Dreamland.hide()
  Dreamland.layer(data, t)              new things and folds come up, the old ones go under (Contract "layer")
  Dreamland.thing(data)                 taken, put down, carried off (Contract "thing")
  Dreamland.gone(iid)                   goes under again
  Dreamland.off(id) -> CFrame?          what this person holds is not here any more; where it was
  Dreamland.flat(fold)                  this fold is used up
  Dreamland.step(t, dt, c)              c = { body(id) -> CFrame?, tucker(i) -> CFrame?, under, up: 0..1 on the way up }
  Dreamland.veil(eye, you, dt)          pillows between the camera and you get thin; you = nil: none
  Dreamland.folds, Dreamland.things, Dreamland.walls
]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Look = script.Parent
local Config = require(ReplicatedStorage.Shared.Config)
local Kinds = require(ReplicatedStorage.Shared.Sim.Things)
local Land = require(ReplicatedStorage.Shared.Sim.Land)
local Cloth = require(Look.Cloth)
local Far = require(Look.Far)
local Ground = require(Look.Ground)
local Layers = require(Look.Layers)
local Make = require(Look.Make)
local Mesh = require(Look.Parent.Kit.Mesh)
local Things = require(Look.Things)

local Dreamland = {}

export type Lying = {
	iid: number,
	id: string,
	x: number,
	z: number,
	by: { number },
	tucker: number?,
	model: Model,
	up: number, -- 0 under the blanket, 1 out
	low: number, -- 1 = its bearer lies under a fold
	gone: boolean,
	at: CFrame?,
	till: number?,
	beam: Beacon?,
}
type Beacon = { foot: Part, beams: { Beam }, sparks: ParticleEmitter, k: number }
export type Fold = {
	x: number,
	z: number,
	yaw: number,
	flat: boolean,
	used: number,
	open: number,
	part: BasePart?,
	old: boolean,
}

Dreamland.things = {} :: { [number]: Lying }
Dreamland.folds = {} :: { Fold }

local folder = Instance.new("Folder")
folder.Name = "Dream"
local origin = Vector3.zero
local pillows: { { stack: { { part: BasePart, at: CFrame } }, wall: BasePart, x: number, z: number, r: number, thin: number } } =
	{}
local knots: { { part: BasePart, x: number, z: number, turn: number } } = {}
local knotParts: { BasePart } = {}
local knotAt: { CFrame } = {}
local oldFolds: { Fold } = {}

Dreamland.walls = Instance.new("Folder") -- what the camera may not go through
Dreamland.walls.Parent = folder

local border = Instance.new("Folder")
border.Name = "Edge"
for i = 1, 32 do
	local a = i / 32 * 2 * math.pi
	local p = Instance.new("Part")
	p.Size = Vector3.new(30, 160, 2)
	p.CFrame = CFrame.new(math.cos(a) * 143, 0, math.sin(a) * 143) * CFrame.Angles(0, -a + math.pi / 2, 0)
	p.Transparency = 1
	p.Anchored = true
	p.CanQuery = false
	p.CastShadow = false
	p.Parent = border
end

local function templates()
	-- a fold: the blanket stands up in half a tunnel, open to the front; the only red thing that lies on the land
	local function fold(f: Mesh.Builder, size: number)
		local V = Vector3.new
		local ROUND, DEEP = 24, 12
		local function at(i: number, k: number, r0: number): Vector3
			local w = i / ROUND
			local a = math.pi * w
			local high = 1 - (k / DEEP) ^ 2.8 * 0.9
			-- slack at the sides, a soft dip along the back, folds that run to where it lies on the ground
			local side = math.abs(math.cos(a))
			local fall = 1 + 0.022 * math.sin(w * 40) * side ^ 2 + 0.03 * math.sin(i * 0.9 + k * 0.7)
			local skirt = 1 + 0.13 * side ^ 3
			local z = -4.8 + k * 0.82 + (1 - side) * 0.35 * math.max(0, 1 - k / 4)
			return V(
				math.cos(a) * r0 * skirt * fall,
				math.sin(a) ^ 0.82 * r0 * (0.95 - 0.05 * math.sin(k * 0.8)) * high,
				z
			)
		end
		local function sheet(r0: number, tint: Color3, stuff: number, inside: boolean)
			for k = 0, DEEP - 1 do
				for i = 0, ROUND - 1 do
					local cell = Cloth.cell(stuff, false, i // 4 % 4, k // 4 % 4, 0, size)
					local ids = {}
					for q = 0, 3 do
						local dx, dz = q % 2, q // 2
						local shade = if inside then 1 - 0.55 * (k + dz) / DEEP else 1
						local id =
							f:vert(at(i + dx, k + dz, r0), Color3.new(tint.R * shade, tint.G * shade, tint.B * shade))
						f.u[id] = cell((i % 4 + dx) / 4, (k % 4 + dz) / 4)
						ids[q + 1] = id
					end
					if inside then
						f:quad(ids[1], ids[2], ids[4], ids[3])
					else
						f:quad(ids[1], ids[3], ids[4], ids[2])
					end
				end
			end
		end
		sheet(5.4, Color3.fromRGB(222, 74, 84), 2, false)
		sheet(5.05, Color3.fromRGB(120, 150, 226), 0, true)
		local hem, back = {}, {}
		for i = 0, ROUND do
			hem[i + 1] = at(i, 0, 5.24) - V(0, 0, 0.1)
			back[i + 1] = at(i, 1, 5.62)
		end
		local from = #f.p
		f:tube(Mesh.curve(hem, 2), 0.42, 9, Color3.fromRGB(255, 240, 214))
		Make.cord(f, from, 9)
		from = #f.p
		Make.dashes(f, back, Color3.fromRGB(255, 226, 170), 0.1, 0.7, 0.45)
		Make.cord(f, from, 0)
	end
	Make.shape("fold", "quilt", function(f)
		fold(f, 1)
	end, 80)
	Make.shape("foldfar", "quilt", function(f) -- a small picture on it, so that the wool does not flicker far away
		fold(f, 2)
	end, 80)
	-- the quilt is tied with yarn where four squares meet
	Make.shape("knot", "knit", function(b)
		local V = Vector3.new
		for i = 0, 6 do
			local a = i / 7 * 2 * math.pi
			local x, z = math.cos(a), math.sin(a)
			local long = 1.1 + (i % 3) * 0.45
			b:tube({
				V(0, 0.2, 0),
				V(x * 0.5 * long, 1.0 + (i % 2) * 0.5, z * 0.5 * long),
				V(x * 1.15 * long, 1.15 + (i % 2) * 0.4, z * 1.15 * long),
				V(x * 1.6 * long, 0.5, z * 1.6 * long),
			}, function(t)
				return 0.2 - t * 0.08
			end, 6, Color3.fromRGB(255, 214, 132))
		end
		b:blob(V(1, 0.7, 1), 1, CFrame.new(0, 0.35, 0), Color3.fromRGB(255, 180, 96))
	end, 70, 1.2)
end

local function solid(p: BasePart, on: boolean)
	p.Anchored = true
	p.CanCollide = on
	p.CanQuery = false
	p.CanTouch = false
end

-- behind the first look at your room, so that nothing stops when you fall asleep
function Dreamland.prepare()
	templates()
	Ground.prepare()
	Layers.prepare()
end

local CASES: { { any } } = {
	{ "mount", Color3.fromRGB(255, 248, 236) },
	{ "mountvelvet", Color3.fromRGB(92, 172, 196) },
	{ "mountcalico", Color3.fromRGB(255, 244, 228) },
	{ "mountstripe", Color3.fromRGB(255, 250, 244) },
	{ "mountknit", Color3.fromRGB(236, 150, 150) },
	{ "mount", Color3.fromRGB(206, 218, 255) },
	{ "mountcalico", Color3.fromRGB(206, 218, 255) },
	{ "mountvelvet", Color3.fromRGB(255, 134, 158) },
}
function Dreamland.show(l: Land.Land, o: Vector3)
	Dreamland.clear()
	origin = o
	templates()
	for n, p in l.pillows do
		local stack: { { part: BasePart, at: CFrame } } = {}
		local up, wide = p.r * 0.34, 1.02
		for i = 1, if p.r > 14 then 3 elseif p.r > 11 then 2 else 1 do
			local case = CASES[(n * 2 + i * 3) % #CASES + 1]
			local body = Make.copy(case[1], CFrame.identity, folder)
			if body then
				body.Size *= Vector3.new(p.r * wide, p.r * 0.92 * wide, p.r * wide)
				solid(body, false)
				body.Color = case[2]
				table.insert(stack, {
					part = body,
					at = CFrame.new(0, up, 0)
						* CFrame.Angles(0.07 * (-1) ^ i, p.yaw + i * 0.55, 0.09 * math.cos(p.yaw + i)),
				})
			end
			up += p.r * 0.72 * wide
			wide *= 0.78
		end
		local wall = Instance.new("Part") -- keeps you out; round
		wall.Shape = Enum.PartType.Cylinder
		wall.Size = Vector3.new(60, p.r * 2.1, p.r * 2.1)
		wall.Transparency = 1
		wall.CastShadow = false
		solid(wall, true)
		wall.CanQuery = true
		wall.Parent = Dreamland.walls
		table.insert(pillows, { stack = stack, wall = wall, x = p.x, z = p.z, r = p.r, thin = 0 })
	end
	for i = -3, 3 do
		for j = -3, 3 do
			local x, z = i * Land.QUILT, j * Land.QUILT
			local free = x * x + z * z < 126 * 126 and (i ~= 0 or j ~= 0)
			for _, p in l.pillows do
				free = free and (p.x - x) ^ 2 + (p.z - z) ^ 2 > (p.r + 3) ^ 2
			end
			local k = free and Make.copy("knot", CFrame.identity, folder)
			if k then
				table.insert(knots, { part = k, x = x, z = z, turn = i * 1.3 + j })
				table.insert(knotParts, k)
				table.insert(knotAt, CFrame.identity)
			end
		end
	end
	for _, w in border:GetChildren() do
		if w:IsA("BasePart") then
			local was: number = (w:GetAttribute("O") :: number?) or 0
			w.Position = Vector3.new(o.X + w.Position.X - was, 0, w.Position.Z)
			w:SetAttribute("O", o.X)
		end
	end
	border.Parent = folder
	folder.Parent = workspace
	Ground.show(l, o, folder)
	Layers.show(l, o, folder)
end

function Dreamland.clear()
	for _, p in pillows do
		for _, q in p.stack do
			q.part:Destroy()
		end
		p.wall:Destroy()
	end
	pillows = {}
	for _, k in knots do
		k.part:Destroy()
	end
	knots, knotParts, knotAt = {}, {}, {}
	for _, t in Dreamland.things do
		t.model:Destroy()
		if t.beam then
			t.beam.foot:Destroy()
		end
	end
	Dreamland.things = {}
	for _, list in { Dreamland.folds, oldFolds } do
		for _, f in list do
			if f.part then
				f.part:Destroy()
			end
		end
	end
	Dreamland.folds, oldFolds = {}, {}
end

function Dreamland.hide()
	Dreamland.clear()
	Ground.hide()
	Layers.hide()
	folder.Parent = nil
end

function Dreamland.thing(d: any)
	local old = Dreamland.things[d.iid]
	local t: Lying
	if old then
		t = old
	else
		t = {
			iid = d.iid,
			id = d.id,
			x = d.x,
			z = d.z,
			by = d.by,
			tucker = d.tucker,
			model = Things.build(d.id),
			up = 0,
			low = 0,
			gone = false,
			at = nil,
			till = d.till,
			beam = nil,
		} :: Lying
		t.model.Parent = folder
		-- only what you can take home glows like lamplight
		local wide = Things.size[t.id]
		local halo = Instance.new("PointLight")
		halo.Name = "Halo"
		halo.Color = Color3.fromRGB(255, 186, 104)
		halo.Range = 13 + wide * 2.5
		halo.Brightness = 1.7
		halo.Parent = t.model.PrimaryPart
		local gui = Instance.new("BillboardGui")
		gui.Name = "Shine"
		gui.Size = UDim2.fromScale(wide * 4.6 + 3, wide * 4.6 + 3)
		gui.LightInfluence = 0
		gui.Brightness = 1.1
		gui.MaxDistance = 400
		gui.StudsOffsetWorldSpace = Vector3.new(0, wide * 0.5, 0)
		gui.StudsOffset = Vector3.new(0, 0, -wide * 0.4) -- a little behind it
		local image = Instance.new("ImageLabel")
		image.BackgroundTransparency = 1
		image.Size = UDim2.fromScale(1, 1)
		image.ImageColor3 = Color3.fromRGB(255, 176, 88)
		image.ImageTransparency = 0.45
		(image :: any).ImageContent = Far.soft
		image.Parent = gui
		gui.Parent = if Far.soft then t.model.PrimaryPart else nil
	end
	Dreamland.things[d.iid] = t
	t.x, t.z, t.by, t.tucker, t.till = d.x, d.z, d.by, d.tucker, d.till
end

function Dreamland.gone(iid: number)
	local t = Dreamland.things[iid]
	if t then
		t.gone = true
	end
end

function Dreamland.off(id: number): CFrame?
	for iid, t in Dreamland.things do
		if table.find(t.by, id) then
			local at = t.at
			t.model:Destroy()
			Dreamland.things[iid] = nil
			return at
		end
	end
	return nil
end

-- a pillar of light over what came up early: three soft beams, one inside the other, and sparks
local function beacon(x: Lying, dt: number)
	local b = x.beam
	local on = x.till ~= nil and not x.gone and #x.by == 0
	if on and not b then
		local foot = Instance.new("Part")
		foot.Size = Vector3.new(3, 0.2, 3)
		foot.Transparency = 1
		foot.CastShadow = false
		solid(foot, false)
		foot.Parent = folder
		local low, high = Instance.new("Attachment"), Instance.new("Attachment")
		high.Position = Vector3.new(0, 120, 0)
		low.Parent, high.Parent = foot, foot
		local beams = {}
		for i, w in { 1.2, 4, 9 } do
			local q = Instance.new("Beam")
			q.Attachment0, q.Attachment1 = low, high
			q.FaceCamera = true
			q.Width0, q.Width1 = w, w * 1.6
			q.Segments = 1
			q.Color = ColorSequence.new(Color3.fromRGB(255, 226, 160):Lerp(Color3.fromRGB(255, 170, 110), i / 4))
			q.LightEmission = 1
			q.LightInfluence = 0
			q.Transparency = NumberSequence.new(1)
			q.Parent = foot
			beams[i] = q
		end
		local e = Instance.new("ParticleEmitter")
		e.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		e.Color = ColorSequence.new(Color3.fromRGB(255, 230, 170))
		e.Size = NumberSequence.new(0.7, 0)
		e.Lifetime = NumberRange.new(2, 4)
		e.Rate = 14
		e.Speed = NumberRange.new(4, 9)
		e.LightEmission = 1
		e.EmissionDirection = Enum.NormalId.Top
		e.SpreadAngle = Vector2.new(8, 8)
		e.Parent = foot
		b = { foot = foot, beams = beams, sparks = e, k = 0 }
		x.beam = b
	end
	if b then
		b.k += math.clamp((if on then 1 else 0) - b.k, -dt * 1.2, dt * 0.8)
		if not on and b.k <= 0.02 then
			b.foot:Destroy()
			x.beam = nil
			return
		end
		b.sparks.Enabled = on
		for i, q in b.beams do
			local clear = 1 - b.k * (if i == 1 then 0.5 elseif i == 2 then 0.26 else 0.14)
			q.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, clear),
				NumberSequenceKeypoint.new(0.5, 1 - (1 - clear) * 0.7),
				NumberSequenceKeypoint.new(1, 1),
			})
		end
		b.foot.CFrame = CFrame.new((x.model.PrimaryPart :: BasePart).Position)
	end
end

function Dreamland.layer(d: any)
	local here: { [number]: boolean } = {}
	for _, x in d.things do
		here[x.iid] = true
		Dreamland.thing(x)
	end
	for iid, t in Dreamland.things do
		if not here[iid] then
			t.gone = true
		end
	end
	for _, f in Dreamland.folds do
		f.old = true
		table.insert(oldFolds, f)
	end
	Dreamland.folds = {}
	for i, f in d.folds do
		Dreamland.folds[i] =
			{ x = f.x, z = f.z, yaw = f.yaw, flat = f.flat, used = 0, open = 0, part = nil, old = false }
	end
end

function Dreamland.flat(i: number)
	local f = Dreamland.folds[i]
	if f then
		f.flat = true
	end
end

local function stand(x: number, z: number, t: number, lift: number): Vector3
	return origin + Vector3.new(x, Ground.y(x, z, t) + lift, z)
end

local foldSize = Vector3.zero
local function drawFold(f: Fold, t: number, dt: number)
	if not f.part then
		local q = Make.copy("fold", CFrame.identity, folder)
		if q then
			solid(q, false)
			q.DoubleSided = true
			if foldSize == Vector3.zero then
				foldSize = q.Size
			end
			local l = Make.light(q, Color3.fromRGB(150, 176, 255), 0.9, 10)
			l.Name = "Warm"
			f.part = q
			local far = Make.copy("foldfar", CFrame.identity, q)
			if far then
				solid(far, false)
				far.Name = "Far"
				far.DoubleSided = true
			end
		end
	end
	local p = f.part
	if not p then
		return
	end
	local want = if f.flat or f.old then 0 else 1 - 0.62 * math.clamp(f.used / Config.FoldLasts, 0, 1)
	f.open += math.clamp(want - f.open, -dt * 1.6, dt * 1.2)
	local k = math.max(f.open, 0.03)
	p.Size = Vector3.new(foldSize.X * (1.12 - 0.12 * k), foldSize.Y * k, foldSize.Z)
	p.CFrame = CFrame.new(stand(f.x, f.z, t, p.Size.Y / 2 - 0.7)) * CFrame.Angles(0, f.yaw, 0)
	local gone = f.open < 0.05 and (f.flat or f.old)
	local far = p:FindFirstChild("Far") :: BasePart?
	local away = far ~= nil and (workspace.CurrentCamera.CFrame.Position - p.Position).Magnitude > 48
	p.Transparency = if gone or away then 1 else 0
	p.CastShadow = not away
	if far then
		far.Transparency = if gone or not away then 1 else 0
		far.CastShadow = away
		if away then
			far.Size, far.CFrame = p.Size, p.CFrame
		end
	end
	local warm = p:FindFirstChild("Warm") :: PointLight?
	if warm then
		warm.Brightness = 0.9 * k
	end
end

function Dreamland.veil(eye: Vector3, you: Vector3?, dt: number)
	local flat = Vector3.new(1, 0, 1)
	for _, p in pillows do
		local want = 0
		if you then
			local way = (you - eye) * flat
			local rel = (p.wall.Position - eye) * flat
			local along = math.clamp(rel:Dot(way.Unit), 0, way.Magnitude)
			-- right in front of the lens, when you lie under a fold beside it
			if rel.Magnitude < p.r * 1.1 + 3.2 and way.Magnitude < 6 then
				want = 0.85
			end
			local top = p.wall.Position.Y + p.r * (if #p.stack > 1 then 1.9 else 1.1)
			if
				along < way.Magnitude - 2.5
				and (rel - way.Unit * along).Magnitude < p.r * 1.15 + 1
				and math.min(eye.Y, you.Y + 3) < top
			then
				want = 0.8
			end
		end
		local thin = p.thin + math.clamp(want - p.thin, -dt * 5, dt * 5)
		if thin ~= p.thin then
			p.thin = thin
			for _, q in p.stack do
				q.part.LocalTransparencyModifier = thin
			end
		end
	end
end

function Dreamland.step(t: number, dt: number, c: any)
	Ground.step(math.max(t, 0), dt, c.up ~= nil)
	if c.up then
		Ground.home(c.up * 1.6)
	end
	local wave = math.max(t, 0)
	for _, p in pillows do
		local spot = stand(p.x, p.z, wave, 0)
		local sway = math.sin(t * 0.5 + p.x) * 0.012
		for i, q in p.stack do
			q.part.CFrame = CFrame.new(spot) * CFrame.Angles(sway * i, 0, sway * i) * q.at
		end
		p.wall.CFrame = CFrame.new(spot) * CFrame.Angles(0, 0, math.pi / 2)
	end
	Layers.step(wave, wave / Config.Layer)
	for i, k in knots do
		knotAt[i] = CFrame.new(stand(k.x, k.z, wave, 0.1)) * CFrame.Angles(0, k.turn, 0)
	end
	workspace:BulkMoveTo(knotParts, knotAt, Enum.BulkMoveMode.FireCFrameChanged)
	for _, f in Dreamland.folds do
		drawFold(f, wave, dt)
	end
	for i = #oldFolds, 1, -1 do
		local f = oldFolds[i]
		drawFold(f, wave, dt)
		if f.open <= 0.02 then
			if f.part then
				f.part:Destroy()
			end
			table.remove(oldFolds, i)
		end
	end
	for iid, x in Dreamland.things do
		beacon(x, dt)
		local size = Things.size[x.id]
		local halo: Instance? = (x.model.PrimaryPart :: BasePart):FindFirstChild("Halo")
		if x.gone then
			x.up -= dt / 1.4
			if x.up <= 0 then
				if x.beam then
					x.beam.foot:Destroy()
				end
				x.model:Destroy()
				Dreamland.things[iid] = nil
				continue
			end
		else
			x.up = math.min(1, x.up + dt / 1.6)
		end
		local held: CFrame? = nil
		if x.tucker then
			held = c.tucker(x.tucker)
		elseif #x.by > 0 then
			local a = c.body(x.by[1])
			local b = x.by[2] and c.body(x.by[2])
			if a then
				local weight = Kinds.by[x.id].weight
				x.low += ((if c.under and c.under[x.by[1]] then 1 else 0) - x.low) * math.min(1, dt * 5)
				local lift = size * (if weight == "great" then 0.9 else 1) + 2.5 -- above the head, so you always see it
				lift *= 1 - 0.8 * x.low -- under a fold you hold it against you
				if b then
					held = CFrame.lookAt(a.Position:Lerp(b.Position, 0.5), b.Position) + Vector3.new(0, lift, 0)
				else
					held = a * CFrame.new(0, lift, -0.3 - 1.6 * x.low)
					if c.up then -- on the way up it floats beside you, so that both can be seen
						local side = a.Position + Vector3.new(1.4 + size * 0.7, 0.6, -0.4)
						held = held:Lerp(CFrame.new(side) * CFrame.Angles(-0.7, 0.5, 0), c.up)
					end
				end
			end
		end
		if halo then
			-- in your hands it still glows: it is the one warm thing in the dream
			(halo :: PointLight).Enabled = not x.tucker;
			(halo :: PointLight).Brightness = if held then 1.2 else 1.7
			local shine = halo.Parent and halo.Parent:FindFirstChild("Shine") :: BillboardGui?
			if shine then
				shine.Enabled = held == nil
			end
		end
		if held then
			local now: CFrame = x.at or held
			-- it hangs a little behind your hands
			local k = 1 - math.exp(-dt * 16)
			local new = CFrame.new(held.Position) * now.Rotation:Lerp(held.Rotation, k)
			x.at = new
			Make.move(x.model, new * Things.life(x.model, x.id, t + iid, 1))
		else
			x.at = nil
			local rise = 1 - (1 - x.up) ^ 3
			local bob = if x.id == "moon" or x.id == "cloud" or x.id == "whale" or x.id == "sun" then 1.6 else 0
			local y = size - 0.35 + bob + math.sin(t * 1.3 + iid) * 0.25 - (1 - rise) * (size * 2 + 2 + bob)
			Make.move(
				x.model,
				CFrame.new(stand(x.x, x.z, wave, y))
					* CFrame.Angles(0, t * 0.35 + iid, 0)
					* Things.life(x.model, x.id, t + iid, 0.6)
			)
		end
	end
end

return Dreamland
