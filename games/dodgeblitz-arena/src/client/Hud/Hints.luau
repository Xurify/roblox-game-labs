--!strict
-- Bottom right on desktop: drawn keys for the extra moves (the coach strip teaches throwing and catching). Each one leaves once you have used it a few times.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Controls = require(Client:WaitForChild("Controls", 10) :: ModuleScript) :: any
local Fx = require(Client:WaitForChild("Fx", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local Hints = {}

type Hint = {
	id: string,
	key: string,
	pad: string,
	text: string,
	need: string,
	uses: number,
	row: Frame?,
	keyLabel: TextLabel?,
	on: boolean,
	lastY: number,
}
local LIST: { Hint } = {
	{ id = "dash", key = "Shift", pad = "B", text = "Dash", need = "any", uses = 3, on = false, lastY = -1 },
	{ id = "pass", key = "G", pad = "RB", text = "Pass", need = "ball", uses = 2, on = false, lastY = -1 },
	{ id = "fake", key = "R", pad = "X", text = "Fake", need = "ball", uses = 2, on = false, lastY = -1 },
	{ id = "curl", key = "C", pad = "Y", text = "Ball up", need = "empty", uses = 1, on = false, lastY = -1 },
}
local root: Frame
local shown = false
local anyVisible = false
local lastPad: boolean? = nil

function Hints.init(layer: ScreenGui)
	root = Theme.make("Frame", {
		Name = "Hints",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -28, 1, -26),
		Size = UDim2.fromOffset(300, 220),
		Parent = layer,
	})
	Screen.autoScale(root, 0.6)
	for _, h in LIST do
		local row = Theme.make("Frame", {
			Name = h.id,
			BackgroundTransparency = 1,
			AnchorPoint = Vector2.new(1, 1),
			Size = UDim2.fromOffset(280, 42),
			Position = UDim2.new(1, 340, 1, 0),
			Parent = root,
		})
		local cap = Theme.keycap(row, h.key, 36)
		cap.AnchorPoint = Vector2.new(1, 0.5)
		cap.Position = UDim2.fromScale(1, 0.5)
		local label = Theme.text(row, "big", h.text, 24, Theme.paper, {
			Size = UDim2.new(1, -cap.Size.X.Offset - 12, 1, 0),
			TextXAlignment = Enum.TextXAlignment.Right,
		})
		Theme.stroke(label, Theme.ink, 3, true)
		h.row = row
		h.keyLabel = cap:FindFirstChildWhichIsA("TextLabel", true)
	end
end

function Hints.show(on: boolean)
	shown = on
end

function Hints.used(id: string)
	for _, h in LIST do
		if h.id == id then
			h.uses -= 1
			if h.row and h.on then
				Motion.pop(h.row, 1.4)
			end
		end
	end
end

function Hints.step(quiet: boolean)
	local allowed = shown and not quiet and Controls.live() and not UserInputService.TouchEnabled
	if not allowed and not anyVisible then
		return
	end
	local c = Players.LocalPlayer.Character
	local holding = c ~= nil and (c:GetAttribute("Holding") or "") ~= ""
	local pad = UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1
	local padChanged = pad ~= lastPad
	if padChanged then
		lastPad = pad
	end
	local y, n = 0, 0
	for i = #LIST, 1, -1 do
		local h = LIST[i]
		-- dashing comes first; the clever moves wait until you have thrown a few
		local clever = i > 1
		local on: boolean = allowed == true
			and h.uses > 0
			and (h.need == "any" or (h.need == "ball") == holding)
			and (not clever or Fx.stats.throws >= 3)
			and n < 2
		if on then
			n += 1
		end
		if h.row then
			if on ~= h.on then
				h.on = on
				h.lastY = y
				Motion.spring(
					h.row,
					{ Position = UDim2.new(1, if on then 0 else 340, 1, -y) },
					if on then 4 else 6,
					if on then 0.7 else 1
				)
			elseif on and y ~= h.lastY then
				h.lastY = y
				Motion.spring(h.row, { Position = UDim2.new(1, 0, 1, -y) }, 4, 0.8)
			end
			if on then
				y += 48
			end
			if padChanged and h.keyLabel then
				h.keyLabel.Text = if pad then h.pad else h.key
			end
		end
	end
	anyVisible = n > 0
end

return Hints
