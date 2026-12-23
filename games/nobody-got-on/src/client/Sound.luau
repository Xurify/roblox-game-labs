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
-- names the game has used so far for something we now know better
local function known(name: string): string
	local t = os.clock()
	if name == "bell" then
		bellAt = t
	elseif name == "brake" and t - bellAt < 0.5 then
		return "cord_brake"
	elseif name == "lampout" then
		-- one after the other from the back: give each its place
		rowOut = if t - rowAt < 1.5 then rowOut + 1 else 1
		rowAt = t
		return "lamps_out_" .. math.min(rowOut, 5)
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
	Sfx.play(known(name), { at = position, vol = volume })
end
local function say(name: string, at: Vector3?, volume: number?, pitch: number?)
	Sfx.play(name, { at = at, vol = volume, pitch = pitch })
end

function Sound.music(_where: string?) end

function Sound.step(dt: number, now: any, road: any, bus: any)
	if now.leg then
		Night.step(say, dt, now, road, if bus and type(bus.door) == "number" then bus.door else 0)
	end
	Kit.step(dt)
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
