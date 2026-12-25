--!strict
--[[ Aim: which of the things around you the one prompt is about. Pure, so that a test can stand in every place and look at
everything; Hands asks it in every frame.
  Aim.pick(list, current?) -> one of them or nil   each a Thing, with dot (1 = you look straight at it), dist, near (counts as so much closer) and
                                       idle: it can always be done and nobody needs it now, like taking a kid by the hand
  Aim.shows(eye, look, fov, wide, p) -> boolean   is this point inside the picture? fov = its height in degrees, wide = width
                                       through height ]]
local Aim = {}
Aim.CONE = 0.72 -- about 44 degrees
Aim.CLOSE, Aim.CLOSER = 3, 0.15 -- what is under your nose may lie further to the side
Aim.STRAIGHT, Aim.MEANT = 0.97, 0.12 -- 14 degrees: whoever looks right at a window means the window, not the kid beside it
Aim.STAY = 0.01 -- two things side by side do not flicker

export type Thing = { dot: number, dist: number, near: number, idle: boolean, straight: boolean? }

function Aim.pick(list: { any }, current: any?): any
	local job: any, idle: any = nil, nil
	local jobScore, idleScore = Aim.CONE, Aim.CONE
	for _, e in list do
		local s = e.dot + (if e.dist < Aim.CLOSE then Aim.CLOSER else 0)
		if s > Aim.CONE then
			s += (if e.straight and e.dot > Aim.STRAIGHT then Aim.MEANT else e.near) + (if e == current
				then Aim.STAY
				else 0)
			if e.idle then
				if s > idleScore then
					idle, idleScore = e, s
				end
			elseif s > jobScore then
				job, jobScore = e, s
			end
		end
	end
	if not job then
		return idle
	elseif not idle then
		return job
	end
	-- the head of a kid is nearer to your eyes than what lies on its seat. Work that waits only gives way when you really look
	-- at the kid: else a wet blanket could be looked at and never be picked up
	local stay = if job == current then Aim.STAY else 0
	return if idleScore > jobScore and idle.dot > job.dot + stay then idle else job
end

type Point = { X: number, Y: number, Z: number }
function Aim.shows(eye: Point, look: Point, fov: number, wide: number, p: Point): boolean
	local x, y, z = p.X - eye.X, p.Y - eye.Y, p.Z - eye.Z
	local deep = x * look.X + y * look.Y + z * look.Z
	local flat = math.sqrt(look.X * look.X + look.Z * look.Z)
	if deep <= 0 or flat < 1e-3 then
		return false
	end
	-- to the right of the look, level; and up, square to both
	local rx, rz = -look.Z / flat, look.X / flat
	local across = x * rx + z * rz
	local ux, uy, uz = -rz * look.Y, rz * look.X - rx * look.Z, rx * look.Y
	local up = x * ux + y * uy + z * uz
	local half = math.tan(math.rad(fov) / 2) * deep
	return math.abs(up) <= half and math.abs(across) <= half * wide
end

return Aim
