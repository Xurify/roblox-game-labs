-- Photographs every screen of The Way You Came with made-up data (src/client/Gallery.luau).
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Gallery = require(client:WaitForChild("Gallery", 20))
	local Doll = require(client:WaitForChild("Doll", 20))
	local t = os.clock()
	while not Doll.loaded and os.clock() - t < 20 do task.wait(0.1) end
	local function look(name, wait, tag)
		Gallery.show(name)
		task.wait(wait or 1.2)
		Lab.shot(tag or name)
		Lab.audit(tag or name)
	end
	local only = Gallery.only
	if not only or only.title then
		look("title", 9)
		look("porch", 7)
		look("saved", 2.4)
		task.wait(3) Lab.shot("saved_2")
		look("settings", 1)
	end
	if not only or only.house then
		Gallery.hide()
		game.ReplicatedStorage.Remotes.Ask:FireServer("begin")
		t = os.clock()
		while Watch.state ~= "floor" and os.clock() - t < 30 do task.wait(0.1) end
		task.wait(2)
		look("find", 1.2)
		look("hud", 1.35)
		look("many", 1.2)
		look("crash", 0.25)
		look("pause", 1)
	end
	if Gallery.above and (not only or only.above) then
		for _, n in Gallery.above do
			look(n[1], n[2], n[3])
			for i = 1, n[4] or 0 do task.wait(n[5] or 1) Lab.shot(n[1] .. "_" .. (i + 1)) end
		end
	end
	Gallery.hide()
end
