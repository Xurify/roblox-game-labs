--!strict
-- Server clock with a Studio-only offset so the Tester Panel can skip time.
-- Every timer (events, merchant, refinery, royalties, lab) reads Clock.now().
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Clock = {}

local offset = 0

function Clock.now(): number
	return workspace:GetServerTimeNow() + offset
end

function Clock.offset(): number
	return offset
end

function Clock.skip(seconds: number)
	offset += seconds
	ReplicatedStorage:SetAttribute("ClockOffset", offset)
end

ReplicatedStorage:SetAttribute("ClockOffset", 0)

return Clock
