-- Throwaway: can a Mecha arm be a motor with limited strength, on the server?
local RunService = game:GetService("RunService")
local Stats = game:GetService("Stats")
local G = workspace.Gravity
local function log(...) print("SPIKE", ...) end
local groundOnly = RaycastParams.new()
groundOnly.FilterType = Enum.RaycastFilterType.Include
groundOnly.FilterDescendantsInstances = { workspace.Floor }

local function box(size, cf, color, density, parent)
	local p = Instance.new("Part")
	p.Size, p.CFrame, p.Color = size, cf, color
	p.CustomPhysicalProperties = PhysicalProperties.new(density, 0.5, 0.1)
	p.Parent = parent
	return p
end
local function att(p, pos)
	local a = Instance.new("Attachment")
	a.Position = pos
	a.Parent = p
	return a
end
-- opt: h height, big arm size factor, strength 0..1 torque share, socket 0..1 force share, balance torque in M*g*h units (nil = as today, 1e9)
local function mecha(at, yaw, opt)
	local h = opt.h
	local c = h / 6.5
	local model = Instance.new("Model")
	local dens = 0.7 * (opt.massScale or 1)
	local col = opt.color or Color3.fromRGB(230, 180, 40)
	local cf = CFrame.new(at + Vector3.new(0, h * 0.55, 0)) * CFrame.Angles(0, yaw, 0)
	local body = box(Vector3.new(3 * c, 4 * c, 2 * c), cf, col, dens, model)
	local m = { model = model, body = body, h = h, c = c, opt = opt, arms = {}, drive = Vector3.zero, ride = h * 0.55 }
	local function arm(side, big)
		local up = 1.7 * c * big
		local fo = 2.0 * c * big
		local w = 0.95 * c * big
		local sh = Vector3.new(side * (1.5 * c + w * 0.55), 1.2 * c, 0)
		local U = box(Vector3.new(w, up, w), cf * CFrame.new(sh) * CFrame.new(0, -up / 2, 0), Color3.fromRGB(60, 90, 200), dens, model)
		local F = box(Vector3.new(w * 1.1, fo, w * 1.1), U.CFrame * CFrame.new(0, -up / 2 - fo / 2, 0), Color3.fromRGB(90, 130, 240), dens, model)
		local function joint(p0, p1, o0, o1)
			local a = Instance.new("AnimationConstraint")
			a.Attachment0, a.Attachment1 = att(p0, o0), att(p1, o1)
			a.IsKinematic = false
			a.Parent = p1
			return a
		end
		local J = joint(body, U, sh, Vector3.new(0, up / 2, 0))
		local E = joint(U, F, Vector3.new(0, -up / 2, 0), Vector3.new(0, fo / 2, 0))
		for _, p in { U, F } do
			local n = Instance.new("NoCollisionConstraint"); n.Part0, n.Part1 = body, p; n.Parent = p
		end
		local n = Instance.new("NoCollisionConstraint"); n.Part0, n.Part1 = U, F; n.Parent = F
		-- strength is a property of the body size, not of the arm that hangs on it
		local s0 = 1.7 * c; local f0 = 2.0 * c; local w0 = 0.95 * c
		local mass1 = dens * (w0 * w0 * s0 + (w0 * 1.1) ^ 2 * f0)
		local reach1 = s0 + f0
		local T = (opt.k or 4) * mass1 * G * reach1 * 0.5 * (opt.strength or 1)
		J.MaxTorque, E.MaxTorque = T, T * 0.6
		local hold = (opt.kf or 25) * mass1 * G * (opt.socket or 1)
		J.MaxForce, E.MaxForce = hold, 25 * mass1 * G
		local A = { J = J, E = E, U = U, F = F, reach = up + fo, side = side, T = T, hold = hold }
		m.arms[side] = A
		return A
	end
	arm(1, opt.big or 1)
	if opt.two then arm(-1, 1) end
	local root = att(body, Vector3.zero)
	local vf = Instance.new("VectorForce"); vf.Attachment0 = root; vf.RelativeTo = Enum.ActuatorRelativeTo.World; vf.ApplyAtCenterOfMass = true; vf.Parent = body
	local al = Instance.new("AlignOrientation"); al.Mode = Enum.OrientationAlignmentMode.OneAttachment; al.Attachment0 = root; al.Responsiveness = 22
	al.CFrame = CFrame.Angles(0, yaw, 0); al.Parent = body
	model.Parent = workspace
	local mass = 0
	for _, p in model:GetDescendants() do if p:IsA("BasePart") then mass += p:GetMass(); end end
	m.mass = mass
	al.MaxTorque = if opt.balance then opt.balance * mass * G * h else 1e12
	m.vf, m.al = vf, al
	body:SetNetworkOwner(nil)
	for _, A in m.arms do pcall(function() A.U:SetNetworkOwner(nil); A.F:SetNetworkOwner(nil) end) end
	return m
end
local live = {}
RunService.PreSimulation:Connect(function()
	for m in live do
		if m.body.Parent == nil then live[m] = nil continue end
		local b = m.body
		local hit = workspace:Raycast(b.Position, Vector3.new(0, -m.ride * 1.5, 0), groundOnly)
		local v = b.AssemblyLinearVelocity
		local fy = 0
		if hit then
			local w = 2 * math.pi * 1.6
			fy = m.mass * math.clamp(G + w * w * (m.ride - (b.Position.Y - hit.Position.Y)) - 1.5 * w * v.Y, 0, 4 * G)
		end
		local a = (m.drive - Vector3.new(v.X, 0, v.Z)) * 6
		local lim = m.opt.accel or 60
		if a.Magnitude > lim then a = a.Unit * lim end
		m.vf.Force = Vector3.new(a.X * m.mass, fy, a.Z * m.mass)
	end
end)
local function add(at, yaw, opt) local m = mecha(at, yaw, opt); live[m] = true; return m end
local function drop(...) for _, m in { ... } do live[m] = nil; m.model:Destroy() end end
-- Arm pose: raised level, turned `out` degrees away from straight ahead.
local function pose(A, out, bend)
	A.J.Transform = CFrame.Angles(0, -math.rad(out) * A.side, 0) * CFrame.Angles(math.rad(90), 0, 0)
	A.E.Transform = CFrame.Angles(math.rad(bend or 0), 0, 0)
end
local function rest(A) A.J.Transform = CFrame.identity; A.E.Transform = CFrame.Angles(math.rad(25), 0, 0) end
local function tilt(b) return math.deg(math.acos(math.clamp(b.CFrame.UpVector.Y, -1, 1))) end
local function wait(s) local t = 0; while t < s do t += RunService.PostSimulation:Wait() end end
local function eye(p, d) workspace:SetAttribute("Look", p); workspace:SetAttribute("Eye", p + d) end
local function stat(t) local n, s = #t, 0; for _, x in t do s += x end; local a = s / n; local q = 0; for _, x in t do q += (x - a) ^ 2 end; return a, math.sqrt(q / n) end

local lane = 0
local function spot()
	lane += 1
	return Vector3.new((lane % 6 - 2.5) * 95, 0, (math.floor(lane / 6) % 6 - 2.5) * 95)
end
local function all(fs)
	local left = #fs
	for _, f in fs do
		task.spawn(function()
			local ok, err = pcall(f)
			if not ok then log("ERROR", err) end
			left -= 1
		end)
	end
	local t = 0
	while left > 0 and t < 30 do t += RunService.PostSimulation:Wait() end
end
local function swing(o1, o2, gapMul, n, shotTag)
	local dv, tl, tip, tt, miss = {}, {}, {}, {}, 0
	local fs = {}
	for i = 1, n do
		table.insert(fs, function()
		local P = spot()
		local A = add(P, 0, o1)
		local arm = A.arms[1]
		local gap = (arm.reach * 0.8 + o2.h / 6.5 * 1.0) * (gapMul + (i - n / 2) * 0.03)
		local B = add(P + Vector3.new(0, 0, -gap), math.pi, o2)
		eye(P + Vector3.new(0, o1.h * 0.5, -gap / 2), Vector3.new(o1.h * 1.6 + 12, o1.h * 0.8, o1.h * 0.9))
		rest(arm); rest(B.arms[1])
		wait(0.7)
		pose(arm, 85, 20)
		wait(1.0)
		local v0 = B.body.AssemblyLinearVelocity
		local hitAt, t, best, tmax, speed = nil, 0, 0, 0, 0
		local con = arm.F.Touched:Connect(function(p) if hitAt == nil and p:IsDescendantOf(B.model) then hitAt = t end end)
		pose(arm, -60, 0)
		while t < 1.6 do
			t += RunService.PostSimulation:Wait()
			local tipv = arm.F:GetVelocityAtPosition((arm.F.CFrame * CFrame.new(0, -arm.F.Size.Y / 2, 0)).Position).Magnitude
			if hitAt == nil then speed = math.max(speed, tipv) end
			best = math.max(best, (B.body.AssemblyLinearVelocity - v0).Magnitude)
			tmax = math.max(tmax, tilt(B.body))
		end
		con:Disconnect()
		if hitAt then table.insert(tt, hitAt); table.insert(dv, best); table.insert(tl, tmax); table.insert(tip, speed) else miss += 1 end
		drop(A, B)
		end)
	end
	all(fs)
	if #dv == 0 then return "no contact" end
	local d, ds = stat(dv); local a, as = stat(tl); local s = stat(tip); local tm = stat(tt)
	return string.format("push %.1f +-%.1f studs/s, tilt %.1f +-%.1f deg, fist %.0f studs/s, contact after %.2f s, missed %d/%d", d, ds, a, as, s, tm, miss, n)
end

task.wait(4)
log("START")
local ok, err = pcall(function()
	-- 1. balance: today's upright lock against a balance that can lose
	local g1 = {}
	for _, b in { false, 0.5, 0.15, 0.05 } do
		table.insert(g1, function() log("1 balance", tostring(b), swing({ h = 9, balance = 0.5 }, { h = 9, balance = b or nil, color = Color3.fromRGB(200, 70, 60) }, 1, 6)) end)
	end
	all(g1)
	-- 2. bigger arm on the same body
	local g2 = {}
	for _, g in { 1, 1.3, 1.6, 2 } do
		table.insert(g2, function() log("2 arm size", g, swing({ h = 9, balance = 0.5, big = g }, { h = 9, balance = 0.15, color = Color3.fromRGB(200, 70, 60) }, 1, 6)) end)
	end
	all(g2)
	-- 3. weaker arm: how far it hangs, and what a swing is still worth
	local g3 = {}
	for _, s in { 1, 0.5, 0.25, 0.1, 0.03 } do
		table.insert(g3, function()
		local A = add(spot(), 0, { h = 9, balance = 0.5, strength = s })
		pose(A.arms[1], 0, 0)
		wait(1.5)
		local up = A.arms[1].U.CFrame.UpVector
		local droop = 90 - math.deg(math.acos(math.clamp(up.Y, -1, 1)))
		drop(A)
		log("3 strength", s, string.format("droop %.0f deg |", droop), swing({ h = 9, balance = 0.5, strength = s }, { h = 9, balance = 0.15, color = Color3.fromRGB(200, 70, 60) }, 1, 4))
		end)
	end
	all(g3)
	-- 4. small against big, with true mass and with softened mass
	local g4 = {}
	for _, soft in { false, true } do
		local function o(h, extra) local t = { h = h, balance = 0.15, massScale = if soft then (9 / h) ^ 1.5 else 1 }; for k, v in extra or {} do t[k] = v end; return t end
		table.insert(g4, function() log("4 soft mass", soft, "9 hits 24:", swing(o(9), o(24, { color = Color3.fromRGB(200, 70, 60) }), 1, 4)) end)
		table.insert(g4, function() log("4 soft mass", soft, "24 hits 9:", swing(o(24), o(9, { color = Color3.fromRGB(200, 70, 60) }), 1, 4)) end)
		table.insert(g4, function() log("4 soft mass", soft, "24 hits 24:", swing(o(24), o(24, { color = Color3.fromRGB(200, 70, 60) }), 1, 4)) end)
	end
	all(g4)
	-- 5. tug of war: grab the other one's arm and walk backwards; does the socket hold?
	local g5 = {}
	for _, socket in { 1, 0.5, 0.25, 0.12, 0.06 } do
		table.insert(g5, function()
		local res = {}
		for i = 1, 3 do
			local P = spot()
			local A = add(P, 0, { h = 9, balance = 0.5 })
			local B = add(P + Vector3.new(0, 0, -12), math.pi, { h = 9, balance = 0.15, socket = socket, color = Color3.fromRGB(200, 70, 60) })
			eye(P + Vector3.new(0, 5, -4), Vector3.new(26, 9, 10))
			pose(A.arms[1], 0, 0); pose(B.arms[1], 0, 0)
			wait(1.2)
			local rope = Instance.new("RopeConstraint")
			rope.Attachment0 = att(A.arms[1].F, Vector3.new(0, -A.arms[1].F.Size.Y / 2, 0))
			rope.Attachment1 = att(B.arms[1].F, Vector3.new(0, -B.arms[1].F.Size.Y / 2, 0))
			rope.Length = math.max(0.5, (rope.Attachment0.WorldPosition - rope.Attachment1.WorldPosition).Magnitude)
			rope.Visible = true
			rope.Parent = A.body
			local from = B.body.Position
			A.drive = Vector3.new(0, 0, 26)
			local t, torn, worst = 0, nil, 0
			while t < 2.5 do
				t += RunService.PostSimulation:Wait()
				local J = B.arms[1].J
				local gap = (J.Attachment0.WorldPosition - J.Attachment1.WorldPosition).Magnitude
				worst = math.max(worst, gap)
				if gap > B.c * 0.6 and torn == nil then torn = t; break end
			end
			table.insert(res, string.format("%s, victim dragged %.0f studs, gap %.2f", if torn then string.format("TORN after %.2f s", torn) else "held", (B.body.Position - from).Magnitude, worst))
			drop(A, B)
			wait(0.1)
		end
		log("5 socket", socket, table.concat(res, " | "))
		end)
	end
	all(g5)
	-- 6. cost and stability: 8 Mecha, two arms each, brawling in pairs for 8 s
	for _, kind in { "force arms", "kinematic arms" } do
		local ms = {}
		eye(Vector3.new(0, 5, 0), Vector3.new(60, 45, 60))
		for i = 0, 3 do
			for s = 0, 1 do
				local m = add(Vector3.new(i * 40 - 60, 0, s * -11), s * math.pi, { h = 9 + i * 4, two = true, balance = 0.15 })
				table.insert(ms, m)
				if kind == "kinematic arms" then for _, A in m.arms do A.J.IsKinematic = true; A.E.IsKinematic = true end end
			end
		end
		wait(1)
		local t, n, sum, worst, fast, slowf = 0, 0, 0, 0, 0, 0
		while t < 8 do
			local dt = RunService.PostSimulation:Wait()
			t += dt
			for j, m in ms do
				for side, A in m.arms do pose(A, if math.sin(t * 5 + j + side) > 0 then 80 else -55, 5) end
				for _, p in m.model:GetChildren() do if p:IsA("BasePart") then fast = math.max(fast, p.AssemblyLinearVelocity.Magnitude) end end
			end
			local x = Stats.PhysicsStepTimeMs
			n += 1; sum += x; worst = math.max(worst, x)
			if dt > 1 / 40 then slowf += 1 end
		end
		local lost = 0
		for _, m in ms do if m.body.Position.Y < 0 or m.body.Position.Magnitude > 400 then lost += 1 end end
		log("6", kind, string.format("physics step %.2f ms on average, worst %.2f; fastest part %.0f studs/s; %d of 8 flew away; %d slow frames of %d", sum / n, worst, fast, lost, slowf, n))
		drop(table.unpack(ms))
		wait(0.5)
	end
end)
if not ok then log("ERROR", err) end
log("DONE")
task.wait(0.3)
print("LAB_CMD end")
