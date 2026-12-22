--!strict
-- Keys: the brass wind-up keys that hold the clock. They hover, turn and shed sparkles; winding one spins it hard.
local Kit = script.Parent.Parent.Kit
local Dress = require(Kit.Dress)
local Mesh = require(Kit.Mesh)
local Alive = require(script.Parent.Alive)

local Keys = {}
local V3, V2, CF, ANG, RGB = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles, Color3.fromRGB

-- id -> where it stands (floor position)
Keys.at = {} :: { [string]: Vector3 }
-- set while the local player winds: id of the key and how far along (0..1)
Keys.winding = nil :: string?

local template: MeshPart? = nil
local function sculpt(): MeshPart?
	if template then
		return template
	end
	local gold, deep, pale = RGB(246, 188, 84), RGB(206, 136, 58), RGB(255, 224, 150)
	local b = Mesh.new()
	b:lathe({
		V2(0.3, 0),
		V2(0.36, 0.1),
		V2(0.36, 2.2),
		V2(0.58, 2.35),
		V2(0.62, 2.55),
		V2(0.4, 2.75),
		V2(0.36, 3),
	}, 14, nil, { deep, gold, gold, pale, pale, deep, gold })
	b:box(V3(0.95, 0.42, 0.3), 0.08, CF(0.55, 0.45, 0), gold)
	b:box(V3(0.7, 0.36, 0.3), 0.08, CF(0.44, 1.1, 0), gold)
	-- the bow: two fat loops like a butterfly
	for _, s in { -1, 1 } do
		local ring = {}
		for i = 0, 12 do
			local a = i / 12 * math.pi * 2
			table.insert(ring, V3(s * (0.86 - math.cos(a) * 0.72), 3.5 + math.sin(a) * 0.74 + s * 0, 0))
		end
		b:tube(ring, 0.27, 8, gold)
	end
	b:blob(V3(0.7, 0.7, 0.62), 2, CF(0, 3.5, 0), pale)
	b:shade({ low = 0.86, high = 1.1, under = 0.12 })
	template = b:build({ smooth = 60, material = Enum.Material.SmoothPlastic, reflectance = 0.08, name = "WindKey" })
	return template
end

function Keys.start()
	Dress.on("PP_Key", function(inst, keep)
		local model = inst :: Model
		Dress.hide(model)
		local id = tostring(model:GetAttribute("KeyId"))
		local t = sculpt()
		if not t or not model.Parent then
			return
		end
		local base = model:GetPivot().Position
		local home = CF(base - V3(0, 2.5, 0))
		Keys.at[id] = home.Position
		local p = Mesh.place(t, home, model, 0.92)
		p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
		local light = Instance.new("PointLight")
		light.Color = RGB(255, 204, 116)
		light.Range = 12
		light.Brightness = 1.6
		light.Shadows = false
		light.Parent = p
		local glint = Instance.new("ParticleEmitter")
		glint.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		glint.Color = ColorSequence.new(RGB(255, 226, 150))
		glint.LightEmission = 0.9
		glint.Rate = 7
		glint.Lifetime = NumberRange.new(0.7, 1.5)
		glint.Speed = NumberRange.new(0.6, 1.8)
		glint.SpreadAngle = Vector2.new(180, 180)
		glint.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0),
			NumberSequenceKeypoint.new(0.4, 0.5),
			NumberSequenceKeypoint.new(1, 0),
		})
		glint.Parent = p
		local spin, rate = math.random() * 6, 1.1
		local offset = p:GetAttribute("Offset") :: Vector3
		local stop = Alive.add(home.Position, 260, function(time, dt)
			local want = if Keys.winding == id then 9 else 1.1
			rate += (want - rate) * math.min(1, dt * 5)
			spin += dt * rate
			local bob = math.sin(time * 1.7 + home.X) * 0.25 + 0.75
			p.CFrame = home * CF(0, bob, 0) * ANG(0, spin, 0) * ANG(0, 0, 0.1) * CF(offset * 0.92)
		end)
		keep(function()
			stop()
			Keys.at[id] = nil
			p:Destroy()
		end)
	end)
end

return Keys
