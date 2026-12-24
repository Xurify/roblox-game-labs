--!strict
-- How heavy a footfall is. Size decides it, speed only adds to it: a tall robot stomps deeper, longer and wider,
-- not much louder, so that its own steps never cover a hit. Pure: no Roblox globals.

export type Stomp = {
	pitch: number, -- of the stomp sound; lower also means longer
	vol: number,
	puffs: number, -- dust clouds
	size: number, -- of one cloud, studs
	push: number, -- how fast they roll outwards
	shake: number, -- of the ground, for the outside view only
}

local Weight = {}
Weight.Small = 0.687 -- half a cell of the 9 m robot everybody starts with

-- Doublings in size since the start: 0 at 9 m, 0.75 at 15 m, 1.4 at 24 m, 2.2 for the tallest foe.
function Weight.heft(k: number): number
	return math.clamp(math.log(math.max(k, 0.01) / Weight.Small) / math.log(2), 0, 2.4)
end

-- `k` is half a cell of the robot, `force` 0.35 for a step to 1.2 at a full run.
function Weight.stomp(k: number, force: number, mine: boolean): Stomp
	local h = Weight.heft(k)
	local grown = 2 ^ h
	return {
		pitch = 1.18 * 2 ^ (-0.62 * h),
		vol = (if mine then 0.52 else 0.38) + 0.07 * h,
		puffs = math.floor((if mine then 4 else 2) * (1 + 0.65 * h) + 0.5),
		size = 1.5 * grown ^ 1.5,
		push = (6 + force * 4) * grown,
		shake = if mine then 0.035 * force * grown ^ 1.3 else 0,
	}
end

return Weight
