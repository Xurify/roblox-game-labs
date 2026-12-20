--!strict
-- Game time = unix time + a Tester offset, so overnight timers can be skipped.
-- Snapshot time (for ship prediction) uses the synced server clock instead.
local Clock = {
	offset = 0,
	surgeUntil = 0, -- Tester-forced Storm Surge
}

function Clock.now(): number
	return os.time() + Clock.offset
end

function Clock.net(): number
	return workspace:GetServerTimeNow()
end

return Clock
