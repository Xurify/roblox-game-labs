--!nocheck
-- the control panel: everything pale, everything there, and some of it on. The windscreen with rain on it and the wipers
return function(e)
	local v3 = e.v3
	local Switches = e.client("Bus/Inside/Switches")
	local board = e.kit.obj("Model")
	board.Parent = e.WORLD
	-- the one that belongs to the bus is in the still picture already: this one stands in its place
	for i = #e.still, 1, -1 do
		local n = e.still[i].name
		if
			string.find(n, "^Switch_")
			or string.find(n, "^Later_")
			or string.find(n, "^PowerLamp")
			or n == "Pilot"
			or n == "Panel"
			or n == "PanelFace"
			or n == "PowerNeedle"
			or n == "LampPlug"
		then
			table.remove(e.still, i)
		end
	end
	local b = Switches.build(board)
	local function set(on, has)
		Switches.set(b, {
			rows = { false, on, false, false, false },
			motor = false,
			rest = false,
			out = false,
			power = 3,
			used = if on then 3 else 0,
			heat = true,
			windows = true,
			red = true,
			lock = true,
			more = {
				head = on,
				wipers = on,
				bolt = false,
				radio = on,
				has = { head = has, wipers = has, bolt = has, radio = has },
			},
		}, {})
		for _ = 1, 60 do
			Switches.step(b, 1 / 60, 0)
		end
	end
	local P = e.BusPlan.PANEL
	local eye = P * v3(0, 0.05, 2.1)
	set(false, false)
	e.shot("panel-pale", eye, P * v3(0, 0, 0), 55)
	set(true, true)
	e.shot("panel-on", eye, P * v3(0, 0, 0), 55)
	e.shot("panel-last-row", P * v3(0, -0.45, 1.05), P * v3(0, -0.5, 0), 55)

	-- the windscreen
	local Cockpit = e.client("Later/Cockpit")
	local c = Cockpit.new({
		kit = { parent = e.WORLD, sound = function() end },
		bus = { shell = { outer = e.shell.outer, model = board }, setHeadlights = function() end },
		state = function()
			return nil
		end,
	})
	local more = { head = false, wipers = false, bolt = false, radio = false }
	more.has = { head = true, wipers = true, bolt = true, radio = true }
	c:panel({ more = more })
	local from, to = v3(-5.2, 5.9, -17.1), v3(-3.6, 5.8, -27)
	for name, k in { ["glass-clean"] = 0, ["glass-splash"] = 0.45, ["glass-worst"] = 1 } do
		c.want, c.k, c.drawn = k, k, nil
		c:step(1 / 60)
		e.shot(name, from, to, 70)
	end
	more.wipers = true
	c:panel({ more = more })
	for _ = 1, 24 do
		c:step(1 / 60)
	end
	e.shot("glass-wipers", from, to, 70)
end
