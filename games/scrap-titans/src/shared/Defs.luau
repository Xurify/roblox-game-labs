--!strict
-- Roblox-side lookups over Config shared by server and client.
local Config = require(script.Parent.Config)

export type BlockDef = Config.BlockDef
export type MutWeight = { id: string, weight: number }

local Defs = {}

function Defs.get(id: string): BlockDef?
	return Config.Blocks[id]
end

function Defs.cpuOf(id: string): number
	local d = Config.Blocks[id]
	return if d then d.cpu else 999
end

-- Node stats for MechGraph, with the mutation applied.
function Defs.node(id: string, mut: string?): { kind: string, mass: number, hp: number, cpu: number, thrust: number }
	local d = Config.Blocks[id]
	if d == nil then
		return { kind = "frame", mass = 1, hp = 1, cpu = 0, thrust = 0 }
	end
	local m = if mut then Config.Mutations[mut] else nil
	return {
		kind = d.kind,
		mass = d.mass * (if m then m.mass else 1),
		hp = d.hp * (if m then m.hp else 1),
		cpu = d.cpu,
		thrust = d.thrust or 0,
	}
end

function Defs.mutKey(id: string, mut: string): string
	return id .. "|" .. mut
end

function Defs.splitMutKey(k: string): (string, string)
	local a, b = string.match(k, "^([%w_]+)|([%w_]+)$")
	return a or k, b or ""
end

-- Sorted mutation weights for Loot.
function Defs.mutWeights(): { MutWeight }
	local list: { MutWeight } = {}
	for id, m in Config.Mutations do
		table.insert(list, { id = id, weight = m.weight })
	end
	table.sort(list, function(a: MutWeight, b: MutWeight): boolean
		return a.weight > b.weight
	end)
	return list
end

function Defs.mutIds(): { string }
	local ids = {}
	for _, m in Defs.mutWeights() do
		table.insert(ids, m.id)
	end
	return ids
end

function Defs.color(t: { number }): Color3
	return Color3.fromRGB(t[1], t[2], t[3])
end

function Defs.material(name: string): Enum.Material
	local ok, mat = pcall(function()
		return (Enum.Material :: any)[name]
	end)
	if ok and typeof(mat) == "EnumItem" then
		return mat :: any
	end
	return Enum.Material.Metal
end

local paintById: { [string]: { id: string, label: string, color: { number }, material: string, free: boolean } } = {}
for _, p in Config.Paints do
	paintById[p.id] = p
end

function Defs.paint(id: string): { id: string, label: string, color: { number }, material: string, free: boolean }?
	return paintById[id]
end

-- Final look of a block: mutation beats paint beats the block's own color.
function Defs.look(id: string, mut: string?, paint: string?): (Color3, Enum.Material)
	local d = Config.Blocks[id]
	local color = if d then Defs.color(d.color) else Color3.new(1, 0, 1)
	local material = if d then Defs.material(d.material) else Enum.Material.Metal
	local p = if paint then paintById[paint] else nil
	if p and p.id ~= "stock" and d and d.kind ~= "weapon" and d.kind ~= "cockpit" and d.kind ~= "logic" then
		color = Defs.color(p.color)
		if p.material ~= "" then
			material = Defs.material(p.material)
		end
	end
	local m = if mut then Config.Mutations[mut] else nil
	if m then
		color = Defs.color(m.color)
		material = Defs.material(m.material)
	end
	return color, material
end

return Defs
