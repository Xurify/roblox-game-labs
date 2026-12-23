-- Runs at command-bar level in the edit session of the lab copy.
local HttpService = game:GetService("HttpService")
local cfg = HttpService:JSONDecode(game:GetService("ServerStorage"):FindFirstChild("__LabConfig").Value)
if cfg.device then
	local ok, err = pcall(function()
		local D = game:GetService("StudioDeviceSimulatorService")
		if cfg.device == "list" then
			print("LAB_DEVICES " .. HttpService:JSONEncode(D:GetDeviceListAsync()))
		else
			D:SetDeviceAsync(cfg.device)
			D:SetOrientationAsync(if cfg.portrait then Enum.ScreenOrientation.Portrait else Enum.ScreenOrientation.LandscapeRight)
			-- Session-only scaling (never the "AndPersist" variant, which would change the user's Studio).
			local okS, eS = pcall(function()
				local items = (Enum :: any).DeviceSimulatorScalingMode:GetEnumItems()
				local names = {}
				for _, i in items do
					table.insert(names, i.Name)
				end
				print("LAB_SCALING", table.concat(names, ","), tostring(D:GetScalingModeAsync()))
				for _, i in items do
					if i.Name == (cfg.scaling or "FitToWindow") then
						D:SetScalingModeAsync(i)
					end
				end
			end)
			if not okS then
				print("LAB_SCALING_ERR", eS)
			end
			print("LAB_DEVICE", D:GetDeviceAsync(), tostring(D:GetResolutionAsync()), tostring(D:GetPixelDensityAsync()))
		end
	end)
	if not ok then
		print("LAB_DEVICE_ERR", err)
	end
end
print("LAB_PLAY")
local ok, r = pcall(function()
	return game:GetService("StudioTestService"):ExecutePlayModeAsync(cfg)
end)
print("LAB_DONE", ok, tostring(r))
