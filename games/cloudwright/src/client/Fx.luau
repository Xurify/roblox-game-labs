--!strict
-- Action effects: hook and line, flying cargo, cannon fire, coin fountains, splashes.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local FxRemote = Remotes:WaitForChild("Fx", 10) :: RemoteEvent

local Art = require(script.Parent.Art)
local Env = require(script.Parent.Env)
local Fleet = require(script.Parent.Fleet)
local Mesh = require(script.Parent.Kit.Mesh)
local Motion = require(script.Parent.Kit.Motion)
local Sfx = require(script.Parent.Kit.Sfx)
local ShipArt = require(script.Parent.ShipArt)
local ShipCarry = require(script.Parent.ShipCarry)
local Sounds = require(script.Parent.Sounds)
local ThingArt = require(script.Parent.ThingArt)

local C = Color3.fromRGB
local V = Vector3.new

local Fx = {
	-- payload, screen-ready world position: cargo just landed in your hold.
	onStow = function(_payload: any) end,
	-- payload: your cargo was just sold at a dock.
	onBank = function(_payload: any) end,
	onVoyage = function(_payload: any) end,
	onLantern = function(_payload: any) end,
	onBreach = function(_payload: any) end,
	onCharted = function(_payload: any) end,
	onSwing = function(_payload: any) end,
	onFin = function(_payload: any) end,
	onShoalEnd = function(_payload: any) end,
	onLeap = function(_payload: any) end,
	onHurt = function() end,
}

local folder = Instance.new("Folder")
folder.Name = "CloudwrightFx"

local jobs: { (dt: number) -> boolean } = {}
function Fx.job(fn: (dt: number) -> boolean)
	table.insert(jobs, fn)
end

local function point(pos: Vector3): (Part, Attachment)
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Transparency = 1
	p.Size = V(0.2, 0.2, 0.2)
	p.CFrame = CFrame.new(pos)
	p.Parent = folder
	local a = Instance.new("Attachment")
	a.Parent = p
	return p, a
end

export type Burst = {
	texture: string?,
	color: Color3,
	color2: Color3?,
	n: number,
	size: number,
	grow: number?,
	speed: number,
	life: number,
	drag: number?,
	gravity: number?,
	light: number?,
	alpha: number?,
	spread: number?,
	dir: Vector3?,
}

local TEX = {
	smoke = "rbxasset://textures/particles/smoke_main.dds",
	spark = "rbxasset://textures/particles/sparkles_main.dds",
	fire = "rbxasset://textures/particles/fire_main.dds",
	blast = "rbxasset://textures/particles/explosion01_core_main.dds",
}

function Fx.burst(pos: Vector3, b: Burst)
	local p, a = point(pos)
	if b.dir then
		a.CFrame = CFrame.lookAt(Vector3.zero, b.dir) * CFrame.Angles(-math.pi / 2, 0, 0)
	end
	local e = Instance.new("ParticleEmitter")
	e.Texture = b.texture or TEX.spark
	e.Color = ColorSequence.new(b.color, b.color2 or b.color)
	e.LightEmission = b.light or 0
	e.LightInfluence = if (b.light or 0) > 0.3 then 0 else 0.6
	e.Size = NumberSequence.new({
		NumberSequenceKeypoint.new(0, b.size * 0.4),
		NumberSequenceKeypoint.new(0.25, b.size),
		NumberSequenceKeypoint.new(1, b.size * (b.grow or 0)),
	})
	local alpha = b.alpha or 0
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, alpha),
		NumberSequenceKeypoint.new(0.6, alpha + (1 - alpha) * 0.35),
		NumberSequenceKeypoint.new(1, 1),
	})
	e.Speed = NumberRange.new(b.speed * 0.4, b.speed)
	e.Lifetime = NumberRange.new(b.life * 0.6, b.life)
	e.Drag = b.drag or 2.5
	e.Acceleration = V(0, -(b.gravity or 0), 0)
	e.SpreadAngle = Vector2.new(b.spread or 180, b.spread or 180)
	e.Rotation = NumberRange.new(0, 360)
	e.RotSpeed = NumberRange.new(-120, 120)
	e.Enabled = false
	e.Parent = a
	e:Emit(b.n)
	Debris:AddItem(p, b.life + 0.3)
end

function Fx.puff(pos: Vector3, size: number, n: number)
	Fx.burst(pos, {
		texture = TEX.smoke,
		color = C(255, 248, 238),
		color2 = C(222, 204, 228),
		n = n,
		size = size,
		grow = 2.2,
		speed = size * 2,
		life = 1.1,
		alpha = 0.45,
	})
end

function Fx.ring(pos: Vector3, color: Color3, radius: number, time: number)
	local p, a = point(pos)
	-- An expanding ring drawn with a sheet of light: a flat, fading billboard would look like a sticker.
	local e = Instance.new("ParticleEmitter")
	e.Texture = TEX.smoke
	e.Color = ColorSequence.new(color)
	e.LightEmission = 0.4
	e.Speed = NumberRange.new(radius / time, radius / time)
	e.Lifetime = NumberRange.new(time)
	e.SpreadAngle = Vector2.new(0, 180)
	e.Shape = Enum.ParticleEmitterShape.Cylinder
	e.ShapeStyle = Enum.ParticleEmitterShapeStyle.Surface
	e.Size = NumberSequence.new(radius * 0.12, radius * 0.3)
	e.Transparency = NumberSequence.new(0.5, 1)
	e.Rotation = NumberRange.new(0, 360)
	e.Enabled = false
	e.Parent = a
	a.Orientation = V(0, 0, 90)
	e:Emit(46)
	Debris:AddItem(p, time + 0.2)
end

local function flash(pos: Vector3, color: Color3, range: number, bright: number, time: number)
	local p = point(pos)
	local l = Instance.new("PointLight")
	l.Color = color
	l.Range = range
	l.Brightness = bright
	l.Parent = p
	local t = 0
	Fx.job(function(dt)
		t += dt
		l.Brightness = bright * math.max(0, 1 - t / time)
		if t >= time then
			p:Destroy()
			return false
		end
		return true
	end)
end

local function claw(): MeshPart?
	return ShipArt.template("claw", function()
		local b = Mesh.new()
		b:lathe(
			{ Vector2.new(0, 0), Vector2.new(0.4, 0.2), Vector2.new(0.4, 1.1), Vector2.new(0, 1.3) },
			10,
			CFrame.Angles(math.pi / 2, 0, 0),
			C(230, 176, 88)
		)
		for i = 0, 2 do
			local r = CFrame.Angles(0, 0, i / 3 * 2 * math.pi)
			local path = {}
			for _, q in { V(0, 0.3, 0), V(0, 1.3, -0.5), V(0, 1.4, -1.5), V(0, 0.5, -2.2) } do
				table.insert(path, (r:PointToWorldSpace(q)))
			end
			b:tube(Mesh.curve(path, 4), function(t)
				return 0.24 * (1 - t * 0.75)
			end, 6, C(208, 148, 74))
		end
		return b:build({ smooth = 50, material = Enum.Material.Metal, reflectance = 0.1, name = "Claw" })
	end)
end

function Fx.rope(a0: Attachment, a1: Attachment, width: number?): Beam
	local beam = Instance.new("Beam")
	beam.Attachment0, beam.Attachment1 = a0, a1
	beam.Width0, beam.Width1 = width or 0.34, width or 0.34
	beam.FaceCamera = true
	beam.Segments = 14
	beam.Color = ColorSequence.new(C(230, 196, 140), C(186, 140, 92))
	beam.LightInfluence = 0.8
	beam.Transparency = NumberSequence.new(0)
	beam.Parent = a0
	return beam
end

local function shipOf(payload: any): any
	for _, v in Fleet.all() do
		if v.id == payload.shipId then
			return v
		end
	end
	return nil
end

-- Hook flies out, bites, cargo swings home and drops through the hatch.
local function grapple(payload: any)
	local from, to = payload.from :: Vector3, payload.to :: Vector3
	local mine = payload.shipId ~= nil and payload.shipId == ShipCarry.ownId()
	local rare = payload.mutated == true
	local color: Color3 = if typeof(payload.color) == "Color3" then payload.color else Art.Gold
	local vessel = shipOf(payload)
	local root: BasePart? = if vessel then vessel.root else nil
	local localTip = if root then root.CFrame:PointToObjectSpace(from) else from
	local hatch = if vessel and vessel.rig then vessel.rig.deckCargo.Position else localTip
	local function tip(): Vector3
		return if root and root.Parent then root.CFrame:PointToWorldSpace(localTip) else from
	end
	local pa, aa = point(from)
	local pb, ab = point(from)
	local line = Fx.rope(aa, ab, 0.36)
	local clawT = claw()
	local hook = if clawT then Mesh.place(clawT, CFrame.new(from), folder) else nil
	local clawOff = if clawT then ((clawT:GetAttribute("Offset") :: Vector3?) or Vector3.zero) else Vector3.zero
	local body: MeshPart?, float: MeshPart? = nil, nil
	if payload.crate ~= false then
		local bt, ft = ThingArt.crate(rare), ThingArt.crateFloat()
		if bt then
			local p = Mesh.place(bt, CFrame.new(to), folder)
			if rare then
				p.Color = color:Lerp(C(255, 255, 255), 0.25)
			end
			body = p
		end
		if ft then
			local p = Mesh.place(ft, CFrame.new(to), folder)
			p.Color = color
			float = p
		end
	end
	local out = math.clamp((to - from).Magnitude / 420, 0.1, 0.24)
	local home = math.clamp((to - from).Magnitude / 130, 0.42, 0.8)
	local t = 0
	local bitten, dropped = false, false
	Sfx.play("grapple", { at = from, vol = if mine then 1 else 0.4 })
	if mine then
		Fleet.haul(out + home + 0.3)
		Motion.shake(0.12)
	end
	local spin = math.random() * 6
	Fx.job(function(dt)
		t += dt
		local base = tip()
		pa.CFrame = CFrame.new(base)
		if t < out then
			local k = t / out
			local at = base:Lerp(to, k)
			pb.CFrame = CFrame.new(at)
			line.CurveSize0 = -(1 - k) * 3
			if hook then
				hook.CFrame = CFrame.lookAt(at, to + V(0, 0.01, 0)) * CFrame.new(clawOff)
			end
			return true
		end
		if not bitten then
			bitten = true
			Sfx.play("clink", { at = to })
			Fx.burst(to, { color = color, n = 14, size = 1.6, speed = 26, life = 0.5, light = 0.9 })
			if mine then
				Motion.shake(0.2)
				Motion.kickFov(-3)
			end
			if rare then
				flash(to, color, 46, 3, 0.7)
				Fx.burst(to, { color = color, n = 34, size = 2.6, speed = 40, life = 1, light = 1 })
			end
		end
		-- 0.07 s of bite before the haul: the hit-stop that sells the weight.
		local k = math.clamp((t - out - 0.07) / home, 0, 1)
		local e = k * k * (3 - 2 * k)
		local deck = if root and root.Parent then root.CFrame:PointToWorldSpace(hatch + V(0, 1.6, 0)) else base
		local goal = base:Lerp(deck, math.clamp((e - 0.6) / 0.4, 0, 1))
		local at = to:Lerp(goal, e) + V(0, math.sin(e * math.pi) * (4 + home * 12), 0)
		local cf = CFrame.new(at) * CFrame.Angles(e * 5, spin + e * 7, e * 3)
		pb.CFrame = CFrame.new(at + V(0, 2, 0))
		line.CurveSize0 = 0
		if hook then
			hook.CFrame = CFrame.lookAt(at + V(0, 2, 0), at) * CFrame.new(clawOff)
		end
		local shrink = 1 - math.clamp((e - 0.9) / 0.1, 0, 1) * 0.5
		if body then
			body.CFrame = cf * CFrame.new(((body:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * shrink)
		end
		if float then
			-- The little balloon trails behind, then lets go.
			float.CFrame = CFrame.new(at + V(0, 0.6, 0) + (to - goal).Unit * 2 * (1 - e))
				* CFrame.new((float:GetAttribute("Offset") :: Vector3?) or Vector3.zero)
			float.Transparency = math.clamp((e - 0.55) / 0.3, 0, 1)
		end
		if k >= 1 and not dropped then
			dropped = true
			for _, d in { pa, pb } :: { Instance } do
				d:Destroy()
			end
			for _, d in { hook, body, float } :: { any } do
				if d then
					d:Destroy()
				end
			end
			if payload.crate ~= false then
				Fx.puff(at, 2, 6)
				Sfx.play("stow", { at = at, vol = if mine then 1 else 0.35 })
			end
			if mine then
				Motion.shake(0.16)
				if rare then
					Sfx.play("rare")
				end
				Fx.onStow(payload)
			end
			return false
		end
		return true
	end)
end

local function cannon(payload: any)
	local from, to = payload.from :: Vector3, payload.to :: Vector3
	local mine = payload.shooterId == Players.LocalPlayer.UserId
	local dir = (to - from).Unit
	Sfx.play("cannon", { at = from, vol = if mine then 1 else 0.6 })
	Fx.burst(from + dir * 2, {
		texture = TEX.fire,
		color = C(255, 214, 130),
		color2 = C(255, 108, 60),
		n = 8,
		size = 4,
		speed = 26,
		life = 0.24,
		light = 0.9,
		dir = dir,
		spread = 14,
	})
	Fx.burst(from + dir * 3, {
		texture = TEX.smoke,
		color = C(255, 238, 220),
		color2 = C(190, 168, 190),
		n = 10,
		size = 4,
		grow = 2.6,
		speed = 18,
		life = 1.3,
		alpha = 0.35,
		dir = dir,
		spread = 24,
	})
	flash(from + dir * 3, C(255, 190, 110), 34, 3, 0.2)
	if mine then
		Motion.shake(0.34)
		Motion.kickFov(3)
	end
	local ball = Instance.new("Part")
	ball.Shape = Enum.PartType.Ball
	ball.Size = V(1.5, 1.5, 1.5)
	ball.Color = C(54, 46, 62)
	ball.Material = Enum.Material.Metal
	ball.Anchored = true
	ball.CanCollide = false
	ball.CanQuery = false
	ball.Parent = folder
	local a, b = Instance.new("Attachment"), Instance.new("Attachment")
	a.Position, b.Position = V(0, 0.6, 0), V(0, -0.6, 0)
	a.Parent, b.Parent = ball, ball
	local trail = Instance.new("Trail")
	trail.Attachment0, trail.Attachment1 = a, b
	trail.Lifetime = 0.35
	trail.FaceCamera = true
	trail.LightEmission = 0.6
	trail.Color = ColorSequence.new(C(255, 214, 140), C(255, 240, 230))
	trail.Transparency = NumberSequence.new(0.25, 1)
	trail.Parent = ball
	local time = math.clamp((to - from).Magnitude / 260, 0.1, 0.9)
	local t = 0
	Fx.job(function(dt)
		t += dt
		local k = math.min(1, t / time)
		ball.CFrame = CFrame.new(from:Lerp(to, k) + V(0, math.sin(k * math.pi) * time * 9, 0))
		if k >= 1 then
			ball.Transparency = 1
			Debris:AddItem(ball, 0.5)
			Fx.puff(to, 3.4, 9)
			Fx.burst(to, { color = C(255, 206, 120), n = 12, size = 1.6, speed = 34, life = 0.5, light = 0.9 })
			return false
		end
		return true
	end)
end

local function bank(payload: any)
	local pos = payload.pos :: Vector3
	Env.ringBell(tostring(payload.dockId or "haven"))
	Sfx.play("bell")
	Fleet.cheer(3)
	Sounds.excite(0.4)
	Motion.kickFov(4)
	for i = 0, 2 do
		task.delay(i * 0.14, function()
			Fx.burst(pos + V((i - 1) * 6, 6, 0), {
				color = C(255, 214, 110),
				color2 = C(255, 244, 200),
				n = 26,
				size = 1.8,
				speed = 44,
				life = 1.5,
				gravity = 46,
				drag = 1,
				light = 0.8,
				dir = V((i - 1) * 0.3, 1, 0),
				spread = 26,
			})
		end)
	end
	Fx.onBank(payload)
end

function Fx.start()
	folder.Parent = workspace
	task.spawn(claw)
	FxRemote.OnClientEvent:Connect(function(payload: any)
		if type(payload) ~= "table" then
			return
		end
		local kind = payload.kind
		local pos = if typeof(payload.pos) == "Vector3" then payload.pos else nil
		if kind == "grapple" and typeof(payload.from) == "Vector3" and typeof(payload.to) == "Vector3" then
			grapple(payload)
		elseif kind == "cannon" and typeof(payload.from) == "Vector3" and typeof(payload.to) == "Vector3" then
			cannon(payload)
		elseif kind == "shipHit" and pos then
			Sfx.play("crack", { at = pos })
			Fx.burst(pos, {
				color = C(196, 138, 92),
				color2 = C(120, 78, 62),
				n = 16,
				size = 1.5,
				speed = 32,
				life = 0.9,
				gravity = 50,
			})
			Fx.puff(pos, 3, 7)
			if payload.shipId == ShipCarry.ownId() then
				Sfx.play("hurt")
				Motion.shake(0.55)
				Fx.onHurt()
			end
		elseif kind == "creatureHit" and pos then
			Sfx.play("splat", { at = pos })
			Fx.burst(pos, { color = C(150, 236, 240), n = 18, size = 2, speed = 34, life = 0.7, light = 0.7 })
		elseif kind == "bank" and pos then
			bank(payload)
		elseif kind == "voyage" then
			Fx.onVoyage(payload)
		elseif kind == "lantern" then
			Fx.onLantern(payload)
		elseif kind == "charted" then
			Fx.onCharted(payload)
		elseif kind == "breach" then
			Fx.onBreach(payload)
		elseif kind == "swing" then
			Fx.onSwing(payload)
		elseif kind == "fin" then
			Fx.onFin(payload)
		elseif kind == "shoalEnd" then
			Fx.onShoalEnd(payload)
		elseif kind == "leap" then
			Fx.onLeap(payload)
		elseif kind == "aimed" and pos then
			-- Where the shot will land: the ball closes as it comes. Sail anywhere else.
			local ball = Instance.new("Part")
			ball.Shape = Enum.PartType.Ball
			ball.Anchored = true
			ball.CanCollide = false
			ball.CanQuery = false
			ball.CanTouch = false
			ball.CastShadow = false
			ball.Material = Enum.Material.ForceField
			ball.Color = C(255, 70, 50)
			ball.Size = Vector3.one * 44
			ball.CFrame = CFrame.new(pos)
			ball.Parent = workspace
			local life = tonumber(payload.seconds) or 1.3
			TweenService:Create(ball, TweenInfo.new(life, Enum.EasingStyle.Linear), { Size = Vector3.one * 16 }):Play()
			Debris:AddItem(ball, life)
		elseif kind == "telegraph" then
			Sfx.play("warn")
			Motion.shake(0.2)
			Sounds.excite(0.6)
		elseif kind == "stormWarn" then
			Sfx.play("thunder")
			Motion.shake(0.3)
			Sounds.excite(0.5)
		elseif kind == "stormShove" and pos then
			Sfx.play("thunder", { pitch = 1.4 })
			Fx.puff(pos, 6, 16)
			Motion.shake(0.7)
			Motion.kickFov(6)
		end
	end)
	RunService.PreRender:Connect(function(dt)
		for i = #jobs, 1, -1 do
			local ok, keep = pcall(jobs[i], dt)
			if not ok then
				warn("[Cloudwright] fx: " .. tostring(keep))
			end
			if not ok or not keep then
				table.remove(jobs, i)
			end
		end
	end)
end

function Fx.setSurge(active: boolean)
	Env.setMood(0, active)
end

return Fx
