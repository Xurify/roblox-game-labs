-- Timeline of one bot voyage: lune run tools/trace [seed] Key=value ...
local process = require("@lune/process")
local Config = require("../src/shared/Config")
local Match = require("../src/shared/Sim/Match")
local BotBrain = require("../src/shared/Sim/BotBrain")
local Rng = require("../src/shared/Sim/Rng")

local seed = 1
for _, a in process.args do
	local k, v = string.match(a, "^(%w+)=(.+)$")
	if k then
		Config.Match[k] = tonumber(v)
	elseif tonumber(a) then
		seed = tonumber(a) :: number
	end
end
local rng = Rng.new(seed * 7919)
local s = Match.new(Config, rng, {})
local seen = 0
while s.phase ~= "Ended" do
	Match.tick(s, 1, rng, BotBrain)
	for i = seen + 1, #s.events do
		local e = s.events[i]
		print(string.format("%5.0f %-7s %-12s %s", s.t, s.phase, e.kind, e.text))
	end
	seen = #s.events
	if s.t % 10 == 0 then
		print(
			string.format(
				"%5.0f %-7s leg %d %.2f fire %.0f coal %.0f warm %.0f food %.0f meat %d frost %.0f%s",
				s.t,
				s.phase,
				s.leg,
				s.legProgress,
				s.firebox,
				s.coalStock,
				s.warmth,
				s.food,
				s.meat,
				s.freeze,
				if s.engineBroken then " ENGINE-DOWN" else ""
			)
		)
	end
end
print(s.endReason)
