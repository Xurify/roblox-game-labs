--!strict
-- The iron plaque: every round ends on one of these. Three beats and out:
-- why it went that way, the number, and the one thing to do next.
local Kit = script.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Sound = require(script.Parent.Sound)
local UI = require(script.Parent.UI)

local P, C = UI.P, UI.C
local V2 = Vector2.new

local Result = {}

export type Row = { icon: string, tone: string, text: string, sub: string?, value: string? }
export type Action = { text: string, key: string, code: Enum.KeyCode, pad: Enum.KeyCode, fn: () -> () }
export type Spec = {
	side: string, -- "left" | "mid"
	caption: string,
	rows: { Row },
	number: number,
	decimals: number,
	unit: string,
	verdict: string,
	good: boolean, -- a new best gets the fanfare
	nextName: string,
	nextValue: string,
	small: string?, -- one quiet line, e.g. what was kept
	primary: Action,
	secondary: Action?,
}

local layer: ScreenGui? = nil
local box: Frame? = nil
local live: Spec? = nil
local token = 0
Result.onOpen = function(_side: string) end :: (string) -> ()
Result.onClose = function(_side: string) end :: (string) -> ()

function Result.isOpen(): boolean
	return live ~= nil
end

function Result.close()
	local b, spec = box, live
	if not b or not spec then
		return
	end
	token += 1
	box, live = nil, nil
	Motion.tween(
		b,
		0.18,
		{ Position = b.Position - UDim2.fromScale(0, 1.1) },
		Enum.EasingStyle.Quad,
		Enum.EasingDirection.In
	)
	task.delay(0.2, function()
		b:Destroy()
	end)
	Result.onClose(spec.side)
end

local function press(a: Action)
	Result.close()
	a.fn()
end

-- Keyboard and gamepad. Returns true when the key belonged to the plaque.
function Result.key(code: Enum.KeyCode): boolean
	local spec = live
	if not spec then
		return false
	end
	for _, a in { spec.primary, spec.secondary :: any } do
		if a and (code == a.code or code == a.pad) then
			press(a)
			return true
		end
	end
	return false
end

local function fmt(n: number, decimals: number): string
	return string.format("%." .. decimals .. "f", n)
end

function Result.show(spec: Spec)
	if box then
		box:Destroy()
	end
	token += 1
	local my = token
	live = spec
	if not layer then
		layer = UI.screen("Result", 45)
	end
	local W = 456
	local rows = #spec.rows
	local H = 226 + rows * 66 + 70 + 84 + (if spec.secondary then 58 else 0) + (if spec.small then 28 else 0)
	local mid = spec.side == "mid"
	local home = if mid then UDim2.fromScale(0.5, 0.5) else UDim2.new(0, 26, 0.5, 0)
	local f = UI.group(layer :: any, UDim2.fromOffset(W, H), home, V2(if mid then 0.5 else 0, 0.5))
	box = f
	Screen.autoScale(f, 0.5)
	Result.onOpen(spec.side)
	-- hung on two chains
	for _, x in { 70, W - 70 } do
		for i = 0, 11 do
			local link = UI.group(f, UDim2.fromOffset(10, 20), UDim2.fromOffset(x, -10 - i * 15), V2(0.5, 1))
			UI.corner(link, 6)
			UI.stroke(link, if i % 2 == 0 then P.IronPale else P.Iron, 3)
		end
	end
	local plate = UI.plate(f, "iron", UDim2.fromScale(1, 1))
	f.Position = home - UDim2.fromScale(0, 1.1)
	Motion.spring(f, { Position = home }, 2.7, 0.6)
	f.Rotation = 3
	Motion.spring(f, { Rotation = 0 }, 1.8, 0.25)
	Sfx.play("clangUi")

	local y = 20
	UI.label(plate, spec.caption, 22, P.BoneDim, {
		face = "display",
		size = UDim2.new(1, -40, 0, 26),
		pos = UDim2.fromOffset(20, y),
	})
	y += 28
	local num = UI.label(plate, "", 116, P.Molten, {
		size = UDim2.new(1, 0, 0, 112),
		pos = UDim2.fromOffset(0, y),
		stamp = true,
	})
	y += 112
	local verdict = UI.label(plate, spec.verdict, 24, if spec.good then P.Molten else P.Bone, {
		face = "text",
		size = UDim2.new(1, -40, 0, 30),
		pos = UDim2.fromOffset(20, y),
	})
	verdict.TextTransparency = 1
	y += 40
	local tags: { Frame } = {}
	for _, r in spec.rows do
		local color = (C :: any)[r.tone] or P.Bone
		local tag = UI.plate(plate, "tag", UDim2.new(1, -44, 0, 60), UDim2.fromOffset(22, y))
		UI.icon(tag, r.icon, 32, color, UDim2.new(0, 32, 0.5, -1))
		local room = if r.value then 150 else 74
		UI.label(tag, r.text, 22, P.Bone, {
			face = "text",
			x = "left",
			size = UDim2.new(1, -room, 0, if r.sub then 28 else 56),
			pos = UDim2.fromOffset(58, if r.sub then 5 else 1),
			wrap = r.sub == nil,
		})
		if r.sub then
			UI.label(tag, r.sub, 18, P.BoneDim, {
				face = "text",
				x = "left",
				size = UDim2.new(1, -room, 0, 22),
				pos = UDim2.fromOffset(58, 31),
			})
		end
		if r.value then
			UI.label(tag, r.value, 28, color, {
				face = "display",
				x = "right",
				size = UDim2.new(0, 110, 1, -4),
				pos = UDim2.new(1, -124, 0, 0),
			})
		end
		tag.Visible = false
		table.insert(tags, tag)
		y += 66
	end
	y += 4
	local rung = UI.plate(plate, "bone", UDim2.new(1, -44, 0, 58), UDim2.fromOffset(22, y))
	UI.icon(rung, "trophy", 30, P.EmberDeep, UDim2.new(0, 32, 0.5, -1))
	UI.label(rung, spec.nextName, 23, Color3.fromRGB(84, 34, 26), {
		face = "display",
		x = "left",
		size = UDim2.new(1, -180, 1, -4),
		pos = UDim2.fromOffset(60, 0),
	})
	UI.label(rung, spec.nextValue, 28, P.EmberDeep, {
		face = "display",
		x = "right",
		size = UDim2.new(0, 130, 1, -4),
		pos = UDim2.new(1, -148, 0, 0),
	})
	rung.Visible = false
	y += 66
	if spec.small then
		UI.label(plate, spec.small, 19, P.BoneDim, {
			face = "text",
			size = UDim2.new(1, -40, 0, 26),
			pos = UDim2.fromOffset(20, y - 4),
		})
		y += 28
	end
	local first = UI.hot(plate, spec.primary.text, UDim2.new(1, -44, 0, 68), function()
		press(spec.primary)
	end, { key = spec.primary.key, px = 30, pos = UDim2.fromOffset(22, y) })
	first.root.Visible = false
	y += 78
	local second = nil
	if spec.secondary then
		local s = spec.secondary
		second = UI.cold(plate, s.text, UDim2.new(1, -120, 0, 48), function()
			press(s)
		end, { key = s.key, px = 21, pos = UDim2.fromOffset(60, y) })
		second.root.Visible = false
	end

	local function beat(t: number, fn: () -> ())
		task.delay(t, function()
			if token == my then
				fn()
			end
		end)
	end
	-- beat 1: the reason
	for i, tag in tags do
		beat(0.28 + i * 0.26, function()
			tag.Visible = true
			Motion.enter(tag, 0.5, 3.4, 0.62)
			Sfx.play("strike", { vol = 0.4, pitch = 1.1 + i * 0.12 })
		end)
	end
	-- beat 2: the number
	local t2 = 0.5 + rows * 0.26
	beat(t2, function()
		local t0 = os.clock()
		while token == my do
			local k = math.min(1, (os.clock() - t0) / 0.42)
			num.Text = fmt(spec.number * (1 - (1 - k) ^ 2), spec.decimals) .. spec.unit
			if k >= 1 then
				break
			end
			task.wait()
		end
		if token ~= my then
			return
		end
		Motion.pop(num, 0.22)
		Motion.shake(0.16)
		UI.sparks(UI.center(num), if spec.good then 34 else 14, 1.1)
		Sfx.play("stamp")
		if spec.good then
			Sound.fanfare(true)
		end
		Motion.tween(verdict, 0.12, { TextTransparency = 0 })
	end)
	-- beat 3: the next thing
	beat(t2 + 0.75, function()
		rung.Visible = true
		Motion.enter(rung, 0.5, 3.4, 0.6)
		Sfx.play("tapUi", { pitch = 1.3 })
		first.root.Visible = true
		Motion.enter(first.root, 0.6, 3, 0.55)
		if second then
			second.root.Visible = true
		end
	end)
end

return Result
