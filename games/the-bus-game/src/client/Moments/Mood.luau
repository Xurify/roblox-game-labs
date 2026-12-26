--!strict
--[[ Mood: the colour of the whole picture and how dark the world is. Every number runs after its goal like a damped spring, so
it can be changed at any time without a jump.
  Mood.to(what, seconds)   what = { dark, warm, tint, contrast, saturation }, only the ones that change
     bright      -1 to 1 added light          tint   0 to 1: 0 = nothing to see
     outside     0 in the bus, 1 in the open: warm and close, or cold and clear
     world       1 = the night as it is, 0 = no moon and no sky light: only lamps are left
  Mood.kick(what, by)      moves a number at once and lets it come back
  Mood.now(what)           Mood.step(dt) ]]
local Lighting = game:GetService("Lighting")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Mood = {}

type Number = { x: number, v: number, to: number, w: number }
local all: { [string]: Number } = {
	bright = { x = 0, v = 0, to = 0, w = 8 },
	tint = { x = 1, v = 0, to = 1, w = 8 },
	outside = { x = 0, v = 0, to = 0, w = 8 },
	world = { x = 1, v = 0, to = 1, w = 8 },
	saturation = { x = 0, v = 0, to = 0, w = 8 },
	contrast = { x = 0, v = 0, to = 0, w = 8 },
}
local effect = Instance.new("ColorCorrectionEffect")
effect.Name = "Mood"
effect.Parent = Lighting

function Mood.to(what: { [string]: number }, seconds: number)
	for name, to in what do
		local n = all[name]
		n.to, n.w = to, Glide.rate(seconds)
	end
end
function Mood.kick(what: string, by: number)
	all[what].x += by
end
function Mood.now(what: string): number
	return all[what].x
end
function Mood.set(what: string, x: number)
	local n = all[what]
	n.x, n.v, n.to = x, 0, x
end

local IN, OUT = Color3.fromRGB(255, 247, 235), Color3.fromRGB(236, 243, 255)
-- what the landscape wants, and what we made of it
local LIGHT = { "Ambient", "OutdoorAmbient", "Brightness", "EnvironmentSpecularScale" }
local base: { [string]: any } = {}
local mine: { [string]: any } = {}
local BLACK = Color3.new()

-- the picture is hardly made harder any more: that turned dark mahogany into black (docs/look.md)
local function hard(outside: number): number
	return if Surface.light == "soft" then 0.01 * outside else 0.06 - 0.02 * outside
end

function Mood.step(dt: number)
	local moving = false
	for _, n in all do
		if n.x ~= n.to or n.v ~= 0 then
			moving = true
			local x, v = Glide.settle(n.x - n.to, n.v, n.w, dt)
			if math.abs(x) < 5e-4 and math.abs(v) < 5e-3 then
				x, v = 0, 0
			end
			n.x, n.v = n.to + x, v
		end
	end
	local world = math.clamp(all.world.x, 0, 1)
	if world < 1 then
		for _, name in LIGHT do
			local has = (Lighting :: any)[name]
			if has ~= mine[name] then
				base[name] = has -- the landscape changed it meanwhile
			end
			local b = base[name]
			local new = if typeof(b) == "Color3" then BLACK:Lerp(b, world) else b * world
			if new ~= has then
				(Lighting :: any)[name] = new
			end
			mine[name] = (Lighting :: any)[name]
		end
	elseif next(mine) then
		for _, name in LIGHT do
			if (Lighting :: any)[name] == mine[name] then
				(Lighting :: any)[name] = base[name]
			end
		end
		table.clear(mine)
		table.clear(base)
	end
	if moving then
		local t = math.clamp(all.tint.x, 0, 1)
		local o = all.outside.x
		local c = IN:Lerp(OUT, math.clamp(o, 0, 1))
		effect.TintColor = Color3.new(c.R * t, c.G * t, c.B * t)
		effect.Brightness = all.bright.x
		effect.Saturation = all.saturation.x
		effect.Contrast = all.contrast.x + hard(o)
	end
end
effect.TintColor = IN
effect.Saturation = 0
effect.Contrast = hard(0)
Surface.onChange(function()
	effect.Contrast = all.contrast.x + hard(all.outside.x)
end)

return Mood
