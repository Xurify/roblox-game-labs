--!strict
-- Wall clock with a Tester offset, so the Tester Panel can skip hours and days.
local Clock = { offset = 0, primeTimeForced = false }

function Clock.now(): number
	return os.time() + Clock.offset
end

function Clock.skip(seconds: number)
	Clock.offset += seconds
end

return Clock
