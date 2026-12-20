--!strict
-- Wall-clock schedules: hourly weather bosses and the weekly season hook.

export type WeatherBoss = { name: string, weather: string, aura: string, color: { number } }
export type Season = { name: string, element: string }

local Schedule = {}

function Schedule.weatherBoss(bosses: { WeatherBoss }, period: number, now: number): (WeatherBoss, number, number)
	local slot = math.floor(now / period)
	local boss = bosses[slot % #bosses + 1]
	local nextAt = (slot + 1) * period
	return boss, slot, nextAt - now
end

function Schedule.nextWeatherBoss(bosses: { WeatherBoss }, period: number, now: number): (WeatherBoss, number)
	local slot = math.floor(now / period) + 1
	return bosses[slot % #bosses + 1], slot * period - now
end

function Schedule.week(epochOffset: number, now: number): (number, number)
	local w = math.floor((now - epochOffset) / 604800)
	local endsIn = (w + 1) * 604800 + epochOffset - now
	return w, endsIn
end

function Schedule.season(seasons: { Season }, epochOffset: number, now: number): (Season, number, number)
	local w, endsIn = Schedule.week(epochOffset, now)
	return seasons[w % #seasons + 1], w, endsIn
end

return Schedule
