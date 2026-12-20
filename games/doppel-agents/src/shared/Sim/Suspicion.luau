--!strict
-- Heat: how suspicious a spy looks. Tells (sprinting, trespassing, hacking, cracking)
-- raise it, faster under security eyes; calm behaviour decays it. At max heat the spy
-- is exposed: disguise drops, silhouette pinged, turrets wake.

export type Tuning = {
	Max: number,
	DecayPerSecond: number,
	SprintPerSecond: number,
	TrespassPerSecond: number,
	WatcherPerSecond: number,
	HackPerSecond: number,
	CrackPerSecond: number,
	ExposeSeconds: number,
	AfterExposeValue: number,
}

export type State = { heat: number, exposed: number }

export type Inputs = {
	sprinting: boolean,
	trespassing: boolean,
	hacking: boolean,
	cracking: boolean,
	watchers: number, -- security NPCs within watch radius
	sprintMul: number, -- agent perk (Lark builds less heat sprinting)
}

local Suspicion = {}

function Suspicion.new(): State
	return { heat = 0, exposed = 0 }
end

-- Returns "exposed" on the tick heat maxes out, "cleared" when exposure ends, else nil.
function Suspicion.step(s: State, i: Inputs, dt: number, t: Tuning): string?
	if s.exposed > 0 then
		s.exposed -= dt
		if s.exposed <= 0 then
			s.exposed = 0
			s.heat = t.AfterExposeValue
			return "cleared"
		end
		return nil
	end
	local rate = 0
	if i.sprinting then
		rate += t.SprintPerSecond * i.sprintMul
	end
	if i.trespassing then
		rate += t.TrespassPerSecond
	end
	if i.hacking then
		rate += t.HackPerSecond
	end
	if i.cracking then
		rate += t.CrackPerSecond
	end
	if rate > 0 then
		rate += t.WatcherPerSecond * i.watchers
		s.heat += rate * dt
	else
		s.heat -= t.DecayPerSecond * dt
	end
	s.heat = math.clamp(s.heat, 0, t.Max)
	if s.heat >= t.Max then
		s.exposed = t.ExposeSeconds
		return "exposed"
	end
	return nil
end

-- Instant heat (loud shot, gadget use, tranq on an NPC). Returns "exposed" if it maxes.
function Suspicion.bump(s: State, amount: number, t: Tuning): string?
	if s.exposed > 0 then
		s.exposed = t.ExposeSeconds
		return nil
	end
	s.heat = math.clamp(s.heat + amount, 0, t.Max)
	if s.heat >= t.Max then
		s.exposed = t.ExposeSeconds
		return "exposed"
	end
	return nil
end

-- A decoy hologram draws eyes away.
function Suspicion.cool(s: State, amount: number)
	if s.exposed <= 0 then
		s.heat = math.max(0, s.heat - amount)
	end
end

return Suspicion
