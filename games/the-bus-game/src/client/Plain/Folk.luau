--!strict
--[[ Stand-in for src/client/Folk: a round body, two eyes, ears and a cap, in the right size (a kid 2.6 high). The same words as
the real one, docs/contract.md, "2 KIDS AND ALIENS". ]]
local Town = require(game:GetService("ReplicatedStorage").Shared.Town)
local Make = require(script.Parent.Make)

local Folk = {}
Folk.__index = Folk
Folk.PLAN = 2

local cf, v3 = CFrame.new, Vector3.new
-- colour, then ears: { x, y, wide, high }
local LOOKS: { [string]: { any } } = {
	hare = { "C08A5E", { 0.3, 2.55, 0.26, 1.1 } },
	fox = { "E8DDBF", { 0.35, 2.4, 0.12, 0.7 } },
	hedgehog = { "8A6B52", { 0.5, 1.9, 0.36, 0.36 } },
	duckling = { "F2CC4C", { 0, 2.35, 0.2, 0.3 } },
	cat = { "E9B777", { 0.42, 2.4, 0.3, 0.4 } },
	mouse = { "BDB4B6", { 0.62, 2.3, 0.6, 0.7 } },
	owl = { "9A90AE", { 0.42, 2.4, 0.2, 0.36 } },
	cow = { "B9794F", { 0.75, 2.05, 0.5, 0.24 } },
	frog = { "93BF6E", { 0.36, 2.45, 0.42, 0.42 } },
	goldfish = { "F2914A", { 0.7, 1.95, 0.4, 0.3 } },
	pufferfish = { "EBC66C", { 0.7, 1.9, 0.3, 0.3 } },
	seahorse = { "B79BDC", { 0, 2.6, 0.3, 0.4 } },
	shark = { "A497C6", { 0, 2.7, 0.2, 0.6 } },
	alien = { "7FC96B", { 0, 2.3, 0.14, 0.6 } },
	mole = { "5F5160", { 0.55, 1.8, 0.3, 0.3 } },
	tortoise = { "7E9A5B", { 0, 0.9, 2, 1.4 } },
	hound = { "A97C50", { 0.75, 1.6, 0.3, 0.9 } },
	hitchhiker = { "3A3648", { 0.4, 2.4, 0.16, 0.8 } },
	heron = { "8F96A3", { 0, 2.5, 0.1, 0.9 } },
	trainee = { "E8B04A", { 0.4, 2.3, 0.3, 0.8 } },
	tapper = { "4C5A68", { 0.5, 2.1, 0.3, 0.3 } },
}

export type Folk = any

local function body(self: Folk, kind: string, look: number, home: string?)
	for _, p in self.parts do
		p.part:Destroy()
	end
	self.parts, self.water, self.airbowl = {}, nil, nil
	self.kind = kind
	local L = LOOKS[kind] or { "B9A7D6", { 0.4, 2.2, 0.3, 0.4 } }
	local k = self.k
	local model = self.model
	local colour = Color3.fromHex(L[1]):Lerp(Color3.new(1, 1, 1), look % 5 * 0.035)
	local cloth = { Material = Enum.Material.Fabric }
	local function add(p: Part, at: CFrame): Part
		p.Size *= k
		p.CastShadow = p.Size.Magnitude > 1.2
		table.insert(self.parts, { part = p, at = cf(at.Position * k) * at.Rotation })
		return p
	end
	local bodyPart = add(Make.ball(model, v3(1.7, 1.7, 1.5), cf(), L[1], cloth), cf(0, 0.8, 0))
	bodyPart.Color = colour
	add(Make.ball(model, v3(1.45, 1.35, 1.35), cf(), L[1], cloth), cf(0, 1.95, 0)).Color = colour
	local e = L[2]
	for _, s in if e[1] == 0 then { 0 } else { -1, 1 } do
		add(Make.ball(model, v3(e[3], e[4], e[3] * 0.8), cf(), L[1], cloth), cf(s * e[1], e[2], 0.05)).Color = colour
	end
	if kind == "alien" then
		add(Make.ball(model, v3(0.8, 0.8, 0.35), cf(), "FFFFFF"), cf(0, 2, -0.55))
		add(Make.ball(model, v3(0.36, 0.42, 0.2), cf(), "1C1A26"), cf(0, 2, -0.74))
	else
		for _, s in { -1, 1 } do
			add(Make.ball(model, v3(0.2, 0.27, 0.12), cf(), "1C1A26"), cf(s * 0.28, 2.02, -0.64))
		end
		if kind == "duckling" then
			add(Make.ball(model, v3(0.6, 0.2, 0.5), cf(), "E8853A"), cf(0, 1.78, -0.75))
		else
			add(Make.ball(model, v3(0.18, 0.14, 0.12), cf(), "3A2A2A"), cf(0, 1.83, -0.7))
		end
		local town = home and Town.HOMES[home]
		if town then
			add(Make.ball(model, v3(1.25, 0.5, 1.25), cf(), town.colour, cloth), cf(0, 2.52, 0.05))
			add(Make.ball(model, v3(1.32, 0.26, 1.32), cf(), "F1E4C4", cloth), cf(0, 2.42, 0.05))
			add(Make.part(model, v3(0.95, 1, 0.45), cf(), town.colour, cloth), cf(0, 0.95, 0.85))
		end
		if Town.FISH[kind] and k == 1 then
			local glass = add(Make.ball(model, v3(1.9, 1.9, 1.9), cf(), "CFF1F8"), cf(0, 1.95, 0))
			glass.Transparency, glass.CastShadow = 0.8, false
			-- the water: a ball that gets smaller, see Folk.fill
			self.water = add(Make.ball(model, v3(1.8, 1.8, 1.8), cf(), "1E9FC4"), cf(0, 1.95, 0))
			self.water.Transparency, self.water.CastShadow = 0.7, false
		end
	end
	model.PrimaryPart = bodyPart
	model:SetAttribute("Tint", colour)
end

function Folk.new(parent: Instance, kind: string, look: number, o: any?): Folk
	local model = Instance.new("Model")
	model.Name = kind
	local self: any = setmetatable({}, Folk)
	self.model, self.parts, self.k = model, {}, if o and o.grown then 2.1 else 1
	self.cf, self.path, self.t = cf(), {}, look % 10
	self.speed, self.moodK, self.hopT = 5, 0.7, 0
	self.home, self.look = o and o.home, look
	self.fade = {}
	body(self, kind, look, self.home)
	model.Parent = parent
	return self
end
function Folk.load() end

function Folk.place(self: Folk, at: CFrame)
	self.cf = at
end
function Folk.sit(self: Folk, at: CFrame, now: boolean?)
	self.path, self.seat = {}, at
	if now then
		self.cf = at
	end
	self.seated = true
end
function Folk.up(self: Folk)
	self.seated, self.sleeps = false, false
end
function Folk.walk(self: Folk, points: { Vector3 }, done: (() -> ())?, speed: number?)
	self.path, self.done, self.speed = table.clone(points), done, speed or 5
	self.seated, self.sleeps, self.from, self.pulls = false, false, nil, nil
end
-- climbs down, trots over, pulls a hood open with both paws, trots back
function Folk.help(self: Folk, way: { Vector3 }, done: (() -> ())?)
	local back = {}
	for i = #way - 1, 1, -1 do
		table.insert(back, way[i])
	end
	Folk.walk(self, way, function()
		self.pulls = 3
		self.after = function()
			Folk.walk(self, back, done, 10)
		end
	end, 10)
end
function Folk.jump(self: Folk, from: Vector3, to: Vector3, seconds: number, done: (() -> ())?)
	self.path, self.seated = {}, false
	self.from, self.to, self.airT, self.airLong, self.airDone = from, to, 0, seconds, done
end
function Folk.hop(self: Folk, to: Vector3, seconds: number)
	Folk.jump(self, self.cf.Position, to, seconds)
end
function Folk.want(self: Folk, what: string?)
	self.need = what
	self.sleeps = what == "asleep"
end
-- the bowl of a fish: 3 = full, 1 = nearly empty
function Folk.fill(self: Folk, level: number)
	local p: Part? = self.water
	if p then
		p.Size = Vector3.one * (0.6 + 0.4 * level)
	end
end
-- a bowl of air for a kid that is no fish
function Folk.bowl(self: Folk, on: boolean)
	if self.airbowl and not on then
		for i, p in self.parts do
			if p.part == self.airbowl then
				table.remove(self.parts, i)
				break
			end
		end
		self.airbowl:Destroy()
		self.airbowl = nil
	elseif on and not self.airbowl then
		local glass = Make.ball(self.model, v3(1.9, 1.9, 1.9), cf(), "CFF1F8")
		glass.Transparency, glass.CastShadow = 0.8, false
		table.insert(self.parts, { part = glass, at = cf(0, 1.95, 0) })
		self.airbowl = glass
	end
end
function Folk.fight(self: Folk, other: any?)
	self.need = if other then "fight" else nil
end
function Folk.asleep(self: Folk, on: boolean)
	self.sleeps = on
end
-- stiff with cold: light blue, does not move
function Folk.frozen(self: Folk, k: number?)
	local ice = k or 0
	for _, d in self.model:GetDescendants() do
		if d:IsA("BasePart") then
			local was: any = d:GetAttribute("was") or d.Color
			d:SetAttribute("was", was)
			d.Color = was:Lerp(Color3.fromHex("BFE9FF"), ice * 0.7)
		end
	end
end
function Folk.sulk(self: Folk)
	self.moodK = 0
end
function Folk.receive(self: Folk, item: string, honest: boolean)
	if item == "water" and honest then
		return -- it is in the bowl: Folk.fill
	end
	if self.item then
		self.item:Destroy()
	end
	local p = if item == "blanket"
		then Make.ball(self.model, v3(1.9, 1.1, 1.8), cf(), "C9584C", { Material = Enum.Material.Fabric })
		else Make.post(self.model, 0.5, 0.45, cf(), "F4EFE2")
	self.item, self.honest, self.itemT, self.itemKind = p, honest, 0, item
end
function Folk.card(self: Folk, model: Model?)
	if self.paper and self.paper ~= model then
		self.paper:Destroy()
	end
	self.paper = model
	if model then
		model.Parent = self.model
	end
end
local function puff(self: Folk, colour: string)
	local p = Instance.new("ParticleEmitter")
	p.Texture = "rbxasset://textures/particles/smoke_main.dds"
	p.Color = ColorSequence.new(Color3.fromHex(colour))
	p.Lifetime, p.Speed = NumberRange.new(0.4, 0.8), NumberRange.new(3, 6)
	p.SpreadAngle, p.Rate = Vector2.new(180, 180), 0
	p.Size, p.Transparency = NumberSequence.new(0.8, 1.8), NumberSequence.new(0.3, 1)
	p.Parent = self.model.PrimaryPart
	p:Emit(14)
end
function Folk.become(self: Folk, kind: string, look: number, home: string?)
	body(self, kind, look, home)
	puff(self, "D9F2C8")
end
function Folk.plop(self: Folk, done: (() -> ())?)
	if self.item then
		self.item:Destroy()
		self.item = nil
	end
	body(self, "alien", 1)
	puff(self, "8FE07A")
	self.seated = false
	if done then
		task.delay(0.4, done)
	end
end
function Folk.pant(self: Folk)
	self.pants = 1.2
end
function Folk.squeak(self: Folk)
	self.hopT = 0.35
end
function Folk.carried(self: Folk, by: (() -> CFrame)?)
	self.by = by
	self.seated, self.path = false, {}
end
function Folk.mood(self: Folk, k: number)
	self.moodK = k
end
function Folk.lean(self: Folk, x: number)
	self.tilt = x
end
function Folk.brake(_: Folk, _: number?) end
function Folk.wave(self: Folk, seconds: number?)
	self.waves = seconds or 2
end
function Folk.clear(self: Folk, what: string?)
	if what then
		if self.item and self.itemKind == what then
			self.item:Destroy()
			self.item = nil
		end
		return
	end
	Folk.want(self, nil)
	Folk.card(self, nil)
	if self.item then
		self.item:Destroy()
		self.item = nil
	end
end

function Folk.step(self: Folk, dt: number)
	self.t += dt
	local t = self.t
	local up, spin, wide = 0, 0, 1
	local by: (() -> CFrame)? = self.by
	if by then
		self.cf = by()
		spin = math.sin(t * 9) * 0.2
	elseif self.from then
		self.airT += dt
		local k = math.min(self.airT / self.airLong, 1)
		local d = self.to - self.from
		local face = if v3(d.X, 0, d.Z).Magnitude > 0.1
			then CFrame.lookAt(Vector3.zero, v3(d.X, 0, d.Z)).Rotation
			else self.cf.Rotation
		self.cf = cf(self.from:Lerp(self.to, k) + v3(0, math.sin(k * math.pi) * 3, 0)) * face
		if k >= 1 then
			self.from = nil
			local f: (() -> ())? = self.airDone
			self.airDone = nil
			if f then
				f()
			end
		end
	elseif #self.path > 0 then
		local to = self.path[1]
		local d = to - self.cf.Position
		local go = self.speed * dt
		if d.Magnitude <= go + 0.05 then
			self.cf = cf(to) * self.cf.Rotation
			table.remove(self.path, 1)
			local f: (() -> ())? = self.done
			if #self.path == 0 and f then
				self.done = nil
				f()
			end
		else
			local flat = v3(d.X, 0, d.Z)
			local face = if flat.Magnitude > 0.05 then CFrame.lookAt(Vector3.zero, flat).Rotation else self.cf.Rotation
			self.cf = cf(self.cf.Position + d.Unit * go) * self.cf.Rotation:Lerp(face, math.min(1, dt * 12))
		end
		up = math.abs(math.sin(t * self.speed * 1.4)) * 0.28
		spin = math.sin(t * self.speed * 1.4) * 0.08
	elseif self.seated and self.seat then
		self.cf = self.cf:Lerp(self.seat, math.min(1, dt * 10))
	end
	local side = 0
	if self.need == "cold" then
		side = math.sin(t * 45) * 0.04
	elseif self.need == "thirsty" then
		up += math.max(0, math.sin(t * 5)) * 0.12
	elseif self.need == "dry" then
		side = math.sin(t * 12) * 0.03
	elseif self.need == "scared" then
		wide, side = 0.86, math.sin(t * 30) * 0.03
	elseif self.need == "fight" then
		spin += math.sin(t * 16) * 0.16
		up += math.abs(math.sin(t * 8)) * 0.3
	end
	if self.sleeps then
		spin += 0.35
	end
	if self.pulls then
		self.pulls -= dt
		spin += math.sin(t * 13) * 0.14
		up += math.abs(math.sin(t * 6.5)) * 0.2
		if self.pulls <= 0 then
			self.pulls = nil
			local f: () -> () = self.after
			f()
		end
	end
	if self.hopT > 0 then
		self.hopT -= dt
		up += math.sin(self.hopT / 0.35 * math.pi) * 0.7
	end
	if self.waves and self.waves > 0 then
		self.waves -= dt
		spin += math.sin(t * 11) * 0.2
	end
	if self.pants and self.pants > 0 then
		self.pants -= dt
		wide = 1 + math.sin(t * 22) * 0.1
	end
	local breath = 1 + math.sin(t * 1.9) * 0.025
	local base = self.cf * cf(side, up, 0) * CFrame.Angles(0.1 * (1 - self.moodK), 0, spin - (self.tilt or 0) * 0.1)
	for _, p in self.parts do
		p.part.CFrame = base * cf(p.at.Position * v3(wide, breath, wide)) * p.at.Rotation
	end
	if self.paper then
		self.paper:PivotTo(base * cf(0, 1.05, -1.15) * CFrame.Angles(0.12, 0, 0))
	end
	if self.item then
		self.itemT += dt
		local late = math.clamp((self.itemT - 0.8) / 1.2, 0, 1)
		if self.itemKind == "blanket" then
			local rise = if self.honest then 0 else late * (1.9 + math.sin(t * 2) * 0.2)
			self.item.CFrame = base * cf(0, 0.72 + rise, -0.05)
		else
			local rise = if self.honest then 0 else late * (1.6 + math.sin(t * 2.4) * 0.25)
			self.item.CFrame = base * cf(0.35, 1.2 + rise, -0.85) * CFrame.Angles(0, 0, math.pi / 2)
			if self.honest and self.itemT > 5 then
				self.item:Destroy()
				self.item = nil
			end
		end
	end
end

function Folk.destroy(self: Folk)
	self.model:Destroy()
end

-- ---------------------------------------------------------------- things to hold and things that stand around
function Folk.thing(what: string, _false: boolean?): Model
	local m = Instance.new("Model")
	m.Name = what
	local wood = { Material = Enum.Material.WoodPlanks }
	if what == "extinguisher" then
		Make.post(m, 1.5, 0.8, cf(0, 0.75, 0), "D6402F")
		Make.ball(m, v3(0.8, 0.5, 0.8), cf(0, 1.5, 0), "D6402F")
		Make.post(m, 0.35, 0.25, cf(0, 1.85, 0), "2B2430")
		Make.part(m, v3(0.16, 0.16, 0.7), cf(0, 1.95, -0.25), "2B2430")
		Make.post(m, 0.4, 0.84, cf(0, 0.8, 0), "F4EFE2")
	elseif what == "blanket" then
		Make.part(m, v3(1.5, 0.5, 1), cf(0, 0.25, 0), "C9584C", { Material = Enum.Material.Fabric })
	elseif what == "wet" then
		Make.ball(m, v3(1.5, 0.8, 1.1), cf(0, 0.35, 0), "7C3B3A", { Material = Enum.Material.Fabric })
		Make.ball(m, v3(0.9, 0.8, 0.7), cf(0.4, 0, 0.1), "7C3B3A", { Material = Enum.Material.Fabric })
	elseif what == "cocoa" then
		Make.post(m, 0.7, 0.6, cf(0, 0.35, 0), "F4EFE2")
		Make.post(m, 0.08, 0.5, cf(0, 0.68, 0), "6B3F24")
		Make.part(m, v3(0.12, 0.35, 0.25), cf(0.38, 0.36, 0), "F4EFE2")
	elseif what == "water" then
		Make.post(m, 0.8, 0.6, cf(0, 0.4, 0), "F4EFE2")
		Make.post(m, 0.08, 0.5, cf(0, 0.78, 0), "5DBAD0")
		Make.part(m, v3(0.12, 0.5, 0.2), cf(0.38, 0.42, 0), "3D6FA0")
	elseif what == "mop" or what == "broom" then
		Make.post(m, 3.4, 0.16, cf(0, 2, 0), "C9A36B")
		Make.ball(m, v3(1, 0.6, 0.6), cf(0, 0.3, 0), if what == "mop" then "EDE6D4" else "B8863F", wood)
	elseif what == "part" then
		Make.part(m, v3(2, 1.4, 1.4), cf(0, 0.7, 0), "B98A52", wood)
	else
		Make.part(m, v3(0.9, 0.7, 0.6), cf(0, 0.35, 0), "D6A24A")
	end
	m.WorldPivot = CFrame.identity
	return m
end
function Folk.peek(parent: Instance, box: CFrame, n: number): any
	local list = {}
	for i = 1, n do
		local f = Folk.new(parent, "alien", i)
		Folk.place(f, box * cf((i - (n + 1) / 2) * 1.3, 1.7, 0))
		Folk.step(f, 0)
		list[i] = f
	end
	return list
end

return Folk
