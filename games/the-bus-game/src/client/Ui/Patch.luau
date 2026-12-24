--!strict
--[[ Patch: what a passenger wants, a felt patch over the head. It is sewn on stitch by stitch and comes undone when you helped.
  Patch.sew(part)      the picture is on its front already
  Patch.undo(part)     call it right before the part is taken away: a copy falls down ]]
local Goods = require(script.Parent.Goods)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)

local Patch = {}
local N = 14

function Patch.sew(part: BasePart)
	local gui = Instance.new("SurfaceGui")
	gui.Name = "Stitches"
	gui.Face = Enum.NormalId.Front
	gui.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	gui.CanvasSize = Vector2.new(160, 160)
	gui.LightInfluence = 0.8
	gui.MaxDistance = 90
	gui.Parent = part
	local list: { ImageLabel } = {}
	for i = 0, N - 1 do
		local a = (i + 0.5) / N * 360 + (i * 37 % 9) - 4
		local r = math.rad(a - 90)
		local s = Goods.image(gui, "stitch", 80 + math.cos(r) * 65, 78 + math.sin(r) * 65, Vector2.new(27, 11))
		s.ImageColor3 = Look.CREAM
		s.Rotation = a - 90
		s.Visible = false
		table.insert(list, s)
	end
	local t = -0.12
	local done = 0
	Move.run(function(dt)
		if not part.Parent then
			return false
		end
		t += dt
		while done < N and t > done * 0.036 do
			done += 1
			local s = list[done]
			s.Visible = true
			s.Size = UDim2.fromOffset(40, 15)
			Move.to(s, 0.12, { Size = UDim2.fromOffset(27, 11) })
			if done % 3 == 1 then
				Move.sound("ui_stitch", 0.35)
			end
		end
		return done < N
	end)
end

function Patch.undo(part: BasePart)
	local gui = part:FindFirstChild("Stitches")
	local world = workspace:FindFirstChild("World")
	if not gui or not world or not part:IsDescendantOf(workspace) then
		return
	end
	local copy = part:Clone()
	copy.Name = "Undone"
	copy.Parent = world
	local stitches: { ImageLabel } = {}
	for _, s in (copy:FindFirstChild("Stitches") :: Instance):GetChildren() do
		if s:IsA("ImageLabel") then
			table.insert(stitches, s)
		end
	end
	local faces: { Decal } = {}
	for _, d in copy:GetChildren() do
		if d:IsA("Decal") then
			table.insert(faces, d)
		end
	end
	local start = copy.CFrame
	local t = 0
	Move.sound("ui_undo")
	Move.run(function(dt)
		t += dt
		if not copy.Parent then
			return false
		end
		-- the thread runs out, then the cloth lets go and sails down like a leaf
		for i, s in stitches do
			if s.Visible and t > i * 0.013 then
				s.Visible = false
			end
		end
		local f = math.max(0, t - 0.14)
		local drop = f * f * 3.4
		copy.CFrame = start
			* CFrame.new(math.sin(f * 7) * 0.35 * f, -drop, -0.25 * f)
			* CFrame.Angles(f * 1.7, 0, math.sin(f * 7) * 0.5)
		for _, d in faces do
			d.Transparency = math.clamp((f - 0.42) / 0.25, 0, 1)
		end
		if f > 0.7 then
			copy:Destroy()
			return false
		end
		return true
	end)
end

return Patch
