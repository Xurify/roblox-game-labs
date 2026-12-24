--!strict
-- Every light in a place, whoever built it, from near to far: dark, then one after the other.
--   local l = Lamps.new(folders, from)    l:set(0..1)    l:free()  as they were
local Lamps = {}
Lamps.__index = Lamps
type Lamp = { what: Instance, d: number, bright: number, colour: Color3?, on: number }
export type Lamps = typeof(setmetatable({} :: { list: { Lamp }, lit: number, rang: (number) -> () }, Lamps))

function Lamps.new(folders: { Instance }, from: Vector3): Lamps
	local list: { Lamp } = {}
	local all: { Instance } = {}
	for _, f in folders do
		for _, o in f:GetDescendants() do
			table.insert(all, o)
		end
	end
	for _, o in all do
		if o:IsA("Light") then
			local p = o.Parent
			local at = if p and p:IsA("BasePart")
				then p.Position
				elseif p and p:IsA("Attachment") then p.WorldPosition
				else from
			table.insert(list, { what = o, d = (at - from).Magnitude, bright = o.Brightness, on = 1 })
		elseif o:IsA("BasePart") and o.Material == Enum.Material.Neon and o.Transparency < 1 then
			table.insert(list, { what = o, d = (o.Position - from).Magnitude, bright = 0, colour = o.Color, on = 1 })
		end
	end
	table.sort(list, function(a: Lamp, b: Lamp): boolean
		return a.d < b.d
	end)
	return setmetatable({ list = list, lit = 0, rang = function(_: number) end }, Lamps)
end
local DARK = Color3.fromRGB(38, 28, 30)
local function show(l: Lamp, k: number)
	if math.abs(l.on - k) < 0.01 and k ~= 0 and k ~= 1 or l.on == k then
		return
	end
	l.on = k
	local w = l.what :: any
	if l.colour then
		w.Color = DARK:Lerp(l.colour, k)
		-- a dark bulb does not glow
		local m = if k < 0.05 then Enum.Material.SmoothPlastic else Enum.Material.Neon
		if w.Material ~= m then
			w.Material = m
		end
	else
		w.Brightness = l.bright * k
	end
end
function Lamps.set(self: Lamps, u: number)
	local n = #self.list
	local lit = 0
	for i, l in self.list do
		local k = math.clamp((u * (1 + 0.12) - (i - 1) / math.max(1, n)) / 0.12, 0, 1)
		if k > 0.5 then
			lit += 1
		end
		-- a bulb jumps a little when it comes on
		show(l, if k < 1 then k * (1 + 0.5 * math.sin(k * math.pi)) else 1)
	end
	local step = math.floor(lit / math.max(1, n) * 9)
	if step > self.lit then
		self.rang(step)
	end
	self.lit = step
end
function Lamps.free(self: Lamps)
	for _, l in self.list do
		show(l, 1)
	end
	table.clear(self.list)
end
return Lamps
