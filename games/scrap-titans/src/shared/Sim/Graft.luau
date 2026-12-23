--!strict
-- What a climbing robot wears. Five sockets, one part in each, and the list of blocks that makes.
-- A part is a small record, never a pile of leftover blocks, so a torn arm is always a whole arm.
-- Pure: no Roblox globals. Forward is -Z, up is +Y, the pilot core sits at (0, 2, 0).

export type Part = {
	gun: string,
	paint: string, -- "" is your own yellow
	big: number, -- drawn and built this many times the size of the robot that wears it
	size: number, -- metres it adds to your height
	rung: number, -- which foe it came from; 0 is the arm you start with
	power: number, -- damage multiplier of its gun
}
export type Worn = { [string]: Part }
export type Block = {
	x: number,
	y: number,
	z: number,
	id: string,
	mut: string?,
	paint: string?,
	big: number?,
	px: number?, -- where it really sits, in cells, when a big part pushes it off the grid
	py: number?,
	pz: number?,
	limb: string?, -- the socket this block hangs on
	joint: boolean?, -- the block that holds that socket
	power: number?,
}

local Graft = {}

-- The order empty sockets fill up in.
Graft.Sockets = { "armR", "armL", "shoulderR", "shoulderL", "back" }

function Graft.isSocket(s: string): boolean
	return table.find(Graft.Sockets, s) ~= nil
end

function Graft.copy(worn: Worn): Worn
	local out: Worn = {}
	for s, p in worn do
		out[s] = table.clone(p)
	end
	return out
end

-- Where the next part goes: the first empty socket, else over the smallest part you wear.
function Graft.socketFor(worn: Worn): string
	for _, s in Graft.Sockets do
		if worn[s] == nil then
			return s
		end
	end
	local best, least = Graft.Sockets[1], math.huge
	for _, s in Graft.Sockets do
		local p = worn[s]
		if p and p.size < least then
			best, least = s, p.size
		end
	end
	return best
end

-- Bolts a part on. Returns the new set, the socket it went to and what it pushed off.
function Graft.bolt(worn: Worn, part: Part): (Worn, string, Part?)
	local out = Graft.copy(worn)
	local s = Graft.socketFor(worn)
	local old = out[s]
	out[s] = table.clone(part)
	return out, s, old
end

function Graft.lose(worn: Worn, socket: string): Worn
	local out = Graft.copy(worn)
	out[socket] = nil
	return out
end

function Graft.bonus(worn: Worn): number
	local n = 0
	for _, p in worn do
		n += p.size
	end
	return n
end

function Graft.count(worn: Worn): number
	local n = 0
	for _ in worn do
		n += 1
	end
	return n
end

-- Real position of a block in cells.
function Graft.at(b: Block): (number, number, number)
	return b.px or b.x, b.py or b.y, b.pz or b.z
end

type Piece = { x: number, y: number, z: number, id: string }

-- The blocks of one part on one socket. x counts outwards and is mirrored for the left side.
local ARM: { Piece } = {
	{ x = 3, y = 2, z = 0, id = "frame" },
	{ x = 3, y = 1, z = 0, id = "frame" },
	{ x = 3, y = 1, z = -1, id = "gun" },
}
local TWIN: Piece = { x = 3, y = 2, z = -1, id = "gun" }

function Graft.part(socket: string, part: Part): { Block }
	local side = if socket == "armL" or socket == "shoulderL" then -1 else 1
	local paint: string? = if part.paint == "" then nil else part.paint
	local out: { Block } = {}
	local function add(x: number, y: number, z: number, id: string, px: number, py: number, pz: number, big: number?)
		local gun = id == "gun"
		table.insert(out, {
			x = x * side,
			y = y,
			z = z,
			id = if gun then part.gun else id,
			paint = paint,
			big = big or part.big,
			px = px * side,
			py = py,
			pz = pz,
			limb = socket,
			power = if gun then part.power else nil,
		})
	end
	local function joint(x: number, y: number, z: number, px: number?)
		table.insert(out, { x = x, y = y, z = z, id = "frame", paint = "hazard", limb = socket, joint = true, px = px })
	end
	local b = part.big
	if socket == "armR" or socket == "armL" then
		joint(2 * side, 2, 0)
		-- Grown around the shoulder joint, so a big arm hangs from the same bolt.
		local function hang(p: Piece)
			add(p.x, p.y, p.z, p.id, 2 + (p.x - 2) * (0.35 + 0.65 * b), 2 + (p.y - 2) * b, p.z * b)
		end
		for _, p in ARM do
			hang(p)
		end
		if part.gun == "blaster" and part.rung > 0 then
			hang(TWIN)
		end
	elseif socket == "back" then
		-- The pack hangs low and the gun stands high, so the pilot between them stays in view from behind.
		joint(0, 2, 1)
		add(0, 2, 2, "frame", 0, 1.9, 1.7, math.min(b, 1.1))
		add(0, 3, 2, "gun", 0, 3.9 + 0.55 * b, 0.9)
		if part.gun == "blaster" and part.rung > 0 then
			add(0, 4, 2, "gun", 0, 3.9 + 1.4 * b, 0.9)
		end
	else
		-- Far enough out to leave room for the cockpit.
		joint(1 * side, 3, 0, 1.5 * side)
		add(1, 4, 0, "gun", 1.7 + 0.4 * b, 3.15 + 0.5 * b, -0.2 * b)
		add(1, 4, 1, "frame", 1.7 + 0.4 * b, 3.1 + 0.45 * b, 0.75 * b, math.min(b, 1.1))
		if part.gun == "blaster" and part.rung > 0 then
			add(1, 5, 0, "gun", 1.7 + 0.4 * b, 3.15 + 1.35 * b, -0.2 * b)
		end
	end
	return out
end

-- The chest plate each socket brings along, so the body turns into a patchwork too.
local PLATE: { [string]: { number } } = {
	armR = { 1, 2, -1 },
	armL = { -1, 2, -1 },
	shoulderR = { 1, 1, -1 },
	shoulderL = { -1, 1, -1 },
	back = { 0, 1, -1 },
}

-- The bare robot everyone starts from: a body and two legs, no arms. A garage can hand over another list,
-- as long as the shoulder joints at x = +-2 and the column above x = +-1 stay free.
Graft.Body = {
	{ x = 0, y = 2, z = 0, id = "cockpit" },
	{ x = 0, y = 1, z = 0, id = "frame" },
	{ x = 0, y = 0, z = 0, id = "frame" },
	{ x = 1, y = 0, z = 0, id = "leg" },
	{ x = -1, y = 0, z = 0, id = "leg" },
	{ x = 1, y = 1, z = 0, id = "frame" },
	{ x = -1, y = 1, z = 0, id = "frame" },
	{ x = 1, y = 2, z = 0, id = "frame" },
	{ x = -1, y = 2, z = 0, id = "frame" },
	{ x = 0, y = 2, z = -1, id = "frame" },
} :: { Block }

-- The whole robot. `paint` is the body colour ("" is your own yellow).
function Graft.blocks(worn: Worn, paint: string, body: { Block }?): { Block }
	local coat: string? = if paint == "" then nil else paint
	local out: { Block } = {}
	for _, b in body or Graft.Body do
		local c = table.clone(b)
		c.paint = c.paint or coat
		table.insert(out, c)
	end
	for _, s in Graft.Sockets do
		local p = worn[s]
		if p then
			for _, b in Graft.part(s, p) do
				table.insert(out, b)
			end
			local at = PLATE[s]
			if p.rung > 0 then
				table.insert(
					out,
					{ x = at[1], y = at[2], z = at[3], id = "plate", paint = if p.paint == "" then nil else p.paint }
				)
			end
		end
	end
	return out
end

-- Plain table for a save or a message, and back. Anything that is not a part comes back as nil.
function Graft.read(raw: any): Part?
	if type(raw) ~= "table" then
		return nil
	end
	local ok = type(raw.gun) == "string"
		and type(raw.paint) == "string"
		and type(raw.big) == "number"
		and type(raw.size) == "number"
		and type(raw.rung) == "number"
		and type(raw.power) == "number"
	if not ok then
		return nil
	end
	return {
		gun = raw.gun,
		paint = raw.paint,
		big = math.clamp(raw.big, 0.6, 2.4),
		size = math.clamp(raw.size, 0, 12),
		rung = math.clamp(math.floor(raw.rung), 0, 5),
		power = math.clamp(raw.power, 0.1, 6),
	}
end

return Graft
