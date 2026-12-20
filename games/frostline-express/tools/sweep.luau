-- Balance sweep: lune run tools/sweep Key=value Key=value ...
-- Overrides Config.Match fields, runs 300 bot voyages, prints the traitor rate and median length.
local process = require("@lune/process")
local Config = require("../src/shared/Config")
local Match = require("../src/shared/Sim/Match")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Rng = require("../src/shared/Sim/Rng")

local opts = {}
for _, a in process.args do
	local k, v = string.match(a, "^(%w+)=(.+)$")
	if k == "route" or k == "rookie" or k == "aurora" or k == "games" then
		opts[k] = if v == "true" then true elseif tonumber(v) then tonumber(v) else v
	elseif k then
		Config.Match[k] = tonumber(v)
	end
end
local games = opts.games or 300
local wins, durs, reasons = 0, {}, {}
local snaps, wrong, ej, sabs, outage = 0, 0, 0, 0, 0
local kinds, attempts, blocked = {}, 0, 0
local tdurs = {}
local clears = {}
for seed = 1, games do
	local rng = Rng.new(seed * 7919)
	local s = Match.new(Config, rng, { route = opts.route, rookie = opts.rookie, aurora = opts.aurora })
	local cleared: number? = nil
	while s.phase ~= "Ended" do
		Match.tick(s, 1, rng, BotBrain)
		if s.phase == "Travel" and not Match.engineRunning(s) then
			outage += 1
		end
		if not cleared and Match.activeTraitors(s) == 0 then
			cleared = s.t
		end
	end
	if s.winner == "Traitors" then
		wins += 1
		table.insert(tdurs, s.t)
	end
	local key = string.sub(s.endReason, 1, 30)
	reasons[key] = (reasons[key] or 0) + 1
	table.insert(durs, s.t)
	if cleared then
		table.insert(clears, cleared)
	end
	snaps += s.stats.snaps
	wrong += s.stats.wrongEjections
	ej += s.stats.ejections
	sabs += #s.sabotages
	for _, e in s.events do
		if e.kind == "Caught" or e.kind == "Ejected" then
			local tag = e.kind
				.. (if string.find(e.text, "TRAITOR") or string.find(e.text, "was a traitor") then "+traitor" else "")
			kinds[tag] = (kinds[tag] or 0) + 1
		end
	end
	for _, sb in s.sabotages do
		kinds[sb.kind] = (kinds[sb.kind] or 0) + 1
	end
	attempts += s.stats.sabotageAttempts
	blocked += s.stats.sabotageBlocked
end
table.sort(durs)
print(
	string.format(
		"traitors %.1f%% median %.1f min | sabs %.1f outage %.0fs snaps %.2f ej %.2f (wrong %.2f)",
		wins / games * 100,
		durs[games // 2] / 60,
		sabs / games,
		outage / games,
		snaps / games,
		ej / games,
		wrong / games
	)
)
for k, n in reasons do
	print(string.format("  %4d %s", n, k))
end
for k, n in kinds do
	print(string.format("  kind %s %.2f/game", k, n / games))
end
print(string.format("  attempts %.2f blocked %.2f", attempts / games, blocked / games))
table.sort(tdurs)
if #tdurs > 0 then
	print(
		string.format(
			"  traitor wins at p10 %.1f p50 %.1f p90 %.1f min",
			tdurs[math.max(1, #tdurs // 10)] / 60,
			tdurs[math.max(1, #tdurs // 2)] / 60,
			tdurs[math.max(1, #tdurs * 9 // 10)] / 60
		)
	)
end
table.sort(clears)
if #clears > 0 then
	print(
		string.format(
			"  all traitors out in %.0f%% of games, at p50 %.1f min",
			#clears / games * 100,
			clears[math.max(1, #clears // 2)] / 60
		)
	)
end
