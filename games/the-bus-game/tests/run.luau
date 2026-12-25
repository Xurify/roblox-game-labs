--!nocheck
-- Lune test runner: `lune run tests/run <slug> [part parts]` runs every tests/*.spec.luau.
-- Slow specs use ctx.part and ctx.parts to do only their share; scripts/check.sh runs all parts at the same time.
-- A spec returns function(t, ctx). Use t.test(name, fn), t.eq, t.ok, t.near.
local fs = require("@lune/fs")
local process = require("@lune/process")

local ctx = { slug = process.args[1] or "game" }
ctx.place = "build/" .. ctx.slug .. ".rbxl"

ctx.part, ctx.parts = tonumber(process.args[2]) or 0, tonumber(process.args[3]) or 1

local passed, failed = 0, {}
local t = { current = "" }

-- the slowest files are shared out test by test: every part runs its own ones
local SPLIT = {
	["trip.spec.luau"] = true,
	["guide.spec.luau"] = true,
	["plan.spec.luau"] = true,
	["faults.spec.luau"] = true,
	["endless.spec.luau"] = true,
	["sky.spec.luau"] = true,
	["stories.spec.luau"] = true,
	["difficulty.spec.luau"] = true,
}
local nth = 0
function t.test(name, fn)
	nth += 1
	if SPLIT[t.current] and nth % ctx.parts ~= ctx.part then
		return
	end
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
local specs = 0
for _, file in files do
	if string.match(file, "%.spec%.luau$") then
		t.current, nth = file, 0
		specs += 1
		if not SPLIT[file] and specs % ctx.parts ~= ctx.part and not string.match(file, "^slow") then
			continue -- each file runs in one part only
		end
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
