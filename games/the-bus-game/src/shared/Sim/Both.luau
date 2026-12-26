--!strict
--[[ Both: each help works alone, slowly, and two together work fast (docs/what-connects.md, the rule at the top). At most two count,
nobody ever makes a job slower, and no job needs two.
Trip's holds ask here how fast a job goes, and whether an empty paw can help with something that needs a tool. ]]
local Both = {}
Both.MOST = 2

export type Helper = { user: number, seconds: number } -- so long this one would need alone

-- the best two of those who hold it, the quicker one first, and how much of the job they do in a second
function Both.rate(who: { Helper }): ({ number }, number)
	table.sort(who, function(a: Helper, b: Helper)
		return if a.seconds == b.seconds then a.user < b.user else a.seconds < b.seconds
	end)
	local by, rate = {}, 0
	for i = 1, math.min(#who, Both.MOST) do
		table.insert(by, who[i].user)
		rate += 1 / who[i].seconds
	end
	return by, rate
end

-- There is only one real extinguisher. A friend with free paws holds the hose, as long as it sprays
function Both.hose(self: any, m: any): number?
	local fire = self.holds.fire
	if not fire or m.item == "alien" or m.item == "kid" then
		return nil
	end
	for user in fire.by do
		local o = self.members[user]
		if o and o ~= m and o.item == "extinguisher" and (self.charge[o.itemId or 0] or 1) > 0.05 then
			m.hoseAt = self.t
			return self.tune.BOTH.HOSE
		end
	end
	return nil
end

return Both
