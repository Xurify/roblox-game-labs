--!strict
--[[ Under a fold: the camera creeps in to where your eyes are, and what would stand in front of them gets thin.
  Under.step(low, fold?, thing?)     low 0..1; the fold you lie under; what you hold ]]
local Players = game:GetService("Players")

local Under = {}
type See = { of: Instance, parts: { BasePart } }
local seen: { [string]: See } = {}
local was: { [string]: number } = {}

local function thin(name: string, of: Instance?, k: number)
	local old = seen[name]
	if old and old.of ~= of then
		for _, p in old.parts do
			p.LocalTransparencyModifier = 0
		end
		seen[name] = nil
		was[name] = 0
	end
	if not of or math.abs((was[name] or 0) - k) < 0.004 and k > 0 or k == 0 and (was[name] or 0) == 0 then
		return
	end
	was[name] = k
	local s = seen[name]
	if not s or k == 0 then
		s = { of = of, parts = {} }
		if of:IsA("BasePart") then
			table.insert(s.parts, of)
		end
		for _, d in of:GetDescendants() do
			if d:IsA("BasePart") then
				table.insert(s.parts, d)
			end
		end
		seen[name] = s
	end
	for _, p in s.parts do
		p.LocalTransparencyModifier = k
	end
end

function Under.step(low: number, fold: Instance?, thing: Instance?)
	local k = math.clamp((low - 0.35) / 0.4, 0, 1)
	k = if low < 0.02 then 0 else k
	thin("you", Players.LocalPlayer.Character, k)
	if fold or k == 0 then
		thin("fold", fold, k)
	end
	thin("thing", thing, k)
end

return Under
