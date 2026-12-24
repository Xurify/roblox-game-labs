--!strict
--[[ What every thing of the house looks like and how it moves. Plain shapes; replace a builder and nothing else changes.

  local prop = Things.build(def, parent, CFrame, season)     CFrame = foot of the thing, front looks to -z
  prop.set(on, instant?)   prop.pulse()   prop.place(CFrame)   prop.step(dt) -> still moving?   prop.shed(family)
]]
local House = require(game:GetService("ReplicatedStorage").Shared.Sim.House)
local Lantern = require(script.Parent.Lantern)
local Make = require(script.Parent.Make)
local Models = require(script.Parent.Models)
local Paint = require(script.Parent.Paint)
local Shape = require(script.Parent.Shape)

local Things = {}

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local LIGHT: Shape.Shade = { low = 0.74, high = 1.06, under = 0.3, grain = 0.03 }
Things.models = 0

export type Prop = {
	id: string,
	kind: string,
	model: Model,
	rig: Make.Rig,
	on: boolean,
	light: PointLight?,
	flame: { BasePart },
	bright: number, -- how bright its light is when nothing happens
	flicker: (now: number, duck: number) -> (), -- the flames live; duck 0 to 1: a fright presses them down
	set: (boolean, boolean?) -> (),
	pulse: () -> (),
	place: (CFrame) -> (),
	step: (number) -> boolean,
	shed: (number) -> (),
	season: (number) -> (),
	middle: () -> Vector3,
}
type Pose = (rig: Make.Rig, v: number, t: number) -> () -- v 0 to 1 = off to on (may overshoot), t = seconds since a pulse

local pi = math.pi
local POSE: { [string]: Pose } = {
	door = function(r, v)
		r.turn("leaf", A(0, -1.62 * v, 0))
	end,
	dresser = function(r, v)
		r.turn("l", A(0, 1.9 * v, 0))
		r.turn("r", A(0, -1.9 * v, 0))
	end,
	wardrobe = function(r, v)
		r.turn("l", A(0, 1.8 * v, 0))
		r.turn("r", A(0, -1.8 * v, 0))
	end,
	flour = function(r, v)
		r.turn("sack", A(1.45 * v, 0, 0))
		r.turn("spill", C(0, -0.6 * (1 - math.clamp(v, 0, 1)), 0))
	end,
	rocking = function(r, _, t)
		local a = math.sin(t * 5.2) * 0.34 * math.exp(-t * 0.55)
		r.turn("all", C(0, 0.12 * a * a * 4, -a * 0.9) * A(a, 0, 0))
	end,
	horse = function(r, _, t)
		local a = math.sin(t * 5.6) * 0.36 * math.exp(-t * 0.55)
		r.turn("all", C(0, 0.12 * a * a * 4, -a * 0.9) * A(a, 0, 0))
	end,
	clock = function(r, _, t)
		r.turn("swing", A(0, 0, math.sin(t * 5) * 0.22 * math.exp(-t * 0.8)))
		r.turn("hand", A(0, 0, -math.min(t, 1.2) * 5.235))
	end,
	picture = function(r, v)
		r.turn("all", C(0, 0, -1.4 * math.sin(math.clamp(v, 0, 1) * pi)) * A(0, pi * v, 0))
	end,
	bell = function(r, v, t)
		r.turn("all", C(0, 1.6 * v, 0) * A(0, 0, math.sin(t * 16) * 0.5 * math.exp(-t * 2)))
	end,
	piano = function(r, _, t)
		r.turn("key", A(-0.16 * math.exp(-t * 3) * (if t < 9 then 1 else 0), 0, 0))
	end,
	toybox = function(r, v)
		r.turn("lid", A(1.5 * v, 0, 0))
	end,
	trunk = function(r, v)
		r.turn("lid", A(1.5 * v, 0, 0))
	end,
	books = function(r, v)
		for i = 1, 3 do
			local w = math.clamp(v * 1.5 - (i - 1) * 0.2, 0, 1)
			r.turn(
				"b" .. i,
				C((i - 2) * 1.3 * w, -5.5 * w * w, -2.6 * math.sqrt(w)) * A(-1.57 * w, 0, (i - 2) * 0.6 * w)
			)
		end
	end,
	bed = function(r, v)
		local w = math.clamp(v, 0, 1)
		r.turn(
			"sheet",
			C(4.6 * w, 1.6 * math.sin(w * pi) - 1.9 * w, -2.2 * w) * A(0.3 * math.sin(w * pi), 0.5 * w, -0.5 * w)
		)
	end,
	sheet = function(r, v)
		-- the cloth rises, falls over and is a heap on the floor
		local w = math.clamp(v, 0, 1)
		local gone = w > 0.72
		r.turn(
			"cloth",
			if gone then C(0, -400, 0) else C(1.2 * w, 1.3 * math.sin(w * pi), -2 * w) * A(-0.9 * w, 0.5 * w, 0)
		)
		r.turn("heap", if gone then C(1.3, 0, -2.3) else C(0, -400, 0))
	end,
	music = function(r, _, t)
		local up = math.clamp(t * 3, 0, 1) * math.clamp((5.5 - t) * 2, 0, 1)
		r.turn("lid", A(1.9 * up, 0, 0))
		r.turn("girl", C(0, -1 * (1 - up), 0) * A(0, t * 4, 0))
	end,
	jack = function(r, v, t)
		r.turn("lid", A(2.2 * math.min(v, 1.1), 0, 0))
		local w = if v > 0.02 then math.sin(t * 9 + v * 20) * 0.12 * math.clamp(v, 0, 1) else 0
		r.turn("head", C(0, -1.55 + 3.4 * v, 0) * A(w, 0, w * 0.7))
	end,
}
POSE.picture2, POSE.picture3 = POSE.picture, POSE.picture
local LOOKS: { [string]: string } = { ppicture = "picture2", lpicture = "picture3" }

-- the pieces of a model, one list for each group that moves
local function pieces(name: string): { [string]: { MeshPart } }
	local model = Models.list[name] or Models.list.chair
	local groups: { string } = { "body" }
	for g in model.joints or {} do
		table.insert(groups, g)
	end
	local out: { [string]: { MeshPart } } = {}
	for _, g in groups do
		out[g] = Shape.keep("thing " .. name .. " " .. g, function(pens)
			model.draw(function(n: string?): Shape.Pens
				return if (n or "body") == g then pens else Shape.pens()
			end)
		end, LIGHT)
	end
	return out
end

-- Draws everything the house has. Yields; tick() after each one.
function Things.load(tick: (() -> ())?)
	local left = 0
	local names = { "picture2", "picture3" }
	for _, t in House.things do
		if not table.find(names, t.model) then
			table.insert(names, t.model)
		end
	end
	for _, name in names do
		left += 1
		task.spawn(function()
			pieces(name)
			left -= 1
			if tick then
				tick()
			end
		end)
	end
	while left > 0 do
		task.wait()
	end
	Things.models = #names
end

local PULSE = { rocker = true, piano = true, clock = true, music = true }
local SPRING: { [string]: { number } } = { -- stiffness, damping
	door = { 190, 17 },
	jack = { 260, 9 },
	blanket = { 60, 15 },
	picture = { 60, 13 },
	cupboard = { 120, 12 },
	trunk = { 110, 12 },
	books = { 60, 15 },
}

function Things.build(def: House.Thing, parent: Instance, at: CFrame, season: number): Prop
	local rig = Make.rig(def.id, at, parent)
	local name = LOOKS[def.id] or def.model
	local model = Models.list[name] or Models.list.chair
	for g, pivot in model.joints or {} do
		rig.joint(g, pivot)
	end
	for g, parts in pieces(name) do
		rig.mesh(g, parts)
	end
	local pose = POSE[name]
	local fl: { BasePart } = {}
	local light: PointLight? = nil
	local hearts: { BasePart } = {}
	for i, f in model.flames or {} do
		local group = "flame" .. i
		rig.joint(group, C(f.at))
		for _, part in rig.mesh(group, Shape.keep("flame", Lantern.flame), C(f.at), f.size) do
			table.insert(fl, part)
		end
		for _, part in
			rig.mesh(group, Shape.keep("flame", Lantern.flame), C(f.at - V(0, f.size * 0.03, 0)), f.size * 0.55)
		do
			table.insert(hearts, part)
		end
		if f.bright > 0 then
			local holder = Make.part(rig.model, V(0.05, 0.05, 0.05), at * C(f.at), Paint.Ink)
			holder.Transparency = 1
			holder.CastShadow = false
			table.insert(rig.groups.body.parts, { part = holder :: BasePart, at = C(f.at) })
			local l = Instance.new("PointLight")
			l.Range = f.range
			l.Brightness = f.bright
			l.Parent = holder
			light = l :: PointLight?
		end
	end
	local count = #(model.flames or {})
	local seed = math.random() * 40
	local v, speed, aim, t = 0, 0, 0, 99
	local spring = SPRING[def.kind] or { 100, 14 }
	local burning = def.kind == "lamp" or def.kind == "fire"
	local bright = if light then light.Brightness else 0
	local flick = 0
	local emit: ParticleEmitter? = nil
	local prop: Prop
	prop = {
		id = def.id,
		kind = def.kind,
		model = rig.model,
		rig = rig,
		on = false,
		light = light :: PointLight?,
		flame = fl,
		bright = bright,
		flicker = function(now: number, duck: number)
			local lamp: PointLight? = light
			if not prop.on or not lamp then
				return
			end
			local n = now * 4.2 + seed
			for i = 1, count do
				local tall = 1 + math.noise(n * 1.3, i * 3.7) * 0.2 - duck * 0.75
				rig.turn(
					"flame" .. i,
					A(math.noise(n, i * 5.1) * 0.5 + duck * 0.9, 0, math.noise(n * 0.9, i * 9.3) * 0.5)
						* C(0, (tall - 1) * 0.12, 0)
				)
			end
			lamp.Brightness = bright
				* (1 + math.noise(n, 1.7) * 0.2 + math.noise(n * 2.9, 6.1) * 0.12 + flick * 1.2)
				* (1 - duck * 0.72)
		end,
		set = function(on: boolean, instant: boolean?)
			prop.on = on
			aim = if on then 1 else 0
			if burning then
				for _, f in fl do
					f.Transparency = if on then 0 else 1
				end
				for _, f in hearts do
					f.Transparency = if on then 0 else 1
				end
				if light then
					light.Enabled = on
				end
			end
			if instant then
				v, speed = aim, 0
				if pose then
					pose(rig, v, 99)
				end
			else
				flick = 1
			end
		end,
		pulse = function()
			t = 0
		end,
		place = function(cf: CFrame)
			rig.place(cf)
		end,
		step = function(dt: number)
			dt = math.min(dt, 0.05)
			local busy = false
			if t < 9 then
				t += dt
				busy = true
			end
			if v ~= aim or speed ~= 0 then
				-- two half steps keep a stiff spring calm at low frame rates
				for _ = 1, 2 do
					speed += ((aim - v) * spring[1] - speed * spring[2]) * dt / 2
					v += speed * dt / 2
				end
				if math.abs(aim - v) < 0.002 and math.abs(speed) < 0.02 then
					v, speed = aim, 0
				end
				busy = true
			end
			if flick > 0 and light then
				flick = math.max(0, flick - dt * 2)
				busy = true
			end
			if busy and pose then
				pose(rig, v, t)
			end
			return busy
		end,
		shed = function(family: number)
			local e = emit
			if not e then
				local spot = Instance.new("Attachment")
				spot.Position = Vector3.new(0, 0.5, 0)
				spot.Parent = rig.groups.body.parts[1] and rig.groups.body.parts[1].part
					or rig.model:FindFirstChildWhichIsA("BasePart")
				local n = Instance.new("ParticleEmitter")
				n.Rate = 0
				n.Lifetime = NumberRange.new(0.9, 1.9)
				n.Speed = NumberRange.new(3, 9)
				n.SpreadAngle = Vector2.new(180, 180)
				n.Acceleration = Vector3.new(0, -7, 0)
				n.Drag = 2.5
				n.Rotation = NumberRange.new(0, 360)
				n.RotSpeed = NumberRange.new(-160, 160)
				n.Size = NumberSequence.new(0.42, 0.12)
				n.LightEmission = 0.35
				n.Parent = spot
				emit = n
				e = n
			end
			local n = e :: ParticleEmitter
			n.Color = ColorSequence.new(Paint.Shed[family])
			n:Emit(18)
		end,
		season = function(s: number)
			for _, f in fl do
				f.Color = Paint.Flame[s]
			end
			for _, f in hearts do
				f.Color = Paint.Flame[s]:Lerp(Color3.new(1, 1, 1), 0.65)
			end
			if light then
				light.Color = Paint.Glow[s]
			end
		end,
		middle = function()
			return (rig.base * C(0, 0, 0)).Position
		end,
	}
	if def.kind == "carry" then
		rig.model:AddTag("Carry")
	end
	prop.season(season)
	prop.set(def.on, true)
	return prop
end

function Things.isPulse(kind: string): boolean
	return PULSE[kind] == true
end

return Things
