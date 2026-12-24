--!strict
-- The woodwork of the house: one casing for every door and window, one skirting, one rail, one cornice.
-- Every frame `f` here has its origin on the face of the wall: x runs along it, y is up, -z comes towards you.
--   Wood.casing(into, f, half, high, colour, opts)   round an opening `half` to each side of the origin
--       opts = { low = 2.6 (a window: a sill instead of feet), deep = 0.5 (how thick the wall is), bold = 1.5 (thicker, for
--                outside), left = false / right = false (no room for a post on that side; then reach = to the wall beside it) }
--   Wood.run(into, f, x0, x1, what, colour)          "skirt", "rail", "cornice" from x0 to x1
--   Wood.stain(mood)                                 the wood of this house
-- No two faces lie in one plane: feet and corner blocks stand out from the boards, boards butt against blocks. Two pieces
-- that cross must differ in depth. tests/planes.spec.luau looks at every part of the first houses.
local Make = require(script.Parent.Make)

local Wood = {}
local part = Make.part
local v3, cf = Vector3.new, CFrame.new
local Mat = Enum.Material

-- from the edge of the opening: the lining comes in this far, the casing leaves this much of it bare
Wood.LINING, Wood.BARE, Wood.WIDE = 0.2, 0.06, 0.66
Wood.OUTER = Wood.WIDE - Wood.LINING + Wood.BARE -- where the casing ends, outside the opening
local BLOCK = 0.8
local BOARD, STAND, CAP = 0.16, 0.28, 0.44 -- how far they come out of the wall

type Opts = {
	low: number?,
	deep: number?,
	bold: number?,
	left: boolean?,
	right: boolean?,
	reach: number?,
	sill: boolean?,
	odd: boolean?, -- a hair higher than the frames on the walls beside it, which it may touch in a corner
}

function Wood.stain(m: any): Color3
	return m.floor:Lerp(m.dark, 0.34)
end

-- a box given by its edges; z0 in the wall, z1 out of it
local function box(
	into: Instance,
	f: CFrame,
	x0: number,
	x1: number,
	y0: number,
	y1: number,
	z0: number,
	z1: number,
	c: Color3,
	mat: Enum.Material?
): Part
	return part(
		into,
		v3(x1 - x0, y1 - y0, z1 - z0),
		f * cf((x0 + x1) / 2, (y0 + y1) / 2, -(z0 + z1) / 2),
		c,
		mat or Mat.Wood
	)
end
Wood.box = box

local RUNS: { [string]: { { number } } } = {
	-- y0, y1, how far out
	skirt = { { 0, 0.8, 0.14 }, { 0.8, 0.94, 0.21 } },
	rail = { { 3.08, 3.2, 0.19 }, { 3.2, 3.34, 0.25 } },
	cornice = { { -0.74, -0.38, 0.28 }, { -0.38, 0, 0.62 } }, -- from the ceiling down
}
-- odd: walls 1 and 3 give way in the corners, so that nothing overlaps there. size = half the wall, T = its thickness
function Wood.run(
	into: Instance,
	f: CFrame,
	x0: number,
	x1: number,
	what: string,
	c: Color3,
	size: number,
	odd: boolean,
	T: number,
	mat: Enum.Material?
)
	for _, r in RUNS[what] do
		local e = size - (if odd then T + r[3] else T / 2)
		local a, b = math.max(x0, -e), math.min(x1, e)
		if b - a > 0.02 then
			box(into, f, a, b, r[1], r[2], -0.02, r[3], c, mat)
		end
	end
end

function Wood.casing(into: Instance, f: CFrame, half: number, high: number, c: Color3, opts: Opts?)
	local o: Opts = opts or {}
	local bold, deep = o.bold or 1, o.deep or 0.5
	local low = o.low
	local dark = c:Lerp(Color3.new(), 0.16)
	local inner = half - Wood.LINING -- the clear width
	local edge = inner + Wood.BARE
	local outer = edge + Wood.WIDE
	local mid = (edge + outer) / 2
	local top = high - Wood.LINING
	local boardTop = top + Wood.BARE + (if o.odd then 0.025 else 0)
	local foot = if low then low + (if o.odd then 0.165 else 0.14) else 0
	local board, stand, cap = BOARD * bold, STAND * bold, CAP * bold
	-- the lining of the opening. The head lies between the sides
	for s = -1, 1, 2 do
		local x0, x1 = if s < 0 then -half else inner, if s < 0 then -inner else half
		box(into, f, x0, x1, if low then low else 0, high, -deep, 0, dark)
	end
	box(into, f, -inner, inner, top, high, -deep, 0, dark)
	if low then
		box(into, f, -inner, inner, low, low + 0.12, -deep, 0, dark)
		-- the sill, and the board under it
		box(into, f, -outer - 0.2, outer + 0.2, foot - 0.2, foot, -0.02, 0.56 * bold, c)
		box(into, f, -outer, outer, low - 0.5, foot - 0.2, -0.02, board, c)
	elseif o.sill ~= false then
		box(into, f, -inner, inner, 0, 0.05, -deep, 0.1, dark)
	end
	-- posts: foot, board, corner block with a raised square
	local from, to = -(outer + 0.12), outer + 0.12
	local headFrom, headTo = -(mid - BLOCK / 2), mid - BLOCK / 2
	for s = -1, 1, 2 do
		local there = if s < 0 then o.left ~= false else o.right ~= false
		if there then
			local x0, x1 = if s < 0 then -outer else edge, if s < 0 then -edge else outer
			local b0 = s * mid - BLOCK / 2
			if not low then
				box(into, f, b0, b0 + BLOCK, 0, 1.12, -0.02, stand, c)
			end
			box(into, f, x0, x1, if low then foot else 1.12, boardTop - 0.07, -0.02, board, c)
			local y0 = boardTop - 0.07
			box(into, f, b0, b0 + BLOCK, y0, y0 + BLOCK, -0.02, stand, c)
			box(into, f, b0 + 0.2, b0 + BLOCK - 0.2, y0 + 0.2, y0 + BLOCK - 0.2, 0, stand + 0.07, dark)
		elseif s < 0 then
			from, headFrom = -(o.reach or half), -(o.reach or half)
		else
			to, headTo = o.reach or half, o.reach or half
		end
	end
	box(into, f, headFrom, headTo, boardTop, boardTop + Wood.WIDE, -0.02, board, c)
	box(into, f, from, to, boardTop - 0.07 + BLOCK, boardTop + BLOCK + 0.06, -0.02, cap, c)
end

return Wood
