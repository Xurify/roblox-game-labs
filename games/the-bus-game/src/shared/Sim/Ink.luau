--!strict
--[[ Ink: how the water gets dark when the Lantern Fish comes, as numbers (docs/look.md, "Dark water without a band").
The engine works a change of the sky or of the air into its far fog side by side over many frames: half the water was black and
half turquoise. So the dark never touches them. It is only light on things, exposure and one tint, which count for the whole
picture in the same frame. No Roblox globals.
  Ink.mix(from, k) -> the same fields at k = 0 (as it was) to 1 (dark)      colours are { r, g, b }, 0 to 255
  Ink.seen(r, g, b, light, k) -> r, g, b      about what a colour of the picture becomes; the curve of the engine is left out ]]
local Ink = {}

export type Rgb = { number }
export type Light = { exposure: number, contrast: number, tint: Rgb, ambient: Rgb, outdoor: Rgb }

-- what the engine bakes into its fog. None of these may ever be a field of Ink.TO
Ink.BAKED = { "air", "decay", "density", "haze", "mist", "sun", "clock", "latitude", "moon", "moonColor", "shine" }
Ink.TO = {
	exposure = -0.7,
	contrast = 0, -- contrast pushes a dark picture to black
	tint = { 120, 156, 163 }, -- as blue as PLUNGE in Road/Look and no bluer: beyond that the crew is green
	ambient = { 60, 70, 82 }, -- inside, lamps off: after the dark of the picture as light as it was before
	outdoor = { 52, 90, 110 },
}
Ink.LAMP = 1.9 -- the picture is darker, the lantern of the fish is not

local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end
function Ink.mix(from: Light, k: number): Light
	local function rgb(a: Rgb, b: Rgb): Rgb
		return { mix(a[1], b[1], k), mix(a[2], b[2], k), mix(a[3], b[3], k) }
	end
	local to = Ink.TO
	return {
		exposure = mix(from.exposure, to.exposure, k),
		contrast = mix(from.contrast, to.contrast, k),
		tint = rgb(from.tint, to.tint),
		ambient = rgb(from.ambient, to.ambient),
		outdoor = rgb(from.outdoor, to.outdoor),
	}
end
-- how much brighter the lantern has to burn at k
function Ink.lamp(k: number): number
	return mix(1, Ink.LAMP, k)
end

function Ink.seen(r: number, g: number, b: number, light: Light, wasExposure: number): (number, number, number)
	local stops = 2 ^ (light.exposure - wasExposure)
	local function one(x: number, tint: number): number
		return 255 * ((x / 255) ^ 2.2 * stops) ^ (1 / 2.2) * tint / 255
	end
	return one(r, light.tint[1]), one(g, light.tint[2]), one(b, light.tint[3])
end

return Ink
