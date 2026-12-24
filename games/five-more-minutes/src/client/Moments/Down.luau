--!strict
--[[ Down feathers that burst out of the cloth when the last of it goes through your hands. They live in the frame of whatever they
are given, so they fly up with you.
  Down.build()  (yields)     Down.burst(n)     Down.step(dt, at)     at = the middle they fly around ]]
local Mesh = require(script.Parent.Parent.Kit.Mesh)

local Down = {}
type One = { part: MeshPart, p: Vector3, v: Vector3, turn: Vector3, a: Vector3, age: number, long: number }
local list: { One } = {}
local template: MeshPart? = nil
local rng = Random.new(5)

function Down.build()
	if template then
		return
	end
	local b = Mesh.new()
	local white, warm = Color3.fromRGB(255, 252, 244), Color3.fromRGB(226, 214, 204)
	-- the quill, bent, with soft barbs on both sides
	local quill = {}
	for i = 0, 8 do
		local t = i / 8
		quill[i + 1] = Vector3.new(0, 0.34 * math.sin(t * 2.6), (t - 0.5) * 2.4)
	end
	b:tube(quill, function(t: number): number
		return 0.035 * (1.2 - t)
	end, 5, warm)
	for i = 1, 30 do
		local t = 0.14 + 0.86 * i / 30
		local wide = 0.62 * math.sin(math.min(1, t * 1.05) * math.pi) ^ 0.6 + 0.08
		local from = Vector3.new(0, 0.34 * math.sin(t * 2.6), (t - 0.5) * 2.4)
		for _, s in { -1, 1 } do
			local barb = {}
			for k = 0, 3 do
				local u = k / 3
				barb[k + 1] = from + Vector3.new(s * wide * u, 0.16 * u * u + 0.05 * math.sin(i * 2.4 + s) * u, 0.3 * u)
			end
			b:tube(barb, function(u: number): number
				return 0.048 * (1.15 - u)
			end, 4, white)
		end
	end
	local p = b:build({ smooth = 80, name = "Down" })
	if p then
		p.CastShadow = false
		template = p
	end
end

function Down.burst(n: number)
	local t = template
	if not t then
		return
	end
	for _ = 1, n do
		local a, out = rng:NextNumber(0, 2 * math.pi), rng:NextNumber(5, 26)
		local part = t:Clone()
		part.Size *= rng:NextNumber(0.6, 1.5)
		table.insert(list, {
			part = part,
			p = Vector3.new(math.cos(a), rng:NextNumber(-1, 1), math.sin(a)) * rng:NextNumber(0.5, 2),
			v = Vector3.new(math.cos(a) * out, rng:NextNumber(-8, 9), math.sin(a) * out),
			turn = Vector3.new(rng:NextNumber(-3, 3), rng:NextNumber(-3, 3), rng:NextNumber(-3, 3)),
			a = Vector3.new(rng:NextNumber(0, 6), rng:NextNumber(0, 6), rng:NextNumber(0, 6)),
			age = 0,
			long = rng:NextNumber(1.3, 2.1),
		})
	end
end

function Down.step(dt: number, at: Vector3)
	for i = #list, 1, -1 do
		local f = list[i]
		f.age += dt
		if f.age > f.long then
			f.part:Destroy()
			table.remove(list, i)
			continue
		end
		f.v *= math.exp(-dt * 1.1)
		f.p += f.v * dt
		f.a += f.turn * dt
		local sway = Vector3.new(math.sin(f.age * 4 + f.a.X), 0, math.cos(f.age * 3.4 + f.a.Z)) * 0.5
		f.part.CFrame = CFrame.new(at + f.p + sway) * CFrame.Angles(f.a.X, f.a.Y, f.a.Z)
		f.part.Transparency = math.clamp((f.age / f.long - 0.7) / 0.3, 0, 1)
		if not f.part.Parent then
			f.part.Parent = workspace
		end
	end
end

return Down
