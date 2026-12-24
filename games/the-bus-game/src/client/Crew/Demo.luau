--!strict
--[[ Crew/Demo: this part alone. bash scripts/demo.sh Crew 200
WHAT picks the pictures; everything is a long run. The words can be combined: "room crew carry jobs paws rack mirror ball". ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local client = script.Parent.Parent
local Crew = require(script.Parent)
local Mirror = require(client.Bus.Mirror)
local Mesh = require(client.Kit.Mesh)

local WHAT = "crew things small"

local Demo = {}
local v3, cf = Vector3.new, CFrame.new

-- somebody without a player: a box that is moved about
local function dummy(at: CFrame): (any, BasePart)
	local m = Instance.new("Model")
	local root = Instance.new("Part")
	root.Name, root.Size, root.Transparency, root.Anchored = "HumanoidRootPart", v3(2, 2, 1), 1, true
	root.CanCollide = false
	root.CFrame = at * cf(0, 3, 0)
	root.Parent = m
	m.PrimaryPart = root
	m.Parent = workspace
	return { UserId = 0, Character = m }, root
end

function Demo.play(kit: any)
	-- evening, before the storm
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("6E5E70"), Color3.fromHex("857A92")
	Lighting.Brightness, Lighting.ExposureCompensation = 2, 0
	local folk = client:FindFirstChild("Folk")
	kit.things = function(what: string): Model
		return (require :: any)(folk).thing(what)
	end
	local bus = kit.bus
	local inside, mirror = bus.inside, bus.mirror
	print("SAY parts", inside and "inside", mirror and "mirror")
	-- every mesh made from here on says how many triangles it has
	local maker: any = getmetatable(Mesh.new() :: any)
	local index = maker.__index
	local build = index.build
	index.build = function(b: any, o: any): any
		local n = #b.f / 3
		local part = build(b, o)
		if part then
			part:SetAttribute("Tris", n)
		end
		return part
	end
	local since = os.clock()
	Crew.load()
	print(string.format("SAY crew loaded in %.1f s", os.clock() - since))
	local crew: { any } = {}
	local pace: { [any]: (number) -> CFrame } = {}
	local function clear()
		for _, c in crew do
			c:destroy()
			c.player.Character:Destroy()
		end
		table.clear(crew)
		table.clear(pace)
	end
	local function add(animal: string, stripe: number, at: CFrame): any
		local p = dummy(at)
		local c = Crew.new(kit, p, animal, stripe)
		table.insert(crew, c)
		return c
	end
	local drive = { speed = 0, steer = 0, pull = 0 }
	local paws = false
	Crew.paws.kit = kit
	local cost = { crew = 0, room = 0, frames = 0 }
	RunService:BindToRenderStep("DemoCrew", 402, function(dt: number)
		local begun = os.clock()
		for _, c in crew do
			local go = pace[c]
			if go then
				c.player.Character.HumanoidRootPart.CFrame = go(os.clock()) * cf(0, 3, 0)
			end
			c:step(dt)
		end
		local middle = os.clock()
		if #crew == 5 then
			cost.crew += middle - begun
			cost.frames += 1
		end
		inside:drive(drive.speed, drive.steer, drive.pull)
		if paws then
			Crew.paws.wheel(drive.steer, false)
			Crew.paws.step(workspace.CurrentCamera, dt)
		else
			inside:step(dt)
			if #crew == 5 then
				cost.room += os.clock() - middle
			end
		end
	end)
	local function shot(name: string, from: Vector3, to: Vector3, wait_: number?)
		kit.look(from, to)
		task.wait(wait_ or 0.7)
		kit.shot(name)
	end
	local function has(w: string): boolean
		return string.find(WHAT, w) ~= nil
	end
	local NAMES = { "bear", "goose", "toad", "badger", "goat" }
	if has("room") then
		shot("room-aisle", v3(0, 4.9, 21), v3(0, 4.6, -16))
		shot("room-back", v3(0.6, 4.9, -9), v3(0.4, 4.2, 24))
		shot("room-behind5", v3(6.5, 4.9, 15), v3(-3, 4, 2))
		shot("room-behind5b", v3(6.5, 4.9, 14), v3(4, 3.6, 23))
		shot("room-cab", v3(0.6, 4.9, -12), v3(-5.6, 3.8, -20.4))
		shot("room-wheel", v3(-5.2, 5.9, -16.8), v3(-4.6, 5.6, -30))
	end
	if has("crew") then
		for i, n in NAMES do
			add(n, i, cf(-5 + (i - 1) * 2.5 - 0, 0, 2) * CFrame.Angles(0, math.pi, 0))
		end
		for i, c in crew do
			while not c.fig do
				task.wait()
			end
			task.wait(0.3) -- until the hood and the ball are put away
			local sum = 0
			for _, p in c.fig.pieces do
				sum += if p.shown then p.part:GetAttribute("Tris") or 0 else 0
			end
			print(string.format("SAY %s has %d triangles", NAMES[i], sum))
			local most: { { name: string, n: number } } = {}
			for _, p in c.fig.pieces do
				if p.shown then
					table.insert(most, { name = p.part.Name, n = p.part:GetAttribute("Tris") or 0 })
				end
			end
			table.sort(most, function(x: { name: string, n: number }, y: { name: string, n: number })
				return x.n > y.n
			end)
			local line: { string } = {}
			for k = 1, math.min(12, #most) do
				line[k] = most[k].name .. " " .. most[k].n
			end
			print("SAY most:", table.concat(line, ", "))
		end
		task.wait(1)
		shot("crew-front", v3(0, 4.4, 11), v3(0, 3, 2), 1)
		shot("crew-face", v3(-3.6, 5, 6.4), v3(-3.6, 4.4, 2))
		shot("crew-face2", v3(2.6, 5, 6.4), v3(2.6, 4.4, 2))
		shot("crew-back", v3(1, 4.6, -7), v3(0, 3, 2))
		shot("crew-side", v3(7.4, 4, 2.4), v3(0, 3, 2))
		for i, c in crew do
			local x = -5 + (i - 1) * 2.5
			pace[c] = function(t: number)
				local z = 14 - ((t * 9 + i * 1.7) % 26)
				return cf(x, 0, z)
			end
		end
		shot("crew-walk", v3(3.2, 4.4, -13), v3(-1, 3, 0), 1.4)
		shot("crew-walk2", v3(7.6, 3.4, 0), v3(-3, 2.6, 0), 0.8)
		clear()
	end
	if has("carry") then
		local items = { "cocoa", "blanket", "extinguisher", "mop", "wet" }
		for i, n in NAMES do
			local c = add(n, i, cf(-5 + (i - 1) * 2.5, 0, 2) * CFrame.Angles(0, math.pi, 0))
			c:carry(items[i])
		end
		task.wait(1.4)
		shot("carry-front", v3(0, 4.2, 10.4), v3(0, 2.8, 2), 1)
		shot("carry-close", v3(-3.4, 4.4, 7), v3(-3.8, 2.6, 2))
		shot("carry-close2", v3(2.8, 4.4, 7.4), v3(2.6, 2.6, 2))
		shot("carry-side", v3(-8, 4, 5), v3(-1, 2.6, 2))
		clear()
	end
	if has("jobs") then
		local jobs = { "work:1", "lamp:5", "sing", "drink", "up:1" }
		for i, n in NAMES do
			local c = add(n, i, cf(-5 + (i - 1) * 2.5, 0, 2) * CFrame.Angles(0, math.pi, 0))
			if jobs[i] == "drink" then
				c:carry("cocoa")
			end
			c:work(jobs[i])
			c.jobAt = nil
		end
		task.wait(1.4)
		shot("jobs-1", v3(0, 4.2, 10.4), v3(0, 2.8, 2), 1)
		shot("jobs-2", v3(0, 4.2, 10.4), v3(0, 2.8, 2), 0.35)
		clear()
		local more: { (any) -> () } = {
			function(c)
				c:arms(true)
			end,
			function(c)
				c:sticky(30)
			end,
			function(c)
				c:foam(30)
			end,
			function(c)
				c:hat(true)
				c:point(v3(6, 6, 8))
			end,
			function(c)
				c:courage(18, 80)
			end,
		}
		for i, n in NAMES do
			local c = add(n, i, cf(-5 + (i - 1) * 2.5, 0, 2) * CFrame.Angles(0, math.pi, 0))
			task.wait(0.3)
			more[i](c)
		end
		shot("jobs-3", v3(0, 4.2, 10.4), v3(0, 2.8, 2), 1)
		clear()
		local d = add("bear", 1, BusPlan.DRIVER * cf(0, -2.9, 0))
		d:sit(BusPlan.DRIVER)
		local e = add("goose", 2, cf(3, 0, -6) * CFrame.Angles(0, 0.4, 0))
		task.wait(0.6)
		shot("jobs-sit", v3(0.4, 5, -11.5), v3(-5, 3.6, -18), 1)
		e:bump()
		shot("jobs-bump", v3(0.4, 5, -11), v3(3, 1.4, -6), 0.45)
		clear()
	end
	if has("ball") then
		for i, n in NAMES do
			local c = add(n, i, cf(-5 + (i - 1) * 2.5, 0, 2) * CFrame.Angles(0, math.pi + (i - 3) * 0.15, 0))
			c:courage(0, 80)
			c:curl(true)
		end
		task.wait(1.2)
		shot("ball-front", v3(0, 4.9, 9), v3(0, 1.4, 2), 1)
		shot("ball-close", v3(-3.8, 3.6, 5.6), v3(-3.8, 1.5, 2))
		for i, c in crew do
			local x = -5 + (i - 1) * 2.5
			pace[c] = function(t: number)
				return cf(x, 0, 6 - (t * 5 + i) % 12)
			end
		end
		shot("ball-roll", v3(3.2, 4.4, -9), v3(0, 1.4, 0))
		for _, c in crew do
			pace[c] = nil
			c.player.Character.HumanoidRootPart.CFrame = c.player.Character.HumanoidRootPart.CFrame.Rotation
				+ v3(c.player.Character.HumanoidRootPart.Position.X, 3, 1)
			c:courage(50, 80)
			c:curl(false)
		end
		shot("ball-open", v3(0, 4.9, -8), v3(0, 2.4, 1), 0.3)
		clear()
	end
	if has("audit") then
		-- each of them alone and near: face, the other side, from the side, paws, in the middle of a job
		for i, n in NAMES do
			local c = add(n, i, cf(0, 0, 0) * CFrame.Angles(0, math.pi, 0))
			task.wait(0.5)
			local top = if n == "goose" then 5.2 elseif n == "goat" then 4.9 else 4.5
			shot("audit-" .. n .. "-1", v3(1.7, top + 0.3, 3.6), v3(0, top - 0.2, 0), 0.6)
			shot("audit-" .. n .. "-2", v3(-4, top, 0.6), v3(0, top - 0.3, 0), 0.3)
			c:carry("cocoa")
			c:work("drink")
			shot("audit-" .. n .. "-3", v3(-2, top - 0.2, 4), v3(0, top - 1, 0), 1.2)
			c:work(nil)
			shot("audit-" .. n .. "-4", v3(1.6, 3.6, 4.2), v3(0, 2.2, 1), 0.8)
			clear()
		end
	end
	if has("things") then
		-- what one comes close to
		inside:rack({ 0.3, 0.6 }, { 4 }, {}, false)
		inside:lid(0.25, 1)
		shot("thing-machine", v3(-3.6, 5, 17.4), v3(-6.4, 4, 21.6))
		shot("thing-box", v3(3.6, 5, 17.6), v3(6.4, 1.6, 21.4))
		shot("thing-radio", v3(-4.6, 5.2, -17.6), v3(-7, 4.2, -20.6))
		shot("thing-dash", v3(-3.4, 5.4, -18), v3(-3.8, 4.2, -21.6))
		shot("thing-lever", v3(-0.6, 4.9, -15), v3(-2.2, 2.4, -19))
		shot("thing-book", v3(-5.4, 5, -12.4), v3(-8, 4.8, -15.2))
		shot("thing-bench", v3(-2.6, 4.4, -2.6), v3(-7, 2.4, 0))
		shot("thing-wet", v3(-1, 4.8, -9), v3(-6, 2.2, -5))
		shot("thing-net", v3(2.4, 4.9, 6), v3(8, 9, 2))
		inside:mess(1, v3(1.6, 3, -4))
		inside:mess(2, v3(-1.8, 0, 9))
		task.wait(1.5)
		shot("thing-mess", v3(0.4, 4.9, 1.6), v3(1.4, 0, -3))
		shot("thing-runner", v3(0, 4.9, 13), v3(0, 0, 1))
		shot("thing-runner2", v3(0, 4.9, -6), v3(0, 0, -15))
		shot("thing-mess2", v3(-1, 4.9, 4.6), v3(-1.6, 0, 9.6))
	end
	if has("small") then
		-- the small ones: a sleeping kid in both arms, white with foam, in the Lost and Found box with a hat on
		local a = add("bear", 1, cf(-2.4, 0, 3) * CFrame.Angles(0, math.pi, 0))
		local kid: any = kit.folk.new(kit.parent, "hare", 12, {})
		kid.sit(kid, cf(0, -30, 0), true)
		for _ = 1, 4 do
			kid:step(0.1)
			task.wait()
		end
		local doll = kid.model:Clone()
		doll.PrimaryPart = nil
		a:carry("kid", doll)
		local b = add("goose", 2, cf(0.2, 0, 3) * CFrame.Angles(0, math.pi, 0))
		local d = add("toad", 3, cf(2.6, 0, 3) * CFrame.Angles(0, math.pi, 0))
		task.wait(0.4)
		b:foam(30)
		d:sticky(30)
		shot("small-1", v3(0, 4.4, 9.4), v3(0, 2.6, 3), 1.2)
		shot("small-kid", v3(-3.4, 5, 8), v3(-2.4, 2.6, 3), 0.4)
		clear()
		kid.model:Destroy()
		local box = BusPlan.LOST_BOX.Position
		local e = add("badger", 4, cf(box.X, 0, box.Z) * CFrame.Angles(0, math.pi, 0))
		task.wait(0.3)
		e:sit(cf(box + v3(0, 0.9, 0)) * CFrame.Angles(0, if box.X > 0 then math.pi / 2 else -math.pi / 2, 0))
		e:hat(true)
		inside:lid(1, 0)
		shot("small-box", v3(box.X * 0.1, 4.9, box.Z - 5), box + v3(0, 0.8, 0), 1.2)
		clear()
	end
	if has("hooks") then
		local animal, stripe = "toad", 2
		local h = Crew.rack(kit, cf(0, 4.9, -7), function()
			return animal, stripe
		end, function(a, s)
			animal, stripe = a, s
		end)
		local on = RunService.RenderStepped:Connect(function(dt)
			h:step(dt, workspace.CurrentCamera)
		end)
		shot("hooks-1", v3(0.4, 4.9, 2.4), v3(0, 3.6, -7), 2.4)
		shot("hooks-2", v3(1.6, 4.9, -2), v3(2.4, 2.6, -7), 0.5)
		animal, stripe = "bear", 5
		shot("hooks-3", v3(0.4, 4.9, 2.4), v3(0, 3.6, -7), 0.5)
		on:Disconnect()
		h:destroy()
	end
	if has("rack") then
		inside:rack({ 0.05, 0.5, 0.95 }, { 3, 4 }, {}, false)
		drive.speed = 46
		shot("rack-aisle", v3(0.6, 4.9, -3), v3(-6.6, 6.2, -10), 2)
		shot("rack-front", v3(-2.6, 4.9, -13), v3(-6.8, 6.4, -8.6))
		shot("rack-seat", v3(-3.2, 4.9, -9.4), v3(-8, 5.6, -9.4))
		drive.pull = -1
		inside:hop(1)
		shot("rack-brake", v3(-0.6, 4.9, -7), v3(-6.6, 6.6, -9.6), 0.3)
		drive.pull = 0
		inside:rack({ 0.1, 0.4, 0.7, 0.9, 1 }, {}, { five = true, fan = true }, false)
		shot("rack-five", v3(0.6, 4.9, -3), v3(-6.6, 6.2, -10), 1.5)
		inside:rack({ 0.1, 0.4, 0.7, 0.9, 1 }, {}, { five = true, fan = true }, true)
		shot("rack-aside", v3(0.6, 4.9, -3), v3(-6.6, 6.2, -10), 1.5)
		inside:rack({ 0.1, 0.4, 0.7 }, {}, { up = true }, false)
		shot("rack-up", v3(0.6, 4.9, -3), v3(-6.6, 6.8, -10), 2.5)
	end
	if has("paws") then
		paws = true
		local P = Crew.paws
		local from, to = v3(0, 4.9, 10), v3(-1.5, 3.9, -6)
		P.courage(100, 100)
		shot("paws-rest", from, to, 2)
		for _, item in { "cocoa", "blanket", "mop", "extinguisher", "wet", "alien" } do
			P.item(item)
			shot("paws-" .. item, from, to, 1.1)
		end
		P.item(nil)
		for _, job in { "work:1", "lamp:1", "up:1", "sing" } do
			P.work(job)
			shot("paws-" .. string.match(job, "%a+") :: string, from, to, 0.9)
		end
		P.work(nil)
		P.arms(true)
		shot("paws-arms", from, to, 0.9)
		P.arms(false)
		P.sticky(3)
		shot("paws-sticky", from, to, 0.9)
		P.courage(30, 80)
		shot("paws-hood30", from, to, 1.6)
		P.courage(4, 80)
		shot("paws-hood4", from, to, 1.6)
		P.curl(true)
		shot("paws-ball", v3(0, 2.2, 10), v3(-1.5, 2.6, -6), 1.2)
		P.curl(false)
		P.courage(70, 80)
		kit.set(function(s: any)
			s.driver = kit.me.UserId
		end)
		drive.steer = 0.4
		shot("paws-wheel", v3(-5.2, 5.9, -16.8), v3(-4.6, 5.2, -30), 1.5)
		drive.steer = 0
		shot("paws-wheel0", v3(-5.2, 5.9, -16.8), v3(-4.6, 4.8, -26), 1)
		paws = false
	end
	if has("mirror") then
		local kids, models = {}, {}
		for i, n in { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 17, 18 } do
			local f = kit.folk.new(kit.parent, ({ "hare", "moth", "hedgehog", "duckling" })[i % 4 + 1], i * 7, {})
			f:sit(BusPlan.SEATS[n].at, true)
			table.insert(kids, f)
			table.insert(models, f.model)
		end
		table.insert(models, inside.washing.hung)
		inside:rack({ 0.1, 0.4, 0.7 }, {}, {}, false)
		mirror:show(models)
		inside:benches(BusPlan.open({ seats = true }))
		RunService:BindToRenderStep("DemoFolk", 401, function(dt: number)
			for _, f in kids do
				f:step(dt)
			end
		end)
		local eye = v3(-5.2, 5.9, -16.8)
		kit.look(eye, v3(-4.6, 5.6, -30))
		task.wait(1.6)
		-- how much of the picture it covers, frame and all
		local cam = workspace.CurrentCamera
		local glass, half = mirror.glass.CFrame, Mirror.SIZE / 2
		local area, corners = 0, {} :: { Vector3 }
		for i, q in { v3(-1, -1, 0), v3(1, -1, 0), v3(1, 1, 0), v3(-1, 1, 0) } do
			corners[i] = cam:WorldToViewportPoint(glass * v3(q.X * half.X, q.Y * half.Y, 0))
		end
		for i = 1, 4 do
			local a, b = corners[i], corners[i % 4 + 1]
			area += (a.X * b.Y - b.X * a.Y) / 2
		end
		local size = cam.ViewportSize
		print(
			string.format(
				"SAY mirror covers %.1f %% of %d x %d",
				math.abs(area) / size.X / size.Y * 100,
				size.X,
				size.Y
			)
		)
		kit.shot("mirror-calm")
		-- the ten places in a mixed order: whoever judges the pictures does not know which is which
		for i, n in { 13, 4, 9, 17, 1, 11, 6, 16, 3, 8 } do
			mirror:eye(BusPlan.SEATS[n].at.Position, 30)
			task.wait(0.7)
			kit.shot("eye-" .. i)
			for _, m in mirror.list do
				m.age = m.life
			end
			task.wait(0.1)
		end
		for n = 1, 18, 1 do
			local s = BusPlan.SEATS[n].at.Position
			local uv = Mirror.onGlass(v3(s.X, 3.2, s.Z))
			local p = cam:WorldToViewportPoint(glass * v3((0.5 - uv.X) * 5.2, (0.5 - uv.Y) * 1.86, 0))
			local got = mirror:pick(Vector2.new(p.X, p.Y))
			if not got or (got - s).Magnitude > 2 then
				print("SAY pick is wrong for seat " .. n)
			end
		end
	end
	if cost.frames > 0 then
		print(
			string.format(
				"SAY a frame costs %.2f ms for five animals, %.2f ms for the room, over %d frames",
				cost.crew / cost.frames * 1000,
				cost.room / cost.frames * 1000,
				cost.frames
			)
		)
	end
end

return Demo
