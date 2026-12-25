--!strict
--[[ Glass: a short dark moment between two pictures. (The drawn page for loading that lived here is now src/first/Evening.)
  Glass.dark(during, done?)            during() happens while nobody can see it ]]
local Players = game:GetService("Players")

local Glass = {}
local hex, clamp = Color3.fromHex, math.clamp

local function screen(name: string, order: number): ScreenGui
	local g = Instance.new("ScreenGui")
	g.Name = name
	g.ScreenInsets = Enum.ScreenInsets.None -- to the very edge, also beside the notch of a telephone
	g.DisplayOrder = order
	g.ResetOnSpawn = false
	g.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
	return g
end
function Glass.dark(during: () -> (), done: (() -> ())?)
	local g = screen("Dark", 61)
	local f = Instance.new("Frame")
	f.Size = UDim2.fromScale(1, 1)
	f.BorderSizePixel = 0
	f.BackgroundColor3 = hex("1B1830")
	f.BackgroundTransparency = 1
	f.Parent = g
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 20)
	task.spawn(function()
		local function to(from: number, want: number, seconds: number)
			local t = 0
			while t < seconds do
				t += task.wait()
				f.BackgroundTransparency = from + (want - from) * clamp(t / seconds, 0, 1)
			end
		end
		to(1, 0, 0.28)
		local ok, why = pcall(during)
		if not ok then
			warn("[Glass] " .. tostring(why))
		end
		task.wait(0.12)
		to(0, 1, 0.5)
		g:Destroy()
		if done then
			done()
		end
	end)
end
return Glass
