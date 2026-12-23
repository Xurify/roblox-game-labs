-- A newcomer who presses Play and then only looks: pictures, every visible text and health for 60 s.
return function(Lab)
	Lab.wait(4)
	Lab.shot("a_title")
	Lab.wait(1)
	Lab.key("Return", 0.1)
	Lab.wait(3)
	Lab.key("Return", 0.1)
	Lab.wait(1.5)
	if not Lab.click("SET SAIL") then
		Lab.key("One", 0.1)
	end
	local t0 = Lab.time()
	local seen = {}
	local low = 1000
	task.spawn(function()
		while Lab.time() - t0 < 62 do
			local now = {}
			for _, d in Lab.gui:GetDescendants() do
				if (d:IsA("TextLabel") or d:IsA("TextButton")) and #d.Text > 3 and not seen[d.Text] and Lab.shown(d) then
					seen[d.Text] = true
					table.insert(now, string.format("%s(%d)", d.Text:gsub("\n", " "):sub(1, 90), d.TextBounds.Y))
				end
			end
			if #now > 0 then Lab.log(string.format("FIRST %.0fs", Lab.time() - t0), table.concat(now, " / ")) end
			local c = Lab.player.Character
			local h = c and c:FindFirstChildOfClass("Humanoid")
			if h and h.MaxHealth > 0 then
				local p = math.floor(h.Health / h.MaxHealth * 100)
				if p < low - 9 then low = p Lab.log(string.format("FIRST %.0fs", Lab.time() - t0), "health", p) end
			end
			task.wait(0.5)
		end
	end)
	task.spawn(function()
		Lab.wait(14)
		Lab.log("FIRST fire")
		Lab.clickAt(806, 300, 6)
	end)
	for _, s in {3, 7, 12, 18, 26, 36, 48, 60} do
		Lab.wait(math.max(0.1, s - (Lab.time() - t0)))
		Lab.shot(string.format("s%02d", s))
	end
	Lab.wait(2)
end
