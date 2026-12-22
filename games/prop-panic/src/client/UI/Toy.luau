--!strict
-- Toy: a living 3D render of any prop for the interface. It has eyes, it blinks, and it can wear a skin.
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Props = require(Client.House.Props)
local Critters = require(Client.House.Critters)
local Skins = require(Client.House.Skins)
local Stage = require(Client.Kit.Stage)

local Toy = {}

type Pair = { eyes: { MeshPart }, size: Vector3, blink: number, view: ViewportFrame }
local alive: { [Pair]: boolean } = {}
local running = false
local function run()
	if running then
		return
	end
	running = true
	RunService.Heartbeat:Connect(function(dt)
		for pair in alive do
			if not pair.view:IsDescendantOf(game) then
				alive[pair] = nil
				continue
			end
			pair.blink -= dt
			if pair.blink < -0.13 then
				pair.blink = 1.6 + math.random() * 4
				for _, e in pair.eyes do
					e.Size = pair.size
				end
			elseif pair.blink < 0 and pair.eyes[1] and pair.eyes[1].Size.Y == pair.size.Y then
				for _, e in pair.eyes do
					e.Size = Vector3.new(pair.size.X, pair.size.Y * 0.08, pair.size.Z)
				end
			end
		end
	end)
end

export type Look = {
	skin: string?,
	eyes: boolean?,
	yaw: number?,
	pitch: number?,
	zoom: number?,
	spin: number?,
	sway: number?,
	dark: boolean?,
	tint: Color3?,
}
function Toy.model(kind: string, look: Look): (Model?, { MeshPart }, Vector3)
	local template = Props.get(kind) or Props.get("Teapot")
	local model = Instance.new("Model")
	model.Name = "Toy"
	local eyes: { MeshPart } = {}
	local size = Vector3.one
	if not template then
		return nil, eyes, size
	end
	local body = template:Clone()
	body.CFrame = CFrame.new(body:GetAttribute("Offset") :: Vector3)
	Skins.wear(body, look.skin)
	body.Parent = model
	local f = Props.face(kind)
	local eye = Critters.part("Eye")
	if eye and look.eyes ~= false then
		local s = f.size * 1.5
		size = Vector3.new(s, s * 1.16, s * 0.72)
		for i = -1, 1, 2 do
			local e = eye:Clone()
			e.Size = size
			e.CFrame = CFrame.new(i * f.gap * 0.68, f.y, f.z - 0.07)
			e.Parent = model
			table.insert(eyes, e)
		end
	end
	return model, eyes, size
end

function Toy.show(parent: Instance, kind: string, look: Look?): ViewportFrame?
	local o: Look = look or {}
	local model, eyes = Toy.model(kind, o)
	if not model then
		return nil
	end
	local view = Stage.show(parent, model, {
		yaw = (o.yaw or 24) + 180,
		pitch = o.pitch or 12,
		zoom = o.zoom or 1.12,
		spin = o.spin,
		sway = o.sway,
		lightDirection = Vector3.new(0.55, -0.9, 1), -- from over the viewer's shoulder, faces look at -Z
		light = if o.dark then Color3.fromRGB(40, 30, 60) else Color3.fromRGB(255, 240, 214),
		ambient = if o.dark then Color3.fromRGB(30, 20, 46) else Color3.fromRGB(150, 138, 176),
		tint = o.tint,
	})
	model:Destroy()
	-- Stage cloned the model: find the clone's eyes to blink them
	local live: { MeshPart } = {}
	for _, d in view:GetDescendants() do
		if d:IsA("MeshPart") and d.Name == "Eye" then
			table.insert(live, d)
		end
	end
	if #eyes > 0 and #live > 0 then
		alive[{ eyes = live, size = live[1].Size, blink = math.random() * 3, view = view }] = true
		run()
	end
	return view
end

return Toy
