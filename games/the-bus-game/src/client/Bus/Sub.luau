--!strict
--!native
--[[ Sub: what makes a submarine of the bus. A rubber seal swells round every window that is shut, a periscope comes up where the
funnel of the boat was, two screws fold out at the back and two fins at the sides, and light from the waves plays in the cabin.
  local s = Sub.build(skin, model)     yields; only made when a trip dives
  s:seal(n, on)                        window n is tight, or stands open
  s:set(k)                             0 a bus, 1 a submarine
  s:step(dt, speed, steer, wet)        wet = 0 to 1: how far we are under water ]]
local Road = script.Parent.Parent.Road
local Mesh = require(Road.Kit.Mesh)
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Paints = require(script.Parent.Paints)
local Floats = require(script.Parent.Floats)

local Sub = {}
Sub.__index = Sub

local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local sin, clamp, pi = math.sin, math.clamp, math.pi
local C = Paints.colour
local RUBBER = Color3.fromRGB(62, 54, 66)
local GLASS = Color3.fromRGB(170, 226, 226)

type Piece = { part: MeshPart, size: Vector3, offset: Vector3 }
export type Sub = any

local function bounce(t: number): number
	if t <= 0 then
		return 0
	elseif t >= 1 then
		return 1
	end
	local u = t - 1
	return 1 + 2.4 * u * u * u + 1.4 * u * u
end
local function piece(b: any, name: string, folder: Instance, smooth: number?): Piece?
	local part: MeshPart? = b:build({ smooth = smooth or 50, name = name })
	if not part then
		return nil
	end
	part.Transparency = 1
	part.CastShadow = false
	part.Parent = folder
	return { part = part, size = part.Size, offset = part:GetAttribute("Offset") :: Vector3 }
end
local function place(p: Piece?, at: CFrame, k: number, stretch: Vector3?)
	if p then
		local by = (stretch or Vector3.one) * math.max(k, 0.02)
		p.part.Transparency = if k > 0.03 then 0 else 1
		p.part.Size = p.size * by
		p.part.CFrame = at * cf(p.offset * by)
	end
end

function Sub.build(skin: any, model: Model): Sub
	local folder = Instance.new("Folder")
	folder.Name = "Sub"
	folder.Parent = model

	-- the seal of a window: a fat tube round the frame, four clamps
	local ring = Mesh.new()
	local w, h, r = BusPlan.WINDOW_SIZE.X / 2 + 0.1, BusPlan.WINDOW_SIZE.Y / 2 + 0.12, 0.75
	local path = {}
	for corner = 0, 3 do
		local sx = if corner == 0 or corner == 3 then 1 else -1
		local sy = if corner < 2 then 1 else -1
		for i = 0, 4 do
			local a = (corner + i / 4) * pi / 2
			table.insert(path, v3(0, sy * (h - r) + sin(a) * r, sx * (w - r) + math.cos(a) * r))
		end
	end
	table.insert(path, path[1])
	ring:tube(path, 0.21, 10, RUBBER)
	for i = 0, 3 do
		local sz, sy = if i % 2 == 0 then 1 else -1, if i < 2 then 1 else -1
		ring:box(v3(0.42, 0.34, 0.8), 0.1, cf(0, sy * h, sz * w * 0.45), C.coral)
	end
	ring:shade({ low = 0.84, high = 1.05 })
	local template = ring:build({ smooth = 60, name = "Seal" })
	local seals = {}
	for n, win in BusPlan.WINDOWS do
		if template then
			local p = template:Clone()
			p.CastShadow, p.Transparency = false, 1
			p.Parent = folder
			seals[n] = {
				piece = { part = p, size = p.Size, offset = template:GetAttribute("Offset") :: Vector3 },
				at = cf(win.at.Position.X * 1.012, win.at.Position.Y, win.at.Position.Z),
				k = 0,
				tight = true,
			}
		end
	end

	-- the periscope: a cream tube with a coral head that looks round
	local tube = Mesh.new()
	tube:lathe({ v2(0.95, 0), v2(0.95, 0.3), v2(0.62, 0.42), v2(0.54, 0.6), v2(0.54, 4.2) }, 20, nil, C.cream)
	tube:lathe({ v2(0.66, 1.9), v2(0.66, 2.3) }, 20, nil, C.teal)
	tube:shade({ low = 0.84, high = 1.04 })
	local head = Mesh.new()
	head:lathe({ v2(0.54, -0.2), v2(0.7, 0), v2(0.7, 0.7), v2(0.5, 1.12), v2(0, 1.24) }, 20, nil, C.coral)
	head:lathe(
		{ v2(0.44, 0), v2(0.5, 0.95), v2(0.66, 1), v2(0.66, 1.3), v2(0.5, 1.3) },
		18,
		cf(0, 0.42, 0) * ang(-pi / 2, 0, 0),
		C.coral
	)
	head:shade({ low = 0.84, high = 1.04 })
	local eye = Mesh.new()
	eye:blob(v3(0.98, 0.98, 0.4), 2, cf(0, 0.42, -1.16), GLASS)

	-- a screw with three round blades in a ring
	local screw = Mesh.new()
	screw:blob(v3(0.62, 0.62, 1.1), 2, nil, C.coral)
	for i = 0, 2 do
		screw:blob(v3(0.62, 1.5, 0.16), 2, ang(0, 0, i * pi * 2 / 3) * cf(0, 0.86, 0) * ang(0, 0.62, 0), C.cream)
	end
	local guard = Mesh.new()
	local hoop = {}
	for i = 0, 24 do
		local a = i / 24 * pi * 2
		hoop[i + 1] = v3(math.cos(a) * 1.82, sin(a) * 1.82, 0)
	end
	guard:tube(hoop, 0.2, 8, C.teal)
	guard:box(v3(3.5, 0.24, 0.3), 0.08, cf(0, 0, -0.55), C.teal)
	guard:shade({ low = 0.84, high = 1.04 })

	local fin = Mesh.new()
	fin:extrude(
		{ v2(-1.7, 0), v2(1.9, 0), v2(1.5, 1.5), v2(0.8, 2.5), v2(-0.1, 2.7), v2(-0.9, 1.9) },
		0.36,
		0.12,
		nil,
		C.coral
	)
	fin:shade({ low = 0.86, high = 1.04 })

	local lights = {}
	for i = 1, 4 do
		local p = Instance.new("Part")
		p.Name = "Ripple"
		p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = true, false, false, false, false
		p.Transparency, p.Size = 1, Vector3.one * 0.2
		p.CFrame = cf(if i % 2 == 0 then 6.4 else -6.4, 8.6, if i < 3 then -9 else 9)
		p.Parent = folder
		local l = Instance.new("PointLight")
		l.Color = Color3.fromRGB(120, 236, 224)
		l.Range, l.Brightness, l.Shadows = 13, 0, false
		l.Parent = p
		lights[i] = l
	end
	local x = Floats.FUNNEL.X
	return setmetatable({
		folder = folder,
		seals = seals,
		tube = piece(tube, "Periscope", folder),
		head = piece(head, "PeriscopeHead", folder),
		eye = piece(eye, "PeriscopeEye", folder),
		screws = { piece(screw, "Screw", folder), piece(screw, "Screw", folder) },
		guards = { piece(guard, "Guard", folder), piece(guard, "Guard", folder) },
		fins = { piece(fin, "Fin", folder), piece(fin, "Fin", folder) },
		lights = lights,
		mast = cf(x, skin:roof(x) - 0.2, Floats.FUNNEL.Z),
		k = 0,
		time = 0,
		spin = 0,
		look = 0,
		armed = false,
	}, Sub)
end

function Sub.arm(self: Sub, on: boolean)
	self.armed = on
end
function Sub.seal(self: Sub, n: number, on: boolean)
	local s = self.seals[n]
	if s then
		s.tight = on
	end
end
function Sub.set(self: Sub, k: number)
	self.k = clamp(k, 0, 1)
end

function Sub.step(self: Sub, dt: number, speed: number, steer: number, wet: number)
	self.time += dt
	local t, k = self.time, self.k
	local any = false
	for _, s in self.seals do
		local want = if s.tight and (self.armed or k > 0.05) then 1 else 0
		if s.k ~= want then
			s.k += clamp(want - s.k, -dt * 3, dt * 2.6)
			any = true
			-- it swells: flat against the wall at first, then fat
			local fat = bounce(s.k)
			place(
				s.piece,
				s.at,
				if s.k > 0 then 1 else 0,
				v3(math.max(0.05, fat), 0.97 + 0.03 * fat, 0.97 + 0.03 * fat)
			)
		end
	end
	if k <= 0 and self.was == 0 and not any then
		return
	end
	self.was = k
	self.look += (sin(t * 0.37) * 0.9 - steer * 0.6 - self.look) * (1 - math.exp(-dt * 1.5))
	self.spin += dt * (2 + speed * 0.42)
	local up = bounce((k - 0.5) / 0.4)
	place(self.tube, self.mast * cf(0, -4.2 * (1 - up), 0), if up > 0 then 1 else 0)
	local top = self.mast * cf(0, -4.2 * (1 - up) + 4.2, 0) * ang(0, self.look, 0)
	place(self.head, top, if up > 0 then 1 else 0)
	place(self.eye, top, if up > 0 then 1 else 0)
	local out = bounce((k - 0.2) / 0.35)
	for i = 1, 2 do
		local side = if i == 1 then -1 else 1
		local at = cf(side * 5.4, 0.9, 25.2 + out * 1.9)
		place(self.guards[i], at, out)
		place(self.screws[i], at * ang(0, 0, self.spin * side), out)
		-- the fins tilt with the bus: down while it dives, up while it climbs
		local tilt = sin(t * 0.7 + i) * 0.05 + (1 - k) * 0.5
		place(
			self.fins[i],
			cf(side * 8.9, 2.1, 19.2) * ang(tilt, 0, 0) * ang(0, 0, -side * pi / 2 * out) * ang(0, pi / 2, 0),
			math.min(1, out * 1.2)
		)
	end
	for i, l in self.lights do
		local wave = 0.5 + 0.5 * math.noise(t * 1.3, i * 3.7) + 0.28 * math.noise(t * 3.1, i * 9.1)
		l.Brightness = wet * wave * 0.55
	end
end

return Sub
