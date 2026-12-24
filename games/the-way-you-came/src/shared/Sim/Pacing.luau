--!strict
-- Pure pacing model, testable in Lune: no Roblox globals, every input passed in.
-- Given ordered session beats, reports when the first action and reward land
-- and the longest stretch with nothing happening.

export type Beat = { at: number, kind: "action" | "reward" | "unlock" }
export type Summary = { firstAction: number?, firstReward: number?, longestGap: number }

local Pacing = {}

function Pacing.summarize(beats: { Beat }): Summary
	local firstAction: number? = nil
	local firstReward: number? = nil
	local longestGap, last = 0, 0
	for _, beat in beats do
		if beat.kind == "action" and firstAction == nil then
			firstAction = beat.at
		elseif beat.kind == "reward" and firstReward == nil then
			firstReward = beat.at
		end
		longestGap = math.max(longestGap, beat.at - last)
		last = beat.at
	end
	return { firstAction = firstAction, firstReward = firstReward, longestGap = longestGap }
end

return Pacing
