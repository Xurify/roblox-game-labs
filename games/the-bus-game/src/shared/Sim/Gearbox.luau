--!strict
--[[ Gearbox: what the engine does when the bus goes this fast. Only for the ears: the bus drives without it.
  Gearbox.new() -> Box      Gearbox.step(box, speed, dt)      speed 0 to 1
Read: box.turn (1 = idle, about 1.7 = just before the next gear), box.load (0 to 1, how hard it pulls), box.gear (0 = idle),
box.shift (true in the step in which a gear goes in). ]]
local Gearbox = {}

export type Box = {
	gear: number,
	turn: number,
	load: number,
	speed: number,
	pause: number, -- seconds the clutch is still down
	shift: boolean,
}

-- up to which speed a gear reaches, and what the engine turns there
Gearbox.TOP = { 0.24, 0.5, 0.8, 1.15 }
Gearbox.LOW, Gearbox.HIGH = 1.08, 1.62
local DOWN = 0.07 -- it changes down later than up, or it would jump between two gears
local CLUTCH = 0.34

function Gearbox.new(): Box
	return { gear = 0, turn = 1, load = 0, speed = 0, pause = 0, shift = false }
end

function Gearbox.step(b: Box, speed: number, dt: number)
	b.shift = false
	local pull = (speed - b.speed) / math.max(dt, 1e-3)
	b.speed = speed
	b.pause = math.max(0, b.pause - dt)
	local want, load
	if speed < 0.015 then
		b.gear = 0
		want, load = 1, 0
	else
		if b.gear == 0 then
			b.gear = 1
		end
		if b.pause == 0 then
			local top = Gearbox.TOP[b.gear]
			if speed > top and b.gear < #Gearbox.TOP then
				b.gear += 1
				b.pause, b.shift = CLUTCH, true
			elseif b.gear > 1 and speed < Gearbox.TOP[b.gear - 1] - DOWN then
				-- going down it is quiet: the driver just lets it roll
				b.gear -= 1
				b.pause = CLUTCH * 0.5
			end
		end
		local low = if b.gear == 1 then 0 else Gearbox.TOP[b.gear - 1]
		local k = math.clamp((speed - low) / (Gearbox.TOP[b.gear] - low), 0, 1)
		want = Gearbox.LOW + (Gearbox.HIGH - Gearbox.LOW) * k
		if b.gear == 1 then
			want = 1 + (Gearbox.HIGH - 1) * k
		end
		load = math.clamp(0.35 + pull * 2.2, 0, 1)
		if b.pause > 0 then
			want, load = math.min(want, 1.12), 0
		end
	end
	b.turn += (want - b.turn) * math.min(1, dt * 7)
	b.load += (load - b.load) * math.min(1, dt * 5)
end

return Gearbox
