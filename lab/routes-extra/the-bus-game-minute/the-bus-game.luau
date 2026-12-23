-- The first minute as a film: the night route, but it takes a picture from the player's own eyes every second and stops
-- when the bus has left the first stop. Plays with real keys, like a careful player: W walks, A and D steer, E does, Q pulls the cord. Only the look
-- direction is set directly, because the lab has no mouse. Logs every beat and the longest stretch without one.
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local BusPlan = require(RS:WaitForChild("Shared", 20).BusPlan)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	while not Lab.player:GetAttribute("Ready") do task.wait(0.1) end
	-- the title: one button, then in through the door
	local Title = require(client.Ui.Title)
	for _ = 1, 100 do if Title.isOpen() then break end task.wait(0.1) end
	task.wait(3)
	Lab.shot("title")
	task.wait(0.4)
	for _ = 1, 12 do
		if not Title.isOpen() then break end
		print("LAB_CMD key E 0.07")
		task.wait(0.7)
	end
	task.wait(4.5)
	local Ride = require(client.Ride)
	local Hands = require(client.Hands)
	local tell = RS.Remotes.Tell
	task.spawn(function()
		while not Lab.player:GetAttribute("Loaded") do task.wait(0.2) end
		Lab.log("LOADED seconds:", Lab.player:GetAttribute("Loaded"))
	end)
	local cam = workspace.CurrentCamera
	local START, NIGHTS, STOPS = 1, 1, { 2, 2, 3 }
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then down[k] = on print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k) end
	end
	local function free() for k in down do hold(k, false) end end
	local lastE = 0
	local function press(k, wait_)
		if os.clock() - lastE > (wait_ or 0.7) then lastE = os.clock() print("LAB_CMD key " .. (k or "E") .. " 0.07") return true end
	end
	local shots = {}
	local function shot() end
	local over = false
	task.spawn(function()
		while not Lab.player:GetAttribute("Loaded") do task.wait(0.2) end
		local n = 0
		while not over and n < 90 do
			n += 1
			local s = Ride.now()
			Lab.log("FILM", n, s.phase, string.format("%.0f/%.0f", s.dist, s.leg.length))
			Lab.shot(string.format("f%02d", n))
			task.wait(0.35)
		end
	end)

	-- every word of the server with its time, and how long nothing happened
	local BEATS = { want = true, board = true, care = true, fork = true, seat = true, cord = true, off = true, arrived = true, left = true, night = true, blink = true, bump = true, near = true, lost = true, home = true, ["end"] = true, rattle = true, sit = true, soon = true, way = true, carry = true, wheel = true, honk = true, horn = true, done = true, no = true }
	local lastBeat, gap = os.clock(), 0
	local nights = START - 1
	tell.OnClientEvent:Connect(function(what, d)
		if not BEATS[what] then return end
		local quiet = os.clock() - lastBeat
		lastBeat = os.clock()
		if quiet > 10 then Lab.log("QUIET", string.format("%.1f", quiet), "before", what) end
		gap = math.max(gap, quiet)
		local s = {}
		if type(d) == "table" then
			for _, k in { "id", "kind", "row", "side", "want", "item", "honest", "right", "way", "on", "who", "won", "people", "coins", "night", "home", "next", "seconds", "spilt" } do
				if d[k] ~= nil then table.insert(s, k .. "=" .. tostring(d[k])) end
			end
		end
		if what == "arrived" then _G.__stops = (_G.__stops or 0) + 1 elseif what == "night" then _G.__stops = 0 end
		if what == "off" then _G.__off = true elseif what == "left" then _G.__off = nil end
		Lab.log("BEAT", what, table.concat(s, " "))
	end)

	local function face(at)
		local eye = cam.CFrame.Position
		local want = CFrame.lookAt(eye, at)
		cam.CFrame = cam.CFrame:Lerp(want, 0.35)
		return cam.CFrame.LookVector:Dot(want.LookVector)
	end
	local function here() local r = Lab.root() return r and r.Position or Vector3.zero end
	-- walks to a spot; true when there
	local stood, stoodAt = Vector3.zero, 0
	local function go(to, near)
		local p = here()
		-- the lab loses a key now and then
		if (p - stood).Magnitude > 0.4 or not down.W then stood, stoodAt = p, os.clock() end
		if os.clock() - stoodAt > 1.5 then hold("W", false) task.wait(0.1) stoodAt = os.clock() end
		local d = Vector3.new(to.X - p.X, 0, to.Z - p.Z)
		if d.Magnitude < (near or 2) then hold("W", false) return true end
		local ok = face(Vector3.new(to.X, cam.CFrame.Position.Y - 0.6, to.Z))
		hold("W", ok > 0.93)
		return false
	end
	-- the aisle first, then sideways; through the door when needed
	local function path(to, near)
		local p = here()
		local inside, goal = math.abs(p.X) < 6.6 and math.abs(p.Z) < 24, math.abs(to.X) < 6.6
		if inside ~= goal then
			if inside then
				if math.abs(p.Z + 16) > 1.6 and p.X < 3 then return go(Vector3.new(0, 0, -16), 1) and false end
				return go(Vector3.new(14, 0, -16), 1.5) and false
			end
			if p.X > 13 or math.abs(p.Z + 16) > 2 then return go(Vector3.new(12, 0, -16), 1.5) and go(Vector3.new(0, 0, -16), 1) and false end
			return go(Vector3.new(0, 0, -16), 1) and false
		end
		if inside and math.abs(p.Z - to.Z) > 3 and math.abs(p.X) > 1.8 then return go(Vector3.new(0, 0, p.Z), 1) and false end
		if inside and math.abs(p.Z - to.Z) > 3 then return go(Vector3.new(0, 0, to.Z), 2) and false end
		return go(to, near)
	end
	-- around the shelter, not through its walls
	local function around(to, near)
		local p = here()
		local side = (to.X > 36 and to.Z or p.Z) > -17 and 1 or -1
		local off = math.abs(p.Z + 17)
		if to.X > 36 and p.X < 42 then
			if p.X > 26 and off < 9.5 then return path(Vector3.new(22, 0, -17), 1.5) and false end
			if off < 14 then return path(Vector3.new(30, 0, -17 + side * 16), 1.5) and false end
		elseif to.X < 20 and p.X > 32 then
			return path(Vector3.new(28, 0, -17 + side * 16), 2.5) and false
		end
		return path(to, near)
	end
	-- goes there, looks at it and uses it
	local function use(at, near)
		if not path(Vector3.new(at.X * (math.abs(at.X) < 6.6 and 0.2 or 1), 0, math.min(at.Z, 18)), near or 3) then return false end
		face(at)
		if Hands.target and (Hands.target.at - at).Magnitude < 3.5 then return press("E") or false end
		return false
	end
	local function seat(card) return BusPlan.seat(card.row, card.side).Position + Vector3.new(0, 2, 0) end

	local began0 = os.clock()
	local proof, given, mine = {}, {}, Lab.player.UserId
	local wheelSince, mirror = 0, 0
	local began = os.clock()
	local walked = {}
	if START > 1 then
		RS.Remotes.Ask:FireServer("test", "night", START)
		task.wait(1)
	end
	task.spawn(function()
		while true do
			task.wait(6)
			local s, r = Ride.now(), Lab.root()
			local h = Lab.player.Character and Lab.player.Character:FindFirstChildOfClass("Humanoid")
			local st = Ride.stand()
			Lab.log("NOW", st and st.built and string.format("built %.1fs %d parts at %.0f", st.took, #st.moving, st.offset) or "", s.phase, "at", r and string.format("%.1f %.1f %.1f", r.Position.X, r.Position.Y, r.Position.Z) or "nobody", "anchored", r and r.Anchored, "sit", h and h.Sit, "speed", h and h.WalkSpeed, "target", Hands.target and tostring(Hands.target.spec.icon) or "-", "free", Hands.isFree(), string.format("dist %.0f/%.0f x %.2f hold %.0f", s.dist, s.leg.length, s.x, s.hold), "riders", (function() local n = {} for id, f in s.figures do local at = f.folk.model:GetPivot().Position table.insert(n, id .. (f.seated and "s" or "w") .. (f.want or "") .. string.format("(%.0f %.0f %.0f)", at.X, at.Y, at.Z)) end return table.concat(n, " ") end)())
			shot("t" .. math.floor((os.clock() - began0) / 30))
		end
	end)
	while not Lab.player:GetAttribute("Loaded") do task.wait(0.2) end
	task.wait(2.5)
	while nights < NIGHTS and os.clock() - began < Lab.cfg.seconds - 45 do
		task.wait()
		if (_G.__stops or 0) >= 1 and Ride.now().phase == "road" and Ride.now().dist > 60 then break end
		local s = Ride.now()
		local driving = s.driver == mine
		if s.phase ~= "road" and s.phase ~= "fork" then hold("A", false) hold("D", false) end
		if s.phase == "depot" then
			if os.clock() - began > 1 then shot("n" .. nights + 1 .. "-depot") end
			use(BusPlan.DRIVER.Position + Vector3.new(0, 2, -2), 5)
		elseif s.phase == "stop" and s.open then
			local st = Ride.stand()
			local target
			if st then
				for i, f in st.figures do target = target or f end
			end
			if s.brought >= #(st and st.place and { 1, 2 } or {}) or s.done or not target then
				if not driving then use(BusPlan.DRIVER.Position + Vector3.new(0, 2, -2), 5) end
			else
				local at = target.model:GetPivot().Position
				local d = (at - here()) * Vector3.new(1, 0, 1)
				local with = walked[target]
				if with and os.clock() - with < 9 then
					around(Vector3.new(13, 0, -16), 1.5)
				elseif d.Magnitude > 7 then
					around(Vector3.new(at.X, 0, at.Z), 6)
				else
					hold("W", false)
					face(at)
					if Hands.target and press("E") then
						shot("n" .. nights + 1 .. "-meet") task.wait(0.4)
						walked[target] = os.clock()
					end
				end
			end
		elseif s.phase == "road" or s.phase == "fork" or s.phase == "cord" then
			-- what do I know
			for id, f in s.figures do
				local g = given[id]
				if f.care and f.care.honest == false and f.care.done then proof[id] = true end
			end
			local bad
			for id in proof do if s.figures[id] then bad = id end end
			local wanted
			for _, f in s.figures do if f.want and f.seated and (not wanted or f.id > wanted.id) then wanted = f end end
			local item = Hands.item()
			if s.phase == "fork" then
				if driving then
					face(Vector3.new(-3.6, 4.5, -60))
					shot("n" .. nights + 1 .. "-fork")
					task.wait(1.2)
					local stops = STOPS[nights + 1] or 2
					local n = _G.__stops or 0
					hold(n < stops and "A" or "D", true)
					task.wait(1)
					hold("D", false) hold("A", false)
				else use(BusPlan.DRIVER.Position + Vector3.new(0, 2, -2), 5) end
			elseif bad and s.phase == "road" and s.dist > 4 and s.leg.length - s.dist > 6 then
				if driving then press("E") else free() press("Q", 2) end
			elseif s.phase == "cord" then
				if bad and s.figures[bad] then
					if use(seat(s.figures[bad].card), 3) then shot("n" .. nights + 1 .. "-off") end
				else
					hold("W", false)
					face(Vector3.new(6, 3, -16))
					if _G.__off then shot("n" .. nights + 1 .. "-goes") end
				end
			elseif driving then
				if wheelSince == 0 then wheelSince = os.clock() end
				local x = s.x
				hold("A", x > 0.12) hold("D", x < -0.12)
				local up = (os.clock() - wheelSince) % 3 > 1.7
				face(up and BusPlan.MIRROR.Position or Vector3.new(-3.6, 4.2, -60))
				if up then shot("n" .. nights + 1 .. "-mirror") elseif s.dist > 6 then shot("n" .. nights + 1 .. "-drive") end
				if os.clock() - wheelSince > 1.6 and wanted and s.leg.length - s.dist > 9 then
					hold("A", false) hold("D", false)
					if press("E") then wheelSince = 0 end
				end
			elseif s.hold < 4.5 or not wanted then
				wheelSince = 0
				use(BusPlan.DRIVER.Position + Vector3.new(0, 2, -2), 5)
			else
				wheelSince = 0
				local need = ({ cold = "blanket", thirst = "tea", dark = "lamp" })[wanted.want]
				if item ~= need then
					local at = ({ tea = BusPlan.TEA, blanket = BusPlan.BLANKETS, lamp = BusPlan.LAMP })[need].Position + Vector3.new(0, 0.8, 0)
					use(at, 4)
				elseif use(seat(wanted.card), 3) then
					shot("n" .. nights + 1 .. "-give-" .. need)
				end
			end
		elseif s.phase == "home" then
			hold("W", false)
			face(Vector3.new(16, 3, -16))
			task.delay(2.2, shot, "n" .. nights + 1 .. "-home")
			local e = Lab.player.PlayerGui.Hud:FindFirstChild("End")
			if e then task.wait(3.4) shot("n" .. nights + 1 .. "-end") task.wait(0.8) Lab.audit("end" .. nights + 1) press("E") nights += 1 task.wait(1.5) end
		elseif s.phase == "lost" then
			free()
			face(BusPlan.DRIVER.Position + Vector3.new(0, 2, 0))
			task.delay(1.6, shot, "n" .. nights + 1 .. "-lost")
			local e = Lab.player.PlayerGui.Hud:FindFirstChild("End")
			if e then task.wait(3) shot("n" .. nights + 1 .. "-lostend") press("E") nights += 1 task.wait(1.5) end
		else
			hold("W", false)
		end
	end
	over = true
	free()
	Lab.log("RESULT nights", nights, "longest quiet", string.format("%.1f", gap))
end
