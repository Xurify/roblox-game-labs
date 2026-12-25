--!strict
-- Top centre: two flip-digit scores, the clock between them, and three faces a side that get crossed out.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent :: Instance
local Kit = Client:WaitForChild("Kit", 10) :: Folder
local Motion = require(Kit:WaitForChild("Motion", 10) :: ModuleScript) :: any
local Screen = require(Kit:WaitForChild("Screen", 10) :: ModuleScript) :: any
local Stage = require(Kit:WaitForChild("Stage", 10) :: ModuleScript) :: any
local Athlete = require(Client:WaitForChild("Athlete", 10) :: ModuleScript) :: any
local Images = require(Client:WaitForChild("Images", 10) :: ModuleScript) :: any
local Sound = require(Client:WaitForChild("Sound", 10) :: ModuleScript) :: any
local Theme = require(Client:WaitForChild("Theme", 10) :: ModuleScript) :: any
local World = require(Client:WaitForChild("World", 10) :: ModuleScript) :: any

local Score = {}

type Digit = { card: Frame, label: TextLabel, value: string }
type Face = {
	frame: ImageLabel,
	view: ViewportFrame?,
	cross: ImageLabel,
	key: string,
	ko: boolean,
	tag: Frame,
}
type Side = { plate: ImageLabel, digits: { Digit }, value: number, faces: { Face } }

local root: Frame
local sides: { [string]: Side } = {}
local clockLabel: TextLabel
local clockPlate: ImageLabel
local underLabel: TextLabel
local lastSecond = -1
local shown = false

local function digit(parent: Instance, x: number): Digit
	local card = Theme.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, x, 0.5, -1),
		Size = UDim2.fromOffset(40, 56),
		BackgroundColor3 = Theme.paper,
		BorderSizePixel = 0,
		Parent = parent,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(0, 6), Parent = card })
	Theme.stroke(card, Theme.ink, 2.5)
	Theme.make("UIGradient", {
		Rotation = 90,
		Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.new(0.82, 0.82, 0.84)),
			ColorSequenceKeypoint.new(0.48, Color3.new(1, 1, 1)),
			ColorSequenceKeypoint.new(0.5, Color3.new(0.74, 0.74, 0.78)),
			ColorSequenceKeypoint.new(1, Color3.new(1, 1, 1)),
		}),
		Parent = card,
	})
	local label = Theme.text(
		card,
		"big",
		"0",
		46,
		Theme.ink,
		{ Size = UDim2.fromScale(1, 1), Position = UDim2.fromOffset(-1, 0) }
	)
	Theme.make("Frame", {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.fromScale(0, 0.5),
		Size = UDim2.new(1, 0, 0, 2),
		BackgroundColor3 = Theme.ink,
		BackgroundTransparency = 0.3,
		BorderSizePixel = 0,
		Parent = card,
	})
	return { card = card, label = label, value = "0" }
end

local function flip(d: Digit, value: string)
	if d.value == value then
		return
	end
	d.value = value
	Motion.tween(d.card, 0.08, { Size = UDim2.fromOffset(40, 4) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
	task.delay(0.085, function()
		d.label.Text = value
		Motion.spring(d.card, { Size = UDim2.fromOffset(40, 56) }, 6, 0.42)
	end)
end

local function face(parent: Instance, team: string, i: number): Face
	local dir = if team == "A" then -1 else 1
	local frame = Theme.panel(
		parent,
		Theme.slant(Theme.team(team):Lerp(Theme.paper, 0.35), Theme.ink, 60),
		UDim2.fromOffset(88, 78),
		UDim2.new(0.5, dir * (228 + (i - 1) * 80), 0, 42)
	)
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	local cross = Theme.make("ImageLabel", {
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromScale(1.2, 1.2),
		ImageColor3 = Theme.coral,
		ZIndex = 5,
		Visible = false,
		Parent = frame,
	})
	Images.apply(cross, "cross")
	local tag = Theme.make("Frame", {
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 1, 1),
		Size = UDim2.fromOffset(44, 6),
		BackgroundColor3 = Theme.gold,
		BorderSizePixel = 0,
		Visible = false,
		Parent = frame,
	})
	Theme.make("UICorner", { CornerRadius = UDim.new(1, 0), Parent = tag })
	return { frame = frame, view = nil, cross = cross, key = "", ko = false, tag = tag }
end

local function side(team: string): Side
	local dir = if team == "A" then -1 else 1
	local plate = Theme.panel(
		root,
		Theme.slant(Theme.team(team), Theme.ink),
		UDim2.fromOffset(116, 76),
		UDim2.new(0.5, dir * 124, 0, 39)
	)
	plate.AnchorPoint = Vector2.new(0.5, 0.5)
	local s: Side = { plate = plate, digits = { digit(plate, -22), digit(plate, 22) }, value = 0, faces = {} }
	for i = 1, 3 do
		s.faces[i] = face(root, team, i)
	end
	return s
end

function Score.init(layer: ScreenGui)
	root = Theme.make("Frame", {
		Name = "Score",
		BackgroundTransparency = 1,
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -140),
		Size = UDim2.fromOffset(960, 110),
		Parent = layer,
	})
	Screen.autoScale(root, 0.62)
	for _, t in { "A", "B" } do
		sides[t] = side(t)
	end
	clockPlate =
		Theme.panel(root, Theme.slant(Theme.ink, Theme.paper), UDim2.fromOffset(142, 66), UDim2.new(0.5, 0, 0, 37))
	clockPlate.AnchorPoint = Vector2.new(0.5, 0.5)
	clockLabel = Theme.text(clockPlate, "big", "3:00", 38, Theme.paper, { Size = UDim2.new(1, 0, 1, -4) })
	underLabel = Theme.text(root, "marker", "", 22, Theme.paper, { Position = UDim2.fromOffset(0, 76) })
	Theme.stroke(underLabel, Theme.ink, 3, true)
end

-- The small line under the clock makes room while a callout is on screen.
function Score.stepAside(up: boolean)
	underLabel.Visible = not up
end

function Score.show(on: boolean)
	if on == shown then
		return
	end
	shown = on
	local y = if on then 10 else -140
	Motion.spring(root, { Position = UDim2.new(0.5, 0, 0, y) }, if on then 3.4 else 5, if on then 0.62 else 1)
end

local function setScore(team: string, n: number)
	local s = sides[team]
	if s.value == n then
		return
	end
	local up = n > s.value
	s.value = n
	local text = string.format("%02d", math.min(n, 99))
	flip(s.digits[1], text:sub(1, 1))
	flip(s.digits[2], text:sub(2, 2))
	if up then
		Motion.pop(s.plate, 1.2)
		Sound.play("tick", { vol = 0.5, pitch = if team == "A" then 1.1 else 0.9 })
	end
end

-- m: the round snapshot from the server
function Score.update(m: any)
	local scores = m.scores or {}
	local me = Players.LocalPlayer.Character
	local a, b = scores.A or 0, scores.B or 0
	if m.mode ~= "3v3" then
		local mine = tostring(me and me:GetAttribute("Team") or "")
		a, b = scores[mine] or 0, 0
		for k, v in scores do
			if k ~= mine then
				b = math.max(b, v)
			end
		end
	end
	setScore("A", a)
	setScore("B", b)
	local t = math.max(0, math.ceil(m.timeLeft or 0))
	if t ~= lastSecond then
		lastSecond = t
		clockLabel.Text = string.format("%d:%02d", t // 60, t % 60)
		local hurry = t <= 10 and m.phase == "live"
		clockLabel.TextColor3 = if hurry then Theme.gold else Theme.paper
		if hurry and t > 0 then
			Motion.pop(clockPlate, 1.1)
			Sound.play("tick", { pitch = 1 + (10 - t) * 0.04 })
		end
	end
	local text = ""
	if m.roundPhase == "overtime" then
		text = "sudden death"
	elseif math.max(a, b) >= (m.target or 20) - (if m.mode == "3v3" then 2 else 1) and a ~= b then
		text = "match point"
	end
	if underLabel.Text ~= text then
		underLabel.Text = text
		Motion.pop(underLabel, 1)
	end
	local board = World.Rooftop.board
	if board then
		board.status.Text = if m.phase ~= "live"
			then "next game soon"
			elseif m.roundPhase == "overtime" then "sudden death"
			else "first to " .. tostring(m.target or 20)
	end
end

local nextScan = 0
function Score.step()
	if not shown or os.clock() < nextScan then
		return
	end
	nextScan = os.clock() + 0.12
	local teams: { [string]: { any } } = { A = {}, B = {} }
	local mine = Players.LocalPlayer.Character
	for _, f in CollectionService:GetTagged("Fighter") do
		if f:IsA("Model") and f:GetAttribute("InMatch") then
			local t = tostring(f:GetAttribute("Team") or "")
			if t ~= "A" and t ~= "B" then
				t = if f == mine then "A" else "B"
			end
			table.insert(teams[t], f)
		end
	end
	for t, list in teams do
		table.sort(list, function(x: any, y: any)
			if (x == mine) ~= (y == mine) then
				return x == mine
			end
			return tostring(x:GetAttribute("FighterId")) < tostring(y:GetAttribute("FighterId"))
		end)
		for i, slot in sides[t].faces do
			local f = list[i]
			slot.frame.Visible = f ~= nil
			if f then
				local p = Athlete.byId[tostring(f:GetAttribute("FighterId") or "")]
				local head = p and not p.building and p.parts.head
				local key = if p and head then `{p.id}:{p.look}:{p.dressSeq or 0}` else ""
				if key ~= slot.key and head then
					slot.key = key
					if slot.view then
						slot.view:Destroy()
					end
					slot.view = Stage.show(slot.frame, head, {
						yaw = if t == "A" then -28 else 28,
						pitch = 4,
						zoom = 1.12,
						ambient = Color3.fromRGB(176, 168, 190),
					})
				end
				local ko = f:GetAttribute("KO") == true
				if ko ~= slot.ko then
					slot.ko = ko
					slot.cross.Visible = ko
					if ko then
						slot.cross.Size = UDim2.fromScale(2.2, 2.2)
						Motion.spring(slot.cross, { Size = UDim2.fromScale(1.2, 1.2) }, 6, 0.5)
						Motion.spring(slot.frame, { Rotation = if t == "A" then -9 else 9 }, 5, 0.4)
					else
						Motion.spring(slot.frame, { Rotation = 0 }, 5, 0.5)
						Motion.pop(slot.frame, 1.2)
					end
				end
				if slot.view then
					slot.frame.ImageColor3 = if ko then Color3.new(0.5, 0.48, 0.6) else Color3.new(1, 1, 1)
					slot.view.ImageColor3 = if ko then Color3.new(0.22, 0.22, 0.34) else Color3.new(1, 1, 1)
				end
				slot.tag.Visible = f == mine
			end
		end
	end
end

return Score
