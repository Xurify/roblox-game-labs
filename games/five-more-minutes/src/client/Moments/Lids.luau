--!strict
--[[ Your own eyelids: shut while the game is being sewn, with the light of a lamp through the skin; then they open.
  Lids.shut()  first thing of all      Lids.open()      Lids.closed: boolean ]]
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local ReplicatedFirst = game:GetService("ReplicatedFirst")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Sew = require(Client.Ui.Sew)

local Lids = {}
Lids.closed = false

local gui = Instance.new("ScreenGui")
gui.Name = "Lids"
gui.DisplayOrder = 40
gui.ResetOnSpawn = false
gui.IgnoreGuiInset = true
gui.ScreenInsets = Enum.ScreenInsets.None
gui.Enabled = false
gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)

local SKIN = Color3.fromRGB(84, 26, 18) -- before the picture is painted
local lids: { ImageLabel } = {}
local gap = Instance.new("NumberValue") -- 0 shut, 1 wide open
local W, H = 256, 160
for i = 1, 2 do
	local l = Instance.new("ImageLabel")
	l.Name = if i == 1 then "Upper" else "Lower"
	l.BorderSizePixel = 0
	l.BackgroundColor3 = SKIN
	l.AnchorPoint = Vector2.new(0.5, if i == 1 then 1 else 0)
	l.Size = UDim2.fromScale(1.3, 1.1)
	l.Rotation = if i == 1 then 0 else 180
	l.AnchorPoint = Vector2.new(0.5, 0.5)
	l.Parent = gui
	lids[i] = l
end

-- the edge of a lid: warm skin with lamplight in it, darker towards the lashes
local function paint()
	local image = Sew.paint(W, H, function(x, y)
		local u, v = (x / W - 0.5) * 2, y / H
		local rim = 0.76 - 0.18 * u * u -- the lid is lowest in the middle
		local d = (rim - v) * H -- pixels above the rim
		local lamp = math.exp(-((u + 0.35) ^ 2 * 2.2 + (v - 0.55) ^ 2 * 3.5))
		local vein = math.noise(u * 3 + 7, v * 5, 1.4) * 0.12 + math.noise(u * 9, v * 14, 4.1) * 0.05
		local k = (0.34 + 0.9 * lamp + vein) * (0.55 + 0.45 * Sew.edge(0, 26, d))
		local a = Sew.edge(-1.5, 3.5, d)
		-- lashes: thin, uneven, out of focus
		local lash = 0
		local n = (u + 1) * 26
		for i = math.floor(n) - 2, math.floor(n) + 3 do
			local long = 14 + 12 * Sew.hash(i, 2)
			local down = math.clamp(-d / long, 0, 1)
			local lean = ((i - 26) * 0.05 + 0.5 * (Sew.hash(i, 5) - 0.5)) * down * (1 + 0.6 * down)
			local off = math.abs(n - i - 0.5 - 0.5 * (Sew.hash(i, 9) - 0.5) - lean) * 4.9
			local thick = 1.35 * (1 - 0.75 * down)
			if d < 3 then
				lash = math.max(lash, (1 - Sew.edge(thick * 0.3, thick + 0.9, off)) * (1 - Sew.edge(0.7, 1, -d / long)))
			end
		end
		local r, g, b = 0.84 * k, 0.36 * k, 0.2 * k
		if a < 1 then
			local o = lash * 0.75 * (1 - a)
			local whole = a + o
			if whole > 0 then
				r, g, b = r * a / whole, g * a / whole, b * a / whole
			end
			return r + 0.05 * (1 - a), g + 0.02, b + 0.02, whole
		end
		return r, g, b, 1
	end)
	for _, l in lids do
		if image then
			l.ImageContent = image
			l.BackgroundTransparency = 1
		end
	end
	local first = gui.Parent and gui.Parent:FindFirstChild("Shut") -- the plain one from src/first
	if first then
		first:Destroy()
	end
end

local function place()
	local k = gap.Value
	local t = os.clock()
	local breath = if Lids.closed then 0.006 * math.sin(t * 1.3) else 0
	-- shut, the two edges lie well over each other
	local y = 0.27 + breath + 0.72 * k
	lids[1].Position = UDim2.fromScale(0.5, 0.5 - y + 0.18)
	lids[2].Position = UDim2.fromScale(0.5, 0.5 + y - 0.18)
	local glow = if Lids.closed then 0.9 + 0.1 * math.sin(t * 0.9) else 1
	local c = Color3.new(glow, glow, glow)
	lids[1].ImageColor3, lids[2].ImageColor3 = c, c:Lerp(Color3.new(0, 0, 0), 0.12)
end

local run: RBXScriptConnection? = nil
function Lids.shut()
	Lids.closed = true
	gap.Value = 0
	gui.Enabled = true
	place()
	pcall(function()
		ReplicatedFirst:RemoveDefaultLoadingScreen()
	end)
	run = run or RunService.RenderStepped:Connect(place)
	task.spawn(paint)
end

-- a little, a blink, and then wide
function Lids.open()
	if not Lids.closed then
		return
	end
	Lids.closed = false
	Motion.spring(gap, { Value = 0.3 }, 1.1, 1)
	task.wait(0.55)
	Motion.spring(gap, { Value = 0.06 }, 2.6, 1)
	task.wait(0.2)
	Motion.spring(gap, { Value = 1.45 }, 0.75, 1)
	task.wait(1.6)
	if run then
		run:Disconnect()
		run = nil
	end
	gui.Enabled = false
end

return Lids
