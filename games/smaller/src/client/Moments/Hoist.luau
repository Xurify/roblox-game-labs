--!strict
-- What you brought is pulled up on threads over a cotton reel, swings to its place, is let down, stands, and starts to
-- shine. It moves the model TownLook.bring made (village.flying), so the town needs to know nothing about it.
--   local h = Hoist.new(root, village, what, k, from, scale, sound)    h:step(dt)    h.t  h.done
local Client = script.Parent.Parent
local Look = require(Client.Look)
local Things = require(Client.Things)
local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles

local Hoist = {}
Hoist.LAND, Hoist.SHINE, Hoist.END = 3.5, 4.2, 5.2
local function soft(u: number): number
	u = math.clamp(u, 0, 1)
	return u * u * u * (u * (u * 6 - 15) + 10)
end

function Hoist.new(root: Instance, village: any, what: string, place: Vector3, sound: (string, any?) -> ())
	local fly = village.flying
	local s0, s1 = fly.s0, fly.s1
	local tall = Things.tall[what] * s1
	local folder = Instance.new("Folder")
	folder.Name = "Hoist"
	folder.Parent = root
	local up = math.min(tall + 11, 31)
	local over = place + v3(0, up, 0)
	local reel = {
		Look.part(folder, "tube", v3(1.5, 2.2, 1.5), cf(), Color3.fromRGB(185, 57, 42), Enum.Material.Fabric),
		Look.part(folder, "tube", v3(2.6, 0.5, 2.6), cf(), Color3.fromRGB(206, 160, 104), Enum.Material.Wood),
		Look.part(folder, "tube", v3(2.6, 0.5, 2.6), cf(), Color3.fromRGB(206, 160, 104), Enum.Material.Wood),
	}
	local threads: { BasePart } = {}
	for i = 1, 4 do
		threads[i] =
			Look.part(folder, "tube", v3(0.12, 1, 0.12), cf(), Color3.fromRGB(236, 222, 194), Enum.Material.Fabric)
	end
	local function thread(i: number, a: Vector3, b: Vector3)
		local d = b - a
		local l = math.max(0.05, d.Magnitude)
		threads[i].Size = v3(l, 0.12, 0.12) -- a tube lies along its x
		threads[i].CFrame = CFrame.lookAt(
			(a + b) / 2,
			b,
			if math.abs(d.Unit.Y) > 0.98 then v3(1, 0, 0) else v3(0, 1, 0)
		) * ang(0, math.pi / 2, 0)
	end
	local glow =
		Look.part(folder, "ball", v3(0.2, 0.2, 0.2), cf(place + v3(-3, tall * 0.7, 0)), Color3.new(1, 1, 1), nil, 1)
	local light = Look.light(glow, Color3.fromRGB(255, 208, 128), 0, 34)
	local dust = Instance.new("ParticleEmitter")
	dust.Texture = "rbxasset://textures/particles/smoke_main.dds"
	dust.Enabled = false
	dust.Lifetime = NumberRange.new(0.9, 1.6)
	dust.Speed = NumberRange.new(4, 9)
	dust.Drag = 3
	dust.SpreadAngle = Vector2.new(180, 8)
	dust.Color = ColorSequence.new(Color3.fromRGB(214, 180, 140))
	dust.Size = NumberSequence.new(1, 3.4)
	dust.Transparency = NumberSequence.new(0.72, 1)
	local ground = Look.part(folder, "box", v3(3, 0.1, 3), cf(place + v3(0, 0.2, 0)), Color3.new(), nil, 1)
	dust.Parent = ground
	local sparks = Instance.new("ParticleEmitter")
	sparks.Texture = "rbxasset://textures/particles/sparkles_main.dds"
	sparks.Enabled = false
	sparks.Lifetime = NumberRange.new(1.4, 2.6)
	sparks.Speed = NumberRange.new(3, 8)
	sparks.Acceleration = v3(0, -1.4, 0)
	sparks.Drag = 1.4
	sparks.SpreadAngle = Vector2.new(180, 180)
	sparks.LightEmission = 1
	sparks.Color = ColorSequence.new(Color3.fromRGB(255, 216, 140))
	sparks.Size = NumberSequence.new({ NumberSequenceKeypoint.new(0, 0.5), NumberSequenceKeypoint.new(1, 0) })
	sparks.Parent = glow
	local self = { t = 0, done = false }
	local landed, shone, creak = false, false, 0
	fly.model:SetAttribute("Hoisted", true)

	function self.step(dt: number, from: CFrame)
		self.t += dt
		local t = self.t
		-- it hangs in the air while the town waits for it
		if village.flying == fly and not shone then
			fly.t = 0
		end
		local a = soft(t / 1.9)
		local b = soft((t - 2) / (Hoist.LAND - 2))
		local high = place + v3(0, 5.5, 0)
		local p = from.Position:Lerp(high, a) + v3(0, math.sin(a * math.pi) * 2.5, 0)
		p = p:Lerp(place, b)
		local swing = math.sin(t * 3.4) * 0.2 * math.clamp(t, 0, 1) * (1 - b)
		local scale = s0 * (s1 / s0) ^ a
		local turn = from.Rotation:Lerp(fly.to.Rotation, soft((t - 0.6) / 2.4))
		local pose = cf(p) * cf(0, tall, 0) * ang(swing * 0.4, 0, swing) * cf(0, -tall, 0) * turn
		if t > Hoist.LAND then -- a small settling when it stands
			local s = t - Hoist.LAND
			pose = cf(place) * ang(math.sin(s * 22) * 0.03 * math.exp(-s * 7), 0, 0) * fly.to.Rotation
		end
		local m = fly.model
		if m.Parent then
			if not shone then
				Things.scale(m, scale)
			end
			m:PivotTo(pose)
		end
		-- reel and threads. After it stands they let go and slip upwards
		local gone = soft((t - Hoist.LAND - 0.25) / 0.7)
		local show = soft(t / 0.5)
		local lift = (1 - show + gone) * 16
		local r = cf(over + v3(0, lift, 0)) * ang(0, 0, math.pi / 2)
		local spin = a * 9 - b * 6
		reel[1].CFrame = r * ang(0, spin, 0) * ang(0, 0, math.pi / 2)
		reel[2].CFrame = r * cf(0, 1.25, 0) * ang(0, spin, 0) * ang(0, 0, math.pi / 2)
		reel[3].CFrame = r * cf(0, -1.25, 0) * ang(0, spin, 0) * ang(0, 0, math.pi / 2)
		local top = Things.tall[what] * scale
		local wide = top * 0.24
		local hub = over + v3(0, lift, 0)
		local slip = v3(0, gone * 10, 0)
		thread(1, hub + v3(-0.5, 0, 0), (pose * cf(-wide, top * 0.8, 0)).Position + slip)
		thread(2, hub + v3(0.5, 0, 0), (pose * cf(wide, top * 0.8, 0)).Position + slip)
		thread(3, hub, v3(hub.X, 41, hub.Z))
		thread(4, hub + v3(0, 0, 0.7), place + v3(-7, 1.6 + gone * 12, 5))
		creak -= dt
		if creak < 0 and t < Hoist.LAND - 0.3 then
			creak = 0.5
			sound("wool", { pitch = 0.8 + 0.1 * math.sin(t * 5), vol = 0.6 })
		end
		if t > Hoist.LAND and not landed then
			landed = true
			sound("land", { pitch = 0.62, vol = 1.6 })
			dust:Emit(16)
		end
		if t > Hoist.SHINE and not shone then
			shone = true
			fly.from, fly.s0, fly.t = fly.to, fly.s1, 0.985 -- now the town may finish: a new house, they jump
			Things.scale(m, s1)
			sparks:Emit(46)
		end
		if shone then
			local s = t - Hoist.SHINE
			light.Brightness = 1.1 * soft(s / 0.5) + 2.6 * soft(s / 0.35) * math.exp(-s * 1.1)
		end
		if t > Hoist.LAND + 1.1 then
			for _, o in { reel, threads } do
				for _, q in o do
					q.Transparency = 1
				end
			end
		end
		self.done = t > Hoist.END
	end
	function self.clear()
		folder:Destroy()
	end
	return self
end

return Hoist
