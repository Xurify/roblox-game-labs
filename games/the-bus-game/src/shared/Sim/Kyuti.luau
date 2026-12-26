--!strict
--[[ Kyuti: the steps of Nika's family, of the aliens and of Greta (docs/kyuti-story.md). Only what is said, when and to whom;
Sim/Stories tells it. In these steps the kids are real, so they may talk with contractions.
  cast    who has to ride today: { { home, { kid } } }. on a road they are all on board, at a stop they have just got off there
  from    not before this trip.  after = how many trips lie at least between this step and the one before
  sight   something that everybody on board sees ]]
local Kyuti = {}

local NIKA, LANA, ELFI, JOSIE, GRETA = "kid_53", "kid_56", "kid_57", "kid_59", "kid_51"
local LAKE, FARM, LANTERN = "fam_16", "fam_17", "lantern"
Kyuti.WHO =
	{ nika = NIKA, lana = LANA, elfi = ELFI, josie = JOSIE, greta = GRETA, benno = "kid_58" } :: { [string]: string }
Kyuti.LAKE, Kyuti.FARM = LAKE, FARM

local ALL = { { home = LAKE, kids = { NIKA } }, { home = FARM, kids = { ELFI, JOSIE } } }

-- a quiet talk: she has it in her open paws, and whoever sits down beside her can say something
local function talk(from: number, first: string, give: string, keep: string): any
	return {
		at = "road",
		from = from,
		cast = { { home = LAKE, kids = { NIKA } } },
		alone = NIKA, -- the place beside her stays free
		says = { { 0.5, first, "nika" } },
		ask = { 0.5, 9.4, "talk" },
		reasons = { give = give, keep = keep },
		needs = true,
		keep = 0,
		long = 9.4,
	}
end

Kyuti.LIST = {
	lana = {
		{
			at = "dock",
			from = 2,
			cast = { { home = LAKE, kids = { NIKA, LANA } } },
			says = { { 0.8, "ky_lana_01", "lana" } },
			ask = { 0.8, 9, "clasp" },
			after = { clasp = { 0.4, "ky_lana_02", "lana" } },
			keep = 2.6,
			long = 9,
		},
		{
			at = "road",
			from = 3,
			cast = { { home = LAKE, kids = { LANA } } },
			says = { { 0.4, "ky_lana_03", "lana" } },
			ask = { 1.2, 9, "slow" },
			after = { slow = { 0.8, "ky_lana_04", "lana" } },
			keep = 8.5,
			long = 9,
		},
		{
			at = "road",
			from = 5,
			cast = { { home = LAKE, kids = { NIKA, LANA } } },
			says = { { 0.4, "ky_lana_05", "lana" }, { 2.8, "ky_lana_06", "nika" } },
			ask = { 1.5, 9.6, "tape" },
			needs = true,
			after = { tape = { 0.8, "ky_lana_07", "lana" } },
			keep = 0,
			long = 9.6,
		},
		{
			at = "road",
			from = 7,
			cast = { { home = LAKE, kids = { LANA } } },
			says = { { 0.4, "ky_lana_08", "lana" } },
			ask = { 1, 9.6, "hang" },
			needs = true,
			after = { hang = { 0.8, "ky_lana_09", "lana" } },
			keep = 0,
			long = 9.6,
		},
		{
			at = "rescue",
			from = 8,
			cast = { { home = LAKE, kids = { LANA } } },
			aboard = true,
			says = { { 0.4, "ky_lana_10", "lana" } },
			ask = { 3.2, 10.4, "lamp" },
			needs = true,
			after = { lamp = { 0.8, "ky_lana_11", "lana" } },
			keep = 0,
			long = 9.4,
		},
	},
	nika = {
		talk(10, "ky_nika_01", "ky_nika_02", "ky_nika_03"),
		talk(11, "ky_nika_04", "ky_nika_05", "ky_nika_06"),
		talk(12, "ky_nika_07", "ky_nika_08", "ky_nika_09"),
		-- the fork at Apple Hill. What follows is `farm` or `on`
		{
			at = "road",
			from = 13,
			cast = ALL,
			order = true, -- the farm comes before her own door, and this is the road to it
			says = {},
			ask = { 0.5, 4.4, "fork" },
			needs = true,
			keep = 0,
			long = 4.4,
			farm = {
				at = "farm",
				off = { ELFI, JOSIE },
				says = { { 0.9, "ky_farm_01", "elfi" }, { 2.9, "ky_farm_02", "josie" } },
				keep = 3,
				long = 8,
			},
			on = {
				at = "road",
				says = {
					{ 0.5, "ky_ride_01", "nika" },
					{ 2.3, "ky_ride_02", "elfi" },
					{ 4, "ky_ride_03", "josie" },
					{ 5.6, "ky_ride_04", "elfi" },
				},
				keep = 5.7,
				long = 8,
			},
		},
		-- the storm: Benno hums. `back` = she has given it back
		{
			at = "road",
			from = 15,
			after_ = 1,
			cast = ALL,
			says = { { 4.4, "ky_song_01", "nika" }, { 7, "ky_song_02", "elfi" } },
			keep = 7,
			long = 11,
			back = {
				at = "farm",
				from = 15,
				after_ = 1,
				cast = { { home = FARM, kids = { ELFI } } },
				off = { ELFI },
				says = { { 3.6, "ky_song_02", "elfi" } },
				keep = 3.6,
				long = 8,
			},
		},
		{
			at = "road",
			from = 16,
			after_ = 1,
			cast = ALL,
			says = { { 3.4, "ky_told_01", "elfi" }, { 6, "ky_told_02", "elfi" } },
			keep = 6,
			long = 9.6,
			back = {
				at = "road",
				from = 16,
				after_ = 1,
				cast = ALL,
				beside = { NIKA, ELFI }, -- she sits down next to her today
				says = { { 1.4, "ky_told_03", "elfi" }, { 4.6, "ky_told_01", "elfi" } },
				keep = 4.6,
				long = 9,
			},
		},
	},
	greta = {
		{
			at = "road",
			from = 21,
			cast = { { home = LANTERN, kids = { GRETA } } },
			says = { { 0.4, "ky_greta_01", "greta" } },
			ask = { 0.8, 9.6, "proof" },
			needs = true,
			after = { proof = { 0.6, "ky_greta_02", "greta" } },
			keep = 0,
			long = 9.6,
		},
		{
			at = "road",
			from = 21,
			cast = { { home = LANTERN, kids = { GRETA } } },
			says = { { 0.4, "ky_greta_03", "greta" } },
			ask = { 0.8, 9.6, "dark" },
			needs = true,
			after = { dark = { 1.8, "ky_greta_04", "greta" } },
			keep = 0,
			long = 9.6,
		},
		{
			at = "road",
			from = 21,
			cast = { { home = LANTERN, kids = { GRETA } } },
			says = { { 0.4, "ky_greta_05", "greta" } },
			ask = { 0.8, 9.6, "drawing" },
			needs = true,
			after = { drawing = { 1, "ky_greta_06", "greta" } },
			keep = 0,
			long = 9.6,
		},
	},
	sky = {
		{ at = "road", from = 3, sight = "moon", says = { { 4, "ky_sky_01", "someone" } }, keep = 6, long = 9.5 },
		{ at = "road", from = 6, sight = "bale", says = {}, keep = 6, long = 10 },
		{ at = "road", from = 9, sight = "polite", says = { { 5.6, "ky_sky_02", "boss" } }, keep = 6, long = 10 },
		{ at = "road", from = 13, sight = "face", says = { { 6.4, "ky_sky_03", "someone" } }, keep = 6, long = 10 },
		{ at = "school", from = 17, sight = "line", says = { { 5.6, "ky_sky_04", "marge" } }, keep = 5, long = 9 },
	},
	benno = {
		{
			at = "farm",
			from = 21,
			cast = { { home = FARM, kids = { ELFI } } },
			off = { ELFI },
			says = { { 2.6, "ky_benno_01", "elfi" }, { 4.8, "ky_benno_02", "benno" } },
			keep = 4.8,
			long = 9,
		},
	},
} :: { [string]: { any } }

-- What she says at the fork: what she wants, or that she cannot decide, and once when the driver takes the other road
Kyuti.WISH = { give = "ky_fork_01", keep = "ky_fork_02", none = "ky_fork_03" } :: { [string]: string }
Kyuti.AGAINST = { farm = "ky_fork_04", on = "ky_fork_05" } :: { [string]: string }
Kyuti.SURE = 4 -- the crew has said the same thing so much more often: then the driver does not change her mind

-- where the bus went, what she wanted and how sure she was -> "back" or "keep"
function Kyuti.decide(road: string, lean: number): string
	if math.abs(lean) >= Kyuti.SURE then
		return if lean > 0 then "back" else "keep"
	end
	return if road == "farm" then "back" else "keep"
end
function Kyuti.wish(lean: number): string?
	return if lean > 0 then "give" elseif lean < 0 then "keep" else nil
end

-- Somebody who has seen it can tell somebody. Marge's answers get slower, from the first sighting to the last; when trip 20 is
-- over she says nothing and pours a cocoa
Kyuti.TELL = {
	marge = { "ky_tell_m1", "ky_tell_m2", "ky_tell_m3", "ky_tell_m4", "ky_tell_m5" },
	boss = { "ky_tell_b1", "ky_tell_b2", "ky_tell_b3" },
	june = { "ky_tell_j1", "ky_tell_j2", "ky_tell_j3" },
} :: { [string]: { string } }
Kyuti.SLOW = { 0.6, 1, 1.6, 2.4, 3.4 } -- seconds until Marge says it
-- What the town says instead, now and then on an ordinary road and at the gas station
Kyuti.TOWN =
	{ radio = { "rad_town_01", "rad_town_02", "rad_town_03" }, june = { "jun_town_01", "jun_town_02", "jun_town_03" } }

-- What Josie makes of it, a little bigger every time; and how long it takes until Elfi says "Right."
function Kyuti.claim(talks: number, choice: string?, trip: number): (string?, string?, number)
	if talks >= 6 or trip < 10 then
		return nil, nil, 0 -- the first trips are Lana's
	elseif choice == "back" then
		return "k_elfi_07", "k_josie_01", 7
	elseif talks >= 3 then
		return "k_elfi_01", "k_josie_07", 6.4
	elseif talks >= 1 then
		return "k_elfi_01", "k_josie_06", 5.2
	end
	return "k_elfi_01", nil, 4
end

return Kyuti
