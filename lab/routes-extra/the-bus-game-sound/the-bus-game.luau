-- Takes the ears to every place of the bus game. Use it with sound_play.py, which sets PART:
--   a  the hall, the wheel, the back row, the roof, the sea with its whale, the fork      (90 s)
--   b  a stop with the door open, inside and outside, the cord, home, lost, the next night (70 s)
--   c  paper, wires and town with their big quiet thing                                    (2.5 min)
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local BusPlan = require(RS:WaitForChild("Shared", 20).BusPlan)
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	for _ = 1, 300 do
		if Lab.player:GetAttribute("Ready") then break end
		task.wait(0.1)
	end
	-- the title: one button, then in through the door
	local Title = require(client.Ui.Title)
	for _ = 1, 100 do if Title.isOpen() then break end task.wait(0.1) end
	task.wait(3)
	Lab.shot("title")
	task.wait(0.4)
	for _ = 1, 12 do
		if not Title.isOpen() then break end
		print("LAB_CMD key E 0.07")
		task.wait(0.7)
	end
	task.wait(4.5)
	local Ride = require(client.Ride)
	local ask = RS.Remotes.Ask
	local cam = workspace.CurrentCamera
	local function mark(name) Lab.log("SCENE", name) end
	local down = {}
	local function hold(k, on)
		if (down[k] or false) ~= on then down[k] = on print("LAB_CMD " .. (on and "keydown " or "keyup ") .. k) end
	end
	local function put(at, to)
		local r = Lab.root()
		if r then r.CFrame = CFrame.lookAt(at, Vector3.new(to.X, at.Y, to.Z)) end
		cam.CFrame = CFrame.lookAt(cam.CFrame.Position, to)
	end
	-- waits, keeps the bus in its lane while we sit at the wheel
	local function ride(seconds, stop)
		local t = os.clock()
		for _ = 1, 40 * seconds do
			if os.clock() - t > seconds then break end
			task.wait()
			local s = Ride.now()
			if stop and stop(s) then break end
			local at = s.driver == Lab.player.UserId and s.phase == "road"
			hold("A", at and s.x > 0.12 or false)
			hold("D", at and s.x < -0.12 or false)
		end
		hold("A", false) hold("D", false)
	end
	local function wheel()
		put(Vector3.new(0, 3, -14), Vector3.new(-3.6, 3, -17))
		task.wait(0.3)
		ask:FireServer("wheel", true)
	end
	local function walk(seconds, to)
		cam.CFrame = CFrame.lookAt(cam.CFrame.Position, to)
		hold("W", true) task.wait(seconds) hold("W", false)
	end

	if PART == "a" then
	mark("hall")
	ride(4)
	put(Vector3.new(14, 2, 0), Vector3.new(14, 2, 20))
	walk(1.6, Vector3.new(14, 4, 30))
	task.spawn(Lab.shot, "hall")
	ride(3)
	mark("wheel")
	wheel()
	ride(16)
	task.spawn(Lab.shot, "town")
	mark("back row")
	ask:FireServer("wheel", false)
	task.wait(0.3)
	put(Vector3.new(0, 3, 15), Vector3.new(0, 4, 0))
	ride(5)
	mark("roof")
	put(BusPlan.LADDER.Position + Vector3.new(0, 0, -2), BusPlan.LADDER.Position)
	task.wait(0.4)
	ask:FireServer("roof")
	ride(6)
	task.spawn(Lab.shot, "roof")
	ask:FireServer("roof")
	task.wait(0.6)
	end
	for _, kind in (if PART == "a" then { "SEA" } elseif PART == "c" then { "PAPER", "WIRES", "TOWN" } else {}) do
		if Ride.now().phase == "lost" then ask:FireServer("again") task.wait(1.5) end
		mark("leg " .. kind)
		ask:FireServer("test", "leg", kind)
		task.wait(0.4)
		wheel()
		local seen = false
		ride(48, function(s)
			local m = Lab.moment and Lab.moment()
			return s.phase ~= "road" or s.leg.length - s.dist < 4
		end)
		task.spawn(Lab.shot, "leg-" .. kind)
		if kind == "SEA" then
			mark("fork")
			ask:FireServer("test", "fork")
			ride(4)
		end
	end
	if PART ~= "b" then mark("end") return end
	wheel()
	ride(3)
	mark("stop")
	ask:FireServer("test", "stop", "Shelter")
	ride(9, function(s) return s.phase == "stop" and s.open end)
	ask:FireServer("wheel", false)
	ride(2)
	mark("inside, door open")
	put(Vector3.new(0, 3, 0), Vector3.new(0, 4, -20))
	ride(3)
	mark("outside")
	put(Vector3.new(16, 1.6, -16), Vector3.new(30, 2, -16))
	walk(1.5, Vector3.new(40, 4, -16))
	task.spawn(Lab.shot, "stop")
	ride(3)
	put(Vector3.new(0, 3, 0), Vector3.new(0, 4, -20))
	ask:FireServer("test", "leave")
	ride(3)
	mark("cord")
	ask:FireServer("test", "wrong")
	ride(3)
	ask:FireServer("test", "offright")
	ride(7)
	mark("home")
	ask:FireServer("test", "home")
	ride(9)
	mark("lost")
	ask:FireServer("again")
	task.wait(1)
	ask:FireServer("test", "lose")
	ride(14, function(s) return s.phase == "lost" end)
	ride(6)
	task.spawn(Lab.shot, "lost")
	ask:FireServer("again")
	mark("again")
	ride(5)
	mark("end")
end
