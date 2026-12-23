-- Cut-outs for the illustrated manual. Every figure stands alone high above the map in the valley's own light and is
-- shot tile by tile before a black and before a white wall. lab/routes-extra/manual/cut.py joins the tiles, works out
-- how see-through each pixel is from the pair, and writes a PNG without a background.
return function(Lab)
	local WANT = nil -- patterns of the figures to shoot, nil for all: { "^you", "^foe1_34$" }
	local TALL = 2900 -- pixels a figure is shot at, before it is made smaller
	local RS, RunService, Lighting = game:GetService("ReplicatedStorage"), game:GetService("RunService"), game:GetService("Lighting")
	local remotes = RS:WaitForChild("Remotes", 20)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Look = require(client.Mech.Look)
	local Pilot = require(client.Mech.Pilot)
	local Doll = require(client.Ui.Doll)
	local Graft = require(RS.Shared.Sim.Graft)
	local Rules = require(RS.Shared.Sim.Climb)
	local cam = workspace.CurrentCamera
	local mode = ""
	remotes:WaitForChild("Sync", 5).OnClientEvent:Connect(function(topic, p) if topic == "mode" then mode = p.mode end end)
	local function within(s, fn) local e = os.clock() + s repeat task.wait(0.05) until fn() or os.clock() > e return fn() end

	within(14, function() return Lab.find("OpenBox") end) Lab.wait(0.6) Lab.key("Return")
	within(14, function() return Lab.find("ClimbIn") end)
	Lab.log("MAN avatar", within(20, function() return Pilot.source(Lab.player.UserId) ~= nil end), Lab.player.UserId)
	Lab.wait(2)

	-- ------------------------------------------------------------ the stage
	local STAGE = Vector3.new(0, 1500, -9000)
	-- a quiet day without mist or bloom, held against the hourly events of the game
	local function calm()
		for _, e in Lighting:GetDescendants() do
			if e:IsA("Atmosphere") then e.Density, e.Haze = 0, 0
			elseif e:IsA("BloomEffect") then e.Enabled = false
			elseif e:IsA("ColorCorrectionEffect") then e.TintColor = Color3.fromRGB(255, 252, 246) end
		end
	end
	local map = workspace:FindFirstChild("Map")
	Lab.log("MAN weather", map and map:GetAttribute("Storm"), map and map:GetAttribute("Rampage"))
	if map then map:SetAttribute("Storm", false) map:SetAttribute("Rampage", false) end
	for _, e in Lighting:GetDescendants() do Lab.log("MAN light", e:GetFullName(), e.ClassName) end
	for _, g in Lab.gui:GetChildren() do if g:IsA("ScreenGui") then g.Enabled = false end end
	Lab.gui.ChildAdded:Connect(function(g) if g:IsA("ScreenGui") then task.defer(function() g.Enabled = false end) end end)
	local folder = Instance.new("Folder") folder.Parent = workspace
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
		calm()
	end)
	-- the camera always looks the same way, with the sun over its left shoulder; only the figure turns
	local sun = Lighting:GetSunDirection()
	local flat = (sun * Vector3.new(1, 0, 1)).Unit
	local from = CFrame.fromAxisAngle(Vector3.yAxis, math.rad(38)):VectorToWorldSpace(flat) -- from the figure to the camera
	Lab.log("MAN sun", sun)
	local function f5(...) local t = {} for i, n in { ... } do t[i] = string.format("%.6f", n) end return table.concat(t, " ") end

	local LENS = math.tan(math.rad(11)) -- half the height of the whole picture at distance 1
	local function wanted(name)
		if WANT == nil then return true end
		for _, w in WANT do if string.find(name, w) then return true end end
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
				if d.Transparency > 0.5 or d.Material == Enum.Material.Neon then d.CastShadow = false end -- as Mech/Rig.luau does
			end
		end
		local dir = (CFrame.lookAt(Vector3.zero, -from) * CFrame.Angles(-math.rad(pitch), 0, 0)).Rotation
		local function corners(fn)
			for _, p in parts do
				local s = p.Size / 2
				for x = -1, 1, 2 do for y = -1, 1, 2 do for z = -1, 1, 2 do fn((p.CFrame * CFrame.new(s.X * x, s.Y * y, s.Z * z)).Position) end end end
			end
		end
		local C, half, far
		if frame and frame.C then -- a part of a machine that was framed before
			C, half, far = frame.C, frame.half, frame.far
		else
			local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
			corners(function(q) local v = dir:PointToObjectSpace(q) lo, hi = lo:Min(v), hi:Max(v) end)
			half = (hi.Y - lo.Y) / 2 * 1.03
			far = half / LENS + (hi.Z - lo.Z) / 2
			C = dir + dir:PointToWorldSpace((lo + hi) / 2) - dir.LookVector * far
			if frame then frame.C, frame.half, frame.far = C, half, far end
		end
		if not wanted(name) then model:Destroy() return end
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
		Lab.log("MAN fig", name, "px", f5(px), "box", f5(x0, x1, y0, y1), "grid", cols, rows, "vp", vp.X, vp.Y, "eye", f5(C:GetComponents()))
		Lab.log("MAN scale", name, f5(far))
		-- where each sculpt is on the sheet, for the labels of the page
		local function spot(label, q) local v = C:PointToObjectSpace(q) Lab.log("MAN spot", name, label, f5(v.X / -v.Z, v.Y / -v.Z)) end
		for _, p in parts do if not p:FindFirstAncestor("Crew") then spot(p.Name, p.Position) end end
		for _, p in parts do if p.Name == "Head" then spot("face", p.Position) end end
		local ground = STAGE - from * 0
		spot("sole", ground) spot("crown", ground + Vector3.new(0, 2 * Rules.HeadCells, 0))
		wall.CFrame = CFrame.lookAt((C * CFrame.new(0, 0, -far - 420)).Position, C.Position)
		for r = 1, rows do for c = 1, cols do
			-- each tile is the same eye turned a little, with a narrower lens
			local tx = x0 + (c - 0.5) * (x1 - x0) / cols
			local ty = y1 - (r - 0.5) * (y1 - y0) / rows + (top - side) / 2 * px
			eye = C * CFrame.lookAt(Vector3.zero, Vector3.new(tx, ty, -1))
			fov = math.deg(2 * math.atan(vp.Y / 2 * px))
			Lab.log("MAN tile", name, r, c, f5(fov), f5(eye:GetComponents()))
			for i, col in { Color3.new(0, 0, 0), Color3.new(1, 1, 1) } do
				coat.BackgroundColor3 = col
				task.wait(0.08) for _ = 1, 3 do RunService.RenderStepped:Wait() end
				Lab.shot(name .. "__" .. r .. "_" .. c .. (if i == 1 then "k" else "w"))
			end
		end end
		model:Destroy()
	end
	Lab.wait(5) -- the last mist fades out

	-- ------------------------------------------------------------ the figures
	local function worn(list) local w = Rules.startWorn() for s, rung in list do w[s] = Rules.foe(rung, 0, 0.5).part end return w end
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
				light.Color, light.Brightness, light.Range, light.Shadows = Color3.fromRGB(255, 214, 150), at[4], 5.5 * s, false
				light.Parent, lamp.Parent = lamp, m
			end
		end
		return m
	end
	local START, ALL = {}, { armR = 5, armL = 1, shoulderR = 2, shoulderL = 3, back = 4 }
	-- you look to the right and foes to the left, so both can stand face to face on a page
	local QUARTER, TILT = 28, 6

	-- you on foot, exactly as you stand in the garage
	local char = Lab.player.Character
	if char then
		local scale, size = char:GetScale(), char:GetExtentsSize()
		local head = char:FindFirstChild("Head")
		local feet = math.huge
		for _, p in char:GetDescendants() do if p:IsA("BasePart") and string.find(p.Name, "Foot") then feet = math.min(feet, p.Position.Y - p.Size.Y / 2) end end
		Lab.log("MAN avatar size", scale, size, "sole to crown", head and head.Position.Y + head.Size.Y / 2 - feet)
		local function still()
			char.Archivable = true
			local m = char:Clone()
			local cf = char.HumanoidRootPart.CFrame
			for _, d in m:GetDescendants() do
				if d:IsA("BaseScript") or d:IsA("Animator") or d:IsA("Sound") then d:Destroy()
				elseif d:IsA("BasePart") then d.Anchored = true end
			end
			for _, d in m:GetDescendants() do if d:IsA("JointInstance") or d:IsA("Constraint") then d:Destroy() end end
			local hum = m:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.DisplayDistanceType = Enum.HumanoidDisplayDistanceType.None
				hum.HealthDisplayType = Enum.HumanoidHealthDisplayType.AlwaysOff
				hum.EvaluateStateMachine = false
			end
			local low = math.huge
			for _, d in m:GetDescendants() do if d:IsA("BasePart") and d.Transparency < 1 then low = math.min(low, d.Position.Y - d.Size.Y / 2) end end
			local base = CFrame.new(cf.X, low, cf.Z) * cf.Rotation
			for _, d in m:GetDescendants() do if d:IsA("BasePart") then d.CFrame = base:ToObjectSpace(d.CFrame) end end
			m.PrimaryPart = nil
			return m
		end
		shoot("avatar_34", still(), QUARTER, TILT)
		shoot("avatar_front", still(), 0, 2)
	else
		Lab.log("MAN no character")
	end

	-- your Mecha, first and last
	local sheet = {}
	local m = person("Climber", worn(START), true)
	shoot("you_34", m, QUARTER, TILT, sheet)
	shoot("you_34_left", person("Climber", worn(START), true, 45), -QUARTER, TILT)
	shoot("you_front", person("Climber", worn(START), true, 22), 0, 2)
	shoot("you_back", person("Climber", worn(START), true), 180, 4)
	-- with everything on, the brass cannon would hide the driver from the other side
	shoot("all_34", person("Climber", worn(ALL), true, 45), -QUARTER, TILT)
	shoot("all_hero", person("Climber", worn(ALL), true), QUARTER, TILT)
	shoot("all_front", person("Climber", worn(ALL), true, 22), 0, 2)
	shoot("all_back", person("Climber", worn(ALL), true), 180, 4)
	-- how you grow: one more arm each time, in the order the shoulders fill up
	local order, set = { "armL", "shoulderR", "shoulderL", "back" }, {}
	for i, s in order do
		set[s] = i
		shoot("grow" .. i, person("Climber", worn(set), true), QUARTER, TILT)
	end

	-- the five foes, and the second one after he lost his big arm
	local function foe(rung, torn)
		local f = Rules.foe(rung, 0, 0.5)
		local m = Look.statue(Doll.drawable(Graft.blocks({ armR = if torn then nil else f.part, armL = f.side }, f.paint)), Look.scheme(f.name, "foe"), 0.5)
		-- Mech/Foes.luau does not mirror the hip plates of foes 2 and 5: the left one hangs between the legs. Left out here.
		for _, d in m:GetChildren() do if string.find(d.Name, "^hipball[FK]") and d.Position.X < 0 then d:Destroy() end end
		return m
	end
	for i = 1, 5 do
		shoot("foe" .. i .. "_34", foe(i), -QUARTER, TILT)
		shoot("foe" .. i .. "_front", foe(i), 0, 2)
	end
	shoot("foe2_torn", foe(2, true), -QUARTER, TILT)

	-- the three in the garage, as src/server/Hangar.luau parks them, with you at the sticks
	local PARKED = {
		longshot = { "Longshot", { armL = 1, shoulderR = 2 } },
		bulwark = { "Bulwark", { armL = 2, shoulderR = 3, shoulderL = 1, back = 4 } },
		stormcoil = { "Stormcoil", { armL = 3 } },
	}
	for name, row in PARKED do shoot("garage_" .. name, person(row[1], worn(row[2]), true), QUARTER, TILT) end

	-- the arms alone, as they lie on the cards of the end screen
	for i = 0, 5 do
		local list = Graft.part("armR", if i == 0 then Rules.StartArm else Rules.foe(i, 0, 0.5).part)
		table.remove(list, 1)
		shoot("arm" .. i, Look.statue(Doll.drawable(list), Look.scheme("Climber", "own"), 0), 52, 10)
	end

	-- your Mecha taken apart: every piece through the lens of you_34
	local GROUPS = {
		{ "cabin", "^hull", "^yoke", "^keel", "^cabinglow", "^beaconglow", "^nameplate", "^sideplate" },
		{ "window", "^canopy" }, { "hips", "^pelvis" }, { "hipplate", "^hipball" }, { "thigh", "^thigh" }, { "shin", "^shin" }, { "foot", "^foot" },
		{ "shoulder", "^pauldron", "^armworks", "^joint" }, { "forearm", "^forearm" }, { "hand", "^blaster" },
	}
	local function split(keep)
		local whole = person("Climber", worn(START), true)
		for _, d in whole:GetChildren() do if not keep(d) then d:Destroy() end end
		return whole
	end
	for _, g in GROUPS do
		local function has(d) for i = 2, #g do if string.find(d.Name, g[i]) then return true end end return false end
		if table.find({ "hipplate", "thigh", "shin", "foot" }, g[1]) then
			for _, s in { "right", "left" } do
				shoot("part_" .. g[1] .. "_" .. s, split(function(d) return d:IsA("BasePart") and has(d) and (d.Position.X > 0) == (s == "right") end), QUARTER, TILT, sheet)
			end
		else
			shoot("part_" .. g[1], split(function(d) return d:IsA("BasePart") and (has(d) or g[1] == "cabin" and d.Transparency == 1) end), QUARTER, TILT, sheet)
		end
	end
	shoot("part_driver", split(function(d) return d.Name == "Crew" end), QUARTER, TILT, sheet)
	-- the cabin large, with you in it
	shoot("cabin_close", split(function(d) return not d:IsA("BasePart") or d.Transparency == 1 or string.find(d.Name, "^hull") or string.find(d.Name, "^canopy") or string.find(d.Name, "glow$") or string.find(d.Name, "^nameplate") or string.find(d.Name, "^yoke") or string.find(d.Name, "^keel") or string.find(d.Name, "^sideplate") end), QUARTER, TILT)
	Lab.log("MAN DONE")
	Lab.finish()
end
