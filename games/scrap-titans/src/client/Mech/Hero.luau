--!strict
-- What only your own machine gets: jets that burn harder the faster you go, and a warm key light
-- riding with the camera so its back never sinks into the sunset shadow.
local RunService = game:GetService("RunService")

local CameraDrive = require(script.Parent.Parent.CameraDrive)
local Rig = require(script.Parent.Rig)

local Hero = {}
local SMOKE = "rbxasset://textures/particles/smoke_main.dds"

local function point(parent: Instance): Part
	local p = Instance.new("Part")
	p.Size = Vector3.one * 0.2
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Parent = parent
	return p
end

function Hero.start()
	local bin = Instance.new("Folder")
	bin.Name = "HeroLight"
	bin.Parent = workspace
	local key = point(bin)
	local lamp = Instance.new("PointLight")
	lamp.Color = Color3.fromRGB(255, 226, 196)
	lamp.Range = 26
	lamp.Brightness = 0
	lamp.Parent = key

	local jets: { { part: Part, flame: ParticleEmitter, light: PointLight } } = {}
	for i = 1, 2 do
		local p = point(bin)
		local e = Instance.new("ParticleEmitter")
		e.Texture = SMOKE
		e.LightEmission = 0.7
		e.LightInfluence = 0
		e.EmissionDirection = Enum.NormalId.Back
		e.Lifetime = NumberRange.new(0.1, 0.2)
		e.Speed = NumberRange.new(9, 14)
		e.SpreadAngle = Vector2.new(5, 5)
		e.Size = NumberSequence.new(1, 0.1)
		e.Transparency = NumberSequence.new(0.15, 1)
		e.Color = ColorSequence.new(Color3.fromRGB(255, 236, 170), Color3.fromRGB(255, 104, 30))
		e.Rate = 0
		e.Parent = p
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(255, 140, 60)
		l.Range = 9
		l.Brightness = 0
		l.Parent = p
		jets[i] = { part = p, flame = e, light = l }
	end

	local lastRig: Rig.Rig? = nil
	local rigJets: { Rig.Shell } = {}
	local active = false
	local lastPush = -1

	RunService.RenderStepped:Connect(function()
		local m = CameraDrive.myMech()
		local id = if m then m:GetAttribute("Id") else nil
		local rig = if type(id) == "number" then Rig.get(id) else nil
		if not rig or not rig.root.Parent then
			if active then
				active = false
				lastRig = nil
				lastPush = -1
				table.clear(rigJets)
				lamp.Brightness = 0
				for _, j in jets do
					j.flame.Rate = 0
					j.light.Brightness = 0
				end
			end
			return
		end
		if rig ~= lastRig then
			lastRig = rig
			lastPush = -1
			table.clear(rigJets)
			for _, s in rig.shells do
				if s.piece.name == "jet" then
					table.insert(rigJets, s)
					if #rigJets >= 2 then
						break
					end
				end
			end
		end
		local cam = workspace.CurrentCamera
		if cam then
			local to = cam.CFrame.Position - rig.pos
			key.CFrame = CFrame.new(rig.pos + to.Unit * 12 + Vector3.new(0, 7, 0))
			if not active then
				lamp.Brightness = 0.55
			end
		end
		active = true
		local n = 0
		local push = math.clamp(rig.vel.Magnitude / 26, 0, 2.2)
		local pushChanged = math.abs(push - lastPush) > 0.03
		if pushChanged then
			lastPush = push
		end
		local flameSize = if pushChanged then NumberSequence.new(0.6 + push * 0.4, 0.1) else nil
		for _, s in rigJets do
			if not s.free and n < 2 then
				n += 1
				local j = jets[n]
				j.part.CFrame = s.mesh.CFrame * CFrame.Angles(0.42 + 0.5, 0, 0)
				if pushChanged then
					j.flame.Rate = 26 + push * 46
					j.flame.Size = flameSize :: NumberSequence
					j.light.Brightness = 0.12 + push * 0.22
				end
			end
		end
		for i = n + 1, 2 do
			if jets[i].flame.Rate ~= 0 then
				jets[i].flame.Rate = 0
				jets[i].light.Brightness = 0
			end
		end
	end)
end

return Hero
