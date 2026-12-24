--!strict
--[[ Hooks: five raincoats on their hooks in Lou's workshop, and under them on the bench five knitted toys: this is who you can be.
Your own place is empty, because you wear that coat. A tin of paint stands there: it gives all coats the next colour of stripe.

  local h = Hooks.new(kit, parent, at, now, done)    at = middle of the row, -Z looks at the wall; yields
      now() -> animal, stripe        who I am       done(animal, stripe)   somebody took a coat, or the brush
  h:step(dt, camera)   h:off()   h:destroy() ]]
local client = script.Parent.Parent
local Mesh = require(client.Kit.Mesh)
local Art = require(client.Bus.Inside.Art)
local Animals = require(script.Parent.Animals)
local Figure = require(script.Parent.Figure)
local Hands = require(client.Hands)

local Hooks = {}
Hooks.__index = Hooks
local v2, v3, cf, ang = Vector2.new, Vector3.new, CFrame.new, CFrame.Angles
local C = Art.colour
local WIDE = 1.62 -- from hook to hook
local COAT, TOY = 0.6, 0.5
local HOOK, BENCH = 1.75, -4.5 -- up from the middle of the row
local AWAY = cf(0, -90, 0)

type Tint = { part: BasePart, rubber: boolean }
type Place = {
	name: string,
	x: number,
	coat: Model?,
	toy: Model?,
	hop: number,
	drop: number,
	mine: boolean,
	use: any,
	spec: any,
}

-- the visible pieces of a figure as a thing of their own. What has the colour of the stripe is written down in `tints`
local function copy(f: any, list: { any }, name: string, scale: number, tints: { Tint }): Model
	local m = Instance.new("Model")
	m.Name = name
	for _, p in list do
		if p.shown and p.part.Transparency < 1 then
			local q = p.part:Clone()
			q.CastShadow = false
			q.Parent = m
			local boot = p == f.side[1].boot or p == f.side[2].boot
			if boot or p == f.strip or p == f.side[1].cuff or p == f.side[2].cuff then
				table.insert(tints, { part = q, rubber = boot })
			end
		end
	end
	m.WorldPivot = AWAY
	m:ScaleTo(scale)
	return m
end

local function wood(parent: Instance, at: CFrame): BasePart?
	local b = Mesh.new()
	b:box(v3(WIDE * 5.1, 0.5, 0.24), 0.08, cf(0, HOOK + 0.12, 0), C.oak)
	for i = 1, 5 do
		local x = (i - 3) * WIDE
		b:lathe(
			{ v2(0.2, 0), v2(0.17, 0.07), v2(0.06, 0.1) },
			12,
			cf(x, HOOK + 0.12, 0.12) * ang(math.pi / 2, 0, 0),
			C.brass
		)
		b:tube(
			Mesh.curve({
				v3(x, HOOK + 0.1, 0.16),
				v3(x, HOOK - 0.06, 0.5),
				v3(x, HOOK + 0.1, 0.78),
				v3(x, HOOK + 0.3, 0.74),
			}, 4),
			0.05,
			7,
			C.brass
		)
		b:blob(Vector3.one * 0.16, 1, cf(x, HOOK + 0.32, 0.74), C.coral)
	end
	b:shade({ low = 0.84, high = 1.06, under = 0.15, grain = 0.12 })
	local t = b:build({ smooth = 50, name = "CoatHooks" })
	return if t then Mesh.place(t, at, parent) else nil
end

-- a tin with a brush across it. What is painted takes the colour of the stripe
local function tin(parent: Instance): (Model, { BasePart })
	local m = Instance.new("Model")
	m.Name = "Paint"
	local a, w = Mesh.new(), Mesh.new()
	a:lathe({
		v2(0.46, 0),
		v2(0.5, 0.05),
		v2(0.46, 0.1),
		v2(0.46, 0.8),
		v2(0.52, 0.86),
		v2(0.44, 0.9),
		v2(0.4, 0.8),
	}, 20, nil, Color3.fromRGB(176, 182, 190))
	a:tube(
		Mesh.curve({ v3(-0.48, 0.74, 0), v3(-0.4, 0.3, 0.36), v3(0.4, 0.3, 0.36), v3(0.48, 0.74, 0) }, 5),
		0.025,
		5,
		C.old
	)
	local brush = cf(0.08, 0.98, 0) * ang(0, 0.5, 0) * ang(0, 0, 0.08)
	a:tube({ brush * v3(-0.2, 0, 0), brush * v3(0.42, 0, 0), brush * v3(0.9, 0.02, 0) }, function(t)
		return 0.05 + math.sin(t * 5) * 0.02
	end, 7, C.honey)
	a:box(v3(0.2, 0.12, 0.3), 0.03, brush * cf(-0.28, 0, 0), C.brass)
	a:shade({ low = 0.84, high = 1.06, under = 0.1 })
	w:lathe({ v2(0.41, 0.8), v2(0.2, 0.82), v2(0, 0.82) }, 16, nil, Color3.new(1, 1, 1))
	w:lathe({ v2(0.475, 0.24), v2(0.48, 0.3), v2(0.48, 0.62), v2(0.475, 0.68) }, 20, nil, Color3.new(1, 1, 1))
	w:tube({ v3(0.3, 0.88, 0.32), v3(0.36, 0.7, 0.36), v3(0.36, 0.42, 0.37) }, 0.06, 6, Color3.new(1, 1, 1))
	w:box(v3(0.34, 0.1, 0.28), 0.04, brush * cf(-0.52, 0, 0), Color3.new(1, 1, 1))
	w:shade({ low = 0.9, high = 1.02 })
	local paint: { BasePart } = {}
	for _, b in { a, w } do
		local t = b:build({ smooth = 55, name = "Tin", reflectance = 0.05 })
		if t then
			local p = Mesh.place(t, AWAY, m)
			if b == w then
				table.insert(paint, p)
			end
		end
	end
	m.WorldPivot = AWAY
	m.Parent = parent
	return m, paint
end

function Hooks.new(
	kit: any,
	parent: Instance,
	at: CFrame,
	now: () -> (string, number),
	done: (string, number) -> ()
): any
	Figure.load()
	local model = Instance.new("Model")
	model.Name = "Coats"
	local animal, stripe = now()
	local self: any = setmetatable({
		model = model,
		at = at,
		now = now,
		places = {} :: { Place },
		tints = {} :: { Tint },
		time = 0,
		stripe = 0,
	}, Hooks)
	wood(model, at)
	self.tin, self.paint = tin(model)
	for i, name in Animals.NAMES do
		local f = Figure.new(workspace, name, stripe)
		f:glow(100, 100)
		-- until its arms hang still
		for _ = 1, 20 do
			f:step(0.05, AWAY)
		end
		local shell = { f.jacket, f.strip, f.skirt }
		for _, s in f.side do
			table.insert(shell, s.upper)
			table.insert(shell, s.fore)
			table.insert(shell, s.cuff)
		end
		local place: Place = {
			name = name,
			x = (i - 3) * WIDE,
			coat = copy(f, shell, "Coat", COAT, self.tints),
			toy = copy(f, f.pieces, "Toy", TOY, self.tints),
			hop = 0,
			drop = 1,
			mine = name == animal,
			use = nil,
			spec = nil,
		}
		for _, m in { place.coat, place.toy } do
			(m :: Model).Parent = model
		end
		f:destroy()
		place.spec = {
			at = at * v3(place.x, -1.2, 1.3),
			range = 9,
			icon = if place.mine then "again" else "take",
			act = function()
				local a, s = now()
				if place.name == a then
					done(a, s % #Art.STRIPES + 1)
				else
					done(place.name, s)
				end
				place.hop = 1
				kit.sound("take_blanket", at * v3(place.x, 0, 1))
			end,
		}
		place.use = Hands.add(place.spec)
		table.insert(self.places, place)
		task.wait()
	end
	model.Parent = parent
	self:lay()
	return self
end

-- everything to its place: what is mine hangs nowhere, I wear it
function Hooks.lay(self: any)
	local animal, stripe = self.now()
	if stripe ~= self.stripe then
		self.stripe = stripe
		local band = Art.STRIPES[stripe] or Art.STRIPES[1]
		for _, t in self.tints :: { Tint } do
			t.part.Color = if t.rubber then band:Lerp(Color3.fromRGB(44, 38, 58), 0.42) else band
		end
		for _, p in self.paint do
			p.Color = band
		end
	end
	for _, p in self.places :: { Place } do
		p.mine = p.name == animal
		if p.spec then
			p.spec.icon = if p.mine then "again" else "take"
		end
		if p.mine then
			(p.coat :: Model):PivotTo(AWAY);
			(p.toy :: Model):PivotTo(AWAY)
			self.tin:PivotTo(self.at * cf(p.x, BENCH, 0.75) * ang(0, 0.4, 0))
		else
			local swing = p.drop * math.sin(p.drop * 14) * 0.16
			local home = self.at * cf(p.x, HOOK - 0.1, 0.62) * ang(0.05, math.pi, swing);
			(p.coat :: Model):PivotTo(home * cf(0, -3.78 * COAT, 0))
			local up = math.abs(math.sin(p.hop * math.pi * 2)) * 0.35 * p.hop;
			(p.toy :: Model):PivotTo(
				self.at * cf(p.x, BENCH + up, 0.72) * ang(0, math.pi + p.x * 0.05, math.sin(p.hop * 9) * 0.08 * p.hop)
			)
		end
	end
end

function Hooks.step(self: any, dt: number, camera: Camera)
	local eye = camera.CFrame
	if (eye.Position - self.at.Position).Magnitude > 26 then
		return
	end
	self.time += dt
	local animal, stripe = self.now()
	local moved = stripe ~= self.stripe
	-- the one I look at hops: take me
	local best, near = nil :: Place?, 0.965
	for _, p in self.places :: { Place } do
		if p.mine ~= (p.name == animal) then
			p.drop, p.hop = 1, 1
			moved = true
		end
		local to = self.at * v3(p.x, -2, 0.7) - eye.Position
		local k = eye.LookVector:Dot(to.Unit)
		if to.Magnitude < 9 and k > near then
			best, near = p, k
		end
		if p.drop > 0 or p.hop > 0 then
			p.drop, p.hop = math.max(0, p.drop - dt * 0.7), math.max(0, p.hop - dt * 1.5)
			moved = true
		end
	end
	if best and best.hop <= 0 and self.time > (self.again or 0) then
		best.hop = 0.8
		self.again = self.time + 1.6
	end
	if moved then
		self:lay()
	end
end

-- the bus has left: they still roll away with the hall, but nobody can take one any more
function Hooks.off(self: any)
	for _, p in self.places :: { Place } do
		p.use.on(false)
	end
end

function Hooks.destroy(self: any)
	for _, p in self.places :: { Place } do
		p.use.remove()
	end
	self.model:Destroy()
end

return Hooks
