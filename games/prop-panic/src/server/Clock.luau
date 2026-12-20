--!strict
-- Server clock with a tester offset, so +1 h / +1 day skips move merchant
-- rotations, crate timers, day-4 unlocks and hourly events together.

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Clock = {}
local offset = 0

function Clock.now(): number
	return Workspace:GetServerTimeNow() + offset
end

function Clock.skip(seconds: number)
	offset += seconds
	ReplicatedStorage:SetAttribute("ClockOffset", offset)
end

function Clock.offset(): number
	return offset
end

ReplicatedStorage:SetAttribute("ClockOffset", 0)

return Clock
