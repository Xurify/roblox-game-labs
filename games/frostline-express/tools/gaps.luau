local Meta = require("../src/shared/Sim/Meta")
local Config = require("../src/shared/Config")
local Session = require("../tests/session")
for seed = 1, 24 do
	local beats, prof = Session.play(seed * 101, Meta.newProfile(0), 18)
	local last, worst, wat, tags = 0, 0, 0, ""
	local prevTag = "-"
	for _, b in beats do
		if b.at - last > worst then
			worst, wat, tags = b.at - last, last, prevTag .. " -> " .. b.kind .. "@" .. b.tag
		end
		last = b.at
		prevTag = b.kind .. "@" .. b.tag
	end
	print("   ", tags)
	print(
		seed,
		string.format(
			"worst %.0f at %.0f  xp %d rank %d prog %.2f beats %d",
			worst,
			wat,
			prof.xp,
			prof.rank,
			Meta.unlockProgress(Config, prof.xp),
			#beats
		)
	)
end
