-- the same moment in several lights, to choose one: outside, from the seat and in the aisle
trip = 1,
friends = 3,
play = function(P)
	local Lighting = game:GetService("Lighting")
	local LIGHTS = {
		{ "now", -0.1, 1, 1, 1 },
		{ "colour", 0.02, 1, 1, 1 },
		{ "clear", 0.02, 0.7, 0.6, 0.85 },
		{ "deep", 0.06, 0.6, 0.45, 0.7 },
	}
	local use, real = LIGHTS[1], nil
	game:GetService("RunService"):BindToRenderStep("LightTry", Enum.RenderPriority.Last.Value + 6, function()
		local air, mood = Lighting:FindFirstChild("RoadAir"), Lighting:FindFirstChild("Mood")
		if not air or not mood then
			return
		end
		-- the game has written something new since the last frame: that is the real value
		if not real or air.Density ~= real.set[1] then
			real = { d = air.Density, h = air.Haze, o = Lighting.OutdoorAmbient, set = {} }
		end
		mood.Saturation = use[2]
		air.Density, air.Haze = real.d * use[3], real.h * use[4]
		Lighting.OutdoorAmbient = Color3.new():Lerp(real.o, use[5])
		real.set[1] = air.Density
	end)
	local function try(name, w)
		for _, l in LIGHTS do
			use = l
			P.set(name .. "-" .. l[1], { w })
		end
		use = LIGHTS[1]
	end
	P.drive()
	for i = 1, 3 do
		task.wait(6)
		try("road" .. i, { v3(-34, 22, 62), v3(14, 4, -60), 52, 0.5 })
		if P.stop(60) then
			local kind = P.leg().stop.kind
			try("place" .. i .. kind, { v3(-6, 7, -58), v3(34, 12, -8), 58, 0.6 })
			try("seat" .. i .. kind, { v3(-5.2, 5.9, -17.4), v3(0, 5, -60), 70, 0.6 })
			-- what lies under the feet in the aisle, from top to bottom
			local list = {}
			for _, m in workspace:GetDescendants() do
				if m:IsA("BasePart") and m.Transparency < 1 then
					local at = m.CFrame:PointToObjectSpace(v3(0, 0, 6))
					local h = m.Size / 2
					if math.abs(at.X) < h.X and math.abs(at.Z) < h.Z and math.abs(at.Y) < h.Y + 1.5 then
						table.insert(list, string.format("%s y%.2f h%.1f lt%.1f", m:GetFullName():sub(-34), m.Position.Y, m.Size.Y, m.LocalTransparencyModifier))
					end
				end
			end
			P.log("STATE", "under " .. table.concat(list, " | "))
			try("aisle" .. i .. kind, { v3(0.6, 5.6, 12), v3(-0.4, 3.4, -14), 58, 0.6 })
			P.drive(70)
		end
	end
end,
