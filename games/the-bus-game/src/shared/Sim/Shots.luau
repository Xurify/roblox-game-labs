--!strict
--[[ Shots: the lines the camera moves along, and when things happen on the way. Only numbers, so that the tests can walk
along them. The bus stands at 0,0,0 and faces -Z, its door is at x 6.5, z -16.
A key is { seconds, camera x y z, what it looks at x y z, field of view }. ]]
local Shots = {}

-- the title: low in front of the bus, the sign over the windscreen above the middle
Shots.TITLE = { 6.4, 2.3, -40.5, 0.9, 5.7, -22, 56 }

local T = Shots.TITLE
Shots.ENTER = {
	length = 5.4,
	enter = 0.9, -- seconds until the picture is on the track
	leave = 1.15, -- seconds from the track to the player's own head
	door = 1.95,
	step = 3.75,
	keys = {
		{ 0, T[1], T[2], T[3], T[4], T[5], T[6], T[7] },
		{ 1.05, 7.4, 7.4, -34.5, 0.9, 8.4, -23.8, 57 },
		{ 2.05, 14.4, 6.6, -27.6, 5.6, 6, -17.2, 62 },
		{ 2.95, 15.6, 4.7, -18.6, 5.6, 4.7, -15.9, 66 },
		{ 3.7, 11, 4.4, -16.2, 1, 5, -15.9, 68 },
		{ 4.35, 5, 5.3, -15.9, -3, 5, -15.8, 70 },
		{ 5.4, 1, 5.4, -14.6, -5, 5, -19, 70 },
	} :: { any },
	-- somebody asked for less movement: a short way, straight on
	calm = {
		{ 0, T[1], T[2], T[3], T[4], T[5], T[6], T[7] },
		{ 1.4, T[1], T[2], T[3] + 1.5, T[4], T[5], T[6], T[7] },
	} :: { any },
}

-- out of the back window at somebody who stays behind
Shots.TAIL = {
	length = 6,
	from = 0.2,
	enter = 1.5,
	leave = 1.2,
	gone = 4.1,
	keys = {
		{ 0, -1.2, 6.2, 17.5, 1.5, 4.6, 40, 68 },
		{ 1.1, -1.75, 6.6, 22.3, 4, 2.4, 52, 60 },
		{ 4.2, -1.75, 6.7, 22.5, 3.4, 2.2, 90, 42 },
		{ 6, -1.7, 6.7, 22, 3, 2.4, 90, 46 },
	} :: { any },
}

-- the end of a night, in seconds after the server says so. The camera goes to the place of the mirror and looks back through
-- the bus, where the lamps go out one after the other
Shots.LOST = {
	enter = 0.85,
	first = 0.7, -- the lamp at the back
	gap = 0.22,
	last = 2.1, -- the one over the wheel
	swap = 2.52, -- nothing can be seen any more
	match = 2.86,
	light = 3.45,
	length = 4.3,
	keys = {
		{ 0, 1.9, 5.7, -20.6, -1.4, 5.1, -9, 74 },
		{ 1.5, 1.5, 5.9, -20.2, -1.8, 5.5, -11, 68 },
		{ 2.6, 0.7, 6.1, -19.2, -2.4, 6.1, -14, 58 },
	} :: { any },
}

return Shots
