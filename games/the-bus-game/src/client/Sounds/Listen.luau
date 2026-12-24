--!strict
-- Local Studio tool. F2 → Sound → Listen. No test action reaches the server.
local Players = game:GetService("Players")
local Kit = require(script.Parent.Parent.SoundKit)
local Catalog = require(script.Parent.Catalog)
local Desk = require(script.Parent.Desk)
local Reel = require(script.Parent.Reel)

local Listen = {}
local ink, cream = Color3.fromHex("203A49"), Color3.fromHex("FFF5DD")
local dark, gold = Color3.fromHex("163141"), Color3.fromHex("FFCE67")
local owner = Players.LocalPlayer

function Listen.show(gui: ScreenGui, panel: ScrollingFrame)
	if gui:FindFirstChild("SoundList") then
		return
	end
	-- Keep the tester modal active for the mouse and F2, out of the way of this list.
	local previous = panel.Position
	panel.Position = UDim2.fromOffset(-2000, 0)
	local page = Instance.new("Frame")
	page.Name, page.BackgroundColor3 = "SoundList", dark
	page.Size, page.Position = UDim2.fromOffset(620, 360), UDim2.fromScale(0.5, 0.5)
	page.AnchorPoint = Vector2.new(0.5, 0.5)
	page.ZIndex = 5
	page.BorderSizePixel = 0
	page.Active = true
	page.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = page
	local function resize()
		scale.Scale = math.clamp(math.min((gui.AbsoluteSize.X - 16) / 620, (gui.AbsoluteSize.Y - 12) / 360), 0.1, 1)
	end
	local resized = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	local function button(
		parent: Instance,
		label: string,
		x: number,
		y: number,
		width: number,
		act: () -> ()
	): TextButton
		local b = Instance.new("TextButton")
		b.Name, b.Text = label, label
		b.TextSize = 16
		b.FontFace = Font.fromEnum(Enum.Font.GothamMedium)
		b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, 56)
		b.BackgroundColor3, b.TextColor3 = ink, cream
		b.BorderSizePixel, b.ZIndex = 0, 7
		b.Parent = parent
		b.Activated:Connect(function()
			act()
		end)
		return b
	end
	local list = Instance.new("ScrollingFrame")
	list.Name = "Cues"
	list.Position, list.Size = UDim2.fromOffset(10, 72), UDim2.fromOffset(600, 180)
	list.BorderSizePixel = 0
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 7
	list.ZIndex = 6
	list.Parent = page

	local buttons: { TextButton } = {}
	local tabs: { [string]: TextButton } = {}
	local group = "Engine"
	local selected = 0
	local generation = 0
	local playing: AudioPlayer? = nil
	local status = Instance.new("TextLabel")
	status.Position, status.Size = UDim2.fromOffset(12, 251), UDim2.fromOffset(596, 38)
	status.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	status.TextColor3, status.TextSize = gold, 17
	status.BackgroundTransparency, status.ZIndex = 1, 7
	status.Text = "Select a sound or play a group"
	status.Parent = page

	local function stop()
		generation += 1
		if playing then
			playing:Destroy()
			playing = nil
		end
		Kit.stopSolo()
		Desk.solo(false)
		if buttons[selected] then
			buttons[selected].BackgroundColor3 = ink
		end
		selected = 0
	end
	local function close()
		panel.Position = previous
		stop()
		page:Destroy()
	end
	local autoClose = panel:GetPropertyChangedSignal("Visible"):Connect(function()
		if not panel.Visible then
			close()
		end
	end)
	page.Destroying:Once(function()
		if panel.Parent then
			panel.Position = previous
		end
		autoClose:Disconnect()
		resized:Disconnect()
		stop()
	end)
	local previewLevel = 1
	local function play(i: number)
		stop()
		selected = i
		local cue = Reel.list[i]
		status.Text = string.format("%d / %d     %s     %s", i, #Reel.list, cue.group, cue.name)
		buttons[i].BackgroundColor3 = Color3.fromHex("307268")
		playing = Reel.play(cue, Desk.solo(true, previewLevel))
	end
	local volume: TextButton
	local function level(delta: number)
		local key = "Volume_" .. string.lower(group)
		local raw = owner:GetAttribute(key)
		local v = if type(raw) == "number" then raw elseif group == "Voices" then 0.8 else 1
		local nextLevel = math.clamp(math.round((v + delta) * 10) / 10, 0, 1)
		if delta ~= 0 then
			owner:SetAttribute(key, nextLevel)
		end
		previewLevel = nextLevel
		if selected > 0 then
			Desk.solo(true, previewLevel)
		end
		volume.Text = string.format("%s %d%%", group, math.round(nextLevel * 100))
	end
	local function showGroup(bus: string)
		group = bus
		local n = 0
		for i, b in buttons do
			b.Visible = Reel.list[i].group == group
			if b.Visible then
				b.Position = UDim2.fromOffset(n % 2 * 296, math.floor(n / 2) * 60)
				n += 1
			end
		end
		for name, b in tabs do
			b.BackgroundColor3 = if name == group then gold else ink
			b.TextColor3 = if name == group then ink else cream
		end
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(n / 2) * 60)
		list.CanvasPosition = Vector2.zero
		level(0)
	end
	local function sequence(all: boolean)
		stop()
		local ticket = generation
		task.spawn(function()
			-- Keep a common clock so frame rounding does not accumulate across
			-- hundreds of previews. Fade each excerpt before the next cut.
			local finish = os.clock()
			for i, cue in Reel.list do
				if ticket ~= generation then
					return
				end
				if all or cue.group == group then
					if cue.group ~= group then
						showGroup(cue.group)
					end
					play(i)
					ticket = generation
					list.CanvasPosition = Vector2.new(0, math.max(0, buttons[i].Position.Y.Offset - 60))
					local length = if cue.bed then 1.45 elseif cue.group == "Signs" then 0.4 else 0.52
					finish = math.max(finish, os.clock() - 0.08) + length
					task.wait(math.max(0, finish - os.clock() - 0.06))
					if ticket ~= generation then
						return
					end
					Desk.fadeSolo()
					task.wait(math.max(0.05, finish - os.clock()))
				end
			end
			if ticket == generation then
				stop()
				status.Text = "Finished"
			end
		end)
	end

	for i, cue in Reel.list do
		buttons[i] = button(list, cue.name, 0, 0, 292, function()
			play(i)
			local ticket = generation
			task.delay(if cue.bed then 11.94 else 9.94, function()
				if generation == ticket then
					Desk.fadeSolo()
					task.wait(0.06)
					if generation == ticket then
						stop()
					end
				end
			end)
		end)
	end
	for i, bus in Catalog.order do
		if bus ~= "Music" then
			tabs[bus] = button(page, bus, 10 + (i - 1) * 108, 10, 104, function()
				stop()
				showGroup(bus)
				status.Text = bus
			end)
		end
	end
	button(page, "Close", 550, 10, 60, close)
	button(page, "Play group", 10, 294, 104, function()
		sequence(false)
	end)
	button(page, "Play all", 118, 294, 104, function()
		sequence(true)
	end)
	button(page, "Stop", 226, 294, 86, function()
		stop()
		status.Text = "Stopped"
	end)
	button(page, "-", 334, 294, 70, function()
		level(-0.1)
	end)
	volume = button(page, "100%", 408, 294, 128, function()
		level(1)
	end)
	button(page, "+", 540, 294, 70, function()
		level(0.1)
	end)
	showGroup(group)
end
return Listen
