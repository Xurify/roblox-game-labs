--!strict
-- Turns a blueprint into a physical assembly plan: one node per part, each joined to its
-- parent by a weld, spring or rope. BFS from the grip in fixed neighbour order, so the
-- plan is deterministic. Returns nil + reason when the structure cannot be built.
-- Budget is deliberately NOT checked here: the validator owns budgets.

export type Node = {
	index: number,
	part: string,
	x: number,
	y: number,
	parent: number?,
	joint: "root" | "weld" | "spring" | "rope",
	offset: { number },
}
export type Plan = { nodes: { Node }, mass: number, length: number }

local Assembler = {}

local DIRS = { { 0, -1 }, { -1, 0 }, { 1, 0 }, { 0, 1 } }

function Assembler.plan(bp: any, cfg: any): (Plan?, string?)
	local g = cfg.Grid
	if type(bp) ~= "table" or type(bp.parts) ~= "table" or #bp.parts == 0 then
		return nil, "empty"
	end
	if #bp.parts > g.MaxParts then
		return nil, "too many parts"
	end
	local grid: { [number]: { [number]: number } } = {}
	for i, pl in bp.parts do
		local x, y = pl.x, pl.y
		if type(x) ~= "number" or type(y) ~= "number" or x % 1 ~= 0 or y % 1 ~= 0 then
			return nil, "bad cell"
		end
		if x < g.MinX or x > g.MaxX or y < g.MinY or y > g.MaxY then
			return nil, "out of grid"
		end
		if cfg.Parts[pl.p] == nil then
			return nil, "unknown part"
		end
		grid[x] = grid[x] or {}
		if grid[x][y] then
			return nil, "overlap"
		end
		grid[x][y] = i
	end
	local rootIndex = grid[0] and grid[0][0]
	if rootIndex == nil or bp.parts[rootIndex].p ~= "handle" then
		return nil, "no grip"
	end
	local nodes: { Node } = {}
	local visited: { [number]: boolean } = { [rootIndex] = true }
	local queue: { { number } } = { { rootIndex, 0 } }
	local head = 1
	local mass, length = 0, 0
	while head <= #queue do
		local item = queue[head]
		head += 1
		local i, parentNode = item[1], item[2]
		local pl = bp.parts[i]
		local joint: "root" | "weld" | "spring" | "rope" = "root"
		if parentNode > 0 then
			local pp = nodes[parentNode].part
			joint = if pp == "spring" then "spring" elseif pp == "chain" then "rope" else "weld"
		end
		local node: Node = {
			index = i,
			part = pl.p,
			x = pl.x,
			y = pl.y,
			parent = if parentNode > 0 then parentNode else nil,
			joint = joint,
			offset = { pl.x * g.Cell, pl.y * g.Cell, 0 },
		}
		table.insert(nodes, node)
		mass += cfg.Parts[pl.p].mass
		length = math.max(length, (pl.y + 1) * g.Cell)
		for _, d in DIRS do
			local col = grid[pl.x + d[1]]
			local j = col and col[pl.y + d[2]]
			if j and not visited[j] then
				visited[j] = true
				table.insert(queue, { j, #nodes })
			end
		end
	end
	if #nodes ~= #bp.parts then
		return nil, "disconnected"
	end
	return { nodes = nodes, mass = mass, length = length }, nil
end

return Assembler
