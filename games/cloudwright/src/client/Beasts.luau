--!strict
-- Draws the animals the server moves: star-freckled sky-whales and the hunting leviathan.
local RunService = game:GetService("RunService")
local Workspace = game:GetService("Workspace")

local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Mesh = require(script.Parent.Kit.Mesh)
local Scenery = require(script.Parent.Scenery)

local V = Vector3.new
local sin = math.sin

local Beasts = {}

type Animal = {
	model: Model,
	kind: string,
	root: BasePart,
	at: CFrame,
	parts: { MeshPart },
	offs: { Vector3 },
	chain: Env.Beast?,
	trail: { Vector3 },
	angry: number,
	isAngry: boolean,
	lastTint: Color3?,
	hurt: number,
	seed: number,
	spout: number,
}

local animals: { [Model]: Animal } = {}

local function add(model: Instance)
	if not model:IsA("Model") or animals[model] then
		return
	end
	task.spawn(function()
		local root = model:WaitForChild("Body", 10)
		if not root or not root:IsA("BasePart") then
			return
		end
		local kind = tostring(model:GetAttribute("Kind") or "whale")
		local a: Animal = {
			model = model,
			kind = kind,
			root = root,
			at = root.CFrame,
			parts = {},
			offs = {},
			chain = nil,
			trail = {},
			angry = 0,
			isAngry = model:GetAttribute("Angry") == true,
			lastTint = nil,
			hurt = 0,
			seed = (root.Position.X * 0.13) % 6,
			spout = 3,
		}
		if kind == "whale" then
			local list = { Scenery.whaleBody(), Scenery.whaleTail(), Scenery.whaleFin(1), Scenery.whaleFin(-1) }
			for i = 1, 4 do
				local t = list[i]
				if t then
					local p = Mesh.place(t, CFrame.new(0, -500, 0), Env.folder, 1.5)
					p.CastShadow = false
					a.parts[i] = p
					a.offs[i] = ((t:GetAttribute("Offset") :: Vector3?) or Vector3.zero) * 1.5
				end
			end
		else
			a.chain = Env.beast(1.5, nil, 8)
			for i = 0, 40 do
				a.trail[i + 1] = root.Position + root.CFrame.LookVector * -i * 6
			end
		end
		if not model.Parent then
			for _, p in a.parts do
				p:Destroy()
			end
			if a.chain then
				a.chain.destroy()
			end
			return
		end
		animals[model] = a
		local hp = tonumber(model:GetAttribute("Hp")) or 0
		model:GetAttributeChangedSignal("Hp"):Connect(function()
			local now = tonumber(model:GetAttribute("Hp")) or 0
			if now < hp then
				a.hurt = 1
			end
			hp = now
		end)
		model:GetAttributeChangedSignal("Angry"):Connect(function()
			a.isAngry = model:GetAttribute("Angry") == true
		end)
	end)
end

local function remove(model: Instance)
	local a = animals[model :: Model]
	if not a then
		return
	end
	animals[model :: Model] = nil
	-- Beaten animals dive; they never drop dead in the sky.
	local t = 0
	local from = a.at
	Fx.puff(from.Position, 26, 14)
	Fx.job(function(dt)
		t += dt
		local cf = from * CFrame.Angles(-math.min(1.1, t * 1.2), 0, 0) * CFrame.new(0, 0, -t * 46)
		for i, p in a.parts do
			p.CFrame = cf * CFrame.new(a.offs[i])
		end
		if a.chain then
			local dir = (cf.LookVector + V(0, -0.4, 0)).Unit
			a.chain.pose(function(s)
				return from.Position + dir * (t * 60 + s)
			end, 0, 1)
		end
		if t < 3 then
			return true
		end
		for _, p in a.parts do
			p:Destroy()
		end
		if a.chain then
			a.chain.destroy()
		end
		return false
	end)
end

local clock = 0
local function step(dt: number)
	clock += dt
	if next(animals) == nil then
		return
	end
	local camera = Workspace.CurrentCamera
	local eye = if camera then camera.CFrame.Position else Vector3.zero
	for _, a in animals do
		a.at = a.at:Lerp(a.root.CFrame, 1 - math.exp(-dt * 3))
		a.hurt = math.max(0, a.hurt - dt * 2.2)
		local goalAngry = if a.isAngry then 1 else 0
		if math.abs(goalAngry - a.angry) > 0.001 then
			a.angry += (goalAngry - a.angry) * (1 - math.exp(-dt * 5))
		else
			a.angry = goalAngry
		end
		local t = clock + a.seed
		local far = (a.at.Position - eye).Magnitude
		if a.kind == "whale" then
			if far > 1600 then
				continue
			end
			local flinch = a.hurt * sin(clock * 40) * 0.12
			local body = a.at
				* CFrame.new(0, sin(t * 0.7) * 2, 0)
				* CFrame.Angles(sin(t * 0.7 + 0.8) * 0.09, 0, sin(t * 0.5) * 0.08 + flinch)
			local b, tail, r, l = a.parts[1], a.parts[2], a.parts[3], a.parts[4]
			if b and tail and r and l then
				b.CFrame = body * CFrame.new(a.offs[1])
				tail.CFrame = body
					* CFrame.new(0, 0, 15.5)
					* CFrame.Angles(sin(t * 1.5) * 0.36, 0, 0)
					* CFrame.new(a.offs[2])
				local flap = sin(t * 1.1) * 0.34
				r.CFrame = body * CFrame.new(6.6, -4, -3) * CFrame.Angles(0, 0, -0.2 + flap) * CFrame.new(a.offs[3])
				l.CFrame = body * CFrame.new(-6.6, -4, -3) * CFrame.Angles(0, 0, 0.2 - flap) * CFrame.new(a.offs[4])
			end
			a.spout -= dt
			if a.spout <= 0 then
				a.spout = 7 + a.seed
				if far < 500 then
					Fx.puff(body * V(0, 9, -6), 7, 8)
				end
			end
		elseif a.chain then
			local head = a.at.Position + V(0, a.angry * 14, 0)
			if (head - a.trail[1]).Magnitude > 6 then
				table.insert(a.trail, 1, head)
				a.trail[60] = nil :: any
			end
			local trail = a.trail
			local lead = (head - trail[1]).Magnitude
			local look = a.at.LookVector
			a.chain.pose(function(s)
				local w = sin(clock * 1.6 + s * 0.03) * 5
				if s >= 0 then
					return head + look * s + V(0, w, 0)
				end
				local back = -s - lead
				if back <= 0 then
					return head - look * -s + V(0, w, 0)
				end
				local k = back / 6
				local i = math.min(#trail - 1, 1 + k // 1)
				return trail[i]:Lerp(trail[i + 1], math.min(1, k % 1)) + V(0, w, 0)
			end, 0, 1)
			local heat = math.max(a.angry, a.hurt)
			local tint = if heat > 0.005
				then Color3.new(1, 1, 1):Lerp(Color3.fromRGB(255, 120, 96), heat)
				else Color3.new(1, 1, 1)
			if tint ~= a.lastTint then
				a.lastTint = tint
				for _, p in a.chain.parts do
					if p:IsA("MeshPart") then
						p.Color = tint
					end
				end
			end
		end
	end
end

function Beasts.near(pos: Vector3, range: number): (Vector3?, string?, Model?)
	local best, kind, model, d = nil :: Vector3?, nil :: string?, nil :: Model?, range
	for m, a in animals do
		local gap = (a.at.Position - pos).Magnitude
		if gap < d then
			best, kind, model, d = a.at.Position, a.kind, m, gap
		end
	end
	return best, kind, model
end

function Beasts.start()
	task.spawn(function()
		local folder = Workspace:WaitForChild("Creatures", 20)
		if not folder then
			return
		end
		folder.ChildAdded:Connect(add)
		folder.ChildRemoved:Connect(remove)
		for _, m in folder:GetChildren() do
			add(m)
		end
	end)
	RunService.RenderStepped:Connect(step)
end

return Beasts
