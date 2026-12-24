-- lune run scripts/play <rounds> <seed0>: how the simulated players do
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local n, s0 = tonumber(process.args[1]) or 40, tonumber(process.args[2]) or 1
local only = process.args[3]
local kinds = {
	{ "nothing", { preps = {}, hurry = 1.4, dodge = 0.4 } },
	{ "train", { preps = { "wagon", "points" }, hurry = 1.4, dodge = 0.4 } },
	{ "high", { preps = { "drawers", "ruler" }, hurry = 1.4, dodge = 0.4 } },
	{ "wall", { preps = { "biscuit" }, hurry = 1.4, dodge = 0.4 } },
	{ "wall+cat", { preps = { "biscuit", "cat" }, hurry = 1.4, dodge = 0.4 } },
	{ "wall+cup", { preps = { "biscuit" }, hurry = 1.4, dodge = 0.4, drinks = true } },
	{ "train+cup", { preps = { "wagon", "points" }, hurry = 1.4, dodge = 0.4, drinks = true } },
	{ "first+cup", { preps = { "points" }, kept = { "wagon" }, hurry = 2, dodge = 0.1, soft = 1, drinks = true } },
	{ "high+cup", { preps = { "drawers", "ruler" }, hurry = 1.4, dodge = 0.4, drinks = true } },
	{ "first", { preps = { "points" }, kept = { "wagon" }, hurry = 2, dodge = 0.1, soft = 1 } },
	{ "clumsy", { preps = { "biscuit" }, hurry = 2, dodge = 0.1 } },
	{ "first-none", { preps = {}, kept = { "wagon" }, hurry = 2, dodge = 0.1, soft = 1 } },
	{ "cat", { preps = { "cat" }, hurry = 1.4, dodge = 0.4 } },
	{ "all", { preps = { "drawers", "ruler", "wagon", "points", "biscuit", "cat" }, hurry = 1.4, dodge = 0.4 } },
}
for _, k in kinds do
	if not only or only == k[1] then
		local got, town, first, t, caught, idle, did, ways = 0, 0, 0, 0, 0, 0, 0, {}
		local c0 = os.clock()
		local fails = {}
		for i = s0, s0 + n - 1 do
			local r = Bots.play(i, k[2])
			got += r.got and 1 or 0
			town += r.inTown and 1 or 0
			first = math.max(first, r.first)
			if r.got then
				t += r.t
			else
				table.insert(fails, `{i}:{math.floor(r.at[1])},{math.floor(r.at[2])},{math.floor(r.at[3])}c{r.caught}`)
			end
			caught += r.caught
			idle = math.max(idle, r.idle)
			did += #r.did
			ways[r.way] = (ways[r.way] or 0) + 1
		end
		local w = {}
		for a, b in ways do
			table.insert(w, a .. b)
		end
		print(
			string.format(
				"%-9s got %3d%%  town %3d%%  first<=%.1fs  door at %.0fs  caught %.2f  idle<=%.0fs preps %.1f  %s  %.2fs/round",
				k[1],
				got / n * 100,
				town / n * 100,
				first,
				t / math.max(1, got),
				caught / n,
				idle,
				did / n,
				table.concat(w, " "),
				(os.clock() - c0) / n
			)
		)
		print("   " .. table.concat(fails, " "))
	end
end
