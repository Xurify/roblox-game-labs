--!strict
--[[ Arms: a kid that slept through its stop is walked to the door by the paw, and somebody has been waiting for it. The quietest
seconds of the game, so there are no words in it:
  somebody comes with a sleepy kid     the grown-up steps out on the mat and opens both arms
Since 2026-12-24 nobody is lifted any more: the kid runs the last steps itself (Ride, hear.lay), and nothing calls what follows.
  Arms.take(live, kid)                 it is laid into them, she rocks it, looks up once at whoever brought it
  then                                 she turns round and carries it in, the door closes, a window upstairs lights up:
                                       two heads close together behind the curtain
From take() on the kid belongs to this scene: its own step and destroy are covered until the scene is over, so that the glue
may forget it after its two seconds. ]]
local Players = game:GetService("Players")

local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Craft = require(script.Parent.Craft)
local Pane = require(script.Parent.Pane)

local Arms = {}
local v3, v2, cf, ang = Vector3.new, Vector2.new, CFrame.new, CFrame.Angles
local sin, exp, clamp = math.sin, math.exp, math.clamp
local c = Color3.fromRGB

local MAT = v3(-0.7, 0, 1.5) -- here she waits, in the frame of the place
local SEE = 15 -- studs: so near somebody with a kid has to be
local ROCK, IN, SHUT, LIGHT = 0.6, 3.1, 4.9, 5.7 -- seconds after take

local function ease(k: number): number
	local q = clamp(k, 0, 1)
	return q * q * (3 - 2 * q)
end

-- where the nearest one with a kid in the arms is, in the frame of the place
local function bringer(l: any): Vector3?
	local state = l.kit.state()
	if not state or not state.crew then
		return nil
	end
	local base = l:at(CFrame.identity)
	local best: Vector3?, near = nil, SEE
	for _, m in state.crew do
		if m.item == "kid" then
			local at: Vector3? = nil
			if m.user == l.kit.me.UserId then
				local cam = workspace.CurrentCamera
				at = cam and cam.CFrame.Position
			else
				local p = Players:GetPlayerByUserId(m.user)
				local root = p and p.Character and p.Character.PrimaryPart
				at = root and root.Position
			end
			if at then
				local q = base:PointToObjectSpace(at)
				local d = v2(q.X - MAT.X, q.Z - MAT.Z).Magnitude
				if d < near then
					best, near = v3(q.X, 0, q.Z), d
				end
			end
		end
	end
	return best
end

local function look(from: Vector3, to: Vector3): number
	return math.atan2(to.X - from.X, to.Z - from.Z)
end

-- ---------------------------------------------------------------- the window upstairs
-- two heads close together, dark against the light
local shapes: { [string]: MeshPart? } = {}
local function window(kind: string, w: number, h: number): MeshPart?
	local key = kind .. w .. h
	if shapes[key] == nil then
		shapes[key] = Craft.piece("Goodnight", "glow", function(b)
			Pane.lit(b, CFrame.identity, w, h, { lamp = v2(-w * 0.2, h * 0.2), warm = c(255, 214, 146), k = 1.12 })
			Pane.who(b, cf(0.3, -h * 0.5 + 0.5, 0.02), kind, w * 0.44)
			Pane.who(b, cf(-0.72, -h * 0.5 + 0.7, 0.04) * ang(0, 0, -0.42), kind, w * 0.27)
		end, { low = 1, high = 1, under = 0, grain = 0 })
	end
	return shapes[key]
end
-- the shape is carved before anybody needs it
function Arms.load(kind: string, w: number, h: number)
	window(kind, w, h)
end

-- ---------------------------------------------------------------- the scene
function Arms.take(l: any, kid: any): number?
	local f: any = l.family
	local class = getmetatable(kid)
	if f == nil or f.hold == nil or kid.carried == nil or type(class) ~= "table" or not class.__index then
		return nil
	end
	local how = class.__index
	-- the glue may step and destroy it as it likes: from now on that is ours
	kid.step = function() end
	kid.destroy = function() end
	table.insert(l.figures, {
		step = function(_: any, dt: number)
			if not kid.gone then
				how.step(kid, dt)
			end
		end,
		shift = function(_: any, by: Vector3)
			if not kid.gone and how.shift ~= nil then
				(how :: any).shift(kid, by)
			end
		end,
		destroy = function()
			if not kid.gone then
				how.destroy(kid)
			end
		end,
	})
	local from = l:at(CFrame.identity):PointToObjectSpace(kid.root.Position)
	local a = l.arms or {}
	l.arms = a
	a.t, a.kid, a.how, a.from, a.pos = 0, kid, how, from, a.pos or v3(-2.3, 0, 0.9)
	-- half a step towards it
	local way = v3(from.X, 0, from.Z) - MAT
	a.to = MAT + (if way.Magnitude > 0.1 then way.Unit * clamp(way.Magnitude - 2.2, 0, 1.6) else Vector3.zero)
	a.yaw = look(a.to, from)
	l:open(true)
	f.hugging = nil
	(f :: any):hold(kid)
	l.kit.sound("kid_give", kid.root.Position)
	return LIGHT + 1.5
end

function Arms.busy(l: any): boolean
	local a = l.arms
	return a ~= nil and a.t ~= nil and a.t < SHUT
end

function Arms.step(l: any, dt: number)
	local f: any = l.family
	if not f or not f.hold or l.stop.kind == "school" then
		return
	end
	local a = l.arms
	if not a then
		a = { pos = nil, open = 0 }
		l.arms = a
	end
	-- the window: glows up slowly and stays
	if a.pane then
		a.lit = math.min(1, a.lit + dt / 1.1)
		local k = ease(a.lit)
		a.pane.Transparency = 1 - k
		a.pane.Color = c(150, 104, 74):Lerp(c(232, 186, 140), k)
		a.light.Brightness = 1.1 * k
	end
	if not a.t then
		if not l.here or l.confused then
			return
		end
		-- is somebody coming with a sleeping kid?
		local who = bringer(l)
		if who then
			if not a.pos then
				a.pos = v3(-2.3, 0, 0.9)
				if a.done then
					a.pos = v3(-1, 0, -2.4)
				end
				a.yaw = 0
				l:open(true)
				l.kit.sound("places_door_open", l:at(cf(0, 4, 0)).Position)
			end
			local p: Vector3 = a.pos
			a.pos = p:Lerp(MAT, 1 - exp(-dt * 5))
			a.yaw += (look(a.pos, who) - a.yaw) * (1 - exp(-dt * 7))
			-- arms wide open, and they stay open until it lies in them
			local h = f.hugging
			if not h then
				f.hugging = { kid = { gone = false }, t = 0, yaw = 0 }
			elseif not h.held then
				h.t = math.min(h.t, 0.44)
			end
			l:stand(f, cf(a.pos) * ang(0, a.yaw, 0))
		elseif a.pos and not a.done then
			-- they went away again
			f.hugging = nil
			a.pos = nil
			l:stand(f, cf(-2.3, 0, 0.9))
		end
		return
	end
	local was: number = a.t
	a.t += dt
	local t: number = a.t
	local function at(x: number): boolean
		return was < x and t >= x
	end
	if t < IN then
		local p: Vector3 = a.pos
		a.pos = p:Lerp(a.to, 1 - exp(-dt * 6))
		-- a slow turn from side to side while she rocks it
		local rock = sin((t - ROCK) * 1.9) * 0.16 * ease((t - ROCK) / 0.6)
		l:stand(f, cf(a.pos) * ang(0, a.yaw + rock, 0))
	end
	if at(0.9) and l.small ~= nil and l.small.walk ~= nil then
		-- the little one comes to see who it is
		local s: any = l.small
		s:walk({ l:at(cf(1.1, 0, 1)).Position }, function()
			l:stand(s, cf(1.1, 0, 1) * ang(0, -0.9, 0))
		end)
	end
	if at(IN) then
		(f :: any):walk({ l:at(cf(-0.4, 0, -1.2)).Position, l:at(cf(-1.4, 0, -5.4)).Position })
		if l.small ~= nil and l.small.walk ~= nil then
			(l.small :: any):walk({ l:at(cf(0.7, 0, -0.6)).Position, l:at(cf(1.8, 0, -6)).Position })
		end
	end
	if at(SHUT) then
		l:open(false)
	end
	if at(LIGHT) then
		local kid = a.kid;
		(f :: any):hold(nil)
		if not kid.gone then
			a.how.destroy(kid)
		end
		l:hide()
		a.t, a.pos, a.done = nil, nil, true
		local w = l.bed
		if w and not a.pane then
			local t0 = window(w.kind, w.w, w.h)
			if t0 then
				local p = t0:Clone()
				p.CFrame = l:at(w.at * cf(p:GetAttribute("Offset") :: Vector3))
				p.Transparency = 1
				p.Parent = l.model
				a.pane, a.lit = p, 0
				a.light = l:light((w.at * cf(0, 0, 2.4)).Position, 15, 0)
				table.remove(l.lamps)
				l.kit.sound("places_cord", p.Position)
			end
		end
	end
end

Arms.DOOR = BusPlan.FRONT_DOOR
return Arms
