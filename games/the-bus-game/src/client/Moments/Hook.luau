--!strict
--[[ Hook: puts the moments and the sound into the running game. Main and Ride are not mine, so this stands in between: it hears
what Ride hears, just before and just after it, and moves the camera before Ride hangs the paws on it.
  Hook.start(sound)      once, before Ride.start (Sound.luau does it as soon as Main asks for the sound)
  Hook.deps              what Main gave to Ride: bus, road, storm, crew ...
  Hook.shop, Hook.places Lou's hall, and the places that are built (newest last) ]]
local Client = script.Parent.Parent
local Moments = require(script.Parent)
local Ride = require(Client.Ride) :: any

local Hook = {}
Hook.deps = nil :: any
Hook.shop = nil :: any
Hook.places = {} :: { any }

local warned: { [string]: boolean } = {}
local function guard(what: string, f: any, ...: any): any
	if type(f) ~= "function" then
		return nil
	end
	local ok, back = pcall(f, ...)
	if not ok and not warned[what .. tostring(back)] then
		warned[what .. tostring(back)] = true
		warn("moments " .. what .. ": " .. tostring(back))
	end
	return if ok then back else nil
end
Hook.guard = guard

function Hook.start(sound: any)
	local Scenes = (require :: any)(script.Parent.Scenes)
	local start, hear, step = Ride.start, Ride.hear, Ride.step
	Ride.start = function(deps: any)
		Hook.deps = deps
		local places = deps.places
		deps.places = setmetatable({
			workshop = function(kit: any): any
				Hook.shop = places.workshop(kit)
				return Hook.shop
			end,
			new = function(...: any): any
				local place = places.new(...)
				table.insert(Hook.places, place)
				if #Hook.places > 3 then
					table.remove(Hook.places, 1)
				end
				return place
			end,
		}, { __index = places })
		guard("before", Scenes.before, Hook, Ride, sound)
		start(deps)
		guard("start", Scenes.start)
	end
	Ride.moment = function(name: string, data: any?): number
		local seconds = guard(name, Scenes.moment, name, data)
		return if type(seconds) == "number" then seconds else 0
	end
	Ride.hear = function(topic: string, data: any)
		hear(topic, data)
		guard("hear " .. topic, Scenes.hear, topic, data)
	end
	Ride.step = function(dt: number)
		guard("camera", Moments.step, dt)
		step(dt)
		guard("step", Scenes.step, dt)
		if sound then
			guard("sound", sound.step, dt, Ride)
		end
	end
end

return Hook
