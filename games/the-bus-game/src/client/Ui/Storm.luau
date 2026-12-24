--!strict
--[[ Storm: the clock before the bus leaves Lou's without waiting. Storm.gate(seconds?)
What counts inside the storm is in Dash. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Words = require(ReplicatedStorage.Shared.Words)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Storm = {}
local parent: Instance
function Storm.build(p: Instance)
	parent = p
end
-- the clock over the gate at Lou's: only for the last 30 s
local gate: Frame? = nil
local gateText: TextLabel? = nil
local gateK = Move.spring(-1, 11, 0.6)
function Storm.gate(left: number?)
	if left and not gate then
		local f = Set.frame(parent, "Gate", 420, 96, 0, 0, 4)
		Move.scale(f, 1)
		Set.nine(f, "label_job", 210, 50, 420, 78, 24, 1)
		gateText = Set.text(f, "", 36, Look.CREAM, 210, 47, 380, 46, { z = 2 })
		gate = f
	end
	if gateText and left then
		gateText.Text = Words.get("ui_break_clock", { n = left })
	end
	gateK.to = if left then 0 else -1
end
local function stepGate(dt: number)
	local f = gate
	if not f then
		return
	end
	local k = gateK:step(dt)
	f.Visible = k > -0.97
	local by = Set.fit(420, 96)
	local s = f:FindFirstChildOfClass("UIScale")
	if s then
		s.Scale = by
	end
	f.Position = UDim2.new(0.5, 0, 0, (64 + k * 140) * by)
end
function Storm.step(dt: number)
	stepGate(dt)
end

return Storm
