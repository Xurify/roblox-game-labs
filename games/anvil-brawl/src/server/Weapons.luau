--!strict
-- Turns blueprints into physical weapons and builds block rigs for bots and enemies.
-- Weapon joints come from Assembler.plan: weld (rigid), spring (prismatic + spring
-- constraint, it bounces) and rope (rope constraint, it flails). Hits are resolved by
-- the server's swing cone; the physics is the feel.

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Assembler = require(Shared.Sim.Assembler)
local Blueprint = require(Shared.Sim.Blueprint)
local Progression = require(Shared.Sim.Progression)
local Rolls = require(Shared.Sim.Rolls)
local Events = require(Shared.Sim.Events)
local Ctx = require(script.Parent.Ctx)

local Weapons = {}

Weapons.REST = CFrame.new(1.4, 0.1, -0.9) * CFrame.Angles(math.rad(-55), 0, 0)
local LIGHT = PhysicalProperties.new(0.08, 0.3, 0.2)

local function rgb(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

local function emitter(parent: BasePart, color: Color3, rate: number, size: number)
	local e = Instance.new("ParticleEmitter")
	e.Color = ColorSequence.new(color)
	e.LightEmission = 1
	e.Rate = rate
	e.Lifetime = NumberRange.new(0.3, 0.7)
	e.Speed = NumberRange.new(1, 3)
	e.Size = NumberSequence.new(size, 0)
	e.Parent = parent
end

export type Look = { material: string?, mutation: string?, skin: string? }

-- Builds the weapon model. Returns model and grip part, or nil if the plan fails.
function Weapons.build(bp: any, look: Look?): (Model?, BasePart?)
	local plan = Assembler.plan(bp, Config)
	if not plan then
		return nil, nil
	end
	local lk: Look = look or {}
	local mat = Config.Materials[lk.material or "iron"] or Config.Materials.iron
	local skin = if lk.skin then Config.Skins[lk.skin] else nil
	local mutation = Rolls.byId(lk.mutation, Config)
	local model = Instance.new("Model")
	model.Name = "Weapon"
	local parts: { BasePart } = {}
	local cell = Config.Grid.Cell
	for i, node in plan.nodes do
		local def = Config.Parts[node.part]
		local p = Instance.new("Part")
		p.Name = node.part
		p.Size = Vector3.new(def.size[1], def.size[2], def.size[3])
		p.Color = rgb(def.color)
		p.Material = (Enum.Material :: any)[def.material]
		if node.part == "hammer" or node.part == "blade" then
			p.Color = rgb(mat.color)
		end
		if skin and node.part ~= "handle" then
			p.Color = rgb(skin.color)
			p.Material = (Enum.Material :: any)[skin.material]
		end
		if node.part == "rocket" then
			local flame = Instance.new("Part")
			flame.Name = "Nozzle"
			flame.Size = Vector3.new(0.5, 0.3, 0.5)
			flame.Material = Enum.Material.Neon
			flame.Color = Color3.fromRGB(255, 160, 60)
			flame.CanCollide = false
			flame.CanQuery = false
			flame.CanTouch = false
			flame.Massless = true
			flame.CustomPhysicalProperties = LIGHT
			flame.CFrame = CFrame.new(node.offset[1] - 0.6, node.offset[2], 0)
			flame.Parent = model
			local w = Instance.new("Weld")
			w.Part0 = p
			w.Part1 = flame
			w.C0 = CFrame.new(-0.6, 0, 0)
			w.Parent = flame
			emitter(flame, Color3.fromRGB(255, 140, 50), 14, 0.35)
		elseif node.part == "coil" then
			emitter(p, Color3.fromRGB(120, 210, 255), 8, 0.25)
		elseif node.part == "magnet" then
			p.Color = Color3.fromRGB(200, 40, 40)
		end
		if mutation and mutation.rare and (node.part == "hammer" or node.part == "blade") then
			local col = if mutation.id == "volcanic"
				then Color3.fromRGB(255, 90, 20)
				elseif mutation.id == "voidforged" then Color3.fromRGB(150, 80, 255)
				else Color3.fromRGB(255, 255, 200)
			emitter(p, col, 18, 0.4)
		end
		p.CanCollide = false
		p.CanQuery = false
		p.CanTouch = false
		p.Massless = true
		p.CustomPhysicalProperties = LIGHT
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.CFrame = CFrame.new(node.offset[1], node.offset[2], 0)
		p.Parent = model
		parts[i] = p
		if node.parent then
			local parentNode = plan.nodes[node.parent]
			local pp = parts[node.parent]
			local rel = Vector3.new(node.offset[1] - parentNode.offset[1], node.offset[2] - parentNode.offset[2], 0)
			if node.joint == "weld" then
				local w = Instance.new("Weld")
				w.Part0 = pp
				w.Part1 = p
				w.C0 = CFrame.new(rel)
				w.Parent = p
			else
				-- Axis from parent to child; attachments face along it.
				local axis = rel.Unit
				local up = if math.abs(axis.Y) > 0.9 then Vector3.xAxis else Vector3.yAxis
				local a0 = Instance.new("Attachment")
				a0.Name = "JointA"
				a0.CFrame = CFrame.lookAt(rel * 0.5, rel * 0.5 + axis, up) * CFrame.Angles(0, math.rad(90), 0)
				a0.Parent = pp
				local a1 = Instance.new("Attachment")
				a1.Name = "JointB"
				a1.CFrame = CFrame.lookAt(-rel * 0.5, -rel * 0.5 + axis, up) * CFrame.Angles(0, math.rad(90), 0)
				a1.Parent = p
				if node.joint == "spring" then
					local pr = Instance.new("PrismaticConstraint")
					pr.Attachment0 = a0
					pr.Attachment1 = a1
					pr.LimitsEnabled = true
					pr.LowerLimit = -0.45
					pr.UpperLimit = 0.45
					pr.Parent = p
					local sp = Instance.new("SpringConstraint")
					sp.Attachment0 = a0
					sp.Attachment1 = a1
					sp.FreeLength = 0
					sp.Stiffness = 160
					sp.Damping = 2
					sp.Visible = true
					sp.Coils = 6
					sp.Radius = 0.3
					sp.Color = BrickColor.new("Bright yellow")
					sp.Parent = p
				else
					local rope = Instance.new("RopeConstraint")
					rope.Attachment0 = a0
					rope.Attachment1 = a1
					rope.Length = cell * 0.4
					rope.Visible = true
					rope.Thickness = 0.18
					rope.Color = BrickColor.new("Dark stone grey")
					rope.Parent = p
				end
			end
		end
	end
	model.PrimaryPart = parts[1]
	return model, parts[1]
end

-- Attach a weapon to a rig/character root with a Motor6D the clients animate.
function Weapons.attach(model: Instance, root: BasePart, weapon: Model, grip: BasePart, owner: Player?)
	local old = model:FindFirstChild("Weapon")
	if old then
		old:Destroy()
	end
	local oldGrip = root:FindFirstChild("WeaponGrip")
	if oldGrip then
		oldGrip:Destroy()
	end
	grip.CFrame = root.CFrame * Weapons.REST
	-- Move every weapon part along with the grip before welding takes over.
	for _, d in weapon:GetDescendants() do
		if d:IsA("BasePart") and d ~= grip then
			d.CFrame = grip.CFrame * d.CFrame
		end
	end
	local m = Instance.new("Motor6D")
	m.Name = "WeaponGrip"
	m.Part0 = root
	m.Part1 = grip
	m.C0 = Weapons.REST
	m.Parent = root
	weapon.Parent = model
	for _, d in weapon:GetDescendants() do
		if d:IsA("BasePart") and not d:IsGrounded() then
			pcall(function()
				if d.AssemblyRootPart == d and d ~= grip then
					d:SetNetworkOwner(owner)
				end
			end)
		end
	end
end

function Weapons.mods(material: string?, mutation: string?): { material: any?, mutation: any?, weekly: any? }
	return {
		material = Config.Materials[material or "iron"],
		mutation = Rolls.byId(mutation, Config),
		weekly = Events.weekly(Ctx.Store.now() + (Ctx.weekShift or 0) * Config.Events.WeekSeconds, Config),
	}
end

-- Rebuild the equipped weapon on a player's character; returns its stats.
function Weapons.equipPlayer(player: Player): any
	local d = Ctx.Store.get(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not d or not char or not (root and root:IsA("BasePart")) then
		return nil
	end
	local slot = d.slots[d.equipped] or d.slots[1]
	local bp = { parts = slot.parts }
	local level = Ctx.Store.level(player)
	local unlocked = Ctx.Store.unlocked(player)
	local r = Blueprint.validate(bp, Progression.budget(level, Config), Config, unlocked)
	if not r.ok then
		bp = Blueprint.copy(Config.Presets.starter)
	end
	local stats = Blueprint.stats(bp, Config, Weapons.mods(slot.material, slot.mutation))
	local weapon, grip = Weapons.build(bp, { material = slot.material, mutation = slot.mutation, skin = slot.skin })
	if weapon and grip then
		Weapons.attach(char, root, weapon, grip, player)
	end
	local f = Ctx.Fighters.byModel(char)
	if f then
		f.stats = stats
		f.name = player.DisplayName
	end
	Weapons.refreshHealth(player)
	Ctx.Store.markDirty(player)
	return stats
end

function Weapons.refreshHealth(player: Player)
	local char = player.Character
	local hum = char and char:FindFirstChildOfClass("Humanoid")
	if hum then
		local maxHp = 100 + 5 * (Ctx.Store.level(player) - 1)
		local frac = if hum.MaxHealth > 0 then hum.Health / hum.MaxHealth else 1
		hum.MaxHealth = maxHp
		hum.Health = math.max(1, maxHp * frac)
	end
end

-- Block rig with an R15 humanoid riding on HipHeight (no limb joints needed).
export type RigOpts = {
	name: string,
	color: Color3,
	accent: Color3?,
	scale: number?,
	pos: Vector3,
	hp: number,
	speed: number,
	material: Enum.Material?,
	horns: boolean?,
}
function Weapons.rig(o: RigOpts): (Model, BasePart, Humanoid)
	local s = o.scale or 1
	local model = Instance.new("Model")
	model.Name = o.name
	local hip = 1.6 * s
	local root = Instance.new("Part")
	root.Name = "HumanoidRootPart"
	root.Size = Vector3.new(2, 2, 1) * s
	root.Transparency = 1
	root.CanCollide = true
	root.CFrame = CFrame.new(o.pos + Vector3.new(0, hip + root.Size.Y / 2 + 0.2, 0))
	root.Parent = model
	local function limb(name: string, size: Vector3, off: Vector3, color: Color3, mat: Enum.Material?): Part
		local p = Instance.new("Part")
		p.Name = name
		p.Size = size * s
		p.CFrame = root.CFrame * CFrame.new(off * s)
		p.Color = color
		p.Material = mat or o.material or Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.Massless = true
		p.TopSurface = Enum.SurfaceType.Smooth
		p.BottomSurface = Enum.SurfaceType.Smooth
		p.Parent = model
		local w = Instance.new("WeldConstraint")
		w.Part0 = root
		w.Part1 = p
		w.Parent = p
		return p
	end
	local accent = o.accent or o.color:Lerp(Color3.new(0, 0, 0), 0.35)
	limb("Torso", Vector3.new(2, 2, 1.1), Vector3.zero, o.color)
	local head = limb("Head", Vector3.new(1.3, 1.2, 1.2), Vector3.new(0, 1.65, 0), o.color)
	limb("LeftLeg", Vector3.new(0.8, 1.6, 0.8), Vector3.new(-0.5, -1.8, 0), accent)
	limb("RightLeg", Vector3.new(0.8, 1.6, 0.8), Vector3.new(0.5, -1.8, 0), accent)
	limb("LeftArm", Vector3.new(0.7, 1.8, 0.7), Vector3.new(-1.4, 0.1, 0), accent)
	limb("RightArm", Vector3.new(0.7, 1.8, 0.7), Vector3.new(1.4, 0.1, 0), accent)
	limb(
		"EyeL",
		Vector3.new(0.25, 0.25, 0.1),
		Vector3.new(-0.3, 1.75, -0.62),
		Color3.fromRGB(255, 240, 160),
		Enum.Material.Neon
	)
	limb(
		"EyeR",
		Vector3.new(0.25, 0.25, 0.1),
		Vector3.new(0.3, 1.75, -0.62),
		Color3.fromRGB(255, 240, 160),
		Enum.Material.Neon
	)
	if o.horns then
		limb("HornL", Vector3.new(0.3, 0.9, 0.3), Vector3.new(-0.55, 2.55, 0), accent, Enum.Material.Neon)
		limb("HornR", Vector3.new(0.3, 0.9, 0.3), Vector3.new(0.55, 2.55, 0), accent, Enum.Material.Neon)
	end
	local _ = head
	local hum = Instance.new("Humanoid")
	hum.RigType = Enum.HumanoidRigType.R15
	hum.HipHeight = hip
	hum.MaxHealth = o.hp
	hum.Health = o.hp
	hum.WalkSpeed = o.speed
	hum.RequiresNeck = false
	hum.BreakJointsOnDeath = false
	hum.DisplayName = o.name
	hum.NameDisplayDistance = 60
	hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOn
	hum.HealthDisplayDistance = 60
	hum.Parent = model
	model.PrimaryPart = root
	return model, root, hum
end

function Weapons.start()
	Players.PlayerRemoving:Connect(function() end)
end

return Weapons
