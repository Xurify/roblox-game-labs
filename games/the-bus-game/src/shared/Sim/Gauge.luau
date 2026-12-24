--!strict
--[[ Gauge: which numbers are worth a look just now. Pure. Quiet is normal: a gauge comes when it starts to matter and goes again.
  Gauge.new() -> memory
  Gauge.read(memory, state, kids, calls, user, now, tune) -> { Row }     top to bottom
kids = how many there are to bring home on this trip. Row = { id, k (0 to 1), n?, of?, done?, on?, tense } ]]
local Gauge = {}
Gauge.STORM, Gauge.STORM_FAR, Gauge.STORM_TENSE = 30, 36, 12 -- seconds of lead: comes, goes, red
Gauge.FUEL, Gauge.COURAGE, Gauge.COURAGE_FINE, Gauge.COURAGE_TENSE = 30, 50, 60, 25
Gauge.NEWS = 7 -- seconds something that has just changed stays

export type Row = {
	id: string,
	k: number, -- how full
	n: number?, -- the number that is written
	of: number?, -- so many boxes instead of a bar
	done: number?, -- of those: full
	on: number?, -- and so many half (kids on board)
	tense: boolean,
}
export type Memory = { shown: { [string]: boolean }, was: { [string]: number }, till: { [string]: number } }
function Gauge.new(): Memory
	return { shown = {}, was = {}, till = {} }
end
-- something changed: worth a look for some seconds. What was there from the start is no news
local function news(m: Memory, id: string, value: number, now: number): boolean
	if m.was[id] ~= value then
		if m.was[id] ~= nil then
			m.till[id] = now + Gauge.NEWS
		end
		m.was[id] = value
	end
	return now < (m.till[id] or 0)
end
-- comes below one mark and goes above another, so that it never flickers between the two
local function below(m: Memory, id: string, value: number, come: number, go: number): boolean
	m.shown[id] = value < (if m.shown[id] then go else come)
	return m.shown[id]
end

function Gauge.read(m: Memory, state: any, kids: number, calls: number, user: number, now: number, tune: any): { Row }
	local list: { Row } = {}
	local p = state.phase
	local out = p == "road" or p == "stop" or p == "trouble" or p == "caught"
	if out and p ~= "caught" and below(m, "storm", state.lead, Gauge.STORM, Gauge.STORM_FAR) then
		local s = math.max(0, math.ceil(state.lead))
		table.insert(list, {
			id = "storm",
			k = math.clamp(state.lead / Gauge.STORM_FAR, 0, 1),
			n = s,
			tense = s <= Gauge.STORM_TENSE,
		})
	end
	local me: any = nil
	for _, c in state.crew do
		me = if c.user == user then c else me
	end
	if out and me and not me.curled and me.courage then
		if below(m, "courage", me.courage, Gauge.COURAGE, Gauge.COURAGE_FINE) then
			table.insert(list, {
				id = "courage",
				k = math.clamp(me.courage / 100, 0, 1),
				tense = me.courage <= Gauge.COURAGE_TENSE,
			})
		end
	end
	if out and (state.flow or below(m, "fuel", state.fuel or 100, Gauge.FUEL, Gauge.FUEL + 5)) then
		local k = (state.fuel or 100) / 100
		table.insert(list, { id = "fuel", k = k, tense = not state.flow and k * 100 <= 10 })
	end
	-- kids: on board or home
	local home, on = #state.home, 0
	for _, r in state.riders do
		on += if r.alien then 0 else 1
	end
	on = math.min(on, math.max(0, kids - home))
	local fresh = news(m, "kids", home * 100 + on, now)
	if out and p ~= "caught" and kids > 0 and (p == "stop" or fresh) then
		table.insert(list, { id = "kids", k = 0, n = home, of = kids, done = home, on = on, tense = false })
	end
	-- angry calls: five and you are fired
	local rang = news(m, "calls", calls, now)
	if calls > 0 and p ~= "over" and (p == "workshop" or rang or calls >= tune.CALLS_WARN) then
		table.insert(list, {
			id = "calls",
			k = 0,
			of = tune.CALLS_FIRED,
			done = calls,
			n = calls,
			tense = calls >= tune.CALLS_FIRED - 1,
		})
	end
	if p == "workshop" then
		table.insert(list, { id = "coins", k = 0, n = state.coins or 0, tense = false })
	end
	return list
end

return Gauge
