-- Only for scripts/friends.sh: every client plays by itself, so that one PC can test a bus with several people.
-- The first one drives, the others fetch and look after people. In the middle the second one asks for everything again, as
-- if it had just joined, and after 100 seconds the driver leaves the game.
local Players = game:GetService("Players")
local RS = game:GetService("ReplicatedStorage")
local me = Players.LocalPlayer
while not me:GetAttribute("Ready") do
	task.wait(0.2)
end
local BusPlan = require(RS.Shared.BusPlan) :: any
local Ride = require(script.Parent.Ride) :: any
local Hands = require(script.Parent.Hands) :: any
local ask = RS.Remotes.Ask
local began = os.clock()
local steer = 0
Hands.steer = function()
	return steer
end
local function say(...)
	print("LAB_MP", me.Name, string.format("%.1f", os.clock() - began), ...)
end
local function root(): BasePart?
	local c = me.Character
	return c and c:FindFirstChild("HumanoidRootPart") :: BasePart?
end
local function stand(x: number, z: number, floor: number)
	local r = root()
	if r and not r.Anchored then
		r.CFrame = CFrame.new(x, floor + 3, z)
	end
end
local tell = RS.Remotes.Tell
tell.OnClientEvent:Connect(function(what, d)
	if what ~= "moods" and what ~= "profile" and what ~= "bus" then
		local s = ""
		if type(d) == "table" then
			for _, k in { "id", "row", "side", "want", "item", "honest", "right", "way", "who", "won", "people", "coins", "phase", "n" } do
				if d[k] ~= nil and type(d[k]) ~= "table" then
					s ..= k .. "=" .. tostring(d[k]) .. " "
				end
			end
		end
		say(what, s)
	end
end)
local function first(): boolean
	for _, p in Players:GetPlayers() do
		if p.UserId > me.UserId then
			return false -- test players have the numbers -1, -2, -3
		end
	end
	return true
end
local again, bye = false, false
local asked = {}
local bad: number? = nil
while true do
	task.wait(0.25)
	local s = Ride.now()
	local t = os.clock() - began
	steer = 0
	local riders = 0
	for _, f in s.figures do
		riders += 1
		if f.care and f.care.honest == false and f.care.done then
			bad = f.id
		end
	end
	if first() then
		local seat = BusPlan.DRIVER.Position
		if s.phase == "depot" and t > 5 or s.phase == "stop" and s.open and (s.brought >= 2 or s.done) then
			if s.driver ~= me.UserId then
				stand(seat.X + 2, seat.Z + 1, 0)
				task.wait(0.2)
				ask:FireServer("wheel", true)
				task.wait(0.8)
			end
		elseif s.phase == "road" or s.phase == "fork" then
			if s.driver ~= me.UserId then
				stand(seat.X + 2, seat.Z + 1, 0)
				task.wait(0.2)
				ask:FireServer("wheel", true)
				task.wait(0.8)
			end
			steer = if s.phase == "fork" then -1 elseif s.x > 0.12 then -1 elseif s.x < -0.12 then 1 else 0
		elseif (s.phase == "home" or s.phase == "lost") and t % 6 < 0.3 then
			ask:FireServer("again")
		end
		if t > 100 and me.UserId == -1 and not bye then
			bye = true
			say("leaves", "riders", riders)
			me:Kick("test")
		end
	else
		if t > 60 and not again and me.UserId == -2 then
			again = true
			say("asks for everything again, riders", riders, "phase", s.phase)
			ask:FireServer("ready")
			task.wait(1.5)
			local n = 0
			for _ in Ride.now().figures do
				n += 1
			end
			say("after that riders", n, "phase", Ride.now().phase)
		end
		local st = Ride.stand()
		if s.phase == "stop" and s.open and st then
			for i, f in st.figures do
				if not asked[f] and (i + me.UserId) % math.max(#Players:GetPlayers() - 1, 1) == 0 then
					asked[f] = true
					local at = f.model:GetPivot().Position
					stand(at.X - 4, at.Z, BusPlan.GROUND)
					task.wait(0.4)
					ask:FireServer("stop", "come", i)
					local from = Vector3.new(at.X - 4, 0, at.Z)
					local to = Vector3.new(12, 0, -16)
					local n = math.max(1, (to - from).Magnitude // 2.6)
					for k = 1, n do
						task.wait(0.22)
						local p = from:Lerp(to, k / n)
						stand(p.X, p.Z, BusPlan.GROUND)
					end
					task.wait(0.5)
				end
			end
			stand(0, -10, 0)
		elseif s.phase == "road" then
			if bad and s.figures[bad] and s.dist > 6 and s.leg.length - s.dist > 8 then
				ask:FireServer("cord")
				task.wait(1)
			else
				local mine
				for _, f in s.figures do
					if f.want and f.seated and (not mine or (f.id + me.UserId) % 2 == 0) then
						mine = f
					end
				end
				if mine then
					local need = ({ cold = "blanket", thirst = "tea", dark = "lamp" })[mine.want]
					local at = ({ tea = BusPlan.TEA, blanket = BusPlan.BLANKETS, lamp = BusPlan.LAMP })[need].Position
					stand(at.X * 0.5, at.Z, 0)
					task.wait(0.5)
					if Hands.item() ~= need then
						ask:FireServer("take", need)
						task.wait(0.4)
					end
					local z = BusPlan.seat(mine.card.row, mine.card.side).Position.Z
					stand(0, z, 0)
					task.wait(0.5)
					ask:FireServer("give", mine.id)
					task.wait(0.6)
				end
			end
		elseif s.phase == "cord" and bad and s.figures[bad] then
			local card = s.figures[bad].card
			stand(0, BusPlan.seat(card.row, card.side).Position.Z, 0)
			task.wait(0.4)
			ask:FireServer("off", bad)
			bad = nil
			task.wait(1)
		end
	end
end
