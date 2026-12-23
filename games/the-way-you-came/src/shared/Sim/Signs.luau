--!strict
-- When you can tell that it is there. The longer you have heard nothing, the further a sound carries.
-- That never moves it: the sound still comes from where it really is.
local Signs = {}

Signs.Near = 48 -- studs its steps carry when you have just heard it
Signs.Grow = 7 -- studs per second further, once it has been quiet for a while
Signs.Door = 600 -- the door it comes in by: heard in the whole house, once
Signs.Click = 110 -- a lamp switch or a door carries further than a step

function Signs.range(quiet: number, after: number): number
	return Signs.Near + math.max(0, quiet - after) * Signs.Grow
end

-- 0 to 1. Walls take away more than distance does.
function Signs.loud(dist: number, range: number, walls: number): number
	if dist >= range then
		return 0
	end
	return (1 - dist / range) ^ 1.2 * (0.86 ^ math.min(walls, 6))
end

export type Sign = { t: number, kind: string }

-- All signs in a finished walk, for the tests: `me` and `it` give positions at a time (nil when not there).
function Signs.list(from: number, to: number, after: number, me: (number) -> any, it: (number) -> any): { Sign }
	local out: { Sign } = {}
	local last = from
	local before: any = nil
	local moved = 0
	for t = from, to, 0.1 do
		local a, b = me(t), it(t)
		if a and b then
			if before == nil then
				last = t
				table.insert(out, { t = t, kind = "door" })
			end
			if before then
				moved += math.sqrt((b.x - before.x) ^ 2 + (b.z - before.z) ^ 2)
			end
			before = b
			if moved > 3.4 then
				moved = 0
				local d = math.sqrt((a.x - b.x) ^ 2 + (a.z - b.z) ^ 2)
				if d < Signs.range(t - last, after) * 0.9 then
					last = t
					table.insert(out, { t = t, kind = "steps" })
				end
			end
		end
	end
	return out
end

return Signs
