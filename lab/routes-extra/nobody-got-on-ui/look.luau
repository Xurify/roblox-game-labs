-- one minute: title, photographs, what I hold, in the real game
return function(Lab)
	local cam = workspace.CurrentCamera
	local client = Lab.player:WaitForChild("PlayerScripts", 20):WaitForChild("Client", 20)
	while not Lab.player:GetAttribute("Ready") do task.wait(0.05) end
	local Hands, Hud = require(client.Hands), require(client.Hud)
	local Goods = require(client.Ui.Goods)
	local BusPlan = require(game.ReplicatedStorage.Shared.BusPlan)
	local ask = game.ReplicatedStorage.Remotes.Ask
	local eye, at = nil, nil
	game:GetService("RunService"):BindToRenderStep("LabLook", Enum.RenderPriority.Camera.Value, function()
		if at then
			local r = Lab.root()
			if r and eye then r.CFrame = CFrame.new(eye) r.AssemblyLinearVelocity = Vector3.zero end
			cam.CFrame = CFrame.lookAt(cam.CFrame.Position, at)
		end
	end)
	for _, n in { "plate", "blind", "glint", "key" } do Goods.wait(n) end
	local function shot(a) cam.CameraType = Enum.CameraType.Scriptable cam.CFrame = CFrame.lookAt(Vector3.new(a[1], a[2], a[3]), Vector3.new(a[4], a[5], a[6])) cam.FieldOfView = a[7] end
	shot({ 6.4, 2.3, -40.5, 0.9, 5.7, -22, 56 })
	Hud.opening(function() end)
	task.wait(3.2) Lab.shot("1-title")
	shot({ 4.7, 3.3, -36.8, 0.3, 6.9, -22, 56 }) task.wait(0.4) Lab.shot("2-title")
	Hud.opening(nil) task.wait(0.4)
	cam.CameraType = Enum.CameraType.Custom
	while Goods.left() > 0 do task.wait(0.2) end
	local t = os.clock()
	while not Lab.player:GetAttribute("Loaded") and os.clock() - t < 40 do task.wait(0.2) end
	Lab.log("loaded", tostring(Lab.player:GetAttribute("Loaded")))
	local y = 3
	eye, at = Vector3.new(0, y, 1), Vector3.new(4, 5, 8)
	for _, it in { "tea", "blanket", "lamp" } do
		Hands.carry(it) task.wait(1.1) Lab.shot("3-" .. it)
	end
	at = Vector3.new(-4, 4.6, 6) Hands.carry("tea") task.wait(1.1) Lab.shot("4-tea-other")
	Hands.carry(nil)
	-- photographs
	ask:FireServer("test", "kinds") task.wait(1)
	eye, at = Vector3.new(-1.8, y, 0.8), Vector3.new(-6.3, 5.6, 0.8) task.wait(3) Lab.shot("5-photo")
	local p = workspace.World:FindFirstChild("Photo_hare")
	local v = p and p:FindFirstChild("Picture", true)
	if v then
		Lab.log("view", tostring(v.AbsoluteSize), "trans", v.BackgroundTransparency, "vis", tostring(v.Visible), "cam", tostring(v.CurrentCamera and v.CurrentCamera.CFrame.Position), "stage", tostring(v:FindFirstChildOfClass("WorldModel")))
		local m = v:FindFirstChildWhichIsA("Model", true)
		for _, d in m:GetDescendants() do if d:IsA("BasePart") then Lab.log(d.Name, d.ClassName, tostring(d.Position), tostring(d.Size), "tr", d.Transparency) end end
		local g = Instance.new("ScreenGui") g.Parent = Lab.gui
		local c = v:Clone() c.Position = UDim2.fromOffset(300, 300) c.Size = UDim2.fromOffset(300, 300) c.Parent = g
		c.CurrentCamera = c:FindFirstChildOfClass("Camera")
		task.wait(0.5) Lab.shot("6-view")
		local w = v:Clone() w.CurrentCamera = w:FindFirstChildOfClass("Camera") w.Parent = v.Parent v:Destroy()
		task.wait(0.5) Lab.shot("7-again")
	end
	Lab.finish()
end
