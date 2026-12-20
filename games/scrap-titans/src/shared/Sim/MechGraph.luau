--!strict
-- Block-connectivity graph for mechs and the Colossus. Pure: no Roblox globals.
-- Cells are packed into one integer key. Removing a block runs one BFS from the
-- root (Pilot Core) and returns exactly the blocks that lost their path to it,
-- then recomputes mass, center of mass, CPU, thrust and weapon lists.

export type BlueprintBlock = { x: number, y: number, z: number, id: string, mut: string?, paint: string? }

export type NodeDef = {
	kind: string,
	mass: number,
	hp: number,
	cpu: number,
	thrust: number,
}

export type Node = {
	key: number,
	x: number,
	y: number,
	z: number,
	id: string,
	mut: string?,
	kind: string,
	mass: number,
	hp: number,
	maxHp: number,
	cpu: number,
	thrust: number,
}

export type Stats = {
	count: number,
	mass: number,
	comX: number,
	comY: number,
	comZ: number,
	cpu: number,
	hp: number,
	maxHp: number,
	thrust: number,
	propulsion: number,
	wheels: number,
	hovers: number,
	legs: number,
	boosters: number,
	weapons: { number },
	logic: { number },
	driveKind: string,
}

export type Graph = {
	nodes: { [number]: Node },
	rootKey: number?,
	initialCount: number,
	stats: Stats,
}

local OFFSET = 64
local SPAN = 128
local SPAN2 = SPAN * SPAN
local NEIGHBORS = { 1, -1, SPAN, -SPAN, SPAN2, -SPAN2 }

local MechGraph = {}

function MechGraph.key(x: number, y: number, z: number): number
	return (x + OFFSET) * SPAN2 + (y + OFFSET) * SPAN + (z + OFFSET)
end

function MechGraph.unkey(k: number): (number, number, number)
	local z = k % SPAN
	local y = (k // SPAN) % SPAN
	local x = k // SPAN2
	return x - OFFSET, y - OFFSET, z - OFFSET
end

local function emptyStats(): Stats
	return {
		count = 0,
		mass = 0,
		comX = 0,
		comY = 0,
		comZ = 0,
		cpu = 0,
		hp = 0,
		maxHp = 0,
		thrust = 0,
		propulsion = 0,
		wheels = 0,
		hovers = 0,
		legs = 0,
		boosters = 0,
		weapons = {},
		logic = {},
		driveKind = "none",
	}
end

function MechGraph.computeStats(graph: Graph): Stats
	local s = emptyStats()
	local mx, my, mz = 0, 0, 0
	for key, n in graph.nodes do
		s.count += 1
		s.mass += n.mass
		mx += n.x * n.mass
		my += n.y * n.mass
		mz += n.z * n.mass
		s.cpu += n.cpu
		s.hp += n.hp
		s.maxHp += n.maxHp
		local kind = n.kind
		if kind == "wheel" then
			s.wheels += 1
			s.propulsion += 1
			s.thrust += n.thrust
		elseif kind == "hover" then
			s.hovers += 1
			s.propulsion += 1
			s.thrust += n.thrust
		elseif kind == "leg" then
			s.legs += 1
			s.propulsion += 1
			s.thrust += n.thrust
		elseif kind == "booster" then
			s.boosters += 1
		elseif kind == "weapon" or kind == "cannon" then
			table.insert(s.weapons, key)
		elseif kind == "logic" then
			table.insert(s.logic, key)
		end
	end
	if s.mass > 0 then
		s.comX, s.comY, s.comZ = mx / s.mass, my / s.mass, mz / s.mass
	end
	if s.propulsion == 0 then
		s.driveKind = "none"
	elseif s.legs >= s.hovers and s.legs >= s.wheels then
		s.driveKind = "leg"
	elseif s.hovers >= s.wheels then
		s.driveKind = "hover"
	else
		s.driveKind = "wheel"
	end
	table.sort(s.weapons)
	table.sort(s.logic)
	return s
end

-- lookup(id, mut) resolves a block's physical numbers (mutations already applied).
function MechGraph.build(blocks: { BlueprintBlock }, lookup: (string, string?) -> NodeDef): Graph
	local nodes: { [number]: Node } = {}
	local rootKey: number? = nil
	local count = 0
	for _, b in blocks do
		local def = lookup(b.id, b.mut)
		local k = MechGraph.key(b.x, b.y, b.z)
		if nodes[k] == nil then
			count += 1
			nodes[k] = {
				key = k,
				x = b.x,
				y = b.y,
				z = b.z,
				id = b.id,
				mut = b.mut,
				kind = def.kind,
				mass = def.mass,
				hp = def.hp,
				maxHp = def.hp,
				cpu = def.cpu,
				thrust = def.thrust,
			}
			if def.kind == "cockpit" and rootKey == nil then
				rootKey = k
			end
		end
	end
	local graph: Graph = { nodes = nodes, rootKey = rootKey, initialCount = count, stats = emptyStats() }
	graph.stats = MechGraph.computeStats(graph)
	return graph
end

-- Returns the set of keys reachable from `from` through face-adjacent blocks.
function MechGraph.reachable(graph: Graph, from: number): ({ [number]: boolean }, number)
	local nodes = graph.nodes
	local seen: { [number]: boolean } = {}
	if nodes[from] == nil then
		return seen, 0
	end
	local queue = { from }
	seen[from] = true
	local head, tail = 1, 1
	while head <= tail do
		local k = queue[head]
		head += 1
		for i = 1, 6 do
			local nk = k + NEIGHBORS[i]
			if not seen[nk] and nodes[nk] ~= nil then
				seen[nk] = true
				tail += 1
				queue[tail] = nk
			end
		end
	end
	return seen, tail
end

-- Removes one block. Returns the keys of every other block that detached
-- because it no longer connects to the root. Those are removed from the graph.
function MechGraph.remove(graph: Graph, key: number): { number }
	local nodes = graph.nodes
	local detached: { number } = {}
	if nodes[key] == nil then
		return detached
	end
	nodes[key] = nil
	local root = graph.rootKey
	if root == key then
		graph.rootKey = nil
		root = nil
	end
	if root == nil then
		for k in nodes do
			table.insert(detached, k)
		end
	else
		-- Fast path: if no neighbor exists, nothing can detach.
		local hasNeighbor = false
		for i = 1, 6 do
			if nodes[key + NEIGHBORS[i]] ~= nil then
				hasNeighbor = true
				break
			end
		end
		if hasNeighbor then
			local seen, reached = MechGraph.reachable(graph, root)
			local total = 0
			for _ in nodes do
				total += 1
			end
			if reached < total then
				for k in nodes do
					if not seen[k] then
						table.insert(detached, k)
					end
				end
			end
		end
	end
	for _, k in detached do
		nodes[k] = nil
	end
	table.sort(detached)
	graph.stats = MechGraph.computeStats(graph)
	return detached
end

-- Applies damage. Returns whether the block broke and which blocks detached.
function MechGraph.damage(graph: Graph, key: number, amount: number): (boolean, { number })
	local n = graph.nodes[key]
	if n == nil or amount <= 0 then
		return false, {}
	end
	n.hp -= amount
	if n.hp > 0 then
		graph.stats.hp -= amount
		return false, {}
	end
	return true, MechGraph.remove(graph, key)
end

-- Splits a set of detached keys into face-connected chunks (each flies as one body).
function MechGraph.chunks(keys: { number }): { { number } }
	local inSet: { [number]: boolean } = {}
	for _, k in keys do
		inSet[k] = true
	end
	local out: { { number } } = {}
	local seen: { [number]: boolean } = {}
	for _, start in keys do
		if not seen[start] then
			local chunk = { start }
			seen[start] = true
			local head = 1
			while head <= #chunk do
				local k = chunk[head]
				head += 1
				for i = 1, 6 do
					local nk = k + NEIGHBORS[i]
					if inSet[nk] and not seen[nk] then
						seen[nk] = true
						table.insert(chunk, nk)
					end
				end
			end
			table.insert(out, chunk)
		end
	end
	return out
end

-- Blocks within `radius` cells (Manhattan over the grid) of a center key.
function MechGraph.within(graph: Graph, center: number, radius: number): { number }
	local cx, cy, cz = MechGraph.unkey(center)
	local out = {}
	for k, n in graph.nodes do
		if math.abs(n.x - cx) + math.abs(n.y - cy) + math.abs(n.z - cz) <= radius then
			table.insert(out, k)
		end
	end
	table.sort(out)
	return out
end

function MechGraph.isDead(graph: Graph, deathFraction: number): boolean
	if graph.rootKey == nil then
		return true
	end
	return graph.stats.count < graph.initialCount * deathFraction
end

return MechGraph
