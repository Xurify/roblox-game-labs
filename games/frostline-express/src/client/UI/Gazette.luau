--!strict
-- Gazette: the voyage ends as tomorrow's front page.
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Sheet = require(script.Parent.Sheet)
local Hud = require(script.Parent.Hud)
local P = Look.P

local Gazette = {}
local INK = Color3.fromRGB(40, 30, 28)
local GREY = Color3.fromRGB(104, 88, 74)
local page: Frame
local clock: TextLabel? = nil

local function rule(y: number, thick: number)
	local r = Look.frame(page, { Position = UDim2.fromOffset(36, y), Size = UDim2.new(1, -72, 0, thick) })
	r.BackgroundTransparency = 0
	r.BackgroundColor3 = INK
end
local function build(s: Sheet.Sheet)
	page = Look.frame(s.body, { Size = UDim2.fromScale(1, 1) })
end

-- the paper is printed once: later snapshots belong to the next voyage
local printed: any = nil

local function draw()
	local live = Bus.snap
	if live.phase == "Ended" and live.result or not printed then
		printed = live
	end
	local s = printed
	page:ClearAllChildren()
	clock = nil
	local r = s.result
	local won = s.winner == "Crew"
	local traitor = s.me and s.me.traitor
	Look.text(page, "The Frostline Gazette", 44, INK, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(36, 22),
		Size = UDim2.new(1, -72, 0, 56),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	rule(82, 3)
	Look.text(
		page,
		"Morning edition",
		18,
		GREY,
		{ FontFace = Look.Italic, Position = UDim2.fromOffset(40, 88), Size = UDim2.fromOffset(300, 24) }
	)
	Look.text(page, "One ember", 18, GREY, {
		FontFace = Look.Italic,
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -40, 0, 88),
		Size = UDim2.fromOffset(300, 24),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	rule(116, 1)
	Look.text(page, if won then "Night train arrives safely" else "Mutiny on the night train", 58, INK, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(30, 122),
		Size = UDim2.new(1, -60, 0, 74),
		TextXAlignment = Enum.TextXAlignment.Center,
		TextScaled = false,
	})
	Look.text(page, s.endReason or "", 21, GREY, {
		FontFace = Look.Italic,
		Position = UDim2.fromOffset(60, 194),
		Size = UDim2.new(1, -120, 0, 50),
		TextWrapped = true,
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	-- the photograph: whoever it was, caught by the flash
	local photo = Look.frame(
		page,
		{ Position = UDim2.fromOffset(40, 256), Size = UDim2.fromOffset(400, 300), ClipsDescendants = true }
	)
	photo.BackgroundTransparency = 0
	photo.BackgroundColor3 = Color3.fromRGB(150, 138, 122)
	Look.fade(photo, Color3.fromRGB(255, 250, 235), Color3.fromRGB(120, 108, 100), 90)
	Look.line(photo, INK, 3)
	local villains, others = {}, {}
	for _, c in s.crew do
		table.insert(if c.traitor then villains else others, c)
	end
	local cast = if won and #others > 0 then others else villains
	if #cast == 0 then
		cast = s.crew
	end
	local k = math.min(3, #cast)
	for i = 1, k do
		local slot = Look.frame(photo, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, (i - (k + 1) / 2) * 116, 0, if i == 2 then 6 else 22),
			Size = UDim2.fromOffset(230, 290),
			ZIndex = if i == 2 then 3 else 2,
		})
		task.defer(function()
			local v = Hud.portrait(slot, cast[i], 2, (i - 2) * 16)
			if v then
				v.ImageColor3 = Color3.fromRGB(236, 218, 190)
			end
		end)
	end
	local names = {}
	for _, c in villains do
		table.insert(names, c.name)
	end
	Look.text(
		page,
		if #names > 0 then `The saboteur was {table.concat(names, " and ")}.` else "The crew, photographed at dawn.",
		18,
		GREY,
		{
			FontFace = Look.Italic,
			Position = UDim2.fromOffset(40, 560),
			Size = UDim2.fromOffset(400, 26),
			TextXAlignment = Enum.TextXAlignment.Center,
		}
	)
	local x = 470
	local mine = if traitor then not won else won
	Look.text(
		page,
		if mine then "Your side won" else "Your pay for the night",
		25,
		INK,
		{ FontFace = Look.Display, Position = UDim2.fromOffset(x, 250), Size = UDim2.fromOffset(400, 34) }
	)
	if r then
		local lines = { { "flame", r.embers, "embers" }, { "star", r.xp, "experience" } }
		if (r.bond or 0) > 0 then
			table.insert(lines, { "three-people", r.bond, "crew bond bonus" })
		end
		for i, l in lines do
			local y = 288 + (i - 1) * 48
			Look.icon(page, l[1] :: string, 30, P.Red, { Position = UDim2.fromOffset(x, y + 6) })
			local num = Look.text(
				page,
				"0",
				36,
				INK,
				{ FontFace = Look.Display, Position = UDim2.fromOffset(x + 42, y), Size = UDim2.fromOffset(110, 44) }
			)
			Look.text(
				page,
				l[3] :: string,
				20,
				GREY,
				{ Position = UDim2.fromOffset(x + 156, y + 8), Size = UDim2.fromOffset(230, 28) }
			)
			task.delay(0.35 + i * 0.25, function()
				Motion.count(num, 0, tonumber(l[2]) or 0, 0.7)
				Sfx.play("coin")
			end)
		end
		local y = 288 + #lines * 48 + 8
		if r.drop then
			local got = Look.plate(
				page,
				"ticketRed",
				{ Position = UDim2.fromOffset(x, y), Size = UDim2.fromOffset(390, 60), Rotation = -1.5 }
			)
			Look.icon(
				got,
				"gift-box",
				28,
				P.Cream,
				{ AnchorPoint = Vector2.new(0, 0.5), Position = UDim2.new(0, 24, 0.5, 0) }
			)
			Look.text(
				got,
				r.drop.name .. (if r.drop.mut then ` ({r.drop.mut})` else ""),
				21,
				P.Cream,
				{ FontFace = Look.Bold, Position = UDim2.fromOffset(64, 0), Size = UDim2.new(1, -84, 1, 0) }
			)
			got.Visible = false
			task.delay(1.4, function()
				if got.Parent then
					got.Visible = true
					Motion.pop(got, 1.2)
					Sfx.play("stamp")
				end
			end)
			y += 68
		end
		local track = Look.frame(page, { Position = UDim2.fromOffset(x, y + 6), Size = UDim2.fromOffset(390, 22) })
		track.BackgroundTransparency = 0
		track.BackgroundColor3 = Color3.fromRGB(196, 178, 146)
		Look.round(track, 6)
		Look.line(track, INK, 2)
		local fill = Look.frame(track, { Size = UDim2.fromScale(0, 1) })
		fill.BackgroundTransparency = 0
		fill.BackgroundColor3 = P.Red
		Look.round(fill, 6)
		task.delay(1, function()
			if fill.Parent then
				Motion.tween(fill, 1, { Size = UDim2.fromScale(math.clamp(r.progress or 0, 0.03, 1), 1) })
			end
		end)
		Look.text(
			page,
			"Next: " .. tostring(r.nextUnlock),
			19,
			INK,
			{ FontFace = Look.Bold, Position = UDim2.fromOffset(x, y + 32), Size = UDim2.fromOffset(390, 26) }
		)
	end
	Look.sign(
		page,
		"signRed",
		"Board the next train",
		"bell",
		P.Cream,
		{ Position = UDim2.fromOffset(x, 566), Size = UDim2.fromOffset(280, 68) },
		function()
			Bus.close("Gazette")
			Sfx.play("bell")
		end
	)
	clock = Look.text(
		page,
		"",
		20,
		GREY,
		{ FontFace = Look.Bold, Position = UDim2.fromOffset(x + 294, 566), Size = UDim2.fromOffset(120, 64) }
	)
end

function Gazette.init()
	Sheet.new({
		name = "Gazette",
		plate = "news",
		w = 920,
		h = 660,
		tilt = -9,
		sound = "page",
		build = build,
		refresh = draw,
	})
end
function Gazette.step()
	local s = Bus.snap
	if Bus.open == "Gazette" and clock and s and s.phaseLeft then
		(clock :: TextLabel).Text = "Leaves in " .. Look.clock(s.phaseLeft - Bus.age())
	end
end

return Gazette
