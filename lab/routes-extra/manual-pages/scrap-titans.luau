-- More pictures for the pages of the manual. Two kinds:
--  1. cut-outs, made exactly as in lab/routes-extra/manual: each foe in two layers (body without his big arm, and the
--     big arm alone, through one lens, so the page can lift the arm off), and two robots seen from above;
--  2. posed pictures in the valley at true size, shot tile by tile. scene.py joins those.
return function(Lab)
	local PART = "cuts" -- "cuts" or "scenes"
	local GRID = 2 -- tiles across for a posed picture: 1 to try, 2 for the page
	local WANT = nil -- patterns of the figures to shoot, nil for all: { "^you", "^foe1_34$" }
	local TALL = 2900 -- pixels a figure is shot at, before it is made smaller
	local RS, RunService, Lighting =
		game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("Lighting")
	local remotes = RS:WaitForChild("Remotes", 20)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Look = require(client.Mech.Look)
	local Pilot = require(client.Mech.Pilot)
	local Doll = require(client.Ui.Doll)
	local Graft = require(RS.Shared.Sim.Graft)
	local Rules = require(RS.Shared.Sim.Climb)
	local cam = workspace.CurrentCamera
	local mode = ""
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p)
		if topic == "mode" then
			mode = p.mode
		end
	end)
	local function within(s, fn)
		local e = os.clock() + s
		repeat
			task.wait(0.05)
		until fn() or os.clock() > e
		return fn()
	end

	within(14, function()
		return Lab.find("OpenBox")
	end)
	Lab.wait(0.6)
	Lab.key("Return")
	within(14, function()
		return Lab.find("ClimbIn")
	end)
	Lab.log(
		"MAN avatar",
		within(20, function()
			return Pilot.source(Lab.player.UserId) ~= nil
		end),
		Lab.player.UserId
	)
	Lab.wait(2)

	-- ------------------------------------------------------------ the stage
	local STAGE = Vector3.new(0, 1500, -9000)
	-- a quiet day without mist or bloom, held against the hourly events of the game
	local function calm()
		for _, e in Lighting:GetDescendants() do
			if e:IsA("Atmosphere") then
				e.Density, e.Haze = 0, 0
			elseif e:IsA("BloomEffect") then
				e.Enabled = false
			elseif e:IsA("ColorCorrectionEffect") then
				e.TintColor = Color3.fromRGB(255, 252, 246)
			end
		end
	end
	local map = workspace:FindFirstChild("Map")
	Lab.log("MAN weather", map and map:GetAttribute("Storm"), map and map:GetAttribute("Rampage"))
	if map then
		map:SetAttribute("Storm", false)
		map:SetAttribute("Rampage", false)
	end
	for _, e in Lighting:GetDescendants() do
		Lab.log("MAN light", e:GetFullName(), e.ClassName)
	end
	for _, g in Lab.gui:GetChildren() do
		if g:IsA("ScreenGui") then
			g.Enabled = false
		end
	end
	Lab.gui.ChildAdded:Connect(function(g)
		if g:IsA("ScreenGui") then
			task.defer(function()
				g.Enabled = false
			end)
		end
	end)
	local folder = Instance.new("Folder")
	folder.Parent = workspace
	local wall = Instance.new("Part")
	wall.Anchored, wall.CanCollide, wall.CanQuery, wall.CastShadow = true, false, false, false
	wall.Size = Vector3.new(1600, 1600, 1)
	local paper = Instance.new("SurfaceGui") -- plain paint: neon would glow over the edges of the figure
	paper.LightInfluence, paper.Face = 0, Enum.NormalId.Front
	paper.SizingMode, paper.CanvasSize = Enum.SurfaceGuiSizingMode.FixedSize, Vector2.new(200, 200)
	local coat = Instance.new("Frame")
	coat.Size, coat.BorderSizePixel, coat.Parent = UDim2.fromScale(1, 1), 0, paper
	paper.Parent = wall
	wall.Parent = folder
	game:GetService("StarterGui"):SetCoreGuiEnabled(Enum.CoreGuiType.PlayerList, false)
	local eye, fov = CFrame.identity, 20
	RunService:BindToRenderStep("__Manual", Enum.RenderPriority.Last.Value + 2, function()
		cam.CameraType, cam.CFrame, cam.FieldOfView = Enum.CameraType.Scriptable, eye, fov
		if PART == "cuts" then
			calm()
		end
	end)
	-- the camera always looks the same way, with the sun over its left shoulder; only the figure turns
	local sun = Lighting:GetSunDirection()
	local flat = (sun * Vector3.new(1, 0, 1)).Unit
	local from = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(38)):VectorToWorldSpace(flat) -- from the figure to the camera
	Lab.log("MAN sun", sun)
	local function f5(...)
		local t = {}
		for i, n in { ... } do
			t[i] = string.format("%.6f", n)
		end
		return table.concat(t, " ")
	end

	local LENS = math.tan(math.rad(11)) -- half the height of the whole picture at distance 1
	local function wanted(name)
		if WANT == nil then
			return true
		end
		for _, w in WANT do
			if string.find(name, w) then
				return true
			end
		end
		return false
	end
	-- The model stands at the origin and faces -Z. yaw 0 looks it in the face, more yaw shows more of its right side.
	-- With `frame` a part is shot through the same lens as the machine it belongs to, so the pieces fit together.
	local function shoot(name, model, yaw, pitch, frame)
		model.WorldPivot = CFrame.identity
		model.Parent = folder
		model:PivotTo(CFrame.new(STAGE) * CFrame.lookAt(Vector3.zero, from) * CFrame.Angles(0, math.rad(yaw), 0))
		local parts = {}
		for _, d in model:GetDescendants() do
			if d:IsA("BasePart") and d.Transparency < 1 then
				table.insert(parts, d)
				if d.Transparency > 0.5 or d.Material == Enum.Material.Neon then
					d.CastShadow = false
				end -- as Mech/Rig.luau does
			end
		end
		local dir = (CFrame.lookAt(Vector3.zero, -from) * CFrame.Angles(-math.rad(pitch), 0, 0)).Rotation
		local function corners(fn)
			for _, p in parts do
				local s = p.Size / 2
				for x = -1, 1, 2 do
					for y = -1, 1, 2 do
						for z = -1, 1, 2 do
							fn((p.CFrame * CFrame.new(s.X * x, s.Y * y, s.Z * z)).Position)
						end
					end
				end
			end
		end
		local C, half, far
		if frame and frame.C then -- a part of a machine that was framed before
			C, half, far = frame.C, frame.half, frame.far
		else
			local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
			corners(function(q)
				local v = dir:PointToObjectSpace(q)
				lo, hi = lo:Min(v), hi:Max(v)
			end)
			half = (hi.Y - lo.Y) / 2 * 1.03
			far = half / LENS + (hi.Z - lo.Z) / 2
			C = dir + dir:PointToWorldSpace((lo + hi) / 2) - dir.LookVector * far
			if frame then
				frame.C, frame.half, frame.far = C, half, far
			end
		end
		if not wanted(name) then
			model:Destroy()
			return
		end
		local x0, x1, y0, y1 = math.huge, -math.huge, math.huge, -math.huge
		corners(function(q)
			local v = C:PointToObjectSpace(q)
			local x, y = v.X / -v.Z, v.Y / -v.Z
			x0, x1, y0, y1 = math.min(x0, x), math.max(x1, x), math.min(y0, y), math.max(y1, y)
		end)
		local pad = LENS * 0.02
		x0, x1, y0, y1 = x0 - pad, x1 + pad, y0 - pad, y1 + pad
		local px = 2 * LENS / TALL -- one pixel of the finished sheet
		local vp = cam.ViewportSize
		-- the lab paints stand-ins for Roblox's buttons over the top left, so the top strip of a tile is never used
		local top, side = 70, 12
		local useW, useH = (vp.X - 2 * side) * px, (vp.Y - top - side) * px
		local cols, rows = math.ceil((x1 - x0) / useW), math.ceil((y1 - y0) / useH)
		Lab.log(
			"MAN fig",
			name,
			"px",
			f5(px),
			"box",
			f5(x0, x1, y0, y1),
			"grid",
			cols,
			rows,
			"vp",
			vp.X,
			vp.Y,
			"eye",
			f5(C:GetComponents())
		)
		Lab.log("MAN scale", name, f5(far))
		-- where each sculpt is on the sheet, for the labels of the page
		local function spot(label, q)
			local v = C:PointToObjectSpace(q)
			Lab.log("MAN spot", name, label, f5(v.X / -v.Z, v.Y / -v.Z))
		end
		for _, p in parts do
			if not p:FindFirstAncestor("Crew") then
				spot(p.Name, p.Position)
			end
		end
		for _, p in parts do
			if p.Name == "Head" then
				spot("face", p.Position)
			end
		end
		local ground = STAGE - from * 0
		spot("sole", ground)
		spot("crown", ground + Vector3.new(0, 2 * Rules.HeadCells, 0))
		wall.CFrame = CFrame.lookAt((C * CFrame.new(0, 0, -far - 420)).Position, C.Position)
		for r = 1, rows do
			for c = 1, cols do
				-- each tile is the same eye turned a little, with a narrower lens
				local tx = x0 + (c - 0.5) * (x1 - x0) / cols
				local ty = y1 - (r - 0.5) * (y1 - y0) / rows + (top - side) / 2 * px
				eye = C * CFrame.lookAt(Vector3.zero, Vector3.new(tx, ty, -1))
				fov = math.deg(2 * math.atan(vp.Y / 2 * px))
				Lab.log("MAN tile", name, r, c, f5(fov), f5(eye:GetComponents()))
				for i, col in { Color3.new(0, 0, 0), Color3.new(1, 1, 1) } do
					coat.BackgroundColor3 = col
					task.wait(0.08)
					for _ = 1, 3 do
						RunService.RenderStepped:Wait()
					end
					Lab.shot(name .. "__" .. r .. "_" .. c .. (if i == 1 then "k" else "w"))
				end
			end
		end
		model:Destroy()
	end
	Lab.wait(5) -- the last mist fades out

	-- ------------------------------------------------------------ the figures
	local function worn(list)
		local w = Rules.startWorn()
		for s, rung in list do
			w[s] = Rules.foe(rung, 0, 0.5).part
		end
		return w
	end
	-- `turn`: degrees the driver looks to his left, as he does in the game when you aim there
	local function person(kit, w, driver, turn)
		local scheme = Look.crew(Look.scheme(kit, "own"), Rules.cell(Rules.height(w)) / 2)
		local m = Look.statue(Doll.drawable(Graft.blocks(w, "")), scheme, 0.5)
		if driver then
			Doll.crew(m, scheme, Lab.player.UserId)
			local head = m:FindFirstChild("Head", true)
			if head and turn then
				local neck = CFrame.new(head.Position - Vector3.new(0, head.Size.Y / 2, 0))
				for _, d in m.Crew:GetDescendants() do
					if d == head or d:IsA("BasePart") and d.Name == "Handle" and d.Position.Y > neck.Y then
						d.CFrame = neck * CFrame.Angles(0, math.rad(turn), 0) * neck:ToObjectSpace(d.CFrame)
					end
				end
			end
			-- the two lamps of the cabin, where Mech/Pilot.luau hangs them, but softer: so close up they burn out the white rims
			local s = scheme.pod.scale
			for _, at in { { 0, 3.1, 1.1, 0.5 }, { 0, 2.9, -1.5, 0.9 } } do
				local lamp = Instance.new("Part")
				lamp.Size, lamp.Transparency, lamp.Anchored, lamp.CastShadow = Vector3.one * 0.1, 1, true, false
				lamp.CFrame = m:GetAttribute("Seat") * CFrame.new(at[1] * s, at[2] * s, at[3] * s)
				local light = Instance.new("PointLight")
				light.Color, light.Brightness, light.Range, light.Shadows =
					Color3.fromRGB(255, 214, 150), at[4], 5.5 * s, false
				light.Parent, lamp.Parent = lamp, m
			end
		end
		return m
	end
	local START, ALL = {}, { armR = 5, armL = 1, shoulderR = 2, shoulderL = 3, back = 4 }
	-- you look to the right and foes to the left, so both can stand face to face on a page
	local QUARTER, TILT = 28, 6

	-- you on foot, exactly as you stand in the garage
	local onfoot
	local char = Lab.player.Character
	if char then
		local scale, size = char:GetScale(), char:GetExtentsSize()
		local head = char:FindFirstChild("Head")
		local feet = math.huge
		for _, p in char:GetDescendants() do
			if p:IsA("BasePart") and string.find(p.Name, "Foot") then
				feet = math.min(feet, p.Position.Y - p.Size.Y / 2)
			end
		end
		Lab.log("MAN avatar size", scale, size, "sole to crown", head and head.Position.Y + head.Size.Y / 2 - feet)
		local function still()
			char.Archivable = true
			local m = char:Clone()
			local cf = char.HumanoidRootPart.CFrame
			for _, d in m:GetDescendants() do
				if d:IsA("BaseScript") or d:IsA("Animator") or d:IsA("Sound") then
					d:Destroy()
				elseif d:IsA("BasePart") then
					d.Anchored = true
				end
			end
			for _, d in m:GetDescendants() do
				if d:IsA("JointInstance") or d:IsA("Constraint") then
					d:Destroy()
				end
			end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				hum.EvaluateStateMachine = false
			end
			local low = math.huge
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 then
					low = math.min(low, d.Position.Y - d.Size.Y / 2)
				end
			end
			local base = CFrame.new(cf.X, low, cf.Z) * cf.Rotation
			for _, d in m:GetDescendants() do
				if d:IsA("BasePart") then
					d.CFrame = base:ToObjectSpace(d.CFrame)
				end
			end
			m.PrimaryPart = nil
			return m
		end
		onfoot = still
	else
		Lab.log("MAN no character")
	end

	local function foe(rung, torn)
		local f = Rules.foe(rung, 0, 0.5)
		local m = Look.statue(
			Doll.drawable(Graft.blocks({ armR = if torn then nil else f.part, armL = f.side }, f.paint)),
			Look.scheme(f.name, "foe"),
			0.5
		)
		-- Mech/Foes.luau does not mirror the hip plates of foes 2 and 5: the left one hangs between the legs. Left out here.
		for _, d in m:GetChildren() do
			if string.find(d.Name, "^hipball[FK]") and d.Position.X < 0 then
				d:Destroy()
			end
		end
		return m
	end

	if PART == "cuts" then
		Lab.wait(5)
		for i = 1, 5 do
			local sheet = {}
			local keep = WANT
			WANT = { "nothing" }
			shoot("frame", foe(i), -QUARTER, TILT, sheet)
			WANT = keep
			shoot("foe" .. i .. "_body", foe(i, true), -QUARTER, TILT, sheet)
			-- the arm is everything the whole foe has and the torn one has not
			local whole, torn = foe(i), foe(i, true)
			for _, d in whole:GetChildren() do
				if d:IsA("BasePart") then
					for _, e in torn:GetChildren() do
						if e.Name == d.Name and (e.Position - d.Position).Magnitude < 0.05 then
							d:Destroy()
							break
						end
					end
				end
			end
			torn:Destroy()
			shoot("foe" .. i .. "_arm", whole, -QUARTER, TILT, sheet)
		end
		shoot("top_fusebox", foe(2, true), 0, 89)
		shoot("top_you", person("Climber", worn({ armL = 1, shoulderR = 2 }), true), 0, 89)
		Lab.log("MAN DONE")
		Lab.finish()
		return
	end

	-- ------------------------------------------------------------ posed pictures in the valley
	local mid = Vector3.new(-4800, 0, -6000)
	local pose
	local way = 0 -- the whole set, camera and figures, can be turned round the middle of the valley
	-- one eye, many narrow tiles; scene.py lays them on one flat sheet
	-- `low`, `high`: metres under and over the eye at 1 m distance, for a level camera that shows more sky than ground
	function pose(name, at, target, angle, wide, low, high)
		local set = CFrame.new(mid) * CFrame.Angles(0, math.rad(way), 0)
		local C = CFrame.lookAt(set * at, set * target)
		local half = if low then (high - low) / 2 else math.tan(math.rad(angle / 2))
		local vp = cam.ViewportSize
		local tall = (vp.Y - 82) * GRID * 0.93
		local px = 2 * half / tall
		local x1, y0, y1 = half * wide, low or -half, high or half
		local cols, rows = math.ceil(2 * x1 / ((vp.X - 24) * px)), math.ceil((y1 - y0) / ((vp.Y - 82) * px))
		Lab.log(
			"MAN fig",
			name,
			"px",
			f5(px),
			"box",
			f5(-x1, x1, y0, y1),
			"grid",
			cols,
			rows,
			"vp",
			vp.X,
			vp.Y,
			"eye",
			f5(C:GetComponents())
		)
		for r = 1, rows do
			for col = 1, cols do
				local tx = -x1 + (col - 0.5) * 2 * x1 / cols
				local ty = y1 - (r - 0.5) * (y1 - y0) / rows + (70 - 12) / 2 * px
				eye = C * CFrame.lookAt(Vector3.zero, Vector3.new(tx, ty, -1))
				fov = math.deg(2 * math.atan(vp.Y / 2 * px))
				Lab.log("MAN tile", name, r, col, f5(fov), f5(eye:GetComponents()))
				task.wait(0.25)
				for _ = 1, 3 do
					RunService.RenderStepped:Wait()
				end
				Lab.shot(name .. "__" .. r .. "_" .. col .. "s")
			end
		end
	end

	-- the garage, large, before you climb in. The camera stands where the scene route has it.
	wall.Parent = nil
	local yard = mid
	mid = Vector3.new(0, 0, 5200)
	pose("garage", Vector3.new(-6, 10, 118), Vector3.new(16, 10, 50), 62, 16 / 9)
	mid = yard
	Lab.key("E")
	within(12, function()
		return mode == "climb"
	end)
	Lab.wait(2.5)
	for _, g in Lab.gui:GetChildren() do
		if g:IsA("ScreenGui") then
			g.Enabled = false
		end
	end
	-- nobody else in the picture: hide the climb that is going on
	local stay = { Map = true, Scenery = true, Camera = true, Terrain = true }
	for _, d in workspace:GetChildren() do
		Lab.log("MAN child", d.Name, d.ClassName, #d:GetDescendants())
	end
	RunService:BindToRenderStep("__Hide", Enum.RenderPriority.Last.Value + 1, function()
		for _, top in workspace:GetChildren() do
			if not stay[top.Name] and top ~= folder then
				for _, d in top:GetDescendants() do
					if d:IsA("BasePart") then
						d.LocalTransparencyModifier = 1
						d.CastShadow = false
					elseif
						d:IsA("ParticleEmitter")
						or d:IsA("Beam")
						or d:IsA("Trail")
						or d:IsA("Highlight")
						or d:IsA("Light")
						or d:IsA("LayerCollector")
					then
						d.Enabled = false
					end
				end
			end
		end
	end)
	wall.Parent = nil
	-- puts a figure on the grass, `tall` metres to the crown as the game counts it, turned `yaw` from the camera
	local function stand(m, tall, x, z, yaw, y)
		m.WorldPivot = CFrame.identity
		local k = if tall then tall / (2 * Rules.HeadCells) else 1
		if tall then
			m:ScaleTo(k)
			for _, l in m:GetDescendants() do
				if l:IsA("Light") then
					l.Range *= k
				end
			end
		end
		m.Parent = folder
		m:PivotTo(
			CFrame.new(mid)
				* CFrame.Angles(0, math.rad(way), 0)
				* CFrame.new(x, y or 0, z)
				* CFrame.Angles(0, math.rad(yaw), 0)
		)
		for _, d in m:GetDescendants() do
			if d:IsA("BasePart") and (d.Transparency > 0.5 or d.Material == Enum.Material.Neon) then
				d.CastShadow = false
			end
		end
		return m
	end
	local function clear()
		for _, d in folder:GetChildren() do
			if d ~= wall then
				d:Destroy()
			end
		end
	end
	-- the cover: both of you in front of the sleeping giant. The camera looks north, a yaw of 180 faces it.
	stand(person("Climber", worn(ALL), true, 40), 23, 25, -98, 180 - 26)
	stand(person("Climber", worn(START), true, 0), 9, 5, -87, 180 + 14)
	pose("cover", Vector3.new(2, 8, -39), Vector3.new(5, 21.5, -100), 52, 16 / 9)
	pose("cover_tall", Vector3.new(11, 7, -26), Vector3.new(14, 34, -100), 64, 0.6)
	clear()
	-- the last page: the same place, everybody seen from the back
	stand(person("Climber", worn(ALL), true), 23, 20, -104, 6)
	stand(person("Climber", worn(START), true), 9, 2, -88, -8)
	if onfoot then
		stand(onfoot(), nil, -6, -80, 0)
	end
	pose("back", Vector3.new(4, 9, -40), Vector3.new(4, 21, -100), 50, 1.25)
	clear()
	way = 180
	-- Old Brass from below, with you at 19 m in front of him
	stand(foe(5), 42, 19, -98, 180 - 36)
	stand(person("Climber", worn({ armL = 1, shoulderR = 2, shoulderL = 3, back = 4 }), true, -20), 19, -30, -84, -128)
	pose("king", Vector3.new(0, 4, -18), Vector3.new(0, 29, -98), 54, 16 / 9)
	clear()
	-- Potshot and you, as far apart as he likes to stand, seen from the side
	stand(foe(3), 22, 23, -70, 180 - 62)
	stand(person("Climber", worn({ armL = 1, shoulderR = 2 }), true, -30), 12.8, -23, -70, -122)
	pose("pot", Vector3.new(0, 7, 0), Vector3.new(0, 23, -70), 46, 16 / 9)
	clear()
	-- the empty meadow behind the size chart: level camera, 70 m from the ground line, 12 m under it and 73 m over it
	pose("meadow", Vector3.new(0, 7, 0), Vector3.new(0, 7, -70), 0, 2, -19 / 70, 66 / 70)
	way = 0
	Lab.log("MAN DONE")
	Lab.finish()
end
