-- Is any word of the small help ever drawn across the edge of the screen? Looks at every frame of one stop: the bus drives,
-- the numbers and the labels come and go, the menu opens over them. Started by scripts/ready.sh <name> [device] edges
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	local ask = RS:WaitForChild("Remotes", 30).Ask
	while not Lab.player:GetAttribute("Ready") do
		task.wait(0.1)
	end
	local Dash, Sense = require(client.Ui.Dash), require(client.Ui.Sense)
	local gui = Lab.player.PlayerGui
	local cut, frames, comes, was = {}, 0, 0, false
	-- the help itself, with made-up news: the same code, more often than a trip would show it
	local state = {
		phase = "stop",
		leg = 2,
		since = 0,
		lead = 20,
		fuel = 20,
		home = { 1 },
		coins = 12,
		riders = { {}, {} },
		crew = { { user = Lab.player.UserId, courage = 20 } },
		driver = Lab.player.UserId,
	}
	-- the game itself leaves them alone meanwhile
	local dash, sense, guide = Dash.step, Sense.step, Sense.guide
	Dash.step, Sense.step, Sense.guide, Sense.urgent = function() end, function() end, function() end, function() end
	require(client.Ui.Guide).pick = function()
		return "job_drive_off", nil
	end
	task.wait(4)
	local holder = Instance.new("ScreenGui")
	holder.Name, holder.IgnoreGuiInset, holder.DisplayOrder = "Edges", true, 900
	holder.Parent = gui
	local base = Instance.new("Frame")
	base.Size, base.BackgroundTransparency = UDim2.fromScale(1, 1), 1
	base.Parent = holder
	Dash.build(base)
	Sense.build(base)
	local began, shot = os.clock(), 0
	local link = game:GetService("RunService").PreRender:Connect(function(dt)
		local t = os.clock() - began
		local on = t % 3 < 1.8
		state.phase = if t % 12 < 6 then "stop" else "road"
		state.home = if t % 12 < 9 then { 1 } else { 1, 2 }
		dash(dt, state, function()
			return 5
		end, Lab.player.UserId, on)
		if on ~= was then
			was = on
			comes += 1
			if on then
				guide(state, nil, Lab.player.UserId)
			end
		end
		sense(dt, workspace.CurrentCamera, not on)
		local v = workspace.CurrentCamera.ViewportSize
		frames += 1
		local bad = {}
		for _, l in base:GetDescendants() do
			if l:IsA("TextLabel") and l.Text ~= "" and l.TextTransparency < 0.95 and Lab.shown(l) then
				local a, z = l.AbsolutePosition + game:GetService("GuiService"):GetGuiInset(), l.AbsoluteSize
				if a.X < -3 or a.X + z.X > v.X + 3 or a.Y < -3 or a.Y + z.Y > v.Y + 3 then
					bad[l:FindFirstAncestorWhichIsA("Frame").Name .. " " .. l.Text] = true
				end
			end
		end
		for k in bad do
			cut[k] = (cut[k] or 0) + dt
		end
	end)
	for i, at in { 0.12, 1.2, 1.92, 7.2 } do
		while os.clock() - began < at + 12 do
			task.wait()
		end
		Lab.shot("edges-" .. i)
	end
	while os.clock() - began < 36 do
		task.wait(0.2)
	end
	link:Disconnect()
	local list, sum = {}, 0
	for k, s in cut do
		sum += s
		table.insert(list, string.format("%s %.2f s", k, s))
	end
	table.sort(list)
	local ok = sum == 0
	Lab.log(
		"CHECK",
		if ok then "ok " else "BAD",
		"words across the edge",
		frames,
		"frames,",
		comes,
		"changes:",
		table.concat(list, " | ")
	)
	Lab.log("PLAYED", if ok then "checks all ok" else "checks bad 1")
	Lab.shot("end")
	task.wait(1)
	print("LAB_CMD end")
end
