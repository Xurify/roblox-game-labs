-- Plays whole evenings with real keys, like a careful child: looks, walks with W and the arrow keys, holds E.
-- go.sh puts the plan in: one word per evening, for example  wall train high all none
return function(Lab)
	local PLAN = string.split("@PLAN@", " ")
	local RS = game:GetService("ReplicatedStorage")
	local Run = game:GetService("RunService")
	local Sim = RS:WaitForChild("Shared", 20).Sim
	local Nav, Room, Round, Size, Train =
		require(Sim.Nav), require(Sim.Room), require(Sim.Round), require(Sim.Size), require(Sim.Train)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	Watch.wait()
	local PHONE = "@PHONE@" == "yes" -- then the buttons are tapped; walking and turning come from here, not from a finger
	local down = {}
	local function tap(id, secs)
		local b
		for _, o in Lab.player.PlayerGui:GetDescendants() do
			b = if o:IsA("GuiButton") and o.Name == id then o else b
		end
		if not b then
			Lab.log("NO BUTTON", id)
			return
		end
		task.spawn(Lab.click, b, secs or 0.08)
	end
	if PHONE then
		local Controls = require(client:WaitForChild("Controls", 20))
		Controls.move = function()
			local function on(k)
				return if down[k] then 1 else 0
			end
			return Vector2.new(on("D") - on("A"), on("W") - on("S"))
		end
		Controls.look = function(dt)
			return ((down.Right and 1 or 0) - (down.Left and 1 or 0)) * dt * 2.6, 0
		end
	end
	local function hold(k, on)
		if (down[k] or false) ~= on then
			down[k] = on
			if not PHONE then
				print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k)
			elseif k == "E" and on then
				tap("Use", 1.9)
			end
		end
	end
	local function free()
		for k in down do
			hold(k, false)
		end
	end
	local last = 0
	local function press(k, gap)
		if os.clock() - last > (gap or 0.5) then
			last = os.clock()
			if PHONE then
				tap("Use")
			else
				print("LAB_CMD key " .. k .. " 0.07")
			end
			return true
		end
		return false
	end
	local shots = {}
	local evening = 0
	local function shot(name)
		name = evening .. "-" .. name
		if not shots[name] then
			shots[name] = true
			task.spawn(Lab.shot, name)
		end
	end
	-- twelve pictures in a row, sheets.py puts them on one page. Only for plans with +film
	local filming = false
	local filmed = {}
	local function film(name, gap)
		if not filming or filmed[name] then
			return
		end
		filmed[name] = true
		task.spawn(function()
			for i = 1, 12 do
				task.spawn(Lab.shot, string.format("film-%s-%02d", name, i))
				task.wait(gap)
			end
		end)
	end
	local function wait(want, max)
		local t = os.clock()
		while Watch.state ~= want and os.clock() - t < max do
			task.wait(0.05)
		end
		if Watch.state ~= want then
			Lab.log("NEVER", want, "still", Watch.state)
		end
		return Watch.state == want
	end
	-- every beat of the game with its second, the size and the place
	task.spawn(function()
		local seen = 0
		while true do
			while seen < #Watch.beats do
				seen += 1
				local b = Watch.beats[seen]
				local d = b.detail
				if type(d) == "table" then
					local s = {}
					for k, v in d do
						table.insert(
							s,
							tostring(k) .. "=" .. (type(v) == "table" and table.concat(v, ",") or tostring(v))
						)
					end
					d = table.concat(s, " ")
				end
				local r, p = Watch.round, Watch.body
				Lab.log(
					"BEAT",
					string.format("%.1f", r and r.t or 0),
					b.what,
					d == nil and "" or d,
					p and string.format("size %.1f at %.0f,%.0f,%.0f", p.h, p.x, p.y, p.z) or ""
				)
			end
			task.wait(0.05)
		end
	end)
	-- how even the picture moves: the camera's speed from frame to frame while walking
	local jerk, frames, worst, slow = 0, 0, 0, 0
	do
		local lastAt, lastV = nil, nil
		Run:BindToRenderStep("LabSmooth", Enum.RenderPriority.Last.Value, function(dt)
			local b = Watch.body
			if Watch.state ~= "play" or not b then
				lastAt = nil
				return
			end
			local at = workspace.CurrentCamera.CFrame.Position
			if lastAt then
				local v = (at - lastAt) / dt
				if lastV then
					local j = (v - lastV).Magnitude / Size.speed(b.h)
					jerk += j
					frames += 1
					if j > 1.6 then
						slow += 1
					end
					worst = math.max(worst, j)
				end
				lastV = v
			end
			lastAt = at
			if b.y < -0.01 then
				Lab.log("FELL", b.x, b.y, b.z)
			end
		end)
	end

	local fields = {}
	local function field(r, h, goal, gx, gy, gz)
		local d = r.done
		local size = if h > 28 then 38 elseif h > 6 then 9 elseif h > 3.2 then 4.4 else 2.4
		local key = `{size}{goal}{d.drawers and 1 or 0}{d.ruler and 1 or 0}{d.biscuit and 1 or 0}{d.flap and 1 or 0}`
		if not fields[key] then
			fields[key] = Nav.build(r.world, size, gx, gy, gz, 3)
		end
		return fields[key]
	end
	-- the hands: turn to where it goes and walk
	local jumpAt = 0
	local function steer(dx, dz, jump)
		local cam = workspace.CurrentCamera.CFrame
		local look = cam.LookVector
		local yaw = math.atan2(-look.X, -look.Z)
		if dx == 0 and dz == 0 then
			hold("W", false)
			hold("S", false)
			hold("A", false)
			hold("D", false)
			hold("Left", false)
			hold("Right", false)
			return 0
		end
		local want = math.atan2(-dx, -dz)
		local off = (want - yaw + math.pi) % (2 * math.pi) - math.pi -- positive = to the left
		hold("Left", off > 0.16)
		hold("Right", off < -0.16)
		hold("W", math.abs(off) < 1.18)
		hold("S", math.abs(off) > 1.96)
		hold("A", off > 0.4 and off < 2.74)
		hold("D", off < -0.4 and off > -2.74)
		if jump and os.clock() - jumpAt > 0.45 then
			jumpAt = os.clock()
			if PHONE then
				tap("Jump", 0.2)
			else
				print("LAB_CMD key Space 0.2")
			end
		end
		return off
	end
	local function toward(b, x, z, near)
		local dx, dz = x - b.x, z - b.z
		local d = math.sqrt(dx * dx + dz * dz)
		if d < near then
			steer(0, 0)
			return true
		end
		steer(dx / d, dz / d)
		return false
	end
	local function follow(r, b, goal, gx, gy, gz)
		local f = field(r, b.h, goal, gx, gy, gz)
		local n = Nav.at(f, b.x, b.y, b.z)
		if not n then
			return nil
		end
		if n.cost < 3 then
			return toward(b, gx, gz, 0.8)
		end
		local to = f.nodes[n.to]
		local ahead = to
		for _ = 1, 3 do
			local q = ahead.to and f.nodes[ahead.to]
			if not q or math.abs(q.y - b.y) > 0.2 or math.abs(to.y - b.y) > 0.2 or b.y > 4 then
				break
			end
			ahead = q
		end
		local rise, far = to.y - b.y, math.max(math.abs(to.x - n.x), math.abs(to.z - n.z))
		local jump = b.ground and not b.climb and (rise > Size.step(b.h) and rise < Size.jump(b.h) or far > 2.5)
		local dx, dz = ahead.x - b.x, ahead.z - b.z
		local d = math.max(0.01, math.sqrt(dx * dx + dz * dz))
		steer(dx / d, dz / d, jump)
		return false
	end

	local SETS = {
		wall = { "biscuit" },
		train = { "wagon", "points" },
		high = { "drawers", "ruler" },
		all = { "drawers", "ruler", "biscuit", "wagon", "points" },
		cat = { "cat" },
		none = {},
	}
	task.wait(2.5)
	Lab.log("fps on the title", string.format("%.0f", Lab.fps(1)))
	shot("title")
	do
		local part = Instance.new("Part")
		local l = Instance.new("PointLight")
		l.Range = 200
		l.Parent = part
		Lab.log("a point light may reach", l.Range)
	end
	Lab.audit("title")
	-- the matchbox opens when the world is made
	local Hud = require(client:WaitForChild("Ui", 20):WaitForChild("Hud", 20))
	local t0 = os.clock()
	while not Hud.titled and os.clock() - t0 < 90 do
		task.wait(0.1)
	end
	Lab.log("the title is ready after", string.format("%.0f s", os.clock() - t0))
	task.wait(0.8)
	if PHONE then
		tap("Play")
	else
		print("LAB_CMD key Enter 0.07")
	end
	if not wait("play", 10) then -- a busy PC may swallow the first key
		print("LAB_CMD key E 0.07")
		wait("play", 10)
	end
	local Sound = require(client:WaitForChild("Sound", 20))
	Lab.log("sounds ready", Sound.ready, "missing", #Sound.missing, table.concat(Sound.missing, " | "))
	for e, plan in PLAN do
		evening = e
		Lab.log("EVENING", e, plan)
		local cup = string.find(plan, "+cup", 1, true) ~= nil
		filming = string.find(plan, "+film", 1, true) ~= nil
		plan = string.gsub(string.gsub(plan, "%+cup", ""), "%+film", "")
		local todo = table.clone(SETS[plan] or {})
		local r, b = Watch.round, Watch.body
		local t0 = os.clock()
		local using = 0
		local onTrain = false
		local ringAt, awayX, awayZ, px, pz = 0, 0, 0, b.x, b.z
		local quiet, qx, qz = 0, b.x, b.z
		task.wait(0.4)
		shot("start")
		Lab.audit("start")
		while Watch.state == "play" and os.clock() - t0 < 260 do
			local dt = task.wait(0.04)
			r, b = Watch.round, Watch.body
			local p = r.players[Lab.player.UserId]
			if not p then
				break
			end
			local h = b.h
			for _, s in { 45, 34, 20, 9, 4.4, 2.6, 2.05 } do
				if h < s then
					shot("size" .. s)
				end
			end
			if r.cat.state == "crouch" then
				shot("crouch")
				film("cat", 0.28)
			end
			if p.drunk then
				film("shrink", 1.3)
			end
			if b.ride then
				shot("ride")
				if r.train.v > 4 and b.x > 150 then
					film("ride", 0.9)
				end
				if b.x > 120 then
					shot("ride2")
				end
				if b.x > 300 then
					shot("ride3")
				end
			end
			if b.x > 250 then
				shot("hall")
			end
			if b.x > 340 then
				shot("hall2")
			end
			if b.x > 425 and h < 3 then
				shot("door")
			end
			if b.y > 20 and h < 5 then
				shot("high")
			end
			if b.climb then
				shot("climb")
			end
			-- does it get on?
			if (b.x - qx) ^ 2 + (b.z - qz) ^ 2 > 16 or b.ride then
				qx, qz, quiet = b.x, b.z, 0
			else
				quiet += dt
				if quiet > 12 then
					quiet = 0
					Lab.log("STILL", string.format("%.0f,%.1f,%.0f size %.1f t %.0f", b.x, b.y, b.z, h, r.t))
					steer(math.random() - 0.5, math.random() - 0.5, true)
					task.wait(0.6)
				end
			end
			local look = Watch.prompt
			if using > 0 then
				using -= dt
				if using <= 0 then
					hold("E", false)
				end
				continue
			end
			-- the red circle stands still: a quarter of a second later run across, like somebody who saw it
			local world = workspace:FindFirstChild("World")
			local ring = world and world:FindFirstChild("Circle")
			if ring then
				shot("circle")
			end
			if ring and ring.Transparency < 0.35 and p.hold then
				ringAt += dt
			else
				ringAt = 0
			end
			if ringAt > 0.25 then
				local cx, cz = b.x - r.cat.x, b.z - r.cat.z
				local l = math.max(1, math.sqrt(cx * cx + cz * cz))
				if awayX == 0 and awayZ == 0 then
					awayX, awayZ = -cz / l, cx / l
					if awayX * (b.x - px) + awayZ * (b.z - pz) > 0 then
						awayX, awayZ = -awayX, -awayZ
					end
				end
				steer(awayX, awayZ)
				continue
			end
			awayX, awayZ, px, pz = 0, 0, b.x, b.z
			if not p.hold then
				onTrain = false
				local it = r.items[2]
				for _, q in r.items do
					if q.state == "basket" or q.state == "ground" or q.state == "cat" then
						it = q
					end
				end
				if it.state == "shelf" then
					if look and look.verb == "take" then
						steer(0, 0)
						if press("E", 0.8) then
							shot("first")
							Lab.log("first E after", string.format("%.1f", os.clock() - t0))
						end
					else
						toward(b, it.x + 28, it.z, 2)
					end
				else
					if look and look.verb == "take" and look.arg == it.uid then
						press("E", 0.8)
					elseif it.state == "cat" then
						if follow(r, b, "wool", 176, 0, 50) == nil then
							follow(r, b, "archback", 228, 0, 55)
						end
					elseif follow(r, b, `g{it.x // 4}_{it.z // 4}`, it.x, it.y, it.z) == nil then
						steer(0, 0)
					end
				end
			elseif #todo > 0 and h > 8 then
				local s = Room.PrepOf[todo[1]]
				if r.done[s.id] or h < s.minH then
					table.remove(todo, 1)
				elseif s.tool and p.tool ~= s.tool then
					local q = r.tools[s.tool]
					if look and look.verb == "tool" and look.arg == s.tool then
						steer(0, 0)
						press("E", 0.8)
					elseif not follow(r, b, `t{s.tool}`, q.x, 0, q.z) then
						if Nav.at(field(r, b.h, `t{s.tool}`, q.x, 0, q.z), b.x, b.y, b.z) == nil then
							toward(b, q.x, q.z, 1)
						end
					end
				else
					if look and look.verb == "prep" and look.arg == s.id then
						steer(0, 0)
						hold("E", true)
						using = s.hold + 0.5
						shot(s.id)
					else
						toward(b, s.x, s.z, 1)
					end
				end
			else
				shot("ready")
				local d, door = r.done, Room.Door
				if cup and not p.drunk and h > 9 then
					if look and look.verb == "drink" then
						press("E", 0.8)
					else
						toward(b, 205, 100, 3)
					end
				elseif b.ride then
					onTrain = true
					if r.train.wait > 0 and r.train.s > Train.Long - 1 then
						steer(1, 0)
					else
						steer(0, 0)
					end
				elseif d.wagon and d.points and not onTrain and b.x < 236 and b.y < 6 then
					if h > 3.3 then
						follow(r, b, "platform", 94, 0, 125)
					elseif b.y > 1.5 and b.x > 82 and b.x < 90 then
						if r.train.wait > 0.6 and math.abs(r.train.s - Train.Home) < 1 then
							toward(b, 80, 125, 0.4)
						else
							toward(b, 86.5, 125, 0.8)
						end
					else
						follow(r, b, "platform2", 87, 1.6, 125)
					end
				else
					local small = h < door.tall / 0.98
					local gust = Room.Winds[2]
					if b.y > 20 and b.x > gust.x0 - 2 and b.x < gust.x1 + 2 and Room.blow(gust, r.t) > 0 then
						shot("wind")
						steer(0.25, 1)
						continue
					end
					local ok = follow(r, b, small and "door" or "front", small and door.x + 10 or 441, 0, door.z)
					if ok == nil then
						if d.biscuit and h > 3 then
							follow(r, b, "sofa", 206, 0, 26)
						elseif follow(r, b, "arch", 228, 0, 55) == nil then
							steer(0, 0)
						end
					end
				end
			end
		end
		free()
		Lab.log(
			"SMOOTH",
			string.format(
				"mean change %.3f of the walking speed, worst %.2f, rough frames %d of %d",
				jerk / math.max(1, frames),
				worst,
				slow,
				frames
			)
		)
		jerk, frames, worst, slow = 0, 0, 0, 0
		film("home", 0.35)
		task.wait(1.1)
		shot("town")
		if wait("over", 12) then
			task.wait(1.6)
			shot("result")
			Lab.audit("result")
			Lab.log("result after", string.format("%.1f", os.clock() - t0))
		end
		if e < #PLAN then
			task.wait(0.5)
			if PHONE then
				tap("Again")
			else
				print("LAB_CMD key Enter 0.07")
			end
			wait("play", 25)
			fields = {}
		end
	end
	task.wait(0.5)
end
