--!strict
-- The last page of the round: a paper spread that unfolds, shows who made it to morning, and pays out.
local Players = game:GetService("Players")

local Kit = script.Parent.Parent.Kit
local Icons = require(Kit.Icons)
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Sound = require(script.Parent.Parent.Sound)
local Felt = require(script.Parent.Felt)
local Names = require(script.Parent.Names)
local Toy = require(script.Parent.Toy)

local Results = {}
local V2, off, scl = Vector2.new, UDim2.fromOffset, UDim2.fromScale
local W, H = 880, 452

local root: Frame
local card: Frame?
local open = false
local run = 0

function Results.isOpen(): boolean
	return open
end

function Results.hide()
	if not open then
		return
	end
	open = false
	run += 1
	local c = card
	card = nil
	if c then
		local s = Motion.scaleOf(c)
		Motion.tween(s, 0.14, { Scale = 0.8 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		Motion.tween(c, 0.16, { Position = UDim2.new(0.5, 0, 1, 300) }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
		task.delay(0.2, function()
			c:Destroy()
		end)
	end
end

function Results.show(d: any, state: any)
	Results.hide()
	open = true
	run += 1
	local mine = run
	local won = d.won == true
	if won then
		Sound.win()
	else
		Sound.lose()
	end
	task.spawn(function()
		local c = Felt.box(root, "Results", off(W, H), scl(0.5, 0.53), V2(0.5, 0.5))
		c.Visible = false
		card = c
		-- felt cover with a cream page on top
		Felt.cloth(c, W, H, if won then Felt.Leaf else Felt.Plum, { radius = 34, shadow = 16 })
		local page = Felt.box(c, "Page", off(W - 44, H - 44), off(22, 22))
		page.ZIndex = 2
		Felt.cloth(
			page,
			W - 44,
			H - 44,
			Felt.Paper,
			{ radius = 18, look = "paper", stitch = false, shadow = 5, seed = 4 }
		)
		if run ~= mine then
			c:Destroy()
			return
		end
		-- left: the hero of the round on a round felt stage
		local stage = Felt.box(page, "Stage", off(280, 280), off(30, 64))
		stage.ZIndex = 3
		Felt.cloth(stage, 280, 280, if won then Felt.Mint else Felt.Lavender, { radius = 140, shadow = 6 })
		local me = Players.LocalPlayer
		local kind = "Teapot"
		local info = game:GetService("ReplicatedStorage"):FindFirstChild("ActorInfo")
		local a = info and info:FindFirstChild("P" .. me.UserId)
		local k = a and a:GetAttribute("Kind")
		if type(k) == "string" and k ~= "" then
			kind = k
		end
		local view = Toy.show(stage, kind, { yaw = 24, pitch = 10, spin = if won then 40 else 0, eyes = true })
		if view then
			view.Size = scl(1.06, 1.06)
			view.Position = scl(0.5, 0.47)
			view.AnchorPoint = V2(0.5, 0.5)
			view.ZIndex = 5
		end
		local ribbon = Felt.box(page, "Title", off(470, 70), off(330, 6))
		ribbon.ZIndex = 4
		Felt.ribbon(ribbon, 470, 70, if won then Felt.Coral else Felt.Violet)
		local hunter = d.role == "hunter"
		local title = if won
			then (if hunter then "Every toy boxed!" else "Safe until morning!")
			else (if hunter then "They slipped away" else "Boxed up for the night")
		Felt.text(ribbon, title, 32, Felt.Cream, {
			font = Felt.Display,
			size = UDim2.new(1, -90, 1, -14),
			position = off(45, 3),
			outline = Felt.Night,
			thick = 2,
			fit = true,
			z = 6,
		})
		-- right: pay
		local function row(
			x: number,
			y: number,
			label: string,
			picture: (Instance) -> GuiObject,
			ink: Color3
		): TextLabel
			local pic = picture(page)
			pic.Position = off(x, y)
			pic.ZIndex = 4
			Felt.text(page, label, 22, Felt.Faint, {
				font = Felt.Hand,
				x = Enum.TextXAlignment.Left,
				position = off(x + 58, y - 4),
				size = off(120, 24),
				z = 4,
			})
			local n = Felt.text(page, "0", 44, ink, {
				font = Felt.Display,
				x = Enum.TextXAlignment.Left,
				position = off(x + 56, y + 14),
				size = off(170, 44),
				z = 4,
			})
			return n
		end
		local coins = row(352, 92, "Coins", function(p)
			return Felt.coin(p, 48)
		end, Felt.Ink)
		local xp = row(580, 92, "Experience", function(p)
			return Icons.make(p, "star", 44, Felt.Coral)
		end, Felt.Ink)
		if (tonumber(d.multiplier) or 1) > 1 then
			local tag = Felt.tab(
				page,
				string.format("x%d lights out", math.round(tonumber(d.multiplier) or 1)),
				150,
				34,
				Felt.Butter,
				Felt.Ink
			)
			tag.button.Position = off(352, 156)
			tag.button.ZIndex = 4
		end
		-- progress to the next surprise
		local p = state and state.profile
		local lv = state and state.levelInfo
		local level = p and tonumber(p.level) or 1
		local nextLevel, reward = Names.nextReward(level)
		Felt.text(page, string.format("Level %d", level), 26, Felt.Ink, {
			font = Felt.Display,
			x = Enum.TextXAlignment.Left,
			position = off(352, 196),
			size = off(130, 30),
			z = 4,
		})
		if nextLevel and reward then
			Felt.text(page, string.format("%s at level %d", reward, nextLevel), 22, Felt.Leaf, {
				font = Felt.Hand,
				x = Enum.TextXAlignment.Right,
				position = off(480, 198),
				size = off(320, 28),
				z = 4,
			})
		end
		local seam = Felt.seam(page, 448, 24, Felt.Honey, Felt.Faint)
		seam.frame.Position = off(352, 232)
		seam.frame.ZIndex = 4
		-- everyone in the house tonight
		local crew = if type(d.summary) == "table" then d.summary else {}
		local spots: { Frame } = {}
		for i, s in crew do
			if i > 5 then
				break
			end
			local f = Felt.box(page, "Crew", off(86, 100), off(352 + (i - 1) * 91, 278))
			f.ZIndex = 4
			local bg = Felt.cloth(f, 78, 66, if s.won then Felt.Mint else Felt.Lavender, { radius = 18, shadow = 3 })
			bg.Position = off(4, 0)
			local icon = Icons.make(
				f,
				if s.role == "hunter" then "magnifying-glass" elseif s.won then "face-winking" else "gift-box",
				32,
				Felt.Ink
			)
			icon.AnchorPoint = V2(0.5, 0.5)
			icon.Position = off(43, 32)
			icon.ZIndex = 5
			Felt.text(f, (string.gsub(tostring(s.name or ""), " %(bot%)$", "")), 20, Felt.Ink, {
				font = Felt.Hand,
				size = off(86, 26),
				position = off(0, 70),
				fit = true,
				z = 5,
			})
			Motion.scaleOf(f).Scale = 0
			table.insert(spots, f)
		end
		if run ~= mine then
			c:Destroy()
			return
		end
		c.Visible = true
		Sfx.play("page")
		local s = Motion.scaleOf(c)
		s.Scale = 0.4
		c.Rotation = -7
		Motion.spring(s, { Scale = 1 }, 3.4, 0.62)
		Motion.spring(c, { Rotation = 0 }, 3, 0.5)
		task.wait(0.35)
		local fmt = function(n: number): string
			return "+" .. Felt.commas(math.round(n))
		end
		Motion.count(coins, 0, tonumber(d.coins) or 0, 0.8, fmt)
		Sfx.play("coin")
		task.wait(0.45)
		Motion.count(xp, 0, tonumber(d.xp) or 0, 0.8, fmt)
		Motion.pop(coins, 0.6)
		seam.set(lv and math.clamp((lv.into or 0) / math.max(1, lv.need or 1), 0, 1) or 0)
		task.wait(0.4)
		Motion.pop(xp, 0.6)
		Motion.stagger(spots, 0.07, function(f, _)
			Motion.spring(Motion.scaleOf(f), { Scale = 1 }, 5, 0.5)
			Sfx.play("letter")
		end)
	end)
end

function Results.mount()
	local gui = Screen.layer("Results", 24)
	root = Felt.box(gui, "Root", scl(1, 1))
	Screen.onLayout(function()
		local v = Screen.viewport()
		local k = math.min(Screen.scale(), (v.X - 24) / W, (v.Y - 24) / H)
		local s = Motion.scaleOf(root)
		s.Scale = k
		root.Size = scl(1 / k, 1 / k)
	end)
end

return Results
