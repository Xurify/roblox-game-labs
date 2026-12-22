--!strict
-- Holds the smith still while a full-screen counter is open, then hands the controls back.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Walk = {}
local controls: any = nil
local held: { [string]: boolean } = {}

local function find(): any
	if controls then
		return controls
	end
	local scripts = Players.LocalPlayer:FindFirstChild("PlayerScripts")
	local module = scripts and scripts:FindFirstChild("PlayerModule")
	if module then
		local ok, got = pcall(function()
			return (require :: any)(module):GetControls()
		end)
		if ok then
			controls = got
		end
	end
	return controls
end

-- A key that was already down when the counter closed still counts, so nobody has to press it twice.
local KEYS: { [Enum.KeyCode]: Vector3 } = {
	[Enum.KeyCode.W] = Vector3.new(0, 0, -1),
	[Enum.KeyCode.S] = Vector3.new(0, 0, 1),
	[Enum.KeyCode.A] = Vector3.new(-1, 0, 0),
	[Enum.KeyCode.D] = Vector3.new(1, 0, 0),
}
local function carryOn()
	local down: { [Enum.KeyCode]: Vector3 } = {}
	for key, dir in KEYS do
		if UserInputService:IsKeyDown(key) then
			down[key] = dir
		end
	end
	if next(down) == nil then
		return
	end
	RunService:BindToRenderStep("WalkCarry", Enum.RenderPriority.Input.Value + 1, function()
		local sum = Vector3.zero
		for key, dir in down do
			if UserInputService:IsKeyDown(key) then
				sum += dir
			else
				down[key] = nil
			end
		end
		if sum.Magnitude < 0.1 or next(held) ~= nil then
			RunService:UnbindFromRenderStep("WalkCarry")
			return
		end
		for key in KEYS do
			if not down[key] and UserInputService:IsKeyDown(key) then
				RunService:UnbindFromRenderStep("WalkCarry")
				return
			end
		end
		Players.LocalPlayer:Move(sum.Unit, true)
	end)
end

function Walk.hold(who: string, on: boolean)
	local before = next(held) ~= nil
	held[who] = if on then true else nil
	local after = next(held) ~= nil
	if before == after then
		return
	end
	local c = find()
	if c then
		pcall(function()
			if after then
				c:Disable()
			else
				c:Enable()
				carryOn()
			end
		end)
	end
end

return Walk
