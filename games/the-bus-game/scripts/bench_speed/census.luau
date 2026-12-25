-- What costs the draws and triangles? Stands still at fixed scenes, switches one group of things off at a time and reads the engine's counters.
-- Counts do not depend on how busy the PC is. One scene a run: bash scripts/bench_speed/census.sh <place.rbxl> <out folder> <scene> [shadow|move|scene]
-- shadow: what each kind of part and each lamp costs in shadows. scene: in the picture itself. move: who moves and makes the lamps draw their shadows anew.
local SCENE, WHAT = "road", "shadow" --OPTIONS
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local Stats: any = game:GetService("Stats")
	local me = game:GetService("Players").LocalPlayer
	while not me:GetAttribute("Ready") do
		task.wait(0.1)
	end
	local client = me:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Ride = require(client.Ride)
	local ask = RS:WaitForChild("Remotes", 20).Ask
	local gui = me:WaitForChild("PlayerGui", 20)
	local cam = workspace.CurrentCamera
	local v3 = Vector3.new
	workspace:SetAttribute("ForceQuality", "high")
	if SCENE == "tour" then
		-- the moment the title button can be pressed: the picture must be complete by then
		local since = os.clock()
		while os.clock() - since < 20 do
			local go = gui:FindFirstChild("Go", true)
			if go and go:IsA("GuiButton") and Lab.shown(go) and not gui:FindFirstChild("Glass") then
				break
			end
			task.wait()
		end
		Lab.shot("0_title")
		print(string.format("CENSUS title|%.1f s after ready", os.clock() - since))
	end
	local t0 = os.clock()
	while os.clock() - t0 < 60 and me:GetAttribute("OutsideFull") ~= true do
		task.wait(0.2)
	end
	for _ = 1, 20 do
		if Ride.playing then
			break
		end
		local go = gui:FindFirstChild("Go", true)
		if go and go:IsA("GuiButton") and Lab.shown(go) then
			Lab.click(go)
		else
			print("LAB_CMD key E 0.07")
		end
		task.wait(0.4)
	end
	task.wait(2)
	local hold: any = nil
	RunService:BindToRenderStep("Census", 3000, function()
		if hold then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.CFrame = CFrame.lookAt(hold[1], hold[2])
			cam.FieldOfView = 70
		end
	end)
	local function frames(n: number)
		for _ = 1, n do
			RunService.RenderStepped:Wait()
		end
	end
	local function counts()
		return {
			Stats.ShadowsDrawcallCount,
			Stats.ShadowsTriangleCount,
			Stats.SceneDrawcallCount,
			Stats.SceneTriangleCount,
			Stats.UI2DDrawcallCount,
			Stats.UI3DDrawcallCount,
		}
	end
	-- the thing's own name is often the same for many: the name of the model above tells them apart
	local function key(d: Instance): string
		local top: Instance = d
		while top.Parent and top.Parent ~= workspace and top.Parent.Parent ~= workspace do
			top = top.Parent
		end
		return top.Name .. "/" .. (d.Parent :: Instance).Name .. "/" .. (d.Name:gsub("%d+$", ""))
	end
	local function census(scene: string)
		frames(6)
		local c = counts()
		print("CENSUS scene|" .. scene .. "|" .. table.concat(c, "|") .. "|" .. Stats.InstanceCount)
		Lab.shot(scene)
		task.wait(0.5)
		local groups: { [string]: { BasePart } } = {}
		local on, all = 0, 0
		for _, d in workspace:GetDescendants() do
			if d:IsA("BasePart") then
				all += 1
				if d.CastShadow and d.Transparency < 1 then
					on += 1
					local k = key(d)
					groups[k] = groups[k] or {}
					table.insert(groups[k], d)
				end
			end
		end
		print(string.format("CENSUS parts|%s|%d|%d", scene, all, on))
		-- the difference while a thing is off; read before and after, because the scene goes on moving
		local function without(off: () -> (), on_: () -> ())
			local a = counts()
			off()
			frames(3)
			local b = counts()
			on_()
			frames(3)
			local z = counts()
			local d = {}
			for i = 1, 6 do
				d[i] = (a[i] + z[i]) / 2 - b[i]
			end
			return d
		end
		if WHAT == "wait" then -- the same view at several moments: what changes by itself?
			for i = 1, 5 do
				Lab.shot("w" .. i)
				local L = game:GetService("Lighting")
				local A = L:FindFirstChildOfClass("Atmosphere")
				print(
					string.format(
						"CENSUS air|%s|%d|%.3f|%.3f|%.2f|%.2f",
						scene,
						i,
						if A then A.Density else -1,
						if A then A.Haze else -1,
						L.ClockTime,
						L.Brightness
					)
				)
				task.wait(3)
			end
			return
		end
		if WHAT == "move" then
			-- who moves and casts a shadow, and what do the lamps cost when none of them does?
			local was: { [BasePart]: CFrame } = {}
			for _, g in groups do
				for _, p in g do
					was[p] = p.CFrame
				end
			end
			frames(12)
			local movers: { [string]: { BasePart } } = {}
			local flat: { BasePart } = {}
			for p, cf in was do
				if p.CFrame ~= cf then
					local k = key(p)
					movers[k] = movers[k] or {}
					table.insert(movers[k], p)
					table.insert(flat, p)
				end
			end
			for k, g in movers do
				print(string.format("CENSUS mover|%s|%s|%d", scene, k, #g))
			end
			local function set(list: { BasePart }, v: boolean)
				for _, p in list do
					p.CastShadow = v
				end
			end
			local d = without(function()
				set(flat, false)
			end, function()
				set(flat, true)
			end)
			print(string.format("CENSUS nomovers|%s|%d parts|%.0f|%.0f", scene, #flat, d[1], d[2]))
			local inBus: { BasePart } = {}
			for _, p in flat do
				if p:FindFirstAncestor("Bus") then
					table.insert(inBus, p)
				end
			end
			d = without(function()
				set(inBus, false)
			end, function()
				set(inBus, true)
			end)
			print(string.format("CENSUS nomoversbus|%s|%d parts|%.0f|%.0f", scene, #inBus, d[1], d[2]))
			local Lighting = game:GetService("Lighting")
			d = without(function()
				Lighting.GlobalShadows = false
			end, function()
				Lighting.GlobalShadows = true
			end)
			print(string.format("CENSUS sun|%s|all|%.0f|%.0f", scene, d[1], d[2]))
			return
		end
		if WHAT == "scene" then
			local gs: { [string]: { BasePart } } = {}
			for _, d in workspace:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 then
					local k = key(d)
					gs[k] = gs[k] or {}
					table.insert(gs[k], d)
				end
			end
			for k, g in gs do
				local homes = {}
				local d = without(function()
					for i, p in g do
						homes[i] = p.LocalTransparencyModifier
						p.LocalTransparencyModifier = 1
					end
				end, function()
					for i, p in g do
						p.LocalTransparencyModifier = homes[i]
					end
				end)
				if math.abs(d[3]) >= 1 or math.abs(d[4]) > 500 then
					print(string.format("CENSUS draw|%s|%s|%d|%.0f|%.0f", scene, k, #g, d[3], d[4]))
				end
			end
			return
		end
		if WHAT == "seen" then
			-- which shadows can nobody see? Every group with its shadow on, off and on again, for seen.py to compare
			for _, s in gui:GetChildren() do
				if s:IsA("ScreenGui") then
					s.Enabled = false
				end
			end
			local list = {}
			for k, g in groups do
				local d = without(function()
					for _, p in g do
						p.CastShadow = false
					end
				end, function()
					for _, p in g do
						p.CastShadow = true
					end
				end)
				table.insert(list, { k = k, g = g, d = d })
			end
			table.sort(list, function(a, b)
				return a.d[2] > b.d[2]
			end)
			for i = 1, math.min(#list, 34) do
				local e = list[i]
				Lab.shot(string.format("g%02d_on", i))
				for _, p in e.g do
					p.CastShadow = false
				end
				frames(4)
				Lab.shot(string.format("g%02d_off", i))
				for _, p in e.g do
					p.CastShadow = true
				end
				frames(4)
				print(string.format("CENSUS seen|%s|%d|%s|%.0f|%.0f", scene, i, e.k, e.d[1], e.d[2]))
			end
			Lab.shot("g99_on")
			return
		end
		for k, g in groups do
			local big = 0
			for _, p in g do
				big = math.max(big, p.Size.Magnitude)
			end
			local d = without(function()
				for _, p in g do
					p.CastShadow = false
				end
			end, function()
				for _, p in g do
					p.CastShadow = true
				end
			end)
			if math.abs(d[1]) >= 1 or math.abs(d[2]) > 500 then
				print(string.format("CENSUS shadow|%s|%s|%d|%.0f|%.0f|%.1f", scene, k, #g, d[1], d[2], big))
			end
		end
		for _, l in workspace:GetDescendants() do
			if l:IsA("Light") and l.Enabled and (l :: any).Shadows then
				local d = without(function()
					(l :: any).Shadows = false
				end, function()
					(l :: any).Shadows = true
				end)
				print(
					string.format(
						"CENSUS light|%s|%s|%.0f|%.0f|%.0f",
						scene,
						l:GetFullName(),
						d[1],
						d[2],
						(l :: any).Range
					)
				)
			end
		end
	end
	local road = Ride.kit.road
	local world = workspace:FindFirstChild("World")
	local shop = world and world:FindFirstChild("Place_workshop")
	local VIEWS: { [string]: { Vector3 } } = {
		workshop = { v3(20, 6, -42), v3(-2, 6, -6) },
		hall = { v3(-24, 6, 24), v3(6, 4, -20) }, -- the other corner of the workshop
		inside = { v3(0, 5.2, -16), v3(0, 4, 16) },
		road = { v3(-3.6, 6.2, -17.2), v3(0, 4.8, -90) },
		seats = { v3(2, 5.4, 17), v3(-2, 4, -20) }, -- in the bus on the road, from the back
		outside = { v3(24, 9, -46), v3(0, 5, -6) },
		boat = { v3(28, 10, -44), v3(0, 4, -6) },
	}
	local function outside()
		Ride.view(false)
		if shop then
			shop.Parent = nil
		end
		road:jump("HILL", 14, 2400, 600)
	end
	local function boat()
		ask:FireServer("test", "trip", 6)
		task.wait(2)
		pcall(function()
			Ride.kit.bus:mode("boat", 1)
		end)
	end
	if SCENE == "tour" then
		-- all views one after the other, without the interface: counts and one picture each
		for i, name in { "workshop", "hall", "inside", "road", "seats", "outside", "boat" } do
			if name == "road" then
				outside()
				task.wait(2)
			elseif name == "boat" then
				boat()
				outside()
			end
			for _, s in gui:GetChildren() do
				if s:IsA("ScreenGui") then
					s.Enabled = false
				end
			end
			hold = VIEWS[name]
			task.wait(2.5)
			local c = counts()
			print("CENSUS scene|" .. name .. "|" .. table.concat(c, "|") .. "|" .. Stats.InstanceCount)
			Lab.shot(i .. "_" .. name)
			task.wait(0.4)
		end
		Lab.log("CENSUS_DONE")
		return
	end
	hold = VIEWS[SCENE]
	if SCENE ~= "workshop" and SCENE ~= "hall" and SCENE ~= "inside" then
		if SCENE == "boat" then
			boat()
		end
		outside()
	end
	task.wait(3)
	census(SCENE)
	Lab.log("CENSUS_DONE")
end
