--!strict
-- One voyage, from casting off to ringing the bell: the route flown, the best thing flown past, and how the
-- haul compares. Everything here is measured, nothing is made up. Pure.
export type Sight = { id: string, kind: string, d: number, x: number, y: number, z: number, where: string }
export type Voyage = {
	route: { number },
	gap: number,
	sights: { [string]: Sight },
	had: { [string]: boolean },
	x: number,
	z: number,
}
export type Mark = { name: string, gleam: number }
export type Spot = { x: number, y: number, z: number }
export type Next = { kind: string, name: string, label: string, note: string, x: number, y: number, z: number }

local Voyage = {}
local MOST = 70 -- route points kept

function Voyage.new(x: number, z: number): Voyage
	return { route = { x, z }, gap = 24, sights = {}, had = {}, x = x, z = z }
end

-- Adds to the route when the ship has moved on; a long voyage is thinned out rather than cut off.
function Voyage.step(v: Voyage, x: number, z: number)
	if (x - v.x) ^ 2 + (z - v.z) ^ 2 < v.gap * v.gap then
		return
	end
	v.x, v.z = x, z
	table.insert(v.route, x)
	table.insert(v.route, z)
	if #v.route > MOST * 2 then
		local thin = {}
		for i = 1, #v.route, 4 do
			table.insert(thin, v.route[i])
			table.insert(thin, v.route[i + 1])
		end
		v.route = thin
		v.gap *= 2
	end
end

-- Where a thing was, seen from the deck at its closest. yaw 0 looks along -Z.
function Voyage.where(dx: number, dy: number, dz: number, yaw: number): string
	local flat = math.sqrt(dx * dx + dz * dz)
	local d = math.floor(math.sqrt(flat * flat + dy * dy) / 5 + 0.5) * 5
	if math.abs(dy) > flat * 0.7 then
		return d .. " m " .. (if dy < 0 then "below you" else "above you")
	end
	local right = dx * math.cos(yaw) - dz * math.sin(yaw)
	return d .. " m off your " .. (if right > 0 then "right" else "left") .. " side"
end

-- Notes a thing the ship is passing, keeping only its closest approach. Out of range is not "passed".
function Voyage.sight(v: Voyage, range: number, id: string, kind: string, at: { number }, ship: { number }, yaw: number)
	local dx, dy, dz = at[1] - ship[1], at[2] - ship[2], at[3] - ship[3]
	local d = math.sqrt(dx * dx + dy * dy + dz * dz)
	local old = v.sights[id]
	if v.had[id] or d > range or (old and old.d <= d) then
		return
	end
	v.sights[id] =
		{ id = id, kind = kind, d = d, x = at[1], y = at[2], z = at[3], where = Voyage.where(dx, dy, dz, yaw) }
end

-- Once taken it was not flown past, however often it floats up again.
function Voyage.took(v: Voyage, id: string)
	v.had[id] = true
	v.sights[id] = nil
end

-- The one thing flown past: still there, gilded before plain, then the nearest.
function Voyage.missed(v: Voyage, there: (Sight) -> boolean): Sight?
	local best: Sight? = nil
	for _, s in v.sights do
		if there(s) then
			local better = best == nil
				or (s.kind == "gilded" and best.kind ~= "gilded")
				or (s.kind == best.kind and s.d < best.d)
			if better then
				best = s
			end
		end
	end
	return best
end

-- Today's haul against the best one. The first haul sets the mark quietly: there was nothing to beat.
function Voyage.best(best: number, gleam: number): (number, boolean)
	return math.max(best, gleam), best > 0 and gleam > best
end

-- The closest haul above this one that somebody really banked.
function Voyage.above(board: { [string]: number }, me: string, gleam: number): Mark?
	local found: Mark? = nil
	for name, n in board do
		if name ~= me and n > gleam and (found == nil or n < found.gleam) then
			found = { name = name, gleam = n }
		end
	end
	return found
end

-- The one specific voyage worth offering now. Always a real place with a real reason.
function Voyage.next(o: {
	lost: (Spot & { n: number })?,
	lantern: (Spot & { crates: number })?,
	missed: Sight?,
	box: (Spot & { d: number })?,
	carrying: boolean,
}): Next?
	local function to(kind: string, name: string, label: string, note: string, s: Spot): Next
		return { kind = kind, name = name, label = label, note = note, x = s.x, y = s.y, z = s.z }
	end
	local function crates(n: number): string
		return if n == 1 then "1 crate" else n .. " crates"
	end
	if o.lost then
		local note = "They float for five minutes"
		return to("lost", "Your lost crates", "Go back for " .. crates(o.lost.n), note, o.lost)
	elseif o.lantern and o.lantern.crates > 0 then
		return to("lantern", "Your lantern", "Sail to your lantern", crates(o.lantern.crates) .. " waiting", o.lantern)
	elseif o.missed then
		return to("missed", "The strongbox", "Go back for the strongbox", o.missed.where .. " last time", o.missed)
	elseif o.box and o.carrying then
		return to("carry", "A wreck for your lantern", "Take your lantern out", "Leave it burning at a wreck", o.box)
	elseif o.box then
		return to("box", "A full strongbox", "Sail for a strongbox", math.floor(o.box.d + 0.5) .. " m away", o.box)
	end
	return nil
end

return Voyage
