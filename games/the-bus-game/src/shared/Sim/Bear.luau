--!strict
--[[ Bear: what the storm shows of itself. The owner, 25 December 2026: weather first, then two lights, and on the fifth trip the
cloud lifts its head (docs/decisions-storm.md). Pure: the screen draws what this says, nobody's rules depend on it.

  Bear.stage(trip) -> "lights" | "high" | "blink" | "wait" | "bear" | "weather"
  Bear.new(trip) -> b
  Bear.step(b, dt, now) -> Look
     now = { lead = seconds ahead, wave = the storm wave runs, caught = it has the bus, still = the bus stands at a stop,
             calm = a straight road without trouble, dark = our lights are off, land = "RIVER" | "DEEP" | "SKY" | ... } ]]
local Bear = {}

export type Now = {
	lead: number,
	wave: boolean,
	caught: boolean,
	still: boolean,
	calm: boolean,
	dark: boolean,
	land: string,
}
export type Look = {
	eyes: number, -- how much of the lights one sees, 0 to 1
	open: number, -- 1 open, 0 shut
	up: number, -- 0 = as low as the lamps of a car, 1 = over the roofs
	body: number, -- how much of the bear stands out of the cloud
	round: number, -- 0 behind the bus, 1 it looks over the roofs beside the road ahead
	paw: number, -- 0 at rest, 1 it reaches out
	hush: number, -- 1 = the wind holds its breath
	pose: string, -- "far", "wade", "dip", "face"
	event: string?, -- "blink", "reveal", once
}
export type Bear = {
	trip: number,
	stage: string,
	t: number,
	blinkAt: number,
	shut: number,
	told: boolean,
	reveal: number?, -- seconds since it began
	seen: boolean,
	look: Look,
	wants: number, -- the time until it reaches out again
}

Bear.REVEAL = 6 -- seconds
Bear.EVERY = 5 -- the bear itself on every fifth trip, for ever
Bear.LATEST = 26 -- if the road never gets calm: with a lead this small it shows itself anyway

function Bear.stage(trip: number): string
	if trip % Bear.EVERY == 0 then
		return "bear"
	elseif trip == 1 then
		return "lights"
	elseif trip == 2 then
		return "high"
	elseif trip == 3 then
		return "blink"
	elseif trip == 4 then
		return "wait"
	end
	return "weather"
end

function Bear.pose(land: string): string
	return if land == "DEEP" then "dip" elseif land == "SKY" then "face" elseif land == "RIVER" then "wade" else "far"
end

function Bear.new(trip: number): Bear
	return {
		trip = trip,
		stage = Bear.stage(trip),
		t = 0,
		blinkAt = 9,
		shut = 0,
		told = false,
		reveal = nil,
		seen = false,
		wants = 12,
		look = { eyes = 0, open = 1, up = 0, body = 0, round = 0, paw = 0, hush = 0, pose = "far", event = nil },
	}
end

local function toward(now: number, want: number, step: number): number
	return now + math.clamp(want - now, -step, step)
end

function Bear.step(b: Bear, dt: number, now: Now): Look
	local l = b.look
	b.t += dt
	l.event = nil
	l.pose = Bear.pose(now.land)
	local near = math.clamp((60 - now.lead) / 45, 0, 1)
	-- the lids: slow and sleepy. Before trip 3 the lights do not blink, or it would be no riddle any more
	if b.stage ~= "lights" and b.stage ~= "high" then
		b.blinkAt -= dt
		if b.blinkAt <= 0 then
			b.blinkAt, b.shut = 7 + (b.t * 1.7) % 5, 0.9
			if b.stage == "blink" and not b.told and l.eyes > 0.5 then
				b.told = true
				l.event = "blink"
			end
		end
	end
	b.shut = math.max(0, b.shut - dt)
	local lid = if b.shut > 0 then math.abs(b.shut / 0.9 * 2 - 1) else 1
	-- with our lights out it cannot find us: it squints and looks somewhere else
	l.open = lid * (if now.dark and b.stage == "bear" then 0.45 else 1)

	if b.stage ~= "bear" then
		local eyes = if b.stage == "weather" then 0.35 + 0.35 * near else 0.6 + 0.4 * near
		local up = if b.stage == "lights" then 0 elseif b.stage == "high" then 0.7 else 0.8
		-- on the fourth trip it waits while we wait: it comes no nearer and keeps still
		l.hush = toward(l.hush, if b.stage == "wait" and now.still and not now.wave then 0.6 else 0, dt * 0.5)
		l.eyes = toward(l.eyes, if now.caught then 0 else eyes, dt * 0.4)
		l.up = toward(l.up, up, dt * 0.2)
		l.body, l.round, l.paw = toward(l.body, 0, dt), toward(l.round, 0, dt), toward(l.paw, 0, dt)
		return l
	end

	-- the big trips
	if
		not b.seen
		and not b.reveal
		and b.t > 6
		and (now.calm or now.wave or now.lead < Bear.LATEST)
		and not now.caught
	then
		b.reveal = 0
		l.event = "reveal"
	end
	local r = b.reveal
	if r then
		r += dt
		b.reveal = r
		-- quiet, the lights rise, the ears come out, one blink, and the wind is back
		l.hush = if r < Bear.REVEAL - 1 then math.min(1, r / 0.6) else math.max(0, Bear.REVEAL - r)
		l.eyes = toward(l.eyes, 1, dt)
		l.up = math.max(l.up, math.clamp((r - 0.8) / 2.4, 0, 1))
		l.body = math.max(l.body, math.clamp((r - 1.6) / 2.4, 0, 1))
		if r > 4.4 and r - dt <= 4.4 then
			b.shut = 0.9
		end
		if r >= Bear.REVEAL then
			b.reveal, b.seen, l.hush = nil, true, 0
		end
		return l
	end
	local shown = if b.seen then 1 else 0
	l.hush = toward(l.hush, 0, dt)
	l.eyes = toward(l.eyes, if b.seen then 1 else 0.6, dt * 0.5)
	l.up = toward(l.up, if b.seen then 1 else 0, dt * 0.4)
	l.body = toward(l.body, if now.caught then 0 else shown, dt * 0.5)
	l.round = toward(l.round, if now.wave and b.seen and not now.caught then 1 else 0, dt * 0.14)
	if now.wave and b.seen then
		b.wants -= dt
		if b.wants < -3.4 then
			b.wants = 11
		end
	end
	-- out, a moment, and back: it would like to hold us
	l.paw = if b.wants < 0
			and now.wave
			and not now.dark
		then math.sin(math.clamp(-b.wants / 3.4, 0, 1) * math.pi)
		else toward(l.paw, 0, dt)
	return l
end

return Bear
