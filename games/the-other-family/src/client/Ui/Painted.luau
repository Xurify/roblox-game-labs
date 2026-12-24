--!strict
--[[ Turns the pieces of Art into pictures the engine can show. Painting happens in small slices, so it never holds up a frame.

  Painted.put(image, "tag")        shows the piece as soon as it is painted
  Painted.want({ names }, true?)   paint these next; true = quickly, behind the loading window
  Painted.ready({ names }) -> boolean
  Painted.get(name) -> Content? ]]
local AssetService = game:GetService("AssetService")
local RunService = game:GetService("RunService")

local Art = require(script.Parent.Art)

local Painted = {}

local done: { [string]: Content } = {}
local size: { [string]: Vector2 } = {}
local waiting: { [string]: { (Content) -> () } } = {}
local queue: { string } = {}
local queued: { [string]: boolean } = {}
local running = false
local quick = false
local frame = 0.016
RunService.Heartbeat:Connect(function(dt)
	frame = dt
end)

local function bake(p: Art.Picture): Content?
	local ok, result = pcall(function(): Content
		local whole = Vector2.new(p.w, p.h)
		local img = AssetService:CreateEditableImage({ Size = whole })
		img:WritePixelsBuffer(Vector2.zero, whole, p.data)
		local status, baked = (AssetService :: any):CreateDataModelContentAsync(Content.fromObject(img))
		if typeof(baked) == "Content" then
			img:Destroy()
			return baked
		end
		warn("[Painted] kept alive: " .. tostring(status))
		return Content.fromObject(img)
	end)
	if ok then
		return result
	end
	warn("[Painted] " .. tostring(result))
	return nil
end

-- a picture the engine has never drawn is missing for the first moment. So each is drawn at once, one pixel big and
-- as good as invisible
local warm: ScreenGui? = nil
local function show(c: Content)
	local g = warm
	if not g then
		g = Instance.new("ScreenGui")
		g.Name, g.ResetOnSpawn, g.IgnoreGuiInset = "Warm", false, true
		g.Parent = game:GetService("Players").LocalPlayer:WaitForChild("PlayerGui", 20)
		warm = g
	end
	local i = Instance.new("ImageLabel")
	i.Size, i.BackgroundTransparency, i.ImageTransparency = UDim2.fromOffset(1, 1), 1, 0.98
	i.ImageContent = c
	i.Parent = g
end

local clock = os.clock()
Art.rest = function()
	-- quick: most of a frame, the screen is a foggy window anyway. Else a fifth of a frame
	local slice = if quick then 0.05 else math.clamp(frame * 0.2, 0.0015, 0.02)
	if os.clock() - clock > slice then
		task.wait()
		clock = os.clock()
	end
end

local function run()
	if running then
		return
	end
	running = true
	task.spawn(function()
		clock = os.clock()
		while #queue > 0 do
			local name = table.remove(queue, 1) :: string
			if not done[name] then
				local p = Art.Pieces[name]()
				local c = bake(p)
				if c then
					size[name] = Vector2.new(p.w, p.h)
					done[name] = c
					show(c)
					for _, f in waiting[name] or {} do
						f(c)
					end
				end
				waiting[name] = nil
			end
		end
		running = false
	end)
end

function Painted.want(names: { string }, fast: boolean?)
	quick = fast == true
	for i = #names, 1, -1 do
		local name = names[i]
		if not done[name] then
			local at = table.find(queue, name)
			if at then
				table.remove(queue, at)
			end
			if at or not queued[name] then
				queued[name] = true
				table.insert(queue, 1, name)
			end
		end
	end
	run()
end
function Painted.slow()
	quick = false
end

function Painted.ready(names: { string }): boolean
	for _, name in names do
		if not done[name] then
			return false
		end
	end
	return true
end
function Painted.get(name: string): Content?
	return done[name]
end
function Painted.size(name: string): Vector2
	return size[name] or Vector2.one
end

-- calls f with the picture now or when it is there
function Painted.with(name: string, f: (Content) -> ())
	assert(Art.Pieces[name], name)
	local c = done[name]
	if c then
		f(c)
		return
	end
	local list = waiting[name] or {}
	waiting[name] = list
	table.insert(list, f)
	if not queued[name] then
		queued[name] = true
		table.insert(queue, name)
		run()
	end
end

function Painted.put(image: ImageLabel | ImageButton, name: string)
	Painted.with(name, function(c)
		image.ImageContent = c
	end)
end

return Painted
