-- Looks at the world with a camera of its own, and walks through it. Started by scripts/world.sh, which fills in this line:
local OPTIONS = {} --OPTIONS
--[[ trip = 2       which trip
  drive = true      sits at the wheel and takes pictures all the way: front, left, right, one after the other
  stops = true      at every stop: pictures from where a player stands, and walks to every place where a player has to get to
  legs = { 1, 2 }   only these legs (the others are skipped)
  walk = true       in the workshop: walks to all spots, against the office and out of the hall
  gas = true        turns in at the first gas station (trip 4), walks around there and ends
  storm = 0.9       light of the storm ]]
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local Run = game:GetService("RunService")
	local BusPlan = require(RS:WaitForChild("Shared", 20).BusPlan)
	local Stations = require(RS.Shared.Sim.Stations)
	local Tune = require(RS.Shared.Sim.Tune)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local ask = RS:WaitForChild("Remotes", 30).Ask
	local began = os.clock()
	while not Lab.player:GetAttribute("Ready") do
		task.wait(0.1)
	end
	local Ride = require(client.Ride)
	local Hands = require(client.Hands)
	task.wait(1)
	Ride.play()
	Lab.log("READY", os.clock() - began)
	ask:FireServer("test", "nobot")
	task.wait(0.3)
	ask:FireServer("test", "trip", OPTIONS.trip or 1)
	local v3 = Vector3.new
	-- the trip begins as soon as all are inside and one is at the wheel: this one gets off first
	local since0 = os.clock()
	repeat
		ask:FireServer("test", "nobot")
		ask:FireServer("wheel", false)
		local r = Lab.root()
		if r then
			Lab.player.Character:PivotTo(CFrame.new(BusPlan.STEP_OUT.Position + v3(0, 3.4, 0)))
		end
		task.wait(0.1)
		-- a slow start puts the player into the bus late, and the trip has begun: once more
		if Ride.now().phase ~= "workshop" and os.clock() - since0 > 1 then
			ask:FireServer("test", "trip", OPTIONS.trip or 1)
			since0 = os.clock()
			task.wait(1)
		elseif not r or r.Position.X < 11 then
			since0 = os.clock()
		end
	until os.clock() - since0 > 3 or os.clock() - began > 60
	local cam = workspace.CurrentCamera
	local gui = Lab.player.PlayerGui
	local view = nil
	Run:BindToRenderStep("WorldView", 5000, function()
		if view then
			cam.CFrame = view
		end
	end)
	local function bare(on)
		for _, g in gui:GetChildren() do
			if g:IsA("ScreenGui") then
				g.Enabled = not on
			end
		end
	end
	local function shot(name, from, to)
		view = CFrame.lookAt(from, to)
		task.wait(0.05)
		Lab.shot(name)
		view = nil
	end
	local function hum()
		local c = Lab.player.Character
		return c and c:FindFirstChildOfClass("Humanoid"), Lab.root()
	end
	-- walks there with real legs. Gives back how far away it still is
	local function walk(way, near, most)
		local h, r = hum()
		local far = 99
		for _, p in way do
			local since = os.clock()
			repeat
				h:MoveTo(v3(p.X, r.Position.Y, p.Z))
				task.wait()
				far = (v3(p.X, 0, p.Z) - v3(r.Position.X, 0, r.Position.Z)).Magnitude
			until far < (near or 1.2) or os.clock() - since > (most or 5)
			if far >= (near or 1.2) then
				break
			end
		end
		h:MoveTo(r.Position)
		return far
	end
	local function to(p)
		local h, r = hum()
		if h.Sit then
			h.Sit = false
			task.wait(0.2)
		end
		r.AssemblyLinearVelocity = Vector3.zero
		Lab.player.Character:PivotTo(CFrame.new(p.X, BusPlan.GROUND + 3.4, p.Z))
		task.wait(0.15)
	end
	local out = BusPlan.STEP_OUT.Position
	local function reach(name, way, near)
		ask:FireServer("wheel", false)
		to(out)
		local far = walk(way, near)
		local p = Lab.root().Position
		if far >= (near or 1.2) then
			local by = {}
			local solid = workspace:FindFirstChild("Solid")
			for _, w in solid and solid:GetDescendants() or {} do
				if w:IsA("BasePart") then
					local q = w.CFrame:PointToObjectSpace(p)
					local d = Vector3.new(
						math.max(0, math.abs(q.X) - w.Size.X / 2),
						math.max(0, math.abs(q.Y) - w.Size.Y / 2),
						math.max(0, math.abs(q.Z) - w.Size.Z / 2)
					)
					if d.Magnitude < 2.2 then
						table.insert(
							by,
							string.format(
								"%s %.1f %.1f / %.1f %.1f",
								w.Parent.Name,
								w.Position.X,
								w.Position.Z,
								w.Size.X,
								w.Size.Z
							)
						)
					end
				end
			end
			Lab.log("WALLS near", table.concat(by, "; "))
		end
		Lab.log(
			"WALK",
			if far < (near or 1.2) then "ok" else "BLOCKED",
			name,
			string.format("rest %.1f at %.1f %.1f %.1f", far, p.X, p.Y, p.Z),
			Ride.now().phase
		)
	end
	-- has to be stopped before it gets there
	local function stopped(name, from, goal, left)
		to(from)
		local far = walk({ goal }, 1.2, 4)
		local p = Lab.root().Position
		Lab.log(
			"WALL",
			if far > left then "ok" else "OPEN",
			name,
			string.format("rest %.1f at %.1f %.1f %.1f", far, p.X, p.Y, p.Z)
		)
	end
	local function edges(name)
		local r = require(client.Solid).bounds()
		if not r then
			Lab.log("EDGE", name, "none")
			return
		end
		local ways = { v3(70, 0, -16), v3(14, 0, -190), v3(14, 0, 190), v3(70, 0, -90), v3(70, 0, 80) }
		for i, q in ways do
			if i > 3 and name ~= "shop" then
				break
			end
			to(if i == 2 then v3(14, 0, -40) else out)
			walk({ q }, 1.2, 3.4)
			local p = Lab.root().Position
			local good = p.X < r.Max.X + 1 and p.Z > r.Min.Y - 1 and p.Z < r.Max.Y + 1 and p.Y > -3
			Lab.log("EDGE", if good then "ok" else "OUT", name .. i, string.format("%.1f %.1f %.1f", p.X, p.Y, p.Z))
		end
		to(out)
		Lab.root().CFrame = CFrame.new(150, 3, 150)
		task.wait(1.4)
		local p = Lab.root().Position
		Lab.log(
			"EDGE",
			if p.Magnitude < 90 then "ok" else "LOST",
			name .. " way back",
			string.format("%.1f %.1f %.1f", p.X, p.Y, p.Z)
		)
	end
	local function onRoad(what)
		-- what of the street stands in a box
		local road = require(client.Road).now
		local box = what
		local list = {}
		for _, item in road.scene.items do
			local p = item.part
			local q, half = p.Position, p.Size / 2
			if q.Magnitude < 400 and q.Y + half.Y > BusPlan.GROUND + 0.1 and p.Transparency < 1 then
				local x = p.CFrame.XVector * half.X
				local y = p.CFrame.YVector * half.Y
				local z = p.CFrame.ZVector * half.Z
				local hx, hz =
					math.abs(x.X) + math.abs(y.X) + math.abs(z.X), math.abs(x.Z) + math.abs(y.Z) + math.abs(z.Z)
				if q.X + hx > box[1] and q.X - hx < box[3] and q.Z + hz > box[2] and q.Z - hz < box[4] then
					table.insert(list, p.Name)
				end
			end
		end
		return #list, table.concat(list, " ", 1, math.min(#list, 12))
	end
	bare(OPTIONS.bare ~= false)
	local s = Ride.now()
	Lab.log("PLAN", #s.plan.legs, s.phase, "driving", Hands.driving)
	for i, l in s.plan.legs do
		Lab.log(
			"LEG",
			i,
			l.land,
			l.seconds,
			l.stop.kind,
			l.stop.home,
			l.trouble and l.trouble.id,
			Stations.of(Ride.now().plan, Tune)[i] and "petrol"
		)
	end
	local function workshop(name)
		task.wait(1)
		Lab.log("SPEED", name, Ride.now().speed, "street in the hall", onRoad({ -33, -54, 41, 43 }))
		if OPTIONS.lamps then
			-- every lamp that can be seen in the hall, of the hall itself and of the road, while somebody walks past
			local a = {}
			for _, p in workspace:GetDescendants() do
				if
					p:IsA("BasePart") and (string.find(string.lower(p.Name), "lamp") or string.find(p.Name, "^post"))
				then
					if p.Transparency < 1 and p.Position.Magnitude < 90 then
						a[p] = { p.Position, Vector3.zero, 0, 0 }
					end
				end
			end
			to(out)
			local h = hum()
			local since = os.clock()
			while os.clock() - since < 5 do
				h:MoveTo(Vector3.new(16, 0, if (os.clock() - since) % 3 < 1.5 then 20 else -20))
				task.wait()
				for p, q in a do
					local d = p.Position - q[1]
					q[3] = math.max(q[3], (d - q[2]).Magnitude) -- how much its movement changes from frame to frame
					q[4] = math.max(q[4], d.Magnitude)
					q[1], q[2] = p.Position, d
				end
			end
			h:MoveTo(Lab.root().Position)
			local list = {}
			for p, q in a do
				table.insert(
					list,
					{ q[3], string.format("%s/%s %.4f jerk %.4f move", p.Parent.Name, p.Name, q[3], q[4]) }
				)
			end
			table.sort(list, function(x, y)
				return x[1] > y[1]
			end)
			for i = 1, math.min(4, #list) do
				Lab.log("SHAKE", #list, list[i][2])
			end
		end
		shot(name .. "-1", v3(20, 4, 10), v3(-10, 8, -55))
		shot(name .. "-2", v3(15, 4, -8), v3(34, 6, -45))
		shot(name .. "-3", v3(28, 5, 20), v3(-4, 5, -10))
		shot(name .. "-4", v3(20, 4, 0), v3(0, 10, 60))
		shot(name .. "-5", v3(-20, 5, 30), v3(-10, 8, -55))
		shot(name .. "-6", v3(0, 7, -25), v3(0, 7, -60))
	end
	workshop("shop")
	if OPTIONS.walk then
		reach("counter", { v3(20, 0, -24), v3(27, 0, -30) }, 2.5)
		reach("wall of parts", { v3(23, 0, -13.6), v3(31, 0, -11) }, 2)
		reach("stove", { v3(20, 0, -4), v3(28, 0, 2) }, 3)
		reach("photographs", { v3(20, 0, 5), v3(30, 0, 12) }, 3)
		reach("nose of the bus", { v3(13.4, 0, -30), v3(0, 0, -30) })
		reach("left side", { v3(13.4, 0, -30), v3(-13, 0, -30), v3(-14, 0, 0) }, 2)
		reach(
			"office steps",
			{ v3(20, 0, -26), v3(27, 0, -40), v3(34, 0, -40), v3(37.6, 0, -38.5), v3(38.9, 0, -40), v3(38.9, 0, -46) }
		)
		Lab.log("OFFICE", "height", string.format("%.1f", Lab.root().Position.Y))
		stopped("office corner", v3(24, 0, -40), v3(36, 0, -49), 4)
		stopped("counter", v3(24, 0, -31), v3(36, 0, -31), 4)
		stopped("bench", v3(-20, 0, -20), v3(-32, 0, -20), 3)
		edges("shop")
	end
	-- the pictures of the drive
	local n = 0
	local VIEWS = {
		{ "f", v3(0, 7, -25), v3(0, 6, -60) },
		{ "l", v3(-10, 7, -14), v3(-60, 3, -44) },
		{ "f", v3(0, 7, -25), v3(0, 6, -60) },
		{ "r", v3(10, 7, -14), v3(60, 5, -44) },
	}
	local function legWanted(i)
		return OPTIONS.legs == nil or table.find(OPTIONS.legs, i) ~= nil
	end
	-- how much the road beside the bus changes its shape while one looks at it
	local bend = { worst = 0, at = "" }
	task.spawn(function()
		local road = require(client.Road).now
		local was, scene, last = {}, nil, 0
		while true do
			task.wait()
			local sc = road.scene
			if sc and sc == scene then
				local d = road.from + road.distance
				for off = -60, 400, 20 do
					local s0 = math.floor((d + off) / 20) * 20
					local a, b = sc.path:pose(s0), sc.path:pose(s0 + 20)
					local p = a:PointToObjectSpace(b.Position)
					local o = was[s0]
					if o then
						local by = (o - p).Magnitude
						if by > bend.worst and Ride.now().phase ~= "workshop" then
							bend.worst, bend.at =
								by,
								string.format("leg %d dist %.0f, %d ahead", Ride.now().state.leg, road.distance, off)
						end
					end
					was[s0] = p
				end
			else
				was = {}
			end
			scene = sc
		end
	end)
	-- what lies over the picture: light, air and effects
	local function air(name)
		local L = game:GetService("Lighting")
		local list = { string.format("exposure %.2f bright %.2f", L.ExposureCompensation, L.Brightness) }
		for _, holder in { L, workspace.CurrentCamera } do
			for _, e in holder:GetDescendants() do
				if e:IsA("Atmosphere") then
					table.insert(list, string.format("air d %.2f h %.2f g %.2f", e.Density, e.Haze, e.Glare))
				elseif e:IsA("ColorCorrectionEffect") then
					table.insert(list, string.format("cc b %.2f c %.2f", e.Brightness, e.Contrast))
				elseif e:IsA("BloomEffect") then
					table.insert(list, string.format("bloom %.2f %.2f", e.Intensity, e.Threshold))
				elseif e:IsA("SunRaysEffect") then
					table.insert(list, string.format("rays %.2f", e.Intensity))
				end
			end
		end
		Lab.log("NOW air", name, table.concat(list, " | "))
	end
	local done = {}
	local lastLeg, count = 0, 0
	local pressed = false
	while os.clock() - began < Lab.cfg.seconds - 25 do
		local now = Ride.now()
		local st = now.state
		if now.phase == "over" or (now.phase == "workshop" and lastLeg > 0) then
			break
		end
		if st.leg ~= lastLeg then
			lastLeg = st.leg
			Lab.log(
				"NOW leg",
				lastLeg,
				now.phase,
				string.format("%.0f s", os.clock() - began),
				"bend",
				string.format("%.2f", bend.worst),
				bend.at
			)
			bend.worst, bend.at = 0, ""
		end
		local busy = now.phase == "trouble" and st.work and st.work.id ~= "petrol" and st.work.done < 1
		if now.phase ~= "stop" and not busy and not Hands.driving and now.phase ~= "caught" then
			local r = Lab.root()
			if r then
				Lab.player.Character:PivotTo(CFrame.new(-1, 3.4, -16))
				task.wait(0.15)
				ask:FireServer("wheel", true)
				task.wait(0.3)
			end
		end
		local gas = st.station
		local turn = OPTIONS.gas and now.phase == "road" and gas and gas.step == "sign" and gas.at - now.dist < 190
		local press = turn and now.x < 0.85 or false
		if press ~= pressed then
			pressed = press
			if press then
				Lab.keyDown("D")
			else
				Lab.keyUp("D")
			end
		end
		if OPTIONS.gas and now.phase == "road" and Stations.of(now.plan, Tune)[st.leg] then
			-- drives by itself to the gas station
			task.wait(0.1)
		elseif now.phase == "trouble" and st.work and st.work.id == "petrol" then
			ask:FireServer("wheel", false)
			task.wait(0.3)
			to(out)
			task.wait(1)
			Lab.log("STREET", "gas", onRoad({ 13, -48, 60, 44 }))
			shot("gas-a", v3(14, 4, -18), v3(34, 5, 2))
			shot("gas-b", v3(20, 4, 24), v3(30, 6, -10))
			shot("gas-c", v3(24, 4, 6), v3(14, 4, 8))
			shot("gas-d", v3(-4.6, 6.6, -17), v3(24, 5, -30))
			shot("gas-e", v3(20, 5, -4), v3(27, 4, -9))
			shot("gas-f", v3(14, 4, -30), v3(0, 5, -80))
			reach("gas pump", { BusPlan.PETROL }, 3)
			reach("gas little house", { BusPlan.PETROL + v3(5, 0, -8), BusPlan.LOO }, 2.5)
			edges("gas")
			break
		elseif now.phase == "road" then
			if not OPTIONS.drive or not legWanted(st.leg) then
				if now.dist > 30 then
					ask:FireServer("test", "skip")
				end
				task.wait(0.3)
			else
				n += 1
				local q = VIEWS[(n - 1) % #VIEWS + 1]
				local name = string.format("L%d-%04d%s", st.leg, now.dist, q[1])
				shot(name, q[2], q[3])
			end
		elseif now.phase == "trouble" then
			if not done["t" .. st.leg] then
				done["t" .. st.leg] = true
				task.wait(1)
				Lab.log("STREET", "trouble", onRoad({ -10, -56, 18, 20 }))
				shot("T" .. st.leg .. "-a", v3(14, 4, -14), v3(0, 0, -44))
				if OPTIONS.stops then
					reach("handle 1", { v3(13.4, 0, -30), v3(6, 0, -36.4) }, 1.6)
					reach("handle 2", { v3(13.4, 0, -30), v3(-6, 0, -36.4) }, 1.6)
					edges("trouble")
				end
			end
			if busy then
				-- does the work with real hands
				local p = (BusPlan.FIX[st.work.id] or BusPlan.HANDLES)[1]
				if (Lab.root().Position - p).Magnitude > 5 then
					to(p)
					task.wait(0.4)
				end
				ask:FireServer("hold", "work", true)
				ask:FireServer("hold", "work:1", true)
			end
			task.wait(0.5)
		elseif now.phase == "stop" then
			if not done[st.leg] then
				done[st.leg] = true
				local stop = now.plan.legs[st.leg].stop
				local id = "S" .. st.leg .. "-" .. (stop.home or stop.kind)
				if stop.kind ~= "workshop" then
					-- gets up from the wheel, or the bus leaves in the middle of the walk
					ask:FireServer("wheel", false)
					task.wait(0.3)
					to(out)
					task.wait(0.9)
					Lab.log("STREET", id, onRoad({ 13, -58, 34, 28 }))
					if OPTIONS.pictures ~= false then
						air(id .. "-a")
						shot(id .. "-a", v3(12, 4, -16), v3(40, 6, -16))
						shot(id .. "-b", v3(16, 4, -34), v3(34, 6, -4))
						shot(id .. "-c", v3(16, 4, 6), v3(36, 6, -30))
						shot(id .. "-d", v3(20, 4, -16), v3(-4, 5, -14))
						shot(id .. "-e", v3(-4.6, 6.6, -17), v3(24, 5, -40))
						shot(id .. "-f", v3(14, 4, -26), v3(0, 5, -80))
						-- the first picture once more: what is on its way out right after the stop is gone now
						task.wait(1)
						air(id .. "-g")
						shot(id .. "-g", v3(12, 4, -16), v3(40, 6, -16))
					end
					if OPTIONS.stops then
						local solid = workspace:FindFirstChild("Solid")
						local boxes = 0
						for _, x in solid and solid:GetDescendants() or {} do
							boxes += x:IsA("BasePart") and 1 or 0
						end
						Lab.log("BOXES", id, boxes)
						for i in BusPlan.CARD_SPOTS do
							reach(id .. " card " .. i, { BusPlan.cardSpot(stop, i) })
						end
						for i, p in BusPlan.CREW_OUT do
							reach(id .. " crew " .. i, { p })
						end
						if stop.home or stop.kind == "lantern" then
							reach(id .. " front door", { BusPlan.FRONT_DOOR.Position - v3(1.5, 0, 0) })
							stopped(id .. " into the house", v3(24, 0, -16), v3(36, 0, -16), 4)
						end
						edges(id)
					end
				end
			end
			Lab.player.Character:PivotTo(CFrame.new(-1, 3.4, -16))
			task.wait(0.15)
			ask:FireServer("wheel", true)
			task.wait(0.7)
		else
			task.wait(0.3)
		end
	end
	if Ride.now().phase == "workshop" then
		task.wait(1.5)
		workshop("home")
	end
	Lab.log("PLAYED trips 1 bend", string.format("%.2f", bend.worst), bend.at, "phase", Ride.now().phase)
	task.wait(0.5)
end
