--!strict
-- The magnet hand: a sheared limb lying nearby jumps to your fist and becomes a club.
-- Everything here is decided on the server; the client only asks to "use" the magnet.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local FxBus = require(script.Parent.FxBus)
local Mechs = require(script.Parent.Mechs)
local World = require(script.Parent.World)

type Held = { model: Model, uses: number, ready: number }

local Club = {}
local held: { [number]: Held } = {}

local C = Config.Club

local function limbNear(m: Mechs.Mech): Model?
	local best: Model? = nil
	local bestD = C.Reach
	for _, c in World.DebrisFolder:GetChildren() do
		if c:IsA("Model") and c:GetAttribute("Limb") and c:GetAttribute("HeldBy") == nil and c.PrimaryPart then
			local d = (c:GetPivot().Position - m.root.Position).Magnitude
			if d < bestD then
				bestD = d
				best = c
			end
		end
	end
	return best
end

local function drop(id: number)
	local h = held[id]
	held[id] = nil
	if h then
		h.model:Destroy()
	end
end

local function grab(m: Mechs.Mech, now: number)
	local limb = limbNear(m)
	local first = if limb then limb.PrimaryPart else nil
	if limb == nil or first == nil then
		return
	end
	for _, p in limb:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = true
			p.CanCollide = false
			p.CustomPhysicalProperties = PhysicalProperties.new(0.05, 0.3, 0, 1, 1)
		end
	end
	limb:SetAttribute("HeldBy", m.id)
	limb:PivotTo(m.root.CFrame * CFrame.new(6, -2, -5) * CFrame.Angles(math.rad(80), 0, 0))
	local w = Instance.new("WeldConstraint")
	w.Name = "Grip"
	w.Part0 = m.root
	w.Part1 = first
	w.Parent = first
	held[m.id] = { model = limb, uses = C.Swings, ready = now + 0.35 }
	m.model:SetAttribute("Club", C.Swings)
	FxBus.emit({ "magnet", m.id, limb:GetPivot().Position })
end

-- The shoulder is what a club is for: hit the joint if the arm still hangs on it.
local function bestKey(v: Mechs.Mech, from: Vector3): number?
	local key: number? = nil
	local bestD = math.huge
	for k, p in v.parts do
		local b = v.blocks[k]
		if b and b.paint == "hazard" then
			local d = (p.Position - from).Magnitude
			if d < bestD then
				bestD = d
				key = k
			end
		end
	end
	return key or (Mechs.nearestKey(v, from))
end

local function strike(m: Mechs.Mech)
	if not m.alive then
		return
	end
	local from = m.root.Position
	local look = m.root.CFrame.LookVector
	local hits = 0
	for _, v in Mechs.byId do
		if v ~= m and v.alive and Mechs.canDamage(m, v) then
			local d = v.root.Position - from
			local flat = Vector3.new(d.X, 0, d.Z)
			local reach = C.Range + (if v.isBoss then 16 else 0)
			if flat.Magnitude < reach and (flat.Magnitude < 8 or flat.Unit:Dot(look) > 0.35) then
				hits += 1
				local key = bestKey(v, from)
				local pos = if key and v.parts[key] then v.parts[key].Position else v.root.Position
				if key then
					Mechs.damage(v, key, C.JointDamage * m.damageMult, m, from)
				end
				if v.alive then
					Mechs.splash(v, pos, 1, C.SplashDamage * m.damageMult, m)
				end
				if v.alive and not v.root.Anchored then
					v.root.AssemblyLinearVelocity += look * C.Knock + Vector3.new(0, 14, 0)
				end
				FxBus.emit({ "clubhit", pos, m.id })
				if m.owner then
					FxBus.to(m.owner, { "hm", pos, C.JointDamage, true, v.id })
				end
			end
		end
	end
	local h = held[m.id]
	if h then
		if hits > 0 then
			h.uses -= 1
		end
		m.model:SetAttribute("Club", h.uses)
		if h.uses <= 0 then
			FxBus.emit({ "clubbreak", h.model:GetPivot().Position })
			drop(m.id)
			m.model:SetAttribute("Club", nil)
		end
	end
end

function Club.holding(m: Mechs.Mech): boolean
	return held[m.id] ~= nil
end

function Club.limbNear(m: Mechs.Mech): boolean
	return limbNear(m) ~= nil
end

function Club.use(m: Mechs.Mech, now: number)
	if not m.alive then
		return
	end
	local h = held[m.id]
	if h == nil then
		grab(m, now)
	elseif now >= h.ready then
		h.ready = now + C.Cooldown
		m.model:SetAttribute("Swing", ((m.model:GetAttribute("Swing") :: number?) or 0) + 1)
		m.root.AssemblyLinearVelocity += m.root.CFrame.LookVector * C.Lunge
		task.delay(C.Windup, strike, m)
	end
end

-- Someone to hit, close enough and roughly ahead.
local function foeAhead(m: Mechs.Mech): boolean
	local from = m.root.Position
	local look = m.root.CFrame.LookVector
	for _, v in Mechs.byId do
		if v ~= m and v.alive and Mechs.canDamage(m, v) then
			local d = v.root.Position - from
			local flat = Vector3.new(d.X, 0, d.Z)
			if
				flat.Magnitude < C.Range + 6 + (if v.isBoss then 16 else 0)
				and (flat.Magnitude < 8 or flat.Unit:Dot(look) > 0.35)
			then
				return true
			end
		end
	end
	return false
end

function Club.step(now: number)
	for id, h in held do
		local m = Mechs.byId[id]
		if m == nil or not m.alive then
			drop(id)
		elseif h.model.Parent == nil then
			held[id] = nil
			m.model:SetAttribute("Club", nil)
		elseif m.input.fire and now >= h.ready and foeAhead(m) then
			-- One button does it all: up close, the trigger swings the club.
			Club.use(m, now)
		end
	end
end

return Club
