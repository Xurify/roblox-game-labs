--!strict
-- Plate: the name board that hangs over the walker you are fighting. Name, ink-lined hull strip, and a ghost
-- that drains behind every hit so damage reads at a glance.
local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Theme = require(Client.Theme)
local Float = require(script.Parent.Float)
local Caption = require(script.Parent.Caption)
local C = Theme.C

local Plate = {}

local bill: Frame? = nil
local holder: Frame
local fill: Frame
local ghost: Frame
local name: TextLabel
local lastHp = 1
local current: Model? = nil

local WIDTH = 250
local tally: TextLabel
local total, struck = 0, 0

-- Damage adds up beside the bar for as long as the volley keeps landing.
function Plate.hurt(n: number)
	if not bill then
		return
	end
	local now = os.clock()
	total = if now - struck > 0.9 then n else total + n
	struck = now
	tally.Text = "-" .. math.floor(total)
	tally.Visible = true
	Motion.pop(tally, 1.4)
	task.delay(1, function()
		if os.clock() - struck >= 0.95 and tally.Parent then
			tally.Visible = false
		end
	end)
end

local function build(at: BasePart)
	local b = Float.new(at, 300, 92, 33, true)
	holder = Theme.frame(b, { Size = UDim2.fromScale(1, 1) })
	local bar = Theme.panel(holder, "bar", C.ink, {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -6),
		Size = UDim2.fromOffset(WIDTH + 14, 32),
	})
	local clip = Theme.frame(bar, {
		Position = UDim2.fromOffset(7, 7),
		Size = UDim2.new(1, -14, 1, -14),
		ClipsDescendants = true,
	})
	ghost = Theme.frame(clip, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.cream,
		BackgroundTransparency = 0,
	})
	fill = Theme.frame(clip, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = C.coral,
		BackgroundTransparency = 0,
	})
	for i = 1, 3 do
		Theme.frame(clip, {
			Position = UDim2.new(i / 4, -2, 0, 0),
			Size = UDim2.new(0, 4, 1, 0),
			BackgroundColor3 = C.ink,
			BackgroundTransparency = 0,
			ZIndex = 4,
		})
	end
	name = Theme.letter(holder, "", 34, C.cream, {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.fromScale(0.5, 0),
		Size = UDim2.new(1.4, 0, 0, 48),
		TextXAlignment = Enum.TextXAlignment.Center,
		ZIndex = 5,
	}, 5, 4)
	tally = Theme.letter(holder, "", 40, C.saffron, {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(1, -4, 1, -24),
		Size = UDim2.fromOffset(120, 48),
		TextXAlignment = Enum.TextXAlignment.Left,
		Rotation = -5,
		Visible = false,
		ZIndex = 6,
	}, 5, 4)
	bill = b
end

function Plate.step(ship: Model?, locked: boolean)
	local deck = ship and ship:FindFirstChild("Deck")
	-- the duel card already carries the name
	if not ship or not deck or not deck:IsA("BasePart") or Caption.dueling() then
		current = nil
		if bill then
			Float.drop(bill)
			bill = nil
		end
		return
	end
	local hp = ship:GetAttribute("Hp")
	local f = if typeof(hp) == "number" then math.clamp(hp, 0, 1) else 1
	if ship ~= current then
		current = ship
		if bill then
			Float.move(bill, deck)
		else
			build(deck)
		end
		lastHp = f
		fill.Size = UDim2.fromScale(f, 1)
		ghost.Size = UDim2.fromScale(f, 1)
		local title = ship:GetAttribute("Title")
		name.Text = string.upper(if typeof(title) == "string" then title else "Raider")
		Motion.scaleOf(holder).Scale = 0.4
		Motion.spring(Motion.scaleOf(holder), { Scale = 1 }, 5, 0.5)
	end
	if f < lastHp - 0.001 then
		fill.Size = UDim2.fromScale(f, 1)
		Motion.tween(ghost, 0.55, { Size = UDim2.fromScale(f, 1) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Motion.impulse(holder, "Rotation", math.random(-1, 1) * 50 + 25, 5, 0.3)
		Motion.pop(holder, 1)
	elseif f > lastHp then
		fill.Size = UDim2.fromScale(f, 1)
		ghost.Size = UDim2.fromScale(f, 1)
	end
	lastHp = f
	name.TextTransparency = if locked then 0 else 0.15
end

return Plate
