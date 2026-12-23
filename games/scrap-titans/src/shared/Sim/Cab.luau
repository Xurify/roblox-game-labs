--!strict
-- The cockpit in numbers: what the dashboard shows for what you wear, where each needle stands, how large
-- the pilot is drawn, and when each lamp comes on. Pure: no Roblox globals.

export type Worn = { gun: string, paint: string }
export type Slot = {
	socket: string,
	state: string, -- "on" a module is plugged in | "next" the empty slot that asks for one | "blank" a cover plate
	gun: string?,
	paint: string?, -- "" is your own yellow
}

local Cab = {}

-- The person in the cabin, against life size. The camera moves back almost as fast as the machine grows, so the
-- person has to grow nearly as fast too, or from foe 3 on nobody can see that somebody is driving.
Cab.Person = 0.84 -- at 9 m
function Cab.inside(k: number): number
	return Cab.Person * (math.max(k, 0.3) / Cab.Smallest) ^ 0.92
end

-- Left to right as they sit on the dashboard: the same order as on your body.
Cab.Order = { "shoulderL", "armL", "back", "armR", "shoulderR" }

-- One slot per socket. `sockets` is the order they fill up in.
function Cab.slots(worn: { [string]: Worn }, sockets: { string }): { Slot }
	local open: string? = nil
	for _, s in sockets do
		if worn[s] == nil then
			open = s
			break
		end
	end
	local out: { Slot } = {}
	for _, s in Cab.Order do
		local w = worn[s]
		if w then
			table.insert(out, { socket = s, state = "on", gun = w.gun, paint = w.paint })
		else
			table.insert(out, { socket = s, state = if s == open then "next" else "blank" })
		end
	end
	return out
end

-- What changed between two looks at the same dashboard.
function Cab.changes(before: { Slot }, after: { Slot }): { { socket: string, what: string } }
	local was: { [string]: Slot } = {}
	for _, s in before do
		was[s.socket] = s
	end
	local out = {}
	for _, s in after do
		local b = was[s.socket]
		local had = b ~= nil and b.state == "on"
		if s.state == "on" and not (had and b.gun == s.gun and b.paint == s.paint) then
			table.insert(out, { socket = s.socket, what = "plug" })
		elseif s.state ~= "on" and had then
			table.insert(out, { socket = s.socket, what = "drop" })
		end
	end
	return out
end

-- Dials sweep 240 degrees, from lower left over the top to lower right. Radians, 0 is straight up, right is negative.
Cab.Sweep = math.rad(240)
function Cab.needle(share: number): number
	return Cab.Sweep * (0.5 - math.clamp(share, 0, 1))
end

-- The mechanical counter: how far each drum has turned, in digits. The last drum turns smoothly and the others
-- are carried along over the last tenth of a turn, as on an old odometer. Tens, ones, tenths.
function Cab.drums(metres: number): { number }
	local n = math.floor(math.max(0, metres) * 10000 + 0.5) / 1000 -- in tenths, without rounding dust
	local out = {}
	local carry = n % 1
	for i = 3, 1, -1 do
		local digit = math.floor(n) % 10
		out[i] = digit + carry
		-- The next drum only moves while this one goes from 9 to 0.
		carry = if digit == 9 then math.max(0, carry * 10 - 9) else 0
		n = math.floor(n) // 10
	end
	return out
end

-- Where the foe sits on the scope: x to the right, y ahead, both -1 to 1. Square-root scale, so close foes spread out.
function Cab.blip(right: number, ahead: number, reach: number): (number, number)
	local d = math.sqrt(right * right + ahead * ahead)
	if d < 0.01 then
		return 0, 0
	end
	local r = math.sqrt(math.min(1, d / reach))
	return right / d * r, ahead / d * r
end

Cab.Warn = 0.35 -- the warning lamp comes on under this share of the hull
Cab.Hard = 0.1 -- a hit that takes this share of the hull at once cracks the glass
Cab.Cracks = 3

-- How many cracks the glass shows after a hit. A bolt-on repairs them all.
function Cab.crack(cracks: number, before: number, after: number): number
	return if before - after >= Cab.Hard then math.min(Cab.Cracks, cracks + 1) else cracks
end

-- Lamps come on one after the other when you get in.
Cab.Boot = 1.3
Cab.Lamps = 9
function Cab.lit(i: number, t: number): number
	local at = (i - 1) / (Cab.Lamps - 1) * (Cab.Boot - 0.2)
	return math.clamp((t - at) / 0.12, 0, 1)
end

-- The pilot is you, near your own size while the machine grows around you. A 24 m machine would shrink you to a
-- dot in the picture, so you grow a little too: 2.7 times the machine is 1.5 times the pilot.
Cab.Smallest = 0.687 -- half a cell of a 9 m machine
function Cab.pilot(k: number): number
	return 0.92 * (math.max(k, 0.3) / Cab.Smallest) ^ 0.42
end

-- One short line about the other view: once ever, during the second foe, once you have had a moment to fight.
function Cab.hint(told: boolean, rung: number, sinceLanding: number, inside: boolean, busy: boolean): boolean
	return not told and not inside and not busy and rung == 2 and sinceLanding > 3 and sinceLanding < 10
end

return Cab
