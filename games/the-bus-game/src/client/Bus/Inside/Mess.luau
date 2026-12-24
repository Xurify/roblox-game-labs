--!strict
--[[ Mess: what got spilt on the floor. A shiny brown puddle with drops round it, and small paws that walked through it.
Mess.new(model), then add(id, at), wipe(id), step(dt). It runs out quickly and gets smaller under the mop. ]]
local client = script.Parent.Parent.Parent
local Mesh = require(client.Kit.Mesh)

local Mess = {}
Mess.__index = Mess
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi = math.sin, math.cos, math.pi

type Pool = { part: MeshPart, size: Vector3, at: CFrame, k: number, gone: boolean }
export type Mess = typeof(setmetatable(
	{} :: { model: Model, pools: { [number]: Pool }, wiped: { [number]: boolean } },
	Mess
))

local WET, EDGE = Color3.fromRGB(88, 45, 23), Color3.fromRGB(126, 72, 40)
local made: MeshPart?
local tried, ready = false, false
local function flat(
	b: Mesh.Builder,
	x: number,
	z: number,
	rx: number,
	rz: number,
	turn: number,
	wild: number,
	n: number
)
	local out = {}
	for i = 0, n - 1 do
		local a = i / n * 2 * pi
		local r = 1 + wild * (sin(a * 3 + 0.7) * 0.6 + sin(a * 5 + 2) * 0.45 + sin(a * 2 - 1) * 0.35)
		out[i + 1] = v2(cos(a) * rx * r, sin(a) * rz * r)
	end
	local lie = cf(x, 0, z) * ang(0, turn, 0) * ang(-pi / 2, 0, 0)
	b:extrude(out, 0.05, 0.045, lie * cf(0, 0, 0.012), EDGE)
	if n > 12 then
		-- the deep middle
		for i, p in out do
			out[i] = p * 0.86
		end
		b:extrude(out, 0.05, 0.04, lie * cf(0, 0, 0.026), WET)
	end
end
local function puddle(): MeshPart?
	if tried then
		-- two mugs tip over in the same moment, and the piece is still being made
		for _ = 1, 600 do
			if ready then
				break
			end
			task.wait()
		end
		return made
	end
	tried = true
	local b = Mesh.new()
	flat(b, 0, 0, 1.1, 0.8, 0.3, 0.17, 40)
	flat(b, 1.22, -0.42, 0.17, 0.13, 0.4, 0.05, 12)
	flat(b, 1.02, 0.5, 0.1, 0.1, 0, 0, 10)
	flat(b, -1.12, -0.5, 0.13, 0.1, 0.8, 0.05, 12)
	-- somebody small went on toward the back
	for i, p in { v3(-0.3, 0, 1.12), v3(0.26, 0, 1.62), v3(-0.2, 0, 2.1), v3(0.34, 0, 2.56) } do
		local k = 1 - i * 0.12
		flat(b, p.X, p.Z, 0.15 * k, 0.12 * k, 0, 0.04, 12)
		for t = -1, 1 do
			flat(b, p.X + t * 0.13 * k, p.Z + (0.21 - math.abs(t) * 0.05) * k, 0.055 * k, 0.07 * k, 0, 0, 8)
		end
	end
	made = b:build({ smooth = 60, name = "Mess", reflectance = 0.04 })
	ready = true
	return made
end

function Mess.new(model: Model): Mess
	return setmetatable({ model = model, pools = {}, wiped = {} }, Mess)
end
function Mess.add(self: Mess, id: number, at: Vector3)
	local old = self.pools[id]
	if old then
		-- a new trip counts from 1 again
		old.part:Destroy()
		self.pools[id] = nil
	end
	self.wiped[id] = nil
	task.spawn(function()
		local t = puddle()
		if not t or self.pools[id] or not self.model.Parent then
			return
		end
		if self.wiped[id] then
			return
		end
		local part = t:Clone()
		part.CastShadow = false
		part.Parent = self.model
		-- on the runner or on the boards. Every one lies differently, and its footmarks always stay in the aisle
		local turn = (id * 2.4) % 0.9 - 0.45 + (if at.Z > 8 then pi else 0)
		local home = cf(at.X, if math.abs(at.X) < 3.5 then 0.115 else 0.03, at.Z) * ang(0, turn, 0) * t.CFrame
		self.pools[id] = { part = part, size = t.Size, at = home, k = 0.05, gone = false }
	end)
end
function Mess.wipe(self: Mess, id: number?)
	if not id then
		for n in self.pools do
			self:wipe(n)
		end
		return
	end
	local p = self.pools[id]
	self.wiped[id] = true
	if p then
		p.gone = true
	end
end
function Mess.step(self: Mess, dt: number)
	for id, p in self.pools do
		local want = if p.gone then 0 else 1
		if p.k ~= want then
			p.k = if p.gone then math.max(p.k - dt * 3, 0) else math.min(p.k + dt * 2.6, 1)
			if p.gone and p.k <= 0 then
				p.part:Destroy()
				self.pools[id] = nil
				continue
			end
			local k = 1 - (1 - p.k) ^ 3
			p.part.Size = p.size * v3(0.1 + 0.9 * k, 1, 0.1 + 0.9 * k)
			p.part.CFrame = p.at
			p.part.Transparency = if p.gone then 1 - k else 0
		end
	end
end
return Mess
