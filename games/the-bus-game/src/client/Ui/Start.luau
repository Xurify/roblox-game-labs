--!strict
--[[ Start: the title and the choice of a stage.
  Start.title(done, reached, { stage?, coat?, set?, animal, stripe })   the name of the game, Drive, and a short list on the left.
                          done() when Drive is pressed
  Start.stages(reached, best, done)     Ui/Stages. done(1 | 6 | 11 ...) or done(nil)
  Start.drive()           as if Drive had been pressed
  Start.hide()   Start.isOpen()
  Start.trip(n)           the number of the new trip, for 3 s ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TitleIcons = require(ReplicatedStorage.Shared.TitleIcons)
local TitlePlan = require(ReplicatedStorage.Shared.Sim.TitlePlan)
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)
local Stages = require(script.Parent.Stages)

local Start = {}
export type Beside = {
	stage: (() -> ())?,
	coat: (() -> ())?,
	set: (() -> ())?,
	others: (() -> ())?, -- into the yard of the depot
	animal: string,
	stripe: number,
	there: boolean?, -- src/first stood here before with the same name and buttons
}
local parent: Instance
local open: Desk.Desk? = nil
local short: Desk.Desk? = nil
local press: (() -> ())? = nil

function Start.build(p: Instance)
	parent = p
end
function Start.drive()
	local go = press
	if go then
		go()
	end
end
function Start.isOpen(): boolean
	return open ~= nil or Stages.isOpen()
end

-- Large letters with a dark edge. Roblox draws none above 100, so they are drawn at 100 and the frame around them is made larger
local function large(f: Frame, text: string, k: number, x: number, y: number, colour: Color3)
	local all = Set.frame(f, "Name", 900, 120, x + 450 * k, y, 3)
	Move.scale(all, k)
	for i = 1, 2 do
		local l = Set.text(
			all,
			text,
			100,
			if i == 1 then Color3.fromHex("2A2145") else colour,
			450,
			60 + (if i == 1 then 5 else 0),
			900,
			120,
			{ left = true, scaled = false, z = 3 + i }
		)
		if i == 1 then
			local s = Instance.new("UIStroke")
			s.Color, s.Thickness = Color3.fromHex("2A2145"), 6 * k
			s.LineJoinMode = Enum.LineJoinMode.Round
			s.Parent = l
		end
	end
end

-- The name of the game and a short list, on the left. The picture behind it is the game itself: the bus on the evening road
function Start.title(done: () -> (), reached: number, o: Beside)
	Start.hide()
	local gone = false
	local d: Desk.Desk
	local shade = Instance.new("Frame")
	shade.Name = "TitleShade"
	-- also under the rounded edge of a phone, where the rest of the interface does not go
	shade.Position = UDim2.fromOffset(-160, 0)
	shade.Size = UDim2.new(0.62, 160, 1, 0)
	shade.BackgroundColor3 = Color3.fromHex("231C3A")
	shade.BorderSizePixel = 0
	shade.ZIndex = 1
	local g = Instance.new("UIGradient")
	g.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, 0.22),
		NumberSequenceKeypoint.new(0.55, 0.62),
		NumberSequenceKeypoint.new(1, 1),
	})
	g.Parent = shade
	shade.Parent = parent
	local function go()
		if gone then
			return
		end
		gone = true
		press = nil
		Move.sound("signs_drive", 0.9)
		open = nil
		d.close("left")
		done()
	end
	press = go
	local v0 = Set.view()
	local at = TitlePlan.of(v0.X, v0.Y)
	local phone = at.phone
	local plan: Desk.Plan = {
		name = "Title",
		w = at.w,
		h = at.h,
		x = at.x / math.max(1, v0.X),
		y = at.y,
		from = "left",
		level = true,
		least = at.least,
		speed = 7,
		key = go,
		there = o.there,
	}
	plan.step = function()
		local v = Set.view()
		plan.x = TitlePlan.of(v.X, v.Y).x / math.max(1, v.X)
	end
	d = Desk.open(parent, plan)
	open = d
	Move.run(function(dt)
		if not d.open then
			shade.BackgroundTransparency += dt * 4
		end
		if shade.BackgroundTransparency >= 1 then
			shade:Destroy()
			return false
		end
		return true
	end)
	local f = d.frame
	-- "The" small, the rest as large as it goes
	local first, rest = string.match(Words.get("ui_title"), "^(%S+)%s+(.+)$")
	if phone then
		-- below the buttons of Roblox
		large(f, Words.get("ui_title"), 1, 0, 148, Color3.fromHex("FFF6E2"))
	else
		large(f, first or "", 0.95, 4, 88, Color3.fromHex("FFD98A"))
		large(f, rest or Words.get("ui_title"), 1.72, 0, 208, Color3.fromHex("FFF6E2"))
	end
	local b =
		Desk.plate(f, Words.get("ui_play"), at.drive[1], at.drive[2], at.drive[3], at.drive[4], go, "E", nil, "drive")
	b.Name = "Go"
	Desk.first(b)
	if o.others then
		local q = at.others
		local act = o.others
		Desk.plate(f, Words.get("ui_others"), q[1], q[2], q[3], q[4], function()
			if not gone then
				gone = true
				press = nil
				open = nil
				d.close("left")
				act()
			end
		end, nil, Look.TEAL, "others").Name =
			"Others"
	end
	-- the quiet ones below it
	local n, rows = 0, {} :: { Frame }
	local function line(icon: string, text: string, act: () -> (), face: ((Frame) -> ())?)
		n += 1
		local x0, y = TitlePlan.at(at, n)
		local w, h = at.row.w, at.row.h
		local r = Set.frame(f, "Line", w, h, x0, y, 4)
		table.insert(rows, r)
		r.BackgroundTransparency, r.BackgroundColor3 = 0.3, Color3.fromHex("2A2145")
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0.26, 0)
		c.Parent = r
		-- on a phone the three lie side by side: closer together, and no room for the face
		local narrow = w < 300
		local left = if narrow then 68 else TitleIcons.LEFT
		local drawn = TitleIcons.put(r, icon, 40, Color3.fromHex("2A2145"))
		if narrow then
			drawn.Position = UDim2.new(0, 38, 0.5, 0)
		end
		if face and not narrow then
			-- on the right, so that all the words begin on one line
			local x = Set.frame(r, "Me", 120, 120, w - 42, h / 2 - 2, 3)
			Move.scale(x, 0.5)
			face(x)
		end
		Set.text(r, text, 34, Color3.fromHex("FFF1D2"), left + (w - left) / 2, h / 2, w - left, 50, { left = true })
		Desk.touch(f, x0, y, w, h, act, r, { hover = 1.03 })
	end
	if o.coat then
		-- painted now, so that nobody stands there without a head when the coats open
		for _, animal in { "bear", "goose", "toad", "badger", "goat" } do
			Goods.hurry("face_" .. animal)
		end
		line("coat", Words.get("ui_crew_title"), o.coat, function(x)
			Start.crew(x, o.animal, o.stripe)
		end)
	end
	if o.stage and reached > 1 then
		Stages.ready(reached)
		line("stages", Words.get("ui_stage_btn"), o.stage)
	end
	if o.set then
		line("settings", Words.get("set_title"), o.set)
	end
	if o.there then
		-- the name and Drive were there already; these come softly
		local k = 0
		Move.run(function(dt)
			k += dt * 3.5
			for _, r in rows do
				if r.Parent then
					Set.fade(r, k)
				end
			end
			return k < 1
		end)
	end
end

-- somebody has put on another coat while the title hangs there
function Start.wear(animal: string, stripe: number)
	local face = if open then open.frame:FindFirstChild("Me", true) else nil
	if face then
		for _, o in face:GetChildren() do
			if o:IsA("ImageLabel") then
				o:Destroy()
			end
		end
		Start.crew(face :: Frame, animal, stripe)
	end
end
-- head and shoulders of somebody of the crew, 120 x 120
function Start.crew(f: Frame, animal: string, stripe: number)
	Set.image(f, "coat", 60, 104, 1)
	Set.image(f, "coatstripe", 60, 104, 2, 1, Look.STRIPE[stripe])
	Set.image(f, "face_" .. animal, 60, 54, 3)
end

-- the choice of a stage lies over the title. done(trip) drives off at once
function Start.stages(reached: number, best: number?, done: (number?) -> ())
	if Stages.isOpen() then
		return
	end
	Stages.show({
		reached = reached,
		best = best,
		drive = done,
		back = function()
			done(nil)
		end,
	})
end

function Start.trip(n: number)
	if Start.isOpen() then
		return
	end
	if short then
		short.close("left")
	end
	local plan: Desk.Plan = {
		name = "TripSign",
		w = 620,
		h = 150,
		x = 0.2,
		y = 0.2,
		from = "left",
		level = true,
		still = true,
		speed = 9,
		least = 0.42,
	}
	plan.step = function()
		local v = Set.view()
		plan.x = (310 + math.min(96, v.X * 0.05)) * Set.fit(620, 150, 0.42) / math.max(1, v.X)
	end
	local d = Desk.open(parent, plan)
	short = d
	large(d.frame, Words.get("ui_trip_done", { n = n }), 1.25, 0, 75, Color3.fromHex("FFF6E2"))
	Move.sound("signs_roll", 0.5)
	Move.delay(3.6, function()
		d.close("left")
		if short == d then
			short = nil
		end
	end)
end

function Start.hide()
	if open then
		open.close("above")
		open = nil
	end
	Stages.hide()
end

return Start
