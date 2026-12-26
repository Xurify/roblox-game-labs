--!strict
--[[ Sign: the small plate over the door of a bus in the yard: 1 / 4, and "Friends" when it is shut for others.
  local s = Sign.new(parent, frame of the bus)      s.set(n, most, shut, leaves?) ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Words = require(ReplicatedStorage.Shared.Words)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Sign = {}
export type Sign = { set: (n: number, most: number, shut: boolean, text: string?) -> (), part: Part }
local FONT = Font.new("rbxasset://fonts/families/DenkOne.json")
-- in the frame of the bus: over the door, flat on the side, looking away from it
Sign.AT =
	CFrame.lookAt(Vector3.new(9.5, 10.15, BusPlan.DOOR.Position.Z), Vector3.new(19.5, 10.15, BusPlan.DOOR.Position.Z))
Sign.SIZE = Vector3.new(5.4, 1.5, 0.3)

function Sign.new(parent: Instance, frame: CFrame): Sign
	local p = Instance.new("Part")
	p.Name = "Seats"
	p.Anchored, p.CanCollide, p.CanQuery, p.CanTouch = true, false, false, false
	Surface.put(p, "plain")
	p.Color = Color3.fromHex("FFF1D2")
	p.Size, p.CFrame = Sign.SIZE, frame * Sign.AT
	p.Parent = parent
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0.4
	g.Parent = p
	local l = Instance.new("TextLabel")
	l.BackgroundTransparency = 1
	l.Size = UDim2.fromScale(1, 1)
	l.FontFace = FONT
	l.TextSize = 72
	l.TextColor3 = Color3.fromHex("2A2145")
	l.Parent = g
	return {
		part = p,
		set = function(n, most, shut, text)
			l.Text = text or (n .. " / " .. most .. (if shut then "  " .. Words.get("ui_yard_friends") else ""))
			l.TextSize = if shut or text then 50 else 72
		end,
	}
end

return Sign
