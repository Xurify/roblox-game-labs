--!nocheck
-- one spec alone: lune run tests/only sky [part of a test's name]
local process = require("@lune/process")
local t = {}
function t.eq(a, b, l)
	if a ~= b then
		error((l or "eq") .. ": expected " .. tostring(b) .. ", got " .. tostring(a), 2)
	end
end
function t.ok(v, l)
	if not v then
		error(l or "expected a truthy value", 2)
	end
end
function t.near(a, b, c, l)
	t.ok(math.abs(a - b) <= c, l)
end
function t.test(name, f)
	if process.args[2] and not string.find(name, process.args[2], 1, true) then
		return
	end
	local s = os.clock()
	local ok, e = pcall(f)
	print(
		string.format(
			"%s %.1fs %s %s",
			if ok then "ok  " else "FAIL",
			os.clock() - s,
			name,
			if ok then "" else tostring(e)
		)
	)
end
require("./" .. process.args[1] .. ".spec")(t, { part = 0, parts = 1 })
