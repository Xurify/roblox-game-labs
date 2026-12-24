--!strict
-- The brass wind-up key with two rings: in the back of every doll, and in the locks of the gate.
--   Key.build() -> MeshPart?      call it inside Mesh.all
local Mesh = require(script.Parent.Mesh)
local v2, v3 = Vector2.new, Vector3.new
local BRASS = Color3.fromRGB(226, 172, 70)
local Key = {}

-- The wind-up key, as big as its back. Turns about its own z, which points out of the back.
function Key.build(): MeshPart?
	local b = Mesh.new()
	local along = CFrame.Angles(math.pi / 2, 0, 0)
	b:lathe({
		v2(0.17, -0.12),
		v2(0.17, 0),
		v2(0.09, 0.06),
		v2(0.075, 0.42),
		v2(0.13, 0.46),
		v2(0.13, 0.56),
		v2(0.0005, 0.6),
	}, 14, along, BRASS)
	for side = -1, 1, 2 do
		local ring = {}
		for i = 0, 22 do
			local a = i / 22 * 2 * math.pi
			table.insert(ring, v3(side * 0.5 + math.cos(a) * 0.4, math.sin(a) * 0.33, 0.52))
		end
		b:tube(ring, 0.105, 8, BRASS)
	end
	b:shade({ low = 0.86, high = 1.1, grain = 0.03, under = 0.25 })
	return b:build({ smooth = 60, material = Enum.Material.Metal, reflectance = 0.12, name = "Key" })
end

return Key
