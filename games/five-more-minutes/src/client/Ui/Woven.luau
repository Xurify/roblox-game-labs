--!strict
--[[ Woven labels, the one way this game writes a word. Five states: coming, resting, touched, pressed, going.
  local l = Woven.new(parent, { tall = 58, size = 33, key = "E"?, mark = colour?, cloth = colour?, ink = colour? })
  l.say(text)            l.key(text?)         l.come(from?) / l.go()         l.frame, l.here
  Woven.font(weight?)    Woven.text(parent, size, colour)                    letters without a label
Letters are Josefin Sans: drawn after signs of the 1920s, when names were woven into clothes; its figures cannot be mixed up. ]]
local TextService = game:GetService("TextService")

local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sew = require(script.Parent.Sew)

local Woven = {}

function Woven.font(weight: Enum.FontWeight?): Font
	return Font.new("rbxasset://fonts/families/JosefinSans.json", weight or Enum.FontWeight.Bold)
end

function Woven.text(parent: Instance, size: number, colour: Color3): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.FontFace = Woven.font()
	t.TextSize = size
	t.TextColor3 = colour
	t.Text = ""
	t.Parent = parent
	return t
end

local widths: { [string]: number } = {}
-- Never waits: the first time a guess may come back, and `late` is called as soon as the letters are measured.
local function width(text: string, size: number, late: () -> ()): number
	local key = size .. text
	local w = widths[key]
	if not w then
		w = #text * size * 0.52
		local p = Instance.new("GetTextBoundsParams")
		p.Text, p.Size, p.Font, p.Width = text, size, Woven.font(), 2000
		local waited = false
		task.spawn(function()
			local ok, v = pcall(function()
				return TextService:GetTextBoundsAsync(p)
			end)
			if ok then
				widths[key] = v.X
				if waited then
					late()
				end
			end
		end)
		waited = true
		w = widths[key] or w
	end
	return w
end

export type Options = {
	tall: number,
	size: number,
	key: string?,
	mark: Color3?,
	cloth: Color3?,
	ink: Color3?,
	name: string?,
	tilt: number?,
	pivot: Vector2?,
}
export type Label = {
	frame: Frame,
	face: ImageLabel,
	words: TextLabel,
	say: (string) -> (),
	key: (string?) -> (),
	come: (Vector2?) -> (),
	go: () -> (),
	here: boolean,
	wide: number,
}

function Woven.new(parent: Instance, o: Options): Label
	local tall = o.tall
	local cloth, mark = o.cloth or Sew.cream, o.mark or Sew.red
	local piece = Sew.label(cloth:ToHex() .. mark:ToHex(), tall, cloth, mark)
	local frame = Instance.new("Frame")
	frame.Name = o.name or "Label"
	frame.BackgroundTransparency = 1
	frame.AnchorPoint = Vector2.new(0.5, 0.5)
	frame.Size = UDim2.fromOffset(100, tall)
	frame.Visible = false
	local scale = Instance.new("UIScale")
	scale.Parent = frame
	local tilt = o.tilt or 0
	frame.Rotation = tilt
	local face = Instance.new("ImageLabel")
	face.Name = "Cloth"
	Sew.on(face, piece)
	face.AnchorPoint = Vector2.new(0.5, 0.5)
	face.Position = UDim2.fromScale(0.5, 0.5)
	face.Size = UDim2.new(1, piece.pad * 2, 1, piece.pad * 2)
	face.Parent = frame
	local words = Woven.text(frame, o.size, o.ink or Sew.night)
	words.Name = "Words"
	words.Position = UDim2.fromOffset(0, math.floor(o.size * 0.09))
	words.Size = UDim2.fromScale(1, 1)
	local weave = Instance.new("ImageLabel")
	weave.Name = "Weave"
	Sew.on(weave, Sew.threads())
	weave.ScaleType = Enum.ScaleType.Tile
	weave.TileSize = UDim2.fromOffset(8, 17)
	weave.AnchorPoint = Vector2.new(0.5, 0.5)
	weave.Position = UDim2.fromScale(0.5, 0.5)
	weave.Size = UDim2.new(1, -30, 1, -22)
	weave.ZIndex = 3
	weave.Parent = frame

	local tab: Frame? = nil
	local letter: TextLabel? = nil
	local l: Label
	local text, key = "", o.key
	local function fit()
		if letter and tab and key then
			local k = math.max(tall * 0.62, width(key, o.size * 0.86, fit) + 14)
			tab.Size = UDim2.fromOffset(k, tall * 0.62)
		end
		local extra = if key and tab then tab.Size.X.Offset + 4 else 0
		local w = math.ceil(width(text, o.size, fit)) + 46 + extra
		l.wide = w
		frame.Size = UDim2.fromOffset(w, tall)
		words.Position = UDim2.fromOffset(extra, math.floor(o.size * 0.09))
		words.Size = UDim2.new(1, -extra, 1, 0)
		if tab then
			tab.Visible = key ~= nil
		end
	end
	local function setKey(k: string?)
		if k == key and (k == nil or tab) then
			return
		end
		key = k
		if k and not tab then
			-- the key is a square of the marking colour, woven in at the left end
			local f = Instance.new("Frame")
			f.Name = "Key"
			f.AnchorPoint = Vector2.new(0, 0.5)
			f.BackgroundColor3 = mark
			f.BorderSizePixel = 0
			f.Position = UDim2.new(0, 16, 0.5, 0)
			f.Size = UDim2.fromOffset(tall * 0.62, tall * 0.62)
			f.Parent = frame
			local c = Instance.new("UICorner")
			c.CornerRadius = UDim.new(0, 4)
			c.Parent = f
			local t = Woven.text(f, o.size * 0.86, cloth)
			t.Size = UDim2.new(1, 0, 1, 3)
			t.ZIndex = 2
			tab, letter = f, t
		end
		if letter and tab and k then
			letter.Text = k
		end
		fit()
	end
	l = {
		frame = frame,
		face = face,
		words = words,
		here = false,
		wide = 100,
		say = function(s: string)
			if s ~= text then
				text = s
				words.Text = s
				fit()
			end
		end,
		key = setKey,
		come = function(from: Vector2?)
			if not l.here then
				l.here = true
				frame.Visible = true
				if scale.Scale > 0.98 then
					scale.Scale = 0.4
					frame.Rotation = tilt - 9
				end
				Motion.spring(scale, { Scale = 1 }, 5.5, 0.52)
				Motion.spring(frame, { Rotation = tilt }, 3.6, 0.34)
				local _ = from
			end
		end,
		go = function()
			if l.here then
				l.here = false
				Motion.spring(frame, { Rotation = tilt + 7 }, 7, 1)
				Motion.spring(scale, { Scale = 0 }, 7.5, 1, function()
					if not l.here then
						frame.Visible = false
					end
				end)
				task.delay(0.16, function()
					if not l.here then
						frame.Visible = false
						scale.Scale = 0.4
						Motion.stop(scale)
					end
				end)
			end
		end,
	}
	setKey(o.key)
	frame.Parent = parent
	return l
end

return Woven
