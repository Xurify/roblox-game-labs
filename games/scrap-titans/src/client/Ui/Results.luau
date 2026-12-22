--!strict
-- After the fight: the back of the box. A stamp, what you earned counting up, what is nearly yours,
-- and one big way back in.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local UserInputService = game:GetService("UserInputService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Config = require(ReplicatedStorage.Shared.Config)
local Doll = require(script.Parent.Doll)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Results = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center
local gui: ScreenGui? = nil

-- The machine you just fought in, kept because the server has already packed it away.
local lastBlocks: { any } = {}
local lastScheme: any = nil
function Results.remember(id: number?)
	local r = Rig.get(id)
	if r and #r.blocks > 0 then
		lastBlocks, lastScheme = r.blocks, r.scheme
	end
end

function Results.isOpen(): boolean
	return gui ~= nil
end

function Results.hide()
	local g = gui
	if g then
		gui = nil
		g:Destroy()
	end
end

function Results.show(p: { [string]: any }, send: (string, { [string]: any }?) -> ())
	Results.hide()
	local g = Screen.layer("Results", 32, true)
	gui = g
	local won = p.won == true
	local shade = Box.frame(g, {}, if won then rgb(60, 20, 20) else rgb(18, 22, 44))
	shade.BackgroundTransparency = 1
	Motion.tween(shade, 0.35, { BackgroundTransparency = 0.42 })
	local sheet = Box.sheet(g)
	local card = Box.frame(
		sheet,
		{ pos = UDim2.fromOffset(740, 392), size = UDim2.fromOffset(1290, 640), anchor = Vector2.new(0.5, 0.5) }
	)
	Box.panel(card, "card", { size = UDim2.new(1, 8, 1, 10) })
	local field = rgb(250, 226, 170)
	local art = Box.frame(card, { pos = UDim2.fromOffset(20, 20), size = UDim2.fromOffset(520, 600) }, field)
	art.ClipsDescendants = true
	Box.outline(art, 4)
	Box.bands(
		art,
		{},
		118,
		if won
			then { { Art.RedDeep, 0.2 }, { Art.Red, 0.5 }, { Art.Yellow, 0.57 }, { Art.White, 0.61 }, { field, 1 } }
			else {
				{ Art.BlueDeep, 0.25 },
				{ rgb(52, 70, 120), 0.55 },
				{ rgb(150, 160, 186), 0.6 },
				{ rgb(206, 206, 206), 1 },
			}
	)
	if lastScheme then
		local v = Doll.portrait(card, lastBlocks, lastScheme, {
			yaw = 210,
			pitch = 2,
			zoom = 1.05,
			pose = 0.5,
			pos = UDim2.fromOffset(-30, 40),
			size = UDim2.fromOffset(620, 600),
			z = 4,
		})
		v.ImageColor3 = if won then Color3.new(1, 1, 1) else rgb(190, 190, 210)
	end
	-- the stamp
	local word = if p.kind == "raid"
		then (if won then "TITAN DOWN" else "IT GOT AWAY")
		elseif p.scoreBlue == p.scoreRed then "DEAD HEAT"
		elseif won then "VICTORY"
		else "SCRAPPED"
	local stamp = Box.frame(card, {
		pos = UDim2.fromOffset(920, 66),
		size = UDim2.fromOffset(700, 150),
		anchor = Vector2.new(0.5, 0.5),
		z = 8,
		rot = -4,
	})
	Box.panel(stamp, if won then "tag-red" else "tag-blue", {})
	Box.title(
		stamp,
		{ text = word, px = if #word > 8 then 84 else 112, color = if won then Art.Yellow else Art.White, x = C, z = 9 }
	)
	stamp.Visible = false
	task.delay(0.28, function()
		if gui == g then
			stamp.Visible = true
			local s = Motion.scaleOf(stamp)
			s.Scale = 2.4
			Motion.tween(s, 0.13, { Scale = 1 }, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			Sfx.play("stamp")
			task.delay(0.13, function()
				Motion.pop(card, -0.06)
				Sfx.play(if won then "reward" else "thud")
			end)
		end
	end)
	local x0 = 580
	local line = if p.kind == "raid"
		then `{math.floor(tonumber(p.damagePct) or 0)}% of the damage was yours`
		else `{if p.myTeam == 2 then p.scoreRed else p.scoreBlue}  to  {if p.myTeam == 2
			then p.scoreBlue
			else p.scoreRed}     {p.kills or 0} {if p.kills == 1 then "wreck" else "wrecks"} by you`
	Box.text(card, {
		text = line,
		px = 26,
		font = Art.Display,
		x = C,
		pos = UDim2.fromOffset(x0, 146),
		size = UDim2.fromOffset(680, 40),
		z = 5,
	})
	-- earnings
	local rows = {
		{ "gear", "SCRAP", tonumber(p.scrap) or 0, Art.Orange },
		{ "lightning-bolt", "XP", tonumber(p.xp) or 0, Art.Cyan },
		{ "circle-star", "COINS", tonumber(p.coins) or 0, Art.Yellow },
	}
	for i, r in rows do
		local cell = Box.panel(
			card,
			"well",
			{ pos = UDim2.fromOffset(x0 + (i - 1) * 228, 198), size = UDim2.fromOffset(216, 108), z = 5 }
		)
		local ic = Icons.make(cell, r[1] :: string, 44, r[4] :: Color3, true)
		ic.AnchorPoint = Vector2.new(0.5, 0.5)
		ic.Position = UDim2.new(0, 42, 0.5, 0)
		ic.ZIndex = 6
		Box.outline(ic, 3)
		local n = Box.text(cell, {
			text = "0",
			px = 46,
			font = Art.Display,
			pos = UDim2.fromOffset(78, 12),
			size = UDim2.new(1, -84, 0, 54),
			z = 6,
		})
		Box.text(cell, {
			text = r[2] :: string,
			px = 18,
			color = rgb(110, 90, 70),
			pos = UDim2.fromOffset(80, 66),
			size = UDim2.new(1, -90, 0, 26),
			z = 6,
		})
		task.delay(0.5 + i * 0.22, function()
			if gui == g then
				Motion.count(n, 0, r[3] :: number, 0.55, function(v: number): string
					return "+" .. Box.comma(math.floor(v + 0.5))
				end)
				Motion.pop(cell, 0.25)
				Sfx.play("coin")
			end
		end)
	end
	local extra: { string } = {}
	if p.firstWin then
		table.insert(extra, "FIRST WIN x2")
	end
	if p.storm then
		table.insert(extra, "STORM BONUS")
	end
	if (tonumber(p.coopBonus) or 0) > 0 then
		table.insert(extra, "CREW BONUS")
	end
	if p.rampage then
		table.insert(extra, "RAMPAGE BONUS")
	end
	for i, e in extra do
		local tag = Box.panel(
			card,
			"tag-red",
			{ pos = UDim2.fromOffset(x0 + 4 + (i - 1) * 200, 296), size = UDim2.fromOffset(192, 38), z = 7, rot = -2 }
		)
		Box.text(tag, { text = e, px = 18, font = Art.Display, color = Art.White, x = C, z = 8 })
	end
	-- what came off the field, or what just opened
	local y = 346
	local unlocks = p.unlocks :: { string }?
	local first = unlocks and unlocks[1]
	local drop = p.drop :: { [string]: any }?
	local prize = Box.panel(
		card,
		if first then "yellowcard" else "well",
		{ pos = UDim2.fromOffset(x0, y), size = UDim2.fromOffset(672, 126), z = 5 }
	)
	if first then
		local rank = tonumber(string.match(first, "Rank (%d+)")) or 0
		local id: string? = nil
		for _, u in Config.Unlocks do
			if u.rank == rank and u.blocks and u.blocks[1] then
				id = u.blocks[1]
			end
		end
		if id then
			Doll.part(prize, id, { pos = UDim2.fromOffset(6, -14), size = UDim2.fromOffset(150, 150), z = 7 })
		end
		Box.text(prize, {
			text = `RANK {rank}. NEW PART`,
			px = 20,
			pos = UDim2.fromOffset(164, 16),
			size = UDim2.new(1, -180, 0, 28),
			z = 6,
		})
		Box.text(prize, {
			text = (string.gsub(first, "^Rank %d+: ", "")),
			px = 32,
			font = Art.Display,
			fit = true,
			wrap = true,
			pos = UDim2.fromOffset(164, 44),
			size = UDim2.new(1, -184, 0, 66),
			z = 6,
		})
	elseif drop then
		local mut = drop.mut :: string?
		if drop.block then
			Doll.part(
				prize,
				drop.block,
				{ pos = UDim2.fromOffset(6, -14), size = UDim2.fromOffset(150, 150), z = 7 },
				nil,
				mut
			)
		else
			local ic = Icons.make(prize, "gift-box", 64, Art.Red, true)
			ic.Position = UDim2.fromOffset(44, 30)
			ic.ZIndex = 6
		end
		local block = if drop.block then Config.Blocks[drop.block] else nil
		local m = if mut then Config.Mutations[mut] else nil
		Box.text(prize, {
			text = if mut then "RARE SALVAGE" else "SALVAGE",
			px = 20,
			color = if mut then Art.Red else rgb(110, 90, 70),
			pos = UDim2.fromOffset(164, 16),
			size = UDim2.new(1, -180, 0, 28),
			z = 6,
		})
		Box.text(prize, {
			text = if block
				then `{if m then `{m.name} ` else ""}{block.name or drop.block}`
				else `+{drop.scrap or 0} scrap`,
			px = 34,
			font = Art.Display,
			fit = true,
			pos = UDim2.fromOffset(164, 46),
			size = UDim2.new(1, -184, 0, 50),
			z = 6,
		})
	end
	Motion.enter(prize, 0.8, 4, 0.5)
	-- nearly yours
	local goal = p.goal :: { [string]: any }?
	if goal then
		Box.text(card, {
			text = `NEXT: {string.upper(tostring(goal.label))}`,
			px = 20,
			fit = true,
			pos = UDim2.fromOffset(x0, 494),
			size = UDim2.fromOffset(560, 28),
			z = 5,
		})
		local share = math.clamp(tonumber(goal.progress) or 0, 0, 1)
		local pct = Box.text(card, {
			text = "0%",
			px = 36,
			font = Art.Display,
			x = Enum.TextXAlignment.Right,
			pos = UDim2.fromOffset(x0 + 560, 486),
			size = UDim2.fromOffset(110, 42),
			z = 5,
		})
		local bar =
			Box.bar(card, { pos = UDim2.fromOffset(x0, 530), size = UDim2.fromOffset(672, 34), z = 5 }, Art.Yellow, 10)
		bar.set(0, true)
		task.delay(1.2, function()
			if gui == g then
				bar.set(share)
				Motion.count(pct, 0, share * 100, 0.7, function(v: number): string
					return `{math.floor(v + 0.5)}%`
				end)
				Sfx.play("count")
			end
		end)
	end
	local left = false
	local function leave(action: string)
		if not left then
			left = true
			send(action)
		end
	end
	local again = Box.button(card, {
		text = "BATTLE AGAIN",
		px = 46,
		color = "red",
		key = "B",
		pos = UDim2.fromOffset(1262, 598),
		size = UDim2.fromOffset(410, 102),
		anchor = Vector2.new(1, 0),
		z = 9,
		name = "Again",
		sound = "stamp",
		click = function()
			leave(if p.kind == "raid" then "raid" else "battle")
		end,
	})
	local yard = Box.button(card, {
		text = "YARD",
		px = 32,
		color = "cream",
		key = "H",
		pos = UDim2.fromOffset(830, 612),
		size = UDim2.fromOffset(210, 80),
		anchor = Vector2.new(1, 0),
		z = 9,
		name = "Yard",
		click = function()
			leave("hub")
		end,
	})
	Motion.enter(again.root, 0.3, 3.6, 0.5)
	Motion.enter(yard.root, 0.3, 3.4, 0.5)
	Motion.enter(card, 0.72, 3.4, 0.62)
	Sfx.play("open")
	local link: RBXScriptConnection
	link = UserInputService.InputBegan:Connect(function(io: InputObject)
		if gui ~= g then
			link:Disconnect()
		elseif io.KeyCode == Enum.KeyCode.ButtonB then
			leave("hub")
		elseif io.KeyCode == Enum.KeyCode.ButtonA then
			leave("battle")
		end
	end)
end

return Results
