--!nocheck
-- The dark of the Lantern Fish: no band in the water, never black, and the crew not green. The real Road/Look runs
local Ink = require("../src/shared/Sim/Ink")
local HILL = { sun = nil, clock = 9, latitude = -20, moon = 2.7, exposure = 0.1, density = 0.19, haze = 0.55 }
local AIR = { "Color", "Decay", "Density", "Haze", "Glare", "Offset" }
local SKY = { "ClockTime", "GeographicLatitude", "Brightness", "ColorShift_Top", "EnvironmentSpecularScale" }

return function(t)
	local fake = require("../scripts/start/fake")(1280, 760, { world = true })
	local C = fake.env.Color3.fromRGB
	local Look = fake.req("client/Road/Look")
	local lighting = fake.env.game:GetService("Lighting")
	local day = table.clone(HILL)
	for _, name in { "moonColor", "ambient", "outdoor", "air", "decay", "mist" } do
		day[name] = C(240, 170, 130)
	end
	day.contrast, day.saturation = 0.09, 0.14
	local function read()
		local air, grade, out = lighting:FindFirstChild("RoadAir"), lighting:FindFirstChild("RoadGrade"), {}
		for _, name in AIR do
			out[name] = tostring(air[name])
		end
		for _, name in SKY do
			out[name] = tostring(lighting[name])
		end
		local tint = grade.TintColor
		return out,
			{
				exposure = lighting.ExposureCompensation,
				contrast = grade.Contrast,
				tint = { tint.R * 255, tint.G * 255, tint.B * 255 },
				ambient = { lighting.Ambient.R * 255, lighting.Ambient.G * 255, lighting.Ambient.B * 255 },
			}
	end
	Look.apply(day, 0)
	Look.under(1, 0)
	for _ = 1, 200 do
		Look.step(1 / 60)
	end
	local baked, clear = read()
	local steps = {}
	for i = 1, 100 do -- into the dark, and out again
		Look.under(1, if i <= 50 then i / 50 else (100 - i) / 50)
		local now, light = read()
		steps[i] = { now, light }
	end
	local dark = steps[50][2]

	t.test("into the dark and out again nothing changes that the engine works into its fog", function()
		t.ok(dark.exposure < clear.exposure - 0.5, "it did not get dark")
		for i, s in steps do
			for name, x in baked do
				t.eq(s[1][name], x, name .. " at step " .. i)
			end
		end
		for _, name in Ink.BAKED do
			t.eq(Ink.TO[name], nil, name)
		end
	end)
	t.test("the dark comes softly: no step is seen", function()
		local last = clear
		for i, s in steps do
			t.ok(math.abs(s[2].exposure - last.exposure) < 0.04, "a jump at " .. i)
			t.ok(math.abs(s[2].tint[1] - last.tint[1]) < 6, "a jump of the tint at " .. i)
			last = s[2]
		end
		t.near(last.exposure, clear.exposure, 1e-4, "the light did not come back")
	end)
	t.test("far water is deep blue-green, not black", function()
		-- the turquoise measured in docs/pictures/look-95/1-water-band-outside.jpg
		local r, g, b = Ink.seen(0, 122, 146, dark, clear.exposure)
		t.ok(g > 45 and b > 55, `black: {r} {g} {b}`)
		t.ok(g < 80 and b < 95, `not dark: {r} {g} {b}`)
		t.ok(b > g and g > r + 30, `no blue-green: {r} {g} {b}`)
	end)
	t.test("the crew is not green, and the lantern burns against the dark", function()
		t.ok(dark.tint[1] / dark.tint[2] >= 166 / 222 - 0.002, "greener than PLUNGE")
		t.ok(dark.tint[1] / dark.tint[3] >= 166 / 228 - 0.002, "bluer than PLUNGE")
		t.ok(Ink.lamp(0) == 1 and Ink.lamp(1) > 1.5)
	end)
	t.test("with the lamps off it is as dark in the bus as it was before", function()
		local r, g, b = Ink.seen(dark.ambient[1], dark.ambient[2], dark.ambient[3], dark, clear.exposure)
		t.ok((r + g + b) / 3 > 18 and (r + g + b) / 3 < 42, `{r} {g} {b}; it was 20, 26, 42`)
	end)
end
