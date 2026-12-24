--!strict
-- Every number of the rules. Shared by server, client and tests. No Roblox globals in here.
local Config = {
	Title = "Set the Alarm",
	Build = "first1",

	-- the alarm, in seconds
	AlarmMin = 30,
	AlarmMax = 180,
	AlarmStep = 15,
	Layer = 30, -- the dream sinks one layer every 30 s
	Ring = 10, -- the last seconds: everybody hears the alarm, and they all come

	-- the way down and up
	FallFirst = 7.5, -- the very first time
	Fall = 5.5,
	FallAgain = 4.2, -- after a night with empty hands: another try should be quick
	Wake = 5, -- with something in your hands
	WakeEmpty = 2.8,
	Skip = 0.9, -- any key on the way down or up: the rest goes by this fast
	Wait = 8, -- with friends: this long after the first one lies down, everybody falls asleep

	-- you
	Walk = 17,
	Speed = { small = 16, medium = 12.5, great = 8, pair = 13 }, -- pair: two carry one great thing
	Sneak = 0.5,
	Reach = 7, -- to take a thing, or to pull a friend out
	ReachSlack = 4, -- the server allows this much more, for the way the message takes

	-- the one who tucks in
	Tuckers = { 1, 2, 4, 4, 5, 6 }, -- in each layer
	TuckSpeed = 9.6, -- in the first layer
	TuckFaster = 0.38, -- more in each layer below
	TuckDrift = 0.85, -- of that when it has heard nothing
	TuckTurn = 1.7, -- radians a second
	Hear = 58, -- hears you walk
	HearSneak = 17,
	FirstKind = 0.6, -- the very first dream: hears less and is slower
	Catch = 4.5,
	Lull = 1.8, -- they stand still while a new layer comes up
	TuckTime = 2.6, -- from its arms to your own bed
	Rescue = 10, -- with friends: this long to pull somebody out

	-- the dream
	Radius = 150,
	Things = 7, -- lie in each layer
	EarlyAt = 13, -- this long after a layer began, one thing of the next layer comes up, far away
	EarlyStays = 12, -- and goes under again
	Folds = 8, -- to hide under, in each layer
	FoldReach = 4.6,
	FoldLasts = 10, -- seconds of hiding, then it lies flat
	Still = 0.7, -- this long without moving, and you lie down under it
	Seen = 11, -- too late to hide when one is this close

	Players = 4,
}

function Config.layers(alarm: number): number
	return math.ceil(alarm / Config.Layer - 1e-6)
end

-- 90 -> "1:30"
function Config.clock(s: number): string
	local n = math.max(0, math.ceil(s - 1e-6))
	return string.format("%d:%02d", n // 60, n % 60)
end

-- any number becomes an alarm the clock can be set to
function Config.alarm(v: any): number?
	if type(v) ~= "number" or v ~= v then
		return nil
	end
	local s = math.floor(v / Config.AlarmStep + 0.5) * Config.AlarmStep
	return math.clamp(s, Config.AlarmMin, Config.AlarmMax)
end

return Config
