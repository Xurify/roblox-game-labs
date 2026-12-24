--!strict
--[[ Star: whom the kids draw after a trip, and what the others are thanked for (docs/design.md, "The break at Lou's").
Never a ranking with numbers and never a bad word: everybody is good at something. No Roblox globals.

  local star, thanks = Star.pick(helps, order, last?)
  helps = { [user]: { [what]: number } }  counted by Sim/Trip, in the units of WORTH
  last  = { user, what }                  who had the drawing after the trip before ]]
local Star = {}

export type Drawing = { user: number, what: string }

-- so much of it is a good trip's work. It makes a minute at the wheel and two caught aliens comparable
Star.WORTH = {
	driver = 130, -- seconds at the wheel on the road
	blankets = 4, -- given to a cold kid, half for hanging one up
	cocoa = 4,
	catcher = 3, -- found, boxed
	comfort = 3, -- sat beside, stepped between
	fixer = 3, -- tree and mud, puddles, windows, the lever, fire
	rescuer = 3, -- caught at the kerb, fetched from under the tree
	lamps = 2,
	friend = 1, -- got somebody up
	song = 1.5,
	sleep = 1, -- carried a sleeping kid to its door
} :: { [string]: number }
-- when two are equal: the rarer deed first
Star.ORDER =
	{ "sleep", "friend", "catcher", "rescuer", "song", "fixer", "lamps", "comfort", "cocoa", "blankets", "driver" }
Star.COUNTS = 0.3 -- so much of a good trip's work and it is one of the ways somebody helped

-- how much of everything, in how many different ways, and what most
local function sum(h: { [string]: number }?, not_: string?): (number, number, string)
	local all, ways, best, most = 0, 0, "passenger", 0
	for _, what in Star.ORDER do
		local k = (h and h[what] or 0) / Star.WORTH[what]
		if k >= Star.COUNTS then
			ways += 1
		end
		all += math.min(k, 1.5)
		-- the same drawing twice in a row only when there is nothing else to draw
		local shown = if what == not_ then k * 0.4 else k
		if k >= Star.COUNTS * 0.5 and shown > most then
			best, most = what, shown
		end
	end
	return all, ways, best
end

function Star.pick(
	helps: { [number]: { [string]: number } },
	order: { number },
	last: Drawing?
): (Drawing?, { [string]: string })
	local thanks: { [string]: string } = {}
	local star: Drawing? = nil
	local top = -math.huge
	for _, user in order do
		local all, ways, what = sum(helps[user], if last and last.user == user then last.what else nil)
		thanks[tostring(user)] = what
		-- the most different ways; one way less is still close, and then it goes to who did not have it last time
		local k = ways + math.min(all, 9) * 0.1 - (if last and last.user == user then 1.5 else 0)
		if k > top then
			top, star = k, { user = user, what = what }
		end
	end
	if star then
		thanks[tostring(star.user)] = nil
	end
	return star, thanks
end

return Star
