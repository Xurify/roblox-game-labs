--!strict
--[[ Fares: at the fork a ticket is pinned to each of the two real signs: what the next passenger pays, what you keep.
  Fares.build(parent)
  Fares.step(dt, info?)     info = { home, next, pick = -1 left to 1 right, can, wheel = you drive }
  Fares.press               function(side: -1 | 1 | 0), for thumbs ]]
local UserInputService = game:GetService("UserInputService")

local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Fares = {}
export type Info = { home: number, next: number, pick: number, can: boolean, wheel: boolean }
Fares.press = function(_: number) end

type One = {
	frame: Frame,
	size: UIScale,
	money: TextLabel,
	coin: ImageLabel,
	who: ImageLabel?,
	tag: Frame,
	letter: TextLabel,
	k: Move.Spring,
	pick: Move.Spring,
	turn: Move.Spring,
	side: number,
	x: number,
	drop: number,
	at: Vector3?,
}
local both: { One } = {}
local shown = false
local chosen = 0
local t = 0

local function build(parent: Instance, side: number): One
	-- hangs from the pin: turns around its upper edge
	local frame = Instance.new("Frame")
	frame.Name = if side < 0 then "NextStop" else "Depot"
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(260, 264)
	frame.BackgroundTransparency = 1
	frame.Visible = false
	frame.ZIndex = 3
	frame.Parent = parent
	local size = Move.scale(frame, 0)
	Goods.image(frame, if side < 0 then "fare" else "fare_home", 130, 132 + 52).ZIndex = 1
	local money = Instance.new("TextLabel")
	money.Name = "Coins"
	money.BackgroundTransparency = 1
	money.AnchorPoint = Vector2.new(0.5, 0.5)
	money.Size = UDim2.fromOffset(110, 70)
	money.Position = UDim2.fromOffset(if side < 0 then 128 else 108, 132 + 52)
	money.FontFace = Look.BIG
	money.TextSize = 62
	money.TextColor3 = Look.INK
	money.ZIndex = 2
	money.Parent = frame
	local coin = Goods.image(frame, "coin", if side < 0 then 192 else 184, 132 + 50, Vector2.new(56, 58))
	coin.ZIndex = 2
	local who: ImageLabel? = nil
	if side < 0 then
		-- for each one you fetch
		local w = Goods.image(frame, "one", 66, 132 + 51, Vector2.new(58, 58))
		w.ZIndex = 2
		who = w
	end
	local pin = Goods.image(frame, "pin", 131, 132 + 14)
	pin.ZIndex = 4
	local tag = Instance.new("Frame")
	tag.Name = "Key"
	tag.AnchorPoint = Vector2.new(0.5, 0.5)
	tag.Position = UDim2.fromOffset(if side < 0 then 44 else 216, 132 + 104)
	tag.Size = UDim2.fromOffset(56, 60)
	tag.BackgroundTransparency = 1
	tag.Rotation = side * 8
	tag.ZIndex = 5
	tag.Parent = frame
	Move.scale(tag, 1.45)
	Goods.image(tag, "key", 28, 30).ZIndex = 1
	local letter = Instance.new("TextLabel")
	letter.Name = "Letter"
	letter.BackgroundTransparency = 1
	letter.AnchorPoint = Vector2.new(0.5, 0.5)
	letter.Position = UDim2.fromOffset(28, 33)
	letter.Size = UDim2.fromOffset(40, 30)
	letter.FontFace = Look.CALM
	letter.TextSize = 26
	letter.TextColor3 = Color3.fromHex("43240F")
	letter.Text = if side < 0 then "A" else "D"
	letter.ZIndex = 2
	letter.Parent = tag
	local press = Instance.new("TextButton")
	press.Name = "Go"
	press.Position = UDim2.fromOffset(0, 126)
	press.Size = UDim2.fromOffset(260, 134)
	press.BackgroundTransparency = 1
	press.Text = ""
	press.ZIndex = 6
	press.Selectable = false
	press.Parent = frame
	press.MouseButton1Down:Connect(function()
		Fares.press(side)
	end)
	press.MouseButton1Up:Connect(function()
		Fares.press(0)
	end)
	press.MouseLeave:Connect(function()
		Fares.press(0)
	end)
	return {
		frame = frame,
		size = size,
		money = money,
		coin = coin,
		who = who,
		tag = tag,
		letter = letter,
		k = Move.spring(0, 15, 0.5),
		pick = Move.spring(0, 14, 0.7),
		turn = Move.spring(0, 8, 0.2),
		side = side,
		x = 0,
		drop = 0,
		at = nil,
	}
end
function Fares.build(parent: Instance)
	both = { build(parent, -1), build(parent, 1) }
end

-- the outer ends of the two boards of the real fork
local function boards(): { [number]: Vector3 }
	local out = {}
	local world = workspace:FindFirstChild("World")
	local fork = world and world:FindFirstChild("Fork", true)
	if fork then
		for _, p in fork:GetDescendants() do
			if p.Name == "Words" and p:IsA("BasePart") then
				local gui = p:FindFirstChildOfClass("SurfaceGui")
				local label = gui and gui:FindFirstChildOfClass("TextLabel")
				if label then
					local side = if label.Text == "Depot" then 1 else -1
					-- the lower outer corner, whichever way the board is turned
					local a = p.CFrame * CFrame.new(p.Size.X * 0.33, -p.Size.Y * 0.36, 0)
					local b = p.CFrame * CFrame.new(-p.Size.X * 0.33, -p.Size.Y * 0.36, 0)
					out[side] = if (a.X - b.X) * side > 0 then a.Position else b.Position
				end
			end
		end
	end
	return out
end

function Fares.step(dt: number, info: Info?)
	if not info and not shown then
		return
	end
	t += dt
	local cam = workspace.CurrentCamera :: Camera
	local v = cam.ViewportSize
	local f = Move.fitted
	local pad = UserInputService.PreferredInput
	if info and not shown then
		shown = true
		chosen = 0
		local at = boards()
		for _, o in both do
			o.at = at[o.side]
			o.drop = 0
			o.k.x, o.k.v = 0, 0
		end
		both[1].money.Text = "+" .. tostring(info.next)
		both[2].money.Text = tostring(info.home)
		Move.sound("ui_fare")
	end
	if info then
		chosen = info.pick
	end
	local any = false
	for i, o in both do
		local on = info ~= nil and (o.side > 0 or info.can)
		o.k.to = if on then 1 else 0
		o.k.speed, o.k.bounce = if on then 13 + i * 2 else 24, if on then 0.5 else 1
		local k = o.k:step(dt)
		if not info then
			-- steered: that one is torn from the pin and flies, the other one just goes
			if math.abs(chosen) > 0.5 and math.sign(chosen) == o.side then
				o.drop += dt
				k = math.max(0, 1 - o.drop / 0.45)
			end
		end
		if k < 0.02 and not on then
			o.frame.Visible = false
			continue
		end
		any = true
		local x, y, scale = v.X * (0.5 + o.side * 0.24), v.Y * 0.3, 0.86 * f
		if o.at then
			local p, seen = cam:WorldToViewportPoint(o.at)
			if seen then
				x, y = p.X, p.Y
				-- as big as something pinned there, but never too small to read
				scale =
					math.clamp(5.4 * v.Y / (2 * math.tan(math.rad(cam.FieldOfView / 2)) * p.Z) / 260, 0.6 * f, 1.1 * f)
			end
			-- through a wall you do not see it
			local eye = cam.CFrame.Position
			local way = o.at - eye
			local s = if math.abs(way.Z) > 1 then (-23.5 - eye.Z) / way.Z else 0
			local glass = eye + way * s
			if not seen or (eye.Z > -23.5 and (math.abs(glass.X) > 6 or glass.Y < 3 or glass.Y > 9)) then
				o.frame.Visible = false
				continue
			end
		end
		if pad == Enum.PreferredInput.Touch then
			scale = math.max(scale, 0.62)
		end
		local pick = if info then math.max(0, info.pick * o.side) else math.max(0, chosen * o.side)
		o.pick.to = pick
		local e = o.pick:step(dt)
		if o.frame.Visible and not Move.calm() then
			o.turn.v += math.clamp((x - o.x) / f, -30, 30) * 0.8
		end
		o.x = x
		local fly = o.drop * o.drop * 2600 * f
		o.frame.Position = UDim2.fromOffset(x + o.side * o.drop * 300 * f, y - fly * 0.4)
		o.frame.Rotation = math.clamp(o.turn:step(dt), -25, 25)
			+ o.side * (3 + e * 5)
			+ (if Move.calm() then 0 else math.sin(t * 1.3 + i) * 1.4)
			+ o.side * o.drop * 80
		o.size.Scale = math.max(0.01, scale * (0.4 + 0.6 * k) * (1 + e * 0.34))
		o.frame.ZIndex = if e > 0.1 then 4 else 3
		o.tag.Visible = info ~= nil and info.wheel and pad ~= Enum.PreferredInput.Touch
		o.letter.Text = if pad == Enum.PreferredInput.Gamepad
			then (if o.side < 0 then "L" else "R")
			else (if o.side < 0 then "A" else "D")
		o.frame.Visible = true
	end
	if not info and not any then
		shown = false
	end
end

return Fares
