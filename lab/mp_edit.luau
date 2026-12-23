-- Runs at command-bar level: a multiplayer test with N clients.
local cfg = game:GetService("HttpService"):JSONDecode(game:GetService("ServerStorage"):FindFirstChild("__LabConfig").Value)
print("LAB_PLAY multiplayer", cfg.players)
local ok, r = pcall(function()
	return game:GetService("StudioTestService"):ExecuteMultiplayerTestAsync(cfg.players, cfg)
end)
print("LAB_DONE", ok, tostring(r))
