--!strict
--[[ Places: the sounds of the stops, on the same scale as Recipes.luau (1 = as loud as the door slamming, 0.1 = a step).
Every name begins with its stop: count_ (the school yard), page_ (the page that turns). The builders of the stops asked for
these names; what lies under them can be changed here without touching their code. ]]
local Kit = require(script.Parent.Parent.SoundKit)
type Recipe = Kit.Recipe

local Places: { [string]: Recipe } = {
	-- ------------------------------------------------------------ the school yard
	count_hop = {
		reach = 62,
		jitter = 0.08,
		layers = { { s = "pat", vol = 0.18, pitch = 1.15 }, { s = "foot", vol = 0.07, pitch = 1.3, at = 0.05 } },
	},
	count_patter = {
		reach = 58,
		group = "step",
		jitter = 0.09,
		gap = 0.09,
		layers = { { s = "foot", vol = 0.12, pitch = 1.45, low = 6500 } },
	},
	count_run = {
		reach = 60,
		group = "step",
		jitter = 0.09,
		gap = 0.08,
		layers = { { s = "foot", vol = 0.13, pitch = 1.15 }, { s = "hedge", vol = 0.05, cut = 0.2, pitch = 1.3 } },
	},
	-- something steps on a twig behind you: the sound of this stop
	count_twig = {
		group = "sign",
		reach = 95,
		jitter = 0.08,
		duck = 0.45,
		duckFor = 0.8,
		layers = { { s = "twig", vol = 0.36 } },
	},
	count_birch = {
		group = "sign",
		reach = 78,
		jitter = 0.07,
		duck = 0.3,
		duckFor = 0.8,
		layers = {
			{ s = "bough", vol = 0.34, pitch = 0.78, cut = 0.7 },
			{ s = "giant", vol = 0.16, cut = 0.5, at = 0.32, low = 300, fall = 0.2 },
			{ s = "hedge", vol = 0.09, at = 0.3, cut = 0.4 },
		},
	},
	count_chalk = { reach = 30, jitter = 0.05, layers = { { s = "crayon", vol = 0.14 } } },
	count_hands = { gap = 0.15, layers = { { s = "cloth", vol = 0.16, low = 5000 } } },
	count_lamp = { reach = 60, layers = { { s = "breaker", vol = 0.16, pitch = 1.1 } } },
	count_here = { reach = 40, jitter = 0.08, layers = { { s = "coo", vol = 0.2 } } },
	count_take = {
		reach = 40,
		layers = { { s = "cloth", vol = 0.18 }, { s = "coo", vol = 0.18, at = 0.12, pitch = 1.1 } },
	},
	count_ran = {
		reach = 50,
		layers = { { s = "coo", vol = 0.2, pitch = 1.3 }, { s = "hedge", vol = 0.2, at = 0.08 } },
	},
	count_tag = {
		group = "big",
		reach = 90,
		duck = 0.8,
		duckFor = 2,
		layers = {
			{ s = "bough", vol = 0.42, pitch = 0.6 },
			{ s = "giant", vol = 0.3, at = 0.1, low = 400, fall = 0.4 },
			{ s = "hedge", vol = 0.26, at = 0.35 },
			{ s = "bough", vol = 0.28, at = 0.8, pitch = 0.7 },
		},
	},
	count_owl = { group = "amb", reach = 190, jitter = 0.05, layers = { { s = "owl", vol = 0.12 } } },
	count_swing = { group = "amb", reach = 44, jitter = 0.03, layers = { { s = "swing", vol = 0.05, low = 5000 } } },
	-- ------------------------------------------------------------ the page that turns
	-- the tab is pulled out, then ticks its way home, faster and faster
	page_pull = {
		reach = 90,
		layers = { { s = "card", vol = 0.26, pitch = 0.75 }, { s = "windup", vol = 0.16, at = 0.1, pitch = 0.8 } },
	},
	page_tick = {
		group = "sign",
		reach = 150,
		jitter = 0.02,
		gap = 0.06,
		layers = { { s = "clack", vol = 0.2, pitch = 0.8, cut = 0.12 }, { s = "relay", vol = 0.08, pitch = 0.8 } },
	},
	page_home = {
		reach = 150,
		layers = { { s = "card", vol = 0.3, pitch = 0.6 }, { s = "thud", vol = 0.36, at = 0.12, pitch = 0.8 } },
	},
	-- everything folds flat, then the whole sky goes over you
	page_fold = {
		reach = 220,
		duck = 0.35,
		duckFor = 1.6,
		layers = {
			{ s = "unfold", vol = 0.3, pitch = 0.6 },
			{ s = "card", vol = 0.26, at = 0.12, pitch = 0.5 },
			{ s = "unfold", vol = 0.22, at = 0.3, pitch = 0.52 },
		},
	},
	page_turn = {
		group = "big",
		reach = 260,
		layers = {
			{ s = "flutter", vol = 0.34, pitch = 0.45, rise = 0.25, fall = 0.6 },
			{ s = "sheetwind", vol = 0.4, at = 0.25, pitch = 0.45, low = 900, rise = 0.3, fall = 0.7 },
			{ s = "giant", vol = 0.5, at = 1.6, low = 420, fall = 0.6 },
		},
	},
	page_rise = {
		reach = 220,
		layers = {
			{ s = "unfold", vol = 0.26, pitch = 0.62 },
			{ s = "bookpage", vol = 0.24, at = 0.08, pitch = 0.6 },
			{ s = "card", vol = 0.2, at = 0.3, pitch = 0.6 },
			{ s = "unfold", vol = 0.2, at = 0.42, pitch = 0.75 },
		},
	},
	page_lift = { layers = { { s = "unroll", vol = 0.2, pitch = 0.7 }, { s = "card", vol = 0.14, at = 0.1 } } },
	page_stand = {
		reach = 220,
		layers = {
			{ s = "thud", vol = 0.26, pitch = 0.6, low = 2500 },
			{ s = "paper", vol = 0.12, at = 0.06, pitch = 0.6 },
		},
	},
	page_slide = { reach = 120, layers = { { s = "unroll", vol = 0.3, pitch = 0.75, fall = 0.3 } } },
	-- somebody stood on the line
	page_flat = {
		reach = 100,
		layers = {
			{ s = "thud", vol = 0.34, pitch = 0.9 },
			{ s = "bookpage", vol = 0.3, at = 0.02, pitch = 1.3, cut = 0.7 },
		},
	},
	page_cut = {
		reach = 100,
		layers = {
			{ s = "shears", vol = 0.36, pitch = 0.75 },
			{ s = "thud", vol = 0.26, at = 0.1 },
			{ s = "bookpage", vol = 0.26, at = 0.12, pitch = 1.3, cut = 0.7 },
		},
	},
	page_pop = {
		reach = 80,
		layers = { { s = "unfold", vol = 0.28, pitch = 1.25 }, { s = "cloth", vol = 0.14, at = 0.1 } },
	},
	-- the scissors
	page_wake = {
		group = "big",
		reach = 200,
		gap = 2,
		duck = 0.75,
		duckFor = 1.8,
		layers = {
			{ s = "shears", vol = 0.44, pitch = 0.5 },
			{ s = "enamel", vol = 0.12, at = 0.02, pitch = 0.4 },
			{ s = "shears", vol = 0.5, at = 0.7, pitch = 0.6 },
		},
	},
	page_snip = {
		group = "sign",
		reach = 120,
		jitter = 0.06,
		gap = 0.12,
		layers = { { s = "shears", vol = 0.34, pitch = 0.72 }, { s = "paper", vol = 0.07, at = 0.05 } },
	},
	page_crush = {
		group = "big",
		reach = 200,
		duck = 0.5,
		duckFor = 1.4,
		layers = {
			{ s = "wad", vol = 0.44, pitch = 0.6 },
			{ s = "thud", vol = 0.4, at = 0.05, pitch = 0.6 },
			{ s = "shears", vol = 0.16, at = 0.5, pitch = 0.5 },
		},
	},
}

return Places
