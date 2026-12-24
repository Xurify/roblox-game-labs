--!strict
--[[ Claim: which server may write a player's save. Somebody who leaves and joins again at once is on a new server while
the old one still has something to write; without this the old one could put an old save over a new one.
A saved record is { owner = server id or nil, data = profile }. Save uses these three inside UpdateAsync, so each one
only looks at what it is given and may run twice. ]]
local Claim = {}

export type Record = { owner: string?, data: any }

local function read(raw: any): Record
	if type(raw) ~= "table" then
		return { data = nil }
	end
	return { owner = if type(raw.owner) == "string" then raw.owner else nil, data = raw.data }
end

-- the server `me` wants the save. nil: another server still has it. `force`: it had time enough, it must be gone
function Claim.take(raw: any, me: string, force: boolean): Record?
	local r = read(raw)
	if r.owner and r.owner ~= me and not force then
		return nil
	end
	return { owner = me, data = r.data }
end

-- writes, and with `last` lets go. nil: the save belongs to another server now, nothing may be written
function Claim.put(raw: any, me: string, data: any, last: boolean): Record?
	if read(raw).owner ~= me then
		return nil
	end
	return { owner = if last then nil else me, data = data }
end

-- lets go without writing
function Claim.free(raw: any, me: string): Record?
	local r = read(raw)
	return if r.owner == me then { data = r.data } else nil
end

return Claim
