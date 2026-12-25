-- Arms stay outside of bodies, whatever a pose asks for: 12,000 random wishes per body, for the crew, a kid and a parent.
-- Before Sim/Arms, 194 of 288 measured poses had more than 5% of an arm inside the body.
local Arms = require("../src/shared/Sim/Arms")
local Rng = require("../src/shared/Sim/Rng")

local v = vector.create
local BODIES = {
	kid = {
		trunk = Arms.trunk({ { 0.8, 0.56, 0.52 }, { 0.45, 1.06, 0.96 }, { 0.18, 1.2, 1.1 }, { -0.18, 0.98, 0.86 } }),
		limb = { a = 0.33, b = 0.4, ra = 0.17, rb = 0.145, paw = 0.14, slide = 0.25 },
		shoulder = v(0.46, 0.54, -0.04),
	},
	parent = {
		trunk = Arms.trunk({
			{ 2, 0.84, 0.8 },
			{ 1.52, 1.76, 1.48 },
			{ 1.02, 2, 1.8 },
			{ 0.5, 2.12, 1.98 },
			{ -0.2, 1.62, 1.44 },
		}),
		limb = { a = 0.84, b = 0.82, ra = 0.22, rb = 0.19, paw = 0.18, slide = 0.38 },
		shoulder = v(0.84, 1.56, -0.02),
	},
	crew = {
		trunk = Arms.trunk({
			{ 3.72, 1.16, 1.14 },
			{ 3.15, 2.16, 1.86 },
			{ 2.35, 2.56, 2.36 },
			{ 1.5, 2.76, 2.5 },
			{ 0.96, 2.76, 2.46 },
		}, 2.3),
		limb = { a = 0.98, b = 0.8, ra = 0.35, rb = 0.36, paw = 0.42, slide = 0.5 },
		shoulder = v(1.05, 3.06, -0.04),
	},
}

return function(t)
	for name, b in BODIES do
		local l = b.limb
		local long = l.a + l.b
		t.test(name .. ": a paw in front of the body never has its arm inside", function()
			local rng = Rng.new(7)
			for _ = 1, 12000 do
				local side = if rng:next() < 0.5 then -1 else 1
				local from = v(b.shoulder.x * side, b.shoulder.y, b.shoulder.z)
				-- on its own side or up to the middle, from the belly up to the shoulder, also deep inside the body
				local to = from + v(-side * rng:next() * b.shoulder.x, -rng:next() * long * 0.75, -rng:next() * long)
				local s, e, p = Arms.solve(b.trunk, l, from, to, v(side, -0.5, 0.3))
				local part, deep = Arms.measure(b.trunk, { s, e, p })
				t.ok(deep < l.ra * 0.35, `{deep} deep ({math.floor(part * 100)}%), wish {to}`)
				t.ok(Arms.out(b.trunk, p) > 0, `paw inside, wish {to}`)
				t.near(vector.magnitude(e - s), l.a, 0.01, "upper arm")
				t.near(vector.magnitude(p - e), l.b, 0.01, "lower arm")
			end
		end)
		t.test(name .. ": the shoulder stays in its sleeve, wherever the paw wants to go", function()
			local rng = Rng.new(11)
			local came = 0
			for _ = 1, 6000 do
				local side = if rng:next() < 0.5 then -1 else 1
				local from = v(b.shoulder.x * side, b.shoulder.y, b.shoulder.z)
				local to = from + v(rng:next() * 2 - 1, rng:next() * 2 - 1, rng:next() * 2 - 1) * long * 1.6
				local s = Arms.solve(b.trunk, l, from, to, v(side, -0.5, 0.3))
				came = math.max(came, vector.magnitude(s - from))
				t.ok(Arms.out(b.trunk, s) <= l.ra * 0.1, `{Arms.out(b.trunk, s)} away from the coat, wish {to}`)
			end
			t.ok(came > l.slide * 0.5, "it never came along")
		end)
		t.test(name .. ": a small step of the wish is a small step of the elbow", function()
			local last
			for i = 0, 400 do
				local k = i / 400
				local to = b.shoulder + v(-k * b.shoulder.x, -long * 0.5, -long * 0.75 * math.sin(k * 1.5))
				local _, e = Arms.solve(b.trunk, l, b.shoulder, to, v(1, -0.5, 0.3))
				t.ok(not last or vector.magnitude(e - last) < long * 0.06, `jump at {k}`)
				last = e
			end
		end)
	end
	t.test("an arm that is free keeps the elbow its pose asked for", function()
		local b = BODIES.crew
		local s, e = Arms.solve(b.trunk, b.limb, b.shoulder, v(2.2, 3.4, -0.6), v(0, -1, 0))
		t.ok(e.y < s.y, "elbow down")
	end)
end
