--!strict
-- The dance: the same moves for you in the little house, for the giant and for every doll.
--   Dance.at(list, t)      list = when somebody danced, t = now, on the same clock. 0 not dancing to 1 in the middle of it
--   Dance.body(t, k)       what it does to the whole body, Dance.limbs(t, k) to the joints
--   Dance.own(list, now)   the same for your own view: how far your head leans and hops
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared.Config)

local Dance = {}
local ang = CFrame.Angles
local BEAT = 11 -- radians a second: a bit under two sways a second

function Dance.at(list: { number }, t: number): number
	for i = #list, 1, -1 do
		local since = t - list[i]
		if since >= 0 and since < Config.Dance then
			return math.clamp(math.min(since / 0.2, (Config.Dance - since) / 0.25), 0, 1)
		end
	end
	return 0
end

function Dance.body(t: number, k: number): CFrame
	local s = math.sin(t * BEAT)
	return CFrame.new(s * 0.18 * k, math.abs(math.cos(t * BEAT)) * 0.35 * k, 0) * ang(0, s * 0.5 * k, s * 0.12 * k)
end

function Dance.limbs(t: number, k: number): { [string]: CFrame }
	local s = math.sin(t * BEAT)
	local a, b = math.max(0, s), math.max(0, -s)
	return {
		-- both arms up, one always higher than the other
		LeftShoulder = ang((1.9 + a * 0.9) * k, 0, -0.35 * k),
		RightShoulder = ang((1.9 + b * 0.9) * k, 0, 0.35 * k),
		LeftElbow = ang(0.7 * b * k, 0, 0),
		RightElbow = ang(0.7 * a * k, 0, 0),
		LeftHip = ang(0.75 * a * k, 0, -0.1 * k),
		RightHip = ang(0.75 * b * k, 0, 0.1 * k),
		LeftKnee = ang(-0.95 * a * k, 0, 0),
		RightKnee = ang(-0.95 * b * k, 0, 0),
	}
end

function Dance.own(t: number, k: number): (number, number)
	return math.sin(t * BEAT) * 0.07 * k, math.abs(math.cos(t * BEAT)) * 0.22 * k
end

return Dance
