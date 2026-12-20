--!strict
-- Ping-tolerant catch resolution. Pure: every clock value is server time in seconds.
-- The client stamps its press with its synced server clock. The server trusts that stamp only
-- inside [received - rtt/2 - skew, received], so a lying client gains at most `skew`.

export type CatchConfig = {
	EarlyWindow: number,
	BaseLateGrace: number,
	RttFactor: number,
	RttCap: number,
	PerfectWindow: number,
	WhiffLockout: number,
	ClockSkew: number,
	DeadlineMargin: number,
	DeadlineCap: number,
}

export type Outcome = "perfect" | "catch" | "early" | "late" | "locked"

export type Press = {
	at: number, -- estimated press time (server clock)
	consumed: boolean,
}

local Catch = {}

-- Extra lateness forgiven for a given round-trip time.
function Catch.lateGrace(cfg: CatchConfig, rtt: number): number
	return cfg.BaseLateGrace + math.min(math.max(rtt, 0), cfg.RttCap) * cfg.RttFactor
end

-- Best estimate of when the player really pressed, given their claimed stamp and arrival time.
function Catch.estimatePress(cfg: CatchConfig, claimed: number?, received: number, rtt: number): number
	local oneWay = math.max(rtt, 0) / 2
	local lowest = received - oneWay - cfg.ClockSkew
	if claimed == nil then
		return received - oneWay
	end
	return math.clamp(claimed, lowest, received)
end

-- When the server stops waiting for a late press and applies the hit.
function Catch.deadline(cfg: CatchConfig, impactAt: number, rtt: number): number
	local hold = Catch.lateGrace(cfg, rtt) + math.max(rtt, 0) / 2 + cfg.DeadlineMargin
	return impactAt + math.min(hold, cfg.DeadlineCap)
end

-- Resolve one press against one impact. extraEarly lets perks widen the early side.
function Catch.resolve(cfg: CatchConfig, impactAt: number, pressAt: number, rtt: number, extraEarly: number?): Outcome
	local lateness = pressAt - impactAt
	if lateness < -(cfg.EarlyWindow + (extraEarly or 0)) then
		return "early"
	end
	if lateness > Catch.lateGrace(cfg, rtt) then
		return "late"
	end
	if math.abs(lateness) <= cfg.PerfectWindow then
		return "perfect"
	end
	return "catch"
end

function Catch.isCatch(outcome: Outcome): boolean
	return outcome == "perfect" or outcome == "catch"
end

-- Can a new press start? An unconsumed earlier press locks catching for WhiffLockout after its window.
function Catch.canPress(cfg: CatchConfig, previous: Press?, now: number, extraLockout: number?): boolean
	if previous == nil or previous.consumed then
		return true
	end
	local windowEnd = previous.at + cfg.EarlyWindow
	if now <= windowEnd then
		-- still inside the previous press's live window: re-pressing does nothing new
		return false
	end
	return now >= windowEnd + cfg.WhiffLockout + (extraLockout or 0)
end

-- Full pipeline used by the server and by the spec: one press from a client at a given lateness.
function Catch.simulateNetworked(
	cfg: CatchConfig,
	impactAt: number,
	trueLateness: number,
	rtt: number,
	claimOffset: number?
): (Outcome, boolean)
	local pressAt = impactAt + trueLateness
	local received = pressAt + rtt / 2
	local claimed = pressAt + (claimOffset or 0)
	local estimate = Catch.estimatePress(cfg, claimed, received, rtt)
	-- the server ignores presses that arrive after it has applied the hit
	local inTime = received <= Catch.deadline(cfg, impactAt, rtt)
	if not inTime then
		return "late", false
	end
	return Catch.resolve(cfg, impactAt, estimate, rtt), true
end

return Catch
