--!strict
-- What the house sounds like by itself: the clock, the cat's breath and her paws, boards that creak, the fish tank.
-- For a person they are small sounds far away. The smaller you are, the nearer and heavier they come.
--   Hum.step(dt, ear, down, cat, speed, asleep, late)    down = 0 big .. 1 thumb-sized, late = 0..1 how near the end is
local Sound = require(script.Parent.Sound)

local Hum = {}
local v3 = Vector3.new
local CLOCK, TANK = v3(204, 40, 172), v3(180, 32, 17)
local tick, tock, creak, paw, breath = 0, false, 6, 0, 0
local rng = Random.new()

function Hum.step(dt: number, ear: Vector3, down: number, cat: Vector3, speed: number, asleep: boolean, late: number)
	-- the big clock: one beat a second, and harder towards the end
	tick -= dt
	if tick <= 0 then
		tick, tock = 1, not tock
		if ear.X < 459 then
			Sound.play("tick", {
				at = CLOCK,
				vol = (0.35 + 0.65 * down) * (1 + late * 0.8),
				pitch = if tock then 0.62 else 0.54,
				reach = 120 + 240 * down,
			})
		end
	end
	Sound.tune("tank", TANK, 0.5 + 0.5 * down)
	-- a board somewhere takes the weight of the night
	creak -= dt
	if creak <= 0 then
		creak = rng:NextNumber(11, 26)
		if ear.X < 459 then
			local a = rng:NextNumber(0, 6.28)
			Sound.play("creak", {
				at = ear + v3(math.cos(a) * 40, 30, math.sin(a) * 40),
				vol = 0.3 + 0.5 * down,
				pitch = 0.8,
				reach = 200,
			})
		end
	end
	-- her paws you only hear when you are small: that is the warning
	if speed > 3 and down > 0.3 then
		paw -= dt * math.clamp(speed / 7.5, 0.8, 5)
		if paw <= 0 then
			paw = 1
			Sound.play("paw", { at = cat, vol = down * math.clamp(speed / 26, 0.4, 1), pitch = 0.7, reach = 110 })
		end
	end
	breath -= dt
	if asleep and breath <= 0 then
		breath = 4.2
		Sound.play("breath", { at = cat, vol = 0.15 + 0.6 * down, pitch = 0.62, reach = 30 + 60 * down })
	end
end

return Hum
