--!strict
-- The Tester and the measurement run must resolve the same sign aliases and voice variants.
local Catalog = require(script.Parent.Catalog)
local Kit = require(script.Parent.Parent.SoundKit)
local Noise = require(script.Parent.Parent.Ui.Noise)
local Voices = require(script.Parent.Parent.Folk.Sounds)
local Night = require(script.Parent.Night)
local Desk = require(script.Parent.Desk)

export type Cue = { name: string, group: string, bed: boolean, book: string, key: string, level: number }
local Reel = {}
local list: { Cue } = {}
Reel.list = list

-- A representative driving level for each solo loop, before distance and room attenuation.
local levels: { [string]: number } = {
	playground = 0.095,
	doves = 0.085,
	cobbles = 0.10,
	timber = 0.115,
	neon = 0.09,
	transformer = 0.14,
	burner = 0.19,
	diesel = 0.105,
	motor = 0.15,
	exhaust = 0.23,
	wheels = 0.30,
	windows = 0.06,
	rattle = 0.07,
	rainroof = 0.16,
	rainground = 0.2,
	wind = 0.07,
	gusts = 0.15,
	howl = 0.09,
	storm = 0.28,
	river = 0.16,
	hull = 0.065,
	underwater = 0.065,
	hall = 0.07,
	fields = 0.13,
	crickets = 0.086,
	fire = 0.13,
	walla = 0.07,
}
for _, group in Catalog.order do
	for name in string.gmatch(Catalog.beds[group] or "", "[%w_]+") do
		table.insert(list, { name = name, group = group, bed = true, book = "bus", key = name, level = levels[name] })
	end
	for name in string.gmatch(Catalog.events[group] or "", "[%w_]+") do
		local alias = Noise[name]
		table.insert(list, {
			name = name,
			group = group,
			bed = false,
			book = "bus",
			key = if alias then alias[1] else name,
			level = if alias then alias[2] else 1,
		})
	end
	if group == "Voices" then
		for _, key in Voices.names do
			table.insert(
				list,
				{ name = "folk/" .. key, group = group, bed = false, book = "folk", key = key, level = 1 }
			)
		end
	end
end

function Reel.play(cue: Cue, tap: Instance, channel: Desk.Channel?): AudioPlayer?
	if cue.bed then
		return Night.beds[cue.name].solo(tap, cue.level)
	end
	Kit.audition(cue.book, cue.key, cue.level, tap, channel)
	return nil
end

return Reel
