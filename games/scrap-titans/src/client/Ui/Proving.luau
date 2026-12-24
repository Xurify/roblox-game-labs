--!strict
-- The panel in the test area: switch any part on or off, see how hard you hit, go home.
-- The mouse is busy aiming there, so every button has a number key.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Rules = require(ReplicatedStorage.Shared.Sim.Climb)

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Proving = {}
local C = Enum.TextXAlignment.Center
local gui: ScreenGui
local open = false
local send: (string, { [string]: any }?) -> ()
local buttons: { any } = {}
local meter: TextLabel
local shown = -1

local function press(i: number)
	if open then
		Sfx.play("snap")
		send("fit", { i = i })
	end
end

function Proving.update(p: { [string]: any })
	if type(p.on) == "table" then
		for i, b in buttons do
			b.color(if p.on[i] then "yellow" else "cream")
		end
	end
	local dps = math.floor((tonumber(p.dps) or 0) + 0.5)
	if dps ~= shown then
		shown = dps
		meter.Text = tostring(dps)
	end
end

function Proving.show(v: boolean)
	open = v
	gui.Enabled = v
end

function Proving.init(action: (string, { [string]: any }?) -> ())
	send = action
	gui = Screen.layer("Proving", 12)
	gui.Enabled = false
	local side = Box.cluster(gui, Vector2.new(1, 0), UDim2.new(1, -20, 0, 14), 270, 520, 0.56)
	Box.panel(side, "inkcard", { size = UDim2.fromOffset(270, 96) })
	Box.text(side, {
		text = "DAMAGE A SECOND",
		px = 26,
		color = Art.White,
		x = C,
		pos = UDim2.fromOffset(0, 8),
		size = UDim2.fromOffset(270, 30),
		z = 4,
	})
	meter = Box.text(side, {
		text = "0",
		px = 50,
		font = Art.Display,
		color = Art.Yellow,
		x = C,
		pos = UDim2.fromOffset(0, 36),
		size = UDim2.fromOffset(270, 56),
		z = 4,
	})
	for i = 1, Rules.Rungs do
		buttons[i] = Box.button(side, {
			text = Rules.loot(i),
			px = 23,
			color = "cream",
			key = tostring(i),
			pos = UDim2.fromOffset(0, 106 + (i - 1) * 66),
			size = UDim2.fromOffset(270, 58),
			name = "Fit" .. i,
			click = function()
				press(i)
			end,
		})
	end
	for n, row in { { "ALL", "6", 6 }, { "NONE", "0", 0 } } :: { { any } } do
		Box.button(side, {
			text = row[1],
			px = 23,
			color = "cream",
			key = row[2],
			pos = UDim2.fromOffset((n - 1) * 138, 106 + Rules.Rungs * 66),
			size = UDim2.fromOffset(132, 58),
			name = "Fit" .. row[1],
			click = function()
				press(row[3])
			end,
		})
	end
	local KEYS: { [Enum.KeyCode]: number } = {
		[Enum.KeyCode.One] = 1,
		[Enum.KeyCode.Two] = 2,
		[Enum.KeyCode.Three] = 3,
		[Enum.KeyCode.Four] = 4,
		[Enum.KeyCode.Five] = 5,
		[Enum.KeyCode.Six] = 6,
		[Enum.KeyCode.Zero] = 0,
	}
	UserInputService.InputBegan:Connect(function(io: InputObject, typed: boolean)
		local i = KEYS[io.KeyCode]
		if i and not typed then
			press(i)
		end
	end)
end

return Proving
