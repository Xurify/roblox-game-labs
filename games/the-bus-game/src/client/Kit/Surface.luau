--!strict
--[[ Surface: the only place that says what a thing is made of (names: Shared/Sim/Surfaces, reasons: docs/look.md).
  Surface.start()                 paints the skins, 4 s at most. Mesh asks for it before it bakes; the first call works, the others wait
  Surface.put(part, "wood")       gives a part its material and its skin; also later, a lamp that goes on is "glow"
  Surface.raw(part, material)     light and glass, straight from the engine
  Surface.picture(part, image)    a painted picture on a mesh. A skin would hide it, so it goes
  Surface.own(part, skin)         a skin painted for this one thing takes the place of ours
  Surface.is(part, "cloth", "wool")   whether it is one of these kinds
  Surface.bare(world)             the inside of a ViewportFrame: whatever comes into it loses its skin, because painted colours
                                  are not sure to come through one there
                                  (a tartan then lies on it as a picture)
  Surface.woven()                 whether cloth has a knit drawn into it
  Surface.lamp(power, colour)     how strong a lamp of a place shines and in which colour
  Surface.version, Surface.light  "A" to "D", "soft" or "old". In Studio the attributes SurfaceVersion and LightVersion of
                                  ReplicatedStorage change them, also while the game runs ]]
local AssetService = game:GetService("AssetService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local Keep = require(script.Parent.Keep)
local SoftLight = require(ReplicatedStorage.Shared.Sim.SoftLight)
local Surfaces = require(ReplicatedStorage.Shared.Sim.Surfaces)

local Surface = {}
Surface.version = Surfaces.DEFAULT :: string
Surface.light = Surfaces.LIGHT
local KEY = "Surface" -- the attribute with the kind: copies keep it, so a new version finds them all

local skins: { [string]: SurfaceAppearance } = {}
Surface.pictures = {} :: { EditableImage } -- let go and they turn white
local N = 16
local FINE = 256 -- a drawing: its thinnest line is three of these wide
local drawings: { [string]: Content } = {} -- the same drawings, nearly white, for whatever wears no skin
local DRAWN = "SurfaceDrawing" -- the attribute with the name of the drawing that lies on a part as a picture
local CREAM = Color3.fromRGB(255, 236, 208)
local started, ready = false, false
local listeners: { () -> () } = {}

local function even(r: number, g: number, b: number, a: number): Content
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(N, N) })
	assert(image, "no memory for a picture")
	table.insert(Surface.pictures, image)
	local pixels = buffer.create(N * N * 4)
	for i = 0, N * N - 1 do
		buffer.writeu32(pixels, i * 4, a * 0x1000000 + b * 0x10000 + g * 0x100 + r)
	end
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(N, N), pixels)
	return Content.fromObject(image)
end

-- The ink of a drawing. clear: see-through between the lines, for a skin. Otherwise white, which is multiplied with the paint
local function drawn(what: string, clear: boolean): Content
	local ink = Surfaces.DRAWINGS[what]
	local image = AssetService:CreateEditableImage({ Size = Vector2.new(FINE, FINE) })
	assert(image, "no memory for a drawing")
	table.insert(Surface.pictures, image)
	local pixels = buffer.create(FINE * FINE * 4)
	local r, g, b = Surfaces.INK[1], Surfaces.INK[2], Surfaces.INK[3]
	for y = 0, FINE - 1 do
		for x = 0, FINE - 1 do
			local k = ink((x + 0.5) / FINE, (y + 0.5) / FINE)
			local at = (y * FINE + x) * 4
			local colour = if clear then b * 0x10000 + g * 0x100 + r else 0
			if not clear then
				for i, c in { r, g, b } do
					colour += math.floor(255 + (c - 255) * k + 0.5) * 0x100 ^ (i - 1)
				end
			end
			buffer.writeu32(pixels, at, (if clear then math.floor(k * 255 + 0.5) else 255) * 0x1000000 + colour)
		end
	end
	image:WritePixelsBuffer(Vector2.zero, Vector2.new(FINE, FINE), pixels)
	return Content.fromObject(image)
end

local function paint()
	-- See-through everywhere: "Overlay" then shows the part itself, which the engine tints with the vertex colours. The earlier
	-- try had a white picture that was not see-through, and everything was white
	local clear = even(255, 255, 255, 0)
	local level = even(127, 127, 255, 255) -- 127 is exactly 0 in the engine's relief maps
	local function skin(name: string)
		local o = Surfaces.SKINS[name]
		local v = math.floor(o.roughness * 255 + 0.5)
		local made = (AssetService :: any):CreateSurfaceAppearanceAsync({
			ColorMap = if o.drawing then drawn(o.drawing, true) else clear,
			NormalMap = level,
			RoughnessMap = even(v, v, v, 255),
		}) :: SurfaceAppearance
		made.AlphaMode = Enum.AlphaMode.Overlay
		made.Name = name
		skins[name] = made
		Keep.skin(made) -- a tartan may be worn for the first time only minutes later
	end
	for name, o in Surfaces.SKINS do
		if not o.drawing then
			skin(name)
		end
	end
	-- without them a coat is plain or has its drawing as a picture. That is no reason to take the skin from everything else
	for name, o in Surfaces.SKINS do
		if o.drawing then
			local ok, why = pcall(skin, name)
			if not ok then
				warn("[Surface] no skin with a " .. name .. ": " .. tostring(why))
			end
		end
	end
end

-- a skin that is not there yet or was refused: the calm material alone
local function made(kind: string): Surfaces.Made
	local m = Surfaces.of(kind, Surface.version)
	return if m.skin and not skins[m.skin] then Surfaces.of(kind, Surfaces.FALLBACK) else m
end

function Surface.material(kind: string): Enum.Material
	return (Enum.Material :: any)[made(kind).material]
end

-- a drawing as a picture on the part, or none
local function draw(part: MeshPart, what: string?)
	local picture = if what then drawings[what] else nil
	if picture then
		(part :: any).TextureContent = picture
		part:SetAttribute(DRAWN, what)
	elseif part:GetAttribute(DRAWN) then
		(part :: any).TextureContent = Content.none
		part:SetAttribute(DRAWN, nil)
	end
end

function Surface.put(part: BasePart, kind: string)
	local m = made(kind)
	local material = (Enum.Material :: any)[m.material]
	if part.Material ~= material then
		part.Material = material
	end
	if part:GetAttribute(KEY) ~= kind then
		part:SetAttribute(KEY, kind)
	end
	if not part:IsA("MeshPart") then
		return
	end
	draw(part, m.drawing)
	local own = part:FindFirstChildOfClass("SurfaceAppearance")
	if own and own.Name == m.skin then
		return
	end
	if own then
		own:Destroy()
	end
	if m.skin then
		skins[m.skin]:Clone().Parent = part
	end
end

-- light and glass, straight from the engine: no skin, and no version changes them
function Surface.raw(part: BasePart, material: Enum.Material)
	part.Material = material
	part:SetAttribute(KEY, nil)
	local own = part:FindFirstChildOfClass("SurfaceAppearance")
	if own then
		own:Destroy()
	end
end

-- a skin painted for this one thing (tiles, the Lantern Fish) takes the place of ours: a part wears only one
function Surface.own(part: BasePart, skin: SurfaceAppearance)
	Surface.raw(part, Enum.Material.SmoothPlastic)
	skin.Parent = part
end

function Surface.picture(part: BasePart, image: Content?)
	if not image then
		return
	end
	local own = part:GetAttribute(KEY)
	-- cobbles and wet stone keep their own light under the picture
	if Surface.version ~= "A" and (type(own) ~= "string" or Surfaces.of(own, "C").skin) then
		Surface.put(part, "picture")
	end
	(part :: any).TextureContent = image
end

-- whether it is one of these kinds
function Surface.is(part: BasePart, ...: string): boolean
	return table.find({ ... }, part:GetAttribute(KEY) :: any) ~= nil
end

function Surface.bare(world: Instance)
	local function off(x: Instance)
		local skin = if x:IsA("SurfaceAppearance") then Surfaces.SKINS[x.Name] else nil
		if skin then
			local part = x.Parent
			if skin.drawing and part and part:IsA("MeshPart") then
				draw(part, skin.drawing)
			end
			task.defer(x.Destroy, x) -- the engine does not let go of something it is just adding
		end
	end
	for _, x in world:GetDescendants() do
		off(x)
	end
	world.DescendantAdded:Connect(off)
end

function Surface.woven(): boolean
	return Surfaces.woven(Surface.version)
end

-- a lamp of a place: weaker and cream instead of orange, so that nothing under it burns out. Cold lamps keep their colour
function Surface.lamp(power: number, color: Color3): (number, Color3)
	if Surface.light ~= "soft" then
		return power, color
	end
	local warm = color.R >= color.G and color.G >= color.B
	return power * SoftLight.LAMPS, if warm then color:Lerp(CREAM, 0.35) else color
end

-- hears of a new version or a new light
function Surface.onChange(fn: () -> ())
	table.insert(listeners, fn)
end

-- what is really worn, for the photo routes
local function tell()
	if RunService:IsStudio() then
		local bare = Surface.version == "C" and next(skins) == nil
		ReplicatedStorage:SetAttribute("SurfaceShown", if bare then "C without skin" else Surface.version)
	end
end

local function changed()
	for _, fn in listeners do
		task.spawn(fn)
	end
end

-- Studio only: everything that stands in the world or waits as a template gets the new version, some hundred parts in a frame
function Surface.use(version: string)
	Surface.version = version
	changed()
	for _, root in { workspace, ReplicatedStorage } :: { Instance } do
		for i, x in root:GetDescendants() do
			local kind = if x:IsA("BasePart") then x:GetAttribute(KEY) else nil
			if type(kind) == "string" then
				Surface.put(x :: BasePart, kind)
			end
			if i % 1500 == 0 then
				task.wait()
			end
		end
	end
	tell()
end

-- whoever bakes a shape waits here until the skins are there or are given up
function Surface.start()
	if started then
		local since = os.clock()
		while not ready and os.clock() - since < 6 do -- the first one may have been stopped in the middle
			task.wait()
		end
		return
	end
	started = true
	if RunService:IsStudio() then
		local function read(): string?
			local version, light =
				ReplicatedStorage:GetAttribute("SurfaceVersion"), ReplicatedStorage:GetAttribute("LightVersion")
			if type(light) == "string" and table.find(Surfaces.LIGHTS, light) and light ~= Surface.light then
				Surface.light = light
				changed()
			end
			if type(version) == "string" and table.find(Surfaces.VERSIONS, version :: any) then
				return version
			end
			return nil
		end
		Surface.version = read() or Surface.version
		for _, name in { "SurfaceVersion", "LightVersion" } do
			ReplicatedStorage:GetAttributeChangedSignal(name):Connect(function()
				local version = read()
				if version and version ~= Surface.version then
					Surface.use(version)
				end
			end)
		end
	end
	local done, late = false, false
	task.spawn(function()
		local ok, why = pcall(paint)
		if ok and late then
			ok, why = false, "it took too long" -- half of the game would wear it and half not
		end
		if not ok then
			table.clear(skins)
			warn("[Surface] no skin, the calm materials take over: " .. tostring(why))
		end
		-- the mirror and the portraits need them in every version
		for what in Surfaces.DRAWINGS do
			local fine, picture = pcall(drawn, what, false)
			if fine then
				drawings[what] = picture
			elseif ok then
				warn("[Surface] no picture of a " .. what .. ": " .. tostring(picture))
			end
		end
		done = true
	end)
	local from = os.clock()
	while not done and os.clock() - from < 4 do
		task.wait()
	end
	late = not done
	ready = true
	tell()
end

return Surface
