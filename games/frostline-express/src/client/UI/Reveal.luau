--!strict
-- Reveal: the conductor deals you a ticket. It lands face down, flips to your job, then the punch tells you
-- which side you are on. It ends up in the corner of the screen as the ticket you play with.
local Players = game:GetService("Players")
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Hud = require(script.Parent.Hud)
local P = Look.P

local Reveal = { busy = false }
local canvas: Frame? = nil
local revealGui: ScreenGui? = nil
local W, H = 660, 280
local RED = Color3.fromRGB(176, 44, 40)

local function ensureCanvas(): Frame
	if not canvas then
		local frame, gui = Look.canvas("Reveal", 35)
		canvas = frame
		revealGui = gui
		gui.Enabled = false
	end
	return canvas :: Frame
end

function Reveal.init() end

local function centred(parent: Instance, text: string, size: number, color: Color3, y: number, font: Font?): TextLabel
	return Look.text(parent, text, size, color, {
		FontFace = font or Look.Bold,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, y),
		Size = UDim2.fromOffset(W - 60, size + 12),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
	})
end

-- Something bigger is on screen: the ticket goes to the corner unseen.
function Reveal.drop()
	if canvas then
		canvas.Visible = false
	end
	if revealGui then
		revealGui.Enabled = false
	end
end

-- after() runs once the ticket is in the corner.
function Reveal.play(me: any, crew: any, line: string, after: () -> ())
	Reveal.busy = true
	local host = ensureCanvas()
	local show = Bus.open == nil
	host.Visible = show
	if revealGui then
		revealGui.Enabled = show
	end
	local traitor = me.traitor == true
	local rig = Look.frame(host, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, -220),
		Size = UDim2.fromOffset(W, H),
		Rotation = -14,
	})
	local scale = Instance.new("UIScale")
	scale.Scale = 0.78
	scale.Parent = rig
	local card = Look.plate(rig, "ticket", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1, 1),
	})
	local function face(): Frame
		local clip = Look.frame(card, { Size = UDim2.fromScale(1, 1), ClipsDescendants = true })
		local inner = Look.frame(clip, {
			Name = "Inner",
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(W, H),
		})
		return inner
	end
	local back = face()
	Look.picture(back, "engine", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 34),
		Size = UDim2.fromOffset(190, 111),
		ImageColor3 = P.LacquerDark,
	})
	centred(back, "Frostline Express", 40, P.LacquerDark, 150, Look.Display)
	centred(back, "Keep this ticket hidden", 23, Color3.fromRGB(120, 78, 58), 206)

	local function waitOrMove(seconds: number)
		local till = os.clock() + seconds
		while os.clock() < till do
			local lp = Players.LocalPlayer
			local char = lp and lp.Character
			local hum = char and char:FindFirstChildOfClass("Humanoid")
			if hum and hum.MoveDirection.Magnitude > 0.15 then
				return
			end
			task.wait(0.05)
		end
	end

	Sfx.play("slip")
	-- Keep the ticket high above the first job so it never covers the firebox or prompt.
	Motion.spring(rig, { Position = UDim2.fromScale(0.5, 0.24), Rotation = -2 }, 2.8, 0.65)
	waitOrMove(0.45)

	-- flip
	Sfx.play("page")
	Motion.tween(card, 0.16, { Size = UDim2.new(0, 10, 1.06, 0) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.wait(0.17)
	if back.Parent then
		back.Parent:Destroy()
	end
	local front = face()
	local frame = Look.frame(front, {
		Position = UDim2.fromOffset(30, 28),
		Size = UDim2.fromOffset(184, 224),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.LacquerDark,
		ClipsDescendants = true,
	})
	Look.round(frame, 8)
	Look.line(frame, P.BrassDark, 3)
	if crew then
		Hud.portrait(frame, crew, 1.55)
	end
	for i = 0, 14 do
		local dash = Look.frame(front, {
			Position = UDim2.fromOffset(238, 26 + i * 16),
			Size = UDim2.fromOffset(3, 9),
			BackgroundTransparency = 0,
			BackgroundColor3 = Color3.fromRGB(150, 116, 80),
		})
		Look.round(dash, 2)
	end
	local kind = Look.text(front, "ADMIT ONE", 22, Color3.fromRGB(150, 60, 50), {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(266, 30),
		Size = UDim2.fromOffset(300, 26),
	})
	local role = Look.text(front, tostring(me.role), 52, P.Ink, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(264, 58),
		Size = UDim2.fromOffset(370, 62),
	})
	local note = Look.text(front, line, 23, Color3.fromRGB(96, 68, 52), {
		Position = UDim2.fromOffset(266, 126),
		Size = UDim2.fromOffset(360, 56),
		TextWrapped = true,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	Motion.spring(card, { Size = UDim2.fromScale(1, 1) }, 3.4, 0.55)
	Motion.spring(rig, { Rotation = 2 }, 2.6, 0.5)
	waitOrMove(0.55)

	-- the punch: a hole goes through, a paper disc drops out, and the stamp says whose side you are on
	Sfx.play("stamp")
	Sfx.play("snapped")
	Motion.shake(if traitor then 0.5 else 0.25)
	Motion.impulse(rig, "Rotation", -60, 3, 0.4)
	Motion.pop(card, 0.12)
	local hole = Look.frame(front, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(W - 48, 48),
		Size = UDim2.fromOffset(34, 34),
		BackgroundTransparency = 0,
		BackgroundColor3 = Color3.fromRGB(30, 18, 24),
	})
	Look.round(hole)
	Look.line(hole, Color3.fromRGB(150, 116, 80), 2)
	local chad = Look.frame(rig, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(W - 48, 48),
		Size = UDim2.fromOffset(32, 32),
		BackgroundTransparency = 0,
		BackgroundColor3 = P.Paper,
		ZIndex = 5,
	})
	Look.round(chad)
	Motion.tween(
		chad,
		0.75,
		{ Position = UDim2.fromOffset(W + 30, H + 260), Size = UDim2.fromOffset(32, 8), BackgroundTransparency = 1 },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	if traitor then
		Look.dress(card, "ticketRed")
		role.TextColor3, note.TextColor3, kind.TextColor3 = P.Cream, P.BrassLight, P.Amber
		kind.Text = "SECRET ORDERS"
	end
	local word = if traitor then "TRAITOR" else "LOYAL CREW"
	local tint = if traitor then P.Amber else RED
	local stamp = Look.frame(front, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(410, 218),
		Size = UDim2.fromOffset(if traitor then 236 else 280, 60),
		Rotation = -5,
	})
	Look.round(stamp, 8)
	Look.line(stamp, tint, 4)
	Look.text(stamp, word, 38, tint, {
		FontFace = Look.Display,
		Size = UDim2.fromScale(1, 1),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextTruncate = Enum.TextTruncate.None,
	})
	local press = Instance.new("UIScale")
	press.Scale = 2.2
	press.Parent = stamp
	Motion.spring(press, { Scale = 1 }, 7, 0.7)
	Sfx.play(if traitor then "sideDark" else "sideLight")
	waitOrMove(if traitor then 1.4 else 0.95)

	Sfx.play("slip")
	Motion.tween(
		rig,
		0.42,
		{ Position = UDim2.new(0, 190, 1, -93), Rotation = 0 },
		Enum.EasingStyle.Quart,
		Enum.EasingDirection.InOut
	)
	Motion.tween(scale, 0.42, { Scale = 0.5 }, Enum.EasingStyle.Quart, Enum.EasingDirection.InOut)
	task.wait(0.4)
	rig:Destroy()
	Reveal.busy = false
	if revealGui then
		revealGui.Enabled = false
	end
	Hud.deal()
	after()
end

function Reveal.line(me: any): string
	if me.traitor then
		return "Freeze this train before Aurora. Do not get caught."
	end
	local n = 0
	for _, m in (Bus.snap and Bus.snap.crew) or {} do
		if m.status == "Active" then
			n += 1
		end
	end
	return `Keep the fire burning. Someone in this crew of {n} wants it cold.`
end

return Reveal
