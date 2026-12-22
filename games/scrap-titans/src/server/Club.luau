--!strict
-- The magnet hand: a sheared limb lying nearby jumps to your fist and becomes a club.
-- Up close the trigger swings it; the magnet button throws it. Whoever drops one leaves it for the other side.
-- Everything here is decided on the server; the client only asks to "use" the magnet.
local Config = require(game:GetService("ReplicatedStorage").Shared.Config)
local FxBus = require(script.Parent.FxBus)
local Mechs = require(script.Parent.Mechs)
local World = require(script.Parent.World)

type Held = { model: Model, uses: number, ready: number }
type Flying = {
	model: Model,
	first: BasePart,
	by: Mechs.Mech,
	target: Mechs.Mech?,
	pos: Vector3,
	vel: Vector3,
	uses: number,
	born: number,
	at: number,
}

local Club = {}
local held: { [number]: Held } = {}
local flying: { Flying } = {}

local C = Config.Club

local function limbNear(m: Mechs.Mech, reach: number, of: number?): Model?
	local best: Model? = nil
	local bestD = reach
	for _, c in World.DebrisFolder:GetChildren() do
		if
			c:IsA("Model")
			and c:GetAttribute("Limb")
			and c:GetAttribute("HeldBy") == nil
			and c:GetAttribute("Flying") == nil
			and c.PrimaryPart
			and (of == nil or c:GetAttribute("Of") == of)
		then
			local d = (c:GetPivot().Position - m.root.Position).Magnitude
			if d < bestD then
				bestD = d
				best = c
			end
		end
	end
	return best
end

local function each(limb: Model, solid: boolean)
	for _, p in limb:GetDescendants() do
		if p:IsA("BasePart") then
			p.Massless = not solid
			p.CanCollide = solid
			p.CustomPhysicalProperties = PhysicalProperties.new(if solid then 0.5 else 0.05, 0.6, 0.2, 1, 1)
		elseif p:IsA("WeldConstraint") and p.Name == "Grip" then
			p:Destroy()
		end
	end
end

-- Out of the fist and back on the ground, where either side can take it again.
local function release(h: Held)
	each(h.model, true)
	h.model:SetAttribute("Uses", h.uses)
	h.model:SetAttribute("Keep", os.clock() + 14)
	h.model:SetAttribute("Loose", os.clock())
	h.model:SetAttribute("HeldBy", nil)
end

local function shatter(limb: Model)
	FxBus.emit({ "clubbreak", limb:GetPivot().Position })
	limb:Destroy()
end

local function grab(m: Mechs.Mech, now: number, wanted: Model?)
	local limb = wanted or limbNear(m, C.Reach)
	local first = if limb then limb.PrimaryPart else nil
	if limb == nil or first == nil or held[m.id] or limb:GetAttribute("HeldBy") or limb:GetAttribute("Flying") then
		return
	end
	each(limb, false)
	limb:SetAttribute("HeldBy", m.id)
	limb:PivotTo(m.root.CFrame * CFrame.new(6, -2, -5) * CFrame.Angles(math.rad(80), 0, 0))
	local w = Instance.new("WeldConstraint")
	w.Name = "Grip"
	w.Part0 = m.root
	w.Part1 = first
	w.Parent = first
	local uses = (limb:GetAttribute("Uses") :: number?) or C.Swings
	held[m.id] = { model = limb, uses = uses, ready = now + (if m.owner then 0.35 else 1.4) }
	m.model:SetAttribute("Club", uses)
	FxBus.emit({ "magnet", m.id, limb:GetPivot().Position, limb:GetAttribute("Of") })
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
				local h = held[m.id]
				FxBus.emit({ "clubhit", pos, m.id, v.id, if h then h.model:GetAttribute("Of") else nil })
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
			held[m.id] = nil
			shatter(h.model)
			m.model:SetAttribute("Club", nil)
		end
	end
end

function Club.holding(m: Mechs.Mech): boolean
	return held[m.id] ~= nil
end

-- What a bot can go for: the nearest loose limb, or only the ones torn off one machine.
function Club.loose(m: Mechs.Mech, reach: number, of: number?): Model?
	return limbNear(m, reach, of)
end

function Club.grab(m: Mechs.Mech, now: number, limb: Model?)
	if m.alive then
		grab(m, now, limb)
	end
end

local function swing(m: Mechs.Mech)
	if m.alive and held[m.id] then
		m.model:SetAttribute("Swing", ((m.model:GetAttribute("Swing") :: number?) or 0) + 1)
		m.root.AssemblyLinearVelocity += m.root.CFrame.LookVector * C.Lunge
		task.delay(C.Windup, strike, m)
	end
end

function Club.swing(m: Mechs.Mech, now: number)
	local h = held[m.id]
	if h == nil or now < h.ready then
		return
	end
	if m.owner then
		h.ready = now + C.Cooldown
		swing(m)
	else
		-- A bot shows the blow before it lands, long enough to dash clear.
		h.ready = now + C.BotCooldown
		FxBus.emit({ "clubwarn", m.id })
		task.delay(C.BotWarning, swing, m)
	end
end

-- The machine closest to the line of the throw, so a thumb on glass can land one too.
local function lined(m: Mechs.Mech, from: Vector3, dir: Vector3): Mechs.Mech?
	local best: Mechs.Mech? = nil
	local bestDot = math.cos(math.rad(C.ThrowCone))
	for _, v in Mechs.byId do
		if v ~= m and v.alive and Mechs.canDamage(m, v) then
			local d = v.root.Position - from
			if d.Magnitude < C.ThrowRange and d.Unit:Dot(dir) > bestDot then
				best, bestDot = v, d.Unit:Dot(dir)
			end
		end
	end
	return best
end

function Club.throw(m: Mechs.Mech, now: number)
	local h = held[m.id]
	local first = if h then h.model.PrimaryPart else nil
	if h == nil or first == nil or now < h.ready then
		return
	end
	held[m.id] = nil
	m.model:SetAttribute("Club", nil)
	m.model:SetAttribute("Swing", ((m.model:GetAttribute("Swing") :: number?) or 0) + 1)
	each(h.model, false)
	h.model:SetAttribute("HeldBy", nil)
	h.model:SetAttribute("Flying", m.id)
	local from = (m.root.CFrame * CFrame.new(4, 4, -5)).Position
	local aim = m.input.aim or (from + m.root.CFrame.LookVector * 60)
	local dir = if (aim - from).Magnitude > 4 then (aim - from).Unit else m.root.CFrame.LookVector
	h.model:PivotTo(CFrame.lookAt(from, from + dir) * CFrame.Angles(math.rad(90), 0, 0))
	first:SetNetworkOwner(nil)
	first.AssemblyAngularVelocity = CFrame.lookAt(Vector3.zero, dir).RightVector * -17
	table.insert(flying, {
		model = h.model,
		first = first,
		by = m,
		target = lined(m, from, dir),
		pos = from,
		vel = dir * C.ThrowSpeed,
		uses = h.uses,
		born = now,
		at = now,
	})
	FxBus.emit({ "clubthrow", m.id, from })
end

local function impact(f: Flying, v: Mechs.Mech)
	local dir = f.vel.Unit
	local key = bestKey(v, f.pos)
	local part = if key then v.parts[key] else nil
	local pos = if part then part.Position else v.root.Position
	local arm = false
	if key then
		arm = Mechs.damage(v, key, C.ThrowDamage * f.by.damageMult, f.by, f.pos)
	end
	if v.alive then
		Mechs.splash(v, pos, 1, C.SplashDamage * f.by.damageMult, f.by)
	end
	if v.alive and not v.root.Anchored then
		v.root.AssemblyLinearVelocity += dir * C.ThrowKnock + Vector3.new(0, 26, 0)
	end
	FxBus.emit({ "throwhit", pos, f.by.id, v.id, f.model:GetAttribute("Of") })
	if f.by.owner then
		FxBus.to(f.by.owner, { "hm", pos, C.ThrowDamage, arm, v.id })
	end
	f.uses -= C.ThrowCost
end

-- One step of a thrown limb. Returns true while it is still in the air.
local function fly(f: Flying, now: number): boolean
	local dt = math.min(0.1, now - f.at)
	f.at = now
	if f.model.Parent == nil or f.first.Parent == nil then
		return false
	end
	local t = f.target
	if t and t.alive then
		local to = t.root.Position - f.pos
		f.vel = f.vel:Lerp(to.Unit * C.ThrowSpeed, math.clamp(dt * 7, 0, 1)).Unit * C.ThrowSpeed
	else
		f.vel += Vector3.new(0, -70 * dt, 0)
	end
	local pos = f.pos + f.vel * dt
	local victim: Mechs.Mech? = nil
	for _, v in Mechs.byId do
		if v ~= f.by and v.alive and Mechs.canDamage(f.by, v) then
			local along = pos - f.pos
			local k = math.clamp((v.root.Position - f.pos):Dot(along) / math.max(0.01, along:Dot(along)), 0, 1)
			if (f.pos + along * k - v.root.Position).Magnitude < v.cell * 3.2 then
				victim = v
				break
			end
		end
	end
	local wall = if victim then nil else workspace:Raycast(f.pos, pos - f.pos, f.by.rayParams)
	if wall and Mechs.fromPart(wall.Instance) then
		wall = nil
	end
	if victim == nil and wall == nil and now - f.born < 1.4 then
		f.pos = pos
		f.first.AssemblyLinearVelocity = f.vel
		return true
	end
	if victim then
		impact(f, victim)
	end
	f.model:SetAttribute("Flying", nil)
	if f.uses <= 0 then
		shatter(f.model)
	else
		release({ model = f.model, uses = f.uses, ready = 0 })
		-- It bounces back towards the thrower, near enough to run for.
		local home = f.by.root.Position - f.pos
		local flat = Vector3.new(home.X, 0, home.Z)
		f.model:PivotTo(CFrame.new(f.pos - f.vel.Unit * 2) * f.model:GetPivot().Rotation)
		f.first.AssemblyLinearVelocity = (if flat.Magnitude > 1 then flat.Unit * 16 else Vector3.zero)
			+ Vector3.new(0, 34, 0)
	end
	return false
end

-- The one magnet button: empty hand takes the limb, full hand throws it.
function Club.use(m: Mechs.Mech, now: number)
	if not m.alive then
		return
	end
	if held[m.id] == nil then
		grab(m, now)
	else
		Club.throw(m, now)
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
			held[id] = nil
			if h.model.Parent then
				release(h)
			end
		elseif h.model.Parent == nil then
			held[id] = nil
			m.model:SetAttribute("Club", nil)
		elseif m.input.fire and now >= h.ready and foeAhead(m) then
			-- One button does it all: up close, the trigger swings the club.
			Club.swing(m, now)
		end
	end
	for i = #flying, 1, -1 do
		if not fly(flying[i], now) then
			table.remove(flying, i)
		end
	end
end

return Club
