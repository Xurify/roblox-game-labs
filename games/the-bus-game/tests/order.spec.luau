--!strict
-- News that takes long to draw must not be written over the news that came after it.
local Follow = require("../src/shared/Sim/Follow")

return function(t)
	local function go(co: thread)
		local ok, why = coroutine.resume(co)
		assert(ok, why)
	end
	local function fresh(): any
		return { phase = "road", leg = 1, since = 0, riders = {}, crew = {}, spots = {}, lamps = {}, windows = {} }
	end

	t.test("the bus drives on while the kids of the stop are still being built", function()
		local state = fresh()
		local builder: thread? = nil
		local returned = false
		go(coroutine.create(function()
			Follow.show(state, "phase", { phase = "stop", leg = 1, since = 5 }, function()
				builder = coroutine.running()
				coroutine.yield()
			end, go)
			returned = true
		end))
		t.eq(state.phase, "stop")
		Follow.show(state, "cards", { spots = { { id = 3, spot = 1 } } }, function() end, go)
		t.eq(#state.spots, 1)
		Follow.show(state, "phase", { phase = "road", leg = 2, since = 8 }, function() end, go)
		t.ok(not returned, "the caller waits until all is drawn")
		go(builder :: thread)
		t.ok(returned, "and goes on then")
		t.eq(state.phase, "road")
		t.eq(state.leg, 2)
	end)

	t.test("a mistake while drawing is told, and the state is right all the same", function()
		local state = fresh()
		local ok, why = Follow.show(state, "phase", { phase = "stop", leg = 1, since = 5 }, function()
			error("no such kid")
		end, go)
		t.ok(not ok and string.find(tostring(why), "no such kid", 1, true) ~= nil)
		t.eq(state.phase, "stop")
	end)
end
