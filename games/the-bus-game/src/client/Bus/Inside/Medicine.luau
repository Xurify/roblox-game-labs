--!strict
--[[ Medicine: the box on the post behind row 4, on the side of the door, as far from the blankets as it gets (Sim/Ail). Oak, a slanted
lid, a heart on its front, and beside the bottle hangs a spoon.   Medicine.build(model) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(script.Parent.Parent.Parent.Kit.Mesh)
local Art = require(script.Parent.Art)

local Medicine = {}
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local C = Art.colour

function Medicine.build(model: Model): Model
	local group = Instance.new("Model")
	group.Name = "MedicineBox"
	group.Parent = model
	local at = BusPlan.MEDICINE -- looks into the aisle, so -Z is its front
	local b = Mesh.new()
	-- narrower than the post, so that no window loses anything
	b:box(v3(1.2, 1.05, 0.5), 0.05, at * cf(0, 0, -0.2), C.oak)
	b:box(v3(1.34, 0.12, 0.68), 0.04, at * cf(0, 0.6, -0.24) * ang(-0.16, 0, 0), C.honey)
	b:box(v3(0.98, 0.82, 0.06), 0.03, at * cf(0, -0.02, -0.46), C.cream)
	-- the heart: two round halves and a point
	for side = -1, 1, 2 do
		b:blob(v3(0.29, 0.29, 0.07), 2, at * cf(side * 0.115, 0.08, -0.5), C.coral)
	end
	b:box(v3(0.28, 0.28, 0.06), 0.03, at * cf(0, -0.04, -0.5) * ang(0, 0, math.pi / 4), C.coral)
	b:blob(Vector3.one * 0.1, 1, at * cf(0.4, -0.02, -0.52), C.brass)
	-- the spoon on its nail
	b:blob(v3(0.17, 0.24, 0.07), 2, at * cf(-0.5, -0.92, -0.14), C.brass)
	b:tube({ (at * cf(-0.5, -0.8, -0.14)).Position, (at * cf(-0.5, -0.5, -0.14)).Position }, 0.03, 6, C.brass)
	-- a bottle that is too tall for the lid stands on top
	b:lathe({
		v2(0, 0),
		v2(0.15, 0),
		v2(0.17, 0.04),
		v2(0.17, 0.28),
		v2(0.07, 0.38),
		v2(0.07, 0.48),
		v2(0, 0.48),
	}, 16, at * cf(0.3, 0.66, -0.2), C.teal)
	b:shade({ low = 0.86, high = 1.05, under = 0.2, grain = 0.06 })
	Art.set(b, group, "MedicineBox", { smooth = 40 })
	return group
end

return Medicine
