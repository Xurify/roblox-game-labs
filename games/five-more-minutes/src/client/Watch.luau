--!strict
-- What the client knows right now, in one place, so that play-test routes and the tester list can read it.
local Watch = {
	phase = "none", -- "title" "home" "fall" "dream" "wake"
	origin = Vector3.zero,
	alarm = 30,
	t = 0, -- seconds since the dream began
	layer = 0,
	profile = nil :: any,
	result = nil :: any,
	hold = nil :: string?, -- what is in your hands
	offer = nil :: string?, -- what the button would do: "pull", "take", "put"
	offerThing = nil :: any,
	hidden = false,
	caught = false,
	testing = false, -- the tester list is open and has the mouse
	beats = {} :: { { t: number, what: string, detail: any } },
}
function Watch.log(what: string, detail: any?)
	table.insert(Watch.beats, { t = os.clock(), what = what, detail = detail })
	if #Watch.beats > 400 then
		table.remove(Watch.beats, 1)
	end
end
return Watch
