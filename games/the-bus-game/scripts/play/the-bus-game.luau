-- Plays trips in the lab with real keys, like somebody careful who is alone: W walks, A and D steer, S is the pedal, E and Q do.
-- Only the direction of the look is set directly, because the lab has no mouse. Logs every beat of the game and takes pictures.
-- Started by scripts/play.sh, which puts its options into this line:
local OPTIONS = {} --OPTIONS
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local BusPlan = require(RS:WaitForChild("Shared", 20).BusPlan)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local tell, ask = RS:WaitForChild("Remotes", 30).Tell, RS.Remotes.Ask
	local began = os.clock()
	local shots = {}
	local function shot(name)
		if not shots[name] then
			shots[name] = true
			task.spawn(Lab.shot, name)
		end
	end
	-- album = true: pictures from the side, which the player never sees: belts, who gets off where, who opens the door
	local RunService = game:GetService("RunService")
	local taking = false
	local function album(name, wait_, from, to)
		if not OPTIONS.album or shots[name] then
			return
		end
		shots[name] = true
		local due = os.clock() + wait_
		task.delay(wait_, function()
			-- one at a time, and nothing that comes too late to show what it is about
			while taking do
				task.wait()
			end
			if os.clock() - due > 1.6 then
				return
			end
			local a, b = from, to
			if type(from) == "function" then
				a, b = from()
			end
			if a then
				taking = true
				RunService:BindToRenderStep("Album", 3000, function()
					workspace.CurrentCamera.CFrame = CFrame.lookAt(a, b)
				end)
				task.wait(0.2)
				Lab.shot(name)
				task.wait(0.45)
				RunService:UnbindFromRenderStep("Album")
				taking = false
			end
		end)
	end
	-- close to the lap of a kid; id = nil: any that sits there
	local function lap(id, side)
		return function()
			local s = require(client.Ride).now()
			for i, f in s.figures or {} do
				if f.seat and f.seat <= 18 and (not id or i == id) and not f.alien and not f.rider.costume then
					local at = BusPlan.SEATS[f.seat].at
					return at * Vector3.new(side or 0.8, 1.7, -3), at * Vector3.new(0, 0.55, 0)
				end
			end
			return nil
		end
	end
	local DOOR = BusPlan.FRONT_DOOR.Position
	local function doorway(name, wait_)
		album(name, wait_, DOOR + Vector3.new(-9.5, 5.6, 0.6), DOOR + Vector3.new(0, 2.5, 0))
	end
	local stay = 0 -- the bus waits until the pictures are taken
	local function doors(what, d, leg)
		if OPTIONS.album and (what == "off" or what == "lay" or what == "up" or what == "woke") then
			stay = os.clock() + 7.5
		end
		if what == "phase" and d.phase == "road" then
			album("belt-" .. leg, 5, lap(nil, 0.8))
			album("belts-" .. leg, 7, Vector3.new(1.5, 5.4, -14), Vector3.new(-5.5, 1.8, -4))
		elseif what == "up" then
			album((if d.asleep then "nap-" else "unbuckle-") .. leg, 0.3, lap(d.id, 0.8))
		elseif what == "woke" then
			album("woke-" .. leg, 0.5, lap(d.id, 0.8))
			album("woke-open-" .. leg, 1.5, lap(d.id, -0.8))
		elseif what == "off" then
			doorway("off-" .. leg .. "-a", 2.8)
			doorway("off-" .. leg .. "-b", 4)
			doorway("off-" .. leg .. "-c", 5.2)
		elseif what == "lay" and d.how == "door" then
			doorway("given-" .. leg .. "-a", 1)
			doorway("given-" .. leg .. "-b", 2)
		end
	end
	local legNow = 0
	local trips, last, quiet = 0, os.clock(), 0
	local leakNow, leakSince = nil, 0
	local leakIcon: string? = nil
	local lost = false
	local QUIET = { moods = true, state = true, work = true, crew = true, courage = true, shop = true, mug = true }
	tell.OnClientEvent:Connect(function(what, d)
		if QUIET[what] then
			return
		end
		if type(d) == "table" then
			legNow = if what == "phase" and d.leg then d.leg else legNow
			doors(what, d, trips * 100 + legNow)
		end
		local s = {}
		if type(d) == "table" then
			for k, v in d do
				if type(v) ~= "table" then
					table.insert(s, k .. "=" .. tostring(v):sub(1, 14))
				end
			end
			if d.rider then
				table.insert(s, "kid=" .. d.rider.kid .. "#" .. d.rider.id)
			end
		end
		table.sort(s)
		quiet = math.max(quiet, os.clock() - last)
		last = os.clock()
		if what == "ticket" then
			trips += 1
		end
		-- the complaints of the private school: some kids get one on the way, so that all of it can be seen
		if OPTIONS.gripes and what == "phase" and d.phase == "road" and d.leg and d.leg >= 2 then
			for i, g in { "cold", "ignored", "dark" } do
				task.delay(3 + i, function()
					ask:FireServer("test", "gripe", g)
				end)
			end
		end
		for topic, wait_ in { gripe = 1, candy = 0.5, complain = 3.4, call = 1.6 } do
			if what == topic then
				task.delay(wait_, shot, topic .. (d.what or d.left or "") .. trips)
			end
		end
		-- the boss has no job for me, so nobody looks at him: one look for the picture
		if what == "boss" and d.step == "check" and typeof(d.to) == "Vector3" then
			task.delay(1.5, function()
				local till = os.clock() + 0.7
				while os.clock() < till do
					local cam = workspace.CurrentCamera
					cam.CFrame = CFrame.lookAt(cam.CFrame.Position, d.to + Vector3.new(0, 3.5, 0))
					task.wait()
				end
				Lab.shot("boss" .. tostring(d.what))
			end)
		end
		Lab.log("BEAT", string.format("%.1f", os.clock() - began), what, table.concat(s, " "))
	end)
	-- the page everybody sees while the game loads, early and late
	local page = os.clock()
	while not Lab.player:GetAttribute("Ready") do
		local t = os.clock() - page
		if t > 2 then
			shot("load1")
		end
		if t > 11 then
			shot("load2")
		end
		task.wait(0.1)
	end
	Lab.log("READY", os.clock() - began, "parts", Lab.player:GetAttribute("Parts"))
	local Ride = require(client.Ride)
	local Hands = require(client.Hands)
	if OPTIONS.first then
		ask:FireServer("test", "first")
	end
	task.wait(5) -- until the loading picture has slid away
	Lab.shot("title")
	task.wait(0.5)
	local gui = Lab.player.PlayerGui
	for _ = 1, 10 do
		if Ride.playing then
			break
		end
		local b = gui:FindFirstChild("Go", true)
		if b then
			Lab.click(b)
		end
		task.wait(0.8)
	end
	-- the first seconds after the button, one picture after the other
	if OPTIONS.start then
		for i = 1, 8 do
			Lab.shot("start" .. i)
			task.wait(0.3)
		end
	end
	Lab.log("PLAYING", Ride.playing, "free", Hands.isFree())
	-- the clock of the first minute: from the click on Play
	local clicked = os.clock()
	Lab.player:GetAttributeChangedSignal("Funnel"):Connect(function()
		Lab.log("FUNNEL", string.format("%.1f s after Play:", os.clock() - clicked), Lab.player:GetAttribute("Funnel"))
	end)
	task.spawn(function()
		while not Lab.root() do
			task.wait()
		end
		local from = Lab.root().Position
		while Lab.root() and (Lab.root().Position - from).Magnitude < 1 do
			task.wait()
		end
		Lab.log("MOVED", string.format("%.1f s after Play", os.clock() - clicked))
	end)
	if OPTIONS.trip then
		ask:FireServer("test", "trip", OPTIONS.trip)
		task.wait(1)
	end
	for _, t in OPTIONS.tests or {} do
		ask:FireServer("test", t[1], t[2])
		task.wait(0.6)
	end
	local cam = workspace.CurrentCamera
	-- every picture on the workshop door, seen from the wheel: boards = { "cake", "cake+dark" }
	if OPTIONS.boards then
		local eye, to = Vector3.zero, Vector3.zero
		game:GetService("RunService"):BindToRenderStep("Boards", 5000, function()
			cam.CFrame = CFrame.lookAt(eye, to)
		end)
		for _, id in OPTIONS.boards do
			ask:FireServer("test", "twist", id)
			local name = "board-" .. (string.gsub(id, "+", "-"))
			eye, to = BusPlan.DRIVER.Position + Vector3.new(0.3, 3.4, 0), Vector3.new(-6, 9, -55)
			task.wait(2)
			Lab.shot(name)
			eye, to = Vector3.new(-8.5, 11, -36), Vector3.new(-8.5, 12, -55)
			task.wait(0.4)
			Lab.shot(name .. "-near")
		end
		game:GetService("RunService"):UnbindFromRenderStep("Boards")
	end
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then
			down[k] = on
			print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k)
		end
	end
	local function free()
		for k in down do
			hold(k, false)
		end
	end
	local lastE = 0
	local function press(k)
		if os.clock() - lastE > 0.55 then
			lastE = os.clock()
			print("LAB_CMD key " .. (k or "E") .. " 0.07")
			return true
		end
		return false
	end
	local function face(at)
		local eye = cam.CFrame.Position
		local want = CFrame.lookAt(eye, at)
		cam.CFrame = cam.CFrame:Lerp(want, 0.4)
		return cam.CFrame.LookVector:Dot(want.LookVector)
	end
	local function here()
		local r = Lab.root()
		return r and r.Position or Vector3.zero
	end
	local stood, stoodAt = Vector3.zero, 0
	local function go(to, near)
		local p = here()
		if (p - stood).Magnitude > 0.4 or not down.W then
			stood, stoodAt = p, os.clock()
		end
		if os.clock() - stoodAt > 1.5 then
			-- says what stands in the way
			local around = OverlapParams.new()
			around.FilterType = Enum.RaycastFilterType.Exclude
			around.FilterDescendantsInstances = { Lab.player.Character }
			around.RespectCanCollide = true
			local names = {}
			for _, x in workspace:GetPartBoundsInRadius(p, 3.2, around) do
				table.insert(
					names,
					x:GetFullName():sub(11)
						.. string.format(" %.1f %.1f %.1f", x.Position.X, x.Position.Y, x.Position.Z)
				)
			end
			Lab.log(
				"BLOCKED",
				string.format("%.1f %.1f %.1f", p.X, p.Y, p.Z),
				"to",
				string.format("%.0f %.0f", to.X, to.Z),
				table.concat(names, " | ")
			)
			hold("W", false)
			-- keys come late when many Studios run, so it can end up behind a counter: a step back, then a step aside
			local side = if math.random() < 0.5 then "A" else "D"
			hold("S", true)
			task.wait(0.5 + math.random())
			hold("S", false)
			hold(side, true)
			task.wait(0.4 + math.random())
			hold(side, false)
			stoodAt = os.clock()
		end
		local d = Vector3.new(to.X - p.X, 0, to.Z - p.Z)
		if d.Magnitude < (near or 2) then
			hold("W", false)
			return true
		end
		local ok = face(Vector3.new(to.X, cam.CFrame.Position.Y - 0.6, to.Z))
		hold("W", ok > 0.93)
		return false
	end
	-- through the door when needed, and along the aisle, not across the benches
	local function path(to, near)
		local p = here()
		local inside, goal = math.abs(p.X) < 8.4 and math.abs(p.Z) < 24, math.abs(to.X) < 9.6 and math.abs(to.Z) < 24
		if inside ~= goal then
			if inside then
				if math.abs(p.Z + 16) > 1.4 and p.X < 4 then
					return go(Vector3.new(1, 0, -16), 1) and false
				end
				return go(Vector3.new(14, 0, -16), 1.5) and false
			end
			-- round the nose of the bus, not through it
			if p.Z < -21 and p.X < 11.5 then
				return go(Vector3.new(14, 0, math.min(p.Z, -26)), 1.4) and false
			end
			if math.abs(p.Z + 16) > 1.6 then
				return go(Vector3.new(13, 0, -16), 1.4) and false
			end
			return go(Vector3.new(2, 0, -16), 1) and false
		end
		-- to the front lamps or the bonnet: along the side first and round the nose, else it walks into the side of the bus for ever
		if not inside and to.X < 11 and to.Z < -21 and p.X > 9 and p.Z > -25 then
			return go(Vector3.new(14, 0, if p.X < 11.5 then p.Z else -27), 1.4) and false
		end
		if not inside and p.X < 11.5 and math.abs(p.Z + 16) < 3 then
			return go(Vector3.new(14, 0, -16), 1.4) and false -- off the steps first, not into the edge of the door
		end
		if inside then
			to = BusPlan.stand(Vector3.new(to.X, 0, math.clamp(to.Z, -19, 19)))
			if math.abs(p.X) > BusPlan.AISLE_X and BusPlan.stand(p).X ~= p.X and math.abs(p.Z) < 18 then
				return go(Vector3.new(0, 0, p.Z), 1.5) and false -- got up from a bench: out from between the rows first
			end
			if math.abs(p.Z - to.Z) > 4 and math.abs(p.X) > 2.4 then
				return go(Vector3.new(0, 0, p.Z + (to.Z > p.Z and 2 or -2)), 1) and false
			end
		end
		return go(to, near)
	end
	-- goes there, looks at it and does it. what = the sign that has to be there
	local heldAt, heldFrom, letGo = Vector3.zero, 0, 0
	local corks = false
	local function use(at, what, alt, long)
		-- the walls are solid now: the seat behind the wheel cannot be reached any closer
		if not path(at, what == "drive" and 4.9 or 4) then
			hold("E", false)
			return false
		end
		face(at)
		local t = Hands.target
		local icon = t and (alt and t.spec.alt and t.spec.alt.icon or t.spec.icon)
		-- a leak beside it has the button: plug that first
		if t and t.spec.icon == "cork" or corks then
			corks = t ~= nil and t.spec.icon == "cork"
			hold("E", corks)
			return false
		end
		if icon ~= what then
			return false
		end
		if long then
			-- every job wants its own press: let go when it is another one, or when this one takes too long
			if down.E and ((at - heldAt).Magnitude > 1.5 or os.clock() - heldFrom > 7) then
				hold("E", false)
				letGo = os.clock() + 0.2
			end
			if os.clock() < letGo then
				return true
			end
			if not down.E then
				heldAt, heldFrom = at, os.clock()
			end
			hold("E", true)
			return true
		end
		return press(alt and "Q" or "E")
	end
	local me = Lab.player.UserId
	local function mine(s)
		for _, m in s.state.crew do
			if m.user == me then
				return m
			end
		end
	end
	task.spawn(function()
		while true do
			task.wait(5)
			local s, r = Ride.now(), Lab.root()
			local wants = {}
			for id, f in s.figures do
				table.insert(wants, id .. (f.seat and "s" or "w") .. (f.want or ""))
			end
			local m = s.state and mine(s)
			Lab.log(
				"NOW",
				s.phase,
				"leg",
				s.state and s.state.leg,
				string.format(
					"dist %.0f speed %.0f lead %.0f",
					s.dist or 0,
					s.speed or 0,
					s.state and s.state.lead or 0
				),
				"at",
				r and string.format("%.1f %.1f %.1f", r.Position.X, r.Position.Y, r.Position.Z) or "nobody",
				"item",
				s.item or "-",
				"target",
				Hands.target and tostring(Hands.target.spec.icon) or "-",
				"drives",
				Hands.driving,
				"courage",
				m and m.courage,
				"kids",
				table.concat(wants, " ")
			)
			shot(string.format("t%03d", math.floor((os.clock() - began) / 20) * 20))
		end
	end)
	-- letters below 22 pixels, buttons that are too small or off the screen, and two boxes on top of each other
	task.spawn(function()
		local function scale(o)
			local k = 1
			while o and o ~= gui do
				local u = o:FindFirstChildOfClass("UIScale")
				k *= if u then u.Scale else 1
				o = o.Parent
			end
			return k
		end
		local seen = {}
		local function once(kind, what, detail)
			if not seen[kind .. what] then
				seen[kind .. what] = true
				Lab.log("SCREEN", kind, what, detail)
				shot("screen-" .. kind .. "-" .. string.gsub(what, "%W", ""):sub(1, 24))
			end
		end
		local samples = 0
		while true do
			task.wait(1)
			local view = workspace.CurrentCamera.ViewportSize
			samples += 1
			if samples % 30 == 0 then
				Lab.log("SCREEN samples", samples, view)
			end
			local boxes = {}
			for _, g in { gui:FindFirstChild("Signs"), gui:FindFirstChild("Thumbs") } do
				local inset = if g.IgnoreGuiInset then Vector2.zero else game:GetService("GuiService"):GetGuiInset()
				for _, o in if g.Enabled then g:GetChildren() else {} do
					if o:IsA("GuiObject") and o.Visible then
						-- what one piece really covers: its words, pictures and buttons, not the empty frame round it
						local x0, y0, x1, y1 = math.huge, math.huge, -math.huge, -math.huge
						local all = o:GetDescendants()
						table.insert(all, o)
						for _, d in all do
							if d:IsA("GuiObject") and Lab.shown(d) then
								local text = d:IsA("TextLabel") and d.Text ~= "" and d.TextTransparency < 0.5
								local seenHere = text
									or d:IsA("ImageLabel") and d.ImageTransparency < 0.5 and d.Image ~= ""
									or d.BackgroundTransparency < 0.5
								if seenHere and d.AbsoluteSize.X > 7 then
									local p, z = d.AbsolutePosition + inset, d.AbsoluteSize
									if text then
										local b = d.TextBounds
										p, z = p + (z - b) / 2, b
										local px = if d.TextScaled then b.Y else d.TextSize * scale(d)
										if px < 21.5 then
											once("letters", d.Text, string.format("%.0f px", px))
										end
									end
									x0, y0 = math.min(x0, p.X), math.min(y0, p.Y)
									x1, y1 = math.max(x1, p.X + z.X), math.max(y1, p.Y + z.Y)
								end
							end
							if d:IsA("GuiButton") and Lab.shown(d) and g.Name == "Thumbs" then
								local z = d.AbsoluteSize
								if math.min(z.X, z.Y) < 56 then
									once("button", d.Name, string.format("%.0f x %.0f", z.X, z.Y))
								end
							end
						end
						if x1 > x0 and o.Name ~= "Dot" then
							table.insert(boxes, { n = o.Name, x0 = x0, y0 = y0, x1 = x1, y1 = y1 })
						end
					end
				end
			end
			for i, a in boxes do
				if a.x0 < -2 or a.y0 < -2 or a.x1 > view.X + 2 or a.y1 > view.Y + 2 then
					a.out = true -- on its way in or out
				end
				for j = i + 1, #boxes do
					local b = boxes[j]
					local w = math.min(a.x1, b.x1) - math.max(a.x0, b.x0)
					local h = math.min(a.y1, b.y1) - math.max(a.y0, b.y0)
					if w > 3 and h > 3 then
						once(
							"overlap",
							a.n .. "+" .. b.n,
							string.format("%.0f x %.0f at %.0f %.0f", w, h, math.max(a.x0, b.x0), math.max(a.y0, b.y0))
						)
					end
				end
			end
		end
	end)
	-- a kid that is nowhere near its seat for ten seconds is lost: nobody can help it any more
	task.spawn(function()
		local off = {}
		while true do
			task.wait(1)
			local s = Ride.now()
			for id, f in s.figures do
				local at = f.seat and f.f and f.f.model and f.f.model:GetPivot().Position
				local free_ = at and not (f.up and f.want ~= "asleep") and not f.arms and not f.out and not f.alien
				local far = free_ and (at - BusPlan.SEATS[f.seat].at.Position).Magnitude or 0
				off[id] = far > 6 and (off[id] or 0) + 1 or 0
				if off[id] == 10 then
					Lab.log("LOST kid", id, "seat", f.seat, "is at", tostring(at), "want", tostring(f.want))
					shot("lost-" .. id)
				end
			end
		end
	end)
	-- the end of a trip: a picture every 2 s from far off until the bus stands in the garage
	task.spawn(function()
		local n, stood_ = 0, 0
		while stood_ < 4 do
			task.wait(2)
			local s = Ride.now()
			local leg = s.plan and s.state and s.plan.legs[s.state.leg]
			if leg and leg.stop.kind == "workshop" then
				local left = leg.seconds * BusPlan.DRIVE - (s.dist or 0)
				if s.phase == "workshop" then
					stood_ += 1
				end
				if s.phase == "workshop" or left < 1300 then
					n += 1
					Lab.shot(string.format("home%02d", n))
					Lab.log("HOME", n, string.format("left %.0f speed %.0f", left, s.speed or 0), s.phase)
				end
			end
		end
	end)
	local seen = {}
	local candyStep = 0 -- 0=not started, 1=taking, 2=holding/walking, 3=given, 4=done
	local candyAt = 0
	local candyKid: any = nil
	local chestTested = false
	local chestClosing = false
	local handoverPause = 0
	local watchUntil = 0
	local watchPos: Vector3? = nil
	local RACK = (BusPlan.SEATS[1].at.Position + BusPlan.SEATS[2].at.Position) / 2 + Vector3.new(-0.3, 4.4, 0)
	local function board()
		-- the door: whoever shows a strange card is stopped
		local s = Ride.now()
		if os.clock() < watchUntil and watchPos then
			hold("W", false)
			face(watchPos)
			return true
		end
		if OPTIONS.driveAway and s.state.leg == 1 then
			shot("drive-away-stop")
			return false
		end
		local stop = s.plan.legs[s.state.leg].stop
		for _, w in stop.waiting do
			local spot = s.cards[w.rider.id]
			if spot and not (s.figures[w.rider.id] and s.figures[w.rider.id].seat) then
				local at = BusPlan.CARD_SPOTS[stop.kind == "rescue" and 2 or spot] + Vector3.new(0, 1.8, 0)
				local fake = (w.card.alive or w.card.line) and stop.kind ~= "rescue"
				if OPTIONS.refuseReal and s.state.leg == 1 and w.rider.id == 1 then
					if use(at, "card_stop", true) then
						seen[w.rider.id] = true
						watchPos = at
						watchUntil = os.clock() + 2.4
						task.delay(0.55, shot, "refuse-real-huff")
						task.delay(2.0, shot, "refuse-real-walk")
					end
				elseif fake and not (OPTIONS.handAndBox and s.state.leg == 1) then
					if use(at, "card_stop", true) then
						seen[w.rider.id] = true
						watchPos = at
						watchUntil = os.clock() + 2.2
						shot("stop-card")
						task.delay(0.65, shot, "refuse-fake-splat")
						task.delay(1.75, shot, "refuse-fake-leave")
					end
				elseif use(at, "card_accept") then
					shot("let-on")
				end
				return true
			end
		end
		return false
	end
	local function kidJob(s)
		for _, r in s.state.riders do
			local f = s.figures[r.rider.id]
			if r.woke and not r.arms and f and f.seat and s.phase == "stop" then
				shot("woken-" .. s.state.leg)
				use(BusPlan.SEATS[f.seat].at.Position + Vector3.new(0, 1.6, 0), "carry")
				return true
			end
		end
		local best, far
		for id, f in s.figures do
			local none = f.want == "cold" and s.state.rack and s.state.rack.dry < 1 and s.item ~= "blanket"
			local rests = f.want == "asleep" and not (f.up and s.phase == "stop")
			if f.seat and f.want and not none and not rests and not (f.up and f.want ~= "asleep") then
				local d = math.abs(BusPlan.SEATS[f.seat].at.Position.Z - here().Z)
				if not far or d < far then
					best, far = f, d
				end
			end
		end
		if not best then
			return false
		end
		local at = BusPlan.SEATS[best.seat].at.Position + Vector3.new(0, 1.6, 0)
		local w = best.want
		if w == "cold" then
			if s.item ~= "blanket" then
				use(BusPlan.BLANKETS.Position + Vector3.new(0, 1, 0), "blanket_take")
			else
				use(at, "blanket_give")
			end
		elseif w == "asleep" then
			-- a nudge first, then a hand
			if use(at, "wake", false, true) then
				shot("asleep")
			end
		elseif w == "thirsty" then
			if s.item ~= "cocoa" then
				local n = s.state.mugs[1] >= s.state.mugs[2] and 1 or 2
				local k = s.state.mugs[n]
				if k > 0 and k < 1 then
					path(BusPlan.MUGS[n], 3.4)
				else
					use(BusPlan.MUGS[n] + Vector3.new(0, 0.4, 0), k >= 1 and "cocoa_take" or "cocoa_pour")
				end
			else
				use(at, "cocoa_give")
			end
		else
			use(at, w == "scared" and "sit_comfort" or w == "fight" and "break_fight" or "wake", false, true)
		end
		return true
	end
	-- the jobs of a twist (docs/contract.md): the cake, the mirror, the bags, the lamps
	local function wrongLap(s)
		local tw = s.state.twist
		local home = {}
		for _, r in s.state.riders do
			home[r.rider.id] = r.rider.home
		end
		local mine = tw.hands[tostring(me)]
		local first
		for _, r in s.state.riders do
			local id = r.rider.id
			local owner = tw.laps[tostring(id)]
			local still = r.seat and not r.up and not r.arms and not r.rider.costume
			if still and mine and home[mine] == home[id] and not (owner and home[owner] == home[id]) then
				return r, true
			elseif still and not mine and owner and home[owner] ~= home[id] and not first then
				first = r
			end
		end
		return first, false
	end
	-- rows with both lamps out, the one behind the wheel first
	local function darkRows(s)
		local rows = {}
		for row = 1, 5 do
			if not (s.state.lamps[row * 2 - 1] or s.state.lamps[row * 2]) then
				table.insert(rows, row)
			end
		end
		return rows
	end
	local function twistJob(s)
		local tw = s.state.twist
		if not tw or s.phase == "caught" then
			return false
		end
		if tw.cake and not tw.cake.done and tw.cake.left > 0 and tw.cake.tilt > 0.3 and not s.item then
			use(BusPlan.CAKE + Vector3.new(0, 3.65, 0), "cake_fix", false, true)
			shot("cake-fix" .. tw.cake.left)
			return true
		end
		if tw.mist and not s.item then
			shot("mist")
			use(BusPlan.MIRROR.Position, "wipe", false, true)
			return true
		end
		if tw.laps and (not s.item or s.item == "bag") then
			local r, give = wrongLap(s)
			if r then
				if use(BusPlan.SEATS[r.seat].at * Vector3.new(0, 1, -1), give and "lap_give" or "lap_take") then
					shot(give and "bag-give" or "bag-take")
					task.delay(0.8, shot, give and "bag-given" or "bag-in-paws")
				end
				return true
			end
		end
		if table.find(tw.ids, "dark") and not s.item then
			-- one lamp is enough for a row
			local dark = darkRows(s)
			if #dark > 0 then
				use(BusPlan.LAMPS[dark[1] * 2 - 1], "relight", false, true)
				shot("relight" .. 5 - #dark)
				return true
			end
		end
		return false
	end
	local function inside(s)
		-- one is stiff with cold: that comes before everything else
		for _, f in s.figures do
			if f.frozen and not f.arms and f.seat and s.item ~= "alien" and s.item ~= "kid" then
				shot("frozen")
				use(BusPlan.SEATS[f.seat].at.Position + Vector3.new(0, 1.6, 0), "carry")
				return true
			end
		end
		if s.item == "kid" then
			for _, f in s.figures do
				if f.arms == me and f.iced then
					if use(BusPlan.DOOR.Position + Vector3.new(0, 3, 0), "kid_out") then
						shot("ice-out")
						task.delay(0.5, shot, "ice-flies")
					end
					return true
				end
				if f.arms == me and f.frozen then
					if use(RACK - Vector3.new(0, 3.6, 0), "putdown") then
						shot("heater")
					end
					return true
				end
			end
			-- holding hands: walk the kid to its door, or let go if the bus has left
			local door = BusPlan.FRONT_DOOR.Position + Vector3.new(-1.2, 3, 0)
			if s.phase == "stop" then
				if here().X < 8 then
					task.delay(0.5, shot, "lead-kid-hand")
				end
				if here().X > 13 then
					shot("carry-rain")
				end
				if (here() - door).Magnitude < 10 then
					shot("carry-door")
				end
				if use(door, "handover") then
					handoverPause = os.clock() + 1.0
					task.delay(0.5, shot, "handover")
				end
			else
				press("E")
			end
			return true
		end
		if handoverPause > os.clock() then
			hold("W", false)
			face(BusPlan.FRONT_DOOR.Position + Vector3.new(-1.2, 3, 0))
			return true
		end
		-- one stands at the door with its bag
		if s.state.packer and s.figures[s.state.packer] then
			local at = BusPlan.IN + Vector3.new(-1.6, 1.8, 2)
			if use(at, s.item == "cocoa" and "cocoa_give" or "sit_comfort", false, s.item ~= "cocoa") then
				shot("packs")
			end
			return true
		end
		-- the kid in the costume has one of our things: hold out a paw
		for _, f in s.figures do
			if f.bag and OPTIONS.ask ~= false and s.item ~= "alien" then
				local p = f.f.model:GetPivot().Position
				if math.abs(p.X) < 9 then
					if use(p + Vector3.new(0, 1.6, 0), "giveback") then
						shot("thief")
					end
					return true
				end
			end
		end
		if s.item == "alien" then
			task.delay(0.45, shot, "lead-fake-hand")
			use(BusPlan.LOST_BOX.Position + Vector3.new(0, 3, 0), "box")
			return true
		end
		if OPTIONS.handAndBox and (s.state.boxed or 0) > 0 and not chestTested and not s.item then
			local boxPos = BusPlan.LOST_BOX.Position + Vector3.new(0, 2.4, 0)
			if s.state.boxOpen then
				hold("W", false)
				if not chestClosing then
					chestClosing = true
					task.delay(1.1, function()
						shot("chest-open-peek")
						task.delay(0.4, function()
							chestTested = true
						end)
					end)
				end
				face(boxPos)
				return true
			else
				use(boxPos, "lid_open")
				return true
			end
		elseif OPTIONS.handAndBox and chestTested and s.state.boxOpen and not s.item then
			use(BusPlan.LOST_BOX.Position + Vector3.new(0, 2.4, 0), "lid_close")
			return true
		end
		-- a kid floats under the roof: by its feet
		for _, f in s.figures do
			if f.want == "aloft" and f.seat then
				local at = f.f.model:GetPivot().Position
				if math.abs(at.X) < 9 then
					if use(Vector3.new(at.X, at.Y + 1.5, at.Z), "aloft", false, true) then
						shot("aloft" .. s.state.leg)
					end
					return true
				end
			end
		end
		for _, f in s.figures do
			if f.alien then
				local at = f.f.model:GetPivot().Position + Vector3.new(0, 1.4, 0)
				if math.abs(at.X) < 9 then
					use(at, "grab")
					shot("chase")
					return true
				end
			end
		end
		if s.danger and s.danger.id == "fire" and s.danger.step == "here" then
			if s.item == "extinguisher" then
				use(BusPlan.TEA.Position + Vector3.new(0, 2, 0), "exting", false, true)
				shot("fire")
			else
				use(BusPlan.THINGS[1] + Vector3.new(0, 1.4, 0), "ext_take")
			end
			return true
		end
		if s.danger and s.danger.id == "tapper" and s.danger.step == "here" then
			shot("tapper")
			if not s.state.windows[s.danger.n].curtain then
				use(BusPlan.WINDOWS[s.danger.n].at.Position, "curtain_shut")
				return true
			end
		end
		if s.danger and s.danger.id == "lanternfish" and s.state.lit and s.danger.step ~= "done" then
			shot("lantern-lit")
			use(BusPlan.LIGHT_SWITCH.Position, "lights_off", false, true)
			shot("lantern-dark")
			return true
		end
		if s.pull == "dive" or s.state.water == "dive" then
			for n, w in s.state.windows do
				if w.open then
					shot("last-look")
					use(BusPlan.WINDOWS[n].at.Position, "window_shut")
					return true
				end
			end
		end
		if s.pull then
			local icon = s.pull == "dry" and "lever_wheels"
				or s.pull == "air" and "lever_wings"
				or s.pull == "dive" and "lever_sub"
				or s.state.water == "dive" and "lever_up"
				or "lever_boat"
			use(BusPlan.LEVER.Position, icon, false, true)
			shot("lever-" .. s.pull)
			return true
		end
		-- two of the same: the one with the higher number is the copy
		if OPTIONS.hunt ~= false and not (s.state.twist and table.find(s.state.twist.ids, "class")) then
			local by = {}
			for id, f in s.figures do
				if f.seat and not f.up then
					local o = by[f.rider.kid]
					if o and (f.f.cf or f.f.root) then
						local a = o.id > f.id and o or f
						-- two real kids can be alike too: grabbed twice and still there, then it is one
						if (seen[a] or 0) < 2 then
							shot("two-alike")
							local spot = BusPlan.SEATS[a.seat].at.Position + Vector3.new(0, 1.6, 0)
							local looks = false
							for _, c in s.state.checks or {} do
								looks = looks or c.by == me
							end
							if not looks then
								if not use(spot, "check_card") then
									use(spot, "check_card", true)
								end
								return true
							end
							shot("check-card")
							if use(spot, "grab_kid") then
								seen[a] = (seen[a] or 0) + 1
								Lab.log("GRABS", a.id, "beside", a == f and o.id or f.id)
							end
							return true
						end
					end
					by[f.rider.kid] = f
				end
			end
			for _, t in s.state.things do
				if t.spot > 2 then
					shot("false-thing")
					use(BusPlan.THINGS[t.spot] + Vector3.new(0, 1.4, 0), "grab", true)
					return true
				end
			end
		end
		if twistJob(s) then
			return true
		end
		if s.item == "wet" then
			if #s.state.rack.hang < 3 then
				use(RACK, "rack_hang")
				shot("rack-hang")
			else
				shot("rack-full")
			end
			return true
		end
		if OPTIONS.candy and candyStep < 4 and s.phase == "road" then
			local seatedKid = candyKid
			if not seatedKid or not seatedKid.seat then
				for _, f in s.figures do
					if f.seat and not f.up and not f.arms and not f.alien then
						seatedKid = f
						break
					end
				end
				candyKid = seatedKid
			end
			if seatedKid and seatedKid.seat then
				local jarPos = BusPlan.CANDY_JAR.Position + Vector3.new(0, 0.7, 0)
				local kidPos = BusPlan.SEATS[seatedKid.seat].at.Position + Vector3.new(0, 1.6, 0)
				if candyStep == 0 or candyStep == 1 then
					if s.item == "candy" then
						candyStep, candyAt = 2, os.clock()
						Lab.log(
							"CANDY_TAKEN",
							"phase",
							s.phase,
							"speed",
							string.format("%.1f", s.speed or 0),
							"left",
							s.state.candy
						)
					else
						candyStep = 1
						if path(Vector3.new(2.4, 0, -18.8), 2.4) then
							local aimed = face(jarPos)
							local t = Hands.target
							if aimed > 0.94 and t and t.spec.icon == "candy_take" then
								if not shots["candy-jar-before"] then
									shot("candy-jar-before")
									candyAt = os.clock()
								elseif os.clock() - candyAt > 0.3 and press("E") then
									candyAt = os.clock()
								end
							end
						end
					end
					return true
				elseif candyStep == 2 then
					if os.clock() - candyAt < 0.65 then
						face(jarPos)
						if os.clock() - candyAt > 0.35 then
							shot("candy-jar-after")
						end
						return true
					end
					if s.item ~= "candy" then
						candyStep, candyAt = 3, os.clock()
						Lab.log("CANDY_GIVEN", "phase", s.phase, "kid", seatedKid.id, "left", s.state.candy)
						return true
					end
					if path(kidPos, 3.8) then
						local aimed = face(kidPos)
						local t = Hands.target
						if aimed > 0.95 and t and t.spec.icon == "candy" then
							if not shots["candy-offer"] then
								shot("candy-offer")
								candyAt = os.clock()
							elseif os.clock() - candyAt > 0.3 then
								press("E")
							end
						end
					end
					return true
				elseif candyStep == 3 then
					face(kidPos)
					if os.clock() - candyAt > 0.55 then
						shot("candy-given")
						candyStep = 4
					end
					return true
				end
			end
		end
		if kidJob(s) then
			return true
		end
		local rack = s.state.rack
		if rack and #rack.hang > 1 then
			shot("rack-" .. #rack.hang)
		end
		if rack and #rack.damp > 0 and not s.item and #rack.hang < 3 then
			use(BusPlan.SEATS[rack.damp[1]].at.Position + Vector3.new(0, 0.9, 0), "damp_take")
			return true
		end
		local leak = s.state.leaks and s.state.leaks[1]
		if leak ~= leakNow then
			leakNow, leakSince = leak, os.clock()
		end
		if leak and (os.clock() - leakSince) % 20 < 12 then
			-- from the aisle, like a person: on the seat in front of it one only bobs up and down
			local at = BusPlan.LEAKS[leak]
			local t = Hands.target
			local icon = t and t.spec.icon
			if icon ~= leakIcon then
				leakIcon = icon
				hold("E", false) -- its puddle can lie in front of it: a new sign needs a new press
			elseif icon == "cork" or icon == "mop" and path(Vector3.new(math.sign(at.X) * 2, 3, at.Z), 3) then
				-- the sign is there: stand still and hold, a step more would only lose it again
				hold("W", false)
				face(at)
				hold("E", true)
				shot("leak")
			elseif path(Vector3.new(math.sign(at.X) * 2, 3, at.Z), 3) then
				face(at)
			end
			return true
		elseif leakIcon then
			leakIcon = nil
			hold("E", false)
		end
		for n, w in s.state.windows do
			if w.open then
				use(BusPlan.WINDOWS[n].at.Position, "window_shut")
				return true
			end
		end
		for n, on in s.state.lamps do
			if not on and s.phase == "caught" then
				use(BusPlan.LAMPS[n], "relight", false, true)
				return true
			end
		end
		return false
	end
	-- both headlamps and both sides of the bonnet do: the nearer one. The others are done from their first place
	local function fixAt(id)
		local one, two = BusPlan.FIX[id][1], BusPlan.FIX[id][2]
		local near = (id == "lamps" or id == "boil") and (two - here()).Magnitude < (one - here()).Magnitude
		return near and two or one
	end
	local function drive(s)
		if not Hands.driving then
			hold("S", false)
			hold("A", false)
			hold("D", false)
			hold("E", false)
			use(BusPlan.DRIVER.Position + Vector3.new(0, 1.2, -1.4), "drive")
			return
		end
		hold("W", false)
		hold("E", false)
		face(Vector3.new(BusPlan.DRIVER.Position.X, 5, -60))
		local leg = s.plan.legs[s.state.leg]
		local to, slow = 0, false
		if leg and s.phase == "road" then
			local length = leg.seconds * BusPlan.DRIVE
			for _, b in leg.bumps do
				local ahead = b.at * length - s.dist
				if ahead > -2 and ahead < 75 then
					to = b.x > 0 and b.x - 0.75 or b.x + 0.75
				end
			end
			if leg.wave then
				for _, k in leg.wave.kids do
					local ahead = k.at * length - s.dist
					if
						ahead > -8
						and ahead < 130
						and not (s.figures[k.wait.rider.id] and s.figures[k.wait.rider.id].seat)
					then
						to = 0.8
						slow = ahead < 45
						if ahead < 40 then
							shot("kerb")
						end
						break
					end
				end
			end
		end
		-- the stop from a distance: where it hangs, stands or lies
		if leg and s.phase == "road" and leg.seconds * 46 - s.dist < 260 then
			shot("near" .. s.state.leg)
		end
		local gas = s.state.station
		if gas and gas.step == "sign" and s.phase == "road" and gas.at - s.dist < 190 then
			to, slow = 0.95, false
			shot("gas-sign")
		end
		-- the bus itself is broken: the pedal down until it stands
		if s.state.broken and s.phase == "road" and not (leg and leg.wave) and s.state.lead > 25 then
			slow = true
		end
		hold("S", slow)
		local d = to - s.x
		hold("D", d > 0.12)
		hold("A", d < -0.12)
	end
	-- later = { { "road", 6, "break", "tyre" } }: 6 s after the bus drives (or stands: "stop") that tester button is pressed. A fifth one says on which road
	for _, l in OPTIONS.later or {} do
		task.spawn(function()
			local since
			while true do
				task.wait(0.2)
				local s = Ride.now()
				since = s.phase == l[1] and (not l[5] or s.state.leg == l[5]) and (since or os.clock()) or nil
				if since and os.clock() - since > l[2] then
					ask:FireServer("test", l[3], l[4])
					Lab.log("TEST", l[3], l[4])
					task.delay(1.2, shot, "later-" .. l[3] .. tostring(l[4] or ""))
					task.delay(4, shot, "later-" .. l[3] .. tostring(l[4] or "") .. "-b")
					break
				end
			end
		end)
	end
	-- the wings going out, and what the driver sees up there
	tell.OnClientEvent:Connect(function(what, d)
		if what == "mode" and d.pull == "done" then
			for i = 1, 4 do
				task.delay(i * 1.2, Lab.shot, "mode-" .. tostring(d.to) .. i)
			end
		elseif what == "phase" and d.phase == "road" then
			task.delay(9, Lab.shot, "drive" .. tostring(d.leg))
		end
	end)
	local lastPhase
	-- how each stop comes nearer: pictures at the same distances every time
	if OPTIONS.ahead then
		task.spawn(function()
			while true do
				task.wait()
				local s = Ride.now()
				local l = s.plan and s.plan.legs[s.state.leg]
				if s.phase == "road" and l then
					local left = l.seconds * BusPlan.DRIVE - s.dist
					for _, d in { 600, 450, 350, 250, 150 } do
						if left < d and left > d - 60 then
							shot("ahead" .. s.state.leg .. "-" .. d)
						end
					end
				end
			end
		end)
	end
	-- the horn, on the road and at a stop
	if OPTIONS.horn then
		task.spawn(function()
			local at = {}
			while true do
				task.wait(0.3)
				local s = Ride.now()
				local key = tostring(s.phase) .. s.state.leg
				if Hands.driving and not at[key] and (s.phase == "stop" or s.phase == "road" and s.dist > 120) then
					at[key] = true
					print("LAB_CMD key F 0.07")
					Lab.log("HONK", key)
					task.delay(0.5, shot, "honk-" .. key)
				end
			end
		end)
	end
	while os.clock() - began < Lab.cfg.seconds - 30 and trips < (OPTIONS.trips or 1) do
		task.wait()
		local s = Ride.now()
		if s.phase ~= lastPhase then
			free()
			lastPhase = s.phase
			local name = tostring(s.phase) .. s.state.leg
			task.delay(1.6, function()
				Lab.shot(name)
			end)
		end
		if not Hands.driving then
			-- up from the wheel with the key for the bend still down: it would walk sideways for ever
			for _, k in { "A", "S", "D" } do
				hold(k, false)
			end
		end
		if s.phase ~= "over" and mine(s) and mine(s).curled then
			-- a ball on the floor: hold the button until it stands again, like the sign says
			local t = Hands.target
			for _, k in { "W", "A", "S", "D", "G" } do
				hold(k, false)
			end
			hold("E", t ~= nil and t.spec.icon == "getup_self")
			shot("curled")
		elseif s.phase == "workshop" then
			drive(s)
		elseif s.phase == "road" or s.phase == "caught" then
			-- A wave can start while we're in the aisle. Return to the wheel to
			-- reach the kids on the kerb, even if a damp blanket has the prompt.
			local m = mine(s)
			hold("G", Hands.driving and m ~= nil and m.courage <= m.top - 18)
			if Hands.driving then
				-- gets up when somebody needs something and the road allows it
				local need = false
				for _, f in s.figures do
					-- a kid asleep needs nobody before its stop
					need = need or f.want ~= nil and f.want ~= "asleep" or f.alien or f.bag ~= nil
				end
				local rack = s.state.rack
				need = need or rack ~= nil and rack.dry < 2 and #rack.damp > 0 and #rack.hang < 3 or s.item == "wet"
				local tw = s.state.twist
				need = need
					or tw ~= nil and tw.cake ~= nil and not tw.cake.done and tw.cake.left > 0 and tw.cake.tilt > 0.5
					or tw ~= nil and tw.mist
					or tw ~= nil and tw.laps ~= nil and wrongLap(s) ~= nil
					or tw ~= nil
						and table.find(tw.ids, "dark") ~= nil
						-- not for every single one: when half of the bus is dark, and then all of it
						and #darkRows(s) >= 3
				need = need
					or s.pull ~= nil
					or s.item == "alien"
					or (OPTIONS.handAndBox and (s.state.boxed or 0) > 0 and not chestTested)
					or (OPTIONS.handAndBox and chestTested and s.state.boxOpen)
					or (s.danger ~= nil and s.danger.id ~= "hitchhiker" and s.danger.step == "here")
					or (s.danger ~= nil and s.danger.id == "lanternfish" and s.state.lit)
					or (
						s.state.leaks ~= nil
						and #s.state.leaks > 0
						and (s.state.leaks[1] ~= leakNow or os.clock() - leakSince < 12)
					)
				if OPTIONS.candy and candyStep == 0 and s.phase == "road" and s.speed > 28 then
					for _, f in s.figures do
						if f.seat and not f.up and not f.arms and not f.alien then
							shot("candy-drive-view")
							need = true
							break
						end
					end
				end
				if need and s.speed > 25 and not s.wave then
					hold("S", false)
					press("E")
				else
					drive(s)
				end
			elseif (s.wave and s.item ~= "kid" and s.item ~= "alien") or not inside(s) then
				drive(s)
			end
		elseif s.phase == "stop" and s.state.wreck and s.state.wreck.step ~= "gone" then
			-- trip 20: the bus of the fakes. Three things to hold, then look after it
			local w = s.state.wreck
			shot("wreck-" .. w.step)
			local todo
			for n, at in BusPlan.MEND do
				if w.step == "broken" and w.done[n] < 1 then
					todo = { n = n, at = at }
					break
				end
			end
			if todo then
				if use(todo.at + Vector3.new(4, 3.6, 0), "mend", false, true) then
					task.delay(0.8, shot, "mend" .. todo.n)
				end
			else
				hold("E", false)
				if go(Vector3.new(16, 0, -5), 1.5) then
					face(Vector3.new(32, 5, -20))
				end
			end
			if w.step == "flies" and not shots["wreck-up"] then
				shots["wreck-up"] = true
				for i = 1, 4 do
					task.delay(i * 1.3, Lab.shot, "wreck-up" .. i)
				end
			end
		elseif s.phase == "stop" then
			if not board() and not inside(s) then
				if math.abs(here().X) > 8.4 then
					path(Vector3.new(0, 0, -14), 2)
				elseif os.clock() > stay then
					drive(s)
				end
			end
		elseif s.phase == "trouble" and s.state.work and s.state.work.id == "petrol" then
			-- in with it, wait, out with it
			if s.state.flow then
				if (s.state.fuel or 0) >= 97 then
					use(BusPlan.FILLER + Vector3.new(0.6, 0, 0), "nozzle_out")
					shot("gas-full")
				else
					go(Vector3.new(12.5, 0, 4), 1.5)
					shot("gas-fills")
				end
			elseif (s.state.fuel or 0) < 97 then
				shot("gas")
				use(BusPlan.PETROL + Vector3.new(0, 3, 0), "nozzle")
			else
				drive(s)
			end
		elseif s.phase == "trouble" then
			if s.state.work and s.state.work.done < 1 then
				if
					use(
						BusPlan.FIX[s.state.work.id]
								and fixAt(s.state.work.id) + (s.state.work.id == "tyre" and Vector3.new(-2.4, 1.6, 0) or s.state.work.id == "door" and Vector3.new(
									-2.6,
									4,
									0
								) or Vector3.new(0, 3, 2.4))
							or BusPlan.HANDLES[1] + Vector3.new(0, 2.6, -1.4),
						({ tree = "saw", boil = "water_bonnet", lamps = "bulb", door = "unjam" })[s.state.work.id]
							or s.state.work.id == "tyre" and (s.state.work.done < 0.4 and "jack" or "wheel")
							or "plank",
						false,
						true
					)
				then
					shot("working")
				end
			else
				hold("E", false)
				if path(Vector3.new(0, 0, -14), 2) or math.abs(here().X) < 5 then
					drive(s)
				end
			end
		elseif s.phase == "over" then
			free()
			task.wait(2)
			Lab.shot("over")
			if not OPTIONS.again or lost then
				break
			end
			-- lose once, press the button like a player, and look where it leads
			lost = true
			for _ = 1, 12 do
				local b = gui:FindFirstChild("Go", true)
				if b then
					Lab.click(b)
				end
				task.wait(0.8)
				if Ride.now().state.phase ~= "over" then
					break
				end
			end
			task.wait(4)
			Lab.shot("again")
			local now = Ride.now().state
			local shop = workspace:FindFirstChild("Place_workshop", true)
			Lab.log("AGAIN phase", now.phase, "workshop", shop ~= nil, "riders", next(now.riders) ~= nil)
			assert(now.phase ~= "over" and shop, "no workshop after a lost trip")
		end
	end
	free()
	task.wait(2)
	Lab.shot("ticket")
	if OPTIONS.review then
		task.wait(5)
		Lab.shot("review")
		local close = gui:FindFirstChild("Close", true)
		local cam_ = workspace.CurrentCamera
		Lab.log(
			"REVIEW mouse",
			tostring(game:GetService("UserInputService").MouseBehavior),
			"close",
			close and tostring(close.AbsoluteSize),
			"at",
			close and tostring(close.AbsolutePosition),
			"screen",
			tostring(cam_.ViewportSize)
		)
		for _, p in gui:GetDescendants() do
			if p.Name == "Photo" and p:IsA("GuiObject") then
				Lab.log("REVIEW photo", tostring(p.AbsolutePosition), tostring(p.AbsoluteSize))
			end
		end
	end
	Lab.log("PLAYED trips", trips, "seconds", os.clock() - began, "longest quiet", quiet, "phase", Ride.now().phase)
	task.wait(1)
end
