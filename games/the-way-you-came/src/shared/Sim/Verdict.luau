--!strict
-- The one line under the dollhouse. Everything in it is measured. If nothing is worth saying, it says little.
local Verdict = {}

export type Facts = {
	metres: number?, -- nil: it never arrived
	caught: boolean,
	walls: number, -- walls between you and it at that moment
	looking: string?, -- what was in the middle of your view
	speed: number, -- yours, studs per second
	doing: string?, -- what you used within a second of it
	stopped: number, -- seconds you had been standing still
}

function Verdict.metres(m: number): string
	return if m < 10 then string.format("%.1f metres.", m) else string.format("%d metres.", math.floor(m + 0.5))
end

function Verdict.line(f: Facts): string
	if not f.metres then
		return "You were gone before it came in."
	end
	if f.caught then
		if f.looking == "it" then
			return "It reached you. You were looking at it."
		elseif f.stopped > 4 then
			return string.format("It reached you. You had been standing still for %d seconds.", math.floor(f.stopped))
		elseif f.looking then
			return "It reached you. You were looking at " .. f.looking .. "."
		end
		return "It reached you. You went back the way you came."
	end
	local m = Verdict.metres(f.metres)
	if f.looking == "it" and f.walls == 0 then
		return m .. " You were looking right at it."
	elseif f.walls > 0 and f.metres < 6 then
		return m .. " There was a wall between you."
	elseif f.doing then
		return m .. " You were " .. f.doing .. "."
	elseif f.looking then
		return m .. " You were looking at " .. f.looking .. "."
	elseif f.stopped > 3 then
		return m .. " You were standing still."
	elseif f.speed > 10 then
		return m .. " You were running."
	end
	return m .. " You had your back to it."
end

export type Thing = { x: number, y: number, z: number, say: string }

-- What stood in the middle of the view: the thing with the smallest angle, if it is small enough.
-- yaw 0 looks along -z, as in Roblox. seen(x, z) tells whether a spot is in plain sight.
function Verdict.looking(
	x: number,
	y: number,
	z: number,
	yaw: number,
	pitch: number,
	things: { Thing },
	seen: (number, number) -> boolean
): string?
	local cp = math.cos(pitch)
	local fx, fy, fz = -math.sin(yaw) * cp, math.sin(pitch), -math.cos(yaw) * cp
	local best, score = nil :: string?, 0.94
	for _, t in things do
		local dx, dy, dz = t.x - x, t.y - y, t.z - z
		local d = math.sqrt(dx * dx + dy * dy + dz * dz)
		if d > 0.5 and d < 90 then
			local dot = (dx * fx + dy * fy + dz * fz) / d
			if dot > score and seen(t.x, t.z) then
				best, score = t.say, dot
			end
		end
	end
	return best
end

return Verdict
