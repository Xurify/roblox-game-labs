--!strict
-- Clipping the side of a door frame used to stop you dead: the body is a box, and a box pressed flat against
-- an edge never slides. While you push on and get nowhere, the frame guides you sideways into the opening.
local CollectionService = game:GetService("CollectionService")

local Doorway = {}

local GUIDE = 9 -- studs per second towards the middle of the door
local STUCK = 0.08 -- seconds of pushing without moving before it helps

local doors: { BasePart } = {}
local listAt = 0
local blocked = 0

-- Call it only while the player is walking.
function Doorway.step(humanoid: Humanoid, dt: number)
	local root = humanoid.RootPart
	if not root or root.Anchored then
		blocked = 0
		return
	end
	local push = humanoid.MoveDirection
	local speed = root.AssemblyLinearVelocity
	if push.Magnitude < 0.2 or speed:Dot(push.Unit) > humanoid.WalkSpeed * 0.4 then
		blocked = 0
		return
	end
	blocked += dt
	if blocked < STUCK then
		return
	end
	local now = os.clock()
	if now > listAt then
		listAt = now + 1
		table.clear(doors)
		for _, inst in CollectionService:GetTagged("DA_Door") do
			if inst:IsA("BasePart") then
				table.insert(doors, inst)
			end
		end
	end
	for _, door in doors do
		local cf, size = door.CFrame, door.Size
		local at = cf:PointToObjectSpace(root.Position)
		local side = math.abs(at.X) - size.X / 2
		if side > -1.7 and side < 1.4 and math.abs(at.Z) < 2.4 and math.abs(at.Y) < size.Y / 2 then
			local aim = cf:VectorToObjectSpace(push.Unit)
			if math.abs(aim.Z) > 0.35 and (at.Z * aim.Z < 0 or math.abs(at.Z) < 1.2) then
				local right = cf.RightVector
				local want = -math.sign(at.X) * GUIDE
				root.AssemblyLinearVelocity = speed + right * (want - speed:Dot(right))
				return
			end
		end
	end
end

return Doorway
