--!strict
-- Closing beats: the slate when a run is banked, who shattered you and with what, and how a match ended.
local ContextActionService = game:GetService("ContextActionService")
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage.Shared.Config)
local Motion = require(script.Parent.Kit.Motion)
local Screen = require(script.Parent.Kit.Screen)
local Sfx = require(script.Parent.Kit.Sfx)
local Theme = require(script.Parent.Theme)

local Slates = {}
Slates.request = function(_kind: string, _args: { [string]: any }) end
Slates.sail = function() end
Slates.sparkNext = false -- the bank card leads to One Spark until this visit has had a run there

local LocalPlayer = Players.LocalPlayer
local CENTER = Enum.TextXAlignment.Center
local MID = Vector2.new(0.5, 0.5)
local px = UDim2.fromOffset

local gui: ScreenGui
local bankCard: Frame? = nil
local koCard: Frame? = nil
local resultCard: Frame? = nil
local resultAgain: (() -> ())? = nil
local felled: { [string]: any }? = nil
local felledAt = -10

local function scale(): number
	return if Screen.compact() then 0.6 else Screen.scale()
end

local function text(parent: Instance, s: string, size: number, x: number, y: number, w: number, o: any?): TextLabel
	local look = (o or {}) :: any
	return Theme.text(parent, {
		text = s,
		size = size,
		font = look.font,
		color = look.color,
		box = px(w, size + 10),
		pos = px(x, y),
		align = look.align,
	})
end

-- A thin seam of gold, the way the workshop mends a tile.
local function seam(parent: Instance, y: number, w: number, x: number)
	local f = Theme.frame(parent, px(0, 3), px(x + w / 2, y), Vector2.new(0.5, 0))
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = Theme.Gold
	Motion.spring(f, { Size = px(w, 3) }, 3, 0.9)
end

-- The run, banked --------------------------------------------------------------------------------------

function Slates.bank(p: { [string]: any })
	local old = bankCard
	if old then
		-- Loose shards banked a second later do not wipe the run's own result off the screen.
		local had = tonumber(old:GetAttribute("Shards")) or 0
		if (tonumber(p.shards) or 0) < had and p.newBank ~= true and p.newChain ~= true then
			return
		end
		old:Destroy()
	end
	local k = scale()
	local f = Theme.frame(gui, px(430, 372), UDim2.new(1, 460, 0.5, 0), Vector2.new(1, 0.5))
	f.Name = "BankSlate"
	f:SetAttribute("Shards", tonumber(p.shards) or 0)
	bankCard = f
	Motion.scaleOf(f).Scale = k
	local plate = Theme.plate(f, "panel", UDim2.fromScale(1, 1), nil, nil, 0.8)
	local shards, chain = tonumber(p.shards) or 0, tonumber(p.chain) or 0
	local better = p.newBank == true or p.newChain == true
	text(plate, if better then "Your best run yet" else "Safe in the shrine", 30, 44, 26, 342, {
		font = Theme.Display,
		color = if better then Theme.GoldInk else Theme.Cobalt,
	})
	Theme.image(plate, "shardIcon", px(48, 48), px(42, 82))
	local n = text(plate, "0", 58, 96, 70, 120, { font = Theme.Display, color = Theme.Ink })
	Motion.count(n, 0, shards, 0.6, Theme.commas)
	local c = text(plate, `x{chain}`, 58, 232, 70, 150, { font = Theme.Display, color = Theme.Cobalt })
	text(plate, "shards banked", 22, 44, 136, 190, { font = Theme.Bold, color = Theme.Soft })
	text(plate, "longest chain", 22, 234, 136, 180, { font = Theme.Bold, color = Theme.Soft })
	seam(plate, 176, 342, 44)
	text(plate, `Best {Theme.commas(tonumber(p.bestBank) or 0)}`, 24, 44, 192, 180, { font = Theme.Bold })
	text(plate, `Next mark x{tonumber(p.nextChain) or 3}`, 24, 234, 192, 184, { font = Theme.Bold })
	local gone, shown = false, os.clock()
	local function leave()
		if gone then
			return
		end
		gone = true
		ContextActionService:UnbindAction("BankNext")
		Motion.tween(f, 0.2, { Position = UDim2.new(1, 480, 0.5, 0) })
		task.wait(0.22)
		f:Destroy()
		if bankCard == f then
			bankCard = nil
		end
	end
	-- One way on from here, always lit: One Spark first, the sea chart once they have played it this visit.
	local spark = Slates.sparkNext
	local function onward()
		if gone then
			return
		end
		if spark then
			Slates.request("to_spark", {})
		else
			Slates.sail()
		end
		leave()
	end
	local b = Theme.button(plate, {
		label = if spark then "One Spark" else "Sail on",
		name = "BankNext",
		style = "gold",
		size = px(350, 96),
		pos = px(40, 244),
		text = 28,
	}, onward)
	if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
		Theme.keycap(b, "E", UDim2.new(1, -16, 0.5, -3), Vector2.new(1, 0.5))
	end
	ContextActionService:UnbindAction("BankNext")
	ContextActionService:BindActionAtPriority("BankNext", function(_, phase: Enum.UserInputState)
		-- E is also a throw: a finger already casting as the card lands must not sail away.
		if os.clock() - shown < 0.9 then
			return Enum.ContextActionResult.Pass
		end
		if phase == Enum.UserInputState.Begin then
			task.spawn(onward)
		end
		return Enum.ContextActionResult.Sink
	end, false, 3000, Enum.KeyCode.E, Enum.KeyCode.DPadUp)
	Motion.spring(f, { Position = UDim2.new(1, -18, 0.5, 0) }, 3.2, 0.75)
	Sfx.play(if better then "reward" else "page")
	task.delay(0.35, function()
		if c.Parent then
			Motion.pop(c, 0.25)
		end
	end)
	task.delay(7, leave)
end

-- Shattered --------------------------------------------------------------------------------------------

function Slates.felled(p: { [string]: any })
	felled = p
	felledAt = os.clock()
end

local function showKo()
	if koCard or resultCard then
		return
	end
	local k = scale()
	Sfx.play("fallen")
	local f = Theme.frame(gui, px(660, 232), UDim2.fromScale(0.5, 0.36), MID)
	f.Name = "Shattered"
	koCard = f
	local s = Motion.scaleOf(f)
	s.Scale = k * 1.5
	-- The word arrives a frame or two after the fall.
	local waited = os.clock()
	while os.clock() - felledAt > 1.5 and os.clock() - waited < 0.25 do
		task.wait()
	end
	local why = if os.clock() - felledAt < 1.5 then felled else nil
	local plate = Theme.plate(f, "panel", UDim2.fromScale(1, 1), nil, nil, 0.8)
	local by = if why and why.by then tostring(why.by) else nil
	local title = text(plate, if by then `Shattered by {by}` else "Shattered", Theme.XL, 40, 28, 580, {
		font = Theme.Display,
		color = Theme.Cobalt,
		align = CENTER,
	})
	title.TextTruncate = Enum.TextTruncate.AtEnd
	local how = if why and why.how then tostring(why.how) else nil
	if how and why then
		-- The recipe, drawn as it was thrown: what lay on you, what hit you, what it made.
		local row = Theme.frame(plate, UDim2.new(1, 0, 0, 56), px(0, 94))
		local list = Instance.new("UIListLayout")
		list.FillDirection = Enum.FillDirection.Horizontal
		list.HorizontalAlignment = Enum.HorizontalAlignment.Center
		list.VerticalAlignment = Enum.VerticalAlignment.Center
		list.SortOrder = Enum.SortOrder.LayoutOrder
		list.Padding = UDim.new(0, 12)
		list.Parent = row
		local order = 0
		local function put(o: GuiObject)
			order += 1
			o.LayoutOrder = order
		end
		local function word(str: string, size: number, color: Color3?)
			local l = Theme.text(row, { text = str, size = size, font = Theme.Bold, color = color, box = UDim2.new() })
			l.AutomaticSize = Enum.AutomaticSize.XY
			put(l)
		end
		local function tile(name: string)
			local d = Theme.image(row, "disc", px(56, 56))
			Theme.glyph(d, name, 34, UDim2.fromScale(0.5, 0.48), nil, MID)
			put(d)
		end
		local on, incoming = why.on, why.incoming
		if type(on) == "string" and on ~= "" and on ~= "None" then
			tile(on)
			if type(incoming) == "string" and incoming ~= "" then
				word("+", 30, Theme.Soft)
			end
		end
		if type(incoming) == "string" and incoming ~= "" then
			tile(incoming)
		end
		word(how, 28, Theme.Ink)
	end
	local l = text(plate, "", 28, 40, if how then 164 else 110, 580, {
		font = Theme.Bold,
		color = Theme.GoldInk,
		align = CENTER,
	})
	Motion.spring(s, { Scale = k }, 7, 0.55)
	local ends = waited + Config.Combat.RespawnSeconds
	while LocalPlayer:GetAttribute("KO") == true and os.clock() < ends + 4 and not resultCard do
		l.Text = `Mending with gold, {math.max(1, math.ceil(ends - os.clock()))}`
		task.wait(0.1)
	end
	Motion.tween(s, 0.15, { Scale = k * 0.6 })
	task.wait(0.15)
	f:Destroy()
	koCard = nil
end

-- A match, decided -------------------------------------------------------------------------------------

function Slates.closeResult()
	local f = resultCard
	if not f then
		return
	end
	resultCard, resultAgain = nil, nil
	LocalPlayer:SetAttribute("Slate", nil)
	GuiService.SelectedObject = nil
	Motion.tween(f, 0.18, { Position = UDim2.fromScale(0.5, 1.4) })
	task.delay(0.2, function()
		f:Destroy()
	end)
end

function Slates.result(p: { [string]: any })
	local old = resultCard
	if old then
		old:Destroy()
	end
	local won, drawn = p.won == true, p.drawn == true
	local ranked = p.mode == "ranked"
	local f = Theme.frame(gui, px(640, 520), UDim2.fromScale(0.5, -0.5), MID)
	f.Name = "Result"
	resultCard = f
	LocalPlayer:SetAttribute("Slate", true)
	Motion.scaleOf(f).Scale = if Screen.compact() then 0.62 else Screen.scale()
	if won then
		local rays = Theme.image(f, "ray", px(980, 980), UDim2.fromScale(0.5, 0.4), Theme.Gold, MID)
		rays.ImageTransparency = 0.3
		rays.ZIndex = 0
		Motion.tween(rays, 20, { Rotation = 160 }, Enum.EasingStyle.Linear)
	end
	local plate = Theme.plate(f, "panel", UDim2.fromScale(1, 1))
	local wide = { font = Theme.Display, align = CENTER }
	local head = text(
		plate,
		if won then "Victory" elseif drawn then "A draw" else "Defeat",
		76,
		0,
		34,
		640,
		{ font = Theme.Display, align = CENTER, color = if won then Theme.GoldInk else Theme.Cobalt }
	)
	if ranked then
		local rival = if type(p.rival) == "string" then ` against {p.rival}` else ""
		text(plate, `{tonumber(p.mine) or 0} to {tonumber(p.theirs) or 0}{rival}`, 40, 0, 128, 640, wide)
		local was, now = tonumber(p.ratingWas) or 0, tonumber(p.rating) or 0
		local change = now - was
		local r = text(plate, tostring(was), 60, 120, 196, 220, {
			font = Theme.Display,
			color = Theme.Cobalt,
			align = Enum.TextXAlignment.Right,
		})
		task.delay(0.5, function()
			if r.Parent then
				Motion.count(r, was, now, 0.7)
			end
		end)
		text(plate, if change >= 0 then `+{change}` else tostring(change), 36, 356, 212, 200, {
			font = Theme.Bold,
			color = if change >= 0 then Theme.Good else Theme.Bad,
		})
		local best = tonumber(p.chain) or 0
		text(plate, if best >= 2 then `rating   |   longest chain x{best}` else "rating", 24, 0, 262, 640, {
			font = Theme.Bold,
			color = Theme.Soft,
			align = CENTER,
		})
	else
		local name = tostring(p.name or "The boss")
		text(plate, if won then `{name} is shattered` else name, 38, 0, 130, 640, wide)
		local left = math.ceil((tonumber(p.left) or 0) * 100)
		if won then
			text(plate, `Longest chain x{tonumber(p.chain) or 0}`, 30, 0, 214, 640, {
				font = Theme.Bold,
				color = Theme.Cobalt,
				align = CENTER,
			})
		else
			local set = Theme.bar(plate, px(420, 26), px(110, 196), Theme.Bad)
			set(left / 100)
			text(plate, `{left}% of its health was left`, 24, 0, 240, 640, { font = Theme.Bold, align = CENTER })
		end
	end
	seam(plate, 306, 480, 80)
	-- What it paid.
	local gains = Theme.frame(plate, px(640, 48), px(0, 324))
	local list = Instance.new("UIListLayout")
	list.FillDirection = Enum.FillDirection.Horizontal
	list.HorizontalAlignment = Enum.HorizontalAlignment.Center
	list.VerticalAlignment = Enum.VerticalAlignment.Center
	list.SortOrder = Enum.SortOrder.LayoutOrder
	list.Padding = UDim.new(0, 10)
	list.Parent = gains
	Theme.image(gains, "shardIcon", px(38, 38)).LayoutOrder = 1
	local function gain(str: string, order: number)
		local l = Theme.text(gains, { text = str, size = 28, font = Theme.Bold, box = UDim2.new() })
		l.AutomaticSize = Enum.AutomaticSize.XY
		l.LayoutOrder = order
	end
	gain(`+{tonumber(p.shards) or 0}`, 2)
	if (tonumber(p.renown) or 0) > 0 then
		gain(`   +{p.renown} renown`, 3)
	end

	local again = p.again
	local canAgain = type(again) == "table"
	local function leave()
		Slates.closeResult()
		Slates.request("leave_match", {})
	end
	if canAgain then
		resultAgain = function()
			if again.kind == "queue_ranked" then
				Slates.closeResult() -- the server moves you straight into the next arena
			else
				leave()
			end
			Slates.request(tostring(again.kind), again)
		end
		local b = Theme.button(plate, {
			label = "Again",
			name = "ResultAgain",
			style = "gold",
			size = px(300, 80),
			pos = px(56, 392),
			text = 32,
		}, function()
			local go = resultAgain
			if go then
				go()
			end
		end)
		if UserInputService.KeyboardEnabled and not UserInputService.TouchEnabled then
			Theme.keycap(b, "Enter", UDim2.new(1, -14, 0.5, -3), Vector2.new(1, 0.5))
		end
		if UserInputService.GamepadEnabled then
			GuiService.SelectedObject = b
		end
	end
	Theme.button(plate, {
		label = "To the isles",
		name = "ResultLeave",
		style = if canAgain then "card" else "gold",
		size = px(if canAgain then 214 else 300, 80),
		pos = px(if canAgain then 370 else 170, 392),
		text = 24,
	}, leave)
	Motion.spring(f, { Position = UDim2.fromScale(0.5, 0.5) }, 2.6, 0.7)
	task.delay(0.3, function()
		if head.Parent then
			Motion.pop(head, 0.3)
		end
	end)
	Sfx.play(if won then "victory" elseif drawn then "page" else "defeat")
end

function Slates.init()
	gui = Screen.layer("Slates", 42)
	LocalPlayer:GetAttributeChangedSignal("KO"):Connect(function()
		if LocalPlayer:GetAttribute("KO") == true then
			task.spawn(showKo)
		end
	end)
	UserInputService.InputBegan:Connect(function(input: InputObject)
		local go = resultAgain
		if go and input.KeyCode == Enum.KeyCode.Return and not UserInputService:GetFocusedTextBox() then
			go()
		end
	end)
end

return Slates
