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
		table.insert(live, { view = view, puppet = puppet, options = q, seed = math.random() * 9 })
	end
	return view
end

local acc = 0
RunService.RenderStepped:Connect(function(dt)
	acc += dt
	if acc < 1 / 40 or #live == 0 then
		return
	end
	acc = 0
	local now = os.clock()
	for i = #live, 1, -1 do
		local x = live[i]
		if not x.view:IsDescendantOf(game) then
			table.remove(live, i)
		elseif x.view.AbsoluteSize.X > 0 then
			local t = now + x.seed
			local d = x.options.dance
			Cast.pose(x.puppet, CFrame.new(), if d then Cast.dance(t, d) else Cast.idle(t, 1))
		end
	end
end)

return Booth
