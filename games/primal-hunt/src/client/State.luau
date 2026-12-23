--!strict
-- What the client knows: my profile, the last word from the server about the hunt, and who I am in it.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 20) :: any
local Config = require(Shared.Config) :: any
local Remotes = ReplicatedStorage:WaitForChild("Remotes", 20) :: any
local Action = Remotes:WaitForChild("Action", 20) :: RemoteEvent
local Push = Remotes:WaitForChild("Push", 20) :: RemoteEvent
local Snapshot = Remotes:WaitForChild("Snapshot", 20) :: RemoteEvent

local State = {}

State.Config = Config
State.profile = nil :: any
State.welcome = nil :: any -- one quiet word from the server, kept until the title has cleared
State.snap = nil :: any
State.snapAt = 0
State.place = "yard" -- yard | hunt | results
State.side = "hunter"
State.role = "Snarer"
State.actorId = ""
State.fuel = 100
State.cds = {} :: { [string]: { left: number, at: number, full: number } }
State.gliding = false
-- Beasts that are gathering themselves for a leap, by id: { id, at, radius, mark, inside }
State.coils = {} :: { [string]: any }

local listeners: { [string]: { (any) -> () } } = {}

function State.on(kind: string, fn: (any) -> ())
	listeners[kind] = listeners[kind] or {}
	table.insert(listeners[kind], fn)
end

function State.emit(kind: string, msg: any?)
	for _, fn in listeners[kind] or {} do
		task.spawn(fn, msg)
	end
end

function State.send(action: string, body: { [string]: any }?)
	local msg: { [string]: any } = body or {}
	msg.action = action
	Action:FireServer(msg)
end

-- The leap that matters to somebody standing here: the one that would land closest.
function State.threat(feet: Vector3): any
	local best, gap = nil, math.huge
	for _, coil in State.coils do
		local d = (coil.at - feet).Magnitude
		if coil.mark and d < gap then
			best, gap = coil, d
		end
	end
	return best
end

-- The hunter you wear, also while you play as the beast.
function State.mask(): string
	if Config.Roles[State.role] then
		return State.role
	end
	local worn = State.profile and State.profile.preferredRole
	return if worn and Config.Roles[worn] then worn else "Snarer"
end

function State.inHunt(): boolean
	return State.place == "hunt"
end

function State.hunter(id: string?): any
	for _, h in (State.snap and State.snap.hunters) or {} do
		if h.id == (id or State.actorId) then
			return h
		end
	end
	return nil
end

function State.monster(id: string?): any
	for _, m in (State.snap and State.snap.monsters) or {} do
		if id == nil or m.id == id then
			return m
		end
	end
	return nil
end

function State.mine(): any
	if State.side == "monster" then
		return State.monster(State.actorId)
	end
	return State.hunter()
end

-- Seconds until an ability is ready again, and how long the whole wait was.
function State.cooldown(name: string): (number, number)
	local c = State.cds[name]
	if not c then
		return 0, 1
	end
	return math.max(0, c.left - (os.clock() - c.at)), c.full
end

function State.abilities(): { [string]: any }
	if State.side == "monster" then
		return Config.Species[State.role].Abilities
	end
	return Config.Roles[State.role].Abilities
end

function State.color3(c: any): Color3
	return if type(c) == "table" then Color3.new(c[1], c[2], c[3]) else Color3.fromHex("EADFC8")
end

function State.start()
	Push.OnClientEvent:Connect(function(msg: any)
		if type(msg) ~= "table" or type(msg.kind) ~= "string" then
			return
		end
		if msg.kind == "profile" then
			msg.heard = os.clock()
			State.profile = msg
			if State.place ~= "hunt" and msg.preferredRole then
				State.role = if State.place == "yard" then msg.preferredRole else State.role
			end
		elseif msg.kind == "welcome" then
			State.welcome = msg
		elseif msg.kind == "joinedMatch" then
			State.side = msg.side or "hunter"
			State.role = msg.role or "Snarer"
			State.actorId = msg.actorId or ""
			State.place = "hunt"
			table.clear(State.cds)
		elseif msg.kind == "results" then
			State.place = "results"
		elseif msg.kind == "returnedToLodge" then
			State.place = "yard"
			State.side = "hunter"
			State.snap = nil
			State.role = (State.profile and State.profile.preferredRole) or "Snarer"
		elseif msg.kind == "fx" and type(msg.ev) == "table" then
			State.emit("fx:" .. tostring(msg.ev.kind), msg.ev)
			return
		end
		State.emit(msg.kind, msg)
	end)
	Snapshot.OnClientEvent:Connect(function(snap: any)
		State.snap = snap
		State.snapAt = os.clock()
		local me = snap.members and snap.members[tostring(Players.LocalPlayer.UserId)]
		if me then
			State.fuel = me.fuel
			local kit = State.abilities()
			for name, left in me.cds do
				local old = State.cds[name]
				if left > 0 or old then
					State.cds[name] =
						{ left = left, at = os.clock(), full = (kit[name] and kit[name].Cooldown) or math.max(left, 1) }
				end
			end
		end
		State.emit("snapshot", snap)
	end)
	State.send("sync")
end

return State
