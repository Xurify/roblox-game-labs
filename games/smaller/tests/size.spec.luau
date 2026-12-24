local Body = require("../src/shared/Sim/Body")
local Room = require("../src/shared/Sim/Room")
local Size = require("../src/shared/Sim/Size")
local Town = require("../src/shared/Sim/Town")

return function(t)
	t.test("you only ever get smaller, without a jump, from a person to a thumb", function()
		for _, late in { 0, 55 } do
			local last = Size.at(0, late)
			t.near(last, 50, 0.01)
			for s = 0.1, 260, 0.1 do
				local h = Size.at(s, late)
				t.ok(h <= last + 1e-9, "never bigger, at " .. s)
				t.ok(h > last * 0.97, "no jump at " .. s)
				last = h
			end
			t.near(last, 2, 0.001)
		end
	end)
	t.test("the late one is still big when the other is a thumb", function()
		t.ok(Size.at(90, 55) > 25 and Size.at(90) < 4)
	end)
	local function env(weight)
		return { t = 0, weight = weight or 0 }
	end
	t.test("a jump is as high as promised at every size and with every weight", function()
		local w = Room.world({}, Town.solids())
		for _, h in { 50, 30, 12, 5, 2 } do
			local b = Body.new(70, 0, 60, h)
			local top = 0
			for i = 1, 60 do
				Body.step(b, { x = 0, z = 0, jump = i == 1, held = true }, 1 / 60, w, env())
				top = math.max(top, b.y)
			end
			t.near(top / Size.jump(h), 1, 0.08, "jump at " .. h)
			t.eq(b.ground, true)
			t.eq(b.y, 0)
		end
	end)
	t.test("the same walk at 15 and at 240 frames ends at the same place", function()
		local w = Room.world({}, Town.solids())
		for _, h in { 50, 9, 2 } do
			local out = {}
			for _, fps in { 15, 60, 240 } do
				local b = Body.new(30, 0, 40, h)
				for _ = 1, fps * 1.5 do
					Body.step(b, { x = 0.8, z = -0.6, jump = false, held = false }, 1 / fps, w, env())
				end
				table.insert(out, b)
			end
			t.near(out[1].x, out[3].x, h * 0.35, "x at " .. h)
			t.near(out[2].x, out[3].x, h * 0.1, "x at " .. h)
		end
	end)
	t.test("leaning on a wall for a minute while shrinking does not shake", function()
		local w = Room.world({ drawers = true }, Town.solids())
		local b = Body.new(30, 0, 40, 50)
		local worst = 0
		for i = 1, 60 * 120 do
			b.h = Size.at(i / 60)
			local x, z = b.x, b.z
			Body.step(b, { x = -0.7, z = -0.7, jump = false, held = false }, 1 / 60, w, env())
			-- after the first seconds it may only creep on as it gets thinner
			if i > 180 then
				worst = math.max(worst, math.abs(b.x - x), math.abs(b.z - z))
			end
		end
		t.ok(worst < 0.12, "shook by " .. worst)
	end)
	t.test("wool carries a small one up all four drawers, and the ruler is wide enough", function()
		local w = Room.world({ drawers = true, ruler = true }, Town.solids())
		local b = Body.new(190, 0, 113, 2)
		for _ = 1, 60 * 12 do
			Body.step(b, { x = 1, z = 0, jump = false, held = false }, 1 / 60, w, env())
			if b.x > 225 then
				break
			end
		end
		t.near(b.y, 26, 0.01, "on top of the chest")
		b.x, b.z, b.vx, b.vz = 234.7, 126, 0, 0
		for _ = 1, 60 * 2 do
			Body.step(b, { x = 0, z = 1, jump = false, held = false }, 1 / 60, w, env())
		end
		t.ok(b.z > 149 and b.y >= 26, `over the ruler to the sill: {b.z}, {b.y}`)
	end)
	t.test("the wagon keeps you in it, without slipping, forwards and backwards", function()
		local Train = require("../src/shared/Sim/Train")
		local w = Room.world({ wagon = true, points = true, flap = true }, Town.solids())
		local tr = Train.new()
		local b = Body.new(85, 1.6, 125, 2)
		local rode, far = 0, 0
		for i = 1, 60 * 90 do
			Train.step(tr, true, 1 / 60)
			local v = tr.v * Train.dir(tr)
			local wagon = Train.pose(tr.s - Train.Gap, v)
			local stands = tr.wait > 0 and math.abs(tr.s - Train.Home) < 0.1
			local go = not b.ride and stands and i < 60 * 60
			Body.step(b, { x = if go then -1 else 0, z = 0, jump = false, held = false }, 1 / 60, w, {
				t = i / 60,
				weight = 1,
				loco = Train.pose(tr.s, v),
				wagon = wagon,
			})
			if b.ride then
				rode += 1
				far = math.max(far, b.x)
				t.ok((b.x - wagon.x) ^ 2 + (b.z - wagon.z) ^ 2 < 16, "in the wagon")
			end
		end
		t.ok(rode > 60 * 25, "rode " .. rode)
		t.ok(far > 420, "to the end of the hall, " .. far)
	end)
	t.test("the flap lets you out of the hall, but not in", function()
		local w = Room.world({}, Town.solids())
		local b = Body.new(252, 0, 70, 2)
		for _ = 1, 120 do
			Body.step(b, { x = -1, z = 0, jump = false, held = false }, 1 / 60, w, env())
		end
		t.ok(b.x < 240, "back in the room: " .. b.x)
		for _ = 1, 240 do
			Body.step(b, { x = 1, z = 0, jump = true, held = true }, 1 / 60, w, env())
		end
		t.ok(b.x < 243.3, "not through: " .. b.x)
	end)
	t.test("only a thumb fits through the little door", function()
		local w = Room.world({}, Town.solids())
		for _, c in { { 3, false }, { 2.9, false }, { 2.5, true }, { 2, true } } do
			local b = Body.new(440, 0, 150, c[1])
			for _ = 1, 120 do
				Body.step(b, { x = 1, z = 0, jump = false, held = false }, 1 / 60, w, env())
			end
			t.eq(b.x > 456, c[2], "size " .. c[1])
		end
	end)
end
