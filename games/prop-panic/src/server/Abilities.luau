--!strict
-- Prop class abilities: Decoy Dropper, Size Shifter, Smoke Dasher, Spring Bouncer.
-- Hunter abilities (net, rattle) route to Combat.

local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")
local Workspace = game:GetService("Workspace")

local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Actors = require(script.Parent.Actors)
local Combat = require(script.Parent.Combat)
local World = require(script.Parent.World.World)
local PropCatalog = require(script.Parent.World.PropCatalog)

local Config = Deps.Config
local Net = Deps.Net

type Actor = Actors.Actor

local Abilities = {}

local function rt(): number
	return Workspace:GetServerTimeNow()
end

function Abilities.cooldown(a: Actor): number
	if a.role == "hunter" then
		return if a.hunterType == "Warden" then Config.Hunter.NetCooldown else Config.Round.RattleCooldown
	end
	local def = Deps.Profile.classDef(Config, a.class)
	return if def then def.cooldown else 20
end

local function geometryParams(): RaycastParams?
	local round = Ctx.Round
	local geo = round and round.map and round.map.folder:FindFirstChild("Geometry")
	if geo == nil then
		return nil
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { geo }
	return params
end

-- Furthest clear point along `dir` up to `dist`, stopping 2.5 studs short of walls.
local function clearPoint(from: Vector3, dir: Vector3, dist: number): Vector3
	local params = geometryParams()
	local start = from + Vector3.new(0, 2.5, 0)
	if params then
		local hit = Workspace:Raycast(start, dir * dist, params)
		if hit then
			return from + dir * math.max(0, (hit.Position - start).Magnitude - 2.5)
		end
	end
	return from + dir * dist
end

local function moveActor(a: Actor, to: Vector3, facing: Vector3)
	if a.isBot then
		if a.model then
			a.model:PivotTo(CFrame.lookAt(to, to + facing))
		end
	else
		local char, hum, root = Actors.character(a)
		if char and hum and root then
			local lift = root.Size.Y / 2 + hum.HipHeight
			char:PivotTo(CFrame.lookAt(to + Vector3.new(0, lift, 0), to + Vector3.new(facing.X, lift, facing.Z)))
		end
	end
end

local function decoy(a: Actor): boolean
	local pos = Actors.position(a)
	local kind = a.kind
	if pos == nil or kind == nil then
		return false
	end
	local facing = Actors.facing(a)
	local start = CFrame.lookAt(pos :: Vector3, (pos :: Vector3) + facing)
	local m = PropCatalog.build(kind :: string, start, nil)
	local scale = a.scale * Actors.baseScale()
	if scale ~= 1 then
		m:ScaleTo(scale)
	end
	m:SetAttribute("Decoy", true)
	m:SetAttribute("Owner", a.id)
	for _, d in m:GetDescendants() do
		if d:IsA("BasePart") then
			d.CanCollide = false
		end
	end
	if a.mutation then
		PropCatalog.applyMutation(m, a.mutation :: string)
	end
	m.Parent = World.decoys
	local dest = clearPoint(pos :: Vector3, facing, 6)
	local cfv = Instance.new("CFrameValue")
	cfv.Value = start
	cfv.Changed:Connect(function(v)
		if m.Parent then
			m:PivotTo(v)
		end
	end)
	local tween = TweenService:Create(
		cfv,
		TweenInfo.new(1.5, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
		{ Value = CFrame.lookAt(dest, dest + facing) }
	)
	tween:Play()
	tween.Completed:Connect(function()
		cfv:Destroy()
	end)
	Debris:AddItem(m, 25)
	return true
end

local function shifter(a: Actor): boolean
	if a.kind == nil then
		return false
	end
	a.scale = Config.ShifterScale
	a.shiftUntil = rt() + Config.ShifterSeconds
	local at = if a.isBot and a.model then a.model:GetPivot() else nil
	Actors.dress(a, a.kind :: string, { at = at })
	return true
end

local function smoke(a: Actor): boolean
	local pos = Actors.position(a)
	if pos == nil then
		return false
	end
	if a.locked then
		Actors.setLocked(a, false)
	end
	local facing = Actors.facing(a)
	Combat.addSmoke(pos :: Vector3, Config.SmokeSeconds)
	local dest = clearPoint(pos :: Vector3, facing, Config.DashDistance)
	moveActor(a, dest, facing)
	Combat.fx("Dash", pos :: Vector3, { to = dest })
	return true
end

local function landCheck(a: Actor, at: Vector3)
	for _, h in Actors.list do
		if h.role == "hunter" then
			local hp = Actors.position(h)
			if hp and (Vector3.new(hp.X, 0, hp.Z) - Vector3.new(at.X, 0, at.Z)).Magnitude <= 5 then
				Combat.stun(h, Config.SpringStunSeconds)
				Ctx.Payout.toast(a.player, "Bonk! He is seeing stars", Color3.fromRGB(255, 220, 120))
			end
		end
	end
	Combat.fx("Land", at, {})
end

local function spring(a: Actor): boolean
	local pos = Actors.position(a)
	if pos == nil then
		return false
	end
	if a.locked then
		Actors.setLocked(a, false)
	end
	local facing = Actors.facing(a)
	Combat.fx("Spring", pos :: Vector3, {})
	if a.isBot then
		local from = pos :: Vector3
		local to = clearPoint(from, facing, 16)
		local m = a.model
		if m == nil then
			return false
		end
		task.spawn(function()
			local t0 = rt()
			local dur = 1.2
			while true do
				local t = math.min(1, (rt() - t0) / dur)
				local p = from:Lerp(to, t) + Vector3.new(0, 4 * 14 * t * (1 - t), 0)
				if m.Parent == nil or a.state ~= "free" then
					return
				end
				m:PivotTo(CFrame.lookAt(p, p + facing))
				if t >= 1 then
					break
				end
				task.wait()
			end
			landCheck(a, to)
		end)
	else
		local player = a.player :: Player
		local velocity = Vector3.new(0, Config.SpringVelocity, 0) + facing * 28
		Net.Fx:FireClient(player, "Impulse", { velocity = velocity })
		task.spawn(function()
			local t0 = rt()
			task.wait(0.45)
			while rt() - t0 < 4 do
				local _, _, root = Actors.character(a)
				if root == nil then
					return
				end
				if math.abs(root.AssemblyLinearVelocity.Y) < 2 then
					break
				end
				task.wait(0.05)
			end
			local landed = Actors.position(a)
			if landed then
				landCheck(a, landed)
			end
		end)
	end
	return true
end

-- Uses the actor's ability. Returns success; validation is server-side.
function Abilities.use(a: Actor): boolean
	local round = Ctx.Round
	local now = rt()
	if a.role == "hunter" then
		if round == nil or round.phase ~= "Hunt" then
			return false
		end
		return if a.hunterType == "Warden" then Combat.throwNet(a) else Combat.rattle(a)
	end
	if a.role ~= "prop" or a.state ~= "free" then
		return false
	end
	if round == nil or (round.phase ~= "Hunt" and round.phase ~= "Hide") then
		return false
	end
	if now - a.lastAbility < Abilities.cooldown(a) then
		return false
	end
	local ok = false
	if a.class == "Decoy" then
		ok = decoy(a)
	elseif a.class == "Shifter" then
		ok = shifter(a)
	elseif a.class == "Smoke" then
		ok = smoke(a)
	elseif a.class == "Spring" then
		ok = spring(a)
	end
	if ok then
		a.lastAbility = now
		Actors.makeNoise(a, 0.6)
		Actors.sync(a)
	end
	return ok
end

return Abilities
