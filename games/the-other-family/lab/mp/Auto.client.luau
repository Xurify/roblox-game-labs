--!nocheck
-- Only in the multiplayer test build (lab/mp/build.sh): every client presses Play, walks about and uses things by itself.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local client = script.Parent:WaitForChild("Client", 20)
local Input = require(client:WaitForChild("Input", 20))
local Watch = require(client:WaitForChild("Watch", 20))
local remotes = ReplicatedStorage:WaitForChild("Remotes", 20)
local me = game:GetService("Players").LocalPlayer.Name
local ask = remotes:WaitForChild("Ask", 20)

local go, turn = Vector2.zero, 0
Input.move = function()
	return go
end
Input.look = function(dt)
	return Vector2.new(turn * dt, 0)
end
task.spawn(function()
	local n = 0
	while true do
		while n < #Watch.beats do
			n += 1
			local b = Watch.beats[n]
			if b.what ~= "creak" then
				print("LAB_MP", me, "family", Watch.family, b.what, b.detail ~= nil and tostring(b.detail) or "")
			end
		end
		if n > #Watch.beats then
			n = 0
		end
		task.wait(0.2)
	end
end)
local function ready()
	for _, b in Watch.beats do
		if b.what == "title ready" then
			return true
		end
	end
	return false
end
for _ = 1, 400 do -- the hand wipes the window first
	if ready() then
		break
	end
	task.wait(0.1)
end
task.wait(1 + math.random() * 2)
print("LAB_MP", me, "presses Play, state", Watch.state)
ask:FireServer("play")
local lx, lz = 0, 0
while true do
	task.wait(0.5)
	if Watch.state == "play" then
		go = Vector2.new(0, 1)
		local still = math.abs(Watch.x - lx) + math.abs(Watch.z - lz) < 1
		turn = if still then 2.4 else math.random() * 0.8 - 0.4
		lx, lz = Watch.x, Watch.z
		if Watch.focus and Watch.quiet > 0.5 then
			Input.use:Fire()
		end
	elseif Watch.state == "end" then
		go = Vector2.zero
	end
end
