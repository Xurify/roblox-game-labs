--!strict
-- Blueprint rules for the builder: placement, mirror mode, removal safety,
-- CPU budget and whole-mech validation. Pure: no Roblox globals.

export type Block = { x: number, y: number, z: number, id: string, mut: string?, paint: string? }
export type Blueprint = { name: string, blocks: { Block } }

export type Def = { kind: string, cpu: number, mass: number, hp: number, thrust: number?, rank: number, gate: string? }
export type MutDef = { fireRate: number, dmg: number, mass: number, hp: number }

export type Bounds = { x: number, yMin: number, yMax: number, z: number }

export type Ctx = {
	getDef: (string) -> Def?,
	cpuCap: number,
	bounds: Bounds,
	maxBlocks: number,
	isUnlocked: (string) -> boolean,
	-- how many unplaced mutated items of (id, mut) the owner holds
	mutAvailable: (string, string) -> number,
}

local Blueprint = {}

local function key(x: number, y: number, z: number): string
	-- "+ 0" turns -0 (from mirroring x = 0) into 0 so both spell the same key.
	return (x + 0) .. "," .. (y + 0) .. "," .. (z + 0)
end

function Blueprint.index(bp: Blueprint): { [string]: number }
	local idx: { [string]: number } = {}
	for i, b in bp.blocks do
		idx[key(b.x, b.y, b.z)] = i
	end
	return idx
end

function Blueprint.at(bp: Blueprint, x: number, y: number, z: number): (Block?, number?)
	for i, b in bp.blocks do
		if b.x == x and b.y == y and b.z == z then
			return b, i
		end
	end
	return nil, nil
end

function Blueprint.cpu(bp: Blueprint, getDef: (string) -> Def?): number
	local total = 0
	for _, b in bp.blocks do
		local d = getDef(b.id)
		if d then
			total += d.cpu
		end
	end
	return total
end

function Blueprint.clone(bp: Blueprint): Blueprint
	local blocks: { Block } = {}
	for i, b in bp.blocks do
		blocks[i] = { x = b.x, y = b.y, z = b.z, id = b.id, mut = b.mut, paint = b.paint }
	end
	return { name = bp.name, blocks = blocks }
end

local DIRS = { { 1, 0, 0 }, { -1, 0, 0 }, { 0, 1, 0 }, { 0, -1, 0 }, { 0, 0, 1 }, { 0, 0, -1 } }

local function connectedCount(bp: Blueprint, skipIndex: number?): (number, number)
	local idx = Blueprint.index(bp)
	local root: number? = nil
	for i, b in bp.blocks do
		if b.id == "cockpit" and i ~= skipIndex then
			root = i
			break
		end
	end
	local total = #bp.blocks - (if skipIndex then 1 else 0)
	if root == nil then
		return 0, total
	end
	local seen: { [number]: boolean } = { [root] = true }
	local queue = { root }
	local head = 1
	while head <= #queue do
		local b = bp.blocks[queue[head]]
		head += 1
		for _, d in DIRS do
			local j = idx[key(b.x + d[1], b.y + d[2], b.z + d[3])]
			if j and j ~= skipIndex and not seen[j] then
				seen[j] = true
				table.insert(queue, j)
			end
		end
	end
	return #queue, total
end

function Blueprint.inBounds(bounds: Bounds, x: number, y: number, z: number): boolean
	return math.abs(x) <= bounds.x and y >= bounds.yMin and y <= bounds.yMax and math.abs(z) <= bounds.z
end

function Blueprint.canPlace(
	bp: Blueprint,
	ctx: Ctx,
	x: number,
	y: number,
	z: number,
	id: string,
	mut: string?
): (boolean, string)
	local def = ctx.getDef(id)
	if def == nil then
		return false, "Unknown block"
	end
	if not ctx.isUnlocked(id) then
		return false, "Locked"
	end
	if id == "cockpit" then
		return false, "Only one Pilot Core"
	end
	if not Blueprint.inBounds(ctx.bounds, x, y, z) then
		return false, "Outside the build grid"
	end
	if #bp.blocks >= ctx.maxBlocks then
		return false, "Block limit reached"
	end
	local idx = Blueprint.index(bp)
	if idx[key(x, y, z)] then
		return false, "Cell occupied"
	end
	local touching = false
	for _, d in DIRS do
		if idx[key(x + d[1], y + d[2], z + d[3])] then
			touching = true
			break
		end
	end
	if not touching then
		return false, "Must touch your mech"
	end
	if Blueprint.cpu(bp, ctx.getDef) + def.cpu > ctx.cpuCap then
		return false, "Over CPU budget"
	end
	if mut ~= nil and ctx.mutAvailable(id, mut) <= 0 then
		return false, "No mutated part left"
	end
	return true, "ok"
end

-- Places a block and, in mirror mode, its twin across x = 0 (when valid).
function Blueprint.place(
	bp: Blueprint,
	ctx: Ctx,
	x: number,
	y: number,
	z: number,
	id: string,
	mut: string?,
	paint: string?,
	mirror: boolean
): (number, string)
	local ok, why = Blueprint.canPlace(bp, ctx, x, y, z, id, mut)
	if not ok then
		return 0, why
	end
	table.insert(bp.blocks, { x = x, y = y, z = z, id = id, mut = mut, paint = paint })
	local placed = 1
	if mirror and x ~= 0 then
		local ok2 = Blueprint.canPlace(bp, ctx, -x, y, z, id, mut)
		if ok2 then
			table.insert(bp.blocks, { x = -x, y = y, z = z, id = id, mut = mut, paint = paint })
			placed += 1
		end
	end
	return placed, "ok"
end

function Blueprint.canRemove(bp: Blueprint, x: number, y: number, z: number): (boolean, string)
	local b, i = Blueprint.at(bp, x, y, z)
	if b == nil or i == nil then
		return false, "Nothing there"
	end
	if b.id == "cockpit" then
		return false, "The Pilot Core stays"
	end
	local reached, total = connectedCount(bp, i)
	if reached < total then
		return false, `Would disconnect {total - reached} block(s)`
	end
	return true, "ok"
end

-- Removes a block (and its mirror twin when that is also safe). Returns removed blocks.
function Blueprint.remove(bp: Blueprint, x: number, y: number, z: number, mirror: boolean): ({ Block }, string)
	local ok, why = Blueprint.canRemove(bp, x, y, z)
	if not ok then
		return {}, why
	end
	local removed = {}
	local _, i = Blueprint.at(bp, x, y, z)
	if i then
		table.insert(removed, table.remove(bp.blocks, i) :: Block)
	end
	if mirror and x ~= 0 then
		local ok2 = Blueprint.canRemove(bp, -x, y, z)
		if ok2 then
			local _, j = Blueprint.at(bp, -x, y, z)
			if j then
				table.insert(removed, table.remove(bp.blocks, j) :: Block)
			end
		end
	end
	return removed, "ok"
end

function Blueprint.paint(bp: Blueprint, x: number, y: number, z: number, paint: string, mirror: boolean): number
	local n = 0
	for _, b in bp.blocks do
		if b.y == y and b.z == z and (b.x == x or (mirror and b.x == -x)) then
			b.paint = paint
			n += 1
		end
	end
	return n
end

export type Report = {
	ok: boolean,
	reason: string,
	cpu: number,
	weapons: number,
	propulsion: number,
	cockpits: number,
	connected: number,
	total: number,
}

function Blueprint.validate(bp: Blueprint, ctx: Ctx): Report
	local cpu = Blueprint.cpu(bp, ctx.getDef)
	local weapons, propulsion, cockpits = 0, 0, 0
	local seen: { [string]: boolean } = {}
	local duplicate = false
	local outside = false
	for _, b in bp.blocks do
		local d = ctx.getDef(b.id)
		local k = key(b.x, b.y, b.z)
		if seen[k] then
			duplicate = true
		end
		seen[k] = true
		if not Blueprint.inBounds(ctx.bounds, b.x, b.y, b.z) then
			outside = true
		end
		if d then
			if d.kind == "weapon" then
				weapons += 1
			elseif d.kind == "wheel" or d.kind == "hover" or d.kind == "leg" then
				propulsion += 1
			elseif d.kind == "cockpit" then
				cockpits += 1
			end
		end
	end
	local connected, total = connectedCount(bp, nil)
	local report: Report = {
		ok = true,
		reason = "ok",
		cpu = cpu,
		weapons = weapons,
		propulsion = propulsion,
		cockpits = cockpits,
		connected = connected,
		total = total,
	}
	local function fail(reason: string)
		if report.ok then
			report.ok = false
			report.reason = reason
		end
	end
	if cockpits ~= 1 then
		fail("Needs exactly one Pilot Core")
	end
	if duplicate then
		fail("Two blocks share a cell")
	end
	if outside then
		fail("Block outside the grid")
	end
	if connected < total then
		fail("Loose blocks")
	end
	if cpu > ctx.cpuCap then
		fail("Over CPU budget")
	end
	if weapons == 0 then
		fail("Add a weapon")
	end
	if propulsion == 0 then
		fail("Add wheels, pads or legs")
	end
	if total > ctx.maxBlocks then
		fail("Too many blocks")
	end
	return report
end

export type Op = { x: number, y: number, z: number, id: string, mut: string?, swap: boolean }

-- One-step refit on a copy: adds a part, or swaps the one in that cell. Nil when the result is illegal.
function Blueprint.refit(bp: Blueprint, ctx: Ctx, op: Op): Blueprint?
	local out = Blueprint.clone(bp)
	local paint: string? = nil
	if op.swap then
		local old, i = Blueprint.at(out, op.x, op.y, op.z)
		if old == nil or i == nil or old.id == "cockpit" then
			return nil
		end
		paint = old.paint
		table.remove(out.blocks, i)
	end
	local placed = Blueprint.place(out, ctx, op.x, op.y, op.z, op.id, op.mut, paint, false)
	if placed ~= 1 or not Blueprint.validate(out, ctx).ok then
		return nil
	end
	return out
end

-- Compact save format: "id:x:y:z:mut:paint;..."
function Blueprint.encode(bp: Blueprint): string
	local parts = table.create(#bp.blocks)
	for i, b in bp.blocks do
		parts[i] = `{b.id}:{b.x}:{b.y}:{b.z}:{b.mut or ""}:{b.paint or ""}`
	end
	return table.concat(parts, ";")
end

function Blueprint.decode(name: string, s: string): Blueprint
	local blocks: { Block } = {}
	for entry in string.gmatch(s, "[^;]+") do
		local id, sx, sy, sz, mut, paint =
			string.match(entry, "^([%w_]+):(%-?%d+):(%-?%d+):(%-?%d+):([%w_]*):([%w_]*)$")
		if id and sx and sy and sz then
			table.insert(blocks, {
				id = id,
				x = tonumber(sx) or 0,
				y = tonumber(sy) or 0,
				z = tonumber(sz) or 0,
				mut = if mut and mut ~= "" then mut else nil,
				paint = if paint and paint ~= "" then paint else nil,
			})
		end
	end
	return { name = name, blocks = blocks }
end

-- Mirror symmetry score in [0, 1]: share of blocks whose x-twin has the same id.
function Blueprint.symmetry(bp: Blueprint): number
	if #bp.blocks == 0 then
		return 1
	end
	local idx = Blueprint.index(bp)
	local matched = 0
	for _, b in bp.blocks do
		local j = idx[key(-b.x, b.y, b.z)]
		if j and bp.blocks[j].id == b.id then
			matched += 1
		end
	end
	return matched / #bp.blocks
end

return Blueprint
