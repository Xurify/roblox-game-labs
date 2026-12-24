--!strict
-- Stand-in for src/client/Dangers: one coloured sign of what is there.
local BusPlan = require(game:GetService("ReplicatedStorage").Shared.BusPlan)
local Words = require(game:GetService("ReplicatedStorage").Shared.Words)
local Make = require(script.Parent.Make)
local Dangers = {}
Dangers.__index = Dangers
function Dangers.new(kit: any, danger: any): any
	local self: any = setmetatable({}, Dangers)
	local m = Instance.new("Model")
	m.Name = danger.id
	self.model, self.kit, self.danger, self.t = m, kit, danger, 0
	m.WorldPivot = CFrame.identity
	m.Parent = kit.parent
	return self
end
function Dangers.sign(self: any)
	self.kit.sound("danger_" .. self.danger.id)
	if self.danger.id == "fire" then
		self.smoke = Make.ball(
			self.model,
			Vector3.new(2, 2, 2),
			BusPlan.TEA * CFrame.new(0, 3, 0),
			"6B6570",
			{ Transparency = 0.4 }
		)
	end
end
function Dangers.here(self: any, at: Vector3?)
	if self.danger.id == "tapper" and at then
		local out = at + Vector3.new(math.sign(at.X) * 1.4, 0, 0)
		self.who = Make.ball(self.model, Vector3.new(1.6, 3.4, 2.4), CFrame.new(out), "4C5A68")
	elseif self.danger.id == "fire" then
		self.fire = Make.ball(
			self.model,
			Vector3.new(1.8, 2.4, 1.8),
			BusPlan.TEA * CFrame.new(0, 2.6, 0),
			"FF8A3C",
			{ Material = Enum.Material.Neon }
		)
	elseif self.danger.id == "hitchhiker" then
		-- the glue moves the model along the road
		Make.post(self.model, 15, 1.6, CFrame.new(16, BusPlan.GROUND + 7.5, 0), "3A3648")
		Make.ball(self.model, Vector3.new(2, 2.4, 2), CFrame.new(16, BusPlan.GROUND + 16, 0), "E9E2D2")
		Make.part(self.model, Vector3.new(5, 3, 0.2), CFrame.new(15.6, BusPlan.GROUND + 9, 1), "C9A36B")
	end
end
-- he is a friend by now. The Hitchhiker holds up a warning: the id of its words
function Dangers.friend(self: any, warn: string?)
	if self.who then
		self.who.Color = Color3.fromHex("E8B04A")
		self.taps = true
	end
	if warn then
		local board =
			Make.part(self.model, Vector3.new(9, 4.4, 0.2), CFrame.new(15.4, BusPlan.GROUND + 9, 1.2), "C9A36B")
		local gui = Instance.new("SurfaceGui")
		gui.Face = Enum.NormalId.Back
		gui.Parent = board
		local l = Instance.new("TextLabel")
		l.Size, l.BackgroundTransparency, l.TextScaled = UDim2.fromScale(1, 1), 1, true
		l.Font, l.TextColor3, l.Text = Enum.Font.FredokaOne, Color3.fromHex("2B2430"), Words.get(warn)
		l.Parent = gui
	end
end
-- somebody has just given him something
function Dangers.thanks(self: any, _: number?)
	if self.who then
		self.who.Color = Color3.fromHex("E8B04A")
	end
end
function Dangers.right(_: any, _: any?) end
function Dangers.wrong(_: any) end
function Dangers.gone(self: any)
	self.over = true
end
function Dangers.step(self: any, dt: number)
	self.t += dt
	if self.fire then
		self.fire.Size = Vector3.new(1.8, 2.2 + math.sin(self.t * 14) * 0.4, 1.8)
	end
	if self.who then
		self.who.CFrame *= CFrame.new(0, 0, math.sin(self.t * 5) * 0.01)
	end
end
function Dangers.destroy(self: any)
	self.model:Destroy()
end
return Dangers
