--!strict
-- Costume Workshop: pay coins, wait real time (30 min or overnight), collect a lucky outfit roll.

export type JobCfg = { name: string, seconds: number, cost: number, luck: number }
export type Job = { job: string, startedAt: number, readyAt: number, luck: number }

local Workshop = {}

function Workshop.canStart(jobs: { Job }, slots: number, coins: number, cfg: JobCfg?): (boolean, string?)
	if cfg == nil then
		return false, "unknown job"
	end
	if #jobs >= slots then
		return false, "all benches busy"
	end
	if coins < cfg.cost then
		return false, "not enough coins"
	end
	return true, nil
end

function Workshop.start(jobs: { Job }, jobId: string, cfg: JobCfg, now: number): Job
	local j = { job = jobId, startedAt = now, readyAt = now + cfg.seconds, luck = cfg.luck }
	table.insert(jobs, j)
	return j
end

function Workshop.isReady(j: Job, now: number): boolean
	return now >= j.readyAt
end

-- Removes and returns every finished job.
function Workshop.collect(jobs: { Job }, now: number): { Job }
	local done = {}
	for i = #jobs, 1, -1 do
		if Workshop.isReady(jobs[i], now) then
			table.insert(done, 1, table.remove(jobs, i) :: Job)
		end
	end
	return done
end

function Workshop.secondsLeft(j: Job, now: number): number
	return math.max(0, j.readyAt - now)
end

return Workshop
