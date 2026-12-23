--!strict
-- The beds under the cues: the valley, the engine of your own Mecha, and one track for each place.
local Sfx = require(script.Parent.Kit.Sfx)

local Audio = {}

local MUSIC = { garage = 0.085, fight = 0.11 }
local birds: Sfx.Loop? = nil
local water: Sfx.Loop? = nil
local engine: Sfx.Loop? = nil
local song: Sfx.Loop? = nil
local fighting = false

local function sing(take: string, vol: number)
	local old = song
	if old then
		old.stop(1.2)
	end
	local s = Sfx.loop(take, "music")
	s.set(vol, nil, 2.5)
	song = s
end

function Audio.start()
	local b, w = Sfx.loop("birds", "amb"), Sfx.loop("water", "amb")
	b.set(0.05, 1, 2)
	w.set(0.035, 0.8, 2)
	birds, water = b, w
	sing("garageMusic", MUSIC.garage)
end

function Audio.mode(fight: boolean)
	if fight == fighting then
		return
	end
	fighting = fight
	sing(if fight then "fightMusic" else "garageMusic", if fight then MUSIC.fight else MUSIC.garage)
	if birds and water then
		-- the birds leave when two giants fight
		birds.set(if fight then 0.012 else 0.05, nil, 1.5)
		water.set(if fight then 0.02 else 0.035, nil, 1.5)
	end
	local e = engine
	if fight then
		engine = Sfx.loop("engine", "world")
	elseif e then
		e.stop(0.6)
		engine = nil
	end
end

-- Your own Mecha under you: faster is higher and louder, taller is lower, and it stops when the Mecha does.
local spun, whirred = 0, 0
function Audio.engine(speed: number, health: number, size: number?, turn: number?)
	local e = engine
	if e == nil then
		return
	end
	if health <= 0 then
		e.set(0, 0.4, 0.9)
		return
	end
	local k = math.clamp(speed / 30, 0, 1)
	local deep = math.clamp(1.05 - 0.17 * (size or 1), 0.6, 1)
	e.set(0.05 + 0.05 * k, deep * (0.85 + 0.35 * k), 0.25)
	-- one servo when you start a turn, not a whine all the way round
	local rate = math.abs(turn or 0)
	if rate > 0.9 and spun <= 0.9 and os.clock() - whirred > 1.6 then
		whirred = os.clock()
		Sfx.play("servo", { pitch = deep })
	end
	spun = rate
end

-- The engine catches at the start of a match.
function Audio.boot(_time: number)
	Sfx.play("boot")
end

return Audio
