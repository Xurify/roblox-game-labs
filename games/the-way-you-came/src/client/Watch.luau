--!strict
-- What the client knows right now, in one place, so that play-test routes and the tester list can read it.
--   Watch.state   "title" "building" "in" (porch and house) "choose" (One more?) "caught" "out"
--   Watch.world   the World of this night, or nil; Watch.path = your walk since the doorstep { { t, x, z } }
--   Watch.log(what, detail)   remembers a beat with its time; Watch.beats
local Watch = {
	state = "title",
	world = nil :: any,
	plan = nil :: any,
	profile = nil :: any,
	result = nil :: any, -- of the night you just won
	trip = nil :: any, -- the server's last "trip": who you fetch now, when it is not the first of the night
	trips = {} :: { any }, -- everybody you went in for tonight, in order: { name, colour, x, z, most }
	began = nil :: number?, -- server time of your first step into the house
	path = {} :: { { number } },
	target = nil :: string?, -- what the one button would do: "lever", "trap", "dance"
	lifted = false, -- night 1: the crate in the first doorway is gone
	strayed = false, -- nights 2 and 3: you are in the room that is not part of the house
	freed = false, -- night 2: through the right door, on your way out
	danced = 0, -- how often you danced tonight
	testing = false, -- the tester list is open and has the mouse
	beats = {} :: { { t: number, what: string, detail: any } },
}
function Watch.log(what: string, detail: any?)
	table.insert(Watch.beats, { t = workspace:GetServerTimeNow(), what = what, detail = detail })
	if #Watch.beats > 400 then
		table.remove(Watch.beats, 1)
	end
end
return Watch
