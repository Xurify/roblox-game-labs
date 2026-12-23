--!strict
-- Combat runtime: combatants (players, bots, bosses), spell shapes, the chemistry engine applied
-- to live targets and floor tiles, statuses, hazards (tornadoes, clouds, walls), props and orbs.
-- Time here is os.clock() seconds; calendar systems use Clock.now() elsewhere.
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)
local ReactionData = require(ReplicatedStorage.Shared.Sim.ReactionData)
local Chemistry = require(ReplicatedStorage.Shared.Sim.Chemistry)
local Raid = require(ReplicatedStorage.Shared.Sim.Raid)
local Catalyst = require(ReplicatedStorage.Shared.Sim.Catalyst)
local Progression = require(ReplicatedStorage.Shared.Sim.Progression)
local World = require(script.Parent.World)
local Net = require(script.Parent.Net)

type Arena = World.Arena
type Tile = World.Tile
type Reaction = Chemistry.Reaction

local SimCfg: any = Config
local CC = Config.Combat
local PC = Config.Catalyst

export type Combatant = {
	id: string,
	name: string,
	kind: string, -- "player" | "bot" | "boss"
	player: Player?,
	model: Model?,
	root: BasePart?,
	humanoid: Humanoid?,
	hp: number,
	maxHp: number,
	alive: boolean,
	team: number, -- 0 = free-for-all
	mode: string, -- "hub" | "battle" | "ranked" | "raid"
	arena: Arena?,
	matchId: string?,
	aura: string?,
	auraSource: string?,
	auraUntil: number,
	elements: { string },
	levels: { [string]: number },
	mutations: { [string]: string },
	cooldowns: { [string]: number },
	castLog: { number },
	dashAt: number,
	frozenUntil: number,
	stunnedUntil: number,
	slowUntil: number,
	shieldUntil: number,
	burnUntil: number,
	burnSource: string?,
	nextBurnTick: number,
	nextHazardTick: number,
	respawnAt: number,
	unbanked: number,
	damagers: { [string]: number },
	boss: Raid.Boss?,
	velY: number,
	push: Vector3,
	damageScale: number, -- outgoing damage (bot tiers)
	takenScale: number, -- incoming damage from bots/bosses (new-player protection)
	brain: any,
	trail: string,
	skin: string,
	speed: number,
	-- The run so far: reactions this mage strung together, for the slate at the shrine.
	chain: number,
	chainUntil: number,
	runChain: number,
	runKos: number,
	-- Beads in the Catalyst dish.
	charge: number,
	chargeAt: number,
}

-- What dealt a blow, told to whoever it shatters: a reaction with its recipe, or a bare flask.
export type Cause = { name: string, on: string?, incoming: string?, color: { number }? }

type Entry = { c: Combatant?, tile: Tile?, pos: Vector3 }

export type Hazard = {
	kind: string, -- "tornado" | "cloud" | "wall"
	arena: Arena,
	pos: Vector3,
	radius: number,
	element: string,
	source: string,
	untilT: number,
	nextTick: number,
	part: BasePart,
}

type Orb = { part: BasePart, arena: Arena, value: number, untilT: number }

export type Hooks = {
	onKO: (victim: Combatant, killerId: string?, assists: { string }, now: number) -> (),
	onReaction: (sourceId: string, contributors: { string }, cross: boolean, reaction: Reaction, now: number) -> (),
	onHit: (c: Combatant, element: string, count: number) -> (),
	onRespawn: (c: Combatant) -> (),
	spawnPoint: (c: Combatant) -> Vector3,
	onUrn: (Combatant, number) -> (),
	onOrb: (c: Combatant, value: number) -> (),
	onPour: (c: Combatant, arena: Arena, pos: Vector3, radius: number, landsAt: number) -> (),
}

local Combat = {}
Combat.engine = Chemistry.new(ReactionData :: any)
Combat.all = {} :: { [string]: Combatant }
Combat.byPlayer = {} :: { [Player]: Combatant }
Combat.hazards = {} :: { Hazard }
Combat.orbs = {} :: { Orb }
Combat.hooks = {
	onKO = function(_v: Combatant, _k: string?, _a: { string }, _now: number) end,
	onReaction = function(_s: string, _c: { string }, _x: boolean, _r: Reaction, _now: number) end,
	onHit = function(_c: Combatant, _e: string, _n: number) end,
	onRespawn = function(_c: Combatant) end,
	spawnPoint = function(_c: Combatant): Vector3
		return Vector3.new(0, 6, 0)
	end,
	onOrb = function(_c: Combatant, _v: number) end,
	onUrn = function(_s: Combatant, _chain: number) end,
	onPour = function(_c: Combatant, _a: Arena, _p: Vector3, _r: number, _t: number) end,
} :: Hooks

local function flat(v: Vector3): Vector3
	return Vector3.new(v.X, 0, v.Z)
end

local function color3(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function Combat.elementColor(element: string): { number }
	return (ReactionData.ElementColor :: { [string]: { number } })[element] or { 255, 255, 255 }
end

function Combat.create(id: string, name: string, kind: string, hp: number): Combatant
	local c: Combatant = {
		id = id,
		name = name,
		kind = kind,
		player = nil,
		model = nil,
		root = nil,
		humanoid = nil,
		hp = hp,
		maxHp = hp,
		alive = true,
		team = 0,
		mode = "hub",
		arena = nil,
		matchId = nil,
		aura = nil,
		auraSource = nil,
		auraUntil = 0,
		elements = { "Fire", "Frost" },
		levels = {},
		mutations = {},
		cooldowns = {},
		castLog = {},
		dashAt = 0,
		frozenUntil = 0,
		stunnedUntil = 0,
		slowUntil = 0,
		shieldUntil = 0,
		burnUntil = 0,
		burnSource = nil,
		nextBurnTick = 0,
		nextHazardTick = 0,
		respawnAt = 0,
		unbanked = 0,
		damagers = {},
		boss = nil,
		velY = 0,
		chain = 0,
		chainUntil = 0,
		runChain = 0,
		runKos = 0,
		charge = 0,
		chargeAt = 0,
		push = Vector3.zero,
		damageScale = 1,
		takenScale = 1,
		brain = nil,
		trail = "Default",
		skin = "Default",
		speed = CC.BaseWalkSpeed,
	}
	Combat.all[id] = c
	return c
end

function Combat.remove(c: Combatant)
	Combat.all[c.id] = nil
	if c.player and Combat.byPlayer[c.player] == c then
		Combat.byPlayer[c.player] = nil
	end
end

function Combat.attach(c: Combatant, model: Model, root: BasePart, humanoid: Humanoid?)
	c.model = model
	c.root = root
	c.humanoid = humanoid
	model:SetAttribute("Combatant", c.id)
	model:SetAttribute("Kind", c.kind)
	model:SetAttribute("DisplayName", c.name)
	CollectionService:AddTag(model, "Combatant")
	Combat.refresh(c)
end

function Combat.pos(c: Combatant): Vector3?
	local root = c.root
	if root and root.Parent then
		return root.Position
	end
	return nil
end

function Combat.refresh(c: Combatant)
	local m = c.model
	if m then
		m:SetAttribute("HP", math.ceil(c.hp))
		m:SetAttribute("MaxHP", c.maxHp)
		m:SetAttribute("Aura", c.aura or "")
		m:SetAttribute("Team", c.team)
		m:SetAttribute("KO", not c.alive)
		local b = c.boss
		if b then
			m:SetAttribute("Armor", b.armor)
			m:SetAttribute("MaxArmor", b.maxArmor)
		end
	end
	local p = c.player
	if p then
		p:SetAttribute("HP", math.ceil(c.hp))
		p:SetAttribute("MaxHP", c.maxHp)
		p:SetAttribute("Unbanked", c.unbanked)
		p:SetAttribute("Mode", c.mode)
		p:SetAttribute("Aura", c.aura or "")
		p:SetAttribute("Team", c.team)
		p:SetAttribute("KO", not c.alive)
		p:SetAttribute("Slots", #c.elements)
		p:SetAttribute("Charge", c.charge)
	end
end

-- Newcomers in the calm start of the town: no other player and no passing rival can hurt them there.
Combat.sheltered = {} :: { [Player]: boolean }
local function sheltered(c: Combatant): boolean
	return c.player ~= nil and c.mode == "battle" and Combat.sheltered[c.player] == true
end

function Combat.hostile(a: Combatant, b: Combatant): boolean
	if a == b or not a.alive or not b.alive then
		return false
	end
	if a.arena == nil or a.arena ~= b.arena then
		return false
	end
	if a.player and b.player and (sheltered(a) or sheltered(b)) then
		return false
	end
	return a.team == 0 or b.team == 0 or a.team ~= b.team
end

function Combat.enemiesOf(c: Combatant): { Combatant }
	local out = {}
	for _, other in Combat.all do
		if Combat.hostile(c, other) then
			table.insert(out, other)
		end
	end
	table.sort(out, function(x: Combatant, y: Combatant): boolean
		return x.id < y.id
	end)
	return out
end

function Combat.alliesOf(c: Combatant): { Combatant }
	local out = {}
	if c.team == 0 then
		return out
	end
	for _, other in Combat.all do
		if other ~= c and other.alive and other.arena == c.arena and other.team == c.team then
			table.insert(out, other)
		end
	end
	return out
end

function Combat.level(c: Combatant, element: string): number
	return c.levels[element] or 1
end

function Combat.power(c: Combatant, element: string): number
	return Progression.damageMultiplier(SimCfg, Combat.level(c, element))
end

function Combat.speedOf(c: Combatant, now: number): number
	if not c.alive or now < c.frozenUntil or now < c.stunnedUntil then
		return 0
	end
	local s = CC.BaseWalkSpeed
	if now < c.slowUntil then
		s *= 0.5
	end
	local arena = c.arena
	local p = Combat.pos(c)
	if arena and p then
		local tile = World.tileAt(arena, p)
		if tile then
			if tile.surface == "Ice" then
				s += CC.IceSpeedBonus
			elseif tile.surface == "Mud" then
				s -= CC.MudSpeedPenalty
			end
		end
	end
	return math.max(s, 4)
end

function Combat.teleport(c: Combatant, pos: Vector3, look: Vector3?)
	local m = c.model
	if m then
		m:PivotTo(CFrame.lookAlong(pos, look or World.LandingLook))
	end
	c.velY = 0
	c.push = Vector3.zero
end

function Combat.impulse(c: Combatant, v: Vector3)
	if c.kind == "boss" or not c.alive then
		return
	end
	local p = c.player
	if p then
		Net.fxTo(p, { t = "impulse", v = v })
	else
		c.velY = math.max(c.velY, v.Y)
		c.push += Vector3.new(v.X, 0, v.Z)
	end
end

function Combat.clearStatus(c: Combatant)
	c.aura = nil
	c.auraSource = nil
	c.frozenUntil = 0
	c.stunnedUntil = 0
	c.slowUntil = 0
	c.burnUntil = 0
	c.burnSource = nil
end

-- Counted the way the player sees it called out: reactions inside 1.6 s of each other, or an urn row.
local pouring = false
local function countChain(c: Combatant?, n: number, now: number)
	if not c then
		return
	end
	-- A pour never pays for the next one.
	if not pouring and (c.player or c.matchId) then
		c.charge, c.chargeAt = Catalyst.gain(PC, c.charge, c.chargeAt, now, c.player ~= nil)
		if c.player then
			c.player:SetAttribute("Charge", c.charge)
		end
	end
	if not c.player then
		return
	end
	c.chain = if now < c.chainUntil then c.chain + 1 else 1
	c.chainUntil = now + 1.6
	c.runChain = math.max(c.runChain, c.chain, n)
end

function Combat.knockOut(c: Combatant, killerId: string?, now: number, cause: Cause?)
	c.alive = false
	c.hp = 0
	c.respawnAt = if c.kind == "boss" then math.huge else now + CC.RespawnSeconds
	Combat.clearStatus(c)
	local assists = {}
	for id, at in c.damagers do
		if id ~= killerId and now - at <= 8 then
			table.insert(assists, id)
		end
	end
	table.sort(assists)
	c.damagers = {}
	local p = Combat.pos(c)
	if p then
		Net.fx({ t = "ko", pos = p, name = c.name, by = killerId, id = c.id })
	end
	Combat.refresh(c)
	local killer = if killerId then Combat.all[killerId] else nil
	if killer and killer ~= c then
		killer.runKos += 1
	end
	if c.player then
		Net.Notify:FireClient(c.player, {
			kind = "felled",
			by = if killer then killer.name else nil,
			how = if cause then cause.name else nil,
			on = if cause then cause.on else nil,
			incoming = if cause then cause.incoming else nil,
			color = if cause then cause.color else nil,
		})
	end
	Combat.hooks.onKO(c, killerId, assists, now)
end

function Combat.respawn(c: Combatant, now: number)
	c.alive = true
	c.hp = c.maxHp
	c.shieldUntil = now + CC.SpawnShieldSeconds
	Combat.clearStatus(c)
	Combat.teleport(c, Combat.hooks.spawnPoint(c))
	Combat.refresh(c)
	Combat.hooks.onRespawn(c)
end

-- armorBreak ~= nil marks reaction damage (the only thing that strips raid armor).
function Combat.damage(
	target: Combatant,
	amount: number,
	sourceId: string,
	now: number,
	armorBreak: number?,
	cause: Cause?
): number
	if not target.alive or now < target.shieldUntil or amount <= 0 then
		return 0
	end
	local src = Combat.all[sourceId]
	if src and src ~= target and (src.player or not (src.brain and src.brain.rookie)) then
		if sheltered(target) or (target.player and sheltered(src)) then
			return 0
		end
	end
	if src then
		amount *= src.damageScale
		if src.kind ~= "player" and target.kind == "player" then
			amount *= target.takenScale
		end
	end
	local dealt: number
	local b = target.boss
	if b then
		Raid.tick(Config.Raid, b, now)
		if armorBreak ~= nil then
			dealt = Raid.react(Config.Raid, b, armorBreak, amount, now)
		else
			dealt = Raid.hit(Config.Raid, b, amount, now)
		end
		target.hp = b.health
	else
		dealt = math.min(target.hp, amount)
		target.hp -= dealt
	end
	target.damagers[sourceId] = now
	local p = Combat.pos(target)
	if p and dealt > 0 then
		Net.fx({
			t = "hit",
			pos = p,
			n = math.max(1, math.floor(dealt + 0.5)),
			by = sourceId,
			id = target.id,
			react = armorBreak ~= nil,
		})
	end
	Combat.refresh(target)
	if target.hp <= 0 then
		Combat.knockOut(target, sourceId, now, cause)
	end
	return dealt
end

local function enemiesNear(src: Combatant, pos: Vector3, radius: number): { Combatant }
	local out = {}
	for _, e in Combat.enemiesOf(src) do
		local p = Combat.pos(e)
		if p and flat(p - pos).Magnitude <= radius + (if e.kind == "boss" then 6 else 1.5) then
			table.insert(out, e)
		end
	end
	return out
end
Combat.enemiesNear = enemiesNear

local function nearestTiles(tiles: { Tile }, pos: Vector3, limit: number): { Tile }
	if #tiles <= limit then
		return tiles
	end
	table.sort(tiles, function(a: Tile, b: Tile): boolean
		return flat(a.part.Position - pos).Magnitude < flat(b.part.Position - pos).Magnitude
	end)
	local out = {}
	for i = 1, limit do
		out[i] = tiles[i]
	end
	return out
end

local function setSurfaceAround(
	arena: Arena,
	pos: Vector3,
	radius: number,
	surface: string,
	source: string,
	now: number
)
	for _, t in World.tilesInRadius(arena, pos, math.min(radius, 12)) do
		if t.surface ~= surface then
			World.setSurface(t, surface, now, source)
		end
	end
end

-- Clients draw the storm, cloud or wall around this invisible marker.
local function hazardPart(kind: string, pos: Vector3, radius: number, element: string, rgb: { number }): BasePart
	local p = Instance.new("Part")
	p.Anchored = true
	p.CanCollide = kind == "wall"
	p.CanQuery = kind == "wall"
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = if kind == "wall" then Vector3.new(radius * 2, 8, 3) else Vector3.new(2, 8, 2)
	p.CFrame = CFrame.new(pos + Vector3.new(0, 4, 0))
	p.Name = "Hazard"
	p:SetAttribute("Kind", kind)
	p:SetAttribute("Radius", radius)
	p:SetAttribute("Element", element)
	p:SetAttribute("Tint", color3(rgb))
	CollectionService:AddTag(p, "Hazard")
	p.Parent = Workspace
	return p
end

function Combat.spawnHazard(
	kind: string,
	arena: Arena,
	pos: Vector3,
	radius: number,
	element: string,
	source: string,
	seconds: number,
	now: number
): Hazard?
	local count = 0
	for _, h in Combat.hazards do
		if h.arena == arena and h.kind == kind then
			count += 1
		end
	end
	if count >= (if kind == "cloud" then 8 else 4) then
		return nil
	end
	local rgb = if kind == "wall" then { 120, 110, 100 } else Combat.elementColor(element)
	local h: Hazard = {
		kind = kind,
		arena = arena,
		pos = Vector3.new(pos.X, arena.origin.Y, pos.Z),
		radius = radius,
		element = element,
		source = source,
		untilT = now + seconds,
		nextTick = now,
		part = hazardPart(kind, Vector3.new(pos.X, arena.origin.Y, pos.Z), radius, element, rgb),
	}
	table.insert(Combat.hazards, h)
	return h
end

local function statusFrom(t: Combatant, r: Reaction, mut: string?, now: number)
	local secs = r.statusSeconds
	local bossScale = if t.kind == "boss" then 0.4 else 1
	if r.kind == "Burn" then
		t.burnUntil = now + (secs or 3)
	elseif r.kind == "Freeze" then
		t.frozenUntil = now + (secs or 2.5) * (if mut == "Glacial Heart" then 1.2 else 1) * bossScale
	elseif r.kind == "Stun" then
		t.stunnedUntil = now + (secs or 1) * bossScale
	elseif r.kind == "Slow" then
		t.slowUntil = now + (secs or 2.5)
	elseif r.kind == "Launch" then
		Combat.impulse(t, Vector3.new(0, 80, 0))
	end
	if r.kind == "Freeze" and t.aura == "Frozen" then
		t.auraUntil = t.frozenUntil + 1.5
	end
end

function Combat.react(
	src: Combatant,
	ev: Chemistry.Event,
	entry: Entry,
	arena: Arena,
	now: number,
	hurt: { [string]: boolean },
	shown: { [string]: boolean }
)
	local r = ev.reaction
	local owner = Combat.all[ev.source] or src
	local mut = owner.mutations[r.incoming]
	local radius = r.radius * (if mut == "Volcanic" then 1.1 else 1)
	local dmg = CC.ReactionBaseDamage * r.power * Combat.power(owner, r.incoming)
	local pos = entry.pos
	local target = entry.c
	local cause: Cause = { name = r.name, on = r.on, incoming = r.incoming, color = r.color }
	if target then
		local key = r.id .. "|" .. target.id
		if not hurt[key] then
			hurt[key] = true
			if target.kind == "boss" and target.boss then
				target.burnSource = if r.kind == "Burn" then ev.source else target.burnSource
			end
			if r.kind == "Burn" then
				target.burnSource = ev.source
			end
			Combat.damage(target, dmg, ev.source, now, r.armorBreak, cause)
			statusFrom(target, r, mut, now)
			Combat.hooks.onReaction(ev.source, ev.contributors, ev.crossPlayer, r, now)
		end
	end
	if (r.kind == "Blast" or r.kind == "Field" or r.kind == "Steam") and radius > 0 then
		for _, e in enemiesNear(owner, pos, radius) do
			local key = r.id .. "|" .. e.id
			if not hurt[key] and e ~= target then
				hurt[key] = true
				Combat.damage(e, dmg * 0.6, ev.source, now, if r.kind == "Blast" then r.armorBreak else 0, cause)
			end
		end
	end
	if r.kind == "Tornado" then
		Combat.spawnHazard("tornado", arena, pos, 9, r.tornadoElement or "Wind", ev.source, CC.TornadoSeconds, now)
	elseif r.kind == "Wall" then
		Combat.spawnHazard("wall", arena, pos, 6, r.incoming, ev.source, 7, now)
	end
	if r.kind == "Pull" or mut == "Void-Forged" then
		for _, e in enemiesNear(owner, pos, math.max(radius, 10)) do
			local p = Combat.pos(e)
			if p and e ~= target then
				local d = flat(pos - p)
				if d.Magnitude > 1 then
					Combat.impulse(e, d.Unit * 45 + Vector3.new(0, 12, 0))
				end
			end
		end
	end
	if r.setSurface and radius > 0 then
		local wide = radius * 0.6
		if r.setSurface == "Mud" then
			-- Mud slows you, so it stays a puddle, and rivals never fill the landing with it.
			local home = arena.origin + World.Landing
			local rival = owner.kind ~= "player"
			wide = if rival and flat(pos - home).Magnitude < 40 then -1 else math.min(wide, 3)
		end
		if wide >= 0 then
			setSurfaceAround(arena, pos, wide, r.setSurface, ev.source, now)
		end
	end
	if target or not shown[r.id] then
		shown[r.id] = true
		countChain(owner, 1, now)
		Net.fx({
			t = "react",
			name = r.name,
			pos = pos,
			color = r.color,
			r = radius,
			kind = r.kind,
			tier = r.tier,
			by = ev.source,
			cross = ev.crossPlayer,
			on = if target then target.id else nil,
		})
	end
end

-- Apply an element to struck combatants and floor tiles, then resolve the reaction chain.
function Combat.apply(
	src: Combatant,
	element: string,
	hits: { Combatant },
	tiles: { Tile },
	center: Vector3,
	damage: number,
	now: number
)
	local arena = src.arena
	if not arena then
		return
	end
	local survivors = {}
	for _, h in hits do
		Combat.damage(h, damage, src.id, now, nil, { name = `{element} flask`, incoming = element })
		if h.alive then
			table.insert(survivors, h)
		end
	end
	if #hits > 0 then
		Combat.hooks.onHit(src, element, #hits)
	end
	local entries: { Entry } = {}
	local targets: { Chemistry.Target } = {}
	local seen: { [string]: boolean } = {}
	local function addCombatant(h: Combatant)
		if seen[h.id] then
			return
		end
		local p = Combat.pos(h)
		if not p then
			return
		end
		seen[h.id] = true
		local under = World.tileAt(arena, p)
		table.insert(entries, { c = h, tile = under, pos = p })
		table.insert(targets, {
			id = h.id,
			aura = h.aura,
			auraSource = h.auraSource,
			surface = if under then under.surface else "None",
			surfaceSource = if under then under.source else nil,
		})
	end
	for _, h in survivors do
		addCombatant(h)
	end
	for _, t in nearestTiles(tiles, center, 14) do
		table.insert(entries, { c = nil, tile = t, pos = t.part.Position + Vector3.new(0, 2, 0) })
		table.insert(targets, {
			id = `tile:{t.i}:{t.j}`,
			aura = nil,
			auraSource = nil,
			surface = t.surface,
			surfaceSource = t.source,
		})
	end
	local apps: { Chemistry.Application } = {}
	for i = 1, #entries do
		table.insert(apps, { target = i, element = element, source = src.id })
	end
	-- Bystanders: hostile combatants near the impact can be reached by Area emits only.
	for _, e in enemiesNear(src, center, 16) do
		addCombatant(e)
	end
	if #apps == 0 then
		return
	end
	local before: { string } = {}
	for i, t in targets do
		before[i] = t.surface
	end
	local result = Combat.engine:resolve(targets, apps, function(i: number): { number }
		local out = {}
		local here = entries[i].pos
		for j, other in entries do
			if j ~= i and other.c and flat(other.pos - here).Magnitude <= 14 then
				table.insert(out, j)
			end
		end
		return out
	end)
	for i, entry in entries do
		local t = targets[i]
		local h = entry.c
		if h and h.alive and h.aura ~= t.aura then
			h.aura = t.aura
			h.auraSource = t.auraSource
			h.auraUntil = now + (if t.aura == "Frozen" then 3 else 7)
		end
		local tile = entry.tile
		if tile and t.surface ~= before[i] and tile.surface ~= t.surface then
			World.setSurface(tile, t.surface, now, t.surfaceSource)
		end
	end
	local hurt: { [string]: boolean } = {}
	local shown: { [string]: boolean } = {}
	for _, ev in result.events do
		Combat.react(src, ev, entries[ev.target], arena, now, hurt, shown)
	end
	for _, entry in entries do
		local h = entry.c
		if h then
			Combat.refresh(h)
		end
	end
end

-- Urns: porcelain jars of raw element. Fire (or a neighbour's blast) sets them off, and they set each
-- other off in turn, so one cast can roll a coloured explosion along a whole row and off the cliff.
type Fuse = { src: Combatant, arena: Arena, prop: World.Prop, at: number, chain: number }
local fuses: { Fuse } = {}

local function lightFuse(f: Fuse)
	for _, other in fuses do
		if other.prop == f.prop then
			return
		end
	end
	table.insert(fuses, f)
end

type UrnBlast = { name: string, color: { number }, damage: number, r: number, out: number, up: number, tier: number }
local URN_BLASTS: { [string]: UrnBlast } = {
	oil = { name = "Ember Burst", color = { 255, 122, 52 }, damage = 26, r = 13, out = 46, up = 84, tier = 2 },
	toxic = { name = "Dragonfire", color = { 150, 232, 70 }, damage = 32, r = 16, out = 60, up = 96, tier = 3 },
	gale = { name = "Cyclone Burst", color = { 190, 246, 226 }, damage = 18, r = 17, out = 80, up = 104, tier = 3 },
}

local function explodeBarrel(src: Combatant, arena: Arena, prop: World.Prop, now: number, chain: number?)
	local n = chain or 1
	local blast = URN_BLASTS[prop.flavor] or URN_BLASTS.oil
	World.breakProp(prop, now)
	Combat.hooks.onUrn(src, n)
	countChain(src, n, now)
	local pos = prop.part.Position
	-- A small lean away from the caster keeps the launch readable from where they stand.
	local from = Combat.pos(src) or pos
	local away = flat(pos - from)
	away = if away.Magnitude > 1 then away.Unit else Vector3.zero
	local thrown = {}
	for _, e in enemiesNear(src, pos, blast.r) do
		if e.kind == "bot" then
			table.insert(thrown, e.id)
		end
		local at = Combat.pos(e) or pos
		local off = flat(at - pos)
		local dir = (if off.Magnitude > 0.5 then off.Unit else away) + away * 0.6
		dir = if dir.Magnitude > 0.1 then dir.Unit else Vector3.xAxis
		local scale = if e.kind == "player" then 0.5 else 1
		-- Urns throw rather than shatter: rivals keep a sliver of health for the flight, and the sea finishes them.
		local dmg = blast.damage * (1 + 0.15 * (n - 1))
		if e.kind == "bot" then
			dmg = math.min(dmg, e.hp - 4)
		end
		Combat.damage(e, dmg, src.id, now, 1, { name = blast.name, incoming = "Fire", color = blast.color })
		Combat.impulse(e, (dir * blast.out + Vector3.new(0, blast.up, 0)) * scale)
	end
	if prop.flavor ~= "gale" then
		setSurfaceAround(arena, pos, 9, "Burning", src.id, now)
	end
	Net.fx({
		t = "react",
		name = blast.name,
		pos = pos,
		color = blast.color,
		r = blast.r,
		kind = "Blast",
		tier = blast.tier,
		by = src.id,
		urn = prop.flavor,
		thrown = thrown,
		chain = n,
	})
	local k = 0
	for _, other in arena.props do
		if other.alive and other.kind == "barrel" and (other.part.Position - pos).Magnitude <= 15 then
			k += 1
			lightFuse({ src = src, arena = arena, prop = other, at = now + 0.5 * k, chain = n + k })
		end
	end
end

local function burnFuses(now: number)
	for i = #fuses, 1, -1 do
		local f = fuses[i]
		if now >= f.at then
			table.remove(fuses, i)
			if f.prop.alive then
				explodeBarrel(f.src, f.arena, f.prop, now, f.chain)
			end
		end
	end
end

-- Frost, wind, stone or poison only crack an urn open: it spills its element instead of exploding.
local function spillUrn(src: Combatant, arena: Arena, prop: World.Prop, now: number)
	World.breakProp(prop, now)
	local pos = prop.part.Position
	local floor = Vector3.new(pos.X, arena.origin.Y, pos.Z)
	if prop.flavor == "toxic" then
		Combat.spawnHazard("cloud", arena, floor, 10, "Toxic", src.id, CC.CloudSeconds + 4, now)
	elseif prop.flavor == "gale" then
		Combat.spawnHazard("tornado", arena, floor, 6, "Wind", src.id, 5, now)
	else
		setSurfaceAround(arena, pos, 9, "Oil", src.id, now)
	end
end

-- The sea takes whoever is launched past the balustrade.
function Combat.splash(c: Combatant, now: number)
	local p = Combat.pos(c)
	if not p then
		return
	end
	Net.fx({ t = "splash", pos = Vector3.new(p.X, World.SeaLevel, p.Z), id = c.id })
	if not c.alive then
		return
	end
	local killer, last = nil :: string?, 0
	for id, at in c.damagers do
		if at > last then
			killer, last = id, at
		end
	end
	if c.kind == "player" then
		c.hp = math.max(1, c.hp - 25)
		c.shieldUntil = now + CC.SpawnShieldSeconds
		Combat.teleport(c, Combat.hooks.spawnPoint(c))
		Combat.refresh(c)
	else
		Combat.knockOut(c, killer, now)
	end
end

local function hitProps(src: Combatant, element: string, damage: number, test: (Vector3) -> boolean, now: number)
	local arena = src.arena
	if not arena then
		return
	end
	local lit: { World.Prop } = {}
	for _, prop in arena.props do
		-- The Kettle Trio waits for a newcomer's hand: rivals cannot spoil it.
		local kept = src.kind ~= "player" and now < World.kettleKept and prop.kettle
		if prop.alive and not kept and test(prop.part.Position) then
			if prop.kind == "barrel" and (element == "Fire" or element == "Storm") then
				table.insert(lit, prop)
			elseif prop.kind == "barrel" then
				prop.hp -= damage
				if prop.hp <= 0 then
					spillUrn(src, arena, prop, now)
				end
			else
				prop.hp -= damage
				if prop.hp <= 0 then
					World.breakProp(prop, now)
					countChain(src, 1, now)
					Net.fx({
						t = "react",
						name = "Shattered",
						pos = prop.part.Position,
						color = { 246, 241, 230 },
						r = 6,
						kind = "Blast",
						tier = 1,
						by = src.id,
					})
				end
			end
		end
	end
	-- One cast lights one urn, greenest first; any others it touched follow as a chain, so each blast is seen.
	table.sort(lit, function(x: World.Prop, y: World.Prop): boolean
		if (x.flavor == "toxic") ~= (y.flavor == "toxic") then
			return x.flavor == "toxic"
		end
		return x.cframe.X < y.cframe.X
	end)
	if lit[1] then
		explodeBarrel(src, arena, lit[1], now)
		for i = 2, #lit do
			lightFuse({ src = src, arena = arena, prop = lit[i], at = now + 0.5 * i, chain = i })
		end
	end
end

-- Spells touching a lingering cloud/tornado react with it (Fire into a Toxic cloud, Wind into fire...).
local function touchHazards(src: Combatant, element: string, center: Vector3, radius: number, now: number)
	local arena = src.arena
	if not arena then
		return
	end
	for _, h in Combat.hazards do
		if
			h.arena == arena
			and h.kind == "cloud"
			and h.untilT > now
			and flat(h.pos - center).Magnitude <= radius + h.radius
		then
			local r = Combat.engine:lookupAura(element, h.element)
			if r then
				h.untilT = now -- consumed
				local contributors = { h.source }
				if h.source ~= src.id then
					table.insert(contributors, src.id)
				end
				local cross = #contributors > 1
				local dmg = CC.ReactionBaseDamage * r.power * 1.2 * Combat.power(src, element)
				for _, e in enemiesNear(src, h.pos, h.radius + 4) do
					Combat.damage(
						e,
						dmg,
						src.id,
						now,
						r.armorBreak,
						{ name = r.name, on = h.element, incoming = element, color = r.color }
					)
					statusFrom(e, r, src.mutations[element], now)
				end
				if r.kind == "Tornado" then
					Combat.spawnHazard(
						"tornado",
						arena,
						h.pos,
						9,
						r.tornadoElement or element,
						src.id,
						CC.TornadoSeconds,
						now
					)
				end
				if element == "Fire" then
					setSurfaceAround(arena, h.pos, h.radius, "Burning", src.id, now)
				elseif r.setSurface then
					setSurfaceAround(arena, h.pos, h.radius, r.setSurface, src.id, now)
				end
				Combat.hooks.onReaction(src.id, contributors, cross, r, now)
				Net.fx({
					t = "react",
					name = r.name,
					pos = h.pos,
					color = r.color,
					r = h.radius + 4,
					kind = r.kind,
					tier = 3,
					by = src.id,
					cross = cross,
				})
			end
		end
	end
end

function Combat.canAct(c: Combatant, now: number): boolean
	return c.alive and c.arena ~= nil and now >= c.frozenUntil and now >= c.stunnedUntil
end

-- Validated cast. Returns ok, reason.
function Combat.cast(c: Combatant, slot: number, aim: Vector3, lockId: string?, now: number): (boolean, string)
	if not Combat.canAct(c, now) then
		return false, if c.arena then "stunned" else "Step into an arena to cast"
	end
	local element = c.elements[slot]
	if not element then
		return false, "empty slot"
	end
	local g = Config.Gauntlets[element]
	if not g then
		return false, "unknown gauntlet"
	end
	if (c.cooldowns[element] or 0) > now + 0.05 then
		return false, "cooldown"
	end
	local log = c.castLog
	while #log > 0 and now - log[1] > 1 do
		table.remove(log, 1)
	end
	if #log >= CC.CastRateLimit then
		return false, "rate"
	end
	local origin = Combat.pos(c)
	local arena = c.arena
	if not origin or not arena then
		return false, "no body"
	end
	table.insert(log, now)
	c.cooldowns[element] = now + g.cooldown
	c.shieldUntil = 0
	local dir = flat(aim - origin)
	if dir.Magnitude < 0.5 then
		local root = c.root
		dir = if root then flat(root.CFrame.LookVector) else Vector3.new(0, 0, -1)
	end
	local unit = dir.Unit
	local reach = math.min(dir.Magnitude, g.range)
	local floorY = arena.origin.Y + 0.5
	local center = World.inBounds(arena, Vector3.new(origin.X, floorY, origin.Z) + unit * reach, 2)
	local mult = Combat.power(c, element)
	local damage = g.damage * mult
	local mutation = c.mutations[element]
	local hits: { Combatant } = {}
	local tiles: { Tile } = {}
	local fx: { [string]: any } = {
		t = "cast",
		shape = g.shape,
		el = element,
		from = origin,
		to = center,
		r = g.radius,
		range = g.range,
		angle = g.angle,
		by = c.id,
		trail = c.trail,
		skin = c.skin,
		mut = mutation,
	}
	local areaRadius = g.radius
	if g.shape == "Cone" then
		local cosHalf = math.cos(math.rad(g.angle / 2))
		local function inCone(p: Vector3): boolean
			local d = flat(p - origin)
			return d.Magnitude <= g.range + 2 and (d.Magnitude < 3 or d.Unit:Dot(unit) >= cosHalf)
		end
		for _, e in Combat.enemiesOf(c) do
			local p = Combat.pos(e)
			if p and (inCone(p) or (e.kind == "boss" and flat(p - origin).Magnitude <= g.range + 6)) then
				table.insert(hits, e)
			end
		end
		for _, t in World.tilesInRadius(arena, origin + unit * (g.range / 2), g.range / 2 + 2) do
			if inCone(t.part.Position) then
				table.insert(tiles, t)
			end
		end
		center = Vector3.new(origin.X, floorY, origin.Z) + unit * (g.range * 0.6)
		areaRadius = g.range * 0.45
		hitProps(c, element, damage, inCone, now)
		if element == "Wind" then
			for _, e in hits do
				Combat.impulse(e, unit * 55 + Vector3.new(0, 18, 0))
			end
		end
	elseif g.shape == "Chain" then
		local first: Combatant? = nil
		if lockId then
			local t = Combat.all[lockId]
			local tp = if t then Combat.pos(t) else nil
			if
				t
				and tp
				and Combat.hostile(c, t)
				and flat(tp - origin).Magnitude <= g.range + CC.MaxCastDistanceSlack
			then
				first = t
			end
		end
		if not first then
			local best = math.huge
			for _, e in Combat.enemiesOf(c) do
				local p = Combat.pos(e)
				if p then
					local d = flat(p - center).Magnitude
					if
						d < best
						and d <= g.radius + 4
						and flat(p - origin).Magnitude <= g.range + CC.MaxCastDistanceSlack
					then
						best, first = d, e
					end
				end
			end
		end
		local points = { origin }
		if first then
			table.insert(hits, first)
			local last = first
			local jumps = 2 + (if mutation == "Tempest-Born" then 1 else 0)
			for _ = 1, jumps do
				local lp = Combat.pos(last)
				if not lp then
					break
				end
				table.insert(points, lp)
				local nextOne: Combatant? = nil
				local best = math.huge
				for _, e in Combat.enemiesOf(c) do
					local p = Combat.pos(e)
					if p and not table.find(hits, e) then
						local d = flat(p - lp).Magnitude
						if d < best and d <= g.radius then
							best, nextOne = d, e
						end
					end
				end
				if not nextOne then
					break
				end
				table.insert(hits, nextOne)
				last = nextOne
			end
			local lp = Combat.pos(last)
			if lp and points[#points] ~= lp then
				table.insert(points, lp)
			end
			for _, h in hits do
				local p = Combat.pos(h)
				local tile = if p then World.tileAt(arena, p) else nil
				if tile then
					table.insert(tiles, tile)
				end
			end
			local fp = Combat.pos(first)
			center = if fp then fp else center
		else
			table.insert(points, center)
			tiles = World.tilesInRadius(arena, center, 5)
		end
		fx.points = points
		areaRadius = 6
		hitProps(c, element, damage, function(p: Vector3): boolean
			return flat(p - center).Magnitude <= 7
		end, now)
	else -- Zone, Cloud, Slam: ground-targeted circles
		hits = enemiesNear(c, center, g.radius)
		tiles = World.tilesInRadius(arena, center, g.radius)
		hitProps(c, element, damage, function(p: Vector3): boolean
			return flat(p - center).Magnitude <= g.radius + 2
		end, now)
		if g.shape == "Slam" then
			for _, e in hits do
				Combat.impulse(e, Vector3.new(0, 40, 0))
			end
		elseif g.shape == "Cloud" then
			local secs = CC.CloudSeconds + (if mutation == "Plaguebloom" then 1 else 0)
			Combat.spawnHazard("cloud", arena, center, g.radius, element, c.id, secs, now)
		end
	end
	Net.fx(fx)
	if g.shape ~= "Cloud" then
		touchHazards(c, element, center, areaRadius, now)
	end
	Combat.apply(c, element, hits, tiles, center, damage, now)
	return true, element
end

-- The Catalyst: both flasks thrown as one star. It hangs, drags the crowd in, then lands the whole mix.
type Pour = { src: Combatant, arena: Arena, pos: Vector3, at: number, a: string, b: string, pulled: boolean }
local pours: { Pour } = {}

function Combat.pour(c: Combatant, aim: Vector3, now: number): boolean
	local origin = Combat.pos(c)
	local arena = c.arena
	local a, b = c.elements[1], c.elements[2]
	if not Catalyst.full(PC, c.charge) or not Combat.canAct(c, now) or not origin or not arena or not a or not b then
		return false
	end
	c.charge = 0
	c.shieldUntil = 0
	local away = flat(aim - origin)
	local reach = math.min(away.Magnitude, PC.Range)
	local start = Vector3.new(origin.X, arena.origin.Y + 0.5, origin.Z)
	local pos = World.inBounds(arena, if reach > 0.5 then start + away.Unit * reach else start, 2)
	table.insert(pours, { src = c, arena = arena, pos = pos, at = now + PC.Windup, a = a, b = b, pulled = false })
	Net.fx({
		t = "pour",
		by = c.id,
		from = origin,
		pos = pos,
		r = PC.Radius,
		a = a,
		b = b,
		wait = PC.Windup,
		team = c.team,
	})
	Combat.hooks.onPour(c, arena, pos, PC.Radius, now + PC.Windup)
	Combat.refresh(c)
	return true
end

local function land(p: Pour, now: number)
	local c = p.src
	local hits = enemiesNear(c, p.pos, PC.Radius)
	local tiles = World.tilesInRadius(p.arena, p.pos, PC.Radius)
	local thrown: { string } = {}
	for _, e in hits do
		if e.kind ~= "boss" then
			table.insert(thrown, e.id)
		end
	end
	local mix = Combat.engine:lookupAura(p.b, p.a) or Combat.engine:lookupAura(p.a, p.b)
	Net.fx({
		t = "grand",
		by = c.id,
		pos = p.pos,
		r = PC.Radius,
		a = p.a,
		b = p.b,
		thrown = thrown,
		name = if mix then mix.name else "Catalyst",
		color = if mix then mix.color else Combat.elementColor(p.b),
	})
	pouring = true
	Combat.apply(c, p.a, hits, tiles, p.pos, PC.Damage * Combat.power(c, p.a), now)
	local standing: { Combatant } = {}
	for _, e in hits do
		if e.alive then
			table.insert(standing, e)
		end
	end
	Combat.apply(c, p.b, standing, tiles, p.pos, PC.Damage * Combat.power(c, p.b), now)
	pouring = false
	local function inside(at: Vector3): boolean
		return flat(at - p.pos).Magnitude <= PC.Radius + 2
	end
	-- Either half can light the urns; both together must not light them twice.
	hitProps(c, if p.a == "Fire" or p.a == "Storm" then p.a else p.b, PC.Damage * 2, inside, now)
	for _, e in hits do
		local at = Combat.pos(e)
		local out = if at then flat(at - p.pos) else Vector3.zero
		local dir = if out.Magnitude > 0.5 then out.Unit else flat(p.pos - (Combat.pos(c) or p.pos))
		if dir.Magnitude < 0.1 then
			dir = Vector3.xAxis
		end
		local k = if e.kind == "player" then 0.6 else 1
		e.frozenUntil = math.min(e.frozenUntil, now)
		Combat.impulse(e, dir.Unit * PC.Throw * k + Vector3.new(0, PC.Throw * 0.8 * k, 0))
	end
end

local function runPours(now: number)
	for i = #pours, 1, -1 do
		local p = pours[i]
		if Combat.all[p.src.id] ~= p.src or p.src.arena ~= p.arena then
			table.remove(pours, i)
			continue
		end
		if not p.pulled and now >= p.at - PC.Pull then
			p.pulled = true
			for _, e in enemiesNear(p.src, p.pos, PC.Radius + 3) do
				local at = Combat.pos(e)
				local inward = if at then flat(p.pos - at) else Vector3.zero
				if inward.Magnitude > 2 then
					Combat.impulse(e, inward.Unit * math.min(24, inward.Magnitude * 2.4))
				end
			end
		end
		if now >= p.at then
			table.remove(pours, i)
			land(p, now)
		end
	end
end

function Combat.dash(c: Combatant, dir: Vector3, now: number): boolean
	if not Combat.canAct(c, now) and c.arena ~= nil then
		return false
	end
	if not c.alive or now < c.dashAt then
		return false
	end
	local d = flat(dir)
	if d.Magnitude < 0.1 then
		return false
	end
	c.dashAt = now + CC.DashCooldown
	local v = d.Unit * CC.DashPower
	local p = c.player
	if p then
		Net.fxTo(p, { t = "dash", v = v })
	else
		c.push += v * 0.8
	end
	return true
end

function Combat.dropOrb(arena: Arena, pos: Vector3, value: number, now: number)
	if value <= 0 then
		return
	end
	local part = Instance.new("Part")
	part.Name = "ShardOrb"
	part.Shape = Enum.PartType.Ball
	part.Size = Vector3.new(2.4, 2.4, 2.4)
	part.Anchored = true
	part.CanCollide = false
	part.CanQuery = false
	part.Transparency = 1
	part.CastShadow = false
	part:SetAttribute("Value", value)
	CollectionService:AddTag(part, "Orb")
	part.Position = Vector3.new(pos.X, arena.origin.Y + 2, pos.Z)
	part.Parent = Workspace
	table.insert(Combat.orbs, { part = part, arena = arena, value = value, untilT = now + 40 })
end

local function hazardTick(h: Hazard, now: number, dt: number)
	local src = Combat.all[h.source]
	if not src or src.arena ~= h.arena then
		h.untilT = now
		return
	end
	if h.kind == "tornado" then
		local best, goal = math.huge, nil :: Vector3?
		for _, e in Combat.enemiesOf(src) do
			local p = Combat.pos(e)
			if p then
				local d = flat(p - h.pos).Magnitude
				if d < best then
					best, goal = d, p
				end
			end
		end
		if goal and best > 1 then
			local step = flat(goal - h.pos).Unit * math.min(best, 11 * dt)
			h.pos = World.inBounds(h.arena, h.pos + step, 4)
		end
		h.part.CFrame = CFrame.new(h.pos + Vector3.new(0, 8, 0))
			* CFrame.Angles(0, now * 6 % (math.pi * 2), math.rad(90))
	end
	if h.kind ~= "wall" and now >= h.nextTick then
		h.nextTick = now + (if h.kind == "tornado" then CC.TornadoTick else CC.CloudTick)
		local hits = enemiesNear(src, h.pos, h.radius)
		local tile = World.tileAt(h.arena, h.pos)
		local tiles = if tile and h.kind == "tornado" then { tile } else {}
		if #hits > 0 or #tiles > 0 then
			local g = Config.Gauntlets[h.element]
			local dmg = if h.kind == "tornado" then 4 else (if g then g.damage else 5)
			Combat.apply(src, h.element, hits, tiles, h.pos, dmg * Combat.power(src, h.element), now)
		end
		for _, e in hits do
			if h.kind == "tornado" then
				Combat.impulse(e, Vector3.new(0, 30, 0))
			end
		end
	end
end

local function hazardDamage(c: Combatant, tile: Tile, amount: number, now: number)
	local src = if tile.source then Combat.all[tile.source] else nil
	if src and src ~= c and Combat.hostile(src, c) then
		Combat.damage(c, amount, src.id, now, nil, { name = `{tile.surface} ground`, on = tile.surface })
	elseif src == nil and c.kind ~= "boss" then
		-- Environmental (map-made) hazard: nobody gets credit.
		c.hp = math.max(1, c.hp - amount)
		Combat.refresh(c)
	end
end

function Combat.tick(now: number, dt: number)
	burnFuses(now)
	runPours(now)
	for _, c in Combat.all do
		if not c.alive then
			if now >= c.respawnAt and c.kind ~= "boss" then
				Combat.respawn(c, now)
			end
			continue
		end
		local changed = false
		if c.aura and now >= c.auraUntil then
			c.aura = nil
			c.auraSource = nil
			changed = true
		end
		if now < c.burnUntil and now >= c.nextBurnTick then
			c.nextBurnTick = now + CC.BurningTick
			local src = c.burnSource
			if src and Combat.all[src] then
				Combat.damage(c, CC.BurningDamage, src, now, nil, { name = "Slow burn", incoming = "Fire" })
			end
		end
		local arena = c.arena
		local p = Combat.pos(c)
		if c.kind == "player" and p and p.Y < World.SeaLevel + 3 then
			Combat.splash(c, now)
			continue
		end
		if arena and p and now >= c.nextHazardTick then
			c.nextHazardTick = now + 1
			local tile = World.tileAt(arena, p)
			if tile and p.Y < arena.origin.Y + 6 then
				if tile.surface == "Burning" then
					hazardDamage(c, tile, CC.BurningDamage, now)
				elseif tile.surface == "Miasma" then
					hazardDamage(c, tile, CC.MiasmaDamage, now)
				end
			end
		end
		c.speed = Combat.speedOf(c, now)
		local hum = c.humanoid
		if hum and hum.Parent and math.abs(hum.WalkSpeed - c.speed) > 0.1 then
			hum.WalkSpeed = c.speed
			hum.JumpPower = if c.speed <= 0 then 0 else 50
		end
		if changed then
			Combat.refresh(c)
		end
	end
	for _, arena in World.arenas do
		for _, row in arena.tiles do
			for _, t in row do
				if now >= t.revertAt then
					World.setSurface(t, t.base, now, nil)
				end
			end
		end
		for _, prop in arena.props do
			if not prop.alive and now >= prop.respawnAt then
				World.restoreProp(arena, prop)
			end
		end
	end
	for i = #Combat.hazards, 1, -1 do
		local h = Combat.hazards[i]
		if now >= h.untilT then
			h.part:Destroy()
			table.remove(Combat.hazards, i)
		else
			hazardTick(h, now, dt)
		end
	end
	for i = #Combat.orbs, 1, -1 do
		local orb = Combat.orbs[i]
		local taken = false
		if now < orb.untilT then
			for _, c in Combat.all do
				if c.alive and c.kind == "player" and c.arena == orb.arena then
					local p = Combat.pos(c)
					if p and flat(p - orb.part.Position).Magnitude <= 6 then
						c.unbanked += orb.value
						Combat.refresh(c)
						Combat.hooks.onOrb(c, orb.value)
						taken = true
						break
					end
				end
			end
		end
		if taken or now >= orb.untilT then
			orb.part:Destroy()
			table.remove(Combat.orbs, i)
		end
	end
end

return Combat
