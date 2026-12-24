--!nocheck
-- Lune test runner: `lune run tests/run <slug>` runs every tests/*.spec.luau.
-- A spec returns function(t, ctx). Use t.test(name, fn), t.eq, t.ok, t.near.
local fs = require("@lune/fs")
local process = require("@lune/process")

-- `run <slug> <part> <parts>` runs one part of the endless nights and of the fairness runs, so check.sh can run them side by side.
-- Part 0 is everything else.
local ctx =
	{ slug = process.args[1] or "game", part = tonumber(process.args[2]), parts = tonumber(process.args[3]) or 1 }
ctx.place = "build/" .. ctx.slug .. ".rbxl"

local passed, failed = 0, {}
local t = { current = "" }

function t.test(name, fn)
	local ok, err = pcall(fn)
	if ok then
		passed += 1
	else
		table.insert(failed, `{t.current} > {name}: {err}`)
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
	local big = file == "endless.spec.luau" or file == "fair.spec.luau" or file == "planes.spec.luau"
	if string.match(file, "%.spec%.luau$") and (ctx.part == nil or (ctx.part > 0) == big) then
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
