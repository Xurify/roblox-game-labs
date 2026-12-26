--!strict
--[[ Scratch: what one hears of the pencils. Quiet, and only near the kid: every reach is a few benches at most. All of it is cut
from recordings the game has already (Sounds/Library), so there is nothing new to load.
  Scratch.play(name, at)     draws finger rolls paper jerk tear hang case pencil ]]
local client = script.Parent.Parent
local Library = require(client.Sounds.Library)
local SoundKit = require(client.SoundKit)

local Scratch = {}
local CUTS = Library.CUTS
Scratch.RECIPES = {
	draws = {
		gap = 0.12,
		jitter = 0.14,
		reach = 13,
		layers = { { s = "crayon", vol = 0.075, pitch = 1.25, low = 5200 } },
	},
	finger = { gap = 0.4, jitter = 0.1, reach = 14, layers = { { s = "cloth", vol = 0.07, pitch = 1.5 } } },
	rolls = {
		gap = 0.5,
		jitter = 0.08,
		reach = 24,
		layers = {
			{ s = "clack", vol = 0.07, pitch = 1.9 },
			{ s = "clack", vol = 0.045, pitch = 2.1, at = 0.16 },
			{ s = "clack", vol = 0.03, pitch = 2.2, at = 0.29 },
		},
	},
	paper = { gap = 0.3, jitter = 0.05, reach = 20, layers = { { s = "paper", vol = 0.09, cut = 0.35, fall = 0.1 } } },
	jerk = { gap = 0.5, jitter = 0.05, reach = 20, layers = { { s = "crayon", vol = 0.2, pitch = 0.85 } } },
	tear = {
		gap = 0.4,
		jitter = 0.05,
		reach = 22,
		layers = { { s = "tear", vol = 0.06 }, { s = "paper", vol = 0.09, at = 0.12, cut = 0.35, fall = 0.1 } },
	},
	hang = {
		gap = 0.4,
		jitter = 0.05,
		reach = 28,
		layers = {
			{ s = "paper", vol = 0.1, cut = 0.4, fall = 0.1 },
			{ s = "clack", vol = 0.07, at = 0.18, pitch = 1.5 },
		},
	},
	case = {
		gap = 0.2,
		jitter = 0.05,
		reach = 24,
		layers = { { s = "clack", vol = 0.1, pitch = 0.95 }, { s = "crayon", vol = 0.06, at = 0.07 } },
	},
	pencil = { gap = 0.2, jitter = 0.06, reach = 20, layers = { { s = "clack", vol = 0.06, pitch = 1.8 } } },
} :: { [string]: any }

local book: any = nil
function Scratch.play(name: string, at: Vector3)
	if not book then
		local takes = {}
		for _, r in Scratch.RECIPES do
			r.group = "world"
			for _, l in r.layers do
				takes[l.s] = CUTS[l.s]
			end
		end
		book = SoundKit.book("pencils")
		book.setup(takes, Scratch.RECIPES)
	end
	book.play(name, { at = at })
end

return Scratch
