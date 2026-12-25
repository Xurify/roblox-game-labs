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
	carrying: boolean?,
	chased: boolean?,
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
	if i.carrying and i.watchers > 0 then
		-- Carrying the stolen case heats up under security eyes; when unseen it only slows decay.
		rate += (t :: any).CarryPerSecond or 6
	end
	if i.chased then
		rate += (t :: any).ChasePerSecond or 4
	end
	if rate > 0 then
		rate += t.WatcherPerSecond * i.watchers
		s.heat += rate * dt
	else
		local decayMul = if i.carrying then 0.5 else 1
		s.heat -= t.DecayPerSecond * decayMul * dt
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

export type AccuseResult = {
	hit: boolean,
	cred: number,
	xp: number,
	cool: number,
	heatPenalty: number,
	exposeSeconds: number,
}

-- Accuse a suspected rival: exposing a real spy pays a bounty and cools heat; accusing an innocent spikes heat.
function Suspicion.accuse(targetIsSpy: boolean, targetExposed: boolean, t: any): AccuseResult
	if targetIsSpy and not targetExposed then
		return {
			hit = true,
			cred = t.AccuseHitCred or 40,
			xp = t.AccuseHitXp or 60,
			cool = t.AccuseHitCool or 15,
			heatPenalty = 0,
			exposeSeconds = t.ExposeSeconds or 6,
		}
	end
	return {
		hit = false,
		cred = 0,
		xp = 0,
		cool = 0,
		heatPenalty = t.AccuseMissHeat or 30,
		exposeSeconds = 0,
	}
end

-- Only urgent alerts ("exposed", "down") may show a full banner during an active chase.
function Suspicion.bannerAllowedDuringChase(kind: string, inChase: boolean): boolean
	if not inChase then
		return true
	end
	return kind == "exposed" or kind == "down"
end

return Suspicion
