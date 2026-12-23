local fs = require("@lune/fs")
local process = require("@lune/process")
local roblox = require("@lune/roblox")
local src, dst, dir, cfg = process.args[1], process.args[2], process.args[3], process.args[4]
local cdrv, sdrv = process.args[5], process.args[6]
local game = roblox.deserializePlace(fs.readFile(src))
local New = roblox.Instance.new
local function sv(name, value, parent)
	local v = New("StringValue")
	v.Name = name
	v.Value = value
	v.Parent = parent
end
cfg = fs.readFile(cfg)
sv("__LabConfig", cfg, game:GetService("ServerStorage"))
local s = New("Script")
s.Name = "__LabServer"
s.Source = fs.readFile(dir .. "/lab_server.luau")
s.Parent = game:GetService("ServerScriptService")
local function find(p, n, c)
	local x = p:FindFirstChild(n)
	if not x then
		x = New(c)
		x.Name = n
		x.Parent = p
	end
	return x
end
local l = New("LocalScript")
l.Name = "__LabClient"
l.Source = fs.readFile(dir .. "/lab_client.luau")
l.Parent = game:GetService("ReplicatedFirst")
sv("Config", cfg, l)
if cdrv and cdrv ~= "-" then
	local m = New("ModuleScript")
	m.Name = "Driver"
	m.Source = fs.readFile(cdrv)
	m.Parent = l
end
if sdrv and sdrv ~= "-" then
	local m = New("ModuleScript")
	m.Name = "ServerDriver"
	m.Source = fs.readFile(sdrv)
	m.Parent = s
end
fs.writeFile(dst, roblox.serializePlace(game))
