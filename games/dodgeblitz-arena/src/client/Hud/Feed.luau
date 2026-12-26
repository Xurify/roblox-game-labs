--!strict
-- Right edge: knockout stickers. Bottom centre: short notes. Under the score: arena news on a strip of tape.
local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Icons = require(Kit:WaitForChild("Icons", 10) :: ModuleScript) :: any
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any

local TextService = game:GetService("TextService")

local Feed = {}

local kills: Frame
local notes: Frame
local tape: Frame
local killRows: { ImageLabel } = {}
local noteRows: { ImageLabel } = {}
local news: { any } = {}
local newsBusy = false

local function width(text: string, font: Font, size: number): number
	local p = Instance.new("GetTextBoundsParams")
	p.Text, p.Font, p.Size, p.Width = text, font, size, 2000
	local ok, r = pcall(function()
		return TextService:GetTextBoundsAsync(p)
	end)
	return if ok then r.X else #text * size * 0.62
end

function Feed.init(layer: ScreenGui)
	kills = Theme.make("Frame", {
		Name = "Kills",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -22, 0, 84),
		Size = UDim2.fromOffset(420, 200),
		Parent = layer,
	})
	Screen.autoScale(kills, 0.62)
	notes = Theme.make("Frame", {
		Name = "Notes",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -34),
		Size = UDim2.fromOffset(700, 150),
		Parent = layer,
	})
	Screen.autoScale(notes, 0.7)
	-- on a phone the coach strip owns the bottom edge, so notes stack above it
	Screen.onLayout(function()
		notes.Position = if Screen.compact() then UDim2.new(0.5, -28, 1, -66) else UDim2.new(0.5, 0, 1, -34)
	end)
	tape = Theme.make("Frame", {
		Name = "Tape",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, 122),
		Size = UDim2.fromOffset(900, 60),
		Parent = layer,
	})
	Screen.autoScale(tape, 0.66)
end

local shown, aside = true, false

function Feed.show(on: boolean)
	shown = on
	kills.Visible = on
	notes.Visible = on
	tape.Visible = on and not aside
end

-- News waits out of sight while a callout is in the same lane.
function Feed.stepAside(up: boolean)
	aside = up
	tape.Visible = shown and not aside
end

local function shortName(s: any): string
	local t = tostring(s or ""):upper()
	return if #t > 12 then t:sub(1, 11) .. "." else t
end

function Feed.kill(d: any)
	local team = tostring(d.team or "")
	local color = Theme.team(team)
	local by = shortName(d.by)
	local pts = tonumber(d.points) or 1
	local victim = shortName(d.victim) .. (if pts >= 2 then ` (+{pts} RALLY)` else "")
	task.spawn(function()
		local w1, w2 = width(by, Theme.big, 20), width(victim, Theme.big, 20)
		local w = w1 + w2 + 92
		local row =
			Theme.panel(kills, Theme.slant(Theme.paper, color, 44), UDim2.fromOffset(w, 42), UDim2.new(1, w + 60, 0, 0))
		row.AnchorPoint = Vector2.new(1, 0)
		Theme.text(row, "big", by, 20, color:Lerp(Theme.ink, 0.35), {
			Position = UDim2.fromOffset(20, 0),
			Size = UDim2.new(0, w1 + 6, 1, -3),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local special = d.kind ~= "standard"
		local icon = Icons.make(row, if special then "flame" else "x-small", 22, Theme.ink)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0, 20 + w1 + 24, 0.5, -1)
		Theme.text(row, "big", victim, 20, Theme.ink, {
			Position = UDim2.fromOffset(20 + w1 + 46, 0),
			Size = UDim2.new(0, w2 + 6, 1, -3),
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		table.insert(killRows, 1, row)
		for i, r in killRows do
			if i > 4 then
				r:Destroy()
				killRows[i] = nil
			else
				Motion.spring(r, { Position = UDim2.new(1, 0, 0, (i - 1) * 48) }, 5, 0.75)
			end
		end
		task.delay(5, function()
			local i = table.find(killRows, row)
			if i and row.Parent then
				table.remove(killRows, i)
				Motion.tween(
					row,
					0.18,
					{ Position = UDim2.new(1, w + 60, 0, (i - 1) * 48) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				task.delay(0.2, function()
					row:Destroy()
				end)
			end
		end)
	end)
end

function Feed.note(text: string, tone: string?)
	local color = if tone == "good" then Theme.good elseif tone == "bad" then Theme.coral else Theme.ink
	task.spawn(function()
		local w = math.min(width(text, Theme.bold, 21) + 84, 680)
		local row =
			Theme.panel(notes, Theme.slant(color, Theme.paper, 48), UDim2.fromOffset(w, 48), UDim2.new(0.5, 0, 1, 90))
		row.AnchorPoint = Vector2.new(0.5, 1)
		local icon = Icons.make(
			row,
			if tone == "good" then "check-large" elseif tone == "bad" then "x-small" else "bell",
			22,
			Theme.paper
		)
		icon.AnchorPoint = Vector2.new(0.5, 0.5)
		icon.Position = UDim2.new(0, 34, 0.5, -1)
		Theme.text(row, "bold", text, 21, Theme.paper, {
			Position = UDim2.fromOffset(54, 0),
			Size = UDim2.new(1, -74, 1, -3),
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		table.insert(noteRows, 1, row)
		Sound.play(if tone == "bad" then "uiNo" else "stamp", { vol = 0.6 })
		for i, r in noteRows do
			if i > 2 then
				r:Destroy()
				noteRows[i] = nil
			else
				Motion.spring(r, { Position = UDim2.new(0.5, 0, 1, -(i - 1) * 54) }, 5, 0.7)
			end
		end
		task.delay(3.4, function()
			local i = table.find(noteRows, row)
			if i then
				table.remove(noteRows, i)
				Motion.tween(
					row,
					0.16,
					{ Position = UDim2.new(0.5, 0, 1, 90) },
					Enum.EasingStyle.Quad,
					Enum.EasingDirection.In
				)
				task.delay(0.2, function()
					row:Destroy()
				end)
			end
		end)
	end)
end

local function nextNews()
	local d = table.remove(news, 1)
	if not d then
		newsBusy = false
		return
	end
	newsBusy = true
	task.spawn(function()
		local c = d.color
		local color = if type(c) == "table" then Color3.fromRGB(c[1] or 255, c[2] or 180, c[3] or 40) else Theme.gold
		local w = math.min(width(d.text, Theme.marker, 26) + 90, 880)
		local strip = Theme.panel(
			tape,
			Theme.brush(color:Lerp(Theme.gold, 0.25), 7),
			UDim2.fromOffset(0, 54),
			UDim2.fromScale(0.5, 0.5)
		)
		strip.AnchorPoint = Vector2.new(0.5, 0.5)
		strip.Rotation = -1.4
		local label = Theme.text(strip, "marker", d.text, 26, Theme.ink, {
			Size = UDim2.fromScale(1, 1),
			TextTransparency = 1,
			TextTruncate = Enum.TextTruncate.AtEnd,
		})
		Sound.play("page")
		Motion.tween(strip, 0.24, { Size = UDim2.fromOffset(w, 54) }, Enum.EasingStyle.Quart)
		task.wait(0.16)
		Motion.tween(label, 0.12, { TextTransparency = 0 })
		task.wait(if #news > 0 then 2 else 3.6)
		Motion.tween(label, 0.1, { TextTransparency = 1 })
		Motion.tween(strip, 0.18, { Size = UDim2.fromOffset(0, 54) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.wait(0.22)
		strip:Destroy()
		nextNews()
	end)
end

function Feed.announce(d: any)
	table.insert(news, d)
	while #news > 3 do
		table.remove(news, 1)
	end
	if not newsBusy then
		nextNews()
	end
end

return Feed
