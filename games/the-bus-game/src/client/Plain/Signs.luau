--!strict
--[[ Stand-in for src/client/Ui (Signs): white paper with the letters of the id, or the real words as soon as Shared.Words is
there. The same functions as in docs/contract.md, "7 SIGNS", and badge(target?) for the sign of what you can do now. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Config = require(ReplicatedStorage.Shared.Config)
local Town = require(ReplicatedStorage.Shared.Town)
local Cursor = require(script.Parent.Parent.Cursor)
local Make = require(script.Parent.Make)

local Signs = {}
Signs.__index = Signs
local INK, PAPER = Color3.fromHex("33261E"), Color3.fromHex("F6EBD2")
local BIG = Font.fromEnum(Enum.Font.FredokaOne)
local v3, cf = Vector3.new, CFrame.new

local Words: any = nil
do
	local m = ReplicatedStorage.Shared:FindFirstChild("Words")
	if m then
		local ok, w = pcall(require, m)
		Words = if ok then w else nil
	end
end
local function word(id: string, words: any?): string
	if Words then
		local ok, text = pcall(Words.get, id, words)
		if ok and type(text) == "string" then
			return text
		end
	end
	local extra = ""
	if words then
		for _, v in words do
			extra ..= " " .. tostring(v)
		end
	end
	return id .. extra
end

local function label(parent: Instance, text: string, size: UDim2, at: UDim2, px: number): TextLabel
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.FontFace = BIG
	l.TextColor3 = INK
	l.TextSize = px
	l.TextWrapped = true
	l.Text = text
	l.Size, l.Position = size, at
	l.Parent = parent
	return l
end
local function paper(parent: Instance, size: UDim2, at: UDim2): Frame
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Size, f.Position = size, at
	f.BackgroundColor3 = PAPER
	f.BorderSizePixel = 0
	f.Parent = parent
	Instance.new("UICorner", f).CornerRadius = UDim.new(0, 6)
	return f
end

function Signs.new(kit: any): any
	local self: any = setmetatable({}, Signs)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PlainSigns"
	gui.IgnoreGuiInset = true
	gui.ResetOnSpawn = false
	gui.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	gui.DisplayOrder = 2
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	self.gui, self.kit = gui, kit
	local b = paper(gui, UDim2.fromOffset(190, 64), UDim2.fromScale(0.5, 0.64))
	b.Visible = false
	self.key = label(b, "E", UDim2.new(1, -12, 0.5, 0), UDim2.fromOffset(6, 3), 20)
	self.second = label(b, "", UDim2.new(1, -12, 0.5, -4), UDim2.new(0, 6, 0.5, 0), 17)
	self.sign = b
	self.radioAt = 0
	local r = paper(gui, UDim2.fromOffset(560, 44), UDim2.new(0.5, 0, 1, -54))
	r.Visible = false
	self.radioFrame, self.radioText = r, label(r, "", UDim2.fromScale(1, 1), UDim2.new(), 20)
	-- the strip over the windscreen
	local part = Make.part(
		kit.parent,
		v3(BusPlan.ROUTE_SIZE.X, BusPlan.ROUTE_SIZE.Y, 0.1),
		BusPlan.ROUTE * cf(0, 0, 0.2),
		"F6EBD2"
	)
	local s = Instance.new("SurfaceGui")
	s.Face = Enum.NormalId.Back
	s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	s.PixelsPerStud = 60
	s.LightInfluence = 0.3
	s.Parent = part
	self.strip = s
	return self
end
function Signs.badge(self: any, target: any?, one: string?, two: string?)
	self.sign.Visible = target ~= nil
	if target then
		self.key.Text = (one or "") .. "  " .. word("act_" .. target.icon)
		self.second.Text = if target.alt then (two or "") .. "  " .. word("act_" .. target.alt) else ""
	end
end
function Signs.card(_: any, card: any): Model
	local m = Instance.new("Model")
	m.Name = "Card"
	local town = Town.KIDS[card.kid] or Town.KIDS.kid_01
	local sign = Town.sign(card.home or town.home)
	local back = Make.part(m, v3(1.6, 1, 0.06), cf(0, 0, 0), sign.colour)
	m.PrimaryPart = back
	local s = Instance.new("SurfaceGui")
	s.Face = Enum.NormalId.Front
	s.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	s.PixelsPerStud = 120
	s.LightInfluence = 0.2
	s.Parent = back
	local f = paper(s, UDim2.new(1, -16, 1, -16), UDim2.fromScale(0.5, 0.5))
	label(f, word(card.kid), UDim2.fromScale(0.6, 0.4), UDim2.fromScale(0.38, 0.05), 22)
	label(
		f,
		(if card.line then word(card.line) .. "\n" else "")
			.. (if card.number then tostring(card.number) else sign.text),
		UDim2.fromScale(0.6, 0.45),
		UDim2.fromScale(0.38, 0.5),
		17
	)
	local photo = paper(f, UDim2.fromScale(0.34, 0.8), UDim2.fromScale(0.19, 0.5))
	photo.BackgroundColor3 = Color3.fromHex("9CC4D6")
	local face = paper(photo, UDim2.fromScale(0.6, 0.5), UDim2.fromScale(0.5, 0.6))
	face.BackgroundColor3 = Color3.fromHex("8A6B52")
	local name = label(photo, Town.kind(card.kid) or town.kind, UDim2.fromScale(1, 0.3), UDim2.new(), 13)
	name.TextColor3 = INK
	if card.alive then
		task.spawn(function()
			while m.Parent do
				face.Rotation = math.sin(os.clock() * 9) * (if os.clock() % card.alive < 0.7 then 22 else 0)
				task.wait()
			end
		end)
	end
	return m
end
function Signs.read(_: any, _: any?) end
function Signs.route(self: any, plan: any, state: any)
	self.strip:ClearAllChildren()
	local n = #plan.legs
	for i, leg in plan.legs do
		local home = leg.stop.home or (leg.stop.kind == "lantern" and "lantern")
		local f = paper(self.strip, UDim2.fromOffset(46, 46), UDim2.fromScale((i - 0.3) / (n + 0.2), 0.42))
		f.BackgroundColor3 = Color3.fromHex(if home then Town.sign(home).colour else "B9A98A")
		f.BackgroundTransparency = if i < state.leg then 0.6 else 0
		label(
			f,
			if home then Town.sign(home).text else leg.stop.kind,
			UDim2.fromScale(1.6, 1),
			UDim2.fromScale(-0.3, 0),
			13
		)
	end
	local cloud = paper(self.strip, UDim2.fromOffset(60, 14), UDim2.fromScale(0.5, 0.9))
	cloud.BackgroundColor3 = Color3.fromHex("5E7A70")
	self.cloud = cloud
	Signs.lead(self, state.lead)
end
function Signs.lead(self: any, seconds: number)
	if self.cloud then
		self.cloud.Size = UDim2.new(math.clamp(1 - seconds / 120, 0.02, 1), 0, 0, 12)
		self.cloud.Position = UDim2.fromScale(self.cloud.Size.X.Scale / 2, 0.92)
	end
end
local NEEDS = {
	cold = "8FC6E8",
	thirsty = "C98A5A",
	dry = "5DBAD0",
	scared = "E8D36B",
	fight = "D9553F",
	asleep = "9A8FD0",
	frozen = "BFE9FF",
	toilet = "F4EFE2",
}
function Signs.want(self: any, figure: any, want: string?)
	local old = self.wants and self.wants[figure]
	if old then
		old:Destroy()
		self.wants[figure] = nil
	end
	if not want then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(1.1, 1.1)
	g.StudsOffsetWorldSpace = v3(0, 3.1, 0)
	g.LightInfluence = 0
	g.Adornee = figure.model.PrimaryPart
	g.Parent = figure.model
	local f = paper(g, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	f.BackgroundColor3 = Color3.fromHex(NEEDS[want] or "FFFFFF")
	local l = label(f, want, UDim2.fromScale(1, 1), UDim2.new(), 14)
	l.TextScaled = true
	self.wants = self.wants or {}
	self.wants[figure] = g
end
-- how long there still is, over a figure: nil takes it away
function Signs.ring(self: any, figure: any, seconds: number?)
	self.rings = self.rings or {}
	if self.rings[figure] then
		self.rings[figure]:Destroy()
		self.rings[figure] = nil
	end
	if not seconds then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(46, 46)
	g.StudsOffsetWorldSpace = v3(0, 5.6, 0)
	g.LightInfluence = 0
	g.AlwaysOnTop = true
	g.Adornee = figure.model.PrimaryPart
	g.Parent = figure.model
	local f = paper(g, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	f.BackgroundColor3 = Color3.fromHex(NEEDS.frozen)
	local l = label(f, "", UDim2.fromScale(1, 1), UDim2.new(), 22)
	self.rings[figure] = g
	task.spawn(function()
		local till = os.clock() + seconds
		while g.Parent do
			l.Text = tostring(math.max(0, math.ceil(till - os.clock())))
			task.wait(0.2)
		end
	end)
end
function Signs.bubble(_: any, line: string, by: any, words: any?)
	local model = if type(by) == "table" then by.model else nil
	if not model then
		return
	end
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(230, 44)
	g.StudsOffsetWorldSpace = v3(0, 4.4, 0)
	g.LightInfluence = 0
	g.MaxDistance = 60
	g.Adornee = model.PrimaryPart
	g.Parent = model
	label(
		paper(g, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5)),
		word(line, words),
		UDim2.fromScale(1, 1),
		UDim2.new(),
		15
	)
	task.delay(3, function()
		g:Destroy()
	end)
end
function Signs.radio(self: any, line: string, words: any?)
	self.radioText.Text = word(line, words)
	self.radioFrame.Visible = true
	self.radioAt = os.clock() + 4
end
function Signs.paw(self: any, at: Vector3, _stripe: number)
	local p = Make.ball(
		self.kit.parent,
		v3(1.4, 1.4, 1.4),
		cf(at),
		"F2B632",
		{ Material = Enum.Material.Neon, Transparency = 0.3 }
	)
	task.delay(3, function()
		p:Destroy()
	end)
end
function Signs.doubt(_: any, _: any, _: boolean) end
function Signs.price(self: any, item: any, at: CFrame): any
	local p = Make.part(self.kit.parent, v3(0.2, 0.2, 0.2), at, "F6EBD2", { Transparency = 1 })
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromScale(3, 1.2)
	g.LightInfluence = 0
	g.MaxDistance = 45
	g.Parent = p
	local f = paper(g, UDim2.fromScale(1, 1), UDim2.fromScale(0.5, 0.5))
	local l = label(
		f,
		word("shop_" .. item.id) .. (if item.own then "" else "  " .. item.price),
		UDim2.fromScale(0.94, 0.9),
		UDim2.fromScale(0.03, 0.05),
		18
	)
	l.TextScaled = true
	return {
		remove = function()
			p:Destroy()
		end,
	}
end
function Signs.log(_: any, _: { any }) end
function Signs.caught(self: any, left: number?, need: number?, done: number?)
	if self.storm then
		self.storm:Destroy()
		self.storm = nil
	end
	if left then
		local f = paper(self.gui, UDim2.fromOffset(360, 54), UDim2.new(0.5, 0, 0, 90))
		label(
			f,
			string.format("%s   %d / %d", word("hud_break_out", { n = math.ceil(left) }), done or 0, need or 0),
			UDim2.fromScale(1, 1),
			UDim2.new(),
			24
		)
		self.storm = f
	end
end
-- a big sheet with some lines; one button or it goes by itself
local function sheet(self: any, lines: { string }, button: string?, seconds: number?, done: (() -> ())?, at: UDim2?)
	if self.sheet then
		self.sheet:Destroy()
	end
	local f = paper(self.gui, UDim2.fromOffset(440, 90 + #lines * 34), at or UDim2.fromScale(0.5, 0.45))
	self.sheet = f
	for i, text in lines do
		label(f, text, UDim2.new(1, -20, 0, 32), UDim2.fromOffset(10, 8 + (i - 1) * 34), if i == 1 then 30 else 20)
	end
	local over = false
	local function close()
		if not over then
			over = true
			f:Destroy()
			if self.sheet == f then
				self.sheet = nil
			end
			if done then
				done()
			end
		end
	end
	if button then
		Cursor.need("sheet", true)
		f.Destroying:Once(function()
			Cursor.need("sheet", false)
		end)
		local b = Instance.new("TextButton")
		b.Name = "Go"
		b.Modal = true
		b.AnchorPoint = Vector2.new(0.5, 1)
		b.Size, b.Position = UDim2.fromOffset(200, 60), UDim2.new(0.5, 0, 1, -10)
		b.BackgroundColor3 = Color3.fromHex("D6402F")
		b.TextColor3 = PAPER
		b.FontFace, b.TextSize, b.Text = BIG, 26, word(button)
		b.Parent = f
		Instance.new("UICorner", b).CornerRadius = UDim.new(0, 8)
		b.Activated:Connect(close)
		self.press = close
	elseif seconds then
		task.delay(seconds, close)
	end
end
-- at the side: it never stops anybody
function Signs.ticket(self: any, data: any, done: (() -> ())?)
	local lines = {
		word("ui_trip_done", { n = data.trip }),
		word("ui_trip_home") .. " " .. #data.home,
		word("ui_trip_coins") .. " " .. data.coins,
		word("ui_trip_lead") .. " " .. data.lead,
		"photo: " .. data.photos[1].what,
	}
	if data.star then
		table.insert(lines, word("thx_" .. data.star.what .. "_1"))
	end
	if data.remark then
		table.insert(lines, word(data.remark.id))
	end
	sheet(self, lines, nil, 8, done, UDim2.new(0, 240, 0.45, 0))
end
-- the clock over the gate, only for the last 30 s
function Signs.clock(self: any, left: number?)
	if self.watch then
		self.watch:Destroy()
		self.watch = nil
	end
	if left then
		local f = paper(self.gui, UDim2.fromOffset(110, 54), UDim2.new(0.5, 0, 0, 40))
		label(f, tostring(left), UDim2.fromScale(1, 1), UDim2.new(), 30)
		self.watch = f
	end
end
function Signs.over(self: any, data: any, done: (() -> ())?)
	sheet(self, {
		word("ui_run_over"),
		word(if data.why == "storm" then "ui_run_storm" else "ui_run_lamps"),
		word("ui_run_reached", { n = data.trip }),
		word("ui_run_kids", { n = data.kids }),
	}, "ui_run_shop", nil, done)
end
function Signs.title(self: any, done: (() -> ())?)
	sheet(self, { Config.Title }, "ui_play", nil, done)
end
function Signs.stages(_: any, _: number, _: any?) end
function Signs.step(self: any, _dt: number)
	if self.radioFrame.Visible and os.clock() > self.radioAt then
		self.radioFrame.Visible = false
	end
end
return Signs
