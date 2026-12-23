--!strict
-- Costumed people inside the interface: outfit cards, the dressing-room mirror, the podium, the replay.
local RunService = game:GetService("RunService")
local Cast = require(script.Parent.Cast.Cast)

local Booth = {}

export type Options = {
	dance: number?, -- 1-4 plays a dance; nil stands still
	idle: boolean?, -- breathes and looks about
	yaw: number?,
	zoom: number?, -- 1 = whole person, 2 = head and shoulders
	gear: boolean?,
	dim: boolean?, -- mystery silhouette
	plinth: Color3?, -- a round stage under the feet
	flat: Color3?, -- one plain colour: the rim light behind a rare finish
	light: Color3?, -- coloured key light
	seed: number?, -- same seed, same step
}
type Live = { view: ViewportFrame, puppet: Cast.Puppet, options: Options, seed: number }
local live: { Live } = {}

function Booth.show(parent: Instance, look: Cast.Look, o: Options?): ViewportFrame
	local q: Options = o or {}
	local view = Instance.new("ViewportFrame")
	view.Name = "Booth"
	view.BackgroundTransparency = 1
	view.Size = UDim2.fromScale(1, 1)
	view.LightColor = Color3.fromRGB(255, 240, 214)
	view.Ambient = Color3.fromRGB(176, 158, 150)
	view.LightDirection = Vector3.new(0.5, -1, 0.7)
	if q.dim then
		view.ImageColor3 = Color3.fromRGB(74, 40, 28)
	end
	local world = Instance.new("WorldModel")
	world.Parent = view
	local puppet = Cast.puppet(look, CFrame.new(), Cast.idle(0, 1), world, q.gear)
	for _, d in puppet.model:GetDescendants() do
		if d:IsA("ParticleEmitter") or d:IsA("Light") then
			d:Destroy()
		end
	end
	if q.light then
		view.LightColor = q.light
		view.Ambient = q.light:Lerp(Color3.new(0, 0, 0), 0.42)
	end
	local flat = q.flat
	if flat then
		view.Ambient = Color3.new(1, 1, 1)
		view.LightColor = Color3.new(0, 0, 0)
		for _, d in world:GetDescendants() do
			if d:IsA("BasePart") then
				d.Color = flat
				d.Material = Enum.Material.SmoothPlastic
				d.Reflectance = 0
				if d:IsA("MeshPart") then
					d.TextureID = ""
				end
			elseif d:IsA("SurfaceGui") or d:IsA("Decal") then
				d:Destroy()
			end
		end
	end
	local plinth = q.plinth
	if plinth then
		for i, ring in
			{
				{ 6.6, 0.5, -3.36, plinth },
				{ 6.0, 0.16, -3.06, Color3.fromRGB(255, 231, 176) },
				{ 5.5, 0.18, -3.04, Color3.fromRGB(251, 239, 213) },
				{ 8.2, 0.6, -3.86, plinth:Lerp(Color3.new(0, 0, 0), 0.4) },
			} :: { any }
		do
			local p = Instance.new("Part")
			p.Name = "Plinth" .. i
			p.Shape = Enum.PartType.Cylinder
			p.Anchored = true
			p.Material = Enum.Material.SmoothPlastic
			p.Size = Vector3.new(ring[2], ring[1], ring[1])
			p.CFrame = CFrame.new(0, ring[3], 0) * CFrame.Angles(0, 0, math.pi / 2)
			p.Color = ring[4]
			p.Parent = world
		end
	end
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	local zoom = q.zoom or 1
	local aim = if zoom > 1.4 then Vector3.new(0, 1.35, 0) else Vector3.new(0, 0.1, 0)
	local yaw = math.rad(180 + (q.yaw or 18))
	cam.CFrame = CFrame.new(aim)
		* CFrame.Angles(0, yaw, 0)
		* CFrame.Angles(math.rad(-7), 0, 0)
		* CFrame.new(0, 0, 18.5 / zoom)
	cam.Parent = view
	view.CurrentCamera = cam
	view.Parent = parent
	if q.dance or q.idle then
		table.insert(live, { view = view, puppet = puppet, options = q, seed = q.seed or math.random() * 9 })
	end
	return view
end

local function isShown(obj: GuiObject): boolean
	if obj.AbsoluteSize.X <= 0 then
		return false
	end
	local cur: Instance? = obj
	while cur do
		if cur:IsA("GuiObject") then
			if not cur.Visible then
				return false
			end
		elseif cur:IsA("LayerCollector") then
			return cur.Enabled
		end
		cur = cur.Parent
	end
	return false
end

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	if #live == 0 then
		return
	end
	acc += dt
	if acc < 1 / 40 then
		return
	end
	acc = 0
	local now = os.clock()
	for i = #live, 1, -1 do
		local x = live[i]
		if not x.view:IsDescendantOf(game) then
			table.remove(live, i)
		elseif isShown(x.view) then
			local t = now + x.seed
			local d = x.options.dance
			Cast.pose(x.puppet, CFrame.new(), if d then Cast.dance(t, d) else Cast.idle(t, 1))
		end
	end
end)

return Booth
