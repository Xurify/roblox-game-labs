-- One dark and one lit picture of every kind of room, from inside the room towards its furthest door:
-- the next way out has to be readable with every lamp off.
-- Run with: python lab/playtest.py the-way-you-came --routes lab/routes/rooms --out lab/out/play-rooms
return function(Lab)
	local RS = game:GetService("ReplicatedStorage")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 20))
	local ask = RS:WaitForChild("Remotes", 20):WaitForChild("Ask", 10)
	local cam = workspace.CurrentCamera
	task.wait(14) -- the furniture is carved while the title is open
	local seen, kinds = {}, 0
	for _, floor in { 9, 14, 19, 24, 29 } do
		local old = Watch.built
		ask:FireServer("test", "floor", floor)
		local t = os.clock()
		while (Watch.state ~= "floor" or Watch.built == old) and os.clock() - t < 20 do task.wait(0.1) end
		local b = Watch.built
		if not b then break end
		Lab.log("T", "floor", floor, b.house.plan, b.house.mood, "load s", Watch.loads[#Watch.loads])
		task.wait(1.8)
		for _, r in b.house.rooms do
			if not seen[r.kind] and not r.closed and #r.doors > 0 then
				seen[r.kind] = true
				kinds += 1
				local mid = Vector3.new((r.x + r.w / 2) * 10, 4.8, (r.z + r.d / 2) * 10)
				local best, far = nil, -1
				for _, id in r.doors do
					local d = b.house.doors[id]
					local at = Vector3.new(d.x, 4.8, d.z)
					if (at - mid).Magnitude > far then best, far = at, (at - mid).Magnitude end
				end
				-- from the opposite corner, 2 studs off the walls
				local hx, hz = r.w * 5 - 2.2, r.d * 5 - 2.2
				local from = Vector3.new(mid.X - math.sign(best.X - mid.X + 0.01) * hx, 5, mid.Z - math.sign(best.Z - mid.Z + 0.01) * hz)
				-- not behind a wardrobe: take the free spot that is furthest from the door
				local score = -1
				for ix = -2, 2 do
					for iz = -2, 2 do
						local at = Vector3.new(mid.X + ix / 2 * hx, 5, mid.Z + iz / 2 * hz)
						local free = true
						for _, it in r.items do
							if math.max(math.abs(it.x - at.X), math.abs(it.z - at.Z)) < 5 then free = false end
						end
						if free and (at - best).Magnitude > score then from, score = at, (at - best).Magnitude end
					end
				end
				cam.CameraType = Enum.CameraType.Scriptable
				cam.FieldOfView = 74
				cam.CFrame = CFrame.lookAt(b.origin + from, b.origin + best)
				task.wait(0.35)
				Lab.shot("dark_" .. r.kind)
				task.wait(0.25)
				for id, l in b.house.lamps do if l.room == r.id then b:setLamp(id, true) end end
				task.wait(0.3)
				Lab.shot("lit_" .. r.kind)
				task.wait(0.25)
			end
		end
	end
	Lab.log("T", "kinds", kinds)
	-- the photograph: go from one room into the next one that has a picture, and look at it
	local b = Watch.built
	for _, f in b.frames do
		local room = b.house.rooms[f.room]
		local from
		for _, id in room.doors do
			local d = b.house.doors[id]
			local o = b.house.rooms[if d.a == room.id then d.b else d.a]
			if o and not o.closed and o.kind ~= "entry" and o.kind ~= "court" then from = o end
		end
		if from then
			for _, r in { from, room } do
				local t = os.clock()
				while os.clock() - t < 0.7 do
					Lab.root().CFrame = CFrame.new(b.origin + Vector3.new((r.x + r.w / 2) * 10, 3.2, (r.z + r.d / 2) * 10))
					task.wait()
				end
			end
			task.wait(0.5)
			local photo = Lab.player.PlayerGui:FindFirstChild("Photograph")
			Lab.log("T", "photograph", photo ~= nil, from.kind, "seen from", room.kind)
			cam.CameraType = Enum.CameraType.Scriptable
			cam.FieldOfView = 50
			cam.CFrame = CFrame.lookAt((f.part.CFrame * CFrame.new(0.8, 0.2, -f.size * 1.7)).Position, f.part.Position)
			task.wait(0.4)
			Lab.shot("photograph")
			task.wait(0.4)
			break
		end
	end
end
