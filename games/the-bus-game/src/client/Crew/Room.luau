--!strict
--[[ Room: walls, floor and ceiling around the inside of the bus, only for the demo of this part, so that it can be judged before
the real shell (Bus/Shell, by WATER) has the new width. Not used in the game. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Carve = require(client.Road.Kit.Carve)
local Art = require(client.Bus.Inside.Art)

local Room = {}
local v3, cf = Vector3.new, CFrame.new
local C = Art.colour

function Room.new(parent: Instance): Model
	local m = Instance.new("Model")
	m.Name = "Room"
	local b, w, p = Mesh.new(), Mesh.new(), Mesh.new()
	for i = 0, 20 do
		b:box(v3(0.84, 0.3, 48), 0.03, cf(-8.6 + i * 0.86, -0.16, 0), C.oak:Lerp(C.honey, (i * 7 % 5) * 0.12))
	end
	for i = 0, 24 do
		w:box(v3(17.4, 0.24, 1.9), 0.05, cf(0, 12.55, -23 + i * 1.92), C.cream:Lerp(C.honey, 0.12 + (i % 3) * 0.05))
	end
	for _, z in { -12, -5.75, 0.75, 7.25, 13.75, 20.4 } do
		w:box(v3(17.4, 0.4, 0.6), 0.1, cf(0, 12.25, z), C.oak)
	end
	for s = -1, 1, 2 do
		for i = 0, 40 do
			local z = -23.4 + i * 1.17
			if s < 0 or math.abs(z + 16) > 2.9 then
				p:box(v3(0.4, 4.3, 1.12), 0.06, cf(s * 8.82, 2.1, z), C.oak:Lerp(C.honey, (i * 5 % 4) * 0.1))
				w:box(v3(0.4, 3.5, 1.16), 0.02, cf(s * 8.82, 10.8, z), C.cream)
			end
		end
		for _, z in { -21, -12.6, -5.75, 0.75, 7.25, 13.75, 21.4 } do
			local wide = if z == -12.6 then 1.6 elseif math.abs(z) > 20 then 4.6 else 1.5
			w:box(v3(0.4, 5, wide), 0.02, cf(s * 8.82, 6.7, z), C.cream)
			p:box(v3(0.5, 12.4, 0.5), 0.1, cf(s * 8.75, 6.2, z), C.oak)
		end
		for _, z in BusPlan.ROW_Z do
			local path = {}
			for i, q in Carve.rounded(-2.5, 2.5, -2.3, 2.3, 0.6, 5) do
				path[i] = {
					p = v3(s * 8.6, 6.7 + q.Y, z + q.X),
					u = v3(0, math.sign(q.Y) * 0.7, math.sign(q.X) * 0.7),
					v = v3(-s, 0, 0),
				}
			end
			Carve.sweep(p, path, Carve.bar(-0.1, 0.3, -0.3, 0.12, 0.08), C.oak, true)
		end
	end
	p:box(v3(17.4, 2.9, 0.4), 0.05, cf(0, 1.45, -23.8), C.oak)
	w:box(v3(17.4, 2.8, 0.4), 0.05, cf(0, 11, -23.8), C.cream)
	for _, x in { -8.4, 8.4 } do
		p:box(v3(0.7, 8, 0.6), 0.1, cf(x, 6, -23.8), C.oak)
	end
	for i = 0, 14 do
		p:box(v3(1.14, 12.4, 0.4), 0.06, cf(-8.1 + i * 1.157, 6.2, 24), C.oak:Lerp(C.honey, (i * 5 % 4) * 0.12))
	end
	b:shade({ low = 0.95, high = 1, grain = 0.08 })
	w:shade({ low = 0.9, high = 1.04, under = 0.12, grain = 0.05 })
	p:shade({ low = 0.62, high = 1.05, under = 0.2, grain = 0.08 })
	Art.set(b, m, "Floor", { smooth = 20, material = Enum.Material.Wood })
	Art.set(w, m, "Upper", { smooth = 20 })
	Art.set(p, m, "Lower", { smooth = 30, material = Enum.Material.Wood })
	m.Parent = parent
	return m
end

return Room
