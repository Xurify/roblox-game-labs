-- The same painted sign in six of Roblox's own fonts, to choose one with your eyes.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Ui = require(client:WaitForChild("Ui", 20))
	local Watch = require(client:WaitForChild("Watch", 20))
	while Watch.state ~= "title" do
		task.wait()
	end
	task.wait(5)
	local g = Ui.screen("Fonts", 99)
	Ui.make(
		"Frame",
		{ Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0, BackgroundColor3 = Color3.fromRGB(120, 92, 74) },
		g
	)
	for i, f in { "GrenzeGotisch", "Fondamento", "RomanAntique", "Balthazar", "Merriweather", "AmaticSC" } do
		local at = UDim2.new(if i % 2 == 1 then 0.27 else 0.73, 0, 0, 130 + (i - 1) // 2 * 350)
		local font = Font.new("rbxasset://fonts/families/" .. f .. ".json", Enum.FontWeight.Bold)
		local s = Ui.picture(g, "sign", { Position = at }, 0.86)
		Ui.text(s, "They keep the house", 88, { FontFace = font, Position = UDim2.new(0.5, 0, 0.5, -4) })
		local p = Ui.picture(g, "plank", { Position = at + UDim2.fromOffset(-170, 150) }, 0.9)
		Ui.text(p, "Again", 66, { FontFace = font, TextColor3 = Ui.Ink })
		local t = Ui.picture(g, "tag", { Position = at + UDim2.fromOffset(150, 140) })
		Ui.text(t, "Turn round", 44, { FontFace = font })
		local c = Ui.picture(g, "chip", { Position = at + UDim2.fromOffset(350, 140) })
		Ui.text(c, "4:37", 42, { FontFace = font })
		Ui.text(g, f, 22, { FontFace = Ui.Small, Position = at + UDim2.fromOffset(150, 200) })
	end
	task.wait(1)
	Lab.shot("fonts")
end
