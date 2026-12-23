-- Pictures of the first minute: the depot from its two main views and all round, the shelter from the path a player walks.
-- What is taken stands in lab/out/first-what.txt style words below; set WHAT to one of "depot", "shelter", "walk", "all".
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")
	local WHAT = "all" --WHAT
	local ONLY = "" --ONLY
	local v3 = Vector3.new
	while not Lab.player:GetAttribute("Ready") do task.wait(0.1) end
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local Ride = require(client.Ride)
	local ask = RS.Remotes.Ask
	local cam = workspace.CurrentCamera
	local t0 = os.clock()
	while not Lab.player:GetAttribute("Loaded") and os.clock() - t0 < 40 do task.wait(0.2) end
	Lab.log("LOADED", Lab.player:GetAttribute("Loaded"))
	local hold = nil
	RunService:BindToRenderStep("Views", 3000, function()
		if hold then
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = hold[3] or 70
			cam.CFrame = CFrame.lookAt(hold[1], hold[2])
			-- first person hides the own figure; from outside it would only stand in the way
		end
	end)
	local function look(name, from, to, fov, wait_)
		if ONLY ~= "" and not string.find("," .. ONLY .. ",", "," .. name .. ",", 1, true) then return end
		hold = { from, to, fov }
		task.wait(wait_ or 0.6)
		Lab.shot(name)
	end
	local function count(m)
		local n, tris = 0, 0
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then n += 1 end end
		return n
	end
	if WHAT == "all" or WHAT == "depot" then
		local d = workspace:FindFirstChild("Depot", true)
		Lab.log("DEPOT parts", d and count(d))
		local spots = d and d:FindFirstChild("Spots")
		local title = spots and spots:FindFirstChild("Title")
		if title then
			local at = title.WorldCFrame
			look("d0-title", at.Position, at.Position + at.LookVector, d:GetAttribute("TitleView"))
			Lab.log("FPS title", string.format("%.0f", Lab.fps(1)))
		end
		if WHAT == "depot" then
			for _, d in workspace:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 1 and d.Name ~= "Under" then
					local o = d.CFrame:PointToObjectSpace(v3(9, -2, -37))
					local h = d.Size / 2
					if math.abs(o.X) < h.X and math.abs(o.Y) < h.Y + 1 and math.abs(o.Z) < h.Z then Lab.log("AT", d:GetFullName(), d.Size, d.Position) end
				end
			end
		end
		look("d1-side", v3(21, 3.4, -46), v3(-2, 7, -8), 62)
		look("d2-driver", v3(-3.6, 6.2, -17.2), v3(-2.4, 5.4, -40), 70)
		look("d3-door", v3(5.2, 4.4, -16), v3(30, 4.5, -18), 70)
		look("d4-platform", v3(30, 3.6, 40), v3(6, 6, -30), 70)
		look("d5-up", v3(18, 3, -40), v3(8, 26, 30), 80)
		look("d6-spots", v3(17, 3.4, -4), v3(38, 6, -36), 70)
		look("d7-work", v3(18, 3.6, 20), v3(-10, 5, 40), 75)
	end
	if WHAT == "all" or WHAT == "shelter" or WHAT == "walk" then
		ask:FireServer("test", "leg", "sea")
		task.wait(2)
		ask:FireServer("test", "stop", { id = "Shelter" })
		local t = os.clock()
		while os.clock() - t < 25 do
			local s = Ride.stand()
			if s and s.built and s.opened then break end
			task.wait(0.2)
		end
		task.wait(1.5)
		local s = Ride.stand()
		Lab.log("SHELTER", s and s.took, s and #s.moving)
		look("s1-door", v3(3.4, 4.7, -16), v3(31, 2.8, -17), 70)
		look("s2-step", v3(12, 3.2, -16), v3(31, 3, -17), 70)
		look("s3-half", v3(19.5, 3.2, -16.6), v3(31, 2.6, -17), 70)
		look("s4-near", v3(25.4, 3.2, -14), v3(33, 2.4, -17.4), 70)
		look("s5-back", v3(27, 3.2, -16.6), v3(0, 5, -13), 70)
		look("s6-left", v3(20, 3.2, -16), v3(60, 7, -70), 70)
		look("s7-right", v3(20, 3.2, -16), v3(70, 7, 40), 70)
		look("s8-wide", v3(6, 14, 8), v3(50, 4, -30), 70)
		look("s9-front", v3(-3.6, 6.2, -17.2), v3(4, 4.4, -40), 70)
	end
	Lab.log("DONE")
end
