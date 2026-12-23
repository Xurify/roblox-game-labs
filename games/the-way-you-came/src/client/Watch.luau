--!strict
-- What the client knows right now, in one place, so that play-test routes and the tester panel can read it.
local Watch = {
	state = "title",
	built = nil :: any,
	landing = nil :: any,
	behind = {} :: { [number]: any },
	floor = 0,
	began = 0, -- server time of your first step on this floor
	hasKey = false,
	signs = {} :: { { t: number, kind: string } },
	loads = {} :: { number }, -- seconds each floor took to build
	target = nil :: any,
	title = nil :: any,
}
function Watch.sign(kind: string)
	table.insert(Watch.signs, { t = workspace:GetServerTimeNow(), kind = kind })
end
return Watch
