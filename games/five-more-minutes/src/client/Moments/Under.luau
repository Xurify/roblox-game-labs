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
	-- only what the camera is about to run into: nobody should see a ghost of himself
	local you = Players.LocalPlayer.Character
	local far = if you then (workspace.CurrentCamera.CFrame.Position - you:GetPivot().Position).Magnitude else 99
	local k = if low < 0.02 then 0 else math.clamp((5.5 - far) / 1.6, 0, 1)
	thin("you", you, k)
	-- the cloth is wider than you: it has to be gone before the camera comes through it
	local cloth = if low < 0.02 then 0 else math.clamp((9 - far) / 2, 0, 1)
	if fold or cloth == 0 then
		thin("fold", fold, cloth)
	end
	thin("thing", thing, k)
end

return Under
