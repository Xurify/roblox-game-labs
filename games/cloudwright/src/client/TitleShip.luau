--!strict
-- The curtain's painting: the captain's own ship sails into the dawn while the world is still being built.
-- Everything stands at its true place and is seen through the film camera, so when the curtain lifts the
-- painted ship fades onto the real one without a jump.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local ShipStats = require(ReplicatedStorage.Shared.Sim.ShipStats)
local Env = require(script.Parent.Env)
local Fleet = require(script.Parent.Fleet)
local ShipArt = require(script.Parent.ShipArt)
local ShipCarry = require(script.Parent.ShipCarry)
local ThingArt = require(script.Parent.ThingArt)

local V = Vector3.new
local TitleShip = {}

local SAIL = 3 -- seconds she takes to come in
local ISLE = 105 -- studs around the harbour that belong to the painted island
local HAZE = 0.12
-- The painted island is drawn smaller and higher than the real one, clear of the cloud banks.
local SMALL, SHIFT = 0.7, Vector2.new(0.06, 0.055)

local function pane(parent: Instance, z: number, camera: Camera): (ViewportFrame, WorldModel)
	local view = Instance.new("ViewportFrame")
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.ImageTransparency = 1
	view.ZIndex = z
	view.LightDirection = V(-0.5, -0.9, -0.35)
	view.CurrentCamera = camera
	local world = Instance.new("WorldModel")
	world.Parent = view
	view.Parent = parent
	return view, world
end

-- `film` gives the title camera for a ship pose; `stage` is the curtain's gui. Returns the lift.
function TitleShip.new(stage: Instance, film: (CFrame) -> CFrame, fov: number): (number) -> ()
	local camera = Instance.new("Camera")
	camera.FieldOfView = fov
	camera.Parent = stage
	-- The island sits behind every cloud bank, the ship between the second and the last.
	local far, farWorld = pane(stage, 2, camera)
	far.Ambient, far.LightColor = Color3.fromRGB(196, 170, 176), Color3.fromRGB(255, 224, 190)
	local near, nearWorld = pane(stage, 4, camera)
	near.Ambient, near.LightColor = Color3.fromRGB(202, 178, 184), Color3.fromRGB(255, 236, 206)
	near.LightDirection = V(0.45, -0.7, -0.55)

	local port = Config.World.Docks[1].pos
	local harbour = V(port[1], port[2], port[3])
	local copies: { [Instance]: MeshPart } = {}
	local function copy(child: Instance)
		if copies[child] or not child:IsA("MeshPart") then
			return
		end
		local away = child.Position - harbour
		if V(away.X, 0, away.Z).Magnitude > ISLE or away.Y < -150 or child.Size.X > 400 then
			return
		end
		local twin = child:Clone()
		twin.Parent = farWorld
		copies[child] = twin
	end

	local rig: any = nil
	local glows: { { part: BasePart, image: ImageLabel } } = {}
	local building, gone = false, false
	local entered = math.huge
	local function build(model: Model)
		local styles = string.split(tostring(model:GetAttribute("Style") or "1,1"), ",")
		local loadout = ShipStats.decode(tostring(model:GetAttribute("Loadout") or "1,1,1,1,1"))
		local root = Instance.new("Part")
		root.Size = V(1, 1, 1)
		root.Transparency = 1
		root.Anchored = true
		local ok, made = pcall(ShipArt.sculpt, loadout, tonumber(styles[1]) or 1, tonumber(styles[2]) or 1, root, false)
		if not ok or gone then
			root:Destroy()
			return
		end
		for _, part in made.parts do
			if part.Material == Enum.Material.Neon then
				local image = Instance.new("ImageLabel")
				image.BackgroundTransparency = 1
				image.AnchorPoint = Vector2.new(0.5, 0.5)
				image.ImageColor3 = Color3.fromRGB(255, 196, 104)
				image.ImageTransparency = 1
				image.ZIndex = 4
				local pic = ThingArt.halo()
				if pic then
					image.ImageContent = pic
				end
				image.Parent = stage
				table.insert(glows, { part = part, image = image })
			end
		end
		root.Parent = nearWorld
		entered = os.clock()
		rig = made
	end

	local clock, fade, leaving = 0, 0, 0
	local link: RBXScriptConnection
	link = RunService.PreRender:Connect(function(dt)
		if not stage.Parent then
			link:Disconnect()
			return
		end
		clock += dt
		if leaving > 0 then
			fade = math.min(1, fade + dt / leaving)
		end
		local pose = ShipCarry.read()
		local vessel = Fleet.own()
		if not pose then
			return
		end
		if vessel and not building then
			building = true
			task.spawn(build, vessel.model)
		end
		camera.CFrame = film(pose)
		for _, child in Env.folder:GetChildren() do
			copy(child)
		end
		for from, twin in copies do
			twin.CFrame = (from :: MeshPart).CFrame
		end
		local shown = math.clamp((clock - 0.2) / 1.2, 0, 1)
		local small = SMALL + (1 - SMALL) * fade
		far.Size = UDim2.fromScale(small, small)
		far.Position = UDim2.fromScale(SHIFT.X * (1 - fade), SHIFT.Y * (1 - fade))
		far.ImageTransparency = 1 - (1 - HAZE) * shown * (1 - fade)
		if not rig then
			return
		end
		local k = math.clamp((os.clock() - entered) / SAIL, 0, 1)
		local left = (1 - k) ^ 2.4
		rig.root.CFrame = pose
			* CFrame.new(left * 10, left * -7, left * 46)
			* CFrame.Angles(left * 0.12, left * 0.25, left * -0.16)
		ShipArt.animate(rig, clock, dt, 0.4 + left, left)
		near.ImageTransparency = fade
		local size = near.AbsoluteSize
		local half = math.tan(math.rad(fov / 2))
		for i, g in glows do
			local rel = camera.CFrame:PointToObjectSpace(g.part.Position)
			local depth = math.max(1, -rel.Z)
			local flick = 1 + math.sin(clock * 7 + i * 2) * 0.06
			g.image.Position = UDim2.fromOffset(
				size.X / 2 + rel.X / depth / half * size.Y / 2,
				size.Y / 2 - rel.Y / depth / half * size.Y / 2
			)
			local w = 9 / depth / half * size.Y / 2 * flick
			g.image.Size = UDim2.fromOffset(w, w)
			g.image.ImageTransparency = if rel.Z > -1 then 1 else math.max(0.1, fade)
		end
	end)

	return function(seconds: number)
		leaving = seconds
		task.delay(seconds + 0.1, function()
			gone = true
			link:Disconnect()
			far:Destroy()
			near:Destroy()
			camera:Destroy()
			for _, g in glows do
				g.image:Destroy()
			end
		end)
	end
end

return TitleShip
