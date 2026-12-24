--!strict
-- Crew/Demo: this part alone. bash scripts/demo.sh Crew 150
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local client = script.Parent.Parent
local Room = require(script.Parent.Room)
local Inside = require(client.Bus.Inside)
local Front = require(client.Bus.Front)
local Mirror = require(client.Bus.Mirror)

-- what to show. All of it is a long run; while building, switch parts off
local ONLY = { inside = false, mirror = true, crew = false }

local Demo = {}
local v3 = Vector3.new

function Demo.play(kit: any)
	for _, p in kit.bus.model:GetChildren() do
		p.Parent = nil
	end
	-- evening, before the storm
	Lighting.Ambient, Lighting.OutdoorAmbient = Color3.fromHex("6E5E70"), Color3.fromHex("857A92")
	Lighting.Brightness, Lighting.ExposureCompensation = 2, 0
	local since = os.clock()
	Room.new(kit.parent)
	local inside = Inside.new(kit.parent)
	Front.new(kit.parent, inside)
	print(string.format("SAY built in %.1f s", os.clock() - since))
	local speed, steer = 46, 0
	RunService:BindToRenderStep("DemoInside", 400, function(dt: number)
		steer = math.sin(os.clock() * 0.6) * 0.5
		inside:drive(speed, steer, steer * 0.6)
		inside:step(dt)
	end)
	inside:mug(1, 0.55)
	inside:mug(2, 1)
	local mirror = Mirror.new(kit.parent, inside)
	local kids, models = {}, {}
	for i, n in { 1, 2, 3, 5, 6, 7, 8, 9, 10, 11, 12, 13, 14, 15, 17, 18 } do
		if n > 12 and not ONLY.mirror then
			continue
		end
		local f = kit.folk.new(kit.parent, ({ "hare", "moth", "hedgehog", "duckling" })[i % 4 + 1], i * 7, {})
		f:sit(BusPlan.SEATS[n].at, true)
		table.insert(kids, f)
		table.insert(models, f.model)
	end
	mirror:show(models)
	RunService:BindToRenderStep("DemoFolk", 401, function(dt: number)
		for _, f in kids do
			f:step(dt)
		end
		mirror:step(dt, workspace.CurrentCamera)
	end)
	task.wait(1)
	local function shots(list: { { any } })
		for _, s in list do
			kit.look(s[2], s[3])
			task.wait(0.6)
			kit.shot(s[1])
		end
	end
	-- the driver's picture, straight ahead
	local eye = v3(-5.2, 5.9, -16.8)
	local road = v3(-4.6, 5.6, -30)
	if ONLY.inside then
		shots({
			{ "in-aisle", v3(0, 4.9, 21), v3(0, 4.6, -16) },
			{ "in-back", v3(0.6, 4.9, -9), v3(0.4, 4.2, 24) },
			{ "in-bench", v3(2.6, 4.9, 2), v3(-8.4, 3.4, -4.4) },
			{ "in-wheel", eye, road },
			{ "in-cocoa", v3(-3.2, 4.9, 15.6), v3(-6.6, 4.6, 22) },
			{ "in-cab", v3(0.6, 4.9, -14), v3(-5.6, 3.8, -20.4) },
			{ "in-rack", v3(-2.2, 4.9, -8), v3(-6.6, 3.2, -13.4) },
			{ "in-box", v3(1.2, 4.9, 13.4), v3(7.6, 2.8, 20) },
			{ "in-fold", v3(-1, 4.9, 12), v3(8.6, 3.2, 9) },
		})
	end
	if ONLY.mirror then
		inside:benches(BusPlan.open({ seats = true }))
		kit.look(eye, road)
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
		local order = { 13, 4, 9, 17, 1, 11, 6, 16, 3, 8 }
		for i, n in order do
			mirror:eye(BusPlan.SEATS[n].at.Position, 30)
			task.wait(0.7)
			kit.shot("eye-" .. i)
			for _, m in mirror.list do
				m.age = m.life
			end
			task.wait(0.1)
		end
		mirror:paw(BusPlan.SEATS[14].at.Position, 1)
		mirror:paw(BusPlan.SEATS[4].at.Position, 2)
		for r = 4, 5 do
			mirror:lamp(r, 0)
			inside:lamp(r * 2, 0)
			inside:lamp(r * 2 - 1, 0)
		end
		task.wait(0.8)
		kit.shot("mirror-paws")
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
end

return Demo
