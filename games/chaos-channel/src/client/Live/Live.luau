--!strict
-- Dresses whatever the server spawns during a show, and stages each disaster.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Client = script.Parent.Parent
local Kit = Client:WaitForChild("Kit", 10)
local Mesh = require(Kit:WaitForChild("Mesh", 10))
local Motion = require(Kit:WaitForChild("Motion", 10))
local P = require(Client:WaitForChild("Palette", 10))
local Burst = require(script.Parent:WaitForChild("Burst", 10))

local Live = {}
-- sound hook, set by Main: name, position, options
Live.sound = nil :: ((string, Vector3?, any?) -> ())?
Live.templates = {} :: { [string]: MeshPart }
Live.meteors = {} :: { Vector3 }

local V3, CF, ANG = Vector3.new, CFrame.new, CFrame.Angles
local folder: Folder
local function sound(name: string, at: Vector3?, opts: any?)
	local s = Live.sound
	if s then
		s(name, at, opts)
	end
end
local function near(pos: Vector3): number
	local cam = Workspace.CurrentCamera
	return if cam then (cam.CFrame.Position - pos).Magnitude else 999
end

-- Someone else's gadget across the arena is a murmur, and past 110 studs it is nothing.
local function busywork(name: string, at: Vector3)
	local d = near(at)
	if d < 110 then
		sound(name, at, { vol = 1 - 0.8 * math.clamp((d - 25) / 60, 0, 1) })
	end
end

type Item = { part: BasePart, step: (dt: number, now: number) -> (), stop: () -> () }
local items: { [Instance]: Item } = {}
local loose: { (now: number, dt: number) -> boolean } = {}

local function chest(part: BasePart): Item
	local T = Live.templates
	local seed = (part.Position.X * 13 + part.Position.Z * 7) % 6.28
	local base = CF(part.Position - V3(0, 1.3, 0)) * ANG(0, seed, 0)
	local body = Mesh.place(T.Trunk, base, folder)
	local lid = Mesh.place(T.TrunkLid, base, folder)
	local heap = Mesh.place(T.Loot, base, folder)
	heap.Transparency = 1
	local trunkOff = CF((T.Trunk:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	local lootOff = CF((T.Loot:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	local lidOff = CF((T.TrunkLid:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	local token = Mesh.place(T.StarToken, base * CF(0, 4.4, 0), folder)
	token.CastShadow = false
	local open = part:GetAttribute("Open") == true
	local at = -9
	local scale = 1
	local settled = false
	return {
		part = part,
		step = function(_, now)
			local isOpen = part:GetAttribute("Open") == true
			if isOpen ~= open then
				open = isOpen
				at = now
				settled = false
				if open then
					if near(base.Position) < 220 then
						Burst.confetti(base.Position + V3(0, 2, 0), 12, 0.75)
						Burst.stars(base.Position + V3(0, 2, 0), 5, 0.9)
					end
					sound("trunk", base.Position)
				end
				heap.Transparency = if open then 0 else 1
				token.Transparency = if open then 1 else 0
			end
			local far = near(base.Position) > 170
			local t = now - at
			if far and t > 1 then
				return
			end
			if open and settled then
				return
			end
			local movingChest = (open and t <= 2.2) or (not open and t <= 0.6)
			if movingChest then
				local swing = if open then math.min(1, t * 5) else math.max(0, 1 - t * 4)
				local over = if open then math.sin(math.min(t * 5, 3)) * 0.3 * math.max(0, 1 - t) else 0
				local hop = if t < 0.4 then math.sin(t / 0.4 * math.pi) * 0.7 else 0
				-- opened trunks sink away until they restock
				scale = if open then math.clamp(1 - (t - 1.4) * 2.5, 0.02, 1) else math.clamp(t * 4, 0.02, 1)
				local down = if open and t > 1.4 then -(1 - scale) * 2.4 else 0
				local b = base * CF(0, hop + down, 0)
				body.CFrame = b * trunkOff
				heap.CFrame = b * lootOff
				lid.CFrame = b * CF(0, 1.84, 1.27) * ANG(swing * 1.9 + over, 0, 0) * lidOff
			elseif open then
				settled = true
				return
			end
			if not open then
				token.CFrame = base * CF(0, 4.3 + math.sin(now * 2.4 + seed) * 0.25, 0) * ANG(0, now * 2 + seed, 0)
			end
		end,
		stop = function()
			body:Destroy()
			lid:Destroy()
			heap:Destroy()
			token:Destroy()
		end,
	}
end

local function follow(part: BasePart, name: string, scale: number, offset: CFrame?): Item
	local m = Mesh.place(Live.templates[name], part.CFrame, folder, scale)
	local off = CF(((Live.templates[name]:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * scale)
	return {
		part = part,
		step = function()
			m.CFrame = part.CFrame * (offset or CFrame.identity) * off
		end,
		stop = function()
			m:Destroy()
		end,
	}
end

local function arrow(part: BasePart): Item
	local it = follow(part, "Plunger", 1)
	local a0, a1 = Instance.new("Attachment"), Instance.new("Attachment")
	a0.Position, a1.Position = V3(0, 0.2, 1), V3(0, -0.2, 1)
	a0.Parent, a1.Parent = part, part
	local tr = Instance.new("Trail")
	tr.Attachment0, tr.Attachment1 = a0, a1
	tr.Lifetime = 0.25
	tr.Color = ColorSequence.new(P.Cream)
	tr.Transparency = NumberSequence.new(0.3, 1)
	tr.LightEmission = 0.2
	tr.Parent = part
	busywork("launch", part.Position)
	local last = part.Position
	local stop = it.stop
	local step = it.step
	it.step = function(dt, now)
		last = part.Position
		step(dt, now)
	end
	it.stop = function()
		Burst.dust(last, 0.5, 4, P.Cream)
		busywork("plop", last)
		stop()
	end
	return it
end

local function trap(part: BasePart): Item
	return follow(part, "Peel", 1.1, ANG(0, 0, math.rad(-90)) * CF(0, -0.2, 0))
end

local function meteor(part: BasePart): Item
	local T = Live.templates
	local r = part.Size.Y / 2
	local ground = V3(part.Position.X, part.Position.Y, part.Position.Z)
	local eye = Mesh.place(T.Bullseye, CF(ground + V3(0, 0.06, 0)), folder)
	eye.CastShadow = false
	eye.Material = Enum.Material.SmoothPlastic
	local rk = Mesh.place(T.Rock, CF(ground + V3(0, 100, 0)), folder, 4.2)
	local a = Instance.new("Attachment")
	a.Parent = rk
	local flame = Burst.emitter(a, {
		Texture = "rbxasset://textures/particles/smoke_main.dds",
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 236, 160)),
			ColorSequenceKeypoint.new(0.3, P.Orange),
			ColorSequenceKeypoint.new(1, P.TomatoDark),
		}),
		LightEmission = 0.7,
		Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 6), NumberSequenceKeypoint.new(1, 1) }),
		Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.1), NumberSequenceKeypoint.new(1, 1) }),
		Lifetime = NumberRange.new(0.35, 0.6),
		Rate = 60,
		Speed = NumberRange.new(2, 6),
		SpreadAngle = Vector2.new(180, 180),
		Rotation = NumberRange.new(0, 360),
	})
	flame.Enabled = true
	table.insert(Live.meteors, ground)
	sound("whistle", ground)
	local born = os.clock()
	local fall = 1.5
	local hit = false
	local dir = V3(math.random() - 0.5, 0, math.random() - 0.5) * 60
	local function impact()
		if hit then
			return
		end
		hit = true
		eye:Destroy()
		flame.Enabled = false
		rk:Destroy()
		local i = table.find(Live.meteors, ground)
		if i then
			table.remove(Live.meteors, i)
		end
		Burst.hoop(ground, r * 1.5, 0.5, P.Light)
		Burst.fire(ground + V3(0, 1.5, 0), 1.6, 26)
		Burst.dust(ground + V3(0, 1, 0), 2, 14)
		Burst.chunks(ground, 14, 1)
		sound("impact", ground)
		local d = near(ground)
		if d < 120 then
			Motion.shake(math.clamp(1.1 - d / 120, 0.05, 1))
		end
	end
	return {
		part = part,
		step = function(_, now)
			if hit then
				return
			end
			local t = math.min(1, (now - born) / fall)
			local p = 1 + math.sin(now * 16) * 0.04
			local s = r * 2 * (0.55 + 0.45 * math.min(1, t * 5)) * p
			eye.Size = V3(s, 0.05, s)
			eye.CFrame = CF(ground + V3(0, 0.08, 0)) * ANG(0, now * 1.5, 0)
			rk.CFrame = CF(ground + (dir + V3(0, 105, 0)) * (1 - t * t) + V3(0, 2, 0)) * ANG(now * 6, now * 4, 0)
			if t >= 1 then
				impact()
			end
		end,
		stop = impact,
	}
end

local function supply(part: BasePart): Item
	local T = Live.templates
	local ground = part.Position - V3(0, 2.2, 0)
	local box = Mesh.place(T.Hamper, CF(ground), folder)
	local chute = Mesh.place(T.Parachute, CF(ground), folder)
	local ob = CF((T.Hamper:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	local oc = CF((T.Parachute:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
	local spot = Mesh.place(T.Bullseye, CF(ground + V3(0, 0.1, 0)), folder)
	spot.Size = V3(14, 0.05, 14)
	spot.Color = Color3.fromRGB(255, 220, 150)
	spot.CastShadow = false
	local lamp = Instance.new("PointLight")
	lamp.Color = P.Light
	lamp.Range = 26
	lamp.Brightness = 1.4
	lamp.Parent = box
	local born = os.clock()
	local landed = false
	local chuteDone = false
	sound("flutter", ground)
	return {
		part = part,
		step = function(_, now)
			if not chuteDone then
				local t = math.min(1, (now - born) / 2.6)
				local h = 70 * (1 - t) ^ 1.4
				local sway = ANG(math.sin(now * 2) * 0.12 * (1 - t), 0, math.cos(now * 1.7) * 0.14 * (1 - t))
				local at = CF(ground + V3(0, h, 0)) * sway
				box.CFrame = at * ob
				if t >= 1 and not landed then
					landed = true
					Burst.hoop(ground, 9, 0.5, P.Mustard)
					Burst.dust(ground, 1.3, 12)
					Burst.confetti(ground + V3(0, 4, 0), 36, 1)
					sound("thump", ground)
				end
				local k = math.clamp((now - born - 2.6) * 1.2, 0, 1)
				chute.CFrame = at * CF(0, -k * 7, k * 5) * ANG(k * 1.2, 0, 0) * oc
				chute.Transparency = k
				if landed and k >= 1 then
					chuteDone = true
				end
			end
			spot.CFrame = CF(ground + V3(0, 0.1, 0)) * ANG(0, now, 0)
		end,
		stop = function()
			Burst.confetti(ground + V3(0, 3, 0), 40, 1.1)
			Burst.stars(ground + V3(0, 3, 0), 12, 1.2)
			sound("trunk", ground)
			box:Destroy()
			chute:Destroy()
			spot:Destroy()
		end,
	}
end
local MAKERS: { [string]: (BasePart) -> Item } = {
	LootChest = chest,
	Arrow = arrow,
	BearTrap = trap,
	MeteorTelegraph = meteor,
	SupplyCrate = supply,
}

local function dress(inst: Instance)
	if not inst:IsA("BasePart") then
		return
	end
	local make = MAKERS[inst.Name]
	if make or inst.Name == "SupplyPillar" or inst.Name == "MeteorBlast" then
		inst.LocalTransparencyModifier = 1
		inst.CastShadow = false
	end
	if make and not items[inst] then
		items[inst] = make(inst)
	end
end

-- ------------------------------------------------------------------ the shrinking set
local fence: MeshPart?, kerb: MeshPart?
local ring = { c = Vector3.zero, r = 170, shown = 170, on = false }
function Live.match(d: any)
	ring.on = d.phase == "live" and typeof(d.arenaCenter) == "Vector3"
	if ring.on then
		if (ring.c - d.arenaCenter).Magnitude > 1 then
			ring.shown = d.zoneRadius
		end
		ring.c = d.arenaCenter
		ring.r = d.zoneRadius
	end
end

function Live.start(templates: { [string]: MeshPart })
	Live.templates = templates
	Burst.start(templates)
	folder = Instance.new("Folder")
	folder.Name = "LiveDressing"
	folder.Parent = Workspace
	task.spawn(function()
		while true do
			local m = Workspace:FindFirstChild("MatchRuntime")
			if m then
				for _, c in m:GetChildren() do
					dress(c)
				end
				local a = m.ChildAdded:Connect(dress)
				while m.Parent do
					task.wait(0.25)
				end
				a:Disconnect()
			end
			task.wait(0.25)
		end
	end)
	local fenceMesh: MeshPart?, kerbMesh: MeshPart? = templates.Fence, templates.Kerb
	if fenceMesh and kerbMesh then
		local f = Mesh.place(fenceMesh, CF(0, -300, 0), folder)
		f.CastShadow = false
		f.Material = Enum.Material.SmoothPlastic
		f.Transparency = 0.45
		local k = Mesh.place(kerbMesh, CF(0, -300, 0), folder)
		k.CastShadow = false
		k.Material = Enum.Material.SmoothPlastic
		k.Color = Color3.fromRGB(255, 226, 170)
		fence, kerb = f, k
	end
	local ringHidden = true
	RunService.RenderStepped:Connect(function(dt)
		local now = os.clock()
		for inst, it in items do
			if inst.Parent == nil then
				items[inst] = nil
				it.stop()
			else
				it.step(dt, now)
			end
		end
		for i = #loose, 1, -1 do
			if not loose[i](now, dt) then
				table.remove(loose, i)
			end
		end
		local f, k = fence, kerb
		if f and k then
			if ring.on then
				ringHidden = false
				ring.shown += (ring.r - ring.shown) * math.min(1, dt * 4)
				local d = ring.shown * 2
				f.Size = V3(d, 3.4, d)
				f.CFrame = CF(ring.c + V3(0, 1.9, 0)) * ANG(0, now * 0.05, 0)
				k.Size = V3(d * 1.003, 0.5, d * 1.003)
				k.CFrame = CF(ring.c + V3(0, 0.25, 0))
			elseif not ringHidden then
				ringHidden = true
				f.CFrame = CF(0, -300, 0)
				k.CFrame = CF(0, -300, 0)
			end
		end
	end)
end

return Live
