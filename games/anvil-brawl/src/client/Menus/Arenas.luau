--!strict
-- The fight bill: three printed posters, one per arena, and this week's ticket underneath.
local Client = script.Parent.Parent
local Kit = Client.Kit
local Motion = require(Kit.Motion)
local Stage = require(Kit.Stage)
local Creatures = require(Client.Art.Creatures)
local Net = require(Client.Net)
local UI = require(Client.UI)
local Goods = require(script.Parent.Goods)
local ReplicatedStorage = game:GetService("ReplicatedStorage")
ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(ReplicatedStorage.Shared.Config) :: any
local P = UI.P
local V2 = Vector2.new
local INK = Color3.fromRGB(66, 26, 28)

local Page = { id = "fight", name = "Arenas", icon = "trophy" }
local tier = 0

function Page.key(s: any): string
	local t = {}
	for _, b in s.bossTiers do
		table.insert(t, tostring(b.open) .. b.kills)
	end
	return table.concat(
		{ tostring(s.bestWave), tostring(s.duelWins), tostring(s.weekly.chestReady), table.concat(t) },
		"|"
	)
end

type Poster = { root: Frame, art: Frame, title: TextLabel, line: TextLabel }
local function poster(
	root: Frame,
	i: number,
	key: string,
	title: string,
	dark: Color3,
	light: Color3,
	sun: Color3
): Poster
	local p =
		UI.plate(root, "bone", UDim2.fromOffset(424, 438), UDim2.fromOffset(212 + (i - 1) * 458, 219), V2(0.5, 0.5))
	p.Name = "Poster" .. i
	p.Rotation = if i == 1 then -1.2 elseif i == 3 then 1.1 else 0
	local field = UI.group(p, UDim2.fromOffset(396, 410), UDim2.fromScale(0.5, 0.5), V2(0.5, 0.5))
	Goods.burst(field, key, dark, light, sun)
	local art = UI.group(p, UDim2.fromOffset(410, 300), UDim2.fromOffset(212, 212), V2(0.5, 0.5))
	art.ZIndex = 2
	local t = UI.label(
		p,
		title,
		56,
		P.Bone,
		{ size = UDim2.new(1, 0, 0, 60), pos = UDim2.fromOffset(0, 20), outline = 4, z = 4 }
	)
	local l = UI.label(
		p,
		"",
		24,
		P.Bone,
		{ size = UDim2.new(1, -40, 0, 30), pos = UDim2.fromOffset(20, 338), outline = 3, z = 4 }
	)
	for _, x in { 0, 1 } do
		local nail = UI.frame(p, UDim2.fromOffset(14, 14), UDim2.new(x, if x == 0 then 16 else -16, 0, 14), P.Brass)
		nail.AnchorPoint = V2(0.5, 0.5)
		nail.ZIndex = 5
		UI.corner(nail, 7)
		UI.stroke(nail, INK, 2)
	end
	return { root = p, art = art, title = t, line = l }
end

local function enter(ctx: any, payload: any)
	Net.send("enter", payload)
	task.delay(0.12, ctx.close)
end

function Page.build(root: Frame, s: any, ctx: any)
	local posters = {}
	-- the Pit
	local pit = poster(
		root,
		1,
		"pit",
		"The Pit",
		Color3.fromRGB(24, 92, 90),
		Color3.fromRGB(52, 142, 130),
		Color3.fromRGB(255, 214, 128)
	)
	Stage.show(pit.art, Creatures.statue("golem"), { yaw = 200, pitch = 4, zoom = 1.25 })
	for x, look in { [-0.36] = "imp", [0.36] = "imp" } do
		local f = UI.group(pit.art, UDim2.fromScale(0.42, 0.5), UDim2.fromScale(0.5 + x, 0.76), V2(0.5, 0.5))
		f.ZIndex = 3
		Stage.show(f, Creatures.statue(look), { yaw = 180 + x * 60, pitch = 4, zoom = 1.3 })
	end
	pit.line.Text = if s.bestWave > 0 then "Your best: wave " .. s.bestWave else "Waves of living scrap"
	UI.hot(pit.root, "Jump in", UDim2.fromOffset(270, 80), function()
		enter(ctx, { mode = "pit" })
	end, { px = 36, pos = UDim2.new(0.5, 0, 1, 14), anchor = V2(0.5, 1) }).root.Name =
		"EnterPit"
	table.insert(posters, pit)

	-- the bosses
	local boss = poster(
		root,
		2,
		"boss",
		"",
		Color3.fromRGB(122, 34, 38),
		Color3.fromRGB(196, 66, 48),
		Color3.fromRGB(255, 196, 96)
	)
	boss.title.TextSize = 44
	local go: any
	local medals: { any } = {}
	local function pick(i: number)
		tier = i
		local b = s.bossTiers[i]
		local def = Config.Bosses[i]
		boss.title.Text = b.name
		UI.clear(boss.art)
		boss.art.Position = UDim2.fromOffset(212, 236)
		Stage.show(boss.art, Creatures.statue("furnace", UI.rgb(def.color)), {
			yaw = 198,
			pitch = 2,
			zoom = 1.15,
			tint = if b.open then nil else Color3.fromRGB(26, 12, 22),
		})
		if b.open then
			boss.line.Text = if b.kills > 0
				then string.format("Beaten %d time%s", b.kills, if b.kills == 1 then "" else "s")
				else string.format("Drops %s", Config.Ores[def.ore].name)
			boss.line.TextColor3 = P.Bone
		else
			boss.line.Text = if b.day > 1
				then string.format("Level %d, day %d", b.level, b.day)
				else string.format("Level %d", b.level)
			boss.line.TextColor3 = P.Molten
		end
		go.setText(if b.open then "Fight" else "Locked")
		go.setEnabled(b.open)
		for k, m in medals do
			m.ring.Transparency = if k == i then 0 else 1
			Motion.spring(Motion.scaleOf(m.root), { Scale = if k == i then 1.16 else 1 }, 6, 0.5)
		end
	end
	go = UI.hot(boss.root, "Fight", UDim2.fromOffset(270, 80), function()
		enter(ctx, { mode = "boss", tier = tier })
	end, { px = 36, pos = UDim2.new(0.5, 0, 1, 14), anchor = V2(0.5, 1) })
	go.root.Name = "EnterBoss"
	for i, b in s.bossTiers do
		local m = UI.card(boss.root, if b.open then "coral" else "tray", UDim2.fromOffset(54, 54), function()
			pick(i)
		end, { pos = UDim2.fromOffset(212 + (i - 3) * 66, 106), anchor = V2(0.5, 0.5) })
		m.Name = "Tier" .. i
		m.ZIndex = 6
		if b.open then
			UI.label(m, tostring(i), 28, P.Bone, { size = UDim2.new(1, 0, 1, -2), z = 3, outline = 2 })
		else
			UI.icon(m, "lock-closed", 24, P.BoneDim).ZIndex = 3
		end
		local ring = UI.stroke(m, P.Molten, 4)
		UI.corner(m, 14)
		medals[i] = { root = m, ring = ring }
	end
	if tier == 0 then
		for i, b in s.bossTiers do
			if b.open then
				tier = i
			end
		end
	end
	pick(math.clamp(tier, 1, #s.bossTiers))
	table.insert(posters, boss)

	-- the duel ring
	local duel = poster(
		root,
		3,
		"duel",
		"Duel Ring",
		Color3.fromRGB(70, 44, 104),
		Color3.fromRGB(124, 80, 150),
		Color3.fromRGB(255, 206, 140)
	)
	for i, x in { 0.29, 0.71 } do
		local f = UI.group(duel.art, UDim2.fromScale(0.62, 0.94), UDim2.fromScale(x, 0.55), V2(0.5, 0.5))
		f.ZIndex = i
		Stage.show(
			f,
			Creatures.statue("smith", if i == 1 then Color3.fromRGB(222, 86, 62) else Color3.fromRGB(56, 152, 138)),
			{ yaw = if i == 1 then 215 else 145, pitch = 4, zoom = 1.2 }
		)
	end
	UI.label(duel.art, "vs", 52, P.Molten, { size = UDim2.fromScale(1, 1), outline = 4, z = 5 })
	duel.line.Text = if s.duels > 0
		then string.format("%d won of %d", s.duelWins, s.duels)
		else "One smith against another"
	UI.hot(duel.root, "Find a rival", UDim2.fromOffset(270, 80), function()
		enter(ctx, { mode = "duel" })
	end, { px = 36, pos = UDim2.new(0.5, 0, 1, 14), anchor = V2(0.5, 1) }).root.Name =
		"EnterDuel"
	table.insert(posters, duel)

	-- the week's ticket
	local ticket = UI.plate(root, "coral", UDim2.fromOffset(1340, 76), UDim2.fromOffset(0, 468))
	UI.icon(ticket, "star", 36, P.Molten, UDim2.fromOffset(46, 37)).ZIndex = 3
	UI.label(ticket, s.weekly.name, 32, P.Bone, {
		x = "left",
		size = UDim2.fromOffset(400, 72),
		pos = UDim2.fromOffset(82, 0),
		z = 3,
		stamp = true,
	})
	UI.label(ticket, s.weekly.text, 24, P.Bone, {
		x = "left",
		size = UDim2.fromOffset(500, 72),
		pos = UDim2.fromOffset(430, 0),
		z = 3,
	})
	if s.weekly.chestReady then
		UI.hot(ticket, "Open the strongbox", UDim2.fromOffset(330, 60), function()
			Net.send("chest")
		end, { px = 26, pos = UDim2.new(1, -8, 0.5, -1), anchor = V2(1, 0.5) }).root.Name =
			"Strongbox"
	else
		UI.label(ticket, "Strongbox opened. Next one next week.", 22, P.Bone, {
			x = "right",
			size = UDim2.fromOffset(440, 72),
			pos = UDim2.new(1, -28, 0, 0),
			anchor = V2(1, 0),
			z = 3,
		})
	end
	if ctx.fresh then
		Motion.stagger(posters, 0.07, function(p: Poster, i: number)
			local home = p.root.Rotation
			p.root.Rotation = home + (if i % 2 == 0 then 7 else -7)
			Motion.spring(p.root, { Rotation = home }, 2.4, 0.3)
			Motion.enter(p.art, 0.4, 3.6, 0.5)
		end)
	end
end

return Page
