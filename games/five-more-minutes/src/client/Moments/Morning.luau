--!strict
--[[ Waking up, frame by frame. With something in your hands: the land is pulled through them, you go up through the sheet, the
blanket is thrown back, you sit there holding it; a second of silence; then it begins to live. Without: her blanket closes over
your eyes and opens on your own room.
  Morning.begin(o)            o = { eye, body, kind?, origin, slot, t, away = figures of the dream, thing? }
  Morning.body(s) -> CFrame   where your body is, s = seconds since the alarm (written for 5, or 2.8 without a thing)
  Morning.step(s, dt, room) -> CFrame, fov
  Morning.over()              you are home
  Morning.arms                what your hands hold on the way, for Bodies.arms
  Morning.on.land / bring / live      called once each: the land is gone; the thing is in the room; it wakes up ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local AtHome = require(Client.Look.AtHome)
local Make = require(Client.Look.Make)
local Room = require(Client.Look.Room)
local Things = require(Client.Look.Things)
local Place = require(ReplicatedStorage.Shared.Place)
local Sound = require(Client.Sound)
local Down = require(script.Parent.Down)
local Evening = require(script.Parent.Evening)
local Flaps = require(script.Parent.Flaps)
local Gather = require(script.Parent.Gather)

local Morning = {}
Morning.on = { land = function() end, bring = function(_: string) end, live = function(_: string) end }
Morning.arms = nil :: { [number]: any }?
Morning.held = false

type Begin = {
	eye: CFrame,
	body: CFrame,
	kind: string?,
	origin: Vector3,
	slot: number,
	t: number,
	away: { Model },
	thing: Model?,
}
local now: Begin? = nil
local thing: Model? = nil
local size = 1
local done: { [string]: boolean } = {}
local clamp = math.clamp
local function smooth(k: number): number
	k = clamp(k, 0, 1)
	return k * k * (3 - 2 * k)
end
local function once(name: string): boolean
	if done[name] then
		return false
	end
	done[name] = true
	return true
end

-- from over your head down into your arms
local function carried(body: CFrame, k: number): CFrame
	local high, low = Vector3.new(0, size + 2.5, -0.3), Vector3.new(0, 0.7 + size * 0.45, -1.3 - size * 0.8)
	return body * CFrame.new(high:Lerp(low, k))
end
local function ring(body: CFrame): Vector3
	return (body * CFrame.new(0, -0.4, -1 - size * 0.6)).Position
end
-- on your lap, on the blanket
local function lap(b: Begin): CFrame
	local bed = Place.Beds[b.slot]
	return CFrame.new(b.origin + bed + Vector3.new(0, Place.RoomY + 3.55 + size, 0.75 + size * 0.35))
end

function Morning.begin(o: Begin)
	now = o
	done = {}
	Morning.held = o.kind ~= nil
	Morning.arms = nil
	if o.kind then
		size = Things.size[o.kind] or 1
		local old = o.thing
		local mine = if old then old:Clone() else Things.build(o.kind)
		if old then
			old.Parent = nil
		end
		mine.Parent = workspace
		thing = mine
		Morning.arms = { [1] = { by = { Players.LocalPlayer.UserId }, model = mine, id = o.kind } }
		for i = 1, 4 do
			Flaps.tuck(i, 0)
		end
		Gather.begin(o.origin, o.t, ring(o.body), o.away)
	else
		for i = 1, 4 do
			Flaps.tuck(i, 1.35)
		end
	end
end

function Morning.body(s: number): CFrame?
	local b = now
	if not b then
		return nil
	end
	local seat = Place.seat(b.slot) + b.origin
	if not b.kind then
		return if s < 0.55 then nil else seat
	end
	if s >= Evening.SEAT then
		return seat
	end
	local _, yaw = b.body:ToOrientation()
	-- turned a little by the pull of the cloth
	return CFrame.new(Evening.body(s, b.body.Position))
		* CFrame.Angles(0.12 * math.sin(smooth(s / 1.6) * math.pi), yaw * (1 - smooth((s - 0.4) / 1.6)), 0)
end

local function drop()
	if thing then
		thing:Destroy()
		thing = nil
	end
	Morning.arms = nil
end

function Morning.step(s: number, dt: number, room: Vector3): (CFrame, number)
	local b = now :: Begin
	local cf, fov = Evening.wake(b.eye, s, b.body.Position, room, b.kind ~= nil)
	local kind = b.kind
	if not kind then
		if s > 0.6 and once("land") then
			Morning.on.land()
		end
		if s > 1.3 and once("open") then
			Sound.place("room")
			Sound.play("cloth")
			for i = 1, 4 do
				Flaps.tuck(i, 0)
			end
		end
		return cf, fov
	end
	local body = Morning.body(s) :: CFrame
	if s > Evening.GATHER - 0.4 and once("down") then
		Down.burst(46)
	end
	Down.step(dt, ring(body))
	if s < Evening.GATHER + 0.1 then
		Gather.step(Evening.pull(s), ring(body), s)
	elseif once("land") then
		Morning.on.land()
	end
	if s < Evening.SEAT then
		if thing then
			local cf2 = carried(body, smooth(s / 0.7))
			Make.move(
				thing,
				cf2 * CFrame.Angles(0, math.sin(s * 2) * 0.25, 0.1 * math.sin(s * 9) * (1 - smooth(s / 1.5)))
			)
		end
	elseif s < Evening.LIVE then
		if once("bring") then
			drop()
			Morning.on.bring(kind)
			Sound.play("cloth")
			local m = Room.folder:FindFirstChild(kind)
			if m and m:IsA("Model") then
				Morning.arms = { [1] = { by = { Players.LocalPlayer.UserId }, model = m, id = kind } }
			end
		end
		-- quite still; only at the end it stirs
		local stir = smooth((s - Evening.LIVE + 0.42) / 0.3)
		AtHome.bring(
			kind,
			lap(b)
				* CFrame.new(0, 0.12 * stir * math.abs(math.sin(s * 21)), 0)
				* CFrame.Angles(0, math.pi, 0.09 * stir * math.sin(s * 42)),
			1
		)
	elseif once("live") then
		Morning.arms = nil
		AtHome.bring(kind, lap(b) * CFrame.Angles(0, math.pi, 0), 1.15)
		Sound.place("room")
		Morning.on.live(kind)
	end
	return cf, fov
end

function Morning.over()
	Down.step(99, Vector3.zero)
	drop()
	now = nil
end

return Morning
