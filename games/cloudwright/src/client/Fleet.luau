--!strict
-- Dresses every server-side ship collider in its sculpted hull, crew and cloud wake.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local ShipMotion = require(ReplicatedStorage.Shared.Sim.ShipMotion)
local ShipStats = require(ReplicatedStorage.Shared.Sim.ShipStats)
local ShipArt = require(script.Parent.ShipArt)
local ShipCarry = require(script.Parent.ShipCarry)
local ThingArt = require(script.Parent.ThingArt)
local Things = require(script.Parent.Things)
local Env = require(script.Parent.Env)

local C = Color3.fromRGB
local V = Vector3.new

local Fleet = {
	-- Fired after your own ship is (re)built: rig and whether it replaced an older one.
	onOwnBuilt = nil :: ((any, boolean) -> ())?,
}

type Mate = { person: ThingArt.Person, model: Model, task: string?, conn: RBXScriptConnection }
type Vessel = {
	id: string,
	model: Model,
	root: BasePart,
	key: string,
	dirty: boolean,
	cheer: boolean,
	building: boolean,
	rig: ShipArt.Rig?,
	mates: { Mate },
	wakes: { Trail },
	wakesOn: boolean?,
	mist: ParticleEmitter?,
	mistRate: number,
	spray: { ParticleEmitter },
	sprayRate: number,
	steer: number,
	drive: number,
	last: CFrame,
	extras: { Instance },
	conns: { RBXScriptConnection },
	ghost: number,
}

local vessels: { [Model]: Vessel } = {}
local ownVessel: Vessel? = nil
local clock = 0

local function wake(v: Vessel, rig: ShipArt.Rig)
	local half = rig.length / 2
	for _, x in { -1, 1 } do
		local a = Instance.new("Attachment")
		a.Position = V(x * (rig.beam * 0.5 + 1.5), 0.2, half * 0.55)
		a.Parent = v.root
		local b = Instance.new("Attachment")
		b.Position = V(x * (rig.beam * 0.5 + 4), -0.4, half * 0.62)
		b.Parent = v.root
		local t = Instance.new("Trail")
		t.Attachment0, t.Attachment1 = a, b
		t.Lifetime = 1.7
		t.MinLength = 0.4
		t.LightEmission = 0.35
		t.LightInfluence = 0.4
		t.Color = ColorSequence.new(C(255, 250, 240), C(232, 214, 236))
		t.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.72),
			NumberSequenceKeypoint.new(0.25, 0.6),
			NumberSequenceKeypoint.new(1, 1),
		})
		t.WidthScale = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.1),
			NumberSequenceKeypoint.new(0.5, 1),
			NumberSequenceKeypoint.new(1, 2.2),
		})
		t.Enabled = false
		t.Parent = v.root
		table.insert(v.wakes, t)
		table.insert(v.extras, a)
		table.insert(v.extras, b)
		table.insert(v.extras, t)
	end
	local bow = Instance.new("Attachment")
	bow.Position = V(0, -2, -half)
	bow.Parent = v.root
	local mist = Instance.new("ParticleEmitter")
	mist.Texture = "rbxasset://textures/particles/smoke_main.dds"
	mist.Rate = 0
	mist.Lifetime = NumberRange.new(0.7, 1.3)
	mist.Speed = NumberRange.new(2, 6)
	mist.SpreadAngle = Vector2.new(60, 60)
	mist.Rotation = NumberRange.new(0, 360)
	mist.RotSpeed = NumberRange.new(-40, 40)
	mist.Size = NumberSequence.new(2, 9)
	mist.Color = ColorSequence.new(C(255, 246, 236))
	mist.LightInfluence = 0.5
	mist.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 1),
		NumberSequenceKeypoint.new(0.2, 0.7),
		NumberSequenceKeypoint.new(1, 1),
	})
	mist.Parent = bow
	v.mist = mist
	-- Skimming: the hull ploughs two white furrows out of the cloud tops.
	for _, x in { -1, 1 } do
		local at = Instance.new("Attachment")
		at.CFrame = CFrame.lookAlong(
			V(x * (rig.beam * 0.5 + 1), -4, half * 0.1),
			V(x * 0.8, 0.75, 0.9).Unit,
			V(0, 1, 0)
		) * CFrame.Angles(-math.pi / 2, 0, 0)
		at.Parent = v.root
		local s = mist:Clone()
		s.Name = "Spray"
		s.Rate = 0
		s.Lifetime = NumberRange.new(0.8, 1.5)
		s.Speed = NumberRange.new(22, 40)
		s.SpreadAngle = Vector2.new(16, 16)
		s.Acceleration = V(0, -13, 0)
		s.Drag = 0.8
		s.Size = NumberSequence.new(3.5, 17)
		s.Color = ColorSequence.new(C(255, 252, 246), C(250, 226, 222))
		s.LightInfluence = 0.25
		s.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.3),
			NumberSequenceKeypoint.new(0.25, 0.12),
			NumberSequenceKeypoint.new(1, 1),
		})
		s.Parent = at
		table.insert(v.spray, s)
		table.insert(v.extras, at)
	end
	table.insert(v.extras, bow)
end

local function strip(v: Vessel)
	if v.rig then
		v.rig.destroy()
		v.rig = nil
	end
	for _, m in v.mates do
		m.conn:Disconnect()
		m.person.destroy()
	end
	for _, e in v.extras do
		e:Destroy()
	end
	v.mates, v.wakes, v.extras, v.mist = {}, {}, {}, nil
	v.wakesOn, v.mistRate, v.sprayRate = nil, -1, -1
	v.spray = {}
	v.ghost = 0
end

-- How far a passing ship should fade so it never hides your own deck from the camera.
local function inTheWay(eye: Vector3, mine: Vector3, at: Vector3, length: number): boolean
	local line = mine - eye
	local reach = line.Magnitude
	if reach < 1 or reach > 260 then
		return false
	end
	local along = (at - eye):Dot(line.Unit)
	if along < -length * 0.5 or along > reach - length * 0.35 then
		return false
	end
	local near = eye + line.Unit * math.clamp(along, 0, reach)
	return (at - near).Magnitude < length * 0.6 + 8
end

local function fade(v: { ghost: number }, rig: ShipArt.Rig, eye: Vector3, mine: Vector3, dt: number)
	-- The balloon rides above the deck, so measure from between the two.
	local goal = if inTheWay(eye, mine, rig.root.Position + V(0, 14, 0), rig.length) then 0.86 else 0
	if goal == v.ghost then
		return
	end
	local amount = v.ghost + (goal - v.ghost) * (1 - math.exp(-dt * 9))
	if math.abs(goal - amount) < 0.02 then
		amount = goal
	end
	v.ghost = amount
	for _, p in rig.parts do
		p.LocalTransparencyModifier = amount
	end
end

-- Your own balloon turns to gauze while the crate you are after hangs behind it.
local veil = 0
local gauzeCrate: Things.Crate? = nil
local gauzeAt = -math.huge
local function gauze(rig: ShipArt.Rig, eye: Vector3, dt: number)
	if not ShipCarry.isPiloting() then
		gauzeCrate = nil
	elseif clock - gauzeAt >= 0.1 then
		gauzeAt = clock
		gauzeCrate = Things.nearest(rig.root.Position, 170)
	end
	local crate = if gauzeCrate and not gauzeCrate.hidden and gauzeCrate.part.Parent then gauzeCrate else nil
	local goal = 0
	if crate then
		for _, p in rig.balloon do
			local a = p.CFrame:PointToObjectSpace(eye) / (p.Size * 0.5)
			local b = p.CFrame:PointToObjectSpace(crate.part.Position) / (p.Size * 0.5)
			local along = b - a
			local t = math.clamp(-a:Dot(along) / math.max(1e-4, along:Dot(along)), 0, 1)
			if t < 1 and (a + along * t).Magnitude < 1.05 then
				goal = 0.6
				break
			end
		end
	end
	veil += (goal - veil) * (1 - math.exp(-dt * 7))
	if math.abs(goal - veil) < 0.01 then
		veil = goal
	end
	for _, p in rig.balloon do
		if p.LocalTransparencyModifier ~= veil then
			p.LocalTransparencyModifier = veil
		end
	end
end

local function keyOf(model: Model): string
	return table.concat({
		tostring(model:GetAttribute("Built")),
		tostring(model:GetAttribute("Loadout")),
		tostring(model:GetAttribute("Style")),
	}, "|")
end

local function dress(v: Vessel)
	v.building = true
	v.dirty = false
	local key = keyOf(v.model)
	v.key = key
	local ok, err = pcall(function()
		local styles = string.split(tostring(v.model:GetAttribute("Style") or "1,1"), ",")
		local loadout = ShipStats.decode(tostring(v.model:GetAttribute("Loadout") or "1,1,1,1,1"))
		local rebuilt = v.rig ~= nil
		local rig = ShipArt.sculpt(loadout, tonumber(styles[1]) or 1, tonumber(styles[2]) or 1, v.root)
		strip(v)
		if not v.root.Parent then
			rig.destroy()
			return
		end
		v.rig = rig
		wake(v, rig)
		if v.id == ShipCarry.ownId() and Fleet.onOwnBuilt then
			Fleet.onOwnBuilt(rig, rebuilt)
		end
		for _, m in v.model:GetChildren() do
			local index = m:GetAttribute("CrewIndex")
			if m:IsA("Model") and type(index) == "number" then
				for _, weld in m:GetDescendants() do
					local body = if weld.Name == "ShipDeckWeld" and weld:IsA("Weld") then weld.Part1 else nil
					if body then
						local mate: Mate = {
							person = ThingArt.person(body, index + #v.id % 3, 3, 0.94),
							model = m,
							task = m:GetAttribute("Task") :: string?,
							conn = nil :: any,
						}
						mate.conn = m:GetAttributeChangedSignal("Task"):Connect(function()
							mate.task = m:GetAttribute("Task") :: string?
						end)
						table.insert(v.mates, mate)
					end
				end
			end
		end
	end)
	if not ok then
		warn("[Cloudwright] ship art: " .. tostring(err))
	end
	v.building = false
end

function Fleet.own(): Vessel?
	local id = ShipCarry.ownId()
	if not id then
		return nil
	end
	if ownVessel and ownVessel.id == id and vessels[ownVessel.model] == ownVessel then
		return ownVessel
	end
	for _, v in vessels do
		if v.id == id then
			ownVessel = v
			return v
		end
	end
	ownVessel = nil
	return nil
end

function Fleet.all(): { [Model]: Vessel }
	return vessels
end

local function registerShip(model: Instance)
	if not model:IsA("Model") or vessels[model] then
		return
	end
	local root = model:FindFirstChild("Root")
	local id = model:GetAttribute("ShipId")
	if not (root and root:IsA("BasePart") and type(id) == "string") then
		task.spawn(function()
			local waited = model:WaitForChild("Root", 5)
			local waitedId = model:GetAttribute("ShipId")
			if model.Parent and waited and waited:IsA("BasePart") and type(waitedId) == "string" then
				registerShip(model)
			end
		end)
		return
	end
	local v: Vessel = {
		id = id,
		model = model,
		root = root,
		key = "",
		dirty = true,
		cheer = model:GetAttribute("Cheer") == true,
		building = false,
		rig = nil,
		mates = {},
		wakes = {},
		wakesOn = nil,
		mist = nil,
		mistRate = -1,
		spray = {},
		sprayRate = -1,
		steer = 0,
		drive = 0,
		last = root.CFrame,
		extras = {},
		conns = {},
		ghost = 0,
	}
	local function markDirty()
		v.dirty = true
	end
	table.insert(v.conns, model:GetAttributeChangedSignal("Built"):Connect(markDirty))
	table.insert(v.conns, model:GetAttributeChangedSignal("Loadout"):Connect(markDirty))
	table.insert(v.conns, model:GetAttributeChangedSignal("Style"):Connect(markDirty))
	table.insert(
		v.conns,
		model:GetAttributeChangedSignal("Cheer"):Connect(function()
			v.cheer = model:GetAttribute("Cheer") == true
		end)
	)
	vessels[model] = v
	if id == ShipCarry.ownId() then
		ownVessel = v
	end
end

local function unregisterShip(model: Instance)
	local v = vessels[model :: Model]
	if not v then
		return
	end
	for _, conn in v.conns do
		conn:Disconnect()
	end
	strip(v)
	vessels[model :: Model] = nil
	if ownVessel == v then
		ownVessel = nil
	end
end

function Fleet.start()
	task.spawn(function()
		local folder = workspace:WaitForChild("Ships", 30)
		if not folder then
			return
		end
		for _, child in folder:GetChildren() do
			registerShip(child)
		end
		folder.ChildAdded:Connect(registerShip)
		folder.ChildRemoved:Connect(unregisterShip)
	end)
	RunService.PreRender:Connect(function(dt)
		clock += dt
		if next(vessels) == nil then
			return
		end
		local camera = workspace.CurrentCamera
		local eye = if camera then camera.CFrame.Position else Vector3.zero
		local own = Fleet.own()
		local mine = if own then own.root.Position else nil
		if mine then
			for _, a in Env.anchored do
				fade(a, a.rig, eye, mine, dt)
			end
		end
		for model, v in vessels do
			if not model.Parent or not v.root.Parent then
				-- A rebuild may swap the root inside the same model.
				local root = model:FindFirstChild("Root")
				if model.Parent and root and root:IsA("BasePart") then
					v.root = root
					v.key = ""
					v.dirty = true
				else
					unregisterShip(model)
				end
				continue
			end
			if v.dirty and not v.building then
				if v.key ~= keyOf(model) then
					task.spawn(dress, v)
				else
					v.dirty = false
				end
			end
			local rig = v.rig
			if not rig then
				continue
			end
			local cf = v.root.CFrame
			local d = (cf.Position - eye).Magnitude
			local step = v.last:ToObjectSpace(cf)
			v.last = cf
			local safe = math.max(dt, 1 / 240)
			local speed = -step.Z / safe
			local _, turn = step:ToOrientation()
			local ease = 1 - math.exp(-dt * 3)
			v.steer += (math.clamp(turn / safe * 1.4, -1, 1) - v.steer) * ease
			v.drive += (math.clamp(speed / 45, 0, 1) - v.drive) * ease
			if d < 900 then
				ShipArt.animate(rig, clock, dt, v.drive, v.steer)
			end
			if v == own then
				gauze(rig, eye, dt)
			elseif mine then
				fade(v, rig, eye, mine, dt)
			end
			local fast = v.drive > 0.28 and d < 700
			if v.wakesOn ~= fast then
				v.wakesOn = fast
				for _, t in v.wakes do
					t.Enabled = fast
				end
			end
			if v.mist then
				local low = math.clamp(1 - (cf.Position.Y - Env.SeaLevel) / 90, 0, 1)
				local wantMist = if fast then 3 + low * 22 else 0
				if math.abs(wantMist - v.mistRate) > 0.1 then
					v.mistRate = wantMist
					v.mist.Rate = wantMist
				end
			end
			local skim = if fast then ShipMotion.skim(cf.Position.Y, Config.Ship.MinAltitude) else 0
			local wantSpray = skim * 46
			if math.abs(wantSpray - v.sprayRate) > 0.1 then
				v.sprayRate = wantSpray
				for _, s in v.spray do
					s.Rate = wantSpray
				end
			end
			if d < 260 then
				local ownId = ShipCarry.ownId()
				for i, m in v.mates do
					local task_ = m.task
					local act = if v.cheer
						then "cheer"
						elseif task_ == "patch" or task_ == "cannon" then "haul"
						elseif Fleet.cheerUntil > clock then "cheer"
						elseif Fleet.haulUntil > clock and i == 1 then "haul"
						elseif (clock * 0.11 + i * 0.37) % 1 < 0.12 and v.id ~= ownId then "wave"
						else "idle"
					m.person.step(clock, act, 1)
				end
			end
		end
	end)
end

Fleet.cheerUntil = 0
Fleet.haulUntil = 0

function Fleet.cheer(seconds: number)
	Fleet.cheerUntil = clock + seconds
end

function Fleet.haul(seconds: number)
	Fleet.haulUntil = clock + seconds
end

function Fleet.isMine(v: Vessel): boolean
	return v.model:GetAttribute("OwnerUserId") == Players.LocalPlayer.UserId
end

return Fleet
