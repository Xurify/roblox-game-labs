--!strict
-- The society photographer. Every so often the whole room holds a pose for the picture, and an
-- impostor who keeps walking is the only thing that moves. Pure: time and positions are passed in.
export type Tuning = {
	First: number, -- seconds into the heist
	Every: number,
	Last: number, -- no picture after this
	Pose: number, -- the warning
	Shutter: number, -- how long everyone must hold still
	Grace: number, -- the first moment of it, for slow feet and slow networks
	Blur: number, -- studs somebody may drift and still come out sharp
	Patience: number, -- how long the photographer waits for a chase to end
}
export type State = {
	phase: string, -- "idle" | "pose" | "open"
	left: number,
	nextAt: number,
	waited: number,
	from: { [string]: { number } },
	drift: { [string]: number },
}

local Photo = {}

function Photo.new(t: Tuning): State
	return { phase = "idle", left = 0, nextAt = t.First, waited = 0, from = {}, drift = {} }
end

function Photo.start(s: State, t: Tuning)
	s.phase, s.left, s.waited = "pose", t.Pose, 0
	s.from, s.drift = {}, {}
end

-- Returns "pose", "open" or "flash" on the step it happens.
function Photo.step(s: State, clock: number, dt: number, busy: boolean, t: Tuning): string?
	if s.phase == "idle" then
		if clock < s.nextAt or clock > t.Last then
			return nil
		end
		if busy and s.waited < t.Patience then
			s.waited += dt
			return nil
		end
		Photo.start(s, t)
		s.nextAt = clock + t.Every
		return "pose"
	end
	s.left -= dt
	if s.left > 0 then
		return nil
	end
	if s.phase == "pose" then
		s.phase, s.left = "open", t.Shutter
		return "open"
	end
	s.phase, s.left = "idle", 0
	return "flash"
end

-- Where somebody stands while the shutter is open.
function Photo.watch(s: State, id: string, x: number, z: number, t: Tuning)
	if s.phase ~= "open" or s.left > t.Shutter - t.Grace then
		return
	end
	local from = s.from[id]
	if not from then
		s.from[id] = { x, z }
		return
	end
	local dx, dz = x - from[1], z - from[2]
	s.drift[id] = math.max(s.drift[id] or 0, math.sqrt(dx * dx + dz * dz))
end

function Photo.blurred(s: State, id: string, t: Tuning): boolean
	return (s.drift[id] or 0) > t.Blur
end

return Photo
