--!strict
-- The one client entry point. Main uses has/play/at, Moments feeds the live ride after its camera step.
local Kit = require(script.Parent.SoundKit)
local Desk = require(script.Parent.Sounds.Desk)
local Library = require(script.Parent.Sounds.Library)
local Trip = require(script.Parent.Sounds.Night)
local Recipes = require(script.Parent.Sounds.Recipes)
local Ears = require(script.Parent.Road.Ears)
local Hook = require(script.Parent.Moments.Hook)

local Sound = {}
local me = game:GetService("Players").LocalPlayer
local function setting(key: string, default: number, set: (number) -> ())
	local function change()
		local value = me:GetAttribute("Volume_" .. key)
		set(if type(value) == "number" then math.clamp(value, 0, 1) else default)
	end
	me:GetAttributeChangedSignal("Volume_" .. key):Connect(change)
	change()
end
-- The owner had the knob at a third (2.75 * 0.35 = 0.96) and it was still "way too loud and kinda harsh" (25 December 2026). Half
-- way, where it starts, is now 0.89, and the softeners in Sounds/Desk take about 10 dB of what was heard then
setting("sound", 0.5, function(v)
	Desk.level(2.2 * v ^ 1.3)
end)
for _, bus in require(script.Parent.Sounds.Catalog).order do
	setting(string.lower(bus), if bus == "Voices" then 0.8 else 1, function(v)
		Kit.volume(bus, v)
	end)
end
local Sfx = Kit.book("bus")
Sfx.setup(Library.CUTS, Recipes)
Sound.names = {} :: { string }
for name in Recipes do
	table.insert(Sound.names, name)
end
table.sort(Sound.names)

local function say(name: string, at: Vector3?, volume: number?, pitch: number?)
	if name == "bump" then
		Trip.shake(1)
	end
	Sfx.play(name, { at = at, vol = volume, pitch = pitch })
end

function Sound.play(name: string, volume: number?)
	say(name, nil, volume)
end
Sound.at = say
Sound.has = Sfx.has
Sound.report = Sfx.report
Sound.hush = Kit.duck
Sound.kit = Kit
Sound.desk = Desk
Sound.trip = Trip
Sound.night = Trip -- lab/sound_probe

local waited = 0
function Sound.step(dt: number, ride: any)
	waited += dt
	if waited < 1 / 62 then
		return
	end
	local elapsed = waited
	waited = 0
	Kit.step(elapsed)
	local now = ride.now()
	if now.state then
		local road = Hook.deps.road
		Trip.step(say, elapsed, now, road.pull or 0)
	end
end

Ears.on = function(name: string, at: Vector3?)
	say(name, at)
end

-- The Tapper supplies the timing with his finger. Play just one knock per contact.
local Folk = require(script.Parent.Folk)
local Voices = require(script.Parent.Folk.Sounds)
local special = {
	knock = "folk_knock",
	hm = "say_mrg",
	sigh = "folk_sigh",
	marge_glass = "marge_glass",
	marge_cord = "marge_cord",
	asleep = "kid_snore",
	frozen = "kid_shiver",
	sick = "kid_sniff",
	yawn = "kid_yawn",
	dry = "kid_ask",
	hot = "kid_ask",
	angry = "folk_sigh",
	toilet = "kid_whimper",
	sneeze = "folk_sneeze",
	plop = "folk_plop",
	puff = "folk_puff",
	splat = "folk_splat",
	giggle = "folk_giggle",
} :: { [string]: string }
Voices.radio = function(at: Vector3, volume: number)
	say("radio_crackle", at, volume)
end
Folk.hear = function(name: string, at: Vector3?, volume: number?)
	local what = string.sub(name, 6)
	local voice, action = string.match(what, "^(%w*)_(.+)$")
	local cue = special[what] or special[action or ""]
	if cue then
		say(cue, at, volume)
	elseif at then
		Voices.kid(action or what, voice or "", at, volume)
	end
end
Hook.start(Sound)
task.spawn(Kit.preload, 20)
return Sound
