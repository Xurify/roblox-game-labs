--!strict
-- The first rally: once a rookie has thrown, the nearest rival lobs them an easy ball. Catching it
-- heats it up, and the throw back is a guaranteed knockout. No text wall, just the ball in the air.
local Ctx = require(script.Parent.Ctx)
local Net = require(script.Parent.Net)
local Balls = require(script.Parent.Balls)

type Fighter = Ctx.Fighter
type State = { f: Fighter, stage: string, at: number, tries: number, thrower: Fighter?, catches: number }

local Lesson = {}

local active: { [string]: State } = {}

function Lesson.begin(f: Fighter)
	active[f.id] = { f = f, stage = "throw", at = Ctx.now(), tries = 0, thrower = nil, catches = 0 }
	if f.player then
		Net.fx(f.player, "lesson", { stage = "throw" })
	end
end

function Lesson.clear()
	table.clear(active)
end

local function nearestRival(f: Fighter): Fighter?
	local best: Fighter? = nil
	local bestD = math.huge
	for _, o in Ctx.fighters do
		if o.isBot and o.inMatch and not o.ko and not o.curled and Ctx.enemies(f, o) then
			local d = (o.root.Position - f.root.Position).Magnitude
			if d < bestD then
				best, bestD = o, d
			end
		end
	end
	return best
end

function Lesson.step(_dt: number)
	local now = Ctx.now()
	for id, s in active do
		local f = s.f
		if not f.model.Parent or not f.inMatch or not f.player then
			active[id] = nil
			continue
		end
		if f.ko then
			s.at = now
			continue
		end
		local wait = now - s.at
		if s.stage == "throw" then
			if (f.holding == nil and wait > 0.5) or wait > 14 then
				s.stage, s.at = "pick", now
			end
		elseif s.stage == "pick" and wait > 1.6 then
			local rival = nearestRival(f)
			if rival then
				if not rival.holding then
					Balls.give(rival, "standard")
				end
				rival.brain.nextThink = now + 3
				rival.humanoid:MoveTo(rival.root.Position)
				local to = f.root.Position - rival.root.Position
				rival.root.CFrame = CFrame.lookAt(rival.root.Position, rival.root.Position + Vector3.new(to.X, 0, to.Z))
				s.thrower, s.stage, s.at = rival, "windup", now
				Net.fx(f.player, "lesson", { stage = "catch", from = rival.id })
			end
		elseif s.stage == "windup" and wait > 0.8 then
			local rival = s.thrower
			s.catches = f.stats.catches
			if rival and not rival.ko and rival.holding then
				Balls.throw(rival, {
					target = f,
					style = "lob",
					lesson = true,
					speedMul = 0.62,
					windup = 0.3,
					lead = 0.35,
				})
				s.stage, s.at = "flight", now
				s.tries += 1
			else
				s.stage, s.at = "pick", now
			end
		elseif s.stage == "flight" then
			if f.stats.catches > s.catches then
				Net.fx(f.player, "lesson", { stage = "back", from = s.thrower and s.thrower.id })
				active[id] = nil
			elseif wait > 3.4 then
				if s.tries >= 3 then
					Net.fx(f.player, "lesson", { stage = "done" })
					active[id] = nil
				else
					s.stage, s.at = "pick", now
				end
			end
		end
	end
end

return Lesson
