-- Decides the look in one run (docs/look.md, "One place for every surface"): bash scripts/photos.sh looktarget 230 scripts/play/photos/looktarget.luau
-- Every spot is photographed in all versions within some seconds, while the bus stands: only the look differs. <spot>-<version>
--   A plaster of 25 December (without the knit, which is only drawn when the game starts in A), B calm materials, C own skin, D smooth plastic, Cold = C in the old light
-- Then: python scripts/look_measure.py docs/pictures/look-target/corner-target.jpg ../../lab/out/looktarget/corner-*
trip = 1,
friends = 3,
play = function(P)
	local RS = game:GetService("ReplicatedStorage")
	local LOOKS = { { "C", "C", "soft" }, { "A", "A", "old" }, { "B", "B", "soft" }, { "D", "D", "soft" }, { "Cold", "C", "old" } }
	local function wear(l)
		RS:SetAttribute("LightVersion", l[3])
		RS:SetAttribute("SurfaceVersion", l[2])
		P.till(function()
			return string.sub(tostring(RS:GetAttribute("SurfaceShown")), 1, 1) == l[2]
		end, 8)
		P.log("LOOK", l[1], tostring(RS:GetAttribute("SurfaceShown")), l[3])
		task.wait(0.5)
	end
	-- six kids beside each other on the grass, as in kids-target
	local function row()
		local Folk = require(game:GetService("Players").LocalPlayer.PlayerScripts.Client.Folk)
		local ground = require(RS.Shared.BusPlan).GROUND
		local list = {}
		for i, who in { { "hare", 1 }, { "fox", 2 }, { "cat", 3 }, { "cow", 1 }, { "goldfish", 1 }, { "owl", 2 } } do
			local ok, f = pcall(Folk.new, workspace, who[1], who[2], { home = "fam_0" .. i })
			if ok then
				f:place(CFrame.new(12 + i * 2.1, ground, -34))
				table.insert(list, f)
			else
				P.log("LOOK", "no kid", who[1], tostring(f))
			end
		end
		local run = game:GetService("RunService").Heartbeat:Connect(function(dt)
			for _, f in list do
				f:step(dt)
			end
		end)
		return function()
			run:Disconnect()
			for _, f in list do
				f:destroy()
			end
		end, ground
	end
	P.drive()
	P.ask("lead", 95)
	if not P.stop(70) then
		P.log("LOOK", "the bus never stopped")
		return
	end
	task.wait(1)
	local gone, ground = row()
	task.wait(1)
	local SPOTS = {
		{ "corner", { v3(-0.2, 5.9, -8.4), v3(0.6, 4.1, -20), 70, 0.3 } },
		{ "bus", { v3(-10.5, 7.2, -35), v3(0, 5.2, -14), 50, 0.3 } },
		{ "kids", { v3(19.3, ground + 2.4, -45), v3(19.3, ground + 1.5, -34), 50, 0.3 } },
		{ "aisle", { v3(0, 6.2, 9), v3(0, 4.4, -12), 70, 0.3 } },
		{ "street", { v3(-34, 22, 62), v3(14, 4, -60), 52, 0.3 } },
	}
	for _, l in LOOKS do
		wear(l)
		for _, s in SPOTS do
			P.shoot(s[1] .. "-" .. l[1], s[2])
		end
	end
	wear(LOOKS[1])
	gone()
end,
