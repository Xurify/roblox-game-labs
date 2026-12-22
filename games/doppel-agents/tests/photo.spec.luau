--!strict
-- The photograph: a fair warning, one clear rule, and only somebody who really moved comes out blurred.
local Config = require("../src/shared/Config")
local Photo = require("../src/shared/Sim/Photo")

local T = Config.Photo
local DT = 1 / 30

-- Runs one heist. `speed(phase)` says how fast the spy walks.
local function run(speed: (string) -> number, busy: (number) -> boolean): ({ { any } }, { boolean })
	local s = Photo.new(T)
	local log: { { any } } = {}
	local blurs: { boolean } = {}
	local clock, x = 0, 0
	while clock < Config.Heist.DurationSeconds do
		clock += DT
		x += speed(s.phase) * DT
		Photo.watch(s, "me", x, 0, T)
		local event = Photo.step(s, clock, DT, busy(clock), T)
		if event then
			table.insert(log, { event, clock })
			if event == "flash" then
				table.insert(blurs, Photo.blurred(s, "me", T))
			end
		end
	end
	return log, blurs
end

local function never(): boolean
	return false
end

return function(t, _ctx)
	t.test("photograph: three or four a night, always a warning of two seconds or more first", function()
		local log = run(function()
			return 0
		end, never)
		assert(#log % 3 == 0 and #log >= 9 and #log <= 12, `events {#log}`)
		for i = 1, #log, 3 do
			assert(log[i][1] == "pose" and log[i + 1][1] == "open" and log[i + 2][1] == "flash")
			assert(log[i + 1][2] - log[i][2] >= 2)
		end
		assert(log[1][2] > 40, "never in the first forty seconds")
	end)
	t.test("photograph: standing still is sharp, walking on is a blur", function()
		local _, still = run(function()
			return 0
		end, never)
		local _, walked = run(function()
			return 9
		end, never)
		for i = 1, #still do
			assert(still[i] == false and walked[i] == true)
		end
	end)
	t.test("photograph: walking right up to the shutter and then stopping is fine", function()
		local _, blurs = run(function(phase)
			return if phase == "open" then 0 else 16
		end, never)
		for _, b in blurs do
			assert(not b)
		end
	end)
	t.test("photograph: it waits for a chase, but not for ever", function()
		local log = run(function()
			return 0
		end, function()
			return true
		end)
		local late = log[1][2] - T.First
		assert(late > T.Patience - 1 and late < T.Patience + 1, `waited {late}`)
	end)
end
