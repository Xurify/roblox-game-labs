--!strict
-- The leviathan heaves out of the cloud sea, arcs over beside the ship and dives back in.

local ChaseCam = require(script.Parent.ChaseCam)
local Env = require(script.Parent.Env)
local Fx = require(script.Parent.Fx)
local Motion = require(script.Parent.Kit.Motion)
local Sfx = require(script.Parent.Kit.Sfx)
local Sounds = require(script.Parent.Sounds)

local Leap = {}

local V = Vector3.new
local C = Color3.fromRGB
local SCALE = 2.5
local SPEED = 105
local HALF = 135 -- half the width of the arc
local busy = false

local function plume(at: Vector3, big: number)
	for ring = 0, 1 do
		Fx.burst(at + V(0, ring * 10, 0), {
			texture = "rbxasset://textures/particles/smoke_main.dds",
			color = C(255, 250, 240),
			color2 = C(255, 214, 196),
			n = 34,
			size = 26 * big,
			grow = 2.4,
			speed = 95 * big,
			life = 3.2,
			drag = 1.6,
			gravity = 26,
			alpha = 0.25,
			spread = if ring == 0 then 80 else 26,
			dir = Vector3.yAxis,
		})
	end
	Fx.burst(at + V(0, 6, 0), {
		color = C(255, 236, 190),
		n = 50,
		size = 3.4,
		speed = 130 * big,
		life = 2.2,
		gravity = 60,
		light = 0.8,
		spread = 50,
		dir = Vector3.yAxis,
	})
end

function Leap.play(payload: any)
	local mid, across = payload.at, payload.across
	if busy or typeof(mid) ~= "Vector3" or typeof(across) ~= "Vector3" then
		return
	end
	local beast = Env.beast(SCALE, nil, 9)
	if not beast then
		return
	end
	busy = true
	local sea = Env.SeaLevel + 4
	local rise = math.max(90, (tonumber(payload.height) or 170) - sea)
	local base = V(mid.X, sea, mid.Z)
	local unit = (HALF + rise) / 2 -- studs of path per radian, near enough
	local span = math.pi * unit
	local function path(s: number): Vector3
		if s <= 0 then
			return base - across * HALF + V(0, s, 0)
		elseif s >= span then
			return base + across * HALF - V(0, s - span, 0)
		end
		local a = s / unit
		return base - across * (math.cos(a) * HALF) + V(0, math.sin(a) * rise, 0)
	end
	local length = 17 * SCALE * 9
	local s = -46
	local up, down, called = false, false, false
	Sfx.play("roar", { at = path(0), vol = 1 })
	Sounds.excite(1)
	Motion.shake(0.25)
	local mist = 0
	Fx.job(function(dt)
		s += SPEED * dt
		beast.pose(path, s, 1)
		local head = path(math.min(s, span))
		if not up and s > -8 then
			up = true
			plume(path(0), 1)
			Sfx.play("breach", { at = path(0), vol = 1 })
			Motion.shake(0.5)
			Motion.kickFov(5)
		end
		if up and not called then
			ChaseCam.look(head)
			if s > span * 0.9 then
				called = true
				ChaseCam.look(nil)
			end
		end
		mist -= dt
		if mist <= 0 and s > 0 and s < span + length then
			mist = 0.16
			-- Cloud pours off its back.
			local tail = math.max(0, s - math.random() * length)
			Fx.puff(path(math.min(tail, span)), 13, 3)
		end
		if not down and s > span then
			down = true
			plume(path(span), 0.8)
			Sfx.play("breach", { at = path(span), vol = 0.8 })
			Motion.shake(0.35)
		end
		if s < span + length + 60 then
			return true
		end
		beast.destroy()
		busy = false
		return false
	end)
end

return Leap
