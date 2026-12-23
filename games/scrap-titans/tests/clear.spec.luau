--!nocheck
-- Captions never cover a face.
local Clear = require("../src/shared/Sim/Clear")

local function face(x, y, w, h)
	return { x = x, y = y, w = w, h = h, weight = Clear.Face }
end
local A, B = { x = 0, y = 0, w = 100, h = 40 }, { x = 300, y = 0, w = 100, h = 40 }

return function(t)
	t.test("clear: the first place wins while it is free", function()
		t.eq(Clear.pick({ A, B }, { face(150, 0, 50, 50) }), 1)
	end)
	t.test("clear: a face in the first place sends the caption to the second", function()
		t.eq(Clear.pick({ A, B }, { face(90, 30, 80, 80) }), 2)
	end)
	t.test("clear: even a corner of a face counts as covering it", function()
		t.ok(Clear.cost(A, { face(99, 39, 200, 200) }) >= 1)
	end)
	t.test("clear: with no free place it takes the one that hides least", function()
		t.eq(Clear.pick({ A, B }, { face(0, 0, 60, 40), face(390, 0, 100, 40) }), 2)
	end)
	t.test("clear: a caption does not jump about", function()
		t.eq(Clear.pick({ A, B }, {}, 2), 2)
		t.eq(Clear.pick({ A, B }, { face(10, 0, 40, 40), face(310, 0, 40, 40) }, 2), 2)
		t.eq(Clear.pick({ A, B }, { face(310, 0, 40, 40) }, 2), 1)
	end)
	t.test("clear: boxes stay inside the screen", function()
		local b = Clear.box(0.95, 0.99, 400, 60, 1000, 500, 20)
		t.eq(b.x + b.w, 980)
		t.eq(b.y + b.h, 480)
	end)
end
