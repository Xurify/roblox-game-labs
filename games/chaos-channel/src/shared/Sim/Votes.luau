--!strict
-- Audience votes: eliminated contestants pick the next free event from a short ballot.

type RngLike = { next: (any) -> number }

export type Ballot = {
	options: { string },
	votes: { [string]: string }, -- voter key -> option
	closesAt: number,
}

local Votes = {}

-- Draws `count` distinct options from `pool`.
function Votes.open(pool: { string }, count: number, now: number, duration: number, rng: RngLike): Ballot
	local bag = table.clone(pool)
	local options = {}
	while #options < count and #bag > 0 do
		local i = 1 + math.floor(rng:next() * #bag)
		table.insert(options, table.remove(bag, i) :: string)
	end
	return { options = options, votes = {}, closesAt = now + duration }
end

function Votes.cast(b: Ballot, voter: string, option: string, now: number): boolean
	if now > b.closesAt or not table.find(b.options, option) then
		return false
	end
	b.votes[voter] = option -- a voter may change their mind before close
	return true
end

function Votes.counts(b: Ballot): { [string]: number }
	local c: { [string]: number } = {}
	for _, o in b.options do
		c[o] = 0
	end
	for _, o in b.votes do
		c[o] = (c[o] or 0) + 1
	end
	return c
end

-- Most votes wins; ties (including no votes) are broken at random among the leaders.
function Votes.winner(b: Ballot, rng: RngLike): string
	local c = Votes.counts(b)
	local best, leaders = -1, {}
	for _, o in b.options do
		if c[o] > best then
			best, leaders = c[o], { o }
		elseif c[o] == best then
			table.insert(leaders, o)
		end
	end
	return leaders[1 + math.floor(rng:next() * #leaders)]
end

return Votes
