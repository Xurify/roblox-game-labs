--!strict
--[[ SoftLight: the light of the mock-ups, as numbers (docs/look.md, "Light like the mock-up"). Dark brown stays brown, no lamp
burns out, an evening stays an evening. No Roblox globals.
  SoftLight.calm({ gloom, wet, murk, hall }) -> 0 to 1      how much of it counts: storm, dive and fog are dark on purpose
  SoftLight.shadow(r, g, b, k) -> r, g, b                   the light where no sky is seen, 0 to 255
  SoftLight.contrast(x, k), SoftLight.bloom(x, k) ]]
local SoftLight = {}

SoftLight.LAMPS = 0.82 -- how strong the lamps of a place are now
SoftLight.ROWS = { power = 0.35, range = 18 } -- the lamps over the seats: weaker, and each reaches further
SoftLight.SHADOW = { 143, 123, 108 } -- what the light in the shadow leans to: a warm wall
SoftLight.LEAN = 0.6
SoftLight.EXPOSURE = -0.1 -- the matt skin gives back more light than plaster did: white and yellow burnt out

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

function SoftLight.contrast(x: number, k: number): number
	return x * mix(1, 0.5, k)
end

function SoftLight.bloom(x: number, k: number): number
	return x * mix(1, 0.6, k)
end

return SoftLight
