--!strict
--[[ SoftLight: the light of the mock-ups, as numbers (docs/look.md, "Light like the mock-up"). Dark brown stays brown, no lamp
burns out, an evening stays an evening. No Roblox globals.
  SoftLight.calm({ gloom, wet, murk, hall }) -> 0 to 1      how much of it counts: storm, dive and fog are dark on purpose
  SoftLight.shadow(r, g, b, k) -> r, g, b                   the light where no sky is seen, 0 to 255
  SoftLight.sun(power, r, g, b, k) -> power, r, g, b        the light of the sun
  SoftLight.sky(r, g, b, k) -> r, g, b                      the light on the side away from it
  SoftLight.gale(sky, shadow, g) -> { r, g, b }, { r, g, b } the light of the storm on things, under the sky and inside
  SoftLight.colour(x, k)                                    how far the colours are pushed up
  SoftLight.contrast(x, k), SoftLight.bloom(x, k) ]]
local SoftLight = {}

SoftLight.LAMPS = 0.82 -- how strong the lamps of a place are now
SoftLight.ROWS = { power = 0.29, range = 18 } -- the lamps over the seats: weaker, and each reaches further
SoftLight.SHADOW = { 143, 123, 108 } -- what the light in the shadow leans to: a warm wall
SoftLight.LEAN = 0.45
SoftLight.EXPOSURE = -0.1 -- the matt skin gives back more light than plaster did: white and yellow burnt out

-- The sun of the evening was so strong and orange that yellow paint turned to lemon, wood to orange and water to pink
SoftLight.SUN = { power = 0.66, cream = 0.65 } -- how much of it is left, and how far its colour goes to cream
SoftLight.CREAM = { 255, 238, 214 }
-- what the sky gives to the side away from the sun: violet and weak, it left faces dark
SoftLight.SKY = { color = { 168, 152, 158 }, lean = 0.8 }
SoftLight.COLOUR = 1 -- the landscapes push their colours up: how much of that is taken back, 0 to 1

-- The storm. Contrast takes the same amount off every colour, and dark wood had nothing left: trunks were (9, 6, 5) of 255. So
-- the storm is dark because it has little light and few colours, not because the picture is made harder
SoftLight.STORM = { contrast = 0.01, sky = { 132, 124, 144 }, lean = 0.9, shadow = { 78, 76, 88 }, sun = 1 }

local function mix(a: number, b: number, k: number): number
	return a + (b - a) * k
end

function SoftLight.calm(o: { gloom: number?, wet: number?, murk: number?, hall: number? }): number
	return (1 - 0.8 * (o.gloom or 0)) * (1 - (o.wet or 0)) * (1 - (o.murk or 0)) * (1 - 0.35 * (o.hall or 0))
end

function SoftLight.shadow(r: number, g: number, b: number, k: number): (number, number, number)
	local lean = SoftLight.LEAN * k
	local to = SoftLight.SHADOW
	-- never darker than it was: a bright day has more light in the shadow than this
	return math.max(r, mix(r, to[1], lean)), math.max(g, mix(g, to[2], lean)), math.max(b, mix(b, to[3], lean))
end

function SoftLight.sun(power: number, r: number, g: number, b: number, k: number): (number, number, number, number)
	local lean, to = SoftLight.SUN.cream * k, SoftLight.CREAM
	return power * mix(1, SoftLight.SUN.power, k), mix(r, to[1], lean), mix(g, to[2], lean), mix(b, to[3], lean)
end

function SoftLight.sky(r: number, g: number, b: number, k: number): (number, number, number)
	local lean, to = SoftLight.SKY.lean * k, SoftLight.SKY.color
	return math.max(r, mix(r, to[1], lean)), math.max(g, mix(g, to[2], lean)), math.max(b, mix(b, to[3], lean))
end

-- g: how much of the storm counts, 0 to 1. The light of the sky gets a plum tone and carries the shade, the sun gives way
function SoftLight.gale(sky: { number }, shadow: { number }, g: number): ({ number }, { number })
	local to = SoftLight.STORM
	local a, b = {}, {}
	for i = 1, 3 do
		a[i] = math.max(sky[i], mix(sky[i], to.sky[i], to.lean * g))
		b[i] = math.max(shadow[i], mix(shadow[i], to.shadow[i], g))
	end
	return a, b
end

function SoftLight.colour(x: number, k: number): number
	return if x > 0 then x * (1 - SoftLight.COLOUR * k) else x
end

function SoftLight.contrast(x: number, k: number): number
	return x * mix(1, 0.5, k)
end

function SoftLight.bloom(x: number, k: number): number
	return x * mix(1, 0.6, k)
end

return SoftLight
