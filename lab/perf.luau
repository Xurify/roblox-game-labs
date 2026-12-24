local PICTURES = false -- perf.py --pictures sets this
-- How long the work of one frame takes, by part, while a route plays. Reads engine counters only, so it adds almost nothing.
-- 240 frames a second leaves 4.17 ms for each part that runs side by side (main thread, render thread, graphics card).
-- Lines start with LAB_PERF; lab/perf.py reads them.
return function(Lab)
	local RunService = game:GetService("RunService")
	local Stats: any = game:GetService("Stats")
	local BUDGET = 1000 / 240
	if not PICTURES then
		-- a screenshot reads the picture back from the graphics card and stalls it
		Lab.shot = function()
			task.wait(0.2)
		end
	end
	local WARM = 8 -- seconds of loading that a loading screen may hide

	local function read(name: string): (() -> number)?
		local ok, v = pcall(function()
			return Stats[name]
		end)
		if ok and type(v) == "number" then
			return function()
				return Stats[name]
			end
		end
		print("LAB_PERF missing|" .. name)
		return nil
	end

	local rows: { [string]: { number } } = {}
	local order = {}
	local function keep(name: string, v: number)
		local r = rows[name]
		if not r then
			r = {}
			rows[name] = r
			table.insert(order, name)
		end
		table.insert(r, v)
	end

	local timers = {
		{ "frame", read("FrameTime") },
		{ "renderCpu", read("RenderCPUFrameTime") },
		{ "gpu", read("RenderGPUFrameTime") },
		{ "heartbeat", read("HeartbeatTime") },
		{ "physics", read("PhysicsStepTime") },
	}
	local counters = {
		{ "drawScene", read("SceneDrawcallCount") },
		{ "drawShadow", read("ShadowsDrawcallCount") },
		{ "drawUi2d", read("UI2DDrawcallCount") },
		{ "drawUi3d", read("UI3DDrawcallCount") },
		{ "triScene", read("SceneTriangleCount") },
		{ "triShadow", read("ShadowsTriangleCount") },
		{ "instances", read("InstanceCount") },
		{ "movingParts", read("MovingPrimitivesCount") },
	}

	local began = os.clock()
	local a, b, c, d, e = 0, 0, 0, 0, 0
	local last = 0
	local bad: { [number]: { number } } = {} -- second -> { frames, frames longer than 25 ms, worst }
	local long: { { number } } = {} -- the longest frames: when, how long, scripts before drawing, scripts and physics after it, drawing
	RunService:BindToRenderStep("LabPerfFirst", -100000, function()
		a = os.clock()
	end)
	RunService:BindToRenderStep("LabPerfLast", 100000, function()
		b = os.clock()
	end)
	RunService.PreAnimation:Connect(function()
		c = os.clock()
	end)
	RunService.PreSimulation:Connect(function()
		d = os.clock()
	end)
	RunService.PostSimulation:Connect(function()
		e = os.clock()
		if e - began < WARM or a == 0 or c == 0 then
			return
		end
		-- "wait" holds the engine's own drawing work and the wait for the frame cap, so it is no measure of work
		local scripts = (b - a + e - c) * 1000
		keep("renderStep", (b - a) * 1000)
		keep("wait", (c - b) * 1000)
		keep("animation", (d - c) * 1000)
		keep("simulation", (e - d) * 1000)
		for _, t in timers do
			local get = t[2]
			if get then
				local v = get() * 1000
				keep(t[1], v)
				if t[1] == "heartbeat" then
					scripts += v
				end
			end
		end
		keep("mainWork", scripts)
		if last == 0 then
			last = e
			return
		end
		local whole = (e - last) * 1000
		last = e
		keep("wholeFrame", whole)
		if whole > 40 and #long < 400 then
			table.insert(long, { Lab.time(), whole, (b - a) * 1000, (e - c) * 1000, Stats.HeartbeatTime * 1000, Stats.RenderCPUFrameTime * 1000 })
		end
		local worst = whole
		local s = math.floor(Lab.time())
		local r = bad[s]
		if not r then
			r = { 0, 0, 0 }
			bad[s] = r
		end
		r[1] += 1
		if worst > 25 then
			r[2] += 1
		end
		r[3] = math.max(r[3], worst)
	end)
	local alive = true
	task.spawn(function()
		while alive do
			task.wait(1)
			if os.clock() - began > WARM then
				for _, t in counters do
					local get = t[2]
					if get then
						keep(t[1], get())
					end
				end
				local ok, mem = pcall(function()
					return Stats:GetTotalMemoryUsageMb()
				end)
				if ok then
					keep("memoryMb", mem)
				end
			end
		end
	end)

	return function()
		alive = false
		local cap = "?"
		pcall(function()
			cap = tostring((UserSettings() :: any).GameSettings.FramerateCap)
		end)
		local vp = workspace.CurrentCamera.ViewportSize
		print(string.format("LAB_PERF about|cap %s|view %dx%d|secs %.0f", cap, vp.X, vp.Y, os.clock() - began))
		for _, name in order do
			local r = rows[name]
			table.sort(r)
			local n = #r
			local function at(q: number): number
				return r[math.clamp(math.ceil(n * q), 1, n)]
			end
			local over = 0
			for _, v in r do
				if v > BUDGET then
					over += 1
				end
			end
			print(
				string.format(
					"LAB_PERF row|%s|%d|%.4f|%.4f|%.4f|%.4f|%.4f|%.1f",
					name,
					n,
					at(0.5),
					at(0.95),
					at(0.99),
					at(0.999),
					r[n],
					over / n * 100
				)
			)
		end
		local list = {}
		for s, r in bad do
			table.insert(list, { s, r[1], r[2], r[3] })
		end
		table.sort(list, function(x, y)
			return x[4] > y[4]
		end)
		for i = 1, math.min(12, #list) do
			local x = list[i]
			print(string.format("LAB_PERF second|%d|%d|%d|%.1f", x[1], x[2], x[3], x[4]))
		end
		table.sort(long, function(x, y)
			return x[2] > y[2]
		end)
		for i = 1, math.min(20, #long) do
			print(string.format("LAB_PERF long|%.1f|%.0f|%.1f|%.1f|%.1f|%.1f", table.unpack(long[i])))
		end
	end
end
