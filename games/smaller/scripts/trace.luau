-- lune run scripts/trace <kind> <seed>: one simulated evening, line by line
local process = require("@lune/process")
local Bots = require("../src/shared/Sim/Bots")
local P = {
	nothing = {},
	train = { "wagon", "points" },
	high = { "drawers", "ruler" },
	wall = { "biscuit" },
	cat = { "cat" },
	all = { "drawers", "ruler", "wagon", "points", "biscuit", "cat" },
}
local last = -9
local function f(x)
	return math.floor(x * 10 + 0.5) / 10
end
local first = process.args[1] == "first"
local r = Bots.play(
	tonumber(process.args[2]) or 1,
	if first
		then { preps = { "points" }, kept = { "wagon" }, hurry = 2, dodge = 0.1, soft = 1 }
		else { preps = P[process.args[1] or "high"], hurry = 1.4, dodge = 0.5 },
	process.args[3],
	nil,
	function(r, b)
		for _, e in r.out do
			print(
				f(r.t),
				"   *",
				e.kind,
				e.prep or e.tool or e.state or e.what or e.got or "",
				`cat {f(r.cat.x)},{f(r.cat.z)}`,
				`me {f(b.x)},{f(b.y)},{f(b.z)}`
			)
		end
		if r.t - last >= 5 then
			last = r.t
			print(
				f(r.t),
				`h{f(b.h)} at {f(b.x)},{f(b.y)},{f(b.z)} on {b.floor}{b.ride and " RIDE" or ""} v {f(b.vx)},{f(b.vz)}  cat {r.cat.state} {f(
					r.cat.x
				)},{f(r.cat.z)} train {f(r.train.s)}`
			)
		end
	end
)
print("got", r.got, "town", r.inTown, "t", f(r.t), "idle", f(r.idle), r.way)
