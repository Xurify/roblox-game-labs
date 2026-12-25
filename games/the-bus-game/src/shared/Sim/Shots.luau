--!strict
--[[ Shots: the lines the camera moves along. Only numbers, so that the tests can walk along them. The bus stands at 0,0,0 and
faces -Z, its door is at x 9, z -16, the wheel at x -5.2, z -17.1.
A key is { seconds, camera x y z, what it looks at x y z, field of view }. ]]
local Shots = {}

-- the title: from the middle of the aisle, all the bus in front of you and the painted gate behind the windscreen
Shots.TITLE = { 1.1, 5.9, 8.5, 0.2, 5.5, -22, 66 }

-- a button is pressed: down the aisle, around the back of the driver's seat, into it
-- the same title from outside: the bus at the right, room for the name of the game at the left
Shots.OUTSIDE = { -20, 4.6, -66, 17, 11.5, -8, 44 }
Shots.ENTER = {
	length = 2.1,
	enter = 0.45, -- seconds until the picture is on the track
	leave = 0.95, -- seconds from the track to the player's own head
	keys = {
		{ 0, 1.1, 5.9, 7, 0.2, 5.5, -22, 66 },
		{ 0.8, 1.2, 5.9, -7, -1.2, 5.4, -24, 70 },
		{ 1.35, 5, 5.6, -14.6, -4, 5.2, -20, 72 },
		{ 2.1, 16, 3.8, -4.5, 37, 6.2, -24, 70 },
	} :: { any },
	-- somebody asked for less movement: a short way, straight on
	calm = {
		{ 0, 1.1, 5.9, 7, 0.2, 5.5, -22, 66 },
		{ 1.75, 1.1, 5.9, 5.5, 0.2, 5.5, -22, 68 },
	} :: { any },
}

-- the bus becomes a boat: for a moment you stand in the river and look at it. Nobody loses the wheel meanwhile
Shots.BOAT = {
	length = 4.6,
	enter = 0.85,
	leave = 1.1,
	keys = {
		{ 0, -15, 7.6, -30, -2, 1.5, -10, 66 },
		{ 1, -24, 4.6, -33, -1, 0.2, -6, 54 },
		{ 3.4, -29.5, 3.6, -26, -1, 1, -2, 50 },
		{ 4.6, -24, 5, -25, -3, 3, -12, 58 },
	} :: { any },
}

-- the balloon fills: from the kerb in front of the bus back along the street and up, until all of it is in the picture against the
-- sky. Always over the cobbles: beside them stand trees and houses
Shots.BLIMP = {
	length = 5.4,
	enter = 0.85,
	leave = 1.1,
	keys = {
		{ 0, 12, 4.4, -32, 0, 9, -6, 62 },
		{ 1.4, 11.5, 5, -44, 0, 15, -2, 62 },
		{ 3.6, 9, 6.5, -58, 0, 19, 0, 62 },
		{ 5.4, 5, 9, -66, 0, 19, 0, 60 },
	} :: { any },
}

-- trip 20: the ship with whoever goes along, from the roadside and then up after it (client/Stories/Kyuti has the way it takes)
Shots.WRECK = {
	length = 6.4,
	enter = 0.7,
	leave = 1,
	keys = {
		{ 0, 16.5, 4.6, -30, 5, 12, -76, 60 },
		{ 1.7, 16.5, 4.8, -29, -2, 24, -90, 58 },
		{ 4.2, 16, 5, -27, -28, 90, -200, 56 },
		{ 6.4, 15.5, 5.2, -26, -42, 130, -270, 54 },
	} :: { any },
}

-- a rope pulls you in: from where you stood, in a bow, through the door
Shots.ROPE = { length = 0.95, enter = 0.12, leave = 0.4, high = 4.2 }

return Shots
