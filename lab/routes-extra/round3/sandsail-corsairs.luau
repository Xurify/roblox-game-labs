return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local function texts(tag)
		local o = {}
		for _, d in Lab.gui:GetDescendants() do
			if (d:IsA("TextLabel") or d:IsA("TextButton")) and d.ContentText ~= "" and #d.ContentText > 1 and d.TextTransparency < 0.9 and Lab.shown(d) then
				local p, s, v = d.AbsolutePosition, d.AbsoluteSize, workspace.CurrentCamera.ViewportSize
				if p.X < v.X and p.Y < v.Y and p.X + s.X > 0 and p.Y + s.Y > 0 then table.insert(o, string.format("%s[%d]", string.sub(d.ContentText, 1, 60), d.TextBounds.Y)) end
			end
		end
		Lab.log("TEXTS " .. tag .. ": " .. string.sub(table.concat(o, " | "), 1, 1500))
	end
	local n = 0
	local function snap(name) n += 1 Lab.shot(string.format("x%02d_%s", n, name)) texts(name) end
	local function press(q) local b = Lab.find(q) Lab.log("press", q, b and b:GetFullName()) if b then Lab.click(b) end end
	local function fire(...) local t = RS:FindFirstChild("Tester", true) if t:IsA("RemoteFunction") then local a = table.pack(...) task.spawn(function() pcall(function() t:InvokeServer(table.unpack(a)) end) end) else t:FireServer(...) end end
	while not Lab.find("SET SAIL") and Lab.time() < 30 do Lab.wait(0.2) end
	Lab.wait(1) Lab.key("F") Lab.wait(5) snap("sail")
	for _, d in Lab.gui:GetDescendants() do if d:IsA("GuiObject") and Lab.shown(d) and d.AbsolutePosition.X < 60 and d.AbsolutePosition.Y < 60 and d.AbsoluteSize.X < 300 then Lab.log("CORNER", d:GetFullName(), d.AbsolutePosition, d.AbsoluteSize) end end
	fire("signalTower") Lab.wait(2) Lab.key("One") Lab.wait(6) snap("haul")
	press("TO PORT") Lab.wait(4) snap("port")
	Lab.wait(3) snap("port_later")
	Lab.key("F") Lab.wait(3) snap("again3s") for i=1,9 do Lab.wait(8) snap("sea"..i) end
	Lab.finish()
end
