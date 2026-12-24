--!strict
-- The yard between fights. Three things to press, one card about your machine, two counters.
local RunService = game:GetService("RunService")

local Art = require(script.Parent.Parent.Art)
local Box = require(script.Parent.Box)
local Doll = require(script.Parent.Doll)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Rig = require(script.Parent.Parent.Mech.Rig)
local Screen = require(script.Parent.Parent.Kit.Screen)
local Sfx = require(script.Parent.Parent.Kit.Sfx)

local Hub = {}
local rgb = Color3.fromRGB
local C = Enum.TextXAlignment.Center
local R = Enum.TextXAlignment.Right

Hub.OnMenu = function() end

local gui: ScreenGui
local purse: ScreenGui
local open = false
local mechId: number? = nil
local shownMech: number? = nil
local parts: { [string]: any } = {}
local profile: { [string]: any } = {}
local seen: { [string]: number } = {}

-- One counter: a slanted tag with an icon that takes the hit when something is earned.
local function counter(parent: Instance, x: number, w: number, icon: string, tint: Color3, name: string): TextLabel
	local f = Box.frame(
		parent,
		{ pos = UDim2.new(1, x, 0, 0), size = UDim2.fromOffset(w, 56), anchor = Vector2.new(1, 0), name = name }
	)
	Box.panel(f, "tag", {})
	local dot = Box.frame(
		f,
		{ pos = UDim2.fromOffset(20, 28), size = UDim2.fromOffset(46, 46), anchor = Vector2.new(0.5, 0.5), z = 3 },
		tint
	)
	Box.corner(dot, 23)
	Box.outline(dot, 4)
	local i = Icons.make(dot, icon, 26, rgb(27, 27, 32), true)
	i.AnchorPoint = Vector2.new(0.5, 0.5)
	i.Position = UDim2.fromScale(0.5, 0.5)
	i.ZIndex = 4
	return Box.text(f, {
		text = "0",
		px = 36,
		font = Art.Display,
		color = Art.White,
		x = R,
		z = 3,
		pos = UDim2.fromOffset(44, 0),
		size = UDim2.new(1, -66, 1, 0),
		name = "Value",
	})
end

function Hub.init(send: (string, { [string]: any }?) -> ())
	gui = Screen.layer("Hub", 8)
	gui.Enabled = false
	purse = Screen.layer("Purse", 34)
	purse.Enabled = false

	local money = Box.cluster(purse, Vector2.new(1, 0), UDim2.new(1, -30, 0, 22), 470, 60, 0.5, UDim2.new(1, -22, 0, 8))
	parts.scrap = counter(money, -210, 206, "gear", Art.Orange, "Scrap")
	parts.coins = counter(money, 0, 186, "circle-star", Art.Yellow, "Coins")

	-- my machine
	local card = Box.cluster(gui, Vector2.new(0, 1), UDim2.new(0, 28, 1, -26), 520, 176)
	parts.card = card
	Box.panel(card, "card", { size = UDim2.new(1, 8, 1, 10) })
	local art =
		Box.frame(card, { pos = UDim2.fromOffset(14, 14), size = UDim2.fromOffset(150, 148) }, rgb(250, 226, 170))
	Box.outline(art, 4)
	Box.bands(art, {}, 118, {
		{ Art.BlueDeep, 0.3 },
		{ Art.Blue, 0.55 },
		{ Art.Yellow, 0.62 },
		{ Art.White, 0.67 },
		{ rgb(250, 226, 170), 1 },
	})
	parts.art = Box.frame(card, { pos = UDim2.fromOffset(-14, -62), size = UDim2.fromOffset(206, 230), z = 4 })
	parts.name = Box.title(card, {
		text = "",
		px = 38,
		color = Art.White,
		fit = true,
		pos = UDim2.fromOffset(182, 10),
		size = UDim2.fromOffset(226, 50),
		z = 5,
	})
	parts.badge = Box.badge(card, "1", "RANK", Art.Red, {
		pos = UDim2.new(1, -14, 0, 12),
		size = UDim2.fromOffset(84, 84),
		anchor = Vector2.new(1, 0.24),
		rot = 9,
		z = 6,
	})
	parts.next = Box.text(
		card,
		{ text = "", px = 19, fit = true, pos = UDim2.fromOffset(184, 70), size = UDim2.fromOffset(300, 28), z = 5 }
	)
	parts.bar =
		Box.bar(card, { pos = UDim2.fromOffset(184, 104), size = UDim2.fromOffset(306, 26), z = 5 }, Art.Yellow, 8)
	parts.need = Box.text(card, {
		text = "",
		px = 19,
		color = rgb(70, 56, 44),
		pos = UDim2.fromOffset(184, 136),
		size = UDim2.fromOffset(306, 26),
		z = 5,
	})

	-- the three things to do
	local act = Box.cluster(gui, Vector2.new(1, 1), UDim2.new(1, -30, 1, -26), 560, 250, 0.7)
	parts.act = act
	parts.battle = Box.button(act, {
		text = "BATTLE",
		px = 62,
		color = "red",
		key = "B",
		pos = UDim2.fromScale(1, 1),
		size = UDim2.fromOffset(410, 118),
		anchor = Vector2.new(1, 1),
		name = "Battle",
		sound = "stamp",
		click = function()
			send("battle")
		end,
	})
	parts.garage = Box.button(act, {
		text = "BUILD",
		px = 38,
		color = "yellow",
		key = "G",
		pos = UDim2.fromScale(1, 0),
		size = UDim2.fromOffset(236, 84),
		anchor = Vector2.new(1, 0),
		name = "Garage",
		click = function()
			send("garage")
		end,
	})
	parts.menu = Box.button(act, {
		text = "SHOP",
		px = 30,
		color = "cream",
		key = "TAB",
		pos = UDim2.new(1, -254, 0, 0),
		size = UDim2.fromOffset(236, 84),
		anchor = Vector2.new(1, 0),
		name = "Menu",
		click = function()
			Hub.OnMenu()
		end,
	})
	parts.home = Box.button(act, {
		text = "GARAGE",
		px = 26,
		color = "cream",
		pos = UDim2.fromScale(0, 1),
		size = UDim2.fromOffset(134, 118),
		anchor = Vector2.new(0, 1),
		name = "Home",
		click = function()
			send("bay")
		end,
	})
	local new = Box.badge(parts.menu.root, "NEW", "", Art.Red, {
		pos = UDim2.fromScale(0.02, 0.04),
		size = UDim2.fromOffset(58, 58),
		anchor = Vector2.new(0.5, 0.5),
		rot = -12,
		z = 9,
	})
	new.Visible = false
	parts.new = new

	-- a world event, only while it is on
	local ev = Box.cluster(purse, Vector2.new(0.5, 0), UDim2.new(0.5, 0, 0, 24), 440, 58)
	Box.panel(ev, "tag-red", {})
	parts.event = ev
	parts.eventText = Box.text(ev, { text = "", px = 26, font = Art.Display, color = Art.White, x = C, z = 3 })
	ev.Visible = false

	local last = 0
	RunService.RenderStepped:Connect(function()
		if not open then
			return
		end
		local now = os.clock()
		-- the battle button breathes, and nudges after a while of nothing
		parts.battle.face.Rotation = math.sin(now * 1.6) * 0.5
		if now - last < 0.25 then
			return
		end
		last = now
		local r = Rig.get(mechId)
		if r and shownMech ~= mechId and #r.blocks > 0 then
			shownMech = mechId
			Box.clear(parts.art)
			Doll.portrait(parts.art, r.blocks, r.scheme, { yaw = 212, pitch = 4, zoom = 1.05, pose = 0.4 })
			Motion.enter(parts.art, 0.7, 4, 0.5)
		end
		Hub.clock()
	end)
end

local tucked = false
local clockBase, stormLeft, rampLeft = 0, 0, 0
function Hub.clock()
	local gone = os.clock() - clockBase
	local s, r = stormLeft - gone, rampLeft - gone
	local on = s > 0 or r > 0
	parts.event.Visible = on and open and not tucked
	if on then
		parts.eventText.Text = if s > 0 then `DOUBLE SCRAP  {Box.clock(s)}` else `BIGGER TITAN REWARDS  {Box.clock(r)}`
	end
end

local function money(key: string, v: number)
	local label = parts[key] :: TextLabel
	local was = seen[key] or v
	seen[key] = v
	if was == v then
		label.Text = Box.comma(v)
		return
	end
	Motion.count(label, was, v, 0.7, function(n: number): string
		return Box.comma(math.floor(n + 0.5))
	end)
	Motion.pop(label.Parent :: GuiObject, if v > was then 0.35 else 0.15)
	if v > was and purse.Enabled then
		Sfx.play("coin")
	end
end

-- Something in the box wants a look: a finished smelt, a weekly prize, a rental payout.
function Hub.wants(p: { [string]: any }): boolean
	local weekly = p.weekly
	local due = weekly and not weekly.claimed and (tonumber(weekly.wins) or 0) >= (tonumber(p.weeklyGoal) or 99)
	return p.refineStatus == "done" or due == true or (p.listing and (tonumber(p.listing.pending) or 0) > 0) == true
end

function Hub.updateProfile(p: { [string]: any })
	profile = p
	money("scrap", tonumber(p.scrap) or 0)
	money("coins", tonumber(p.coins) or 0)
	local rank = tonumber(p.rank) or 1
	local badge = parts.badge:FindFirstChild("Top", true) or parts.badge:FindFirstChildWhichIsA("TextLabel", true)
	if badge and badge:IsA("TextLabel") then
		badge.Text = tostring(rank)
	end
	local into, need = tonumber(p.xpInto) or 0, math.max(1, tonumber(p.xpNeed) or 1)
	parts.bar.set(into / need)
	local goal = p.goal :: { [string]: any }?
	parts.next.Text =
		`NEXT: {string.upper((string.split(tostring(if goal then goal.label else "Scrap cache"), " + "))[1])}`
	parts.need.Text = `{Box.comma(need - into)} XP to rank {rank + 1}`
	local slot = p.slots and p.slots[p.active or 1]
	parts.name.Text = string.upper(if slot then slot.name else "MY MECH")
	parts.new.Visible = Hub.wants(p)
	local w = p.world
	if w then
		clockBase = os.clock()
		stormLeft = if w.storm then tonumber(w.stormLeft) or 0 else 0
		rampLeft = if w.rampage then tonumber(w.rampageLeft) or 0 else 0
	end
	shownMech = nil
end

function Hub.profile(): { [string]: any }
	return profile
end

function Hub.setMech(id: number?)
	mechId = id
end

function Hub.purse(on: boolean)
	purse.Enabled = on
end

function Hub.isOpen(): boolean
	return open
end

-- Clear the desk while the box is open.
function Hub.tuck(on: boolean)
	tucked = on
	parts.event.Visible = false
	if not open then
		return
	end
	local y = if on then 340 else 0
	Motion.spring(parts.card, { Position = UDim2.fromOffset(0, y) }, 4.4, 0.8)
	Motion.spring(parts.act, { Position = UDim2.fromOffset(0, y) }, 4.4, 0.8)
end

function Hub.show(on: boolean)
	if on == open then
		return
	end
	open = on
	gui.Enabled = on
	parts.event.Visible = false
	if on then
		tucked = false
		-- These sit inside a cluster that already hugs its corner, so home is zero.
		Motion.stop(parts.card)
		Motion.stop(parts.act)
		parts.card.Position = UDim2.new()
		parts.act.Position = UDim2.new()
		Motion.enter(parts.card, 0.6, 3.6, 0.62)
		local homes = { UDim2.new(1, -254, 0, 0), UDim2.fromScale(1, 0), UDim2.fromScale(1, 1), UDim2.fromScale(0, 1) }
		for i, b in { parts.menu, parts.garage, parts.battle, parts.home } do
			local home = homes[i]
			b.root.Position = home + UDim2.fromOffset(0, 300)
			task.delay(i * 0.05, function()
				Motion.spring(b.root, { Position = home }, 3.8, 0.62)
			end)
		end
	end
end

return Hub
