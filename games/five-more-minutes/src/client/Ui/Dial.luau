--!strict
--[[ On the face of the clock in the room: a woven label with your best, and a red cross of thread at the next mark.
  Dial.marks(best, next)      seconds, 0 = none ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Client = script.Parent.Parent
local Config = require(ReplicatedStorage.Shared.Config)
local Mesh = require(Client.Kit.Mesh)
local Room = require(Client.Look.Room)
local Sew = require(script.Parent.Sew)
local Woven = require(script.Parent.Woven)

local Dial = {}
local plate: Part? = nil
local words: TextLabel? = nil
local cross: MeshPart? = nil
local busy = false

local function build()
	busy = true
	local r = Room.clock.radius
	local p = Instance.new("Part")
	p.Name = "Best"
	p.Size = Vector3.new(r * 0.86, r * 0.27, 0.05)
	p.Transparency = 1
	p.Anchored = true
	p.CanCollide, p.CanQuery, p.CanTouch, p.CastShadow = false, false, false, false
	local g = Instance.new("SurfaceGui")
	g.Face = Enum.NormalId.Front
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 155
	g.LightInfluence = 0.5
	g.Parent = p
	local l = Instance.new("ImageLabel")
	Sew.on(l, Sew.label("best", 58, Sew.cream, Sew.red))
	l.Size = UDim2.fromScale(1, 1)
	l.Parent = g
	local t = Woven.text(l, 37, Sew.night)
	t.Size = UDim2.new(1, 0, 1, 4)
	plate, words = p, t
	-- a cross stitch of real thread
	local b = Mesh.new()
	for _, s in { -1, 1 } do
		local path = {}
		for k = 0, 6 do
			local a = k / 6 * 2 - 1
			path[k + 1] = Vector3.new(a * 0.14, a * 0.14 * s, 0.02 + (0.07 + (s + 1) * 0.02) * (1 - a * a))
		end
		b:tube(path, 0.036, 6, Color3.fromRGB(214, 48, 44))
	end
	local c = b:build({ smooth = 70, name = "NextMark" })
	if c then
		c.CastShadow = true
		cross = c
	end
	busy = false
end

function Dial.marks(best: number, next: number)
	if not plate then
		if busy or not Room.origin then
			return
		end
		task.spawn(function()
			build()
			Dial.marks(best, next)
		end)
		return
	end
	local face: CFrame, r = Room.clock.face, Room.clock.radius
	local p, w, c = plate :: Part, words, cross
	p.CFrame = face * CFrame.new(0, r * 0.68, 0.13) * CFrame.Angles(0, math.pi, 0)
	p.Parent = if best > 0 then Room.folder else nil
	if w then
		w.Text = "Best " .. Config.clock(best)
	end
	if c then
		c.Parent = if next > 0 then Room.folder else nil
		c.CFrame = face
			* CFrame.Angles(0, 0, -Room.angle(next))
			* CFrame.new(0, r * 0.93, 0.1)
			* CFrame.new(c:GetAttribute("Offset") :: Vector3)
	end
end

return Dial
