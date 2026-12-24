--!nocheck
-- `lune run tests/one hide`: one spec, each test with its time.
local process = require("@lune/process")
local t = {}
function t.test(name, fn)
	local c = os.clock()
	local ok, e = pcall(fn)
	print(
		`{if ok then "ok  " else "FAIL"} {math.floor((os.clock() - c) * 1000)} ms  {name}{if ok
			then ""
			else "\n     " .. tostring(e)}`
	)
end
function t.eq(a, b, l)
	if a ~= b then
		error(`{l or "eq"}: expected {b}, got {a}`, 2)
	end
end
function t.ok(v, l)
	if not v then
		error(l or "expected a truthy value", 2)
	end
end
function t.near(a, b, d, l)
	if math.abs(a - b) > d then
		error(`{l or "near"}: expected {b} ± {d}, got {a}`, 2)
	end
end
require("./" .. process.args[1] .. ".spec")(t, { slug = "the-way-you-came", place = "build/the-way-you-came.rbxl" })
