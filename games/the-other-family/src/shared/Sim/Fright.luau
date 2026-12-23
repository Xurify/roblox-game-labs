--!strict
--[[ How strong a fright is, 1 to 100. The whole game hangs on this one product:

  power of the thing x how near x how much in the middle of the view x how dark x HOW LONG IT WAS QUIET x how rested

Quiet counts per room and per family: every time your family moves something in a room, that room starts again at zero for
all of you. So rattling is worth nothing, and waiting is worth a lot. ]]
local Config = require("../Config")

local Fright = {}

function Fright.near(d: number): number
	return 1 - (1 - Config.FarLeast) * math.clamp((d - Config.Near) / (Config.Far - Config.Near), 0, 1)
end

-- degrees between the middle of the view and the thing; 0 = not seen
function Fright.middle(deg: number): number
	if deg > Config.Edge then
		return 0
	end
	return 1 - (1 - Config.EdgeLeast) * math.clamp((deg - Config.Middle) / (Config.Edge - Config.Middle), 0, 1)
end

function Fright.quiet(seconds: number): number
	return Config.QuietLeast + (1 - Config.QuietLeast) * math.clamp(seconds / Config.Quiet, 0, 1)
end

-- light 0 = no lamp burns, 1 = all of them; a lantern of your own is as good as all lamps
function Fright.dark(light: number, lantern: boolean): number
	return if lantern then 1 else 1 + (Config.Dark - 1) * (1 - light)
end

function Fright.rested(seconds: number): number
	return math.clamp((seconds - Config.RestNone) / (Config.Rest - Config.RestNone), 0, 1)
end

function Fright.again(seconds: number): number
	return if seconds >= Config.Again then 1 else Config.AgainLeast
end

export type Look = {
	power: number,
	distance: number,
	degrees: number,
	light: number,
	lantern: boolean,
	quiet: number,
	rest: number,
	again: number,
}
-- the strength and what held it back most: "" (nothing), "noisy", "far", "aside" (not in the middle of the view), "tired"
function Fright.strength(o: Look): (number, string)
	local near, middle, quiet, rest =
		Fright.near(o.distance), Fright.middle(o.degrees), Fright.quiet(o.quiet), Fright.rested(o.rest)
	local s = o.power * near * middle * Fright.dark(o.light, o.lantern) * quiet * rest * Fright.again(o.again)
	local why, least = "", 0.8
	local function held(name: string, f: number)
		if f < least then
			why, least = name, f
		end
	end
	held("noisy", quiet)
	held("far", near)
	held("aside", middle)
	held("tired", rest * Fright.again(o.again))
	return math.clamp(math.floor(s + 0.5), 0, 100), why
end

-- the next mark above the strongest fright so far; nil = there is none left
function Fright.mark(best: number): number?
	for _, m in Config.Marks do
		if m > best then
			return m
		end
	end
	return nil
end

return Fright
