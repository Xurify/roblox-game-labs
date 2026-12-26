--!strict
--[[ Record: how far you got, and how far you got with exactly these friends (docs/decisions-endless.md). No Roblox globals.
A crew is remembered by a short number made of the players' ids: the save never holds who they were.
  Record.key(users) -> string?          nil: alone, there is only your own record
  Record.best(crews, key) -> trip       0 = never
  Record.keep(crews, key, trip) -> new? the newest last, never more than MOST
  Record.join(a, b), Record.read(raw) ]]
local Record = {}

Record.MOST = 20

function Record.key(users: { number }): string?
	if #users < 2 then
		return nil
	end
	local sorted = table.clone(users)
	table.sort(sorted)
	local h = 5381
	for _, user in sorted do
		-- digit by digit, so that an id may be as long as it likes
		for _, c in { string.byte(string.format("%.0f,", user), 1, -1) } do
			h = (h * 33 + c) % 2147483647
		end
	end
	return string.format("%d", h)
end
local function split(text: any): (string?, number)
	if type(text) ~= "string" or #text > 24 then
		return nil, 0
	end
	local key, trip = string.match(text, "^(%d+):(%d+)$")
	return key, math.min(tonumber(trip) or 0, 1e6)
end
function Record.best(crews: { string }, key: string?): number
	for _, text in crews do
		local k, trip = split(text)
		if k and k == key then
			return trip
		end
	end
	return 0
end
function Record.keep(crews: { string }, key: string?, trip: number): boolean
	if not key or trip < 1 then
		return false
	end
	local best = Record.best(crews, key)
	for i = #crews, 1, -1 do
		if split(crews[i]) == key then
			table.remove(crews, i)
		end
	end
	table.insert(crews, key .. ":" .. string.format("%d", math.max(best, trip)))
	while #crews > Record.MOST do
		table.remove(crews, 1)
	end
	return trip > best
end
function Record.join(a: { string }, b: { string }): { string }
	local list = table.clone(a)
	for _, text in b do
		local key, trip = split(text)
		Record.keep(list, key, trip)
	end
	return list
end
function Record.read(raw: any): { string }
	local list = {}
	if type(raw) == "table" then
		for i = math.max(1, #raw - Record.MOST + 1), #raw do
			local key, trip = split(raw[i])
			Record.keep(list, key, trip)
		end
	end
	return list
end

return Record
