--!strict
--[[ Thumbs: the buttons for a player with a finger: how big, where and when. Every prompt is done with "use" (tap or hold, like E)
and its second thing with "alt" (like Q), so whatever has a prompt can be done without a keyboard.
  Thumbs.PADS                   name, sign, from the right (or left when negative), from the bottom, size, when
  Thumbs.shown(name, when, now) -> boolean ]]
local Thumbs = {}
Thumbs.LEAST = 56 -- pixels: the smallest that a thumb hits (CLAUDE.md)
Thumbs.PADS = {
	{ "use", "act", -118, 190, 84, "walk" },
	{ "alt", "alt", -214, 150, 64, "alt" },
	{ "point", "pt", -44, 250, 60, "always" },
	{ "left", "<", 66, 90, 84, "drive" },
	{ "right", ">", 170, 90, 84, "drive" },
	{ "slow", "S", -80, 100, 96, "drive" },
	{ "horn", "!", -190, 90, 72, "drive" },
	{ "leave", "x", -80, 215, 60, "drive" },
	{ "sing", "la", -44, 320, 60, "always" },
} :: { { any } }

export type Now = { driving: boolean, leaning: boolean, target: boolean, alt: boolean, down: boolean }
function Thumbs.shown(name: string, when: string, now: Now): boolean
	if now.leaning then
		-- only what steers, and one button to come back up. The rest would lie over the switches
		return name == (if now.driving then "leave" else "use")
			or now.driving and (name == "left" or name == "right" or name == "slow")
	elseif name == "leave" then
		return now.driving and not now.target
	elseif name == "horn" then
		return now.driving and not now.alt
	elseif when == "drive" then
		return now.driving
	elseif when == "walk" then
		-- it stays under the thumb that holds it: a kid in the air drifts out of reach and back, and a button that went away
		-- would have to be pressed again
		return now.target or now.down and not now.driving
	elseif when == "alt" then
		return now.alt
	end
	return true
end

return Thumbs
