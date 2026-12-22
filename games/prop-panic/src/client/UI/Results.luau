--!strict
-- The last page of the round, in three beats: the photo (what really happened), the number, the next thing to be.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local Kit = script.Parent.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Sound = require(script.Parent.Parent.Sound)
local Felt = require(script.Parent.Felt)
local Names = require(script.Parent.Names)
local Photo = require(script.Parent.Photo)
local Toy = require(script.Parent.Toy)

local Results = {}
local V2, off, scl = Vector2.new, UDim2.fromOffset, UDim2.fromScale
local W, H = 1040, 560
local RX, RW = 508, 494 -- the right-hand page

Results.ready = nil :: ((kind: string?, hunter: boolean) -> ())?

local root: Frame
local card: Frame?
local open = false
local run = 0
local press: (() -> ())? = nil

function Results.isOpen(): boolean
	return open
end

-- The big button, from the keyboard.
function Results.go()
	if press then
		press()
	end
end

function Results.hide()
	if not open then
		return
	end
	open = false
	press = nil
	run += 1
	local c = card
	card = nil
	if c then
		local s = Motion.scaleOf(c)
		Motion.tween(s, 0.14, { Scale = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Motion.tween(c, 0.16, { Position = UDim2.new(0.5, 0, 1, 340) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.2, function()
			c:Destroy()
		end)
	end
end

local function metres(n: any): string
	return string.format("%.1f m", tonumber(n) or 0)
end

-- A rubber stamp slams onto the page.
local function stamp(parent: Instance, text: string, x: number, y: number)
	local w = 60 + #text * 17
	local f = Felt.box(parent, "Stamp", off(w, 54), off(x, y), V2(0, 0.5))
	f.ZIndex = 8
	f.Rotation = -8
	local st = Instance.new("UIStroke")
	st.Color = Felt.Berry
	st.Thickness = 4
	st.Parent = f
	local r = Instance.new("UICorner")
	r.CornerRadius = UDim.new(0, 12)
	r.Parent = f
	Felt.text(f, text, 30, Felt.Berry, { font = Felt.Display, size = scl(1, 1), z = 9 })
	local s = Motion.scaleOf(f)
	s.Scale = 2.4
	Motion.spring(s, { Scale = 1 }, 6, 0.55)
	Sfx.play("stamp")
end

-- Paints the page while the round is still on, so the last page opens the moment it ends.
local warmed = false
function Results.warm()
	if warmed then
		return
	end
	warmed = true
	task.spawn(function()
		local shop = Felt.box(root, "Warm", off(W, H))
		shop.Visible = false
		Felt.cloth(shop, W, H, Felt.Leaf, { radius = 34, shadow = 16 })
		Felt.cloth(shop, W, H, Felt.Plum, { radius = 34, shadow = 16 })
		Felt.cloth(
			shop,
			RW + 26,
			H - 40,
			Felt.Paper,
			{ radius = 18, look = "paper", stitch = false, shadow = 5, seed = 4 }
		)
		Felt.ribbon(shop, 470, 66, Felt.Coral)
		Felt.ribbon(shop, 470, 66, Felt.Violet)
		Felt.tab(shop, "", RW - 46, 104, Felt.Butter, Felt.Ink)
		task.wait(8)
		shop:Destroy()
	end)
end

function Results.show(d: any, state: any)
	Results.hide()
	open = true
	run += 1
	local mine = run
	local won = d.won == true
	local story: any = if type(d.story) == "table" then d.story else {}
	if won then
		Sound.win()
	else
		Sound.lose()
	end
	local hunter = d.role == "hunter"
	task.spawn(function()
		local c = Felt.box(root, "Results", off(W, H), scl(0.5, 0.52), V2(0.5, 0.5))
		c.Visible = false
		card = c
		-- the lid of the sewing box: felt, with a cream page on the right
		Felt.cloth(c, W, H, if won then Felt.Leaf else Felt.Plum, { radius = 34, shadow = 16 })
		local page = Felt.box(c, "Page", off(RW + 26, H - 40), off(RX - 8, 20))
		page.ZIndex = 2
		Felt.cloth(
			page,
			RW + 26,
			H - 40,
			Felt.Paper,
			{ radius = 18, look = "paper", stitch = false, shadow = 5, seed = 4 }
		)
		if run ~= mine then
			c:Destroy()
			return
		end

		-- beat one: the photo
		local caption: string
		if hunter then
			if story.name then
				caption = string.format(
					"%s was the %s. You walked right past %s.",
					story.name,
					string.lower(Names.toy(tostring(story.kind))),
					tostring(story.times)
				)
			else
				caption = "Nobody fooled you tonight."
			end
		elseif story.caught then
			caption = string.format("The moment before. %s", tostring(story.caught))
		else
			caption = tostring(story.caption or "He never came near you.")
		end
		local print = Photo.print(c, 430, story.shot, caption)
		print.frame.AnchorPoint = V2(0.5, 0.5)
		print.frame.Position = off(252, -420)
		print.frame.Rotation = 14
		print.frame.ZIndex = 5

		-- beat two: the number
		local title = if won
			then (if hunter then "Every toy boxed!" else "Safe until morning!")
			else (if hunter then "They slipped away" else "Boxed for the night")
		local ribbon = Felt.box(page, "Title", off(470, 66), off(25, 2))
		ribbon.ZIndex = 4
		Felt.ribbon(ribbon, 470, 66, if won then Felt.Coral else Felt.Violet)
		Felt.text(ribbon, title, 30, Felt.Cream, {
			font = Felt.Display,
			size = UDim2.new(1, -90, 1, -14),
			position = off(45, 3),
			outline = Felt.Night,
			thick = 2,
			fit = true,
			z = 6,
		})
		local function words(text: string, size: number, y: number, h: number, ink: Color3, hand: boolean?): TextLabel
			return Felt.text(page, text, size, ink, {
				font = if hand then Felt.Hand else Felt.Display,
				x = Enum.TextXAlignment.Left,
				position = off(36, y),
				size = off(RW - 46, h),
				fit = true,
				z = 4,
			})
		end
		local soft = Felt.Ink:Lerp(Felt.Paper, 0.14)
		local head, big, under
		local target = 0
		local fmt: (number) -> string
		if hunter then
			local toys = tonumber(story.toys) or 0
			target = tonumber(story.found) or 0
			head = "Toys you found"
			fmt = function(n)
				return string.format("%d of %d", math.round(n), toys)
			end
			local best = tonumber(story.best) or target
			under = if target >= toys and toys > 0
				then "The whole shelf. Can you do it again?"
				elseif best > target then string.format("Your best night: %d", best)
				else string.format("Next mark: %d", target + 1)
		elseif story.metres then
			target = tonumber(story.metres) or 0
			head = string.format("Closest shave as the %s", string.lower(Names.toy(tostring(story.kind))))
			fmt = metres
			local old = tonumber(story.old)
			if story.stamp == "best" and old then
				under = string.format("It was %s.", metres(old))
			elseif story.stamp == nil and old then
				under = string.format("Your best is %s.", metres(old))
			else
				under = "In the album it goes."
			end
			if story.mark then
				under ..= string.format(" Next mark: %s", metres(story.mark))
			end
		else
			head = "Closest shave"
			fmt = function()
				return if story.caught then "Not this time" else "None yet"
			end
			under = if story.caught
				then "Let him walk past once and it counts."
				else "Hide nearer to his path. The photo is worth it."
		end
		words(head, 31, 74, 38, soft, true)
		big = words(fmt(0), if story.metres or hunter then 76 else 46, 108, 80, Felt.Ink)
		local note = words(under, 30, 186, 38, soft, true)
		note.TextTransparency = 1

		-- beat three: the next thing to be
		local want = tostring(story.nextKind or "Teapot")
		local nice = string.lower(Names.toy(want))
		local go = Felt.tab(page, "", RW - 46, 104, Felt.Butter, Felt.Ink)
		go.button.Position = off(36, 238)
		go.button.ZIndex = 5
		local face = Felt.box(go.button, "Toy", off(104, 104), off(8, -6))
		face.ZIndex = 6
		Toy.show(face, want, { yaw = 20, pitch = 10, zoom = 1.1 })
		Felt.text(go.button, "Hide as the " .. nice, 31, Felt.Ink, {
			font = Felt.Display,
			x = Enum.TextXAlignment.Left,
			position = off(118, 14),
			size = off(RW - 46 - 184, 42),
			fit = true,
			z = 6,
		})
		local hint = Felt.text(
			go.button,
			if story.nextBeat then string.format("%s to beat", metres(story.nextBeat)) else "no photo of you as one yet",
			24,
			soft,
			{
				font = Felt.Hand,
				x = Enum.TextXAlignment.Left,
				position = off(118, 54),
				size = off(RW - 46 - 184, 36),
				fit = true,
				z = 6,
			}
		)
		local cap = Felt.cap(go.button, "E", 40)
		cap.Position = off(RW - 46 - 58, 32)
		cap.ZIndex = 7
		cap.Visible = not UserInputService.TouchEnabled
		local lantern: Felt.Tab? = nil
		local sent = false
		local function choose(asHunter: boolean)
			if sent or run ~= mine then
				return
			end
			sent = true
			press = nil
			Sound.unlock()
			if Results.ready then
				Results.ready(want, asHunter)
			end
			local lit = if asHunter then lantern else go
			if lit then
				lit.set(nil, Felt.Mint)
				Motion.pop(lit.button, 0.5)
			end
			if asHunter and lantern then
				lantern.set("The lantern is yours")
				go.button.Visible = false
			elseif lantern then
				lantern.button.Visible = false
			end
			local info = ReplicatedStorage:FindFirstChild("RoundInfo")
			while run == mine and open do
				local left = info and tonumber(info:GetAttribute("ReadyLeft")) or 0
				local text = if (left or 0) > 0
					then string.format("Waiting for %d more", left :: number)
					else "Here we go!"
				if asHunter then
					if lantern then
						lantern.set(text)
					end
				else
					hint.Text = text
				end
				task.wait(0.2)
			end
		end
		go.button.Activated:Connect(function()
			choose(false)
		end)
		if d.turn == true then
			lantern = Felt.tab(page, "Your turn on the stairs?", RW - 46, 62, Felt.Violet, Felt.Cream, function()
				choose(true)
			end, "magnifying-glass")
			lantern.button.Position = off(36, 352)
			lantern.button.ZIndex = 5
			Motion.scaleOf(lantern.button).Scale = 0
		end
		Motion.scaleOf(go.button).Scale = 0

		-- small print: what the night paid
		local roomy = lantern == nil
		local y = if roomy then 366 else 440
		local coin = Felt.coin(page, if roomy then 48 else 36)
		coin.Position = off(36, y)
		coin.ZIndex = 4
		local coins = Felt.text(page, "+0", if roomy then 40 else 28, Felt.Ink, {
			font = Felt.Display,
			x = Enum.TextXAlignment.Left,
			position = if roomy then off(94, y) else off(80, y + 1),
			size = if roomy then off(130, 48) else off(110, 34),
			z = 4,
		})
		local bonus: { string } = {}
		if d.lightsOut then
			table.insert(bonus, "lights out")
		end
		if (tonumber(d.friends) or 1) > 1 then
			table.insert(bonus, "friends")
		end
		if d.rareForm then
			table.insert(bonus, "rare cloth")
		end
		if #bonus > 0 and (tonumber(d.multiplier) or 1) > 1.01 then
			local m = string.gsub(string.format("%.2f", tonumber(d.multiplier) or 1), "%.?0+$", "")
			Felt.text(
				page,
				string.format("x%s for %s", m, table.concat(bonus, " and ")),
				if roomy then 28 else 22,
				Felt.Leaf,
				{
					font = Felt.Hand,
					x = Enum.TextXAlignment.Left,
					position = if roomy then off(224, y + 5) else off(176, y + 3),
					size = if roomy then off(260, 40) else off(300, 30),
					fit = true,
					z = 4,
				}
			)
		end
		local p = state and state.profile
		-- the server sends the level after this round's pay; the saved state may be a moment older
		local lv = d.level or (state and state.levelInfo)
		local level = tonumber(lv and lv.level) or (p and tonumber(p.level)) or 1
		local nextLevel, reward = Names.nextReward(level)
		local seam = Felt.seam(page, if roomy then RW - 46 else 150, 20, Felt.Honey, Felt.Faint)
		seam.frame.Position = off(36, if roomy then y + 62 else y + 48)
		seam.frame.ZIndex = 4
		if nextLevel and reward then
			Felt.text(page, string.format("Level %d brings: %s", nextLevel, reward), if roomy then 25 else 22, soft, {
				font = Felt.Hand,
				x = Enum.TextXAlignment.Left,
				position = if roomy then off(36, y + 90) else off(200, y + 42),
				size = if roomy then off(RW - 46, 32) else off(280, 30),
				fit = true,
				z = 4,
			})
		end
		local star = Icons.make(page, "star", 22, Felt.Coral)
		star.Position = off(4, y + 46)
		star.Visible = false

		if run ~= mine then
			c:Destroy()
			return
		end
		-- never show words without the page they are written on
		local t0 = os.clock()
		while not Felt.idle() and os.clock() - t0 < 2.6 do
			task.wait()
		end
		if run ~= mine then
			c:Destroy()
			return
		end
		-- a sliver at the bottom edge first: the whole card reaches the screen painted, or not at all
		c.Position = UDim2.new(0.5, 0, 1, H / 2 - 3)
		c.Visible = true
		task.wait(0.25)
		if run ~= mine then
			c:Destroy()
			return
		end
		c.Position = scl(0.5, 0.52)
		Sfx.play("page")
		local s = Motion.scaleOf(c)
		s.Scale = 0.5
		c.Rotation = -5
		Motion.spring(s, { Scale = 1 }, 3.4, 0.66)
		Motion.spring(c, { Rotation = 0 }, 3, 0.55)
		-- the button never waits for the show
		press = function()
			choose(false)
		end
		task.wait(0.3)
		Motion.spring(print.frame, { Position = off(252, H / 2 - 4), Rotation = -3.5 }, 2.6, 0.62)
		task.delay(0.34, function()
			Sfx.play("shutter")
		end)
		task.delay(0.6, Sfx.play, "develop", nil)
		task.spawn(print.reveal, 2)
		task.wait(0.35)
		Motion.spring(Motion.scaleOf(go.button), { Scale = 1 }, 4, 0.55)
		Sfx.play("pop")
		if lantern then
			task.wait(0.1)
			Motion.spring(Motion.scaleOf(lantern.button), { Scale = 1 }, 4, 0.55)
		end
		if UserInputService:GetLastInputType() == Enum.UserInputType.Gamepad1 then
			GuiService.SelectedObject = go.button
		end
		Motion.count(coins, 0, tonumber(d.coins) or 0, 0.8, function(n)
			return "+" .. Felt.commas(math.round(n))
		end)
		task.wait(1.0)
		if run ~= mine then
			return
		end
		if story.metres and not hunter then
			Motion.count(big, target + 3, target, 0.7, fmt)
		else
			Motion.count(big, 0, target, 0.5, fmt)
		end
		task.wait(0.75)
		if run ~= mine then
			return
		end
		Motion.pop(big, 0.6)
		Motion.tween(note, 0.25, { TextTransparency = 0 })
		if story.stamp then
			stamp(page, if story.stamp == "best" then "BEST" else "NEW", 296, 148)
		end
		seam.set(lv and math.clamp((lv.into or 0) / math.max(1, lv.need or 1), 0, 1) or 0)
	end)
end

function Results.mount()
	local gui = Screen.layer("Results", 24)
	root = Felt.box(gui, "Root", scl(1, 1))
	Screen.onLayout(function()
		local v = Screen.viewport()
		local k = math.min(Screen.scale() * 1.08, (v.X - 24) / W, (v.Y - 24) / H)
		local s = Motion.scaleOf(root)
		s.Scale = k
		root.Size = scl(1 / k, 1 / k)
	end)
end

return Results
