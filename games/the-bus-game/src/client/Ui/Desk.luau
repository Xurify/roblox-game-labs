--!strict
--[[ Desk: what lies in front of you until you put it away: ticket, clipboard, log book, ticket rack, coat.
  local d = Desk.open(parent, { name, w, h, x?, y?, from?, turn?, least?, key?, back?, step? })
      from = "below", "above", "right", "near": where it comes from. w, h: room it needs, units. x, y: its middle, 0 to 1 of the screen
      key() for E, Enter, A. back() for Q, Backspace, B
  d.frame      put things in here            d.close(way?)    goes; can be called half way
  Desk.plate(parent, text, x, y, w, h, act, letter?) -> button     coral enamel in brass, a cream word
  Desk.touch(parent, x, y, w, h, act, body?) -> button             any other thing you can press ]]
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Cursor = require(script.Parent.Parent.Cursor)
local Cap = require(script.Parent.Cap)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)
local Settings = require(script.Parent.Settings)
local Look = require(script.Parent.Look)
local TitleIcons = require(game:GetService("ReplicatedStorage").Shared.TitleIcons)

local Desk = {}
export type Desk = {
	frame: Frame,
	close: (way: string?) -> (),
	open: boolean,
	jolt: (number) -> (),
	born: number,
	key: (() -> ())?,
	back: (() -> ())?,
	turn: Move.Spring,
	mouse: boolean, -- one needs the arrow for it
	shift: Vector2, -- moves its place, units
}
export type Plan = {
	name: string,
	w: number,
	h: number,
	x: number?,
	y: number?,
	from: string?,
	turn: number?,
	least: number?,
	key: (() -> ())?,
	back: (() -> ())?,
	step: ((number) -> ())?,
	speed: number?,
	still: boolean?, -- the mouse stays with the game
	level: boolean?, -- never turns: Roblox does not cut off what is inside something turned
	there: boolean?, -- stands in its place at once, because something that looked the same stood there before
	small: number?, -- how much larger than usual on a small screen, as far as there is room
}
local FROM = {
	below = Vector2.new(0, 1.15),
	above = Vector2.new(0, -1.15),
	right = Vector2.new(1.1, 0.1),
	left = Vector2.new(-1.1, 0.1),
	near = Vector2.new(0, 0.02), -- it fades in where it stands
} :: { [string]: Vector2 }

local stack: { Desk } = {}
local function rebind()
	local top = stack[#stack]
	local mouse = false
	for _, d in stack do
		mouse = mouse or d.mouse
	end
	Cursor.need("desk", mouse)
	if not top then
		ContextActionService:UnbindAction("SignsKey")
		ContextActionService:UnbindAction("SignsBack")
		return
	end
	ContextActionService:BindActionAtPriority("SignsKey", function(_, state, input)
		local d = stack[#stack]
		if not d or not d.key then
			return Enum.ContextActionResult.Pass
		end
		-- a gamepad that has chosen a button presses that one
		if input.KeyCode == Enum.KeyCode.ButtonA and GuiService.SelectedObject then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin and os.clock() - d.born > 0.4 then
			d.key()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3600, Enum.KeyCode.E, Enum.KeyCode.Return, Enum.KeyCode.ButtonA, Enum.KeyCode.ButtonX)
	ContextActionService:BindActionAtPriority("SignsBack", function(_, state)
		local d = stack[#stack]
		if not d or not d.back then
			return Enum.ContextActionResult.Pass
		end
		if state == Enum.UserInputState.Begin then
			d.back()
		end
		return Enum.ContextActionResult.Sink
	end, false, 3600, Enum.KeyCode.Q, Enum.KeyCode.Backspace, Enum.KeyCode.ButtonB)
end

function Desk.open(parent: Instance, o: Plan): Desk
	local frame = Set.frame(parent, o.name, o.w, o.h, 0, 0, 10 + #stack)
	local size = Move.scale(frame, 1)
	-- while something with a Modal button is there, the mouse is free
	if not o.still then
		local free = Instance.new("TextButton")
		free.Name = "Free"
		free.Size = UDim2.fromOffset(1, 1)
		free.BackgroundTransparency = 1
		free.Text = ""
		free.Modal = true
		free.Selectable = false
		free.Parent = frame
	end
	local from = FROM[o.from or "below"]
	local k = Move.spring(1, o.speed or 11, 0.66)
	k.to = 0
	if o.there then
		k.x = 0
	end
	local rest = o.turn or 0
	local turn = Move.spring(rest + (if o.from == "above" then -4 else 7), 9, 0.4)
	turn.to = rest
	local hit = Move.spring(0, 24, 0.35)
	local d: Desk
	d = {
		frame = frame,
		open = true,
		turn = turn,
		mouse = not o.still,
		shift = Vector2.zero,
		born = os.clock(),
		key = o.key,
		back = o.back,
		jolt = function(v: number)
			hit.v += v
		end,
		close = function(way: string?)
			if not d.open then
				return
			end
			d.open = false
			from = FROM[way or o.from or "below"] or from
			k.to, k.speed, k.bounce = 1, if from == FROM.near then 26 else 13, 1
			turn.to = rest + 6
			table.remove(stack, table.find(stack, d) or 0)
			rebind()
			if GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(frame) then
				GuiService.SelectedObject = nil
			end
			for _, b in frame:GetDescendants() do
				if b:IsA("GuiButton") then
					b.Modal = false
					b.Active = false
				end
			end
		end,
	}
	table.insert(stack, d)
	rebind()
	local clock = 0
	Move.run(function(dt)
		if not frame.Parent then
			return false
		end
		clock += dt
		local f = Set.fit(o.w, o.h, o.least)
		local x = k:step(dt)
		size.Scale = f * (1 + hit:step(dt) * 0.02)
		local sway = if Move.calm() then 0 else math.sin(clock * 0.9) * 0.25
		local center = o.x or 0.5
		if o.name == "Report" then
			center = math.max(center, math.min(0.5, (o.w * 0.5 + 18) * f / math.max(1, Set.view().X)))
		end
		frame.Position = UDim2.new(center + from.X * x, d.shift.X * f, (o.y or 0.5) + from.Y * x, d.shift.Y * f)
		frame.Rotation = if o.level then 0 else turn:step(dt) + sway
		if from == FROM.near then
			Set.fade(frame, 1 - x)
		end
		if o.step then
			o.step(dt)
		end
		if not d.open and x > 0.96 then
			frame:Destroy()
			return false
		end
		return true
	end)
	return d
end

-- a gamepad starts on this button
function Desk.first(b: GuiButton)
	if UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		task.defer(function()
			if b.Parent then
				GuiService.SelectedObject = b
			end
		end)
	end
end

function Desk.touch(
	parent: Instance,
	x: number,
	y: number,
	w: number,
	h: number,
	act: () -> (),
	body: GuiObject?,
	o: { hover: number?, lean: number? }?
): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Press"
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.ZIndex = 20
	b.Parent = parent
	Move.button(b, {
		act = act,
		body = body,
		hover = if o then o.hover else nil,
		lean = if o then o.lean else nil,
	})
	return b
end

function Desk.plate(
	parent: Instance,
	text: string,
	x: number,
	y: number,
	w: number,
	h: number,
	act: () -> (),
	letter: string?,
	colour: Color3?,
	icon: string? -- of TitleIcons: it stands on the left and the words begin beside it
): TextButton
	local b = Instance.new("TextButton")
	b.Name = "Plate"
	b.BackgroundTransparency = 1
	b.Text = ""
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.Position = UDim2.fromOffset(x, y)
	b.Size = UDim2.fromOffset(w, h)
	b.ZIndex = 12
	b.Parent = parent
	-- long words get smaller letters, never a wider plate
	local n = utf8.len(text) or #text
	if icon then
		Settings.plate(b, text, TitleIcons.word(w, h, n), colour)
		local word = b:FindFirstChild("Word") :: TextLabel
		word.AnchorPoint = Vector2.zero
		word.Position = UDim2.fromOffset(TitleIcons.LEFT, 0)
		word.Size = UDim2.new(1, -TitleIcons.LEFT, 1, 0)
		word.TextXAlignment = Enum.TextXAlignment.Left
		TitleIcons.put(b, icon, TitleIcons.tall(h), colour or Look.CORAL)
	else
		Settings.plate(b, text, math.min(h * 0.62, w * 0.86 / math.max(1, n * 0.46)), colour)
	end
	Move.button(b, { act = act, hover = 1.05, press = 0.94, lean = 0.8 })
	-- it is clicked, and E works too without a sign. Only a gamepad has to be told
	if letter and UserInputService.PreferredInput == Enum.PreferredInput.Gamepad then
		Cap.new(b, if letter == "Q" then "B" else "A", w - 30, h / 2, 36)
	end
	return b
end

return Desk
