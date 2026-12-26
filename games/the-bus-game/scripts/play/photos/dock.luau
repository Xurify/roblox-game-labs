-- trip 1: the school, then the dock of the Kyutis, driven to without a jump at the last moment
trip = 1,
friends = 1,
play = function(P)
	-- what lies under the feet in the aisle
	local function under()
		local list = {}
		for _, m in workspace:GetDescendants() do
			if m:IsA("BasePart") and m.Transparency < 1 then
				local at = m.CFrame:PointToObjectSpace(v3(0, 0, 6))
				local h = m.Size / 2
				if math.abs(at.X) < h.X and math.abs(at.Z) < h.Z and math.abs(at.Y) < h.Y + 1.5 then
					local name = string.sub(m:GetFullName(), -30)
					table.insert(list, string.format("%s y%.1f lt%.1f", name, m.Position.Y, m.LocalTransparencyModifier))
				end
			end
		end
		P.log("STATE", "under " .. table.concat(list, " | "))
	end
	local aisle = { v3(0.6, 5.6, 12), v3(-0.4, 3.4, -14), 58, 0.6 }
	P.drive()
	P.set("road", { { v3(-34, 22, 62), v3(14, 4, -60), 52, 0.5 } })
	P.stop(60)
	P.set("school", { { v3(-6, 7, -58), v3(34, 12, -8), 58, 0.6 }, aisle })
	under()
	P.till(function()
		return P.phase() == "road"
	end, 60)
	task.wait(5)
	P.set("seat", { { v3(-5.2, 5.9, -17.4), v3(0, 5, -60), 70, 0.5 }, aisle })
	under()
	P.till(function()
		return P.phase() == "stop"
	end, 90)
	P.log("STATE", "at", P.leg().stop.home)
	P.set("dock", {
		{ v3(4.5, 5.8, -14), v3(30, 1, -15), 66, 1.4 },
		{ v3(13, 5, -16), v3(48, -1, -16), 62, 0.3 },
		{ v3(22, 9, -44), v3(42, -1, -14), 52, 0.3 },
		{ v3(46, 8, -44), v3(20, 0, -10), 56, 0.3 },
		{ v3(-20, 16, -50), v3(34, 0, -12), 50, 0.3 },
		{ v3(40, 4, -16), v3(66, 0, -16), 62, 0.3 },
		{ v3(24, 5, -26), v3(33, 0, -16), 50, 0.3 },
	})
end,
