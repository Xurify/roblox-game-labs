--!strict
--[[ Thumbs: the buttons for a finger. Hands makes them, places them and knows when they are there; here they get their enamel,
their picture and the way they give under the thumb.
  Thumbs.step(dt, gui, one?, two?)     gui = PlayerGui.Thumbs. one, two = the pictures of what you can do now (icons of Ride) ]]
local Act = require(script.Parent.Act)
local Goods = require(script.Parent.Goods)
local Move = require(script.Parent.Move)

local Thumbs = {}
local PICTURE: { [string]: string } =
	{ point = "paw", left = "left", right = "right", slow = "slow", horn = "horn", leave = "off", sing = "music" }
type Thumb = {
	button: TextButton,
	plate: ImageLabel,
	icon: ImageLabel,
	size: UIScale,
	k: Move.Spring,
	down: boolean,
	seen: boolean,
	shows: string,
}
local dressed: { [Instance]: { Thumb } } = {}

local function dress(b: TextButton): Thumb
	b.Text = ""
	b.BackgroundTransparency = 1
	b.AutoButtonColor = false
	for _, o in b:GetChildren() do
		if o:IsA("UIStroke") or o:IsA("UICorner") then
			o:Destroy()
		end
	end
	local body = Instance.new("Frame")
	body.Name = "Body"
	body.BackgroundTransparency = 1
	body.AnchorPoint = Vector2.new(0.5, 0.5)
	body.Position = UDim2.fromScale(0.5, 0.5)
	body.Size = UDim2.fromScale(1, 1)
	body.Parent = b
	-- the round plate is 106 of the 128 its picture is wide
	local plate = Goods.image(body, "round", 0, 0)
	plate.Position = UDim2.fromScale(0.5, 0.52)
	plate.Size = UDim2.fromScale(1.21, 1.26)
	local icon = Goods.image(body, "do_" .. (PICTURE[b.Name] or "take"), 0, 0)
	icon.Position = UDim2.fromScale(0.5, 0.5)
	icon.Size = UDim2.fromScale(0.58, 0.58)
	icon.ZIndex = 2
	local t: Thumb = {
		button = b,
		plate = plate,
		icon = icon,
		size = Move.scale(body, 0.6),
		k = Move.spring(0.6, 24, 0.5),
		down = false,
		seen = false,
		shows = "",
	}
	b.InputBegan:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			t.down = true
		end
	end)
	b.InputEnded:Connect(function(i)
		if i.UserInputType == Enum.UserInputType.Touch or i.UserInputType == Enum.UserInputType.MouseButton1 then
			t.down = false
		end
	end)
	return t
end

function Thumbs.step(dt: number, gui: Instance?, one: string?, two: string?)
	if not gui or not (gui :: ScreenGui).Enabled then
		return
	end
	local list = dressed[gui]
	if not list then
		local made: { Thumb } = {}
		for _, b in gui:GetChildren() do
			if b:IsA("TextButton") then
				table.insert(made, dress(b))
			end
		end
		dressed[gui] = made
		list = made
	end
	for _, t in list :: { Thumb } do
		local here = t.button.Visible
		if here and not t.seen then
			-- it comes with a small jump
			t.k.x, t.k.v = 0.55, 0
		end
		t.seen = here
		if here then
			t.k.to = if t.down then 0.86 else 1
			t.size.Scale = math.max(0.1, t.k:step(dt))
			local want = if t.button.Name == "use" then one elseif t.button.Name == "alt" then two else nil
			if want and want ~= t.shows then
				t.shows = want
				local picture, plate = Act.picture(want)
				Goods.show(t.icon, picture)
				Goods.show(
					t.plate,
					if plate == "badge_red"
						then "round_red"
						elseif plate == "badge_green" then "round_green"
						else "round"
				)
				t.k.v += 3
			end
		end
	end
end

return Thumbs
