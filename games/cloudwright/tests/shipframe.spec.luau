-- Signature spec: walkable moving ships. Runs the client's per-frame pipeline
-- (pose update -> kinematic carry -> humanoid physics -> deck collision) against
-- the real ShipMotion integrator and Config handling numbers.
local roblox = require("@lune/roblox")
local Config = require("../src/shared/Config")
local ShipFrame = require("../src/shared/Sim/ShipFrame")
local ShipMotion = require("../src/shared/Sim/ShipMotion")
local ShipStats = require("../src/shared/Sim/ShipStats")
local ShipPredictor = require("../src/shared/Sim/ShipPredictor")
local Humanoid = require("./support/humanoid")

local G = Config.Gravity

-- The loadout with the fastest turn in the game: lightest hull, best rig, best engine.
local function fastestTurnStats()
	local best, bestStats = -1, nil
	for h = 1, #Config.Ship.Hull do
		for r = 1, #Config.Ship.Rig do
			local st = ShipStats.compute(
				Config.Ship,
				{ Hull = h, Rig = r, Engine = #Config.Ship.Engine, Cannons = 1, Winch = 1 }
			)
			if st.turnRate > best then
				best, bestStats = st.turnRate, st
			end
		end
	end
	return bestStats
end

-- Deterministic frame-time jitter between 1/75 s and 1/45 s.
local function frameTimes(seconds)
	local out, t, seed = {}, 0, 12345
	while t < seconds do
		seed = (seed * 48271) % 2147483647
		local dt = 1 / 75 + (1 / 45 - 1 / 75) * (seed / 2147483647)
		table.insert(out, dt)
		t += dt
	end
	return out
end

local HARD_TURN = { throttle = 1, steer = 1, lift = 1 }

local function warmShip(st)
	local s = ShipMotion.new(0, 200, 0, 0)
	ShipMotion.advance(s, HARD_TURN, st, { windX = 3, windZ = -2 }, 3)
	return s
end

return function(t, _ctx)
	t.test("Xform matches Roblox CFrame conventions", function()
		local a = ShipFrame.fromEulerYXZ(3, -4, 5, 0.3, 1.1, -0.7)
		local c = roblox.CFrame.new(3, -4, 5) * roblox.CFrame.fromEulerAnglesYXZ(0.3, 1.1, -0.7)
		local mine = { ShipFrame.components(a) }
		local theirs = { c:GetComponents() }
		for i = 1, 12 do
			t.near(mine[i], theirs[i], 1e-5, "component " .. i)
		end
		local b = ShipFrame.fromEulerYXZ(-1, 2, 0.5, -0.2, 0.4, 0.9)
		local cb = roblox.CFrame.new(-1, 2, 0.5) * roblox.CFrame.fromEulerAnglesYXZ(-0.2, 0.4, 0.9)
		local m = { ShipFrame.components(ShipFrame.mul(ShipFrame.inverse(a), b)) }
		local r = { (c:Inverse() * cb):GetComponents() }
		for i = 1, 12 do
			t.near(m[i], r[i], 1e-5, "inverse*mul component " .. i)
		end
	end)

	t.test("deck passenger drifts < 0.5 studs over 10 s at max turn rate and 30 deg bank", function()
		local st = fastestTurnStats()
		local s = warmShip(st)
		t.near(math.deg(s.roll), 30, 0.5, "bank angle at max turn")
		t.near(s.yawRate, st.turnRate, 1e-6, "yaw rate at max")
		local pose = ShipFrame.pose(s)
		local start = ShipFrame.vec(4.5, 0, -9)
		local p = Humanoid.new(pose, start)
		local worst = 0
		for _, dt in frameTimes(10) do
			ShipMotion.step(s, HARD_TURN, st, { windX = 3, windZ = -2 }, dt)
			local newPose = ShipFrame.pose(s)
			Humanoid.carry(p, pose, newPose, true)
			pose = newPose
			Humanoid.physics(p, pose, G, dt)
			Humanoid.collide(p, pose)
			worst = math.max(worst, ShipFrame.dist(Humanoid.localPos(p, pose), start))
		end
		print(string.format("    max drift %.6f studs (turn %.1f deg/s)", worst, math.deg(st.turnRate)))
		t.ok(worst < 0.5, "drift " .. worst)
	end)

	t.test("control: without the carry the same passenger is left behind", function()
		local st = fastestTurnStats()
		local s = warmShip(st)
		local pose = ShipFrame.pose(s)
		local start = ShipFrame.vec(4.5, 0, -9)
		local p = Humanoid.new(pose, start)
		for _, dt in frameTimes(2) do
			ShipMotion.step(s, HARD_TURN, st, nil, dt)
			pose = ShipFrame.pose(s)
			Humanoid.physics(p, pose, G, dt)
			Humanoid.collide(p, pose)
		end
		t.ok(ShipFrame.dist(Humanoid.localPos(p, pose), start) > 50, "naive drift should be huge")
	end)

	local function jumpLanding(st, s, start, moveLocal, rotateVelocity)
		local pose = ShipFrame.pose(s)
		local p = Humanoid.new(pose, start)
		p.moveLocal = moveLocal
		-- one grounded frame to pick up walk velocity, then jump
		local times = frameTimes(3)
		local jumped, landed = false, nil
		for i, dt in times do
			ShipMotion.step(s, HARD_TURN, st, nil, dt)
			local newPose = ShipFrame.pose(s)
			Humanoid.carry(p, pose, newPose, rotateVelocity)
			pose = newPose
			if i == 2 and not jumped then
				Humanoid.jump(p, Config.JumpPower)
				jumped = true
			end
			local wasAir = not p.grounded
			Humanoid.physics(p, pose, G, dt)
			Humanoid.collide(p, pose)
			if jumped and wasAir and p.grounded then
				landed = Humanoid.localPos(p, pose)
				break
			end
		end
		return landed
	end

	t.test("a standing jump lands within 1 stud of its takeoff point", function()
		local st = fastestTurnStats()
		local s = warmShip(st)
		local worst = 0
		for i = 1, 20 do
			ShipMotion.advance(s, HARD_TURN, st, nil, 0.5)
			local start = ShipFrame.vec((i % 5) - 2, 0, (i % 7) * 2 - 6)
			local landed = jumpLanding(st, ShipMotion.copy(s), start, nil, true)
			t.ok(landed, "jump " .. i .. " landed")
			worst = math.max(worst, ShipFrame.dist(landed, start))
		end
		print(string.format("    worst jump error %.4f studs over 20 jumps", worst))
		t.ok(worst < 1, "jump error " .. worst)
	end)

	t.test("a running jump on a turning ship matches the same jump on a ship flying straight", function()
		local st = fastestTurnStats()
		local s = warmShip(st)
		local start = ShipFrame.vec(0, 0, 8)
		local fwd = ShipFrame.vec(0, 0, -1)
		local turning = jumpLanding(st, ShipMotion.copy(s), start, fwd, true)
		local unrotated = jumpLanding(st, ShipMotion.copy(s), start, fwd, false)
		-- Reference: identical attitude (30 deg bank), but the ship flies straight.
		local frozen = ShipMotion.copy(s)
		frozen.yawRate = 0
		local pose = ShipFrame.pose(frozen)
		local p = Humanoid.new(pose, start)
		p.moveLocal = fwd
		local landed = nil
		for i, dt in frameTimes(3) do
			frozen.x += -math.sin(frozen.yaw) * frozen.speed * dt
			frozen.z += -math.cos(frozen.yaw) * frozen.speed * dt
			local newPose = ShipFrame.pose(frozen)
			Humanoid.carry(p, pose, newPose, true)
			pose = newPose
			if i == 2 then
				Humanoid.jump(p, Config.JumpPower)
			end
			local wasAir = not p.grounded
			Humanoid.physics(p, pose, G, dt)
			Humanoid.collide(p, pose)
			if i > 2 and wasAir and p.grounded then
				landed = Humanoid.localPos(p, pose)
				break
			end
		end
		t.ok(turning and unrotated and landed, "all jumps landed")
		local err = ShipFrame.dist(turning, landed)
		local bug = ShipFrame.dist(unrotated, landed)
		print(string.format("    running jump error %.3f studs (without velocity rotation: %.3f)", err, bug))
		t.ok(err < 1, "running jump error " .. err)
		t.ok(bug > err, "rotating velocity must matter")
	end)

	t.test("walking out and back returns within 0.5 studs while turning", function()
		local st = fastestTurnStats()
		local s = warmShip(st)
		local pose = ShipFrame.pose(s)
		local start = ShipFrame.vec(-3, 0, 6)
		local p = Humanoid.new(pose, start)
		-- Equal out and back durations: the last frame of each leg walks only the remaining fraction.
		local outT, backT = 0, 0
		for _, dt in frameTimes(4.1) do
			if outT < 2 then
				local use = math.min(dt, 2 - outT)
				outT += use
				p.moveLocal = ShipFrame.vec(0, 0, -1)
				p.walkSpeed = 16 * use / dt
			elseif backT < outT then
				local use = math.min(dt, outT - backT)
				backT += use
				p.moveLocal = ShipFrame.vec(0, 0, 1)
				p.walkSpeed = 16 * use / dt
			else
				p.moveLocal = nil
			end
			ShipMotion.step(s, HARD_TURN, st, nil, dt)
			local newPose = ShipFrame.pose(s)
			Humanoid.carry(p, pose, newPose, true)
			pose = newPose
			Humanoid.physics(p, pose, G, dt)
			Humanoid.collide(p, pose)
		end
		local err = ShipFrame.dist(Humanoid.localPos(p, pose), start)
		print(string.format("    walk round-trip error %.3f studs", err))
		t.ok(err < 0.5, "walk error " .. err)
	end)

	t.test("dead reckoning tracks the server ship and passengers stay planted on the drawn deck", function()
		local st = ShipStats.compute(Config.Ship, ShipStats.default())
		local server = ShipMotion.new(0, 150, 0, 0)
		local predictor = ShipPredictor.new(ShipMotion, st)
		local controls = { throttle = 1, steer = 0, lift = 0 }
		local snapTimer, now = 0, 0
		local inflight = {}
		local pose, passenger = nil, nil
		local start = ShipFrame.vec(2, 0, 4)
		local worstErr, worstDrift, worstJump, prevPos = 0, 0, 0, nil
		local seed = 777
		for i, dt in frameTimes(20) do
			now += dt
			-- pilot changes course every 2.5 s
			local phase = math.floor(now / 2.5) % 4
			controls = ({
				{ throttle = 1, steer = 1, lift = 0.5 },
				{ throttle = 0.6, steer = -1, lift = -0.3 },
				{ throttle = 1, steer = 0, lift = 1 },
				{ throttle = 0.3, steer = 0.7, lift = 0 },
			})[phase + 1]
			ShipMotion.step(server, controls, st, nil, dt)
			snapTimer += dt
			if snapTimer >= 1 / Config.Ship.SnapshotHz then
				snapTimer = 0
				seed = (seed * 48271) % 2147483647
				local latency = 0.07 + 0.06 * (seed / 2147483647)
				table.insert(
					inflight,
					{ at = now + latency, state = ShipMotion.copy(server), controls = table.clone(controls), t = now }
				)
			end
			for k = #inflight, 1, -1 do
				local pkt = inflight[k]
				if pkt.at <= now then
					ShipPredictor.onSnapshot(predictor, pkt.state, pkt.controls, pkt.t, now, nil)
					table.remove(inflight, k)
				end
			end
			local drawn = ShipPredictor.advance(predictor, dt, nil)
			if drawn then
				local newPose = ShipFrame.pose(drawn)
				if not passenger then
					passenger = Humanoid.new(newPose, start)
				elseif pose then
					Humanoid.carry(passenger, pose, newPose, true)
				end
				pose = newPose
				Humanoid.physics(passenger, pose, G, dt)
				Humanoid.collide(passenger, pose)
				if i > 120 then
					worstErr = math.max(
						worstErr,
						ShipFrame.dist(
							ShipFrame.vec(drawn.x, drawn.y, drawn.z),
							ShipFrame.vec(server.x, server.y, server.z)
						)
					)
					worstDrift = math.max(worstDrift, ShipFrame.dist(Humanoid.localPos(passenger, pose), start))
					if prevPos then
						-- visual step beyond what the ship's own speed explains
						local stepLen = ShipFrame.dist(ShipFrame.vec(drawn.x, drawn.y, drawn.z), prevPos)
						worstJump = math.max(worstJump, stepLen - (math.abs(drawn.speed) + math.abs(drawn.vy) + 8) * dt)
					end
				end
				prevPos = ShipFrame.vec(drawn.x, drawn.y, drawn.z)
			end
		end
		print(
			string.format(
				"    predictor: max error %.2f studs, max extra step %.3f, passenger drift %.5f",
				worstErr,
				worstJump,
				worstDrift
			)
		)
		t.ok(worstErr < 6, "predicted ship within 6 studs of server truth: " .. worstErr)
		t.ok(worstJump < 0.6, "no visible snap: " .. worstJump)
		t.ok(worstDrift < 0.5, "passenger drift on the drawn deck: " .. worstDrift)
	end)

	-- Every rig with the slowest and the fastest engine.
	local function builds(run)
		for r = 1, #Config.Ship.Rig do
			for _, e in { 1, #Config.Ship.Engine } do
				run(ShipStats.compute(Config.Ship, { Hull = 1, Rig = r, Engine = e, Cannons = 1, Winch = 1 }))
			end
		end
	end
	local AHEAD = { throttle = 1, steer = 0, lift = 0 }
	local DOWN = { throttle = 1, steer = 0, lift = -1 }
	local UP = { throttle = 1, steer = 0, lift = 1 }

	t.test("a dive gathers speed, the cloud tops keep some of it and level flight up high keeps none", function()
		builds(function(st)
			local s = ShipMotion.new(0, st.maxAlt - 20, 0, 0)
			ShipMotion.advance(s, AHEAD, st, nil, 15)
			t.near(s.speed, st.maxSpeed, 0.01, "level flight stays at the honest top speed")
			local peak = 0
			for _ = 1, 60 * 40 do
				ShipMotion.step(s, DOWN, st, nil, 1 / 60)
				peak = math.max(peak, s.speed)
			end
			t.ok(peak > st.maxSpeed * 1.4, "dive peak " .. peak / st.maxSpeed)
			t.ok(peak <= st.maxSpeed * (1 + ShipMotion.Swoop.Dive) + 1e-6, "dive cap " .. peak / st.maxSpeed)
			t.near(s.speed, st.maxSpeed * (1 + ShipMotion.Swoop.Skim), 0.01, "skimming speed")
			s.y = st.minAlt + ShipMotion.Swoop.SkimTop + 1
			ShipMotion.advance(s, AHEAD, st, nil, 30)
			t.near(s.speed, st.maxSpeed, 0.01, "the extra speed fades above the tops")
		end)
	end)

	t.test("a held dive rounds out on the cloud tops instead of falling through them", function()
		builds(function(st)
			local s = ShipMotion.new(0, st.maxAlt, 0, 0)
			local lowest = math.huge
			for _ = 1, 60 * 60 do
				ShipMotion.step(s, DOWN, st, nil, 1 / 60)
				lowest = math.min(lowest, s.y)
			end
			t.ok(lowest > st.minAlt - 2, "lowest " .. lowest)
			t.ok(s.y < st.minAlt + 2, "still reaches the bottom: " .. s.y)
		end)
	end)

	t.test("a skimming ship climbs harder than one that starts slow", function()
		builds(function(st)
			local function climbed(speed)
				local s = ShipMotion.new(0, 60, 0, 0)
				s.speed = speed
				ShipMotion.advance(s, UP, st, nil, 2)
				return s.y
			end
			t.ok(climbed(st.maxSpeed * 1.38) > climbed(st.maxSpeed) + 2, "a fast bow gains more height")
		end)
	end)

	t.test("easing the throttle below top speed slows her as fast as it always did", function()
		local st = ShipStats.compute(Config.Ship, ShipStats.default())
		local s = ShipMotion.new(0, 200, 0, 0)
		s.speed = st.maxSpeed
		ShipMotion.advance(s, { throttle = 0.5, steer = 0, lift = 0 }, st, nil, 0.5)
		t.near(s.speed, st.maxSpeed - st.accel * 0.5, 0.01, "speed after half a second")
	end)

	t.test("the autopilot still reaches a mark far below it", function()
		builds(function(st)
			local s = ShipMotion.new(0, st.maxAlt - 10, 0, 0)
			local near = math.huge
			for _ = 1, 60 * 90 do
				local c = ShipMotion.steerToward(s, 0, 90, -700, st, 80)
				ShipMotion.step(s, c, st, nil, 1 / 60)
				near = math.min(near, math.sqrt(s.x ^ 2 + (s.y - 90) ^ 2 + (s.z + 700) ^ 2))
			end
			t.ok(near < 95, "closest " .. near)
		end)
	end)

	t.test("dead reckoning holds through a dive, a skim and a climb out", function()
		builds(function(st)
			local server = ShipMotion.new(0, 240, 0, 0)
			local predictor = ShipPredictor.new(ShipMotion, st)
			local now, timer, worst, inflight = 0, 0, 0, {}
			for i, dt in frameTimes(24) do
				now += dt
				local c = if now % 12 < 7 then DOWN else UP
				-- The captain's own orders act at once, as they do in the client.
				predictor.localControls = c
				ShipMotion.step(server, c, st, nil, dt)
				timer += dt
				if timer >= 1 / Config.Ship.SnapshotHz then
					timer = 0
					table.insert(inflight, { at = now + 0.1, state = ShipMotion.copy(server), controls = c, t = now })
				end
				while inflight[1] and inflight[1].at <= now do
					local pkt = table.remove(inflight, 1)
					ShipPredictor.onSnapshot(predictor, pkt.state, pkt.controls, pkt.t, now, nil)
				end
				local drawn = ShipPredictor.advance(predictor, dt, nil)
				if drawn and i > 60 then
					worst = math.max(
						worst,
						ShipFrame.dist(
							ShipFrame.vec(drawn.x, drawn.y, drawn.z),
							ShipFrame.vec(server.x, server.y, server.z)
						)
					)
				end
			end
			t.ok(worst < 6, "predicted ship within 6 studs of server truth: " .. worst)
		end)
	end)

	t.test("remote observers draw a passenger from the reported ship-local frame", function()
		local st = fastestTurnStats()
		local s = warmShip(st)
		local start = ShipFrame.vec(1, 0, -2)
		-- Sender reports its local position at 15 Hz; observer's view of the ship is
		-- 120 ms older than the sender's. Drawn position = observerPose * reportedLocal.
		local history = {}
		local now = 0
		local worst = 0
		for _, dt in frameTimes(6) do
			now += dt
			ShipMotion.step(s, HARD_TURN, st, nil, dt)
			table.insert(history, { t = now, pose = ShipFrame.pose(s) })
			local observerPose = history[1].pose
			for k = #history, 1, -1 do
				if history[k].t <= now - 0.12 then
					observerPose = history[k].pose
					break
				end
			end
			local drawn = ShipFrame.pointToWorld(observerPose, start)
			-- what matters: the observer sees them exactly on their spot of the deck
			worst = math.max(worst, ShipFrame.dist(ShipFrame.pointToLocal(observerPose, drawn), start))
			-- while naive world-position replication would show them off the deck
		end
		local naive = ShipFrame.dist(
			ShipFrame.pointToLocal(history[#history - 7].pose, ShipFrame.pointToWorld(ShipFrame.pose(s), start)),
			start
		)
		print(string.format("    remote passenger error %.6f studs (naive world replication: %.2f)", worst, naive))
		t.ok(worst < 0.5, "remote error " .. worst)
		t.ok(naive > 2, "naive replication would float them off the deck")
	end)

	t.test("coyote grace keeps a jumper attached, a diver detaches", function()
		local b = { halfLength = 17, halfBeam = 6, top = 12, bottom = -6 }
		local margin, grace = Config.Ship.AttachMargin, Config.Ship.AttachGrace
		t.ok(ShipFrame.shouldStayAttached(false, ShipFrame.vec(0, 5, 0), b, 0, margin, grace), "mid-jump above deck")
		t.ok(
			ShipFrame.shouldStayAttached(false, ShipFrame.vec(30, 0, 0), b, 1.0, margin, grace),
			"just stepped off the rail"
		)
		t.ok(not ShipFrame.shouldStayAttached(false, ShipFrame.vec(60, -40, 0), b, 2.0, margin, grace), "fell away")
	end)
end
