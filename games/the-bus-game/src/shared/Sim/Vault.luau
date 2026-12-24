--!strict
--[[ Vault: saves that are never lost while this server lives. One writer for each player, always the newest, and a store that
does not answer is asked again until it does. No Roblox globals: store, clock and waiting come from outside (server/Save, specs).

  local v = Vault.new(env)
  v:load(id) -> data?, ok      ok = false: the store could not be read. Play with a new profile, then v:again or v:owe
  v:store(id, data, last?)     last: the player leaves, another server may have the save from now on
  v:again(id, here, got)       asks until the store answers, then got(data?). here() = false: nobody waits for it any more
  v:owe(id, data)              somebody left before their save could be read: what they earned is added to it later
  v:free(id)                   gone before anything was played
  v:flush(seconds)             the server closes: waits until everything is written ]]
local Claim = require("./Claim")

local Vault = {}
Vault.__index = Vault

Vault.TRIES = 6 -- so often another server is asked to let go, 3 seconds apart. After that it must have crashed
Vault.FAILS = 3 -- so often a store that fails is asked before the player plays without it
Vault.TELL = 2 -- so many writes in a row have to fail before the player hears of it
Vault.SLOWEST = 30 -- the longest pause between two tries

export type Env = {
	-- the data store, or nil when it cannot be reached
	open: () -> any?,
	me: string,
	clock: () -> number,
	wait: (number) -> (),
	spawn: (() -> ()) -> (),
	copy: (any) -> any,
	-- what a session earned that began without its save, put on top of that save
	merge: (saved: any, session: any) -> any,
	-- saving this player fails now, or works again
	told: (id: number, ok: boolean) -> (),
	warn: (string) -> (),
}
type Job = { data: any, last: boolean, mark: string? }
export type Vault = {
	env: Env,
	waiting: { [number]: Job },
	writing: { [number]: boolean },
	busy: { [number]: boolean },
	bad: { [number]: boolean },
	closing: boolean,
	marks: number,
	load: (Vault, number) -> (any, boolean),
	store: (Vault, number, any, boolean?) -> (),
	again: (Vault, number, () -> boolean, (any) -> ()) -> (),
	owe: (Vault, number, any) -> (),
	free: (Vault, number) -> (),
	flush: (Vault, number) -> boolean,
}

function Vault.new(env: Env): Vault
	return setmetatable({
		env = env,
		waiting = {},
		writing = {},
		busy = {},
		bad = {},
		closing = false,
		marks = 0,
	}, Vault) :: any
end

local function update(self: Vault, id: number, f: (any) -> any): (boolean, any)
	return pcall(function()
		local s = self.env.open()
		if not s then
			error("there is no data store")
		end
		return s:UpdateAsync("p" .. id, function(raw: any)
			return f(raw), { id }
		end)
	end)
end
local function tell(self: Vault, id: number, ok: boolean)
	if (self.bad[id] == true) == ok then
		self.bad[id] = if ok then nil :: any else true
		self.env.told(id, ok)
	end
end
-- the claim on a save: taken?, the data, did the store answer?
local function take(self: Vault, id: number, force: boolean): (boolean, any, boolean)
	local got: any = nil
	local ok, why = update(self, id, function(raw)
		got = Claim.take(raw, self.env.me, force)
		return got
	end)
	if not ok then
		self.env.warn("save of a player could not be read: " .. tostring(why))
		return false, nil, false
	end
	return got ~= nil, if got then got.data else nil, true
end

function Vault.load(self: Vault, id: number): (any, boolean)
	local env = self.env
	-- somebody who left this same server a moment ago: what is on its way has to arrive first
	local till = env.clock() + 20
	while self.busy[id] and env.clock() < till do
		env.wait(0.2)
	end
	local job = self.waiting[id]
	if job then
		-- the newest is still here, not in the store
		if job.mark then
			self.waiting[id] = nil :: any
			return env.copy(job.data), false
		end
		job.last = false
		return env.copy(job.data), true
	end
	local fails = 0
	for try = 1, Vault.TRIES do
		local mine, data, answered = take(self, id, try == Vault.TRIES)
		if mine then
			return data, true
		end
		if not answered then
			fails += 1
			if fails == Vault.FAILS then
				break
			end
		end
		if try < Vault.TRIES then
			env.wait(if answered then 3 else fails)
		end
	end
	return nil, false
end

local function pause(self: Vault, seconds: number)
	local env = self.env
	local till = env.clock() + seconds
	while env.clock() < till and not self.closing do
		env.wait(0.2)
	end
	if self.closing then
		env.wait(0.5)
	end
end

local function write(self: Vault, id: number)
	local env = self.env
	local fails = 0
	while self.waiting[id] do
		local job = self.waiting[id]
		self.waiting[id] = nil :: any
		self.busy[id] = true
		local held = false -- another server has this save now
		local ok, why = update(self, id, function(raw)
			local r = if job.mark
				then Claim.add(raw, job.mark, job.data, env.merge)
				else Claim.put(raw, env.me, job.data, job.last)
			held = r == nil
			return r
		end)
		self.busy[id] = nil :: any
		if ok and not (held and job.mark) then
			fails = 0
			tell(self, id, true)
		else
			fails += 1
			if not ok then
				env.warn("save of a player could not be written: " .. tostring(why))
			end
			-- something newer may have come meanwhile
			self.waiting[id] = self.waiting[id] or job
			if fails == Vault.TELL then
				tell(self, id, false)
			end
			pause(self, math.min(fails * 2, Vault.SLOWEST))
		end
	end
	self.writing[id] = nil :: any
end
local function queue(self: Vault, id: number, job: Job)
	self.waiting[id] = job
	if not self.writing[id] then
		self.writing[id] = true
		self.env.spawn(function()
			write(self, id)
		end)
	end
end

function Vault.store(self: Vault, id: number, data: any, last: boolean?)
	queue(self, id, { data = self.env.copy(data), last = last == true })
end
function Vault.owe(self: Vault, id: number, data: any)
	self.marks += 1
	queue(self, id, {
		data = self.env.copy(data),
		last = true,
		mark = string.format("%s:%d:%d", self.env.me, id, self.marks),
	})
end

function Vault.again(self: Vault, id: number, here: () -> boolean, got: (any) -> ())
	local env = self.env
	tell(self, id, false)
	env.spawn(function()
		local gap, refused = 4, 0
		while true do
			env.wait(gap)
			if not here() then
				self.bad[id] = nil :: any
				return
			end
			local mine, data, answered = take(self, id, refused >= Vault.TRIES - 1)
			if mine then
				if here() then
					got(data)
					tell(self, id, true)
				else
					self.bad[id] = nil :: any
					self:free(id)
				end
				return
			end
			refused += if answered then 1 else 0
			gap = if answered then 3 else math.min(gap * 1.5, Vault.SLOWEST)
		end
	end)
end

function Vault.free(self: Vault, id: number)
	update(self, id, function(raw)
		return Claim.free(raw, self.env.me)
	end)
end

function Vault.flush(self: Vault, seconds: number): boolean
	self.closing = true
	local till = self.env.clock() + seconds
	while next(self.writing) and self.env.clock() < till do
		self.env.wait(0.2)
	end
	return next(self.writing) == nil
end

return Vault
