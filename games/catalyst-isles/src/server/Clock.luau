--!strict
-- Calendar clock with a Studio tester offset. Cooldowns use os.clock(); calendar systems
-- (merchant, forge, weather bosses, seasons, account day) use Clock.now().
local Clock = { offset = 0 }

function Clock.now(): number
	return os.time() + Clock.offset
end

function Clock.skip(seconds: number)
	Clock.offset += seconds
end

return Clock
