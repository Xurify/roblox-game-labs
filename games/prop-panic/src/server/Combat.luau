--!strict
-- Hunter swings, soft lock-on, whiffs, decoy stuns, hearts, boxing, rescue,
-- the Warden's net and line-of-sight (walls and smoke clouds).

local Debris = game:GetService("Debris")
local Workspace = game:GetService("Workspace")

local Deps = require(script.Parent.Deps)
local Ctx = require(script.Parent.Ctx)
local Actors = require(script.Parent.Actors)
local Data = require(script.Parent.Data)
local World = require(script.Parent.World.World)

local Config = Deps.Config
local Net = Deps.Net
local H = Config.Hunter

type Actor = Actors.Actor

local Combat = {}

export type Smoke = { pos: Vector3, radius: number, untilT: number }
Combat.smokes = {} :: { Smoke }
Combat.botIgnore = {} :: { [string]: number } -- prop id -> bots ignore it until

type NetShot = { owner: Actor, pos: Vector3, dir: Vector3, travelled: number, part: BasePart }
local nets: { NetShot } = {}

local rng = Random.new()

local function rt(): number
	return Workspace:GetServerTimeNow()
end

-- Line of sight --------------------------------------------------------------

local function segmentHitsSphere(a: Vector3, b: Vector3, c: Vector3, r: number): boolean
	local ab = b - a
	local len2 = ab:Dot(ab)
	local t = if len2 > 0 then math.clamp((c - a):Dot(ab) / len2, 0, 1) else 0
	return (a + ab * t - c).Magnitude <= r
end

function Combat.blockedBySmoke(a: Vector3, b: Vector3): boolean
	local now = rt()
	for _, s in Combat.smokes do
		if now < s.untilT and segmentHitsSphere(a, b, s.pos, s.radius) then
			return true
		end
	end
	return false
end

function Combat.canSee(from: Vector3, to: Vector3): boolean
	local round = Ctx.Round
	local map = round and round.map
	if Combat.blockedBySmoke(from, to) then
		return false
	end
	if map == nil then
		return true
	end
	local geo = map.folder:FindFirstChild("Geometry")
	if geo == nil then
		return true
	end
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Include
	params.FilterDescendantsInstances = { geo }
	local dir = to - from
	local hit = Workspace:Raycast(from, dir, params)
	return hit == nil
end

-- Effects ------------------------------------------------------------------------

function Combat.fx(kind: string, pos: Vector3, extra: { [string]: any }?)
	local payload: { [string]: any } = { pos = pos }
	if extra then
		for k, v in extra do
			payload[k] = v
		end
	end
	Net.Fx:FireAllClients(kind, payload)
end

function Combat.stun(hunter: Actor, seconds: number, quiet: boolean?)
	hunter.stunUntil = math.max(hunter.stunUntil, rt() + seconds)
	local pos = Actors.position(hunter)
	if pos and not quiet then
		Combat.fx("Stun", pos + Vector3.new(0, 6, 0), { seconds = seconds })
	end
	Actors.sync(hunter)
end

-- Hits ---------------------------------------------------------------------------

local function friendsInRound(): number
	local n = 0
	for _, a in Actors.list do
		if not a.isBot and a.role ~= "none" then
			n += 1
		end
	end
	return math.max(0, n - 1)
end
Combat.friendsInRound = friendsInRound

local function payHunterCatch(hunter: Actor, prop: Actor)
	hunter.stats.catches += 1
	if hunter.player then
		local coins, xp = Config.Rewards.CatchCoins, Config.Rewards.CatchXp
		hunter.stats.paidCoins += coins
		hunter.stats.paidXp += xp
		local p = Data.get(hunter.player)
		if p then
			Deps.Profile.bumpWeekly(p, "catch", 1)
			Deps.Profile.bumpStat(p, "catches", 1)
		end
		Ctx.Payout.give(hunter.player, coins, xp, "Boxed " .. prop.name)
	end
	Actors.sync(hunter)
end

function Combat.hitProp(hunter: Actor, prop: Actor)
	if prop.state ~= "free" or prop.role ~= "prop" then
		return
	end
	local now = rt()
	local pos = Actors.position(prop) or Vector3.zero
	-- Rookie shield: a human's first rounds can't be boxed by a bot hunter.
	local shielded = false
	if hunter.isBot and prop.player then
		local p = Data.get(prop.player)
		if p and p.rounds < 2 and prop.hearts <= 1 then
			shielded = true
		end
	end
	if shielded then
		prop.hearts = 1
		Combat.botIgnore[prop.id] = now + 8
		Actors.expose(prop, Config.Round.ExposedSeconds + 2)
		Combat.fx("Hit", pos, { shield = true })
		Ctx.Payout.toast(prop.player, "Lucky stitch! Run and hide again", Color3.fromRGB(140, 220, 255))
		return
	end
	if Ctx.Album then
		Ctx.Album.hit(hunter, prop)
	end
	prop.hearts -= 1
	Actors.makeNoise(prop, 1)
	Combat.fx("Hit", pos, {})
	if prop.locked then
		Actors.setLocked(prop, false)
	end
	if prop.hearts <= 0 then
		local round = Ctx.Round
		local box = if round and round.map then round.map.toyBox else World.hubSpawn
		Actors.box(prop, box)
		payHunterCatch(hunter, prop)
		Net.Notify:FireAllClients("feed", { text = string.format("%s put %s in the toy box", hunter.name, prop.name) })
		Ctx.Payout.toast(prop.player, "In the toy box! Rattle for a friend", Color3.fromRGB(255, 160, 120))
		if round then
			round.checkEnd()
		end
	else
		Actors.expose(prop, Config.Round.ExposedSeconds)
		Ctx.Payout.toast(prop.player, "One heart left. Run!", Color3.fromRGB(255, 90, 90))
	end
	Actors.sync(prop)
end

-- Tagging ------------------------------------------------------------------------

local function originOf(a: Actor): Vector3?
	local pos = Actors.position(a)
	return if pos then pos + Vector3.new(0, 3, 0) else nil
end

local function modelOf(inst: Instance): Model?
	local cur: Instance? = inst
	while cur and cur ~= Workspace do
		if
			cur:IsA("Model")
			and (cur:GetAttribute("Disguisable") or cur:GetAttribute("Decoy") or cur:GetAttribute("ActorId"))
		then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

type Target = { kind: string, actor: Actor?, model: Model?, pos: Vector3 }

local function targetFromInstance(inst: Instance): Target?
	local actor = Actors.ofModel(inst)
	if actor and actor.role == "prop" and actor.state == "free" then
		return { kind = "prop", actor = actor, model = nil, pos = Actors.position(actor) or Vector3.zero }
	end
	local m = modelOf(inst)
	if m == nil then
		return nil
	end
	local pos = m:GetPivot().Position
	if m:GetAttribute("Decoy") then
		return { kind = "decoy", actor = nil, model = m, pos = pos }
	elseif m:GetAttribute("Disguisable") then
		return { kind = "object", actor = nil, model = m, pos = pos }
	end
	return nil
end

-- Everything a swing could land on near `from`.
local function candidates(from: Vector3, range: number): { Target }
	local out: { Target } = {}
	for _, a in Actors.list do
		if a.role == "prop" and a.state == "free" then
			local p = Actors.position(a)
			if p and (p - from).Magnitude <= range then
				table.insert(out, { kind = "prop", actor = a, model = nil, pos = p })
			end
		end
	end
	local decoys = World.decoys
	if decoys then
		for _, m in decoys:GetChildren() do
			if m:IsA("Model") then
				local p = m:GetPivot().Position
				if (p - from).Magnitude <= range then
					table.insert(out, { kind = "decoy", actor = nil, model = m, pos = p })
				end
			end
		end
	end
	local round = Ctx.Round
	if round and round.map then
		for _, m in round.map.objects do
			local p = m:GetPivot().Position
			if (p - from).Magnitude <= range then
				table.insert(out, { kind = "object", actor = nil, model = m, pos = p })
			end
		end
	end
	return out
end

-- Soft lock-on: the best target inside the cone, preferring centred and close.
function Combat.softLock(from: Vector3, facing: Vector3, range: number): Target?
	local best: Target? = nil
	local bestScore = math.huge
	local cosLimit = math.cos(math.rad(H.SoftLockConeDeg))
	for _, t in candidates(from, range) do
		local d = t.pos - from
		local flat = Vector3.new(d.X, 0, d.Z)
		local dist = flat.Magnitude
		local cosA = if dist < 0.5 then 1 else flat.Unit:Dot(facing)
		if cosA >= cosLimit then
			local score = dist * (2 - cosA)
			if score < bestScore then
				bestScore = score
				best = t
			end
		end
	end
	return best
end

local function resolve(hunter: Actor, t: Target?)
	local origin = originOf(hunter) or Vector3.zero
	if t == nil then
		Combat.fx("Swing", origin, { miss = true })
		return
	end
	Combat.fx("Swing", origin, { at = t.pos })
	if t.kind == "prop" and t.actor then
		Combat.hitProp(hunter, t.actor)
	elseif t.kind == "decoy" and t.model then
		local m = t.model :: Model
		Combat.fx("Hit", t.pos, { decoy = true })
		m:Destroy()
		Combat.stun(hunter, H.DecoyStunSeconds)
		Ctx.Payout.toast(hunter.player, "That one was a decoy!", Color3.fromRGB(255, 200, 90))
	elseif t.kind == "object" then
		hunter.slowUntil = rt() + H.WhiffSlowSeconds
		Combat.fx("Whiff", t.pos, {})
		if t.model then
			local m = t.model :: Model
			m:SetAttribute("CheckedAt", rt())
		end
	end
end

-- A swing. `target` is the client's tapped instance (validated) or nil for soft lock.
function Combat.tag(hunter: Actor, target: Instance?): boolean
	local round = Ctx.Round
	if hunter.role ~= "hunter" or round == nil or round.phase ~= "Hunt" then
		return false
	end
	local now = rt()
	if now - hunter.lastTag < H.TagCooldown or now < hunter.stunUntil then
		return false
	end
	hunter.lastTag = now
	local from = Actors.position(hunter)
	if from == nil then
		return false
	end
	local origin = from :: Vector3
	local t: Target? = nil
	if target and typeof(target) == "Instance" and target:IsDescendantOf(Workspace) then
		local cand = targetFromInstance(target)
		if cand and (cand.pos - origin).Magnitude <= H.TagRange + 3 then
			t = cand
		end
	end
	if t == nil then
		t = Combat.softLock(origin, Actors.facing(hunter), H.TagRange)
	end
	resolve(hunter, t)
	return true
end

-- Warden net: a slow projectile, blocked by walls.
function Combat.throwNet(hunter: Actor): boolean
	local now = rt()
	if now - hunter.lastAbility < H.NetCooldown or now < hunter.stunUntil then
		return false
	end
	local from = originOf(hunter)
	if from == nil then
		return false
	end
	hunter.lastAbility = now
	local dir = Actors.facing(hunter)
	local part = Instance.new("Part")
	part.Name = "Net"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(3, 3, 3)
	part.Material = Enum.Material.ForceField
	part.Color = Color3.fromRGB(150, 230, 255)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.CanTouch = false
	part.Position = from :: Vector3
	part.Parent = (World.root :: Folder):FindFirstChild("Effects")
	table.insert(nets, { owner = hunter, pos = from :: Vector3, dir = dir, travelled = 0, part = part })
	Actors.sync(hunter)
	return true
end

-- Collector rattle: every disguised prop within 22 studs shimmers briefly.
function Combat.rattle(hunter: Actor): boolean
	local now = rt()
	if now - hunter.lastAbility < Config.Round.RattleCooldown or now < hunter.stunUntil then
		return false
	end
	local from = Actors.position(hunter)
	if from == nil then
		return false
	end
	hunter.lastAbility = now
	Combat.fx("Rattle", from :: Vector3, { radius = 22 })
	for _, a in Actors.list do
		if a.role == "prop" and a.state == "free" then
			local p = Actors.position(a)
			if p and (p - from).Magnitude <= 22 then
				-- 50% tell: props that are still have a chance to hold their nerve.
				if a.isBot == false or rng:NextNumber() < 0.5 then
					Combat.fx("Shimmer", p, { seconds = 1.2 })
				end
			end
		end
	end
	Actors.sync(hunter)
	return true
end

function Combat.addSmoke(pos: Vector3, seconds: number)
	table.insert(
		Combat.smokes,
		{ pos = pos + Vector3.new(0, 3, 0), radius = Config.SmokeRadius, untilT = rt() + seconds }
	)
	local cloud = Instance.new("Part")
	cloud.Name = "Smoke"
	cloud.Anchored = true
	cloud.CanCollide = false
	cloud.CanQuery = false
	cloud.CanTouch = false
	cloud.Transparency = 1
	cloud.Size = Vector3.new(2, 2, 2)
	cloud.Position = pos + Vector3.new(0, 3, 0)
	local pe = Instance.new("ParticleEmitter")
	pe.Rate = 70
	pe.Lifetime = NumberRange.new(2, 3)
	pe.Speed = NumberRange.new(3, 7)
	pe.SpreadAngle = Vector2.new(180, 180)
	pe.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 4), NumberSequenceKeypoint.new(1, 9) })
	pe.Transparency = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.2), NumberSequenceKeypoint.new(1, 1) })
	pe.Color = ColorSequence.new(Color3.fromRGB(225, 225, 235))
	pe.Texture = "rbxasset://textures/particles/smoke_main.dds"
	pe.Parent = cloud
	cloud.Parent = (World.root :: Folder):FindFirstChild("Effects")
	task.delay(seconds, function()
		pe.Enabled = false
	end)
	Debris:AddItem(cloud, seconds + 3)
end

-- Rescue: frees the earliest-boxed prop next to a room spawn.
function Combat.rescue(rescuer: Actor): boolean
	local round = Ctx.Round
	if round == nil or round.phase ~= "Hunt" or round.map == nil then
		return false
	end
	if rescuer.role ~= "prop" or rescuer.state ~= "free" then
		return false
	end
	local pick: Actor? = nil
	for _, a in Actors.list do
		if a.role == "prop" and a.state == "boxed" and (pick == nil or a.boxedAt < (pick :: Actor).boxedAt) then
			pick = a
		end
	end
	if pick == nil then
		return false
	end
	local spawns = round.map.propSpawns
	local at = spawns[rng:NextInteger(1, #spawns)]
	Actors.free(pick :: Actor, at)
	rescuer.stats.rescues += 1
	Actors.makeNoise(rescuer, 0.9)
	if rescuer.player then
		local p = Data.get(rescuer.player)
		if p then
			Deps.Profile.bumpWeekly(p, "rescue", 1)
			Deps.Profile.bumpStat(p, "rescues", 1)
		end
		Ctx.Payout.toast(rescuer.player, "You freed " .. (pick :: Actor).name .. "!", Color3.fromRGB(140, 255, 160))
	end
	Ctx.Payout.toast((pick :: Actor).player, rescuer.name .. " let you out. Hide!", Color3.fromRGB(140, 255, 160))
	Net.Notify:FireAllClients("feed", { text = string.format("%s freed %s", rescuer.name, (pick :: Actor).name) })
	Combat.fx("Rescue", round.map.toyBox, {})
	return true
end

local netParams = RaycastParams.new()
netParams.FilterType = Enum.RaycastFilterType.Include

function Combat.step(dt: number)
	local now = rt()
	for i = #Combat.smokes, 1, -1 do
		if now > Combat.smokes[i].untilT then
			table.remove(Combat.smokes, i)
		end
	end
	if #nets == 0 then
		return
	end
	local round = Ctx.Round
	local geo = round and round.map and round.map.folder:FindFirstChild("Geometry")
	if geo then
		netParams.FilterDescendantsInstances = { geo }
	end
	for i = #nets, 1, -1 do
		local n = nets[i]
		local stepLen = H.NetSpeed * dt
		local nextPos = n.pos + n.dir * stepLen
		local done = false
		if geo then
			if Workspace:Raycast(n.pos, n.dir * stepLen, netParams) then
				done = true
			end
		end
		if not done then
			for _, a in Actors.list do
				if a.role == "prop" and a.state == "free" then
					local p = Actors.position(a)
					if p and segmentHitsSphere(n.pos, nextPos, p + Vector3.new(0, 2, 0), 3.2) then
						Combat.hitProp(n.owner, a)
						done = true
						break
					end
				end
			end
		end
		n.pos = nextPos
		n.travelled += stepLen
		n.part.Position = nextPos
		if done or n.travelled >= H.NetRange or round == nil or round.phase ~= "Hunt" then
			n.part:Destroy()
			table.remove(nets, i)
		end
	end
end

function Combat.reset()
	for _, n in nets do
		n.part:Destroy()
	end
	table.clear(nets)
	table.clear(Combat.smokes)
	table.clear(Combat.botIgnore)
	local decoys = World.decoys
	if decoys then
		decoys:ClearAllChildren()
	end
end

return Combat
