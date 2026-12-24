--!strict
-- Turns the painted pieces (Art) into pictures Roblox can show, once each, and hands them out.
--   Paper.load({ "label", ... }, slice)   paints and waits, slice = seconds of work in one frame
--   Paper.image(parent, "tag", { Size = ... })  -> ImageLabel, gets its picture as soon as it is painted
--   Paper.decal(part, face, "label")            -> Decal, lit like everything in the world
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")
local Config = require(game:GetService("ReplicatedStorage"):WaitForChild("Shared", 10).Config)
local Art = require(script.Parent.Art)
local Draw = require(script.Parent.Draw)
local Glyphs = require(script.Parent.Glyphs)

local Paper = {}
Art.title = Config.title
local ready: { [string]: Content } = {}
local sizes: { [string]: Vector2 } = {}
local waits: { [string]: { (Content) -> () } } = {}
Paper.made = {} :: { EditableImage } -- held here, or they would be thrown away
local started, slice, painting = 0, 0.008, false

Draw.rest = function()
	if painting and os.clock() - started > slice then
		RunService.Heartbeat:Wait()
		started = os.clock()
	end
end

local function bake(name: string)
	local c = Art.paint(Draw, Glyphs, name)
	local bytes = Draw.bytes(c)
	local size = Vector2.new(c.w, c.h)
	sizes[name] = size
	local ok, err = pcall(function()
		local img = AssetService:CreateEditableImage({ Size = size }) :: EditableImage
		img:WritePixelsBuffer(Vector2.zero, size, bytes)
		table.insert(Paper.made, img)
		ready[name] = Content.fromObject(img)
	end)
	if not ok then
		warn(`[{Config.title}] picture {name}: {err}`)
		return
	end
	for _, f in waits[name] or {} do
		f(ready[name])
	end
	waits[name] = nil
end

local queue: { string } = {}
function Paper.load(names: { string }, seconds: number?)
	for _, n in names do
		if not ready[n] and not table.find(queue, n) then
			table.insert(queue, n)
		end
	end
	slice = seconds or slice
	while painting do
		RunService.Heartbeat:Wait()
	end
	painting = true
	started = os.clock()
	while #queue > 0 do
		bake(table.remove(queue, 1) :: string)
		Draw.rest()
	end
	painting = false
end
-- everything that is not there yet, a little in every frame
function Paper.rest(seconds: number)
	local all = {}
	for n in Art.pieces do
		if not ready[n] then
			table.insert(all, n)
		end
	end
	table.sort(all)
	Paper.load(all, seconds)
end
function Paper.has(name: string): boolean
	return ready[name] ~= nil
end
function Paper.drawn(name: string): boolean
	return Art.pieces[name] ~= nil
end
function Paper.when(name: string, f: (Content) -> ())
	local c = ready[name]
	if c then
		f(c)
	else
		waits[name] = waits[name] or {}
		table.insert(waits[name], f)
	end
end

function Paper.dress(i: ImageLabel | ImageButton, name: string)
	i:SetAttribute("Piece", name)
	Paper.when(name, function(c)
		if i:GetAttribute("Piece") == name then
			i.ImageContent = c
		end
	end)
end
-- cut = { left, top, right, bottom } in pixels of the picture: then only the middle grows
function Paper.image(
	parent: Instance?,
	name: string,
	props: { [string]: any }?,
	cut: { number }?,
	button: boolean?
): any
	local i: any = Instance.new(if button then "ImageButton" else "ImageLabel")
	i.Name = name
	i.BackgroundTransparency = 1
	i.BorderSizePixel = 0
	if button then
		i.AutoButtonColor = false
	end
	if cut then
		i.ScaleType = Enum.ScaleType.Slice
		i.SliceCenter = Rect.new(cut[1], cut[2], cut[3], cut[4])
	end
	for k, v in props or {} do
		i[k] = v
	end
	Paper.dress(i, name)
	i.Parent = parent
	return i
end
function Paper.decal(part: BasePart, face: Enum.NormalId, name: string): Decal
	local d = Instance.new("Decal")
	d.Face = face
	Paper.when(name, function(c)
		d.ColorMapContent = c
	end)
	d.Parent = part
	return d
end

local rgb = Color3.fromRGB
Paper.big = Font.fromEnum(Enum.Font.DenkOne) -- for signs: from wooden type, narrow, reads from far
Paper.calm = Font.new("rbxasset://fonts/families/Merriweather.json", Enum.FontWeight.Bold) -- for small lines
Paper.ink, Paper.red, Paper.cotton, Paper.gold =
	rgb(54, 32, 29), rgb(185, 57, 42), rgb(251, 245, 232), rgb(231, 174, 69)

function Paper.text(
	parent: Instance?,
	text: string,
	size: number,
	colour: Color3?,
	props: { [string]: any }?
): TextLabel
	local t = Instance.new("TextLabel") :: any
	t.Name = "Text"
	t.BackgroundTransparency = 1
	t.Text = text
	t.TextSize = size
	t.FontFace = Paper.big
	t.TextColor3 = colour or Paper.ink
	t.Size = UDim2.fromScale(1, 1)
	for k, v in props or {} do
		t[k] = v
	end
	t.Parent = parent
	return t
end

return Paper
