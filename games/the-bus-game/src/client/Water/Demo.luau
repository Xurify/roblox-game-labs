--!strict
-- Shows the bus from outside and what the water does with it: bash scripts/demo.sh Water 120
local Lighting = game:GetService("Lighting")
local Demo = {}

local v3, cf = Vector3.new, CFrame.new
local function ground(parent: Instance)
	local function slab(size: Vector3, at: Vector3, color: Color3, material: Enum.Material)
		local p = Instance.new("Part")
		p.Anchored, p.CanCollide = true, false
		p.Size, p.CFrame, p.Color, p.Material = size, cf(at), color, material
		p.Parent = parent
	end
	slab(v3(600, 1, 600), v3(0, -2.2, 0), Color3.fromRGB(122, 146, 82), Enum.Material.Grass)
	slab(v3(26, 1, 600), v3(0, -2, 0), Color3.fromRGB(96, 92, 104), Enum.Material.Cobblestone)
	for _, x in { -14, 14 } do
		slab(v3(2, 1.3, 600), v3(x, -2, 0), Color3.fromRGB(176, 164, 150), Enum.Material.Concrete)
	end
end

function Demo.play(kit: any)
	ground(kit.parent)
	local bus = kit.bus
	local function shot(name: string, from: Vector3, to: Vector3, wait: number?)
		kit.look(from, to)
		task.wait(wait or 0.4)
		kit.shot(name)
	end
	Lighting.ClockTime = 17.3
	task.wait(1)
	shot("1-front", v3(17, 4, -41), v3(2.5, 5, -14))
	shot("2-side", v3(39, 6, 0), v3(0, 5.2, 0))
	shot("3-face", v3(0, 3.6, -42), v3(0, 5.6, -20))
	shot("4-back", v3(-17, 6, 43), v3(-1.5, 5.4, 12))
	bus:setDoor(true)
	bus:window(8, 1)
	bus:window(9, 1)
	shot("5-door", v3(23, 3.4, -24), v3(6, 4, -10), 1.2)
	shot("6-inside", v3(0, 6, 19), v3(0, 5.5, -16))
	shot("7-wheel", v3(-5.2, 5.9, -16.6), v3(-3, 5.6, -30))
end

return Demo
