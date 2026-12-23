-- lune run scripts/heavy <rounds> [thing]: how the ways do with something heavy
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local n, thing = tonumber(process.args[1]) or 50, process.args[2] or "clock"
for _, k in
	{
		{ "wall", { "biscuit" } },
		{ "high", { "drawers", "ruler" } },
		{ "train", { "wagon", "points" } },
		{ "nothing", {} },
	}
do
	local got, at = 0, {}
	for i = 1, n do
		local r = Bots.play(i, { preps = k[2], hurry = 1.4, dodge = 0.4 }, thing)
		if r.got then
			got += 1
		elseif #at < 6 then
			table.insert(at, `{i}:{r.at[1]},{r.at[2]},{r.at[3]}c{r.caught}`)
		end
	end
	print(k[1], thing, `{got * 100 // n} %`, table.concat(at, " "))
end
