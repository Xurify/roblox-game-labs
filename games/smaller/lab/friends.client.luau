-- Two players on one server, without keys: everybody presses Play, the small one waits, the big one comes, lifts it,
-- carries it to the chest and puts it on top. Every client writes down what it sees. Only used by lab/friends.sh.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local client = script.Parent:WaitForChild("Client", 20)
local Controls = require(client:WaitForChild("Controls", 20))
local Eye = require(client:WaitForChild("Eye", 20))
local Hud = require(client:WaitForChild("Ui", 20):WaitForChild("Hud", 20))
local Watch = require(client:WaitForChild("Watch", 20))
Watch.wait()
local Ask = RS:WaitForChild("Ask", 20)
local me = Players.LocalPlayer.UserId
local t0 = os.clock()
local function say(...)
	local s = {}
	for i = 1, select("#", ...) do
		s[i] = tostring((select(i, ...)))
	end
	print("LAB_MP2", Players.LocalPlayer.Name, string.format("%.1f", os.clock() - t0), table.concat(s, " "))
end
local shots = {}
local function shot(name)
	if not shots[name] then
		shots[name] = true
		say("picture", name)
		game:GetService("CaptureService"):CaptureScreenshot(function() end)
	end
end
while not Hud.titled do
	task.wait(0.1)
end
-- friends never press Play in the same second
task.wait(if Players.LocalPlayer.Name == "Player2" then 1 else 4)
Hud.play()
while Watch.state ~= "play" or not Watch.round or not Watch.body do
	task.wait(0.1)
end
say("in the evening", Watch.round.t)
local walk = Vector2.zero
Controls.move = function()
	return walk
end
task.spawn(function()
	local n = 0
	while true do
		while n < #Watch.beats do
			n += 1
			say("beat", Watch.beats[n].what, type(Watch.beats[n].detail) == "table" and "" or Watch.beats[n].detail)
		end
		task.wait(0.1)
	end
end)
local carried, was = false, 0
while true do
	task.wait(0.1)
	local r, b = Watch.round, Watch.body
	local p = r and r.players[me]
	if not p then
		continue
	end
	if #Watch.beats > 0 and r.t > 4 then
		shot("start")
	end
	if p.carries or p.inHand then
		task.delay(1.5, shot, "in the hand")
	end
	if carried then
		task.delay(1, shot, "put down")
	end
	local other
	for id, q in r.players do
		if id ~= me then
			other = q
		end
	end
	if os.clock() - was > 5 then
		was = os.clock()
		local s = string.format("t %.0f me %.1f at %.0f,%.1f,%.0f", r.t, b.h, b.x, b.y, b.z)
		if other then
			s ..= string.format(
				"  friend %.1f at %.0f,%.1f,%.0f in my hand %s, I am in a hand %s",
				other.h,
				other.x,
				other.y,
				other.z,
				tostring(p.carries ~= nil),
				tostring(p.inHand ~= nil)
			)
		end
		say(s, Watch.state)
	end
	if not other then
		continue
	end
	if not p.first then
		-- to the shelf: the late one takes the first thing, the other the third
		local it = r.items[p.late > 0 and 1 or 3]
		local dx, dz = 34 - b.x, it.z - b.z
		Eye.yaw = math.atan2(-dx, -dz)
		if dx * dx + dz * dz < 16 then
			walk = Vector2.zero
			Ask:FireServer("act", "take", it.uid)
			task.wait(0.5)
		else
			walk = Vector2.new(0, 1)
		end
		continue
	elseif p.late <= 0 or r.t < 60 then
		walk = Vector2.zero
	end
	-- the late one is the big one
	if p.late > 0 and r.t > 60 then
		local gx, gz = other.x, other.z
		if p.carries then
			gx, gz = 205, 118
		end
		local dx, dz = gx - b.x, gz - b.z
		local d = math.sqrt(dx * dx + dz * dz)
		Eye.yaw = math.atan2(-dx, -dz)
		walk = if d > (p.carries and 12 or 8) then Vector2.new(0, 1) else Vector2.zero
		if not carried and not p.carries and other.h < p.h * 0.3 and d < 14 then
			say("lift")
			Ask:FireServer("act", "lift", other.id)
			task.wait(1)
		elseif p.carries and d < 14 then
			carried = true
			say("put down")
			Ask:FireServer("act", "set", 0)
			task.wait(1)
		elseif carried then
			walk = Vector2.zero
		end
	end
end
