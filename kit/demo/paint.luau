return function(Lab)
	local Kit = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Kit")
	local Paint, Stage, Mesh = require(Kit.Paint), require(Kit.Stage), require(Kit.Mesh)
	local C = Color3.fromRGB
	for _, g in Lab.player.PlayerGui:GetChildren() do if g:IsA("ScreenGui") and g.Name ~= "LabMock" then g.Enabled = false end end
	local gui = Instance.new("ScreenGui") gui.IgnoreGuiInset = true gui.Name = "PaintDemo" gui.Parent = Lab.player.PlayerGui
	local bg = Instance.new("Frame") bg.Size = UDim2.fromScale(1,1) bg.BackgroundColor3 = C(92,112,120) bg.Parent = gui
	local list = {
		{ w=360,h=220,look="paper",shape="torn",color=C(238,220,180),color2=C(222,196,150),seed=2 },
		{ w=360,h=220,look="wood",shape="round",radius=10,color=C(168,108,62),planks=4,rivets=true,border=6,edge=C(92,56,34),bevel=0.6 },
		{ w=360,h=220,look="metal",shape="chamfer",radius=22,color=C(120,134,146),color2=C(78,88,102),rivets=true,border=4,edge=C(52,58,70),bevel=0.7 },
		{ w=360,h=220,look="leather",shape="round",radius=18,color=C(122,66,42),stitch=C(240,204,140),border=3,edge=C(70,36,24) },
		{ w=360,h=220,look="enamel",shape="round",radius=16,color=C(190,42,44),color2=C(150,26,34),border=5,edge=C(250,240,220),gloss=0.6,wear=0.5 },
		{ w=360,h=220,look="stone",shape="notch",radius=18,color=C(126,120,134),border=5,edge=C(90,82,100),bevel=0.7,wear=0.6 },
		{ w=360,h=220,look="glass",shape="chamfer",radius=16,color=C(40,80,120),color2=C(14,30,60),border=2,edge=C(120,220,255) },
		{ w=360,h=220,look="cloth",shape="notch",radius=14,color=C(40,60,110),stitch=C(240,200,110),border=4,edge=C(226,176,80) },
		{ w=220,h=72,look="enamel",shape="round",radius=36,color=C(255,196,60),color2=C(240,140,30),border=5,edge=C(110,50,20),gloss=0.8,wear=0,bevel=0.8 },
		{ w=220,h=72,look="metal",shape="chamfer",radius=30,color=C(220,150,70),color2=C(150,84,40),border=4,edge=C(60,34,24),bevel=0.9 },
		{ w=260,h=72,look="plain",shape="brush",color=C(230,60,80),bevel=0,shadow=0,seed=4 },
		{ w=220,h=72,look="plain",shape="slant",radius=8,color=C(90,240,220),color2=C(40,170,220),border=4,edge=C(16,30,60),gloss=0.5 },
	}
	local t0 = os.clock()
	local left = #list
	for i, o in list do task.spawn(function()
		local pl = Paint.plate(o)
		local col, row = (i-1)%4, (i-1)//4
		local im = Paint.panel(bg, pl) im.Position = UDim2.fromOffset(40 + col*400, 130 + row*250)
		local t = Instance.new("TextLabel") t.BackgroundTransparency = 1 t.Size = UDim2.fromScale(1,1) t.Text = o.look .. " / " .. o.shape t.TextSize = 24 t.TextColor3 = i==1 and C(80,50,30) or C(255,255,255) t.FontFace = Font.new("rbxasset://fonts/families/Bangers.json") t.Parent = im
		left -= 1
	end) end
	while left > 0 do task.wait() end
	Lab.log("plates", #list, os.clock() - t0)
	local b = Mesh.new()
	b:extrude({ Vector2.new(-0.45,0), Vector2.new(0.45,0), Vector2.new(0.4,4.4), Vector2.new(0,5.4), Vector2.new(-0.4,4.4) }, 0.22, 0.09, nil, C(206,222,236))
	b:box(Vector3.new(2.2,0.36,0.5), 0.12, CFrame.new(0,-0.1,0), C(230,170,70))
	b:tube({ Vector3.new(0,-0.2,0), Vector3.new(0,-1.6,0) }, 0.17, 10, C(110,60,40))
	b:blob(Vector3.one*0.6, 2, CFrame.new(0,-1.8,0), C(220,60,70))
	b:shade({ low = 0.8, high = 1.1 })
	local sword = b:build({ smooth = 30, name = "sword" })
	for i = 1, 3 do
		local slot = Instance.new("Frame") slot.BackgroundTransparency = 1 slot.Size = UDim2.fromOffset(150,150) slot.Position = UDim2.fromOffset(1000 + i*150, 650) slot.Parent = bg
		if sword then Stage.show(slot, sword, { yaw = 25 + i*20, roll = 45, spin = i == 3 and 40 or nil, tint = i == 2 and Color3.new(0,0,0) or nil }) end
	end
	Lab.wait(1) Lab.shot("paint") Lab.finish()
end
