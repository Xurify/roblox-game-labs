--!strict
-- Every place the rides go through, in one file: when the town or the room is built differently, only change this.
-- A key is { second, where the camera is, what it looks at, field of view }.
local v3 = Vector3.new
local Spots = {}
-- the matchbox of the title lies here, its label towards the gate. Through its tray you see the town
Spots.Title = CFrame.lookAt(v3(486, 6.8, 150), v3(440, 6.6, 150)) * CFrame.Angles(0, math.pi, 0)
Spots.Gate = v3(480, 0, 150)
Spots.Town = v3(524, 4.5, 150)
Spots.Meet = v3(508, 0, 143) -- empty hands: the town comes to you here, in the free half of the picture
Spots.Wide = 28
Spots.Nearest = 487 -- the camera never stands nearer to the gate than this: two pencils and a ruler on top, at 479
-- the town is a valley with houses on its sides: pulls a place back to the flat middle, r studs wide on each side
function Spots.valley(p: Vector3, r: number): Vector3
	local middle = v3(math.min(p.X, 546), p.Y, 150)
	local d = p - middle
	return if d.Magnitude > r then middle + d.Unit * r else p
end
-- title to playing: into the box, once round in the town, out through the little door, along the floor, and up
Spots.Into = {
	{ 0.8, v3(484.5, 6.6, 150), v3(520, 5.6, 150), 54 },
	{ 1.5, v3(492, 5.4, 148.5), v3(516, 4.6, 156), 62 },
	{ 2.1, v3(496.5, 4.4, 150), v3(503, 4, 166), 66 },
	{ 2.7, v3(493, 3.5, 151.6), v3(478, 3.2, 159), 66 },
	{ 3.2, v3(483, 2.4, 150.4), v3(462, 1.8, 150), 68 },
	{ 3.7, v3(464, 1.5, 150), v3(440, 1.6, 149), 72 },
	{ 4.15, v3(438, 2.4, 145), v3(404, 3, 126), 74 },
	{ 4.75, v3(386, 4.2, 112.5), v3(330, 3.6, 78), 74 },
	{ 5.35, v3(306, 3.4, 74), v3(250, 3.1, 70), 74 },
	{ 5.85, v3(246, 3.1, 70), v3(196, 4.2, 73), 74 },
	{ 6.35, v3(190, 5, 74.5), v3(132, 6.4, 78), 72 },
	{ 6.8, v3(137, 5.8, 77), v3(88, 16, 86), 71 },
	{ 7.25, v3(108, 11.5, 78), v3(62, 28, 94), 70 },
	{ 7.8, v3(105, 36, 78), v3(58, 34, 97), 70 },
	{ 8.4, v3(112, 50, 78), v3(58, 34, 98), 70 },
} :: { { any } }
-- Again: one movement backwards, until the whole room is in the picture and you stand there big
Spots.Back = {
	{ 0.8, v3(489, 4.4, 150), v3(520, 4, 150), 62 },
	{ 1.3, v3(474, 1.8, 150), v3(500, 2.4, 150), 68 },
	{ 1.65, v3(458, 1.5, 150), v3(480, 1.7, 150), 72 },
	{ 2.1, v3(432, 2.4, 143), v3(456, 1.7, 150), 74 },
	{ 2.7, v3(372, 4, 104), v3(420, 2.6, 136), 74 },
	{ 3.2, v3(306, 3.4, 74), v3(362, 3.4, 100), 74 },
	{ 3.6, v3(248, 3.1, 70), v3(300, 3.2, 74), 74 },
	{ 4.1, v3(190, 4.6, 74), v3(246, 3.8, 71), 74 },
	{ 4.6, v3(142, 6.4, 77), v3(200, 4.6, 74), 72 },
	{ 5.0, v3(106, 13, 75), v3(168, 7, 82), 72 },
	{ 5.55, v3(78, 36, 66), v3(140, 14, 92), 72 },
	{ 6.1, v3(52, 50, 50), v3(80, 32, 96), 72 },
	{ 6.8, v3(84, 53, 46), v3(62, 36, 97), 71 },
	{ 7.5, v3(112, 51, 76), v3(58, 34, 98), 70 },
} :: { { any } }
-- the little door: splinters, dark, then the lights
Spots.Through = {
	{ 0.7, v3(455, 1.7, 150), v3(470, 1.6, 150), 74 },
	{ 1.6, v3(465, 1.6, 150), v3(486, 2.2, 150), 72 },
	{ 2.5, v3(474.2, 2.7, 150), v3(500, 5.2, 150), 66 },
	-- under the ruler (8.3 high), then up
	{ 3.7, v3(482.5, 5.4, 150), v3(520, 7.5, 150), 62 },
	{ 5.4, v3(492, 12, 150), v3(520, 6, 150), 58 },
} :: { { any } }
-- the door has closed and you are somewhere in the house: up, along the way home, and in
function Spots.late(from: Vector3): { { any } }
	local keys: { { any } } = {}
	local t = 0
	local at = from
	local function to(p: Vector3, f: Vector3)
		t += math.clamp((p - at).Magnitude / 140, if t == 0 then 1 else 0.6, 1.5)
		at = p
		table.insert(keys, { t, p, f, 72 })
	end
	if from.X > 246 and from.X < 358 and from.Z < 50 then
		-- behind the wall: along it, and out through the crack under the stairs
		if from.Z < 27 then
			to(v3(math.max(from.X, 351), 2, 24.5), v3(351, 2, 44))
		end
		to(v3(351, 2, 40), v3(353, 2.4, 70))
		to(v3(354, 3, 68), v3(400, 4, 108))
		to(v3(402, 5.6, 112), v3(440, 2.4, 146))
	elseif from.X < 236 then
		to(v3(math.min(from.X + 20, 190), math.max(from.Y, 24), from.Z + (73 - from.Z) * 0.6), v3(230, 6, 72))
		to(v3(210, 4.4, 72), v3(250, 3.1, 70))
		to(v3(250, 3.1, 70), v3(310, 3.4, 76))
	end
	if from.X < 380 and (from.Z > 50 or from.X < 246) then
		to(v3(math.max(330, from.X + 20), 5, 90), v3(420, 2, 140))
	end
	if from.X < 436 then
		to(v3(428, 3, 144), v3(454, 1.8, 150))
		to(v3(441, 2, 149.8), v3(464, 1.6, 150))
	end
	for _, k in Spots.Through do
		table.insert(keys, { t + k[1] + 0.2, k[2], k[3], k[4] })
	end
	return keys
end
return Spots
