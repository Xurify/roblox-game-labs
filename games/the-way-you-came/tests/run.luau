--!nocheck
-- Lune test runner: `lune run tests/run <slug>` runs every tests/*.spec.luau.
-- A spec returns function(t, ctx). Use t.test(name, fn), t.eq, t.ok, t.near.
local fs = require("@lune/fs")
local process = require("@lune/process")

-- `run <slug> <part> <parts>` runs one part: check.sh runs them side by side. Part 0 is every t.test, the parts 1 to <parts>
-- share the big ones (t.big: the same as t.test, but it plays many nights). Without a part: everything.
-- `run <slug> <part> <parts> time` also prints how long each took.
local ctx =
	{ slug = process.args[1] or "game", part = tonumber(process.args[2]), parts = tonumber(process.args[3]) or 1 }
ctx.place = "build/" .. ctx.slug .. ".rbxl"

local passed, failed = 0, {}
local t = { current = "" }

local function run(name, fn)
	local t0 = os.clock()
	local ok, err = pcall(fn)
	if process.args[4] then
		print(string.format("%6.2f s  %s > %s", os.clock() - t0, t.current, name))
	end
	if ok then
		passed += 1
	else
		table.insert(failed, `{t.current} > {name}: {err}`)
	end
end

function t.test(name, fn)
	if not ctx.part or ctx.part == 0 then
		run(name, fn)
	end
end

local bigs = 0
function t.big(name, fn)
	bigs += 1
	if not ctx.part or (bigs - 1) % ctx.parts + 1 == ctx.part then
		run(name, fn)
	end
end

function t.eq(actual, expected, label)
	if actual ~= expected then
		error(`{label or "eq"}: expected {expected}, got {actual}`, 2)
	end
end

function t.ok(value, label)
	if not value then
		error(label or "expected a truthy value", 2)
	end
end

function t.near(actual, expected, tolerance, label)
	if math.abs(actual - expected) > tolerance then
		error(`{label or "near"}: expected {expected} ± {tolerance}, got {actual}`, 2)
	end
end

local files = fs.readDir("tests")
table.sort(files)
for _, file in files do
	if string.match(file, "%.spec%.luau$") then
		t.current = file
		local path = "./" .. string.gsub(file, "%.luau$", "")
		local ok, spec = pcall(require, path)
		if ok then
			spec(t, ctx)
		else
			table.insert(failed, `{file}: failed to load: {spec}`)
		end
	end
end

print(`tests: {passed} passed, {#failed} failed`)
for _, line in failed do
	print("  FAIL " .. line)
end
process.exit(if #failed == 0 then 0 else 1)
