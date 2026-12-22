--!strict
-- Haul: the last page of a voyage. A torn comic page slams in, the loot counts up and flies to the purse.
local RunService = game:GetService("RunService")
local Client = script.Parent.Parent
local Motion = require(Client.Kit.Motion)
local Sfx = require(Client.Kit.Sfx)
local Stage = require(Client.Kit.Stage)
local Theme = require(Client.Theme)
local Corsairs = require(Client.Look.Corsairs)
local Page = require(script.Parent.Page)
local PortHud = require(script.Parent.PortHud)
local C = Theme.C

local Haul = {}
Haul.open = false

local canvas: Frame
local sail: () -> ()
local pending: any = nil

function Haul.create(parent: Frame, setSail: () -> ())
	canvas = parent
	sail = setSail
end

-- icons hop out of the page and land in the purse
local function fly(from: Vector2, icon: string, n: number)
	local target = PortHud.coinTarget(icon)
	if not target then
		return
	end
	local k = canvas:FindFirstChildOfClass("UIScale") :: UIScale?
	local s = if k then k.Scale else 1
	local origin = canvas.AbsolutePosition
	for i = 1, n do
		task.delay(i * 0.05, function()
			local im = Theme.icon(canvas, icon, 40, { AnchorPoint = Vector2.new(0.5, 0.5), ZIndex = 60 })
			local a = (from - origin) / s
			local mid = a + Vector2.new(math.random(-130, 130), math.random(-170, -60))
			local t0 = os.clock()
			local c: RBXScriptConnection
			c = RunService.RenderStepped:Connect(function()
				local t = math.min(1, (os.clock() - t0) / 0.7)
				local b = (target.AbsolutePosition + target.AbsoluteSize / 2 - origin) / s
				local e = t * t * (3 - 2 * t)
				local p = a:Lerp(mid, e):Lerp(mid:Lerp(b, e), e)
				im.Position = UDim2.fromOffset(p.X, p.Y)
				im.Rotation = t * 260
				if t >= 1 then
					c:Disconnect()
					im:Destroy()
					Motion.pop(target, 1.2)
					Sfx.play("ui_coin", { pitch = 0.9 + i * 0.05, vol = 0.6 })
				end
			end)
		end)
	end
end

function Haul.level(data: any)
	if Haul.open then
		pending = data
		return
	end
	local box = Theme.frame(canvas, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.3),
		Size = UDim2.fromOffset(560, 300),
		ZIndex = 40,
	})
	Page.sunburst(box, C.saffron, 460, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = 40,
	})
	Theme.letter(box, "RENOWN " .. tostring(data.level or 2), 84, C.cream, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.45),
		Size = UDim2.fromScale(1, 0.4),
		Rotation = -4,
		ZIndex = 42,
	}, 9, 7)
	if data.unlock then
		local text = tostring(data.unlock)
		Page.caption(box, text, 26, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0.66),
			ZIndex = 43,
		})
	end
	Motion.enter(box, 0.2, 3.4, 0.45)
	Motion.shake(0.3)
	Sfx.sting({ { 0, 0 }, { 0.1, 4 }, { 0.2, 7 }, { 0.32, 12 } }, 0.7, 0.4)
	task.delay(2.8, function()
		Motion.tween(
			box,
			0.3,
			{ Position = UDim2.fromScale(0.5, -0.4) },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.wait(0.35)
		box:Destroy()
	end)
end

function Haul.show(data: any)
	if Haul.open then
		return
	end
	Haul.open = true
	local won = data.outcome == "extracted"
	local live = true
	local dim = Theme.frame(canvas, {
		Size = UDim2.fromScale(1, 1),
		BackgroundColor3 = if won then C.skyDeep else C.plumDeep,
		BackgroundTransparency = 1,
		Active = true,
		ZIndex = 20,
	})
	Motion.tween(dim, 0.25, { BackgroundTransparency = 0.35 })
	Theme.tone(dim, C.ink, 0.6, { Size = UDim2.fromScale(1, 1), ZIndex = 20 })
	local page = Theme.panel(dim, "box2", C.cream, {
		Name = "HaulPage",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.53),
		Size = UDim2.fromOffset(1080, 640),
		ZIndex = 21,
	})
	-- left: the captain in front of a sunburst
	local pic, holder = Page.picture(page, if won then C.saffron else C.plum, {
		Position = UDim2.fromOffset(34, 34),
		Size = UDim2.fromOffset(410, 566),
		ZIndex = 22,
	})
	Page.sunburst(pic, if won then C.sun else C.plumDeep, 560, {
		Position = UDim2.fromScale(0.46, 0.45),
		Size = UDim2.fromOffset(440, 560),
	})
	local m = Corsairs.portrait("captain")
	if m then
		local s = Stage.show(holder, m, { yaw = 200, pitch = 4, zoom = 1.02, spin = 0 })
		m:Destroy()
		local _ = s
	end
	local haul = data.banked or {}
	local empty = (haul.scrap or 0) + (haul.cores or 0) + (haul.rawGlass or 0) <= 0
	local title = if not won then "SHIPWRECKED!" elseif empty then "HOME, HOLD EMPTY" else "HOME WITH THE HAUL!"
	Theme.letter(page, title, if won then 58 else 74, if won then C.coral else C.plum, {
		Position = UDim2.fromOffset(470, 34),
		Size = UDim2.fromOffset(580, 84),
		Rotation = -2,
		ZIndex = 24,
	}, 7, 5)
	local b = haul
	local rows = {
		{ "scrap", "Scrap", b.scrap or 0 },
		{ "core", "Cores", b.cores or 0 },
		{ "glass", "Raw glass", b.rawGlass or 0 },
		{ "relic", "Relics", if typeof(b.relics) == "table" then #b.relics else tonumber(b.relics) or 0 },
	}
	for i, r in rows do
		local row = Theme.panel(page, "thin", if i % 2 == 1 then C.paper else C.white, {
			Position = UDim2.fromOffset(470 + ((i - 1) % 2) * 288, 138 + math.floor((i - 1) / 2) * 112),
			Size = UDim2.fromOffset(276, 100),
			ZIndex = 22,
		})
		local ic = Theme.icon(row, r[1] :: string, 62, {
			AnchorPoint = Vector2.new(0, 0.5),
			Position = UDim2.new(0, 16, 0.5, 0),
			ZIndex = 23,
		})
		local num = Theme.text(row, "0", 42, C.ink, {
			FontFace = Theme.Display,
			Position = UDim2.fromOffset(92, 14),
			Size = UDim2.fromOffset(170, 44),
			ZIndex = 23,
		})
		Theme.text(row, r[2] :: string, 20, C.plum, {
			Position = UDim2.fromOffset(92, 58),
			Size = UDim2.fromOffset(170, 24),
			ZIndex = 23,
		})
		Motion.scaleOf(row).Scale = 0
		task.delay(0.35 + i * 0.18, function()
			if not live then
				return
			end
			Motion.enter(row, 0.4, 4.5, 0.55)
			Sfx.play("ui_stamp", { pitch = 0.9 + i * 0.08, vol = 0.5 })
			local v = r[3] :: number
			if v <= 0 then
				-- nothing of this kind aboard: leave the box faint
				ic.ImageTransparency = 0.65
				num.Text = "none"
				num.TextTransparency = 0.45
				num.TextSize = 28
			end
			if v > 0 then
				Motion.count(num, 0, v, 0.8, Theme.number)
				if i < 4 then
					task.delay(0.5, function()
						if live then
							fly(
								ic.AbsolutePosition + ic.AbsoluteSize / 2,
								r[1] :: string,
								math.clamp(math.ceil(v / 20), 2, 8)
							)
						end
					end)
				end
			end
		end)
	end
	local bonus = tonumber(data.bonusFrac) or 0
	task.delay(1.4, function()
		if not live then
			return
		end
		if won and bonus > 0 then
			Page.stamp(page, string.format("CREW +%d%%", math.floor(bonus * 100 + 0.5)), C.leaf, {
				Position = UDim2.fromOffset(280, 500),
				Rotation = -9,
				ZIndex = 30,
			}, true)
		elseif not won then
			Page.stamp(page, "HALF THE HOLD LOST", C.coral, {
				Position = UDim2.fromOffset(190, 500),
				Rotation = -7,
				ZIndex = 30,
			}, true)
		end
	end)
	-- renown
	local rn = data.renown or {}
	Theme.text(page, string.format("Renown %d", tonumber(rn.level) or 1), 28, C.ink, {
		FontFace = Theme.Display,
		Position = UDim2.fromOffset(474, 376),
		Size = UDim2.fromOffset(280, 32),
		ZIndex = 23,
	})
	Theme.text(page, string.format("+%d XP", tonumber(data.xp) or 0), 24, C.skyDeep, {
		Position = UDim2.fromOffset(760, 378),
		Size = UDim2.fromOffset(270, 30),
		TextXAlignment = Enum.TextXAlignment.Right,
		ZIndex = 23,
	})
	local track = Theme.panel(page, "bar", C.ink, {
		Position = UDim2.fromOffset(470, 412),
		Size = UDim2.fromOffset(564, 42),
		ZIndex = 22,
	})
	local fill = Theme.frame(track, {
		Position = UDim2.fromOffset(9, 9),
		Size = UDim2.new(0, 0, 1, -18),
		BackgroundColor3 = C.sky,
		BackgroundTransparency = 0,
		ZIndex = 23,
	})
	task.delay(1.2, function()
		Motion.tween(fill, 0.9, { Size = UDim2.new(math.clamp(tonumber(rn.progress) or 0, 0, 1), -18, 1, -18) })
	end)
	local nxt = rn.nextUnlock
	local label = if typeof(nxt) == "table" then tostring(nxt.unlock or nxt.name or "") else tostring(nxt or "")
	if label ~= "" then
		Theme.text(page, "Next: " .. label, 20, C.plum, {
			Position = UDim2.fromOffset(474, 458),
			Size = UDim2.fromOffset(560, 28),
			ZIndex = 23,
		})
	end
	local function close()
		if not live then
			return
		end
		live = false
		Sfx.play("ui_close")
		Motion.tween(dim, 0.22, { BackgroundTransparency = 1 })
		Motion.tween(
			page,
			0.24,
			{ Position = UDim2.fromScale(0.5, 1.6), Rotation = 7 },
			Enum.EasingStyle.Quad,
			Enum.EasingDirection.In
		)
		task.delay(0.26, function()
			dim:Destroy()
			Haul.open = false
			if pending then
				local p = pending
				pending = nil
				Haul.level(p)
			end
		end)
	end
	local function again()
		if live then
			close()
			sail()
		end
	end
	Theme.button(page, {
		text = "BACK TO PORT",
		size = UDim2.fromOffset(240, 82),
		color = C.paper,
		textColor = C.ink,
		textSize = 24,
		props = { Name = "HaulBack", Position = UDim2.fromOffset(470, 518), ZIndex = 24 },
	}, close)
	Theme.button(page, {
		text = "SAIL AGAIN",
		size = UDim2.fromOffset(310, 92),
		color = C.coral,
		textColor = C.cream,
		textSize = 34,
		key = "F",
		props = { Name = "HaulSail", Position = UDim2.fromOffset(726, 510), ZIndex = 24 },
	}, again)
	Haul.again = again
	page.Rotation = 6
	Motion.enter(page, 0.6, 3.6, 0.55)
	Motion.spring(page, { Rotation = -1 }, 3, 0.45)
	Sfx.play("ui_page")
	if won then
		Sfx.sting({ { 0.1, 0 }, { 0.25, 4 }, { 0.4, 7 }, { 0.6, 12 } }, 0.6, 0.3)
	else
		Sfx.sting({ { 0.1, 3 }, { 0.35, 0 }, { 0.6, -5 } }, 0.6, 0.4)
	end
	Haul.close = close
end

Haul.close = (nil :: any) :: () -> ()
Haul.again = (nil :: any) :: () -> ()

return Haul
