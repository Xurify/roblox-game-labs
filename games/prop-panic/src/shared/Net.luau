--!strict
-- Remote lookup shared by server and client. Remotes are declared in
-- default.project.json, so they exist before any script runs.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Net = {}

local function folder(name: string): Instance
	local f = ReplicatedStorage:WaitForChild(name, 10)
	assert(f, "missing ReplicatedStorage." .. name)
	return f
end

local remotes = folder("Remotes")

local function event(name: string): RemoteEvent
	local r = remotes:WaitForChild(name, 10)
	assert(r and r:IsA("RemoteEvent"), "missing remote " .. name)
	return r
end

local function func(name: string): RemoteFunction
	local r = remotes:WaitForChild(name, 10)
	assert(r and r:IsA("RemoteFunction"), "missing remote " .. name)
	return r
end

Net.Intent = event("Intent")
Net.Profile = event("Profile")
Net.Notify = event("Notify")
Net.Fx = event("Fx")
Net.Request = func("Request")
Net.Tester = func("Tester")
Net.RoundInfo = folder("RoundInfo")
Net.ActorInfo = folder("ActorInfo")

return Net
