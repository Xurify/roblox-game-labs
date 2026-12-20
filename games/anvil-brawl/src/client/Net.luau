--!strict
-- Client side of the remotes: send intents, route server pushes by kind, keep the
-- latest state snapshot and clock.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local remotes = ReplicatedStorage:WaitForChild("Remotes", 10)
local intent = remotes and remotes:WaitForChild("Intent", 10)
local push = remotes and remotes:WaitForChild("Push", 10)

local listeners: { [string]: { (any) -> () } } = {}

Net.state = nil :: any
Net.clock = { fever = false, feverSecs = 0, meteor = false, meteorSecs = 0 } :: any

function Net.send(action: string, payload: any?)
	if intent and intent:IsA("RemoteEvent") then
		intent:FireServer(action, payload)
	end
end

function Net.on(kind: string, fn: (any) -> ())
	local l = listeners[kind]
	if not l then
		l = {}
		listeners[kind] = l
	end
	table.insert(l, fn)
end

local function emit(kind: string, data: any)
	local l = listeners[kind]
	if l then
		for _, fn in l do
			task.spawn(fn, data)
		end
	end
end

function Net.start()
	if not (push and push:IsA("RemoteEvent")) then
		warn("[Anvil Brawl] Push remote missing")
		return
	end
	push.OnClientEvent:Connect(function(kind: string, data: any)
		if kind == "state" then
			Net.state = data
		elseif kind == "clock" then
			Net.clock = data
		end
		emit(kind, data)
	end)
	Net.send("hello")
end

return Net
