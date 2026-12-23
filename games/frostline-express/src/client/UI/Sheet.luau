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
	local gui: ScreenGui? = nil
	local dim: TextButton? = nil
	local body: Frame? = nil
	local sheet: Sheet? = nil
	local head = o.head or 0
	local home = UDim2.new(0.5, 0, 0.5, head / 2)
	local built = false
	local turn = 0

	local function ensure()
		if built then
			return
		end
		built = true
		local root, createdGui = Look.canvas(o.name, 20)
		gui = createdGui
		createdGui.Enabled = false
		local createdDim = Instance.new("TextButton")
		createdDim.Name = "Dim"
		createdDim.Text = ""
		createdDim.AutoButtonColor = false
		createdDim.BorderSizePixel = 0
		createdDim.BackgroundColor3 = Color3.fromRGB(8, 10, 26)
		createdDim.BackgroundTransparency = 1
		createdDim.Size = UDim2.fromScale(1, 1)
		createdDim.Parent = root
		dim = createdDim
		local createdBody = Look.frame(root, {
			Name = "Body",
			AnchorPoint = Vector2.new(0.5, 0.5),
			Position = UDim2.fromScale(0.5, 0.5),
			Size = UDim2.fromOffset(o.w, o.h),
		})
		createdBody.Active = true
		body = createdBody
		Look.fit(createdBody, o.w + 40, o.h + 40 + head, 1.15)
		if o.plate then
			Look.dress(createdBody, o.plate)
		end
		local close = Look.button(createdBody, nil, {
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
		local createdSheet: Sheet = { body = createdBody, root = root, close = close }
		sheet = createdSheet
		if not o.sticky then
			createdDim.Activated:Connect(function()
				Bus.close(o.name)
			end)
		end
		if o.build then
			o.build(createdSheet)
		end
	end

	Bus.overlays[o.name] = {
		sticky = o.sticky,
		show = function()
			turn += 1
			ensure()
			local currentGui = gui :: ScreenGui
			local currentDim = dim :: TextButton
			local currentBody = body :: Frame
			local currentSheet = sheet :: Sheet
			currentGui.Enabled = true
			blur.Enabled = true
			Motion.tween(blur, 0.25, { Size = 16 })
			Motion.tween(currentDim, 0.25, { BackgroundTransparency = 0.42 })
			if o.refresh then
				o.refresh(currentSheet)
			end
			currentBody.Position = UDim2.fromScale(0.5, 1.15)
			currentBody.Rotation = o.tilt or -3
			Motion.spring(currentBody, { Position = home }, 3.6, 0.78)
			Motion.spring(currentBody, { Rotation = 0 }, 3, 0.6)
			Sfx.play(o.sound or "page")
		end,
		hide = function()
			if not built then
				return
			end
			turn += 1
			local mine = turn
			local currentGui = gui :: ScreenGui
			local currentDim = dim :: TextButton
			local currentBody = body :: Frame
			Motion.tween(blur, 0.2, { Size = 0 })
			Motion.tween(currentDim, 0.2, { BackgroundTransparency = 1 })
			Motion.stop(currentBody)
			Motion.tween(
				currentBody,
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
					currentGui.Enabled = false
					if not Bus.open then
						blur.Enabled = false
					end
				end
			end)
		end,
	}
end

return Sheet
