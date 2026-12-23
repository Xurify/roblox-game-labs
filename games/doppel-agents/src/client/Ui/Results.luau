--!strict
-- The morning paper: who has the case, how long you fooled them, and the rival to take it back from.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)
local Looks = require(ReplicatedStorage.Shared.Sim.Looks)
local Client = script.Parent.Parent
local Kit = Client.Kit
local Cast = require(Client.Cast)
local Stage = require(Kit.Stage)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local P = require(script.Parent.Parent.Palette)
local Cut = require(script.Parent.Cut)
local Title = require(script.Parent.Title)

local Results = {}
local CENTER = Enum.TextXAlignment.Center
local RIGHT = Enum.TextXAlignment.Right
local gui: ScreenGui? = nil
local button: Cut.Button? = nil
local pressed = false
local send: () -> () = function() end

local function slashes(parent: Instance?): ImageLabel
	return Cut.picture(parent, "resultSlash", 400, 225, {
		{ poly = { 0, 150, 160, 128, 400, 40, 400, 225, 0, 225 }, color = P.ink },
		{ poly = { 230, 0, 330, 0, 180, 225, 30, 225 }, color = P.ochre, alpha = 0.9 },
	}, 1)
end

local function newsprint(parent: Instance?): ImageLabel
	return Cut.scrap(parent, { w = 1120, h = 780, color = P.ivory, seed = 90, jag = 9, cuts = 3, shadow = 10, res = 1 })
end

local function frontPage(parent: Instance?, won: boolean): ImageLabel
	return Cut.picture(
		parent,
		if won then "photoWon" else "photoLost",
		400,
		400,
		(function(): { Cut.Layer }
			local layers: { Cut.Layer } = {
				{ poly = { 4, 6, 392, 2, 396, 390, 2, 394 }, color = if won then P.teal else P.night, shadow = 5 },
				{ poly = { 200, 396, 250, 2, 392, 2, 396, 390 }, color = if won then P.ochre else P.burgundy },
				{ poly = { 4, 330, 396, 300, 396, 390, 2, 394 }, color = P.ink },
			}
			for i, poly in Title.spy() do
				local moved = {}
				for k = 1, #poly, 2 do
					table.insert(moved, poly[k] * 0.62 + (if won then 206 else 60))
					table.insert(moved, poly[k + 1] * 0.62 + 12)
				end
				table.insert(
					layers,
					{ poly = moved, color = if won then P.ivory else P.ink, shadow = if i == 1 then 4 else 3 }
				)
			end
			return layers
		end)(),
		1
	)
end

-- Printed ahead of time, so the page never slides in blank.
function Results.warm()
	slashes(nil):Destroy()
	newsprint(nil):Destroy()
	frontPage(nil, true):Destroy()
	frontPage(nil, false):Destroy()
end

function Results.close()
	local g = gui
	if not g then
		return
	end
	gui = nil
	Sfx.play("paperAway")
	local sheet = g:FindFirstChild("Sheet") :: Frame?
	if sheet then
		Motion.tween(sheet, 0.2, { Position = UDim2.fromScale(0.5, -0.7), Rotation = 8 })
	end
	local back = g:FindFirstChild("Back") :: Frame?
	if back then
		Motion.tween(back, 0.2, { BackgroundTransparency = 1 })
	end
	task.delay(0.22, function()
		g:Destroy()
	end)
end

function Results.open(): boolean
	return gui ~= nil
end

function Results.show(r: any, onNext: () -> ())
	if gui then
		(gui :: ScreenGui):Destroy()
	end
	local g = Screen.layer("Results", 70, true)
	gui = g
	local won = r.won == true
	local back = Instance.new("Frame")
	back.Name = "Back"
	back.BorderSizePixel = 0
	back.Size = UDim2.fromScale(1, 1)
	back.BackgroundColor3 = if won then P.teal else P.burgundy
	back.BackgroundTransparency = 1
	back.Active = true
	back.Parent = g
	Motion.tween(back, 0.25, { BackgroundTransparency = 0 })
	local slash = slashes(back)
	slash.Size = UDim2.fromScale(1, 1)

	local sheet = Cut.box(g, 1120, 780)
	sheet.Name = "Sheet"
	sheet.AnchorPoint = Vector2.new(0.5, 0.5)
	sheet.Position = UDim2.fromScale(0.5, 1.6)
	sheet.Rotation = -24
	Screen.autoScale(sheet, 0.52)
	Motion.spring(sheet, { Position = UDim2.fromScale(0.5, 0.5), Rotation = -1.5 }, 2.6, 0.72)
	Sfx.play("paper")
	local paper = newsprint(sheet)
	local rival = r.rival
	Cut.head(paper, "THE MIDNIGHT GAZETTE", 32, P.ink, { x = 40, y = 14, w = 1040, h = 44, align = CENTER })
	Cut.typed(paper, "Late edition", 20, P.ink, { x = 48, y = 20, w = 300, h = 34 })
	local doors = Cut.typed(paper, "", 20, P.ink, { x = 772, y = 20, w = 300, h = 34, align = RIGHT })
	local rule = Instance.new("Frame")
	rule.BorderSizePixel = 0
	rule.BackgroundColor3 = P.ink
	rule.Size = UDim2.fromOffset(1030, 4)
	rule.Position = UDim2.fromOffset(44, 62)
	rule.Parent = paper
	-- The truth: who has the case, by name.
	local thief = if r.winner and r.winner ~= "None" then string.upper(tostring(r.winner)) else nil
	Cut.head(
		paper,
		if won
			then "YOU WALKED OUT WITH THE CASE"
			elseif thief then thief .. " WALKED OUT WITH THE CASE"
			else "THE CASE NEVER LEFT THE VAULT",
		76,
		if won then P.burgundy else P.ink,
		{ x = 40, y = 70, w = 1040, h = 92, align = CENTER }
	)

	-- Left: the open file on your rival.
	if rival then
		local file = Cut.scrap(paper, { w = 520, h = 374, color = P.manila, seed = 22, jag = 5, shadow = 7 })
		file.Position = UDim2.fromOffset(44, 176)
		file.Rotation = -1.5
		local photo = Cut.scrap(file, { w = 176, h = 216, color = P.ivory, seed = 23, jag = 4, shadow = 5 })
		photo.Position = UDim2.fromOffset(22, 20)
		photo.Rotation = -3
		local plate = Cut.box(photo, 150, 184, 11, 12)
		plate.BackgroundTransparency = 0
		plate.BorderSizePixel = 0
		plate.ClipsDescendants = true
		local look = Looks.decode(rival.look)
		-- The backdrop never matches the coat.
		local cool = look ~= nil and look.top[2] > look.top[1] and look.top[3] > look.top[1]
		plate.BackgroundColor3 = if cool then P.ochre else P.teal
		if look then
			local model = Cast.portrait(look)
			-- A glass held low would only leave its rim at the edge of the photograph.
			local at, tall = model:GetBoundingBox()
			for _, d in model:GetDescendants() do
				if
					d:IsA("BasePart")
					and string.find(string.lower(d.Name), "flute")
					and d.Position.Y < at.Position.Y + tall.Y / 2 - 2.6
				then
					d:Destroy()
				end
			end
			local view = Stage.show(plate, model, { yaw = 194, pitch = 2, zoom = 1 })
			view.LightDirection = Vector3.new(0.7, -0.8, 0.9)
			-- Head and shoulders: the camera moves in, because a tilted page cannot clip.
			local middle, size = model:GetBoundingBox()
			if view.CurrentCamera then
				view.CurrentCamera.CFrame = CFrame.new(middle.Position + Vector3.new(0, size.Y / 2 - 1.15, 0))
					* CFrame.Angles(0, math.rad(196), 0)
					* CFrame.Angles(-0.04, 0, 0)
					* CFrame.new(0, 0, 10)
			end
			model:Destroy()
		end
		Cut.typed(file, "Your open file", 20, P.ink, { x = 224, y = 16, w = 280, h = 28 })
		Cut.head(file, string.upper(rival.name), 62, P.burgundy, { x = 222, y = 40, w = 290, h = 74 })
		-- The running score, counted up to tonight.
		local score: { { any } } = { { "You", rival.you, P.teal }, { rival.name, rival.them, P.red } }
		if rival.you + rival.them == 0 then
			score = {}
			local box = Cut.scrap(file, { w = 278, h = 100, color = P.teal, seed = 31, jag = 6, cuts = 1, shadow = 4 })
			box.Position = UDim2.fromOffset(222, 130)
			box.Rotation = -1
			Cut.head(box, "NO SCORE YET", 40, P.ivory, { x = 0, y = 8, w = 272, h = 50, align = CENTER })
			Cut.typed(box, "The first vault counts", 20, P.ivory, { x = 0, y = 58, w = 272, h = 28, align = CENTER })
		end
		for i, side in score do
			local box = Cut.scrap(
				file,
				{ w = 134, h = 112, color = side[3] :: Color3, seed = 30 + i, jag = 6, cuts = 1, shadow = 4 }
			)
			box.Position = UDim2.fromOffset(222 + (i - 1) * 144, 124)
			box.Rotation = if i == 1 then -2 else 2
			local n = Cut.head(box, "0", 66, P.ivory, { x = 0, y = 0, w = 128, h = 74, align = CENTER })
			Cut.typed(box, side[1] :: string, 20, P.ivory, { x = 0, y = 72, w = 128, h = 28, align = CENTER })
			local value = side[2] :: number
			local scored = (i == 1 and rival.how == "won")
				or (i == 2 and (rival.how == "thief" or rival.how == "downed"))
			n.Text = tostring(if scored then value - 1 else value)
			if scored then
				task.delay(0.75, function()
					if n.Parent then
						n.Text = tostring(value)
						Motion.pop(box, 0.3)
						Sfx.play("stamp")
					end
				end)
			end
		end
		for i, line in rival.habits do
			local y = 246 + (i - 1) * 38
			if i <= rival.known then
				Cut.icon(file, "eye", 24, P.burgundy, 26, y + 5)
				Cut.typed(file, line, 21, P.ink, { x = 62, y = y, w = 446, h = 36 })
			else
				-- Not learned yet: blacked out until you meet again.
				local bar = Cut.picture(file, "redacted" .. i, 440, 30, {
					{ poly = Cut.outline(2, 3, 300 + i * 40, 22, 90 + i, 3, 0), color = P.ink },
				})
				bar.Position = UDim2.fromOffset(62, y + 4)
				Cut.icon(file, "lock-closed", 22, P.ink, 27, y + 6)
			end
		end
	else
		local photo = frontPage(paper, won)
		photo.Position = UDim2.fromOffset(92, 184)
	end

	-- Right: the number. How long you stood next to an enemy and nobody knew.
	local x = 604
	Cut.head(paper, "LONGEST COVER", 40, P.ink, { x = x, y = 178, w = 460, h = 52 })
	Cut.typed(paper, "beside your rivals, never noticed", 21, P.ink, { x = x, y = 226, w = 470, h = 30 })
	local cover = tonumber(r.cover) or 0
	local best = tonumber(r.best) or cover
	local mark = math.max(1, tonumber(r.mark) or 10)
	-- Type stops growing at 100 px, so the page magnifies it.
	local big = Cut.box(paper, 250, 100, x - 4, 254)
	local lens = Instance.new("UIScale")
	lens.Scale = 1.85
	lens.Parent = big
	local number =
		Cut.head(big, Cut.clock(0), 100, if r.newBest then P.burgundy else P.ink, { x = 0, y = 0, w = 250, h = 96 })
	local rail = Cut.picture(paper, "coverBar", 460, 36, {
		{ poly = { 2, 3, 452, 1, 455, 29, 4, 31 }, color = P.ink, shadow = 3 },
	})
	rail.Position = UDim2.fromOffset(x, 440)
	-- A tilted page cannot clip, so the strip itself grows.
	local strip = Cut.picture(paper, "coverFill", 460, 36, {
		{ poly = { 2, 7, 456, 5, 458, 25, 4, 27 }, color = P.ochre },
	})
	strip.Size = UDim2.fromOffset(0, 36)
	strip.Position = rail.Position + UDim2.fromOffset(4, 0)
	Cut.typed(
		paper,
		if r.first then "Your first night" elseif r.newBest then "New best" else "Your best " .. Cut.clock(best),
		22,
		P.ink,
		{ x = x, y = 482, w = 240, h = 32 }
	)
	Cut.typed(
		paper,
		"Next mark " .. Cut.clock(mark),
		22,
		P.burgundy,
		{ x = x + 210, y = 482, w = 246, h = 32, align = RIGHT }
	)
	task.delay(0.55, function()
		if not number.Parent then
			return
		end
		Motion.count(number, 0, cover, 0.7, Cut.clock)
		Motion.tween(strip, 0.8, { Size = UDim2.fromOffset(8 + 440 * math.clamp(cover / mark, 0, 1), 36) })
		for _ = 1, 7 do
			Sfx.play("tick")
			task.wait(0.09)
		end
		task.wait(0.15)
		if number.Parent and r.newBest and not r.first then
			local s = Cut.stamp(paper, "NEW BEST", 44, P.red, 220, -12)
			s.Position = UDim2.fromOffset(x + 270, 330)
			Cut.slam(s, 3)
			Sfx.play("best")
			Motion.shake(0.3)
		end
	end)

	-- The next thing, by name.
	local name = if rival then string.upper(rival.name) else nil
	local text = if not name
		then "NEXT JOB"
		elseif rival.how == "won" then "BEAT " .. name .. " AGAIN"
		elseif rival.how == "nobody" then "BEAT " .. name .. " TO THE VAULT"
		else "TAKE IT BACK FROM " .. name
	local nextButton = Cut.button(paper, {
		text = text,
		w = if r.drive then 684 else 1032,
		h = 112,
		size = 56,
		color = P.burgundy,
		ink = P.ivory,
		seed = 33,
		key = if Cut.touch() then nil else "E",
		onClick = function()
			Results.press()
		end,
	})
	nextButton.gui.Name = "Next"
	nextButton.gui.Position = UDim2.fromOffset(if r.drive then 392 else 44, 560)
	local bs = Motion.scaleOf(nextButton.gui)
	bs.Scale = 0
	task.delay(0.9, function()
		if nextButton.gui.Parent then
			Motion.spring(bs, { Scale = 1 }, 4, 0.55)
		end
	end)
	button = nextButton
	pressed = false
	send = onNext

	-- Everything else, small.
	local night = r.night or {}
	local small = {
		{ "circle-dollar-sign", "+" .. tostring(r.cred or 0), "cred" },
		{ "star", "+" .. tostring(r.xp or 0), "xp" },
		{ "document", tostring(night.pages or 0), "secrets" },
		{ "bow-tie", tostring(night.looks or 0), "looks" },
		{ "eye-slash", tostring(night.vanishes or 0), "vanishes" },
	}
	for i, e in small do
		local at = 52 + (i - 1) * 134
		Cut.icon(paper, e[1], 26, P.burgundy, at, 690)
		Cut.head(paper, e[2], 28, P.ink, { x = at + 34, y = 682, w = 96, h = 38 })
		Cut.typed(paper, e[3], 18, P.ink, { x = at + 34, y = 716, w = 100, h = 26 })
	end
	local nextUp = r.nextUnlock
	Cut.head(paper, "RANK " .. tostring(r.rank or 1), 28, P.ink, { x = 740, y = 682, w = 120, h = 38 })
	Cut.typed(
		paper,
		if nextUp then "Next: " .. tostring(nextUp.name) else "",
		18,
		P.ink,
		{ x = 740, y = 716, w = 330, h = 26 }
	)
	local bar = Cut.picture(paper, "rankBar", 210, 22, {
		{ poly = { 2, 3, 204, 1, 206, 18, 4, 19 }, color = P.ink, shadow = 2 },
	})
	bar.Position = UDim2.fromOffset(858, 692)
	local hold = Cut.picture(paper, "rankFill", 210, 22, {
		{ poly = { 2, 5, 205, 4, 206, 15, 4, 16 }, color = P.ochre },
	})
	hold.Size = UDim2.fromOffset(8 + 196 * math.clamp(r.progress or 0, 0, 1), 22)
	hold.Position = bar.Position + UDim2.fromOffset(3, 0)
	if r.drive then
		local reel = Cut.scrap(paper, { w = 320, h = 56, color = P.manila, seed = 9, jag = 6, shadow = 4 })
		reel.Position = UDim2.fromOffset(50, 590)
		reel.Rotation = -2
		Cut.icon(reel, "floppy-disk", 28, P.burgundy, 16, 12)
		Cut.typed(reel, "New reel in the decoder", 20, P.ink, { x = 54, w = 262, h = 50 })
	end
	task.spawn(function()
		-- The clock started when the heist ended, a moment before this page came in.
		local ends = (tonumber(r.at) or os.clock()) + Config.Heist.IntermissionSeconds
		while g.Parent and gui == g do
			doors.Text = if pressed then "" else "Doors open in " .. math.max(0, math.ceil(ends - os.clock()))
			task.wait(0.25)
		end
	end)
end

-- The big button, from a click, a key or a gamepad.
function Results.press()
	local b = button
	if not gui or pressed or not b then
		return
	end
	pressed = true
	Sfx.play("stamp")
	b.set("DOORS OPENING", nil)
	Motion.pop(b.gui, 0.15)
	send()
end

-- Other players are still reading.
function Results.waiting(left: number)
	if button and pressed and gui then
		button.set(
			if left <= 0
				then "DOORS OPENING"
				elseif left == 1 then "WAITING FOR 1 MORE"
				else "WAITING FOR " .. left .. " MORE",
			nil
		)
	end
end

return Results
