--!strict
--[[ Sound: everything you hear, all of it real recordings (creator "ProSoundEffects") and licensed music (APM Music).
What plays by itself (engine, rain, wind, landscapes, hall, steps, cups, breath) is in Sounds/Night.luau, what is played when
somebody asks is in Sounds/Recipes.luau, the asset numbers are in Sounds/Library.luau. docs/sounds.md says what each one is,
docs/listen.md how to listen to it.

  Sound.play(name, volume?)            in your ears
  Sound.at(name, position, volume?)    in the world: from there, muffled by what is in between
  Sound.step(dt, now, road, bus)       once a frame, now = Ride.now()
  Sound.music(where?)                  old name, does nothing: the radio stands in the hall and stays there
  Sound.has(name), Sound.names
For the scenes:
  Sound.hush(amount, seconds)          everything but signs and big moments steps back (0 to 1), then comes again
  Sound.quiet(on)                      the engine only purrs
  Sound.wipers(on)                     behind the title
  Sound.ground(name?)                  what people walk on here: wood tin wet stone grass dirt paper; nil = by itself ]]
local Kit = require(script.Parent.SoundKit)
local Desk = require(script.Parent.Sounds.Desk)
local Library = require(script.Parent.Sounds.Library)
local Night = require(script.Parent.Sounds.Night)
local Recipes = require(script.Parent.Sounds.Recipes)

local Sound = {}

local Sfx = Kit.book("bus")
Sfx.setup(Library.CUTS, Recipes)
Sound.names = {} :: { string }
for n in Recipes do
	table.insert(Sound.names, n)
end
table.sort(Sound.names)

local bellAt, rowOut, rowAt = -9, 0, -9
-- a few names mean different things in different moments
local function known(name: string, at: Vector3?): string
	local t = os.clock()
	if name == "bell" then
		bellAt = t
	elseif name == "brake" then
		return if t - bellAt < 0.5 then "cord_brake" elseif Night.coming() then "arrive_brake" else name
	elseif name == "shutter" and at and at.Z > 20 then
		return "hall_shut"
	elseif name == "lampout" then
		if at then
			-- the row it hangs over: 1 = the last one, 5 = right behind you. The tail light and the lamp over the wheel have no row
			local row = math.round((17 - at.Z) / 6.5) + 1
			if at.Z < -13 then
				Night.black()
			end
			return if row >= 1 and row <= 5 then "lamps_out_" .. row else name
		end
		rowOut = if t - rowAt < 1.5 then rowOut + 1 else 1
		rowAt = t
		if rowOut == 7 then
			Night.black()
		end
		return if rowOut <= 5 then "lamps_out_" .. rowOut else name
	elseif name == "bump" then
		Night.shake(1)
	elseif name == "rattle" then
		Night.shake(0.5)
	end
	return name
end

function Sound.has(name: string): boolean
	return Recipes[name] ~= nil
end
function Sound.play(name: string, volume: number?)
	Sfx.play(known(name), { vol = volume })
end
function Sound.at(name: string, position: Vector3, volume: number?)
	Sfx.play(known(name, position), { at = position, vol = volume })
end
local function say(name: string, at: Vector3?, volume: number?, pitch: number?)
	Sfx.play(name, { at = at, vol = volume, pitch = pitch })
end

function Sound.music(_where: string?) end

local waited = 0
function Sound.step(dt: number, now: any, road: any, bus: any)
	-- sixty times a second is enough for the ears, whatever the picture does
	waited += dt
	if waited < 1 / 62 then
		return
	end
	if now.leg then
		Night.step(say, waited, now, road, if bus and type(bus.door) == "number" then bus.door else 0)
	end
	Kit.step(waited)
	waited = 0
end

Sound.hush = Kit.duck
function Sound.quiet(on: boolean)
	Night.quiet = on
end
function Sound.wipers(on: boolean)
	Night.wipers = on
end
function Sound.ground(name: string?)
	Night.ground = name
end

Sound.report = Sfx.report
Sound.kit = Kit
Sound.desk = Desk
Sound.night = Night
task.spawn(Kit.preload, 30)

return Sound
