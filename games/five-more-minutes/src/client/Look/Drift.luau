--!strict
--[[ What you pass on the way down and up: feathers and small clouds. They stand nearly still in the air; you move.
  Drift.prepare()               Drift.step(eye, k, t)      k = 0..1 how much of it is there; 0 = nothing ]]
local Make = require(script.Parent.Make)
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Drift = {}
local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local pi, sin, cos = math.pi, math.sin, math.cos

type Bit = { part: MeshPart, size: Vector3, a: number, r: number, y: number, high: number, fall: number, seed: number }
local bits: { Bit } = {}
local parts: { BasePart } = {}
local places: { CFrame } = {}
local folder = Instance.new("Folder")
folder.Name = "Drift"

function Drift.prepare()
	if #bits > 0 then
		return
	end
	Make.shape("feather", "felt", function(b)
		local rings = {}
		for i = 0, 10 do
			local t = i / 10
			local wide = sin(math.clamp(t * 0.9 + 0.1, 0, 1) * pi) ^ 0.7 * 0.36 + 0.015
			table.insert(rings, Mesh.ring(C(sin(t * 2.2) * 0.22, sin(t * pi) * 0.2, 1 - t * 2), wide * 2, 0.045, 8))
		end
		b:loft(rings, Color3.fromRGB(255, 252, 244))
		b:tube({ V(0, 0, 1.35), V(0.1, 0.12, 0.5), V(0.2, 0.2, -0.3) }, 0.03, 5, Color3.fromRGB(250, 226, 190))
	end, 80, 1.5)
	for i = 1, 46 do
		local cloud = i % 5 == 0
		local p = Make.copy(if cloud then "cloud" else "feather", CFrame.identity, folder)
		if p then
			p.CastShadow = false
			local k = if cloud then 3 + (i * 0.618 % 1) * 6 else 0.7 + (i * 0.38 % 1) * 0.9
			table.insert(bits, {
				part = p,
				size = p.Size * k,
				a = i * 2.4,
				r = if cloud then 34 + (i * 0.27 % 1) * 70 else 5 + (i * 0.618 % 1) * 26,
				y = i * 37.7,
				high = if cloud then 190 else 60,
				fall = if cloud then 0.6 else 2.4,
				seed = i,
			})
			table.insert(parts, p)
			table.insert(places, CFrame.identity)
		end
	end
end

function Drift.step(eye: Vector3, k: number, t: number)
	folder.Parent = if k > 0.01 then workspace else nil
	if k <= 0.01 then
		return
	end
	for i, b in bits do
		-- it has a real place in the air; far above or below you it comes back at the other end
		local rel = (b.y - b.fall * t - eye.Y) % b.high - b.high / 2
		local near = math.min(1, (1 - math.abs(rel) / (b.high / 2)) * 4) * k
		b.part.Size = b.size * math.max(near, 0.02)
		local w = t * 0.5 + b.seed
		places[i] = CFrame.new(
			eye.X + cos(b.a) * b.r + sin(w) * 1.2,
			eye.Y + rel,
			eye.Z + sin(b.a) * b.r + cos(w * 0.8) * 1.2
		) * A(sin(w * 1.3) * 0.7, b.a + sin(w) * 0.6, cos(w * 1.1) * 0.7)
	end
	workspace:BulkMoveTo(parts, places, Enum.BulkMoveMode.FireCFrameChanged)
end

return Drift
