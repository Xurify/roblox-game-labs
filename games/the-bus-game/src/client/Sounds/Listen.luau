--!strict
-- Local Studio tool. F2 -> Sound -> Listen. No test action reaches the server.
-- Plays every cue by name in its real setting (Inside bus, Outside in rain, Under water, or Dry)
-- so the owner can judge the full cue register in under 5 minutes.
local Players = game:GetService("Players")
local Kit = require(script.Parent.Parent.SoundKit)
local Catalog = require(script.Parent.Catalog)
local Desk = require(script.Parent.Desk)
local Night = require(script.Parent.Night)
local Reel = require(script.Parent.Reel)

local Listen = {}
local ink, cream = Color3.fromHex("203A49"), Color3.fromHex("FFF5DD")
local dark, gold = Color3.fromHex("163141"), Color3.fromHex("FFCE67")
local teal = Color3.fromHex("307268")
local owner = Players.LocalPlayer

type Setting = "auto" | "cabin" | "rain" | "underwater" | "dry"
local SETTINGS: { { id: Setting, label: string } } = {
	{ id = "auto", label = "Auto" },
	{ id = "cabin", label = "Inside bus" },
	{ id = "rain", label = "Out rain" },
	{ id = "underwater", label = "Underwater" },
	{ id = "dry", label = "Dry" },
}

-- Pick the natural setting for a cue when Auto is selected.
local function naturalSpace(cue: Reel.Cue): Desk.Space
	local name = cue.name
	if name == "underwater" or name == "hull" or string.sub(name, 1, 6) == "water_" then
		return "underwater"
	end
	if
		cue.group == "Weather"
		or string.sub(name, 1, 5) == "rain"
		or string.sub(name, 1, 6) == "storm_"
		or string.sub(name, 1, 8) == "thunder_"
		or name == "siren"
		or name == "doves"
		or name == "fields"
		or name == "crickets"
		or name == "gusts"
		or name == "river"
		or name == "exhaust"
		or name == "wheels"
	then
		return "rain"
	end
	return "cabin"
end

local function channelFor(cue: Reel.Cue, space: Desk.Space): Desk.Channel
	if cue.group == "Signs" then
		return "flat"
	end
	if space == "rain" then
		return "out"
	end
	return "cabin"
end

function Listen.show(gui: ScreenGui, panel: ScrollingFrame)
	if gui:FindFirstChild("SoundList") then
		return
	end
	-- Keep the tester modal active for the mouse and F2, out of the way of this list.
	local previous = panel.Position
	panel.Position = UDim2.fromOffset(-2000, 0)
	local page = Instance.new("Frame")
	page.Name, page.BackgroundColor3 = "SoundList", dark
	page.Size, page.Position = UDim2.fromOffset(640, 412), UDim2.fromScale(0.5, 0.5)
	page.AnchorPoint = Vector2.new(0.5, 0.5)
	page.ZIndex = 5
	page.BorderSizePixel = 0
	page.Active = true
	page.Parent = gui
	local scale = Instance.new("UIScale")
	scale.Parent = page
	local function resize()
		scale.Scale = math.clamp(math.min((gui.AbsoluteSize.X - 16) / 640, (gui.AbsoluteSize.Y - 12) / 412), 0.1, 1)
	end
	local resized = gui:GetPropertyChangedSignal("AbsoluteSize"):Connect(resize)
	resize()
	local function button(
		parent: Instance,
		label: string,
		x: number,
		y: number,
		width: number,
		height: number,
		act: () -> ()
	): TextButton
		local b = Instance.new("TextButton")
		b.Name, b.Text = label, label
		b.TextSize = 15
		b.FontFace = Font.fromEnum(Enum.Font.GothamMedium)
		b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(width, height)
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
	list.Position, list.Size = UDim2.fromOffset(10, 122), UDim2.fromOffset(620, 182)
	list.BorderSizePixel = 0
	list.BackgroundTransparency = 1
	list.ScrollBarThickness = 7
	list.ZIndex = 6
	list.Parent = page

	local buttons: { TextButton } = {}
	local tabs: { [string]: TextButton } = {}
	local spaceButtons: { [string]: TextButton } = {}
	local group = "Engine"
	local setting: Setting = "auto"
	local selected = 0
	local generation = 0
	local playing: AudioPlayer? = nil
	local bedPlayers: { AudioPlayer } = {}
	local bedSpace: string = ""

	local status = Instance.new("TextLabel")
	status.Position, status.Size = UDim2.fromOffset(12, 306), UDim2.fromOffset(616, 36)
	status.FontFace = Font.fromEnum(Enum.Font.GothamBold)
	status.TextColor3, status.TextSize = gold, 16
	status.BackgroundTransparency, status.ZIndex = 1, 7
	status.Text = "Select a sound or Play all (under 5 min)"
	status.Parent = page

	local function stopBeds()
		for _, p in bedPlayers do
			p:Destroy()
		end
		table.clear(bedPlayers)
		bedSpace = ""
	end

	local function startBeds(space: Desk.Space)
		if space == "dry" then
			stopBeds()
			return
		end
		if bedSpace == space and #bedPlayers > 0 then
			return
		end
		stopBeds()
		bedSpace = space
		Desk.setSpace(space)
		local target = Desk.spaceTap(if space == "rain" then "out" else "cabin", 0.55)
		local defs: { { name: string, level: number } } = if space == "underwater"
			then { { name = "underwater", level = 0.065 }, { name = "river", level = 0.08 } }
			elseif space == "rain" then { { name = "rainground", level = 0.16 }, { name = "gusts", level = 0.08 } }
			else { { name = "motor", level = 0.09 }, { name = "rainroof", level = 0.08 } }
		for _, def in defs do
			local bed = Night.beds[def.name]
			if bed then
				local p = bed.solo(target, def.level)
				p.Looping = true
				table.insert(bedPlayers, p)
			end
		end
	end

	local function stop()
		generation += 1
		if playing then
			playing:Destroy()
			playing = nil
		end
		Kit.stopSolo()
		stopBeds()
		Desk.setSpace("dry")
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
	local function playCue(i: number, keepBeds: boolean?)
		generation += 1
		if playing then
			playing:Destroy()
			playing = nil
		end
		Kit.stopSolo()
		if buttons[selected] then
			buttons[selected].BackgroundColor3 = ink
		end
		if not keepBeds then
			stopBeds()
		end
		selected = i
		local cue = Reel.list[i]
		local space: Desk.Space = if setting == "auto" then naturalSpace(cue) else setting
		local channel = channelFor(cue, space)
		Desk.solo(true, previewLevel)
		if space == "dry" then
			stopBeds()
			Desk.setSpace("dry")
			playing = Reel.play(cue, Desk.solo(true, previewLevel))
		else
			Desk.setSpace(space)
			if not cue.bed then
				startBeds(space)
			else
				stopBeds()
			end
			playing = Reel.play(cue, Desk.spaceTap(channel, previewLevel), channel)
		end
		local label = if space == "underwater"
			then "Underwater"
			elseif space == "rain" then "Out rain"
			elseif space == "cabin" then "Inside bus"
			else "Dry"
		status.Text = string.format("%d / %d   [%s]   %s   %s", i, #Reel.list, label, cue.group, cue.name)
		buttons[i].BackgroundColor3 = teal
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

	local function showSpace(nextSetting: Setting)
		setting = nextSetting
		for id, b in spaceButtons do
			b.BackgroundColor3 = if id == setting then gold else ink
			b.TextColor3 = if id == setting then ink else cream
		end
		if selected > 0 then
			playCue(selected, false)
		end
	end

	local function showGroup(bus: string)
		group = bus
		local n = 0
		for i, b in buttons do
			b.Visible = Reel.list[i].group == group
			if b.Visible then
				b.Position = UDim2.fromOffset(n % 2 * 304, math.floor(n / 2) * 58)
				n += 1
			end
		end
		for name, b in tabs do
			b.BackgroundColor3 = if name == group then gold else ink
			b.TextColor3 = if name == group then ink else cream
		end
		list.CanvasSize = UDim2.fromOffset(0, math.ceil(n / 2) * 58)
		list.CanvasPosition = Vector2.zero
		level(0)
	end

	local function sequence(all: boolean)
		stop()
		local ticket = generation
		task.spawn(function()
			-- Pacing keeps all ~500 cues under 5 minutes (~240 s total).
			local finish = os.clock()
			for i, cue in Reel.list do
				if ticket ~= generation then
					return
				end
				if all or cue.group == group then
					if cue.group ~= group then
						showGroup(cue.group)
					end
					playCue(i, true)
					ticket = generation
					list.CanvasPosition = Vector2.new(0, math.max(0, buttons[i].Position.Y.Offset - 58))
					local length = if cue.bed then 1.25 elseif cue.group == "Signs" then 0.36 else 0.46
					finish = math.max(finish, os.clock() - 0.06) + length
					task.wait(math.max(0, finish - os.clock() - 0.05))
					if ticket ~= generation then
						return
					end
					Desk.fadeSolo()
					task.wait(math.max(0.04, finish - os.clock()))
				end
			end
			if ticket == generation then
				stop()
				status.Text = "Finished"
			end
		end)
	end

	for i, cue in Reel.list do
		buttons[i] = button(list, cue.name, 0, 0, 298, 52, function()
			playCue(i, false)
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
			tabs[bus] = button(page, bus, 10 + (i - 1) * 110, 10, 106, 48, function()
				stop()
				showGroup(bus)
				status.Text = bus
			end)
		end
	end
	button(page, "Close", 564, 10, 66, 48, close)

	-- Space selector bar (Auto / Inside bus / Out rain / Underwater / Dry)
	for i, entry in SETTINGS do
		spaceButtons[entry.id] = button(page, entry.label, 10 + (i - 1) * 124, 66, 120, 44, function()
			showSpace(entry.id)
		end)
	end

	button(page, "Play group", 10, 348, 108, 52, function()
		sequence(false)
	end)
	button(page, "Play all", 122, 348, 108, 52, function()
		sequence(true)
	end)
	button(page, "Stop", 234, 348, 86, 52, function()
		stop()
		status.Text = "Stopped"
	end)
	button(page, "-", 344, 348, 68, 52, function()
		level(-0.1)
	end)
	volume = button(page, "100%", 416, 348, 142, 52, function()
		level(1)
	end)
	button(page, "+", 562, 348, 68, 52, function()
		level(0.1)
	end)
	showSpace("auto")
	showGroup(group)
end
return Listen
