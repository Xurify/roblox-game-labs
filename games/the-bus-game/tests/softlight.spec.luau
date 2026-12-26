--!nocheck
-- The light of the mock-ups: shadows keep their colour, storm and dive stay dark. And the soft tones of trees.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local SoftLight = require("../src/shared/Sim/SoftLight")
local Leaf = luau.load(
	fs.readFile("src/client/Kit/Leaf.luau"),
	{ debugName = "Leaf", environment = { Color3 = R.Color3, math = math } }
)()
local function light(c)
	return c.R * 0.3 + c.G * 0.59 + c.B * 0.11
end

return function(t)
	t.test("the evening on the hill: shadows are lighter and no longer violet", function()
		local r, g, b = SoftLight.shadow(96, 86, 116, 1)
		t.ok(r > 115 and g > 100, `still dark: {r} {g}`)
		t.ok(r > b, "violet light turns brown wood black")
	end)
	t.test("nothing gets darker, not even on a bright day", function()
		for _, c in { { 96, 86, 116 }, { 160, 150, 170 }, { 58, 64, 74 }, { 0, 0, 0 } } do
			for k = 0, 1, 0.25 do
				local r, g, b = SoftLight.shadow(c[1], c[2], c[3], k)
				t.ok(r >= c[1] and g >= c[2] and b >= c[3], `darker at {k}`)
			end
		end
	end)
	t.test("storm, dive and fog keep their dark", function()
		t.eq(SoftLight.calm({}), 1)
		t.ok(SoftLight.calm({ gloom = 1 }) < 0.25, "the storm is lit")
		t.eq(SoftLight.calm({ wet = 1 }), 0, "under water")
		t.eq(SoftLight.calm({ murk = 1 }), 0, "in the fog")
		local r, g, b = SoftLight.shadow(70, 92, 112, SoftLight.calm({ wet = 1 }))
		t.ok(r == 70 and g == 92 and b == 112, "the deep changed its colour")
		t.eq(SoftLight.contrast(0.08, 0), 0.08)
	end)
	t.test("the evening sun is weaker and creamier, and faces away from it are not dark", function()
		local power, r, g, b = SoftLight.sun(2.7, 255, 196, 120, 1)
		t.ok(power < 2 and power > 1.5, `power {power}`)
		t.ok(b > 170 and r > g and g > b, "still orange, or no evening any more")
		local or_, og, ob = SoftLight.sky(113, 106, 144, 1)
		t.ok(or_ > 145 and og > 135 and ob - or_ < 15, "violet faces")
		t.eq(SoftLight.colour(0.14, 1), 0)
		t.eq(SoftLight.colour(-0.2, 1), -0.2, "the storm got its colours back")
		local p, x = SoftLight.sun(2.7, 255, 196, 120, 0)
		t.ok(p == 2.7 and x == 255 and SoftLight.colour(0.14, 0) == 0.14, "the deep changed")
	end)
	t.test("the storm lights the shade in plum and hardly makes the picture harder", function()
		local sky, shadow = SoftLight.gale({ 104, 118, 116 }, { 66, 73, 77 }, 1)
		t.ok(sky[1] > 120 and sky[3] > sky[2], "greenish and dark")
		t.ok(shadow[1] >= 76 and shadow[3] >= 86, "dark faces")
		local none = SoftLight.gale({ 104, 118, 116 }, { 66, 73, 77 }, 0)
		t.ok(none[1] == 104 and none[2] == 118, "it counts without a storm")
		t.ok(SoftLight.STORM.contrast <= 0.02, "contrast takes the colour out of dark wood")
	end)
	t.test("the picture is softer than before, and the lamps weaker", function()
		t.ok(SoftLight.contrast(0.09, 1) < 0.06, "as hard as before")
		t.ok(SoftLight.bloom(0.34, 1) < 0.34 and SoftLight.LAMPS < 1 and SoftLight.ROWS.power < 0.54)
	end)
	t.test("a crown has light on top, its own colour in the middle and shade below", function()
		local col = R.Color3.fromRGB(142, 156, 62)
		local down, mid, up = Leaf.tone(col, -1), Leaf.tone(col, 0.12), Leaf.tone(col, 1)
		t.ok(light(up) > light(mid) * 1.06, "no light on top")
		t.ok(light(down) < light(mid) * 0.88, "no shade")
		t.ok(light(down) > light(mid) * 0.6, "the shade is black")
		t.near(mid.G, col.G, 0.01, "the middle has another colour")
	end)
end
