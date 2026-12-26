--!strict
--[[ Log: the log book of the driver. Each danger you have met has a page: a drawing, a rule, or half a rule.
  Log.new_(id)       a new page: it shows for some seconds at the side
  Log.show(pages?)   the open book with everything known so far; nil shuts it
  Log.isOpen()
Pages are ids of dangers (TripTypes.DangerId). ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Desk = require(script.Parent.Desk)
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Log = {}
local parent: Instance
local open: Desk.Desk? = nil
local slip: Desk.Desk? = nil
-- how copy.md shortens the names of the dangers
local SHORT = {
	hitchhiker = "hit",
	tapper = "tap",
	fire = "fir",
	substitute = "sub",
	otherbus = "oth",
	falsestation = "stn",
	boots = "ftp",
	lanternfish = "lan",
	arms = "arm",
	eye = "eye",
	light = "lgt",
	alien = "aln",
} :: { [string]: string }
local INK = Color3.fromHex("22305F")
local STYLE = { font = Look.HAND, line = 1.02, z = 3 } :: any

function Log.build(p: Instance)
	parent = p
end
function Log.isOpen(): boolean
	return open ~= nil
end
local function text(id: string): string
	local s = SHORT[id] or string.sub(id, 1, 3)
	local line = if Words.has("dng_" .. s .. "_log") then Words.get("dng_" .. s .. "_log") else ""
	return if line ~= "" then line elseif Words.has("log_blank_" .. s) then Words.get("log_blank_" .. s) else ""
end
-- the book is a large picture and takes some seconds to paint: until then the words stand on plain paper
local function plain(f: Frame, x: number, y: number, w: number, h: number)
	local p = Set.frame(f, "Plain", w, h, x, y, 0)
	p.BackgroundTransparency, p.BackgroundColor3 = 0, Color3.fromHex("F4E6C4")
	Instance.new("UICorner", p).CornerRadius = UDim.new(0, 6)
end
-- one page inside its margins: x, y = its middle, w = the width of the words. The drawing with the words under it, and
-- the words alone in the middle where there is no drawing
local function page(f: Frame, id: string, x: number, y: number, w: number, big: number)
	local size = Goods.size["log_" .. id]
	local words = 122 * big
	local l: TextLabel
	if size then
		local tall, gap = 190 * big, 14 * big
		local top = y - (tall + gap + words) / 2
		Set.image(f, "log_" .. id, x, top + tall / 2, 3, tall / 220)
		l = Set.text(f, text(id), 34 * big, INK, x, top + tall + gap + words / 2, w, words, STYLE)
	else
		l = Set.text(f, text(id), 38 * big, INK, x, y, w, words * 1.8, STYLE)
	end
	l.Rotation = -1
end

function Log.new_(id: string)
	if slip then
		slip.close("right")
	end
	local d = Desk.open(parent, {
		name = "NewPage",
		w = 400,
		h = 460,
		x = 0.84,
		y = 0.56,
		from = "right",
		turn = 3,
		still = true,
		least = 0.6,
	})
	slip = d
	local f = d.frame
	local s = Set.frame(f, "Paper", 300, 372, 200, 230, 1)
	Move.scale(s, 1.2)
	plain(s, 150, 186, 262, 330)
	Set.image(s, "kidpaper", 150, 186, 1)
	page(f, id, 200, 236, 244, 1)
	Set.image(f, "pin", 196, 28, 6, 1.1)
	Move.sound("signs_page", 0.8)
	Move.delay(7, function()
		d.close("right")
		if slip == d then
			slip = nil
		end
	end)
end

function Log.show(pages: { string }?)
	local d0 = open
	if d0 then
		open = nil
		d0.close("below")
	end
	if not pages then
		return
	end
	-- the new page is in the book now
	local loose = slip
	if loose then
		slip = nil
		loose.close("below")
	end
	local at = math.max(1, #pages - 1)
	if at % 2 == 0 then
		at -= 1
	end
	local d: Desk.Desk
	d = Desk.open(parent, {
		name = "Log",
		w = 900,
		h = 600,
		from = "below",
		least = 0.62,
		key = function()
			Log.show(nil)
		end,
		back = function()
			Log.show(nil)
		end,
	})
	open = d
	local leaf: Frame? = nil
	local function turn(by: number)
		local to = math.clamp(at + by, 1, math.max(1, #pages - (#pages - 1) % 2))
		if by ~= 0 and to == at then
			return
		end
		at = to
		if leaf then
			leaf:Destroy()
		end
		local f = Set.frame(d.frame, "Leaf", 900, 600, 450, 300, 2)
		leaf = f
		for i = 0, 1 do
			local id = pages[at + i]
			if id then
				page(f, id, if i == 0 then 246 else 658, 262, 310, 1.2)
			end
		end
		d.jolt(5)
		Move.sound("signs_page", 0.6)
	end
	plain(d.frame, 246, 282, 402, 496)
	plain(d.frame, 658, 282, 402, 496)
	Set.image(d.frame, "logbook", 450, 290, 1)
	turn(0)
	if #pages > 2 then
		Desk.touch(d.frame, 120, 500, 130, 90, function()
			turn(-2)
		end, Set.image(d.frame, "do_left", 120, 500, 6, 1, INK))
		Desk.first(Desk.touch(d.frame, 780, 500, 130, 90, function()
			turn(2)
		end, Set.image(d.frame, "do_right", 780, 500, 6, 1, INK)))
	end
end

return Log
