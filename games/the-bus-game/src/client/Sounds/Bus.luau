--!strict
--[[ Bus: what every action of a trip sounds like. The names are the ones the parts ask for with kit.sound (docs/contract.md);
the table in docs/decisions-feel.md says what belongs to which action.
Loudness as in Recipes.luau: 1 = the door slams, 0.3 = something in your paws, 0.1 = a step.
Every recipe has at least two recordings or a jitter, so nothing sounds the same twice. ]]
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Kit = require(script.Parent.Parent.SoundKit)
type Recipe = Kit.Recipe
type Layer = Kit.Layer

local FRONT = Vector3.new(0, 0.5, -26)

-- ---------------------------------------------------------------- the tune of the bus, on a music box
-- four recorded notes of one music box, each turned a little up or down: { recording, its own note in half steps above E5 }
local BOX = { { "note_gs", 4 }, { "note_b", 7 }, { "note_ds", 11 }, { "note_gs2", 16 } }
local function note(half: number, at: number, vol: number?): Layer
	local best, far = BOX[1], 99
	for _, b in BOX do
		local d = math.abs(half - b[2])
		if d < far then
			best, far = b, d
		end
	end
	return { s = best[1], at = at, vol = vol or 0.2, pitch = 2 ^ ((half - best[2]) / 12) }
end
-- list = { half steps, beats later, half steps, beats later ... }
local function tune(list: { number }, beat: number, vol: number?, start: number?): { Layer }
	local layers: { Layer } = {}
	local t = start or 0
	for i = 1, #list, 2 do
		table.insert(layers, note(list[i], t, vol))
		t += list[i + 1] * beat
	end
	return layers
end
local function add(a: { Layer }, b: { Layer }): { Layer }
	for _, l in b do
		table.insert(a, l)
	end
	return a
end
-- G B C B | G E F .. | G B C E' | D B E'     (E major: 0 2 4 5 7 9 11 12)
local TUNE = { 4, 1, 7, 1, 9, 1, 7, 1, 4, 1, 0, 1, 2, 2, 4, 1, 7, 1, 9, 1, 12, 1, 11, 1, 7, 1, 12, 2 }

local Bus: { [string]: Recipe } = {
	-- ------------------------------------------------------------ the bus
	bus_door_open = {
		once = "dooropen",
		gap = 0.8,
		reach = 90,
		layers = {
			{ s = "doorclunk", vol = 0.3 },
			{ s = "doorair", vol = 0.4, at = 0.05, fall = 0.2 },
			{ s = "doorclunk", vol = 0.42, at = 0.62, pitch = 0.92 },
		},
	},
	bus_door_shut = {
		once = "doorshut",
		gap = 0.8,
		reach = 90,
		layers = { { s = "doorhiss", vol = 0.3 }, { s = "doorslam", vol = 0.5, at = 0.36 } },
	},
	bus_horn = { gap = 0.5, reach = 300, jitter = 0.03, duck = 0.4, layers = { { s = "horn", vol = 0.62 } } },
	-- it sinks into its springs when it stands
	bus_dip = {
		on = "cabin",
		gap = 2,
		jitter = 0.08,
		layers = { { s = "bench", vol = 0.16, pitch = 0.72 }, { s = "windowshake", vol = 0.12, at = 0.08 } },
	},
	bus_down = {
		on = "cabin",
		gap = 2,
		group = "big",
		layers = {
			{ s = "windowboom", vol = 0.55, pitch = 0.8 },
			{ s = "bench", vol = 0.4, at = 0.08, pitch = 0.7 },
			{ s = "cups", vol = 0.3, at = 0.12 },
			{ s = "airbrake", vol = 0.4, at = 0.55, low = 6000 },
		},
	},
	engine_rev = {
		on = "cabin",
		gap = 3,
		layers = { { s = "lever", vol = 0.26, pitch = 0.82, low = 4500 }, { s = "airbrake", vol = 0.26, at = 0.15, cut = 0.6 } },
	},
	step_in = {
		gap = 0.5,
		jitter = 0.08,
		layers = { { s = "plank", vol = 0.2, pitch = 0.8 }, { s = "creak", vol = 0.12, at = 0.1 } },
	},
	step_out = {
		gap = 0.5,
		jitter = 0.08,
		layers = { { s = "creak", vol = 0.12 }, { s = "puddle", vol = 0.2, at = 0.16, pitch = 0.8 } },
	},
	bump = {
		on = "cabin",
		gap = 0.4,
		jitter = 0.07,
		tire = 0.6,
		layers = {
			{ s = "thud", vol = 0.42, pitch = 0.72 },
			{ s = "windowshake", vol = 0.26, at = 0.04 },
			{ s = "bench", vol = 0.3, at = 0.1 },
			{ s = "cups", vol = 0.18, at = 0.12, chance = 0.6 },
		},
	},
	point = { gap = 0.15, jitter = 0.08, layers = { { s = "pop", vol = 0.2, pitch = 0.9 }, { s = "pat", vol = 0.16, at = 0.02 } } },
	no = { group = "ui", gap = 0.35, layers = { { s = "knob", vol = 0.16, pitch = 0.7 }, { s = "knob", vol = 0.12, at = 0.1, pitch = 0.6 } } },
	lamp_on = {
		jitter = 0.05,
		layers = { { s = "screw", vol = 0.2 }, { s = "relay", vol = 0.3, at = 0.12 }, { s = "cup", vol = 0.08, at = 0.14, pitch = 1.5 } },
	},
	lamp_out = {
		group = "sign",
		jitter = 0.06,
		reach = 80,
		layers = { { s = "breaker", vol = 0.42, pitch = 0.95 }, { s = "cup", vol = 0.14, at = 0.03, pitch = 0.7 } },
	},
	window_open = { group = "sign", jitter = 0.06, layers = { { s = "windowboom", vol = 0.36 }, { s = "whoosh", vol = 0.16, at = 0.05, pitch = 0.6 } } },
	window_shut = { jitter = 0.05, layers = { { s = "windowshake", vol = 0.2 }, { s = "thud", vol = 0.3, at = 0.08, pitch = 1.1 } } },
	curtain = { jitter = 0.08, gap = 0.2, layers = { { s = "rings", vol = 0.3 }, { s = "cloth", vol = 0.16, at = 0.05, pitch = 0.8 } } },
	lever_ready = {
		group = "sign",
		gap = 3,
		layers = { { s = "deskbell", vol = 0.34, pitch = 1.2 }, { s = "deskbell", vol = 0.34, at = 0.36, pitch = 1.2 } },
	},
	-- wheels fold up, seven life belts swell, a funnel pops out
	to_boat = {
		on = "cabin",
		group = "big",
		gap = 4,
		duck = 0.35,
		duckFor = 2.5,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.7 },
			{ s = "splashbig", vol = 0.5, at = 0.35, pitch = 0.75 },
			{ s = "rubber", vol = 0.3, at = 0.8, pitch = 0.8 },
			{ s = "airbrake", vol = 0.34, at = 1.1, pitch = 0.8 },
			{ s = "rubber", vol = 0.3, at = 1.9, pitch = 1 },
			{ s = "ratchet", vol = 0.2, at = 2.4 },
			{ s = "rubber", vol = 0.26, at = 3.1, pitch = 1.2 },
			{ s = "pop", vol = 0.5, at = 4.1, pitch = 0.6 },
			{ s = "steam", vol = 0.2, at = 4.3, pitch = 0.8, cut = 1.2, fall = 0.4 },
			{ s = "chorus", vol = 0.2, at = 4.5, pitch = 1.25 },
		},
	},
	to_wheels = {
		on = "cabin",
		group = "big",
		gap = 4,
		layers = {
			{ s = "lever", vol = 0.45, pitch = 0.75 },
			{ s = "airbrake", vol = 0.4, at = 0.4, pitch = 0.7 },
			{ s = "rubber", vol = 0.26, at = 0.9, pitch = 1.1 },
			{ s = "ratchet", vol = 0.22, at = 1.6 },
			{ s = "splashbig", vol = 0.36, at = 2.4, pitch = 0.9 },
			{ s = "thud", vol = 0.4, at = 4.6, pitch = 0.7 },
			{ s = "bench", vol = 0.3, at = 4.7 },
		},
	},
	rope = {
		gap = 0.4,
		jitter = 0.05,
		on = "cabin",
		layers = {
			{ s = "whoosh", vol = 0.4, pitch = 0.75 },
			{ s = "rope", vol = 0.2, at = 0.05, low = 3500, fall = 0.3 },
			{ s = "giggle", vol = 0.2, at = 0.2, pitch = 0.8 },
			{ s = "fall", vol = 0.4, at = 0.86 },
		},
	},
	-- ------------------------------------------------------------ what breaks, and what repairs it
	break_tyre = {
		on = "cabin",
		group = "big",
		layers = { { s = "pop", vol = 0.8, pitch = 0.5 }, { s = "airbrake", vol = 0.4, at = 0.05, pitch = 1.3 }, { s = "thud", vol = 0.4, at = 0.5, pitch = 0.7 }, { s = "windowshake", vol = 0.3, at = 0.55 } },
	},
	break_boil = { on = "cabin", group = "sign", layers = { { s = "steam", vol = 0.36, fall = 0.6 }, { s = "ratchet", vol = 0.14, at = 0.4, pitch = 0.6 } } },
	break_lamps = { on = "cabin", group = "sign", layers = { { s = "crackwood", vol = 0.4 }, { s = "cups", vol = 0.3, at = 0.06, pitch = 1.3 }, { s = "breaker", vol = 0.3, at = 0.3 } } },
	break_door = { group = "sign", reach = 90, layers = { { s = "doorclunk", vol = 0.5, pitch = 0.8 }, { s = "chain", vol = 0.3, at = 0.2 }, { s = "creak", vol = 0.3, at = 0.35, pitch = 0.7 } } },
	kettle_on = { on = "cabin", group = "sign", gap = 4, layers = { { s = "steam", vol = 0.12, pitch = 1.15, rise = 0.8, fall = 0.6 } } },
	kettle_off = { on = "cabin", gap = 2, layers = { { s = "airbrake", vol = 0.2, pitch = 1.4, cut = 0.5, fall = 0.2 } } },
	trouble_done = {
		group = "big",
		gap = 1.5,
		reach = 160,
		layers = add({ { s = "thud", vol = 0.4, pitch = 0.8 }, { s = "chorus", vol = 0.16, at = 0.3, pitch = 1.3 } }, tune({ 4, 1, 7, 1, 12, 1 }, 0.14, 0.24, 0.12)),
	},
	saw = { gap = 0.3, jitter = 0.08, reach = 90, layers = { { s = "saw", vol = 0.36 } } },
	ratchet = { gap = 0.3, jitter = 0.08, reach = 80, layers = { { s = "ratchet", vol = 0.3 } } },
	-- ------------------------------------------------------------ kids. Their voices belong to the figures (Folk/Sounds)
	kid_board = { gap = 0.2, jitter = 0.08, layers = { { s = "plank", vol = 0.2, pitch = 1.35 }, { s = "plank", vol = 0.2, at = 0.17, pitch = 1.45 }, { s = "leather", vol = 0.1, at = 0.1, pitch = 1.3 } } },
	kid_off = { gap = 0.2, jitter = 0.08, layers = { { s = "plank", vol = 0.2, pitch = 1.4 }, { s = "plank", vol = 0.2, at = 0.16, pitch = 1.3 }, { s = "coo", vol = 0.24, at = 0.3, pitch = 1.25 } } },
	-- the best moment of a trip: the family, the window, the stamp, three notes
	kid_home = {
		group = "big",
		gap = 0.6,
		reach = 170,
		jitter = 0.02,
		tire = 0.55,
		layers = add({ { s = "chorus", vol = 0.22, pitch = 1.22, cut = 1.6, fall = 0.6 }, { s = "stampdown", vol = 0.34, at = 0.62 } }, tune({ 4, 1, 7, 1, 12, 2 }, 0.17, 0.3, 0.08)),
	},
	kid_miss = { group = "sign", gap = 0.4, layers = { { s = "gasp", vol = 0.3, pitch = 1.2 }, { s = "whoosh", vol = 0.2, pitch = 0.9 } } },
	kid_missed = { group = "sign", gap = 0.6, layers = { { s = "sigh", vol = 0.3, pitch = 1.4 } } },
	kid_kerb = { gap = 1, jitter = 0.08, reach = 120, layers = { { s = "coo", vol = 0.4, pitch = 1.4 }, { s = "cup", vol = 0.16, at = 0.1, pitch = 1.4 } } },
	kid_in = { gap = 0.3, jitter = 0.06, layers = { { s = "fall", vol = 0.26, pitch = 1.3 }, { s = "coo", vol = 0.3, at = 0.12, pitch = 1.5 } } },
	kid_lift = { gap = 0.5, jitter = 0.05, layers = { { s = "blanket", vol = 0.26, pitch = 0.9 }, { s = "sigh", vol = 0.2, at = 0.25, pitch = 1.5, cut = 0.9, fall = 0.3 } } },
	kid_lay = { gap = 0.5, jitter = 0.05, layers = { { s = "blanket", vol = 0.22 }, { s = "bench", vol = 0.12, at = 0.15 } } },
	kid_wet = { gap = 0.5, layers = { { s = "slosh", vol = 0.3 }, { s = "gasp", vol = 0.2, at = 0.15, pitch = 1.4 } } },
	kid_give = {
		group = "big",
		gap = 1,
		reach = 120,
		layers = add({ { s = "blanket", vol = 0.22, pitch = 0.85 }, { s = "coo", vol = 0.26, at = 0.35, pitch = 0.8 } }, tune({ 12, 1, 11, 1, 7, 1, 4, 2 }, 0.26, 0.2, 0.2)),
	},
	kid_frozen = { group = "sign", gap = 1, layers = { { s = "cups", vol = 0.2, pitch = 1.6 }, { s = "ticks", vol = 0.3, at = 0.1, pitch = 1.3 }, { s = "ticks", vol = 0.26, at = 0.55, pitch = 1.4 } } },
	kid_warm = { gap = 1, layers = add({ { s = "sigh", vol = 0.24, pitch = 1.5, cut = 1, fall = 0.3 } }, tune({ 0, 1, 4, 1, 7, 1 }, 0.16, 0.18, 0.2)) },
	kid_sneeze = { gap = 1, jitter = 0.08, layers = { { s = "sneeze", vol = 0.3, pitch = 1.75 } } },
	kid_care = { gap = 0.3, jitter = 0.04, layers = add({ { s = "coo", vol = 0.2, pitch = 1.35 } }, tune({ 7, 1, 11, 1 }, 0.12, 0.2, 0.05)) },
	kid_wrong = { group = "sign", gap = 0.5, layers = { { s = "coo", vol = 0.4, pitch = 0.72 }, { s = "pat", vol = 0.4, at = 0.12 }, { s = "squish", vol = 0.3, at = 0.2, pitch = 1.2 } } },
	kid_packs = { group = "sign", gap = 1, layers = { { s = "zip", vol = 0.36 }, { s = "leather", vol = 0.2, at = 0.25 }, { s = "coo", vol = 0.3, at = 0.4, pitch = 0.75 } } },
	kid_help = { group = "sign", gap = 1, layers = add({ { s = "plank", vol = 0.2, pitch = 1.4 }, { s = "plank", vol = 0.2, at = 0.15, pitch = 1.5 }, { s = "plank", vol = 0.2, at = 0.3, pitch = 1.4 } }, tune({ 4, 1, 7, 1 }, 0.13, 0.16, 0.1)) },
	kid_hum = { group = "folk", reach = 30, gap = 1, jitter = 0.06, layers = { { s = "baby", vol = 0.1, pitch = 1.3, low = 2200 } } },
	kid_murmur = { group = "folk", reach = 30, gap = 1, jitter = 0.09, layers = { { s = "baby", vol = 0.09, pitch = 1.45, low = 2600 }, { s = "coo", vol = 0.06, at = 0.4, pitch = 1.5 } } },
	kid_snore = { group = "folk", reach = 26, gap = 2.4, jitter = 0.05, layers = { { s = "snore", vol = 0.1, pitch = 1.35 } } },
	-- what the figures ask for themselves, better than the nearest old recording (Sound.luau)
	folk_sneeze = { gap = 0.6, jitter = 0.08, reach = 55, layers = { { s = "sneeze", vol = 0.28, pitch = 1.65 } } },
	folk_giggle = { gap = 0.4, jitter = 0.08, reach = 55, layers = { { s = "giggle", vol = 0.2, pitch = 1.2 } } },
	folk_plop = { gap = 0.2, jitter = 0.08, reach = 90, layers = { { s = "pop", vol = 0.42, pitch = 0.7 }, { s = "squish", vol = 0.34, at = 0.04 } } },
	folk_splat = { gap = 0.2, jitter = 0.08, reach = 80, layers = { { s = "squish", vol = 0.36, pitch = 0.8 }, { s = "fall", vol = 0.2 } } },
	folk_hop = { gap = 0.1, jitter = 0.1, reach = 60, layers = { { s = "squish", vol = 0.22, pitch = 1.3, cut = 0.3, fall = 0.1 }, { s = "pop", vol = 0.12, at = 0.03, pitch = 1.3 } } },
	folk_puff = { gap = 0.2, jitter = 0.08, reach = 70, layers = { { s = "whoosh", vol = 0.2, pitch = 1.1 }, { s = "pop", vol = 0.2, at = 0.05 } } },
	-- ------------------------------------------------------------ things in the paws
	take_blanket = { gap = 0.2, jitter = 0.07, layers = { { s = "blanket", vol = 0.26 } } },
	take_wet = { gap = 0.2, jitter = 0.07, layers = { { s = "blanket", vol = 0.2, pitch = 0.85 }, { s = "slosh", vol = 0.2, at = 0.06 } } },
	take_cocoa = { gap = 0.2, jitter = 0.05, layers = { { s = "cup", vol = 0.26 }, { s = "spoon", vol = 0.12, at = 0.1, cut = 0.5, fall = 0.1 } } },
	take_mop = { gap = 0.2, layers = { { s = "plank", vol = 0.22, pitch = 1.2 }, { s = "mop", vol = 0.2, at = 0.1 } } },
	take_broom = { gap = 0.2, layers = { { s = "plank", vol = 0.24, pitch = 1.3 }, { s = "swing", vol = 0.12, at = 0.1, cut = 0.4, fall = 0.1 } } },
	take_extinguisher = { gap = 0.2, layers = { { s = "nozzle", vol = 0.26, pitch = 1.1 }, { s = "chain", vol = 0.1, at = 0.1 } } },
	take_alien = { gap = 0.2, layers = { { s = "squish", vol = 0.34 }, { s = "chatter", vol = 0.26, at = 0.15, pitch = 1.3 } } },
	take_kid = { gap = 0.2, layers = { { s = "blanket", vol = 0.2, pitch = 0.9 } } },
	take_bread = { gap = 0.2, layers = { { s = "paper", vol = 0.2 } } },
	take_plank = { gap = 0.2, layers = { { s = "plank", vol = 0.3, pitch = 0.9 } } },
	take_cork = { gap = 0.2, layers = { { s = "pop", vol = 0.2, pitch = 1.2 } } },
	take_part = { gap = 0.2, layers = { { s = "chain", vol = 0.2 }, { s = "thud", vol = 0.2, at = 0.05 } } },
	take_can = { gap = 0.2, layers = { { s = "nozzle", vol = 0.26 }, { s = "slosh", vol = 0.2, at = 0.1, low = 1800 } } },
	put_back = { gap = 0.2, jitter = 0.06, layers = { { s = "thud", vol = 0.2, pitch = 1.1 }, { s = "cloth", vol = 0.1 } } },
	drink = { gap = 0.6, on = "cabin", jitter = 0.05, layers = { { s = "sip", vol = 0.2 }, { s = "sip", vol = 0.2, at = 0.9 } } },
	mug_fill = { gap = 1, jitter = 0.04, layers = { { s = "clack", vol = 0.2 }, { s = "pour", vol = 0.26, at = 0.12, fall = 0.4 } } },
	mug_full = { gap = 0.6, group = "sign", layers = { { s = "spoon", vol = 0.2, cut = 0.4, fall = 0.1 }, { s = "note_b", vol = 0.12, at = 0.08 } } },
	mess_spill = { gap = 0.3, jitter = 0.06, layers = { { s = "splash", vol = 0.3 }, { s = "cup", vol = 0.2, at = 0.05, pitch = 0.8 } } },
	mess_clean = { gap = 0.4, jitter = 0.06, layers = { { s = "mop", vol = 0.3 }, { s = "slosh", vol = 0.14, at = 0.2 } } },
	blanket_off = { gap = 0.5, jitter = 0.06, layers = { { s = "blanket", vol = 0.2, pitch = 1.1 }, { s = "slosh", vol = 0.12, at = 0.2 } } },
	rack_hang = { gap = 0.3, jitter = 0.06, layers = { { s = "rings", vol = 0.16 }, { s = "blanket", vol = 0.24, at = 0.05 }, { s = "drip", vol = 0.12, at = 0.5 } } },
	rack_dry = { gap = 1, group = "sign", layers = { { s = "cloth", vol = 0.14 }, { s = "note_ds", vol = 0.1, at = 0.06 } } },
	rack_aside = { gap = 0.3, jitter = 0.05, layers = { { s = "rings", vol = 0.3 } } },
	-- ------------------------------------------------------------ aliens
	alien_plop = {
		group = "big",
		gap = 0.4,
		jitter = 0.05,
		reach = 120,
		duck = 0.3,
		layers = { { s = "pop", vol = 0.7, pitch = 0.6 }, { s = "squish", vol = 0.44, at = 0.05 }, { s = "chatter", vol = 0.4, at = 0.3, pitch = 1.2 } },
	},
	alien_hop = { gap = 0.1, jitter = 0.1, reach = 80, layers = { { s = "squish", vol = 0.36, pitch = 1.2, cut = 0.35, fall = 0.1 }, { s = "bench", vol = 0.2, at = 0.55, pitch = 1.3 } } },
	alien_squeak = { group = "sign", gap = 0.6, jitter = 0.08, reach = 90, layers = { { s = "chatter", vol = 0.5, pitch = 1.75 } } },
	alien_odd = { group = "sign", gap = 1, reach = 80, layers = { { s = "chatter", vol = 0.2, pitch = 0.8 }, { s = "windup", vol = 0.24, at = 0.1, pitch = 0.8 } } },
	alien_change = { gap = 0.4, reach = 60, layers = { { s = "whoosh", vol = 0.22, pitch = 1.2 }, { s = "pop", vol = 0.24, at = 0.1, pitch = 1.1 } } },
	alien_got = { group = "big", gap = 0.6, on = "cabin", layers = add({ { s = "squish", vol = 0.4 }, { s = "chatter", vol = 0.36, at = 0.1, pitch = 0.9 } }, tune({ 4, 1, 7, 1, 12, 1 }, 0.1, 0.24, 0.08)) },
	alien_box = { group = "big", gap = 0.6, layers = add({ { s = "thud", vol = 0.5, pitch = 0.8 }, { s = "lid", vol = 0.2, at = 0.03 }, { s = "chatter", vol = 0.3, at = 0.4, pitch = 1.3, low = 1400 } }, tune({ 0, 1, 4, 1, 7, 1, 12, 2 }, 0.12, 0.26, 0.3)) },
	box_giggle = { group = "sign", gap = 1, reach = 60, layers = { { s = "chatter", vol = 0.36, pitch = 1.4, low = 1500 }, { s = "chatter", vol = 0.3, at = 0.34, pitch = 1.15, low = 1500 }, { s = "lid", vol = 0.12, at = 0.6 } } },
	mischief_fight = { group = "sign", gap = 1, reach = 80, layers = { { s = "pat", vol = 0.4 }, { s = "coo", vol = 0.36, at = 0.1, pitch = 0.8 }, { s = "pat", vol = 0.4, at = 0.24 }, { s = "coo", vol = 0.34, at = 0.36, pitch = 1.5 } } },
	mischief_bags = { group = "sign", gap = 1, reach = 80, layers = { { s = "leather", vol = 0.3 }, { s = "whoosh", vol = 0.16, at = 0.12 }, { s = "leather", vol = 0.3, at = 0.3, pitch = 1.2 } } },
	mischief_window = { group = "sign", gap = 1, reach = 90, layers = { { s = "windowboom", vol = 0.5 } } },
	mischief_honk = { group = "sign", gap = 1, reach = 160, layers = { { s = "horn", vol = 0.4, pitch = 1.2, cut = 0.4, fall = 0.1 }, { s = "horn", vol = 0.4, at = 0.5, pitch = 1.2, cut = 0.7, fall = 0.1 } } },
	mischief_spill = { group = "sign", gap = 1, reach = 80, layers = { { s = "cups", vol = 0.3 }, { s = "splash", vol = 0.4, at = 0.1 } } },
	-- ------------------------------------------------------------ jokes
	prank_foam = { gap = 0.5, reach = 80, layers = { { s = "foam", vol = 0.5 }, { s = "giggle", vol = 0.2, at = 0.7, pitch = 1.2 } } },
	prank_box = { gap = 0.5, reach = 80, layers = { { s = "fall", vol = 0.4 }, { s = "thud", vol = 0.5, at = 0.1, pitch = 0.75 }, { s = "giggle", vol = 0.24, at = 0.4, pitch = 1.25 } } },
	prank_hat = { gap = 0.5, layers = { { s = "hat", vol = 0.26 }, { s = "pop", vol = 0.3, at = 0.1 }, { s = "giggle", vol = 0.16, at = 0.3, pitch = 1.3 } } },
	prank_sat = { gap = 0.6, on = "cabin", layers = { { s = "fall", vol = 0.44, pitch = 0.9 }, { s = "bench", vol = 0.3, at = 0.05 }, { s = "giggle", vol = 0.18, at = 0.5, pitch = 1.25 } } },
	thief_take = { gap = 0.6, reach = 60, layers = { { s = "pullchain", vol = 0.2, cut = 0.2 }, { s = "zip", vol = 0.26, at = 0.25 } } },
	thief_back = { group = "sign", gap = 0.6, layers = add({ { s = "zip", vol = 0.26, pitch = 0.9 } }, tune({ 7, 1, 4, 1, 7, 1 }, 0.12, 0.2, 0.2)) },
	thief_gone = { group = "sign", gap = 1, on = "cabin", layers = { { s = "zip", vol = 0.2 }, { s = "sigh", vol = 0.26, at = 0.3, pitch = 0.9 } } },
	-- ------------------------------------------------------------ courage
	me_scare = { on = "flat", group = "big", gap = 0.6, duck = 0.4, layers = { { s = "gasp", vol = 0.3, pitch = 0.95, cut = 0.8, fall = 0.3 }, { s = "windowboom", vol = 0.2, pitch = 0.6 } } },
	crew_scare = { on = "cabin", gap = 0.6, layers = { { s = "gasp", vol = 0.18, pitch = 0.9, cut = 0.8, fall = 0.3 } } },
	curl = { on = "flat", group = "big", gap = 0.8, duck = 0.5, duckFor = 1.4, layers = { { s = "zip", vol = 0.4, pitch = 0.8 }, { s = "fall", vol = 0.4, at = 0.2 }, { s = "blanket", vol = 0.26, at = 0.12 } } },
	getup = { on = "flat", group = "big", gap = 0.8, layers = add({ { s = "zip", vol = 0.36, pitch = 1.15 }, { s = "sigh", vol = 0.24, at = 0.15, pitch = 1 } }, tune({ 0, 1, 4, 1, 7, 1, 12, 2 }, 0.13, 0.24, 0.25)) },
	brave_mug = { on = "flat", gap = 0.5, layers = add({ { s = "sigh", vol = 0.22, pitch = 1 } }, tune({ 4, 1, 7, 1 }, 0.14, 0.18, 0.3)) },
	brave_kid = { on = "flat", gap = 0.5, layers = tune({ 4, 1, 9, 1 }, 0.14, 0.2) },
	brave_calm = { on = "flat", gap = 0.5, layers = tune({ 0, 1, 7, 1 }, 0.18, 0.14) },
	brave_box = { on = "flat", gap = 0.5, layers = tune({ 7, 1, 12, 1 }, 0.12, 0.2) },
	brave_song = { on = "flat", gap = 0.5, layers = tune({ 7, 1, 11, 1, 12, 1 }, 0.14, 0.18) },
	-- the tune of the bus, everybody sings along
	song = { on = "cabin", group = "big", gap = 3, layers = add({ { s = "chorus", vol = 0.16, at = 0.1, pitch = 1.1 }, { s = "chorus", vol = 0.16, at = 2.2, pitch = 1.32 }, { s = "baby", vol = 0.12, at = 1.1, pitch = 1.3 } }, tune(TUNE, 0.27, 0.26)) },
	-- ------------------------------------------------------------ dangers
	danger_hitchhiker = { group = "sign", gap = 3, reach = 200, layers = { { s = "sheetwind", vol = 0.3, pitch = 0.6 }, { s = "deskbell", vol = 0.12, at = 0.3, pitch = 0.5 } } },
	danger_tapper = { group = "sign", gap = 0.5, reach = 90, jitter = 0.03, layers = { { s = "glasstap", vol = 0.5 }, { s = "glasstap", vol = 0.46, at = 0.34 }, { s = "glasstap", vol = 0.5, at = 0.5 } } },
	danger_fire = { group = "sign", gap = 2, reach = 90, layers = { { s = "match", vol = 0.5, pitch = 0.6 }, { s = "ticks", vol = 0.26, at = 0.4 } } },
	danger_right = { on = "cabin", group = "sign", gap = 1, layers = add({ { s = "sigh", vol = 0.22, pitch = 1.1 } }, tune({ 4, 1, 7, 1, 11, 1 }, 0.14, 0.22, 0.1)) },
	danger_wrong = { on = "cabin", group = "big", gap = 1, duck = 0.5, duckFor = 1.2, layers = { { s = "windowboom", vol = 0.6, pitch = 0.65 }, { s = "gasp", vol = 0.3, at = 0.1, pitch = 1.2 }, { s = "cups", vol = 0.2, at = 0.1 } } },
	danger_friend = { group = "sign", gap = 1, reach = 120, layers = add({ { s = "coo", vol = 0.26, pitch = 0.6 } }, tune({ 7, 1, 9, 1, 7, 1, 12, 2 }, 0.2, 0.18, 0.15)) },
	danger_kind = { group = "sign", gap = 1, reach = 90, layers = add({ { s = "coo", vol = 0.26, pitch = 0.65 } }, tune({ 4, 1, 12, 2 }, 0.2, 0.18, 0.2)) },
	-- ------------------------------------------------------------ the storm
	thunder_far = { on = "out", group = "big", gap = 1.5, reach = 400, jitter = 0.08, layers = { { s = "boom", vol = 0.5, low = 700 } } },
	thunder_near = { on = "out", group = "big", gap = 1.5, reach = 400, jitter = 0.08, layers = { { s = "thunder", vol = 0.5, fall = 0.8 } } },
	siren = { on = "out", group = "big", gap = 10, reach = 500, layers = { { s = "siren", vol = 0.34, rise = 1.6, fall = 2.5, low = 2200 } } },
	bridge_in = { on = "cabin", group = "big", gap = 3, duck = 0.85, duckFor = 1.6, layers = { { s = "whoosh", vol = 0.5, pitch = 0.45 }, { s = "windowboom", vol = 0.3, at = 0.05, pitch = 0.7 }, { s = "drip", vol = 0.2, at = 1 }, { s = "drip", vol = 0.18, at = 1.7, pitch = 0.8 }, { s = "drip", vol = 0.2, at = 2.6 } } },
	all_breathe = { on = "cabin", group = "sign", gap = 3, layers = { { s = "sigh", vol = 0.26, pitch = 0.9 }, { s = "sigh", vol = 0.16, at = 0.35, pitch = 1.5 } } },
	storm_hit = { on = "cabin", group = "big", gap = 2, layers = { { s = "thunder", vol = 0.6, fall = 0.8 }, { s = "windowboom", vol = 0.6, at = 0.05, pitch = 0.6 }, { s = "windowshake", vol = 0.5, at = 0.12 }, { s = "gasp", vol = 0.3, at = 0.3, pitch = 1.2 } } },
	storm_hand = { group = "sign", gap = 0.12, jitter = 0.1, reach = 60, tire = 0.55, layers = { { s = "pane", vol = 0.3, pitch = 0.9, cut = 0.5, fall = 0.2 }, { s = "squish", vol = 0.12, at = 0.03, pitch = 0.7 } } },
	storm_letgo = { group = "sign", gap = 0.12, jitter = 0.1, reach = 60, layers = { { s = "rubber", vol = 0.3, pitch = 1.5, cut = 0.5, fall = 0.15 }, { s = "pop", vol = 0.26, at = 0.4, pitch = 0.8 } } },
	storm_free = { on = "cabin", group = "big", gap = 3, layers = add({ { s = "whoosh", vol = 0.5, pitch = 0.5 }, { s = "airbrake", vol = 0.3, at = 0.1 }, { s = "chorus", vol = 0.26, at = 0.45, pitch = 1.2 } }, tune({ 0, 1, 4, 1, 7, 1, 11, 1, 12, 2 }, 0.13, 0.28, 0.3)) },
	-- it picks the bus up: all noise goes, only air and the music box, a little slower than usual
	storm_carry = { on = "cabin", group = "big", gap = 5, duck = 0.5, duckFor = 5, layers = add({ { s = "whoosh", vol = 0.5, pitch = 0.4 }, { s = "giggle", vol = 0.16, at = 1.4, pitch = 1.2 } }, tune(TUNE, 0.42, 0.24, 0.7)) },
	over = { on = "flat", gap = 2, layers = { { s = "paper", vol = 0.2 } } },
	-- ------------------------------------------------------------ gas station
	station_in = { gap = 1, reach = 90, layers = { { s = "pumpbell", vol = 0.4 }, { s = "pumpbell", vol = 0.4, at = 0.28 } } },
	station_out = { on = "cabin", gap = 1, layers = { { s = "pumpbell", vol = 0.26, pitch = 0.94 } } },
	nozzle_in = { gap = 0.4, jitter = 0.04, layers = { { s = "nozzle", vol = 0.44 }, { s = "slosh", vol = 0.14, at = 0.4, low = 1500 } } },
	nozzle_out = { gap = 0.4, jitter = 0.04, layers = { { s = "nozzle", vol = 0.4, pitch = 1.1 } } },
	tank_full = { group = "sign", gap = 1, reach = 90, layers = { { s = "pumpbell", vol = 0.46, pitch = 1.12 }, { s = "clack", vol = 0.3, at = 0.05 } } },
	station_spill = { group = "sign", gap = 1, reach = 90, layers = { { s = "splashbig", vol = 0.36, pitch = 1.1 }, { s = "gasp", vol = 0.2, at = 0.2, pitch = 1.2 } } },
	knock = { gap = 0.5, reach = 80, jitter = 0.04, layers = { { s = "knock", vol = 0.44 } } },
	-- ------------------------------------------------------------ Lou's
	lou_in = { on = "cabin", group = "big", gap = 3, layers = add({ { s = "airbrake", vol = 0.36, at = 0.2 }, { s = "bench", vol = 0.2, at = 0.5, pitch = 0.75 } }, tune({ 12, 1, 7, 1, 9, 1, 4, 2 }, 0.24, 0.2, 0.7)) },
	coffee = { on = "cabin", gap = 3, layers = { { s = "clack", vol = 0.2 }, { s = "pour", vol = 0.26, at = 0.15, fall = 0.4 }, { s = "cup", vol = 0.2, at = 1.7 }, { s = "spoon", vol = 0.16, at = 2 } } },
	kettle_ready = { group = "sign", on = "out", gap = 3, layers = { { s = "steam", vol = 0.26, rise = 0.5, fall = 0.7 } } },
	radio_crackle = { on = "cabin", group = "sign", gap = 0.6, layers = { { s = "static", vol = 0.2 }, { s = "static", vol = 0.14, at = 0.4, pitch = 1.2 } } },
	gate_knock = { group = "sign", gap = 1, reach = 90, layers = { { s = "knock", vol = 0.46, pitch = 0.75 } } },
	shop_buy = { on = "flat", gap = 0.3, layers = { { s = "coin", vol = 0.26 }, { s = "register", vol = 0.26, at = 0.12, fall = 0.4 } } },
	shop_on = { on = "cabin", gap = 0.4, group = "big", layers = add({ { s = "ratchet", vol = 0.3 }, { s = "thud", vol = 0.4, at = 0.35 } }, tune({ 4, 1, 7, 1, 12, 2 }, 0.13, 0.24, 0.45)) },
	clock_tick = { on = "flat", gap = 0.2, layers = { { s = "relay", vol = 0.2, pitch = 1.5 } } },
	ticket = { on = "flat", gap = 1, layers = { { s = "swing", vol = 0.2, pitch = 0.8 }, { s = "chain", vol = 0.12, at = 0.3 }, { s = "clack", vol = 0.2, at = 0.5 } } },
	marge_glass = { group = "sign", gap = 0.5, reach = 120, layers = { { s = "glasstap", vol = 0.4 }, { s = "glasstap", vol = 0.36, at = 0.18 } } },
	marge_cord = { gap = 0.5, reach = 100, layers = { { s = "pullchain", vol = 0.26 }, { s = "relay", vol = 0.26, at = 0.4 } } },
	-- ------------------------------------------------------------ the boss, Nikita
	boss_on = { group = "sign", gap = 2, reach = 70, layers = { { s = "plank", vol = 0.26, pitch = 0.7 }, { s = "plank", vol = 0.26, at = 0.5, pitch = 0.66 }, { s = "leather", vol = 0.16, at = 0.8 }, { s = "clack", vol = 0.2, at = 1.1 } } },
	boss_tick = { group = "sign", gap = 0.4, reach = 60, layers = { { s = "crayon", vol = 0.3, pitch = 1.3 }, { s = "note_b", vol = 0.14, at = 0.14 } } },
	boss_cross = { group = "sign", gap = 0.4, reach = 60, layers = { { s = "crayon", vol = 0.3, pitch = 0.9 }, { s = "crayon", vol = 0.3, at = 0.16, pitch = 0.85 } } },
	nikita_helps = { gap = 1, reach = 60, layers = { { s = "clack", vol = 0.26, pitch = 0.85 }, { s = "splash", vol = 0.2, at = 0.2 }, { s = "chatter", vol = 0.16, at = 0.6 } } },
	-- ------------------------------------------------------------ who speaks. Marge comes out of the radio: a click, her voice, a click
	say_mrg = { on = "cabin", group = "sign", gap = 0.8, duck = 0.45, duckFor = 2.6, layers = { { s = "static", vol = 0.22 }, { s = "coo", vol = 0.2, at = 0.3, pitch = 0.5, high = 420, low = 2600 }, { s = "coo", vol = 0.2, at = 0.52, pitch = 0.56, high = 420, low = 2600 }, { s = "coo", vol = 0.18, at = 0.8, pitch = 0.47, high = 420, low = 2600 }, { s = "static", vol = 0.12, at = 1.3, pitch = 1.3 } } },
	say_lou = { on = "cabin", gap = 0.8, duck = 0.25, duckFor = 1.6, layers = { { s = "coo", vol = 0.24, pitch = 0.42 }, { s = "coo", vol = 0.22, at = 0.26, pitch = 0.38 } } },
	say_box = { on = "cabin", gap = 0.8, layers = { { s = "chatter", vol = 0.26, pitch = 1.2, low = 1500 } } },
	-- ------------------------------------------------------------ water
	water_ford = { on = "out", gap = 2, reach = 120, layers = { { s = "splashbig", vol = 0.5, pitch = 0.7 }, { s = "splashbig", vol = 0.4, at = 0.35, pitch = 0.85 } } },
	water_float = { on = "out", gap = 0.1, jitter = 0.08, reach = 90, layers = { { s = "rubber", vol = 0.3, pitch = 1.1, cut = 0.6, fall = 0.15 }, { s = "pop", vol = 0.2, at = 0.5, pitch = 0.9 } } },
	water_lap = { on = "out", gap = 0.6, jitter = 0.12, reach = 90, layers = { { s = "slosh", vol = 0.2, pitch = 0.8, low = 3000 } } },
	water_puddle = { on = "out", gap = 0.25, jitter = 0.1, reach = 90, tire = 0.6, layers = { { s = "splashbig", vol = 0.3, pitch = 1.05 }, { s = "puddle", vol = 0.2 } } },
	-- ------------------------------------------------------------ places
	places_bolt = { gap = 0.2, jitter = 0.08, reach = 80, layers = { { s = "ratchet", vol = 0.3 } } },
	places_chalk = { gap = 0.2, jitter = 0.08, layers = { { s = "crayon", vol = 0.2 } } },
	places_cord = { gap = 0.4, layers = { { s = "pullchain", vol = 0.24 } } },
	places_door_open = { gap = 0.3, jitter = 0.05, reach = 90, layers = { { s = "clack", vol = 0.2 }, { s = "creak", vol = 0.3, at = 0.08, pitch = 0.9 } } },
	places_door_shut = { gap = 0.3, jitter = 0.05, reach = 90, layers = { { s = "creak", vol = 0.2, pitch = 1.1 }, { s = "thud", vol = 0.4, at = 0.3 } } },
	places_gate_open = { group = "big", gap = 2, reach = 160, layers = { { s = "chain", vol = 0.4, pitch = 0.8 }, { s = "bough", vol = 0.3, at = 0.05, pitch = 0.6 }, { s = "halldoor", vol = 0.3, at = 0.1, cut = 2, fall = 0.6, pitch = 1.1 }, { s = "bang", vol = 0.3, at = 1.1 } } },
	places_gate_shut = { gap = 2, reach = 160, layers = { { s = "bough", vol = 0.3, pitch = 0.6 }, { s = "bang", vol = 0.4, at = 0.7 } } },
	places_glass_tap = { group = "sign", gap = 0.5, reach = 120, layers = { { s = "glasstap", vol = 0.44 }, { s = "glasstap", vol = 0.4, at = 0.17 }, { s = "glasstap", vol = 0.44, at = 0.34 } } },
	places_hatch_chain = { gap = 1, reach = 140, layers = { { s = "chain", vol = 0.4 }, { s = "chain", vol = 0.4, at = 0.22, pitch = 0.9 }, { s = "ratchet", vol = 0.2, at = 0.1, pitch = 0.7 } } },
	places_hatch_thud = { group = "big", gap = 1, reach = 160, layers = { { s = "bang", vol = 0.55, pitch = 0.8 }, { s = "thud", vol = 0.4, pitch = 0.6 } } },
	places_huh = { gap = 1, reach = 70, layers = { { s = "coo", vol = 0.3, pitch = 0.4 } } },
	places_kettle = { group = "sign", gap = 3, reach = 110, layers = { { s = "steam", vol = 0.3, rise = 0.5, fall = 0.7 } } },
	places_part_lift = { gap = 0.3, reach = 80, layers = { { s = "chain", vol = 0.24 }, { s = "creak", vol = 0.16, at = 0.1 } } },
	places_part_on = { gap = 0.4, reach = 80, layers = { { s = "thud", vol = 0.44 }, { s = "ratchet", vol = 0.2, at = 0.15 } } },
	places_crane_on = { gap = 0.5, reach = 90, layers = { { s = "relay", vol = 0.3 }, { s = "ratchet", vol = 0.3, at = 0.1, pitch = 0.6 } } },
	places_crane_off = { gap = 0.5, reach = 90, layers = { { s = "ratchet", vol = 0.26, pitch = 0.7 }, { s = "thud", vol = 0.2, at = 0.4 } } },
	places_school_bell = { group = "sign", gap = 4, reach = 220, layers = { { s = "handbell", vol = 0.34, fall = 0.8 } } },
}

-- names with the same sound
local SAME: { [string]: string } = {
	lamp_relit = "lamp_on",
	say_dng = "say_mrg",
	take_lamp = "lamp_on",
	kid_yawn = "kid_lift",
	danger_substitute = "danger_hitchhiker",
	danger_otherbus = "danger_hitchhiker",
	danger_boots = "danger_tapper",
	break_jack = "ratchet",
	thief_open = "thief_back",
}
for name, same in SAME do
	Bus[name] = Bus[same]
end
Bus.bus_horn.place = FRONT
Bus.siren.place = Vector3.new(-40, 30, 70)
Bus.kid_home.place = BusPlan.FRONT_DOOR.Position + Vector3.new(0, 4, 0)

return Bus
