--!strict
-- Hud: the five things on screen while you play. Departure board, role ticket, brass bells, telegram slips
-- and the luggage-tag objective, plus the frost that creeps over the glass when the train goes cold.
local Players = game:GetService("Players")
local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local Workspace = game:GetService("Workspace")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Stage = require(Kit.Stage)
local Icons = require(Kit.Icons)
local Sfx = require(Kit.Sfx)
local Prompts = require(script.Parent.Prompts)
local Track = require(script.Parent.Track)
local Look = require(script.Parent.Look)
local Flaps = require(script.Parent.Flaps)
local Bus = require(script.Parent.Bus)
local Crew = require(script.Parent.Parent.World.Crew)
local Config = require(ReplicatedStorage.Shared.Config)
local Layout = require(ReplicatedStorage.Shared.Layout)
local P = Look.P

local Hud = {}

local canvas: Frame
local hudGui: ScreenGui
local SOLID = { BackgroundTransparency = 0 }
local function solid(parent: Instance, color: Color3, props: { [string]: any }): Frame
	local f = Look.frame(parent, props)
	f.BackgroundTransparency = SOLID.BackgroundTransparency
	f.BackgroundColor3 = color
	return f
end

------------------------------------------------------------------ departure board
local board: Frame
local nameRow: Flaps.Row
local timeRow: Flaps.Row
local coalRow: Flaps.Row
local foodRow: Flaps.Row
local caption: TextLabel
local clockCaption: TextLabel
local needle: Frame
local needleNow = -120
local needleSpeed = 0
local flame: TextLabel
local route: Frame
local engine: ImageLabel
local nodes: { Frame } = {}
local ROUTE_W = 520

local function buildBoard()
	board = Look.plate(canvas, "board", {
		Name = "Board",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 30, 0, 12),
		Size = UDim2.fromOffset(676, 96),
		ZIndex = 3,
	})
	caption = Look.text(board, "NOW BOARDING", Look.Size.Small, P.BrassLight, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(98, 9),
		Size = UDim2.fromOffset(330, 24),
	})
	nameRow = Flaps.row(board, 16, 19, 40, P.Cream, { Position = UDim2.fromOffset(98, 38) })
	clockCaption = Look.text(board, "DEPARTS", Look.Size.Small, P.BrassLight, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(452, 9),
		Size = UDim2.fromOffset(110, 24),
	})
	timeRow = Flaps.row(board, 4, 24, 40, P.Amber, { Position = UDim2.fromOffset(452, 38) })
	local function stock(y: number, icon: string, color: Color3): Flaps.Row
		Look.icon(board, icon, 24, color, { Position = UDim2.fromOffset(576, y + 3) })
		return Flaps.row(board, 2, 18, 30, P.Cream, { Position = UDim2.fromOffset(610, y) })
	end
	coalRow = stock(14, "flame", P.Flame)
	foodRow = stock(51, "beans", P.CreamDark)

	local dial = Look.picture(board, "gauge", {
		Size = UDim2.fromOffset(134, 134),
		Position = UDim2.fromOffset(-52, -14),
		ZIndex = 4,
	})
	flame = Look.icon(dial, "flame", 26, P.Flame, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.76),
	})
	needle = Look.frame(dial, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(6, 92),
		Rotation = -120,
	})
	local hand = solid(needle, P.Ink, { Size = UDim2.fromOffset(4, 56), Position = UDim2.fromOffset(1, 2) })
	Look.round(hand, 2)
	local tip = solid(needle, P.Red, { Size = UDim2.fromOffset(4, 18), Position = UDim2.fromOffset(1, 2) })
	Look.round(tip, 2)
	local hub = solid(dial, P.BrassLight, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(18, 18),
	})
	Look.round(hub)
	Look.fade(hub, Color3.new(1, 1, 1), Color3.fromRGB(150, 120, 80))

	-- the paper route map hangs under the board
	route = Look.plate(canvas, "strip", {
		Name = "Route",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 54, 0, 113),
		Size = UDim2.fromOffset(ROUTE_W + 60, 34),
		ZIndex = 2,
	})
	for i = 0, 25 do
		solid(route, Color3.fromRGB(120, 88, 60), {
			Position = UDim2.fromOffset(30 + i * ROUTE_W / 26 + 3, 19),
			Size = UDim2.fromOffset(12, 2),
		})
	end
	for i = 0, Config.Match.Legs do
		local dot = solid(route, P.Paper, {
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromOffset(30 + i / Config.Match.Legs * ROUTE_W, 20),
			Size = UDim2.fromOffset(16, 16),
			ZIndex = 2,
		})
		Look.round(dot)
		Look.line(dot, P.Ink, 2)
		nodes[i] = dot
	end
	engine = Look.picture(route, "engine", {
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.fromOffset(30, 25),
		Size = UDim2.fromOffset(44, 26),
		ImageColor3 = P.Lacquer,
		ZIndex = 4,
	})
end

------------------------------------------------------------------ ticket
local ticket: Frame
local portrait: Frame
local roleName: TextLabel
local roleNote: TextLabel
local ability: TextButton
local abilityName: TextLabel
local abilityBar: Frame
local ticketKey = ""
local kit: Frame
local kitButtons: { [string]: { b: TextButton, shade: Frame, time: TextLabel } } = {}

local function buildTicket()
	ticket = Look.plate(canvas, "ticket", {
		Name = "Ticket",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 22, 1, -22),
		Size = UDim2.fromOffset(404, 154),
	})
	portrait = solid(
		ticket,
		P.LacquerDark,
		{ Position = UDim2.fromOffset(18, 14), Size = UDim2.fromOffset(104, 126), ClipsDescendants = true }
	)
	Look.round(portrait, 5)
	Look.line(portrait, P.BrassDark, 2)
	Look.fade(portrait, Color3.fromRGB(255, 255, 255), Color3.fromRGB(130, 140, 150))
	-- perforation
	for i = 0, 9 do
		solid(
			ticket,
			Color3.fromRGB(150, 116, 80),
			{ Position = UDim2.fromOffset(133, 14 + i * 13), Size = UDim2.fromOffset(2, 7) }
		)
	end
	Look.text(ticket, "ADMIT ONE", Look.Size.Small, Color3.fromRGB(150, 60, 50), {
		Name = "Kind",
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(147, 11),
		Size = UDim2.fromOffset(230, 24),
	})
	roleName = Look.text(ticket, "", Look.Size.Head, P.Ink, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(147, 33),
		Size = UDim2.fromOffset(240, 34),
	})
	roleNote = Look.text(ticket, "", Look.Size.Small, Color3.fromRGB(96, 68, 52), {
		Position = UDim2.fromOffset(147, 67),
		Size = UDim2.fromOffset(244, 24),
	})
	ability = Look.button(ticket, "slot", {
		Name = "Ability",
		Position = UDim2.fromOffset(145, 97),
		Size = UDim2.fromOffset(240, 42),
	}, function()
		Bus.act("Ability")
	end)
	abilityBar = solid(ability, P.Brass, { Position = UDim2.fromOffset(4, 4), Size = UDim2.new(1, -8, 1, -8) })
	Look.round(abilityBar, 6)
	Look.fade(abilityBar, Color3.new(1, 1, 1), Color3.fromRGB(190, 160, 120))
	Look.key(ability, "Q", { Position = UDim2.fromOffset(8, 6) })
	abilityName = Look.text(ability, "", Look.Size.Body, P.Ink, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(44, 0),
		Size = UDim2.new(1, -50, 1, 0),
	})

	-- the mutineer's tools hang above their ticket
	kit = Look.frame(canvas, {
		Name = "Kit",
		AnchorPoint = Vector2.new(0, 1),
		Position = UDim2.new(0, 26, 1, -206),
		Size = UDim2.fromOffset(330, 74),
		Visible = false,
	})
	local tools = {
		{ "Engine", "gear", "Sabotage", "Engine" },
		{ "Brakes", "triangle-exclamation", "Sabotage", "Brakes" },
		{ "Poison", "lab-beaker", "Sabotage", "Poison" },
		{ "Cold snap", "moon-with-stars", "ColdSnap", nil :: any },
	}
	for i, t in tools do
		local b = Look.button(
			kit,
			nil,
			{ Position = UDim2.fromOffset((i - 1) * 80, 0), Size = UDim2.fromOffset(66, 66) },
			function()
				Bus.act(t[3], t[4])
			end
		)
		Look.picture(b, "knobRed", { Size = UDim2.fromScale(1, 1) })
		Look.icon(b, t[2], 28, P.Cream, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48) })
		local shade = solid(b, P.Coal, { Size = UDim2.fromScale(1, 1), BackgroundTransparency = 0.35, Visible = false })
		shade.BackgroundTransparency = 0.35
		Look.round(shade)
		local time = Look.text(
			shade,
			"",
			Look.Size.Head,
			P.Cream,
			{ FontFace = Look.Bold, Size = UDim2.fromScale(1, 1), TextXAlignment = Enum.TextXAlignment.Center }
		)
		Look.key(b, tostring(i), { Position = UDim2.fromOffset(42, 42) })
		local l = Look.text(b, t[1], Look.Size.Small, P.Cream, {
			FontFace = Look.Bold,
			Position = UDim2.new(0, -10, 1, 0),
			Size = UDim2.new(1, 20, 0, 24),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		Look.ink(l, P.Ink, 2)
		kitButtons[t[1]] = { b = b, shade = shade, time = time }
	end
end

------------------------------------------------------------------ brass bells
local bells: Frame
local strike: TextButton
local bellAbility: TextButton
local dots: { [string]: Frame } = {}
local function bell(
	name: string,
	icon: string,
	label: string,
	key: string,
	order: number,
	red: boolean,
	fn: () -> ()
): TextButton
	local b = Look.button(bells, nil, { Name = name, LayoutOrder = order, Size = UDim2.fromOffset(78, 78) }, fn)
	Look.picture(b, if red then "knobRed" else "knob", { Size = UDim2.fromScale(1, 1) })
	Look.icon(b, icon, 34, P.BrassLight, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.47) })
	Look.key(b, key, { Position = UDim2.fromOffset(52, 48) })
	local l = Look.text(b, label, Look.Size.Small, P.Cream, {
		FontFace = Look.Bold,
		Position = UDim2.new(0, -14, 1, -2),
		Size = UDim2.new(1, 28, 0, 26),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Look.ink(l, P.Ink, 2)
	local dot =
		solid(b, P.Red, { Position = UDim2.fromOffset(58, 4), Size = UDim2.fromOffset(16, 16), Visible = false })
	Look.round(dot)
	Look.line(dot, P.Cream, 2)
	dots[name] = dot
	return b
end
function Hud.badge(name: string, on: boolean)
	local d = dots[name]
	if d and d.Visible ~= on then
		d.Visible = on
		if on then
			Motion.pop(d, 0.5)
		end
	end
end
local function buildBells()
	bells = Look.frame(canvas, {
		Name = "Bells",
		AnchorPoint = Vector2.new(1, 1),
		Position = UDim2.new(1, -26, 1, -44),
		Size = UDim2.fromOffset(500, 78),
	})
	local l = Look.list(bells, 20, true)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Right
	strike = bell("Strike", "lightning-bolt", "Strike", "F", 1, true, function()
		Bus.act("Strike")
	end)
	strike.Visible = false
	bellAbility = bell("Skill", "star", "Skill", "Q", 2, false, function()
		Bus.act("Ability")
	end)
	bell("Ping", "bell", "Signal", "P", 3, false, function()
		Bus.toggle("Ping")
	end)
	bell("Casebook", "book-open", "Casebook", "M", 4, false, function()
		Bus.toggle("Manifest")
	end)
	bell("Station", "shopping-basket", "Depot", "H", 5, false, function()
		Bus.toggle("Hub")
	end)
end

function Hud.signal(on: boolean)
	local b = if bells then bells:FindFirstChild("Ping") else nil
	if b and b:IsA("GuiObject") and b.Visible ~= on then
		b.Visible = on
	end
end

------------------------------------------------------------------ telegram slips
local slips: Frame
local live: { Frame } = {}
local SLIP = 74
local function settle()
	for i, f in live do
		Motion.spring(f, { Position = UDim2.new(1, 0, 0, (i - 1) * (SLIP + 8)) }, 5, 0.8)
	end
end
local function dropSlip(f: Frame)
	local i = table.find(live, f)
	if i then
		table.remove(live, i)
		settle()
		Motion.tween(
			f,
			0.25,
			{ Position = f.Position + UDim2.fromOffset(380, 0) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(0.3, function()
			f:Destroy()
		end)
	end
end
function Hud.slip(text: string, icon: string, color: Color3, life: number?)
	if Bus.title then
		return
	end
	for _, f in live do -- the same news twice is not news
		if f:GetAttribute("Text") == text then
			Motion.pop(f, 0.3)
			return
		end
	end
	while #live >= 3 do
		dropSlip(live[1])
	end
	local f = Look.plate(slips, "slip", {
		AnchorPoint = Vector2.new(1, 0),
		Size = UDim2.fromOffset(372, SLIP),
		Position = UDim2.new(1, 380, 0, #live * (SLIP + 8)),
	})
	f:SetAttribute("Text", text)
	local badge = Look.picture(
		f,
		"seal",
		{ Position = UDim2.fromOffset(11, 13), Size = UDim2.fromOffset(48, 48), ImageColor3 = Color3.new(1, 1, 1) }
	)
	if color ~= P.Red then
		badge:Destroy()
		local d = solid(f, color, { Position = UDim2.fromOffset(13, 15), Size = UDim2.fromOffset(44, 44) })
		Look.round(d)
		Look.line(d, P.Ink, 2, 0.4)
	end
	Look.icon(
		f,
		icon,
		27,
		P.Cream,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromOffset(35, 37), ZIndex = 3 }
	)
	Look.text(f, text, 21, P.Ink, {
		Position = UDim2.fromOffset(69, 6),
		Size = UDim2.new(1, -82, 1, -12),
		TextWrapped = true,
		LineHeight = 0.95,
		FontFace = Look.Bold,
	})
	table.insert(live, f)
	settle()
	Sfx.play("slip")
	task.delay(life or 5, dropSlip, f)
end

------------------------------------------------------------------ objective tag
local tag: Frame
local tagIcon: TextLabel
local tagText: TextLabel
local pips: Frame
local tagNow = ""
local marker: Frame
local markerArrow: Frame
local markerGem: Frame
local markerPart: Part
local goalPos = Vector3.new(0, -500, 0)
local markerText: TextLabel
local steam = { have = 0, need = Config.Pacing.DepartureShovels }

-- what to do now: the biggest words on the glass after the station board
local TAG_Y, TAG_W = 138, 420
local playing, leftOut = false, false
local function buildTag()
	tag = Look.plate(
		canvas,
		"tag",
		{ Name = "Objective", Position = UDim2.fromOffset(20, TAG_Y), Size = UDim2.fromOffset(TAG_W, 92) }
	)
	local hole = solid(tag, P.Ink, { Position = UDim2.fromOffset(12, 38), Size = UDim2.fromOffset(15, 15) })
	Look.round(hole)
	Look.line(hole, P.Velvet, 3)
	tagIcon = Look.icon(tag, "flame", 42, P.Velvet, { Position = UDim2.fromOffset(38, 25) })
	tagText = Look.text(tag, "", 27, P.Ink, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(92, 5),
		Size = UDim2.new(1, -110, 1, -10),
		TextWrapped = true,
		LineHeight = 0.95,
	})
	pips = Look.frame(
		tag,
		{ AnchorPoint = Vector2.new(1, 0.5), Position = UDim2.new(1, -18, 0.5, 0), Size = UDim2.fromOffset(92, 28) }
	)
	local l = Look.list(pips, 6, true)
	l.HorizontalAlignment = Enum.HorizontalAlignment.Right
	l.VerticalAlignment = Enum.VerticalAlignment.Center

	markerPart = Instance.new("Part")
	markerPart.Name = "Goal"
	markerPart.Anchored = true
	markerPart.CanCollide = false
	markerPart.CanQuery = false
	markerPart.CanTouch = false
	markerPart.Transparency = 1
	markerPart.Size = Vector3.one
	markerPart.Parent = Workspace
	marker = Look.frame(Screen.layer("Marks", 2, true), {
		Name = "GoalMarker",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Size = UDim2.fromOffset(120, 74),
	})
	Screen.autoScale(marker, 1)
	markerArrow = Look.frame(marker, { Position = UDim2.new(0.5, 0, 0, 24) })
	local barb = solid(markerArrow, P.Amber, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromOffset(0, -24),
		Size = UDim2.fromOffset(13, 13),
		Rotation = 45,
	})
	Look.line(barb, P.Ink, 2.5)
	local gem = solid(marker, P.Amber, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(0.5, 0, 0, 24),
		Size = UDim2.fromOffset(24, 24),
		Rotation = 45,
	})
	gem.Name = "Gem"
	markerGem = gem
	Look.round(gem, 5)
	Look.line(gem, P.Ink, 3)
	Look.fade(gem, Color3.new(1, 1, 1), Color3.fromRGB(230, 150, 80), 45)
	markerText = Look.text(marker, "", 24, P.Cream, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(-20, 44),
		Size = UDim2.new(1, 40, 0, 28),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	Look.ink(markerText, P.Ink, 2.5)
end

type Goal = { icon: string, text: string, at: Vector3?, pips: number?, have: number? }
local function jobAt(kind: string): Vector3?
	local j = (Layout.Jobs :: any)[kind]
	return if j then j.at else nil
end
-- The night round: every carriage has a watch clock, and the next one to wind is always the nearest left.
local ROUND = 3
local wound: { [number]: boolean } = {}
local woundLeg = -1
local SEARCHES = 3
local searches = 0
-- A wound clock offers no plaque until the next leg. Its reach is ours to change; the server owns Enabled.
local quiet: { [ProximityPrompt]: number } = {}
local function hush(at: Vector3)
	for _, d in workspace:GetDescendants() do
		if d:IsA("ProximityPrompt") and d.Parent and d.Parent.Name == "WatchClock" and not quiet[d] then
			if ((d.Parent :: BasePart).Position - at).Magnitude < 4 then
				quiet[d] = d.MaxActivationDistance
				d.MaxActivationDistance = 0
			end
		end
	end
end
function Hud.searched()
	searches += 1
end
local function nearestClock(): (number?, number)
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	local best, dist, done = nil :: number?, math.huge, 0
	for i = 2, 5 do
		if wound[i] then
			done += 1
		elseif root then
			local d = math.abs(root.Position.X - Layout.watchClock(i).X)
			if d < dist then
				best, dist = i, d
			end
		end
	end
	return best, done
end
function Hud.wind(): Vector3?
	local char = Players.LocalPlayer.Character
	local root = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
	if root then
		local car = math.clamp(math.floor(root.Position.X / Layout.CarPitch + 3.5), 1, 5)
		wound[car] = true
		hush(Layout.watchClock(car))
		return Layout.watchClock(car)
	end
	return nil
end

local function goalOf(s: any): Goal
	if s.leg ~= woundLeg then
		woundLeg = s.leg
		wound = {}
		searches = 0
		for pp, reach in quiet do
			pp.MaxActivationDistance = reach
		end
		table.clear(quiet)
	end
	local me = s.me
	if me and me.status == "Brig" then
		return { icon = "lock-closed", text = "Left behind. Hang your red lamp on a suspect." }
	elseif me and me.status == "Spirit" then
		return { icon = "moon-with-stars", text = "You are a ghost. Hang your red lamp on a suspect." }
	end
	if s.phase == "Depot" then
		return {
			icon = "flame",
			text = "Shovel coal to raise steam",
			at = jobAt("Shovel"),
			pips = steam.need,
			have = steam.have,
		}
	elseif s.phase == "Hearing" then
		return { icon = "megaphone", text = "Hearing in the dining car. Cast your vote." }
	elseif s.phase == "Ended" then
		return { icon = "star", text = "Next train is being made up" }
	end
	if s.engineBroken then
		return { icon = "gear", text = "The engine is broken. Repair it!", at = jobAt("Repair") }
	elseif s.brakesCut then
		return { icon = "triangle-exclamation", text = "The brakes are cut. Fix them!", at = jobAt("FixBrakes") }
	end
	if me and me.traitor and (me.sabotageLeft or 1) <= 0 then
		return { icon = "disguise-nose-glasses", text = "Slip away and sabotage something" }
	end
	if (s.warmth or 100) < 22 and (s.coalStock or 0) > 0 then
		return { icon = "flame", text = "Everyone is freezing. Stoke the sleeper stove!", at = jobAt("Stoke") }
	end
	if s.phase == "Stop" then
		if s.coalStock <= s.meat * 2 + 6 then
			return {
				icon = "shopping-basket",
				text = "Haul coal from the bunker before the horn",
				at = jobAt("GatherCoal"),
			}
		end
		local clue = CollectionService:GetTagged("Clue")[1]
		if clue and clue:IsA("BasePart") then
			return { icon = "fingerprint", text = "Someone left a clue. Examine it.", at = clue.Position }
		elseif (s.food or 0) < 70 and (s.meat or 0) < 3 then
			return { icon = "shopping-basket", text = "Check the snares for provisions", at = jobAt("GatherMeat") }
		end
		if searches < SEARCHES then
			return {
				icon = "magnifying-glass",
				text = "Search the freight for supplies",
				at = jobAt("Search"),
				pips = SEARCHES,
				have = searches,
			}
		end
		return { icon = "flame", text = "Well stocked. Get aboard and warm up.", at = jobAt("Stoke") }
	end
	if (s.firebox or 100) < 55 and (s.coalStock or 0) > 0 then
		return { icon = "flame", text = "The fire is low. Shovel coal.", at = jobAt("Shovel") }
	elseif (s.meat or 0) > 0 and (s.food or 9) < 3 then
		return { icon = "beans", text = "Cook a hot meal for the crew", at = jobAt("Cook") }
	end
	local clue = CollectionService:GetTagged("Clue")[1]
	if clue and clue:IsA("BasePart") then
		return { icon = "fingerprint", text = "Someone left a clue. Examine it.", at = clue.Position }
	end
	local clock, done = nearestClock()
	if clock and done < ROUND then
		return {
			icon = "clock",
			text = "Wind the watch clocks",
			at = Layout.watchClock(clock),
			pips = ROUND,
			have = done,
		}
	end
	if me and me.traitor then
		return { icon = "disguise-nose-glasses", text = "Blend in. Look busy until your moment comes." }
	end
	-- Always something for the hands, and the firebox is where the whole crew passes.
	if (s.coalStock or 0) > 0 and (s.firebox or 100) < 92 then
		return { icon = "flame", text = "Feed the fire and watch who comes by", at = jobAt("Shovel") }
	end
	return { icon = "disguise-nose-glasses", text = "Someone aboard is lying. Follow a loner." }
end

-- The way to the goal: with a carriage wall in between, the marker leads through the door. Leaning on the wall is
-- still outside, so nobody is ever sent through it: only a step past the sill counts as through.
local function wayTo(goal: Vector3, from: Vector3): Vector3
	local wall = Layout.HalfWidth
	local goalOut = goal.Z > wall + 1
	if goalOut and from.Z > wall + 1 or not goalOut and from.Z < wall - 1 then
		return goal
	end
	local x = if goalOut then from.X else goal.X
	local car = math.clamp(math.round((x - Layout.carX(1)) / Layout.CarPitch) + 1, 1, 5)
	local door = Layout.carX(car) + Layout.DoorX
	-- from afar it stands in front of the door, clear of the wall; close by it draws you over the sill
	local far = math.clamp((math.abs(from.X - door) - 3) / 10, 0, 1)
	local z = if goalOut then wall - 3 + 5.4 * (1 - far) else wall - 2.4 + 5.4 * far
	return Vector3.new(door, Layout.FloorY + 3.4, z)
end

local function showGoal(s: any)
	local g = goalOf(s)
	local key = g.text .. "|" .. tostring(g.have) .. "|" .. tostring(g.pips)
	goalPos = g.at or Vector3.new(0, -500, 0)
	markerPart.Position = goalPos
	marker.Visible = g.at ~= nil and Bus.open == nil and not Bus.title and tag.Visible
	if key == tagNow then
		return
	end
	local fresh = tagText.Text ~= g.text
	tagNow = key
	Icons.set(tagIcon, g.icon)
	tagText.Text = g.text
	tagText.Size = UDim2.new(1, if g.pips then -210 else -110, 1, -10)
	for _, c in pips:GetChildren() do
		if c:IsA("Frame") then
			c:Destroy()
		end
	end
	for i = 1, g.pips or 0 do
		local on = i <= (g.have or 0)
		local d = solid(
			pips,
			if on then P.Flame else Color3.fromRGB(150, 110, 70),
			{ LayoutOrder = i, Size = UDim2.fromOffset(25, 25) }
		)
		Look.round(d)
		Look.line(d, P.Ink, 2)
		if on and i == g.have then
			Motion.pop(d, 0.6)
		end
	end
	if fresh and not Bus.title then
		tag.Position = UDim2.fromOffset(-TAG_W - 30, TAG_Y)
		Motion.spring(tag, { Position = UDim2.fromOffset(20, TAG_Y) }, 3.4, 0.7)
	end
end

------------------------------------------------------------------ banner: a hanging station sign
local banner: Frame
local bannerText: TextLabel
local bannerSub: TextLabel
local bannerId = 0
local function buildBanner()
	banner = Look.plate(canvas, "sign", {
		Name = "Banner",
		AnchorPoint = Vector2.new(0.5, 0),
		Position = UDim2.new(0.5, 0, 0, -180),
		Size = UDim2.fromOffset(560, 104),
		Visible = false,
	})
	for _, x in { 0.12, 0.88 } do
		solid(banner, P.BrassDark, {
			AnchorPoint = Vector2.new(0.5, 1),
			Position = UDim2.new(x, 0, 0, 2),
			Size = UDim2.fromOffset(5, 200),
			ZIndex = 0,
		})
	end
	bannerText = Look.text(banner, "", Look.Size.Title, P.Cream, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(16, 14),
		Size = UDim2.new(1, -32, 0, 44),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
	bannerSub = Look.text(banner, "", 24, P.BrassLight, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(16, 58),
		Size = UDim2.new(1, -32, 0, 30),
		TextXAlignment = Enum.TextXAlignment.Center,
	})
end
-- a new voyage starts with no news
function Hud.hush()
	bannerId += 1
	banner.Visible = false
	for _, f in table.clone(live) do
		dropSlip(f)
	end
end
function Hud.banner(text: string, sub: string, plate: string?, hold: number?)
	if Bus.title then
		return
	end
	bannerId += 1
	local id = bannerId
	Look.dress(banner, plate or "sign")
	bannerText.Text = text
	bannerText.TextSize = if #text > 24 then 28 else Look.Size.Title
	bannerSub.Text = sub
	banner.Visible = true
	banner.Rotation = 3
	banner.Position = UDim2.new(0.5, 0, 0, -180)
	Motion.spring(banner, { Position = UDim2.new(0.5, 0, 0, if Screen.compact() then 212 else 176) }, 2.6, 0.62)
	Motion.spring(banner, { Rotation = 0 }, 1.6, 0.25)
	Sfx.play("signDrop")
	task.delay(hold or 2.8, function()
		if id == bannerId then
			Motion.tween(
				banner,
				0.35,
				{ Position = UDim2.new(0.5, 0, 0, -200) },
				Enum.EasingStyle.Back,
				Enum.EasingDirection.In
			)
			task.delay(0.4, function()
				if id == bannerId then
					banner.Visible = false
				end
			end)
		end
	end)
end

------------------------------------------------------------------ floating results over a job
type FloatSlot = {
	part: Attachment,
	gui: BillboardGui,
	row: Frame,
	icon: TextLabel,
	label: TextLabel,
}
local floatPool: { FloatSlot } = {}

local function acquireFloat(): FloatSlot
	local slot = table.remove(floatPool)
	if slot then
		return slot
	end
	local part = Instance.new("Attachment")
	local g = Instance.new("BillboardGui")
	g.Size = UDim2.fromOffset(260, 50)
	g.AlwaysOnTop = true
	g.LightInfluence = 0
	g.ResetOnSpawn = false
	g.Adornee = part
	local row = Look.frame(g, { Size = UDim2.fromScale(1, 1) })
	Look.list(row, 6, true, true)
	local ic = Look.icon(row, "flame", 30, P.Amber)
	Look.ink(ic, P.Ink, 2.5)
	local l = Look.text(row, "", 26, P.Cream, {
		FontFace = Look.Display,
		Size = UDim2.fromOffset(0, 36),
		AutomaticSize = Enum.AutomaticSize.X,
		TextTruncate = Enum.TextTruncate.None,
		LayoutOrder = 2,
	})
	Look.ink(l, P.Ink, 3)
	return { part = part, gui = g, row = row, icon = ic, label = l }
end

function Hud.float(at: Vector3, text: string, icon: string?)
	local slot = acquireFloat()
	slot.part.WorldPosition = at
	slot.part.Parent = Workspace.Terrain
	slot.gui.StudsOffsetWorldSpace = Vector3.new(0, 1.5, 0)
	slot.gui.Enabled = true
	slot.gui.Parent = hudGui.Parent
	if icon then
		Icons.set(slot.icon, icon)
		slot.icon.Visible = true
	else
		slot.icon.Visible = false
	end
	slot.label.Text = text
	Motion.pop(slot.row, 0.4)
	Motion.tween(
		slot.gui,
		1.3,
		{ StudsOffsetWorldSpace = Vector3.new(0, 4.2, 0) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.Out
	)
	task.delay(1.3, function()
		slot.gui.Enabled = false
		slot.gui.Parent = nil
		slot.part.Parent = nil
		if #floatPool < 6 then
			table.insert(floatPool, slot)
		else
			slot.gui:Destroy()
			slot.part:Destroy()
		end
	end)
end

------------------------------------------------------------------ snapshot
local frost: ImageLabel

local function captions(s: any): (string, string, string)
	if s.phase == "Depot" then
		return "NOW BOARDING", "FROSTLINE DEPOT", "DEPARTS"
	elseif s.phase == "Stop" then
		return "STANDING AT", string.upper(s.station or ""), "DEPARTS"
	elseif s.phase == "Hearing" then
		return "HEARING", "WHO DID IT?", "VOTES IN"
	elseif s.phase == "Ended" then
		return "SERVICE", "END OF THE LINE", "NEXT TRAIN"
	end
	return "NEXT STOP", string.upper(s.station or ""), "ARRIVES"
end

function Hud.snapshot(s: any)
	-- left behind: the signal lamp takes the ticket's and the tag's place
	local out = s.me ~= nil and s.me.status ~= "Active" and s.phase ~= "Ended" and s.phase ~= "Depot"
	if out ~= leftOut then
		leftOut = out
		ticket.Visible = not out
		tag.Visible = playing and not out
	end
	local a, b, c = captions(s)
	caption.Text = a .. (if s.blizzard then "  -  BLIZZARD" elseif s.aurora then "  -  AURORA NIGHT" else "")
	nameRow.set(string.sub(b, 1, 16))
	clockCaption.Text = c
	coalRow.set(string.format("%2d", math.min(99, math.floor(s.coalStock or 0))), true)
	foodRow.set(string.format("%2d", math.min(99, math.floor((s.food or 0) + (s.meat or 0)))), true)
	for i, dot in nodes do
		local leg = s.leg or 0
		local done = i < leg or (i == leg and s.phase == "Stop")
		dot.BackgroundColor3 = if done then P.Lacquer elseif i == leg then P.Red else P.Paper
	end
	-- ticket
	local me = s.me
	if me then
		local crew = Bus.me()
		local key = tostring(me.role)
			.. tostring(me.traitor)
			.. tostring(crew and crew.coat)
			.. tostring(crew and crew.name)
		if key ~= ticketKey then
			ticketKey = key
			Look.dress(ticket, if me.traitor then "ticketRed" else "ticket")
			local ink = if me.traitor then P.Cream else P.Ink
			roleName.TextColor3 = ink
			roleNote.TextColor3 = if me.traitor then P.BrassLight else Color3.fromRGB(96, 68, 52)
			local kind = ticket:FindFirstChild("Kind") :: TextLabel?
			if kind then
				kind.Text = if me.traitor then "SECRET ORDERS" else "ADMIT ONE"
				kind.TextColor3 = if me.traitor then P.Amber else Color3.fromRGB(150, 60, 50)
			end
			roleName.Text = if me.traitor then "Mutineer" else tostring(me.role)
			roleNote.Text = if me.traitor
				then "Posing as " .. tostring(me.role)
				else "Coat " .. tostring(crew and crew.coat or "-") .. ", tread " .. tostring(
					crew and crew.tread or "-"
				)
			for _, d in portrait:GetChildren() do
				if d:IsA("ViewportFrame") then
					d:Destroy()
				end
			end
			if not (crew and Hud.portrait(portrait, crew, 1.55)) then
				ticketKey = "" -- the figures are still being carved, so ask again with the next snapshot
			end
			if not Bus.title then
				Motion.pop(ticket, 0.25)
			end
		end
		kit.Visible = me.traitor == true
			and me.status == "Active"
			and s.phase ~= "Hearing"
			and s.phase ~= "Ended"
			and s.phase ~= "Depot"
		local hunted = false
		for _, m in s.crew do
			if m.mutineer and m.id ~= me.id then
				hunted = true
			end
		end
		strike.Visible = me.status == "Active" and (hunted or me.traitor == true)
	end
	showGoal(s)
	if s.phase ~= "Depot" then
		steam.have = 0
	end
end
-- The ticket is off the screen while the conductor deals a new one.
function Hud.hold()
	ticket.Visible = false
end
function Hud.deal()
	ticket.Visible = true
	Motion.pop(ticket, 0.3)
end

function Hud.steam(have: number, need: number)
	steam.have, steam.need = have, need
	if Bus.snap then
		showGoal(Bus.snap)
	end
end

-- A framed likeness of a crew member. zoom above 1 crops to head and shoulders.
function Hud.portrait(parent: GuiObject, crew: any, zoom: number?, yaw: number?): ViewportFrame?
	local fig =
		Crew.figure({ name = crew.name, coat = crew.coatId or 1, role = crew.role or "Conductor", tool = "" }, nil)
	if not fig then
		return nil
	end
	-- a habit's prop is parked out of sight and would throw the framing off
	if fig.parts.coin then
		fig.parts.coin:Destroy()
	end
	local z = zoom or 1
	if z > 1 then
		for _, k in { "legL", "legR" } do
			local p = fig.parts[k]
			if p then
				p:Destroy()
			end
		end
	end
	local v = Stage.show(parent, fig.model, {
		yaw = 180 + (yaw or 24),
		pitch = 4,
		zoom = if z > 1 then 1.18 else 1,
		ambient = Color3.fromRGB(150, 146, 168),
		light = Color3.fromRGB(255, 236, 206),
	})
	fig.model:Destroy()
	return v
end

------------------------------------------------------------------ every frame
local function cooldown(b: { b: TextButton, shade: Frame, time: TextLabel }, left: number)
	local on = left > 0
	if b.shade.Visible ~= on then
		b.shade.Visible = on
	end
	if on then
		local text = tostring(math.ceil(left))
		if b.time.Text ~= text then
			b.time.Text = text
		end
	end
end
local FLAME_COLD = Color3.fromRGB(110, 96, 90)
local longest = 1
local clockText = ""
local lastNeedleRot = -999
local lastHeat = -1
local lastFlameSize = -1
local lastEngineX = -1
local lastEngineY = -1
local lastAbilityReady: boolean? = nil
local lastAbilityText = ""
local lastFrostAlpha = 1
local lastMarkerText = ""
local lastMarkerArrowVis: boolean? = nil
local function step(dt: number)
	if Bus.title then
		return
	end
	local s = Bus.snap
	if not s then
		return
	end
	local now = os.clock()
	local age = Bus.age()
	-- needle with a little overshoot, trembling when the train runs
	local speed = s.speed or 0
	local goal = -120 + 240 * math.clamp((s.warmth or 0) / 100, 0, 1)
	if math.abs(goal - needleNow) > 0.05 or math.abs(needleSpeed) > 0.05 or speed > 0 then
		local stepDt = math.min(dt, 0.05)
		needleSpeed += ((goal - needleNow) * 40 - needleSpeed * 7) * stepDt
		needleNow += needleSpeed * stepDt
		local rot = needleNow + math.sin(now * 23) * 0.6 * math.clamp(speed / 40, 0, 1)
		if math.abs(rot - lastNeedleRot) > 0.02 then
			lastNeedleRot = rot
			needle.Rotation = rot
		end
	end
	local heat = math.clamp((s.firebox or 0) / 100, 0, 1)
	if math.abs(heat - lastHeat) > 0.005 then
		lastHeat = heat
		flame.TextColor3 = FLAME_COLD:Lerp(P.Flame, math.min(1, heat * 1.6))
	end
	local flameSize = math.floor(20 + 8 * heat + math.sin(now * 7) * heat + 0.5)
	if flameSize ~= lastFlameSize then
		lastFlameSize = flameSize
		flame.TextSize = flameSize
	end
	-- clock
	local left: number? = nil
	if s.phase == "Travel" then
		local v = math.max(speed, 1)
		left = if s.engineBroken
			then nil
			else (1 - (s.legProgress or 0)) * Config.Match.LegSeconds * (if v > 1
				then math.clamp(40 / v, 0.8, 3)
				else 1) - age
	elseif s.phaseLeft then
		left = s.phaseLeft - age
	end
	local text = if left and (left :: number) < 600 then Look.clock(left :: number) else "-:--"
	if text ~= clockText then
		clockText = text
		timeRow.set(text, true)
		local hot = s.phase ~= "Travel" and left ~= nil and left <= 10
		timeRow.color(if hot then P.Flame else P.Amber)
		if hot and not Bus.title then
			Sfx.play("tick")
		end
	end
	local leg = math.max(0, (s.leg or 1) - 1)
	local along = if s.phase == "Depot"
		then 0
		elseif s.phase == "Stop" then leg + 1
		else leg + math.clamp(s.legProgress or 0, 0, 1)
	local targetX = 30 + math.clamp(along / Config.Match.Legs, 0, 1) * ROUTE_W
	local targetY = 25 - math.abs(math.sin(now * 6)) * math.clamp(speed / 60, 0, 1) * 1.5
	if math.abs(targetX - lastEngineX) > 0.1 or math.abs(targetY - lastEngineY) > 0.05 or speed > 0 then
		local lerpAlpha = math.min(1, dt * 4)
		local nextPos = engine.Position:Lerp(UDim2.fromOffset(targetX, targetY), lerpAlpha)
		engine.Position = nextPos
		lastEngineX = nextPos.X.Offset
		lastEngineY = nextPos.Y.Offset
	end
	-- ability
	local me = s.me
	if me then
		local wait = math.max(0, (me.abilityLeft or 0) - (if me.abilityLeft > 0 then age else 0))
		local ready = wait <= 0
		if not ready or lastAbilityReady ~= true then
			longest = if ready then 1 else math.max(longest, wait)
			abilityBar.Size = UDim2.new(1 - wait / longest, if ready then -8 else 0, 1, -8)
		end
		if ready ~= lastAbilityReady then
			lastAbilityReady = ready
			abilityBar.BackgroundColor3 = if ready then P.Brass else P.BrassDark
			abilityName.TextColor3 = if ready then P.Ink else P.CreamDark
		end
		local nextAbilityText = if ready then tostring(me.roleAbility) else "Ready in " .. math.ceil(wait)
		if nextAbilityText ~= lastAbilityText then
			lastAbilityText = nextAbilityText
			abilityName.Text = nextAbilityText
		end
		if kit.Visible then
			local sab = math.max(0, (me.sabotageLeft or 0) - age)
			for _, k in { "Engine", "Brakes", "Poison" } do
				cooldown(kitButtons[k], sab)
			end
			cooldown(kitButtons["Cold snap"], math.max(0, (me.snapLeft or 0) - age))
		end
	end
	-- frost and marker
	local cold = math.clamp((s.freeze or 0) / (s.freezeLimit or 40), 0, 1)
	local chill = math.clamp((30 - (s.warmth or 100)) / 30, 0, 1) * 0.45
	local want = 1 - math.max(cold, chill)
	if math.abs(want - lastFrostAlpha) > 0.002 then
		local nextAlpha = lastFrostAlpha + (want - lastFrostAlpha) * math.min(1, dt * 2)
		if math.abs(want - nextAlpha) < 0.002 then
			nextAlpha = want
		end
		lastFrostAlpha = nextAlpha
		frost.ImageTransparency = nextAlpha
	end
	local cam = Workspace.CurrentCamera
	local showMarker = goalPos.Y > -400 and Bus.open == nil and tag.Visible and not Prompts.any()
	if marker.Visible ~= showMarker then
		marker.Visible = showMarker
	end
	if showMarker and cam then
		local char = Players.LocalPlayer.Character
		local hrp = char and char:FindFirstChild("HumanoidRootPart") :: BasePart?
		local from = if hrp then hrp.Position else cam.CFrame.Position
		local via = if hrp then wayTo(goalPos, from) else goalPos
		if (markerPart.Position - via).Magnitude > 0.01 then
			markerPart.Position = via
		end
		local d = (from - via).Magnitude + (goalPos - via).Magnitude
		local spot, angle = Track.place(via + Vector3.new(0, 2.2, 0), Vector2.new(60, 40), false)
		local marks = marker.Parent :: ScreenGui -- its corner is not 0, 0 on a notched phone
		-- never on top of the job tag (or the ticket, which sits under it on a phone)
		for _, block in { tag, ticket } do
			if block.Visible then
				local a, z = block.AbsolutePosition - marks.AbsolutePosition, block.AbsoluteSize
				if spot.X - 60 < a.X + z.X and spot.X + 60 > a.X and spot.Y - 40 < a.Y + z.Y and spot.Y + 48 > a.Y then
					spot = Vector2.new(a.X + z.X + 66, spot.Y)
				end
			end
		end
		marker.Position = UDim2.fromOffset(spot.X, spot.Y)
		local arrowVis = angle ~= nil
		if arrowVis ~= lastMarkerArrowVis then
			lastMarkerArrowVis = arrowVis
			markerArrow.Visible = arrowVis
		end
		if arrowVis then
			markerArrow.Rotation = angle :: number
		end
		local nextMarkerText = if d > 9 then math.floor(d) .. " paces" else ""
		if nextMarkerText ~= lastMarkerText then
			lastMarkerText = nextMarkerText
			markerText.Text = nextMarkerText
		end
		markerGem.Position = UDim2.new(0.5, 0, 0, 24 + (if angle then 0 else math.sin(now * 3.4) * 5))
	end
end

function Hud.shown(on: boolean, now: boolean?)
	-- the HUD slides off for full-screen moments, then back
	local out = {
		{ board, UDim2.new(0.5, 30, 0, 12), UDim2.new(0.5, 30, 0, -150) },
		{ route, UDim2.new(0.5, 54, 0, 113), UDim2.new(0.5, 54, 0, -60) },
	}
	for _, m in out do
		local goal = if on then m[2] else m[3]
		if now then
			(m[1] :: Frame).Position = goal :: UDim2
		else
			Motion.spring(m[1] :: Frame, { Position = goal }, 2.8, 0.78)
		end
	end
	local low = if on then 0 else 260
	local touch = Look.touch()
	local a = if touch then UDim2.fromOffset(10, 138) else UDim2.new(0, 22, 1, -22 + low)
	local b = if touch then UDim2.new(1, -20 + low * 2, 1, -128) else UDim2.new(1, -26, 1, -44 + low)
	if now then
		ticket.Position = a
		bells.Position = b
	else
		Motion.spring(ticket, { Position = a }, 2.8, 0.78)
		Motion.spring(bells, { Position = b }, 2.8, 0.78)
	end
	playing = on
	tag.Visible = on and not leftOut
	ticket.Visible = not leftOut
	slips.Visible = on
	if not on then
		marker.Visible = false
	end
end

function Hud.init()
	local back = Look.canvas("Glass", 2)
	Look.picture(back, "vignette", { Size = UDim2.fromScale(1, 1), ImageTransparency = 0.45 })
	frost = Look.picture(back, "frost", { Size = UDim2.fromScale(1, 1), ImageTransparency = 1 })
	canvas, hudGui = Look.canvas("Hud", 5)
	buildBoard()
	buildTicket()
	buildBells()
	slips = Look.frame(canvas, {
		Name = "Slips",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -18, 0, 74),
		Size = UDim2.fromOffset(384, 260),
	})
	buildTag()
	buildBanner()
	local function hands()
		local touch = Look.touch()
		bellAbility.Visible = touch
		-- the ability has its own round button on a phone, so the ticket ends above it and clears the job tag
		ability.Visible = not touch
		ticket.Size = UDim2.fromOffset(404, if touch then 100 else 154)
		portrait.Size = UDim2.fromOffset(104, if touch then 72 else 126)
	end
	hands()
	UserInputService:GetPropertyChangedSignal("TouchEnabled"):Connect(hands)
	UserInputService:GetPropertyChangedSignal("KeyboardEnabled"):Connect(hands)
	Screen.onLayout(function()
		if Screen.compact() then
			local k = math.min(0.62, (Screen.viewport().X - 380) / 760)
			for _, pair in
				{
					{ board, k },
					{ route, k },
					{ ticket, 0.62 },
					{ bells, 0.8 },
					{ tag, 0.72 },
					{ slips, 0.72 },
					{ banner, 0.62 },
				}
			do
				local f = pair[1] :: Frame
				local u = f:FindFirstChild("Small") :: UIScale? or Instance.new("UIScale")
				u.Name = "Small"
				u.Scale = pair[2] :: number
				u.Parent = f
			end
			route.Visible = false
		end
	end)
	RunService.Heartbeat:Connect(step)
end

return Hud
