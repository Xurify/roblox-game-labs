--!strict
-- While you shrink it is never even: every 15 to 20 seconds the room takes a breath. A low note, the picture pulls back,
-- and new small things grow out of the floor around you: crumbs, threads, a bead, a grain of rice.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")
local Client = script.Parent.Parent
local Look = require(Client.Look)
local Spring = require(Client.Ui.Spring)
local Room = require(ReplicatedStorage:WaitForChild("Shared", 10).Sim.Room)
local v3, cf, ang, rgb = Vector3.new, CFrame.new, CFrame.Angles, Color3.fromRGB

local AT = { 41, 30, 19, 10, 5, 3 } -- sizes at which it happens
local KINDS = {
	{ "egg", v3(0.2, 0.13, 0.17), rgb(206, 158, 98), Enum.Material.Sand }, -- crumb
	{ "egg", v3(0.12, 0.09, 0.13), rgb(224, 182, 124), Enum.Material.Sand },
	{ "egg", v3(0.3, 0.08, 0.09), rgb(246, 240, 224), Enum.Material.SmoothPlastic }, -- rice
	{ "tube", v3(0.03, 0.5, 0.03), rgb(185, 57, 42), Enum.Material.Fabric }, -- thread
	{ "tube", v3(0.03, 0.42, 0.03), rgb(70, 130, 128), Enum.Material.Fabric },
	{ "ball", v3(0.15, 0.15, 0.15), rgb(231, 174, 69), Enum.Material.Glass }, -- bead
	{ "tube", v3(0.34, 0.05, 0.34), rgb(244, 231, 201), Enum.Material.SmoothPlastic }, -- button
}
type Grown = { part: BasePart, size: Vector3, at: CFrame, t: number, dies: number }

return {
	new = function(root: Instance, sound: (string, any?) -> (), tug: () -> ())
		local folder = Instance.new("Folder")
		folder.Name = "Swell"
		folder.Parent = root
		local r = Random.new()
		local nextAt = 1
		local t = math.huge
		local pull = Spring.new(0, 0.62, 1)
		local grown: { Grown } = {}
		local function free(x: number, z: number): boolean
			if x < 2 or x > 446 or (x > 238 and x < 250) or z < 2 or z > 178 or (x > 248 and z < 66) then
				return false
			end
			for _, s in Room.Solids do
				if s.y0 < 1.2 and x > s.x0 - 0.6 and x < s.x1 + 0.6 and z > s.z0 - 0.6 and z < s.z1 + 0.6 then
					return false
				end
			end
			return true
		end
		return {
			reset = function()
				nextAt, t = 1, math.huge
				for _, g in grown do
					g.part:Destroy()
				end
				table.clear(grown)
			end,
			-- returns how much further the camera stands back, and how much wider it sees
			step = function(dt: number, h: number, feet: Vector3, floor: boolean, quiet: boolean): (number, number)
				local want = AT[nextAt]
				if want and h < want then
					nextAt += 1
					while AT[nextAt] and h < AT[nextAt] do
						nextAt += 1
					end
					if not quiet then
						t = 0
						sound("swell", { pitch = 1.1 - nextAt * 0.07 })
						tug()
						if floor then
							for _, g in grown do
								g.dies = math.min(g.dies, 1)
							end
							for i = 1, 30 do
								-- most of them where you look, some near your feet
								local l = Workspace.CurrentCamera.CFrame.LookVector
								local a = math.atan2(l.Z, l.X)
									+ r:NextNumber(-1, 1) * (if i % 4 == 0 then math.pi else 0.75)
								local d = h * (0.7 + 4.6 * r:NextNumber() ^ 0.8)
								local x, z = feet.X + math.cos(a) * d, feet.Z + math.sin(a) * d
								if free(x, z) then
									local k = KINDS[r:NextInteger(1, #KINDS)] :: { any }
									local size = (k[2] :: Vector3) * h * r:NextNumber(0.9, 1.9)
									local lies = k[1] == "tube" and size.Y > size.X * 3
									local at = cf(x, feet.Y + (if lies then size.X / 2 else size.Y * 0.4), z)
										* ang(0, r:NextNumber(0, 6), 0)
									if lies then
										at *= ang(0, 0, math.pi / 2)
									end
									local p = Look.part(folder, k[1], size, at, k[3], k[4])
									table.insert(grown, {
										part = p,
										size = p.Size,
										at = p.CFrame,
										t = -0.15 - i * 0.03,
										dies = math.huge,
									})
									p.Size = p.Size * 0.02
								end
							end
						end
					end
				end
				for i = #grown, 1, -1 do
					local g = grown[i]
					g.t += dt
					g.dies -= dt
					if g.dies < 0 then
						g.part:Destroy()
						table.remove(grown, i)
					elseif g.t > 0 and g.t < 0.9 or g.dies < 1 then
						local u = math.clamp(g.t / 0.8, 0, 1)
						local s = 1 - (1 - u) ^ 3 * math.cos(u * 8)
						g.part.Size = g.size * math.max(0.02, s * math.clamp(g.dies, 0, 1))
					end
				end
				t += dt
				-- out quickly, back slowly. A spring, so that a second breath in the middle of the first makes no jump
				pull.goal = if t < 0.55 then 1 else 0
				pull.f = (if t < 0.55 then 0.62 else 0.3) * 2 * math.pi
				local x = pull:step(dt)
				return x * h * 0.2, x * 12
			end,
		}
	end,
}
