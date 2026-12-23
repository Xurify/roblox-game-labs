--!strict
-- Effects: what every event in the house looks, sounds and feels like. The server says what happened; this makes it land.
local Players = game:GetService("Players")

local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Sound = require(script.Parent.Sound)
local House = script.Parent.House
local Closeup = require(script.Parent.Closeup)
local Collector = require(House.Collector)
local Critters = require(House.Critters)
local Logo = require(House.Logo)
local UI = script.Parent.UI
local Felt = require(UI.Felt)
local Hud = require(UI.Hud)
local Signs = require(UI.Signs)

local Effects = {}
local V3, RGB, CF = Vector3.new, Color3.fromRGB, CFrame.new
local rng = Random.new()

local SMOKE = "rbxasset://textures/particles/smoke_main.dds"
local STAR = "rbxasset://textures/particles/sparkles_main.dds"

local home = Instance.new("Folder")
home.Name = "Effects"
home.Parent = workspace

type Look = {
	texture: string,
	color: Color3,
	size: { number },
	life: { number },
	speed: { number },
	spread: number,
	drag: number,
	rise: number,
	glow: number,
	alpha: number?,
	spin: number?,
}
local LOOKS: { [string]: Look } = {
	stuffing = {
		texture = SMOKE,
		color = RGB(255, 240, 222),
		size = { 0.8, 2.6 },
		life = { 0.45, 0.95 },
		speed = { 7, 15 },
		spread = 180,
		drag = 6,
		rise = 3,
		glow = 0.12,
		alpha = 0.25,
		spin = 90,
	},
	dust = {
		texture = SMOKE,
		color = RGB(214, 186, 196),
		size = { 0.6, 2.4 },
		life = { 0.4, 0.8 },
		speed = { 4, 9 },
		spread = 84,
		drag = 5,
		rise = 2,
		glow = 0,
		alpha = 0.55,
		spin = 60,
	},
	stars = {
		texture = STAR,
		color = Felt.Butter,
		size = { 1.1, 0 },
		life = { 0.5, 1 },
		speed = { 10, 20 },
		spread = 180,
		drag = 4,
		rise = -10,
		glow = 0.9,
	},
	smoke = {
		texture = SMOKE,
		color = RGB(186, 160, 226),
		size = { 2, 6 },
		life = { 0.9, 1.8 },
		speed = { 3, 9 },
		spread = 180,
		drag = 3,
		rise = 2,
		glow = 0,
		alpha = 0.3,
		spin = 40,
	},
}
local pool: { [string]: { ParticleEmitter } } = {}
local turn: { [string]: number } = {}

local function burst(look: string, at: Vector3, count: number, color: Color3?, scale: number?)
	local L = LOOKS[look]
	local set = pool[look]
	if not set then
		set = {}
		for _ = 1, 4 do
			local p = Instance.new("Part")
			p.Size = V3(0.4, 0.4, 0.4)
			p.Transparency = 1
			p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
			p.Parent = home
			local e = Instance.new("ParticleEmitter")
			e.Enabled = false
			e.Texture = L.texture
			e.Rate = 0
			e.SpreadAngle = Vector2.new(L.spread, L.spread)
			e.Drag = L.drag
			e.Acceleration = V3(0, L.rise, 0)
			e.LightEmission = L.glow
			e.LightInfluence = if L.glow > 0.5 then 0 else 0.7
			e.Rotation = NumberRange.new(0, 360)
			e.RotSpeed = NumberRange.new(-(L.spin or 160), L.spin or 160)
			local a = L.alpha or 0
			e.Transparency = NumberSequence.new({
				NumberSequenceKeypoint.new(0, a),
				NumberSequenceKeypoint.new(0.5, a + (1 - a) * 0.3),
				NumberSequenceKeypoint.new(1, 1),
			})
			e.Lifetime = NumberRange.new(L.life[1], L.life[2])
			e.Parent = p
			table.insert(set, e)
		end
		pool[look] = set
	end
	local i = (turn[look] or 0) % #set + 1
	turn[look] = i
	local e = set[i]
	local k = scale or 1
	e.Color = ColorSequence.new(color or L.color)
	e.Size = NumberSequence.new(L.size[1] * k, L.size[2] * k)
	e.Speed = NumberRange.new(L.speed[1] * k, L.speed[2] * k)
	local p = e.Parent :: Part
	p.Position = at
	e:Emit(count)
end
Effects.burst = burst

-- little solid things: buttons, stars and tufts that tumble out and vanish (pooled + BulkMoveTo)
type Bit = {
	kind: string,
	part: MeshPart,
	pos: Vector3,
	rot: CFrame,
	v: Vector3,
	w: Vector3,
	born: number,
	life: number,
	floor: number,
	size: Vector3,
}
local bits: { Bit } = {}
local bitPool: { [string]: { MeshPart } } = {}
local bitMoveParts: { BasePart } = {}
local bitMoveCfs: { CFrame } = {}
local HIDE_CF = CF(0, -5000, 0)
local MAX_BIT_POOL = 20

function Effects.toss(at: Vector3, names: { string }, count: number, power: number)
	for i = 1, count do
		local kind = names[(i - 1) % #names + 1]
		local t = Critters.part(kind)
		if t and #bits < 60 then
			local bucket = bitPool[kind]
			local p: MeshPart
			if bucket and #bucket > 0 then
				p = bucket[#bucket]
				bucket[#bucket] = nil
			else
				p = t:Clone()
				p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
				p.Parent = home
			end
			p.Transparency = 0
			local full = t:GetAttribute("Full") :: Vector3
			local size = full * rng:NextNumber(0.7, 1.25)
			p.Size = size
			p.CFrame = CF(at)
			local a = rng:NextNumber(0, math.pi * 2)
			table.insert(bits, {
				kind = kind,
				part = p,
				pos = at,
				rot = CFrame.identity,
				v = V3(
					math.cos(a) * power * rng:NextNumber(0.4, 1),
					power * rng:NextNumber(0.8, 1.7),
					math.sin(a) * power
				),
				w = V3(rng:NextNumber(-9, 9), rng:NextNumber(-9, 9), rng:NextNumber(-9, 9)),
				born = os.clock(),
				life = rng:NextNumber(0.8, 1.3),
				floor = at.Y - 2.4,
				size = size,
			})
		end
	end
end

function Effects.step(dt: number)
	if #bits == 0 then
		return
	end
	local now = os.clock()
	table.clear(bitMoveParts)
	table.clear(bitMoveCfs)
	for i = #bits, 1, -1 do
		local b = bits[i]
		local age = (now - b.born) / b.life
		if age >= 1 then
			local bucket = bitPool[b.kind]
			if not bucket then
				bucket = {}
				bitPool[b.kind] = bucket
			end
			if #bucket < MAX_BIT_POOL then
				local n = #bitMoveParts + 1
				bitMoveParts[n] = b.part
				bitMoveCfs[n] = HIDE_CF
				table.insert(bucket, b.part)
			else
				b.part:Destroy()
			end
			table.remove(bits, i)
			continue
		end
		b.v -= V3(0, 62 * dt, 0)
		local pos = b.pos + b.v * dt
		if pos.Y < b.floor and b.v.Y < 0 then
			pos = V3(pos.X, b.floor, pos.Z)
			b.v = V3(b.v.X * 0.6, -b.v.Y * 0.45, b.v.Z * 0.6)
		end
		b.pos = pos
		b.rot *= CFrame.Angles(b.w.X * dt, b.w.Y * dt, b.w.Z * dt)
		local n = #bitMoveParts + 1
		bitMoveParts[n] = b.part
		bitMoveCfs[n] = b.rot + pos
		if age > 0.7 then
			b.part.Size = b.size * math.max(0.05, (1 - age) / 0.3)
		end
	end
	if #bitMoveParts > 0 then
		workspace:BulkMoveTo(bitMoveParts, bitMoveCfs, Enum.BulkMoveMode.FireCFrameChanged)
	end
end

local flashGui: ScreenGui
local flash: Frame
function Effects.flash(color: Color3, strength: number, time: number)
	flash.BackgroundColor3 = color
	flash.BackgroundTransparency = 1 - strength
	Motion.tween(flash, time, { BackgroundTransparency = 1 })
end

local function near(pos: Vector3, reach: number): number
	local d = (workspace.CurrentCamera.CFrame.Position - pos).Magnitude
	return math.clamp(1 - d / reach, 0, 1)
end

local function bumpNear(pos: Vector3, power: number, reach: number)
	for m, c in Critters.all do
		if (c.at.Position - pos).Magnitude < reach then
			Critters.bump(m, power)
		end
	end
end

local function kick(amount: number, fov: number?)
	Motion.shake(amount)
	if fov then
		Motion.kickFov(fov)
	end
end

local scaredAt = -10
-- True while your own boo is playing out, so the lens can keep him in the picture.
function Effects.scaring(): boolean
	return os.clock() - scaredAt < 2.6
end

local TOYS = { "button", "tuft", "star" }

function Effects.onFx(kind: string, payload: any)
	local d: { [string]: any } = if type(payload) == "table" then payload else {}
	local pos: Vector3? = if typeof(d.pos) == "Vector3" then d.pos else nil
	if kind == "Coins" then
		local n = tonumber(d.coins) or 0
		if n > 0 then
			Hud.flyCoins(n)
		end
		if d.reason and n > 0 then
			Hud.slip(string.format("%s +%d", tostring(d.reason), n), "star")
		end
		return
	elseif kind == "Impulse" then
		local char = Players.LocalPlayer.Character
		local root = char and char:FindFirstChild("HumanoidRootPart")
		if root and root:IsA("BasePart") and typeof(d.velocity) == "Vector3" then
			root.AssemblyLinearVelocity = d.velocity
		end
		return
	elseif kind == "RadarPing" then
		if type(d.pings) == "table" then
			for _, p in d.pings do
				if typeof(p) == "Vector3" then
					Signs.float(p, "tick tock!", Felt.Coral, "clock", 30)
				end
			end
		end
		return
	end
	if not pos then
		return
	end
	local k = near(pos, 90)
	if kind == "Morph" then
		burst("stuffing", pos, 20)
		burst("stars", pos, 7)
		Effects.toss(pos, TOYS, 7, 13)
		Sfx.play("morph", { at = pos, range = 80 })
		task.delay(0.3, Sound.voice, tostring(d.kind or ""), pos, nil)
		if near(pos, 34) > 0 then
			Motion.kickFov(-4)
		end
	elseif kind == "Hit" then
		if d.decoy then
			burst("stuffing", pos, 26)
			Effects.toss(pos, TOYS, 9, 16)
			Signs.float(pos, "Decoy!", Felt.Mint)
			Sfx.play("boing", { at = pos, range = 100 })
		elseif d.shield then
			burst("stars", pos, 16, Felt.Mint)
			Signs.float(pos, "Phew!", Felt.Mint)
			Sfx.play("boing", { at = pos, range = 100 })
			kick(k * 0.6)
		else
			burst("stars", pos, 18)
			burst("stuffing", pos, 14)
			Effects.toss(pos, TOYS, 8, 15)
			Signs.float(pos, "BONK!", Felt.Coral, nil, 48)
			Sfx.play("bonk", { at = pos, range = 120 })
			bumpNear(pos, 14, 8)
			kick(k * 1.4, 7 * k)
		end
	elseif kind == "Swing" then
		Collector.swing(pos)
		Sfx.play("swing", { at = pos, range = 90 })
	elseif kind == "Whiff" then
		burst("dust", pos, 14)
		Signs.float(pos, "Whiff!", Felt.Lavender)
		Sfx.play("whiff", { at = pos, range = 90 })
		kick(k * 0.5)
	elseif kind == "Stun" then
		burst("stars", pos, 14)
		Signs.float(pos, "Dizzy!", Felt.Butter, nil, 38)
		Sfx.play("boing", { at = pos, range = 100, pitch = 0.8 })
	elseif kind == "KeyWound" then
		burst("stars", pos, 30)
		Effects.toss(pos, { "star", "button" }, 8, 15)
		Signs.float(pos, string.format("-%d seconds!", tonumber(d.cut) or 15), Felt.Butter, "clock", 40)
		Sfx.play("wound", { at = pos, range = 200 })
		kick(k * 0.4, 5 * k)
	elseif kind == "Rescue" then
		burst("stuffing", pos + V3(0, 3, 0), 22)
		burst("stars", pos + V3(0, 3, 0), 20, Felt.Mint)
		Effects.toss(pos + V3(0, 3, 0), TOYS, 10, 18)
		Signs.float(pos + V3(0, 4, 0), "Free!", Felt.Mint, nil, 42)
		Sfx.play("freed", { at = pos, range = 160 })
	elseif kind == "Dash" then
		burst("smoke", pos, 26)
		Sfx.play("dash", { at = pos, range = 90 })
	elseif kind == "Spring" then
		burst("dust", pos, 14)
		Sfx.play("boing", { at = pos, range = 90 })
		bumpNear(pos, -12, 5)
	elseif kind == "Land" then
		burst("dust", pos, 18, nil, 1.2)
		Sfx.play("land", { at = pos, range = 90 })
		bumpNear(pos, 9, 9)
		kick(k * 0.6)
	elseif kind == "Rattle" then
		burst("dust", pos, 20, nil, 1.6)
		Sfx.play("rattle", { at = pos, range = 120 })
		bumpNear(pos, 8, tonumber(d.radius) or 22)
		kick(k * 0.7)
	elseif kind == "RattleObj" then
		Sfx.play("rattle", { at = pos, range = 90 })
		bumpNear(pos, 5, 9)
		Signs.float(pos, "rattle rattle", Felt.Lavender, nil, 28)
	elseif kind == "Shimmer" then
		burst("stars", pos + V3(0, 2, 0), 9, Felt.Lavender)
	elseif kind == "Taunt" then
		burst("stars", pos, 8, Felt.Coral)
		Sfx.play("taunt", { at = pos, range = 110 })
		bumpNear(pos, -10, 4)
		Signs.float(pos, "la la la!", Felt.Coral, "music-note", 32)
	elseif kind == "Sneeze" then
		Closeup.sneeze()
		burst("stuffing", pos, 26)
		burst("dust", pos, 14)
		Effects.toss(pos, { "tuft" }, 6, 14)
		Sfx.play("sneeze", { at = pos, range = 130 })
		Signs.float(pos, "ACHOO!", Felt.Coral, nil, 52)
		bumpNear(pos, 16, 4)
		kick(k * 1.1, 6 * k)
	elseif kind == "Boo" then
		local him: Vector3? = if typeof(d.him) == "Vector3" then d.him else nil
		local own = tostring(d.id) == "P" .. Players.LocalPlayer.UserId
		burst("stars", pos + V3(0, 2, 0), 26, Felt.Butter)
		burst("dust", pos, 20, nil, 1.4)
		Effects.toss(pos + V3(0, 1, 0), TOYS, 9, 17)
		Signs.boo(pos + V3(0, 2.5, 0))
		bumpNear(pos, -20, 3)
		bumpNear(pos, -9, 20)
		Sfx.play("taunt", { at = pos, range = 130, pitch = 0.8 })
		Sfx.play("boing", { at = pos, range = 110 })
		if him then
			Collector.scare(him)
			Sfx.play("whiff", { at = him, range = 120, pitch = 1.3 })
			task.delay(0.32, burst, "stars", him + V3(0, 9, 0), 14, nil, nil)
			task.delay(1.15, function()
				Sfx.play("land", { at = him, range = 90 })
				burst("dust", him, 16, nil, 1.3)
			end)
			local cut = tonumber(d.cut) or 0
			if cut > 0 then
				task.delay(
					0.9,
					Signs.float,
					him + V3(0, 9, 0),
					string.format("-%d seconds!", cut),
					Felt.Butter,
					"clock",
					40
				)
			end
		end
		kick(k * 1.2, 8 * k)
		if own then
			scaredAt = os.clock()
			local face = { open = 1.7, size = 1.5, shake = 0.06 }
			Critters.drama = face
			task.delay(0.9, function()
				if Critters.drama == face then
					Critters.drama = nil
				end
			end)
		end
	elseif kind == "CloseCall" then
		burst("stars", pos + V3(0, 3, 0), 22, Felt.Mint)
		Signs.float(pos + V3(0, 3, 0), "He missed you!", Felt.Mint, nil, 42)
		Sfx.play("relief")
	end
end

function Effects.start()
	Logo.onPop = function(at: Vector3)
		burst("stuffing", at, 12, nil, 1.5)
	end
	flashGui = Screen.layer("Flash", 30, true)
	flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundTransparency = 1
	flash.BorderSizePixel = 0
	flash.Active = false
	flash.Parent = flashGui
	Critters.onStep = function(c)
		local at: Vector3 = c.at.Position
		if (at - workspace.CurrentCamera.CFrame.Position).Magnitude < 60 then
			Sfx.play("hop", { at = at, range = 50 })
			if c.mine then
				burst("dust", at + V3(0, 0.3, 0), 2, nil, 0.7)
			end
		end
	end
	Critters.onStill = function(c)
		if c.mine then
			Sfx.play("clink", { at = c.at.Position, range = 50 })
		end
	end
end

return Effects
