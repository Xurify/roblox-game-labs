--!nocheck
-- How long the first trip of somebody new takes, and when the first alien sits in the box: lune run scripts/first [runs]
local Plain = require("../tests/plain")
local Crews = require("../src/shared/Sim/Crews")
local runs = tonumber(require("@lune/process").args[1]) or 40
for _, crew in
	{
		{ "careful" },
		{ "careful", "careful" },
		{ "careless" },
		{ "careless", "careless" },
		{ "careful", "careful", "careful", "careful" },
	}
do
	local s, b, n = {}, 0, 0
	for i = 1, runs do
		local r = Crews.play({
			bus = Plain.BusPlan,
			sample = Plain.Sample.plan,
			styles = crew,
			trips = 1,
			seed = i * 53,
			from = 1,
			new = true,
		})
		if r.seconds[1] then
			table.insert(s, r.seconds[1])
		end
		b += if r.firstBox and r.firstBox <= 90 then 1 else 0
		n += #r.seconds
	end
	table.sort(s)
	print(
		crew[1],
		#crew,
		"shortest",
		s[1] // 1,
		"middle",
		s[#s // 2] // 1,
		"longest",
		s[#s] // 1,
		"boxed by 1:30",
		b / runs,
		"done",
		n
	)
end
