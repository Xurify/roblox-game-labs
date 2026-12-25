-- The settings sheet at two moments. With --device for a phone.
return function(Lab)
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local Settings = require(client:WaitForChild("Settings", 20))
	local t = os.clock()
	while Watch.state ~= "title" and os.clock() - t < 40 do task.wait(0.1) end
	task.wait(3)
	Settings.set({ volume = 4, music = 0 })
	Settings.open()
	task.wait(4)
	Lab.shot("settings")
	task.wait(1)
	Lab.log("END")
end
