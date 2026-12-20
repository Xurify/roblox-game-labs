--!strict
-- Names of every RemoteEvent replicated under ReplicatedStorage.Remotes.
-- Mirrors default.project.json so server, client and place.spec share one list.

local Remotes = {
	ClientToServer = {
		"Action",
		"Sprint",
		"Autopilot",
		"Gadget",
		"FireLoud",
		"Meta",
		"Trade",
		"Tester",
	},
	ServerToClient = {
		"State",
		"Event",
		"Profile",
		"TradeState",
		"Ping",
		"Results",
	},
}

function Remotes.folder(replicatedStorage: ReplicatedStorage): Folder
	local existing = replicatedStorage:WaitForChild("Remotes", 10)
	if existing and existing:IsA("Folder") then
		return existing
	end
	local created = Instance.new("Folder")
	created.Name = "Remotes"
	created.Parent = replicatedStorage
	return created
end

function Remotes.get(replicatedStorage: ReplicatedStorage, name: string): RemoteEvent
	local folder = Remotes.folder(replicatedStorage)
	local remote = folder:WaitForChild(name, 10)
	if remote and remote:IsA("RemoteEvent") then
		return remote
	end
	local created = Instance.new("RemoteEvent")
	created.Name = name
	created.Parent = folder
	return created
end

return Remotes
