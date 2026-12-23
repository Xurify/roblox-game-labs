-- Injected into the lab copy only. Runs the optional server driver.
local HttpService = game:GetService("HttpService")
local cfg = HttpService:JSONDecode(game:GetService("ServerStorage"):FindFirstChild("__LabConfig").Value)
local driver = script:FindFirstChild("ServerDriver")
if driver and driver:IsA("ModuleScript") then
	task.spawn(function()
		local ok, err = pcall(function()
			local f = (require :: any)(driver)
			if type(f) == "function" then
				f()
			end
		end)
		if not ok then
			print("LAB_SERVER_DRIVER_ERR", err)
		end
	end)
end
task.delay(cfg.seconds + 45, function()
	print("LAB_TIMEOUT server watchdog")
	pcall(function()
		game:GetService("StudioTestService"):EndTest("timeout")
	end)
end)
