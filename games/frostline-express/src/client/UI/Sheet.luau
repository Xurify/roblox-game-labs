--!strict
-- Sheet: how every full screen arrives. The night behind goes soft, the object is set down in front of you.
local Lighting = game:GetService("Lighting")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local P = Look.P

local Sheet = {}
export type Sheet = { body: Frame, root: Frame, close: TextButton }

local blur = Instance.new("BlurEffect")
blur.Name = "SheetBlur"
blur.Size = 0
blur.Enabled = false
blur.Parent = Lighting

type Opts = {
	name: string,
	plate: string?,
	w: number,
	h: number,
	head: number?, -- how far tabs or signs stick out above the sheet
	key: string?,
	sticky: boolean?,
	sound: string?,
	tilt: number?,
	build: ((Sheet) -> ())?,
	refresh: ((Sheet) -> ())?,
	closed: (() -> ())?,
}

function Sheet.new(o: Opts)
	local root, gui = Look.canvas(o.name, 20)
	gui.Enabled = false
	local dim = Instance.new("TextButton")
	dim.Name = "Dim"
	dim.Text = ""
	dim.AutoButtonColor = false
	dim.BorderSizePixel = 0
	dim.BackgroundColor3 = Color3.fromRGB(8, 10, 26)
	dim.BackgroundTransparency = 1
	dim.Size = UDim2.fromScale(1, 1)
	dim.Parent = root
	local body = Look.frame(root, {
		Name = "Body",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		Size = UDim2.fromOffset(o.w, o.h),
	})
	body.Active = true
	local head = o.head or 0
	Look.fit(body, o.w + 40, o.h + 40 + head, 1.15)
	local home = UDim2.new(0.5, 0, 0.5, head / 2)
	if o.plate then
		Look.dress(body, o.plate)
	end
	local close = Look.button(body, nil, {
		Name = "Close",
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.new(1, -14, 0, 14),
		Size = UDim2.fromOffset(60, 60),
		ZIndex = 30,
		Visible = not o.sticky,
	}, function()
		Bus.close(o.name)
	end)
	Look.picture(close, "knobRed", { Size = UDim2.fromScale(1, 1), ZIndex = 30 })
	Look.icon(
		close,
		"x-small",
		32,
		P.Cream,
		{ AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.48), ZIndex = 31 }
	)
	if o.key then
		Look.key(close, o.key, { Position = UDim2.fromOffset(40, 38), ZIndex = 32 })
	end
	local sheet: Sheet = { body = body, root = root, close = close }
	if not o.sticky then
		dim.Activated:Connect(function()
			Bus.close(o.name)
		end)
	end
	local built = false
	local turn = 0
	Bus.overlays[o.name] = {
		sticky = o.sticky,
		show = function()
			turn += 1
			gui.Enabled = true
			blur.Enabled = true
			Motion.tween(blur, 0.25, { Size = 16 })
			Motion.tween(dim, 0.25, { BackgroundTransparency = 0.42 })
			if not built then
				built = true
				if o.build then
					o.build(sheet)
				end
			end
			if o.refresh then
				o.refresh(sheet)
			end
			body.Position = UDim2.fromScale(0.5, 1.15)
			body.Rotation = o.tilt or -3
			Motion.spring(body, { Position = home }, 3.6, 0.78)
			Motion.spring(body, { Rotation = 0 }, 3, 0.6)
			Sfx.play(o.sound or "page")
		end,
		hide = function()
			turn += 1
			local mine = turn
			Motion.tween(blur, 0.2, { Size = 0 })
			Motion.tween(dim, 0.2, { BackgroundTransparency = 1 })
			Motion.stop(body)
			Motion.tween(
				body,
				0.2,
				{ Position = UDim2.fromScale(0.5, 1.3) },
				Enum.EasingStyle.Quad,
				Enum.EasingDirection.In
			)
			Sfx.play("back")
			if o.closed then
				o.closed()
			end
			task.delay(0.22, function()
				if mine == turn then
					gui.Enabled = false
					if not Bus.open then
						blur.Enabled = false
					end
				end
			end)
		end,
	}
	return sheet
end

return Sheet
