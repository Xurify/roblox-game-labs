--!strict
--[[ Painter: paints interface pictures on another core, so that the game never waits for them. Goods makes a few copies of
this script, each in its own Actor, and hands them one name after the other. Switched off where it lies. ]]
local actor = script:GetActor()
if not actor then
	return
end
local Ui = (script.Parent :: Instance).Parent :: any
local Canvas = (require :: any)(Ui.Canvas)
local Goods = (require :: any)(Ui.Goods)
local Pictures = (require :: any)(Ui.Pictures)
local Shelf = (require :: any)(Ui.Shelf)
local Stock = (require :: any)(Ui.Stock)

Canvas.apart = true
Goods.keep = true -- only know how, do not start by yourself
Stock.fill()
Shelf.fill()
Pictures.fill()
actor:BindToMessageParallel("paint", function(name: string, slice: number)
	Canvas.slice = slice
	local content, took = Goods.make(name)
	task.synchronize()
	local out = Instance.new("ImageLabel")
	out.Name = name
	if content then
		out.ImageContent = content
	end
	out:SetAttribute("Took", took)
	out.Parent = actor
end)
actor:SetAttribute("Ready", true)
