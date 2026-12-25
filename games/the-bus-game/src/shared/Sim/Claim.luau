--!strict
--[[ Claim: which server may write a player's save. Somebody who leaves and joins again at once is on a new server while
the old one still has something to write; without this the old one could put an old save over a new one.
A saved record is { owner = server id or nil, data = profile }. Save uses these three inside UpdateAsync, so each one
only looks at what it is given and may run twice. ]]
local Claim = {}

export type Record = { owner: string?, data: any, mark: string? } -- mark: the last thing that was added

local function read(raw: any): Record
	if type(raw) ~= "table" then
		return { data = nil }
	end
	return {
		owner = if type(raw.owner) == "string" then raw.owner else nil,
		data = raw.data,
		mark = if type(raw.mark) == "string" then raw.mark else nil,
	}
end

-- the server `me` wants the save. nil: another server still has it. `force`: it had time enough, it must be gone
function Claim.take(raw: any, me: string, force: boolean): Record?
	local r = read(raw)
	if r.owner and r.owner ~= me and not force then
		return nil
	end
	return { owner = me, data = r.data, mark = r.mark }
end

-- writes, and with `last` lets go. nil: the save belongs to another server now, nothing may be written
function Claim.put(raw: any, me: string, data: any, last: boolean): Record?
	local r = read(raw)
	if r.owner ~= me then
		return nil
	end
	return { owner = if last then nil else me, data = data, mark = r.mark }
end

-- lets go without writing
function Claim.free(raw: any, me: string): Record?
	local r = read(raw)
	return if r.owner == me then { data = r.data, mark = r.mark } else nil
end

-- What somebody earned while their save could not be read goes on top of it. nil: a server is playing with that save now,
-- ask again later. `mark`: a try that failed may have arrived all the same, the second one then adds nothing
function Claim.add(raw: any, mark: string, session: any, merge: (any, any) -> any): Record?
	local r = read(raw)
	if r.owner then
		return nil
	end
	return if r.mark == mark then r else { data = merge(r.data, session), mark = mark }
end

return Claim
