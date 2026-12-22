--!strict
-- A whole fight between two blueprints without an arena: every gun fires at its real rate and
-- damage into the other machine's real connection graph, so limbs come off where they would in play.
-- Same blueprints and same rng give the same fight. Pure: no Roblox globals.

export type Block = { x: number, y: number, z: number, id: string, mut: string?, paint: string? }
export type Wound = { x: number, y: number, z: number, dmg: number, lost: number? }
export type Gun = { dmg: number, cooldown: number }
export type Side = { wounds: { Wound }, last: { x: number, y: number, z: number }?, left: number }
export type Result = { won: boolean, draw: boolean, secs: number, a: Side, b: Side }

type Graph = { nodes: { [number]: any }, rootKey: number?, initialCount: number, stats: any }
export type Deps = {
	build: (blocks: { Block }) -> Graph,
	damage: (graph: Graph, key: number, amount: number) -> (boolean, { number }),
	near: (graph: Graph, key: number, radius: number) -> { number },
	unkey: (key: number) -> (number, number, number),
	isDead: (graph: Graph) -> boolean,
	gun: (id: string, mut: string?) -> Gun?,
}

type Body = {
	graph: Graph,
	hits: { [number]: number },
	lost: { [number]: number },
	losses: number,
	last: number?,
	ready: { [number]: number },
	aim: number?,
	nextAim: number,
}

local Duel = {}

Duel.Accuracy = 0.5
Duel.Hold = 3.5 -- seconds a pilot keeps shooting at the same place
Duel.Limit = 150 -- the length of a real match
local STEP = 0.1

local function body(deps: Deps, blocks: { Block }): Body
	return {
		graph = deps.build(blocks),
		hits = {},
		lost = {},
		losses = 0,
		last = nil,
		ready = {},
		aim = nil,
		nextAim = 0,
	}
end

local function keysOf(g: Graph): { number }
	local keys = {}
	for k in g.nodes do
		table.insert(keys, k)
	end
	table.sort(keys)
	return keys
end

local function hit(deps: Deps, m: Body, key: number, amount: number)
	local n = m.graph.nodes[key]
	if n == nil then
		return
	end
	m.hits[key] = (m.hits[key] or 0) + math.min(amount, n.hp)
	m.last = key
	local broke, detached = deps.damage(m.graph, key, amount)
	if broke then
		m.losses += 1
		m.lost[key] = m.losses
		if m.graph.rootKey ~= nil then
			for _, k in detached do
				m.lost[k] = m.losses
			end
		end
	end
end

local function shoot(deps: Deps, me: Body, foe: Body, t: number, rng: () -> number): { { key: number, dmg: number } }
	local out = {}
	if me.aim == nil or foe.graph.nodes[me.aim :: number] == nil or t >= me.nextAim then
		local keys = keysOf(foe.graph)
		me.aim = keys[math.min(#keys, 1 + math.floor(rng() * #keys))]
		me.nextAim = t + Duel.Hold * (0.6 + rng() * 0.8)
	end
	for _, k in keysOf(me.graph) do
		local n = me.graph.nodes[k]
		local gun = if n.kind == "weapon" then deps.gun(n.id, n.mut) else nil
		if gun then
			if me.ready[k] == nil then
				me.ready[k] = rng() * gun.cooldown
			end
			if t >= me.ready[k] then
				me.ready[k] = t + gun.cooldown
				if me.aim and rng() < Duel.Accuracy then
					local around = deps.near(foe.graph, me.aim, 1)
					local at = if rng() < 0.55 or #around == 0
						then me.aim
						else around[math.min(#around, 1 + math.floor(rng() * #around))]
					table.insert(out, { key = at :: number, dmg = gun.dmg })
				end
			end
		end
	end
	return out
end

local function side(deps: Deps, m: Body): Side
	local wounds: { Wound } = {}
	local all: { [number]: boolean } = {}
	for k in m.hits do
		all[k] = true
	end
	for k in m.lost do
		all[k] = true
	end
	local keys = {}
	for k in all do
		table.insert(keys, k)
	end
	table.sort(keys)
	for _, k in keys do
		local x, y, z = deps.unkey(k)
		table.insert(wounds, { x = x, y = y, z = z, dmg = m.hits[k] or 0, lost = m.lost[k] })
	end
	local last = nil
	if m.last then
		local x, y, z = deps.unkey(m.last)
		last = { x = x, y = y, z = z }
	end
	local dead = deps.isDead(m.graph)
	return {
		wounds = wounds,
		last = last,
		left = if dead then 0 else m.graph.stats.count / math.max(1, m.graph.initialCount),
	}
end

function Duel.run(a: { Block }, b: { Block }, rng: () -> number, deps: Deps): Result
	local me, foe = body(deps, a), body(deps, b)
	local t = 0
	while t < Duel.Limit and not deps.isDead(me.graph) and not deps.isDead(foe.graph) do
		-- Both fire before either is hurt, so nobody wins by being listed first.
		local mine = shoot(deps, me, foe, t, rng)
		local theirs = shoot(deps, foe, me, t, rng)
		for _, s in mine do
			hit(deps, foe, s.key, s.dmg)
		end
		for _, s in theirs do
			hit(deps, me, s.key, s.dmg)
		end
		t += STEP
	end
	local sa, sb = side(deps, me), side(deps, foe)
	return {
		won = sa.left > sb.left,
		draw = sa.left == sb.left,
		secs = math.floor(t + 0.5),
		a = sa,
		b = sb,
	}
end

return Duel
