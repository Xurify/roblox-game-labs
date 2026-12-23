--!strict
-- Everything that speaks for a moment and leaves: one line of guidance, gains at the edge, the film frame,
-- the brushed curtain between places.
local RunService = game:GetService("RunService")

local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local Brush = require(script.Parent.Brush)
local State = require(Client.State)
local View = require(Client.View.Camera)

local Cues = {}
local V = Vector2.new
local U = UDim2.new

local stage: Frame
local over: Frame
local under: Frame

local function wipe(on: Instance): (UIGradient, (number) -> ())
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0),
		NumberSequenceKeypoint.new(0.46, 0),
		NumberSequenceKeypoint.new(0.54, 1),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Rotation = 3
	g.Parent = on
	return g, function(k: number)
		g.Offset = V(k * 1.12 - 0.56, 0)
	end
end

---------------------------------------------------------------- one line, one stroke

type Line = { text: string, icon: string?, tone: string?, hold: number }
local lines: { Line } = {}
local speaking = false
local stamp = 0

local function speak()
	if speaking then
		return
	end
	speaking = true
	while #lines > 0 do
		-- The hide has the floor: news waits until it is put away.
		while State.place == "results" do
			RunService.RenderStepped:Wait()
		end
		local line = table.remove(lines, 1)
		if not line then
			break
		end
		stamp += 1
		local me = stamp
		local hot = line.tone == "blood"
		local g = Brush.group(
			stage,
			{ size = UDim2.fromOffset(760, 76), pos = U(0.5, 0, 0, 176), anchor = V(0.5, 0.5) },
			"Line"
		)
		local stroke =
			Brush.art(g, "stroke", { size = UDim2.fromScale(1, 1) }, if hot then Brush.Blood else Brush.Soot, 0.06)
		local row = Brush.box(g, { z = 2 })
		Brush.line(row, 12, false, "center")
		if line.icon then
			Brush.art(row, line.icon, { size = UDim2.fromOffset(38, 38) }, if hot then Brush.Bone else Brush.Amber)
		end
		local words = Brush.text(row, line.text, { size = UDim2.fromOffset(0, 70) }, {
			size = 34,
			face = Brush.Display,
		})
		words.AutomaticSize = Enum.AutomaticSize.X
		local pad = Instance.new("UIPadding")
		pad.PaddingBottom = UDim.new(0, 6)
		pad.Parent = words
		RunService.RenderStepped:Wait()
		local need = words.TextBounds.X / Brush.scale() + 190
		g.Size = UDim2.fromOffset(math.clamp(need, 360, 1000), 76)
		stroke.Size = UDim2.fromScale(1, 1)
		local _, set = wipe(g)
		local t0 = os.clock()
		while os.clock() - t0 < 0.26 do
			set(1 - (1 - (os.clock() - t0) / 0.26) ^ 3)
			RunService.RenderStepped:Wait()
		end
		set(1)
		local ends = os.clock() + line.hold
		while os.clock() < ends and me == stamp and State.place ~= "results" do
			if #lines > 0 and os.clock() > ends - line.hold + 1.4 then
				break
			end
			RunService.RenderStepped:Wait()
		end
		Motion.tween(g, 0.18, { GroupTransparency = 1, Position = U(0.5, 0, 0, 164) })
		task.delay(0.2, function()
			g:Destroy()
		end)
		task.wait(0.12)
	end
	speaking = false
end

function Cues.say(text: string, o: { icon: string?, tone: string?, hold: number? }?)
	local how = o or {} :: any
	if #lines >= 2 then
		table.remove(lines, 1)
	end
	table.insert(lines, { text = text, icon = how.icon, tone = how.tone, hold = how.hold or 3.4 })
	task.spawn(speak)
end

function Cues.hush()
	table.clear(lines)
	stamp += 1
end

---------------------------------------------------------------- gains, pinned at the right edge

local toasts: { Frame } = {}
-- Under the purse in play; in the open space beside the title when the lodge menu is up.
local function perch(i: number): UDim2
	if View.menu then
		return U(1, -462 - (i - 1) % 2 * 440, 0, 22 + (i - 1) // 2 * 82)
	end
	return U(1, -22, 0, 212 + (i - 1) * 82)
end

local function settle()
	for i, t in toasts do
		Motion.spring(t, { Position = perch(i) }, 5, 0.7)
	end
end

function Cues.toast(text: string, icon: string?, color: Color3?)
	local root = Brush.box(
		stage,
		{ size = UDim2.fromOffset(430, 78), pos = U(1, 480, 0, 210 + #toasts * 78), anchor = V(1, 0) },
		"Toast"
	)
	local tag = Brush.art(root, "scrap", { size = UDim2.fromScale(1, 1) })
	tag.Rotation = -1.2 + math.random() * 2.4
	Brush.art(
		tag,
		"daub",
		{ size = UDim2.fromOffset(50, 50), pos = U(0, 40, 0.5, 0), anchor = V(0.5, 0.5), z = 2 },
		color or Brush.Blood
	)
	Brush.art(
		tag,
		icon or "paw",
		{ size = UDim2.fromOffset(32, 32), pos = U(0, 40, 0.5, 0), anchor = V(0.5, 0.5), z = 3 },
		Brush.Bone
	)
	Brush.text(tag, text, { size = U(1, -92, 1, -20), pos = UDim2.fromOffset(74, 8), z = 3 }, {
		size = 29,
		face = Brush.Strong,
		color = Brush.Ink,
		wrap = true,
	})
	table.insert(toasts, root)
	settle()
	Sfx.play("hide")
	if #toasts > 4 then
		local first = table.remove(toasts, 1) :: Frame
		first:Destroy()
		settle()
	end
	task.delay(4.6, function()
		local at = table.find(toasts, root)
		if at then
			table.remove(toasts, at)
			Motion.tween(root, 0.22, { Position = root.Position + UDim2.fromOffset(500, 0) })
			task.delay(0.3, function()
				root:Destroy()
			end)
			settle()
		end
	end)
end

---------------------------------------------------------------- the film frame

local top: Frame, low: Frame
local caption: TextLabel, small: TextLabel
Cues.film = false

local filmRun = 0
function Cues.frame(on: boolean, big: string?, line: string?)
	Cues.film = on
	local h = if on then 92 else 0
	Motion.tween(top, if on then 0.28 else 0.4, { Size = U(1, 0, 0, h) })
	Motion.tween(low, if on then 0.28 else 0.4, { Size = U(1, 0, 0, h) })
	if on and big then
		filmRun += 1
		caption.Visible, small.Visible = true, true
		caption.Text = big
		small.Text = line or ""
		caption.TextTransparency, small.TextTransparency = 1, 1
		caption.Position = U(0, 74, 1, -196)
		Motion.spring(caption, { Position = U(0, 60, 1, -210), TextTransparency = 0 }, 3, 0.9)
		task.delay(0.35, function()
			Motion.tween(small, 0.3, { TextTransparency = 0 })
		end)
	else
		Motion.tween(caption, 0.2, { TextTransparency = 1 })
		Motion.tween(small, 0.2, { TextTransparency = 1 })
		filmRun += 1
		local at = filmRun
		task.delay(0.2, function()
			if at == filmRun then
				caption.Visible, small.Visible = false, false
			end
		end)
	end
end

---------------------------------------------------------------- the edges of sight

local edge: ImageLabel
local edgeColor, edgeRest = Brush.Soot, 1
function Cues.mood(color: Color3, alpha: number)
	edgeColor, edgeRest = color, alpha
	Motion.tween(edge, 0.8, { ImageColor3 = color, ImageTransparency = alpha })
end
function Cues.sting(color: Color3, strength: number)
	Motion.stop(edge)
	edge.ImageColor3 = color
	edge.ImageTransparency = math.max(0.1, 1 - strength)
	task.delay(0.06, function()
		Motion.tween(edge, 0.55, { ImageTransparency = edgeRest })
		task.delay(0.55, function()
			edge.ImageColor3 = edgeColor
		end)
	end)
end

---------------------------------------------------------------- the curtain: five wet strokes

local sweeping = false
function Cues.curtain(between: () -> ())
	if sweeping then
		between()
		return
	end
	sweeping = true
	local strokes: { { on: ImageLabel, set: (number) -> (), grad: UIGradient } } = {}
	Sfx.play("whoosh", { pitch = 0.7 })
	for i = 0, 5 do
		local s = Brush.art(over, "stroke", {
			size = UDim2.fromScale(1.5, 0.42),
			pos = UDim2.fromScale(0.5, (i + 0.5) / 6),
			anchor = V(0.5, 0.5),
			z = 40 + i,
		}, Brush.Soot:Lerp(Color3.fromHex("1C3B38"), (i % 3) * 0.22))
		s.Rotation = (if i % 2 == 0 then 0 else 180) + 2
		local grad, set = wipe(s)
		set(0)
		table.insert(strokes, { on = s, set = set, grad = grad })
	end
	local t0 = os.clock()
	while true do
		local t = os.clock() - t0
		for i, s in strokes do
			s.set(math.clamp((t - (i - 1) * 0.045) / 0.26, 0, 1) ^ 0.7)
		end
		if t > 0.52 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	-- whatever goes wrong behind it, the curtain must lift again
	local fine, why = pcall(between)
	if not fine then
		warn("[Cues] curtain: " .. tostring(why))
	end
	task.wait(0.12)
	for _, s in strokes do
		s.grad.Transparency = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 1),
			NumberSequenceKeypoint.new(0.46, 1),
			NumberSequenceKeypoint.new(0.54, 0),
			NumberSequenceKeypoint.new(1, 0),
		})
	end
	t0 = os.clock()
	while true do
		local t = os.clock() - t0
		for i, s in strokes do
			s.set(math.clamp((t - (i - 1) * 0.04) / 0.3, 0, 1) ^ 1.4)
		end
		if t > 0.54 then
			break
		end
		RunService.RenderStepped:Wait()
	end
	for _, s in strokes do
		s.on:Destroy()
	end
	sweeping = false
end

function Cues.start()
	stage = Brush.canvas("Cues", 30)
	over = Brush.canvas("Curtain", 90, true)
	under = Brush.canvas("Edges", 2, true)
	edge = Brush.art(under, "vignette", {}, Brush.Soot, 1)
	top = Brush.box(under, { size = U(1, 0, 0, 0), z = 3 }, "Top")
	low = Brush.box(under, { size = U(1, 0, 0, 0), pos = UDim2.fromScale(0, 1), anchor = V(0, 1), z = 3 }, "Low")
	for _, f in { top, low } do
		f.BackgroundTransparency = 0
		f.BackgroundColor3 = Color3.fromHex("070B0A")
		f.BorderSizePixel = 0
	end
	caption = Brush.text(stage, "", { size = UDim2.fromOffset(1200, 100), pos = U(0, 60, 1, -210) }, {
		size = 92,
		face = Brush.Heavy,
		outline = 2,
		alpha = 1,
	})
	small = Brush.text(stage, "", { size = UDim2.fromOffset(1200, 44), pos = U(0, 64, 1, -138) }, {
		size = 34,
		face = Brush.Strong,
		color = Brush.Amber,
		outline = 1.5,
		alpha = 1,
	})
	State.on("cinema", function(ev: any)
		if ev.on then
			local name = "It grows"
			if ev.stage == 3 then
				name = "Titan"
			end
			Cues.hush()
			Cues.frame(
				true,
				name,
				ev.text
					or (if ev.stage == 3 then "It is as big as the trees now." else "It ate enough to shed its skin.")
			)
		else
			Cues.frame(false)
		end
	end)
end

return Cues
