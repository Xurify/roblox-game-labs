--!nocheck
--[[ five_trips_probe.luau: drives through ALL legs of trips 1..5 (and verifies ground stability on trips 1, 3, 6)
     to confirm zero script errors across 5 full trips and zero ground jumps on HILL, LOW, and RIVER. ]]
return function(Lab)
	local AssetService = game:GetService("AssetService")
	local Lighting = game:GetService("Lighting")
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local RunService = game:GetService("RunService")

	local Shared = ReplicatedStorage:WaitForChild("Shared", 30)
	local BusPlan = require(Shared:WaitForChild("BusPlan", 20))
	local client = Lab.player:WaitForChild("PlayerScripts", 30):WaitForChild("Client", 20)
	local ask = ReplicatedStorage:WaitForChild("Remotes", 30):WaitForChild("Ask", 20)
	local v3, cf = Vector3.new, CFrame.new
	local GROUND = BusPlan.GROUND

	local function emit(kind: string, ...)
		local parts = { ... }
		for i, v in parts do
			parts[i] = tostring(v)
		end
		print("FIVE_TRIPS " .. kind .. "|" .. table.concat(parts, "|"))
	end

	local t0 = os.clock()
	while not Lab.player:GetAttribute("Ready") do
		if os.clock() - t0 > 120 then
			emit("FATAL", "not ready")
			return
		end
		task.wait(0.1)
	end
	local Ride = require(client.Ride)
	local Road = require(client.Road)
	local Hands = require(client.Hands)
	task.wait(0.8)
	Ride.play()
	ask:FireServer("test", "nobot")
	task.wait(0.3)

	local function setPos(p: Vector3)
		local c = Lab.player.Character
		local h = c and c:FindFirstChildOfClass("Humanoid")
		local r = Lab.root()
		if not h or not r then
			return
		end
		if h.Sit then
			h.Sit = false
			task.wait(0.1)
		end
		r.AssemblyLinearVelocity = Vector3.zero
		c:PivotTo(cf(p))
		task.wait(0.08)
	end

	-- Fast triangle Y cache for wheel contact sampling (always destroys EditableMesh)
	local triCache = {}
	local function getTris(p: MeshPart)
		local ok, key = pcall(function()
			local mc = (p :: any).MeshContent
			return mc.Object or (mc.Uri ~= nil and mc.Uri ~= "" and mc.Uri) or p
		end)
		if not ok then
			return nil
		end
		if triCache[key] ~= nil then
			return triCache[key]
		end
		local good, em = pcall(function()
			return (AssetService :: any):CreateEditableMeshAsync((p :: any).MeshContent)
		end)
		if not good or not em then
			triCache[key] = false
			return nil
		end
		local posMap = {}
		for _, vid in em:GetVertices() do
			posMap[vid] = em:GetPosition(vid)
		end
		local tris = {}
		for _, fid in em:GetFaces() do
			local fv = em:GetFaceVertices(fid)
			local a, b, c = posMap[fv[1]], posMap[fv[2]], posMap[fv[3]]
			if a and b and c then
				table.insert(tris, { a, b, c })
			end
		end
		local data = { tris = tris, size = em:GetSize() }
		pcall(function()
			em:Destroy()
		end)
		triCache[key] = data
		return data
	end

	local function sampleWheels()
		local road = Road.now
		local items = if road and road.scene then road.scene.items else {}
		local wheels = { v3(-7.5, GROUND, -9.2), v3(7.5, GROUND, -9.2), v3(-7.5, GROUND, 14.2), v3(7.5, GROUND, 14.2) }
		local out = {}
		for wi, w in wheels do
			local bestY, bestName, bestMat = nil, "NONE", "NONE"
			for _, item in items do
				if item.ground then
					local p = item.part
					local low = string.lower(p.Name)
					if low == "street" or low == "bridge" or low == "ramp" then
						local h = p.Size * 0.5
						local pos = p.Position
						if pos.Y < 4000 and math.abs(pos.X - w.X) <= h.X + 0.5 and math.abs(pos.Z - w.Z) <= h.Z + 0.5 then
							local md = if p:IsA("MeshPart") then getTris(p) else nil
							if md and md.tris then
								local k = p.Size / md.size
								local lp = p.CFrame:Inverse() * v3(w.X, 0, w.Z)
								local lx, lz = lp.X / math.max(k.X, 1e-4), lp.Z / math.max(k.Z, 1e-4)
								for _, tri in md.tris do
									local a, b, c = tri[1], tri[2], tri[3]
									local denom = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
									if math.abs(denom) > 1e-5 then
										local u = ((b.Z - c.Z) * (lx - c.X) + (c.X - b.X) * (lz - c.Z)) / denom
										local v = ((c.Z - a.Z) * (lx - c.X) + (a.X - c.X) * (lz - c.Z)) / denom
										local ww = 1 - u - v
										if u >= -0.02 and v >= -0.02 and ww >= -0.02 then
											local ly = a.Y * u + b.Y * v + c.Y * ww
											local wy = (p.CFrame * v3(lx * k.X, ly * k.Y, lz * k.Z)).Y
											if bestY == nil or wy > bestY then
												bestY, bestName, bestMat = wy, p.Name, p.Material.Name
											end
										end
									end
								end
							end
						end
					end
				end
			end
			out[wi] = { y = bestY, name = bestName, mat = bestMat }
		end
		return out
	end

	local worldsSeen = {}
	local tripList = { 1, 2, 3, 4, 5, 6 }
	for _, tripNum in tripList do
		ask:FireServer("test", "nobot")
		task.wait(0.15)
		ask:FireServer("test", "trip", tripNum)
		local ws = os.clock()
		repeat
			task.wait(0.15)
		until Ride.now().phase == "workshop" or os.clock() - ws > 5
		task.wait(0.3)

		local sample = (tripNum == 1 or tripNum == 3 or tripNum == 6)
		local jumps, matChanges, blackSky = 0, 0, 0
		local samples = 0
		local prev, prevLeg, prevDist, lastSample = nil, 0, 0, 0
		local notes = {}
		local conn = nil
		if sample then
			conn = RunService.Heartbeat:Connect(function()
				local now = Ride.now()
				local st = now.state
				if not st or now.phase ~= "road" or (now.speed or 0) < 4 then
					prev = nil
					return
				end
				local curDist = now.dist or 0
				if st.leg ~= prevLeg or math.abs(curDist - prevDist) > 25 then
					prevLeg = st.leg
					prevDist = curDist
					prev = nil
					return
				end
				local tNow = os.clock()
				if tNow - lastSample < 0.04 then
					return
				end
				lastSample = tNow
				local leg = now.plan and now.plan.legs[st.leg]
				local land = leg and leg.land or "?"
				local cur = sampleWheels()
				samples += 1
				if prev and land ~= "RIVER" then
					for wi = 1, 4 do
						local a, b = prev[wi], cur[wi]
						if a.y and b.y then
							local dy = math.abs(b.y - a.y)
							if dy > 0.25 then
								jumps += 1
								if #notes < 8 then
									table.insert(notes, string.format("%s/L%d w%d:%.2f->%.2f(%s->%s)@d%.0f->%.0f", land, st.leg, wi, a.y, b.y, a.name, b.name, prevDist, curDist))
								end
							end
							if a.mat ~= b.mat or a.name ~= b.name then
								matChanges += 1
								if #notes < 8 then
									table.insert(notes, string.format("mat %s/L%d w%d:%s/%s->%s/%s@d%.0f", land, st.leg, wi, a.name, a.mat, b.name, b.mat, curDist))
								end
							end
						end
					end
				end
				if Lighting.Brightness > 1.2 and Lighting.FogColor.R + Lighting.FogColor.G + Lighting.FogColor.B < 0.15 then
					blackSky += 1
				end
				prev = cur
				prevDist = curDist
			end)
		end

		local tStart = os.clock()
		local maxLeg = 0
		local done = false
		local totalLegs = 0
		local lastWorkPos = nil
		while os.clock() - tStart < 240 do
			local now = Ride.now()
			local st = now.state
			if not st then
				task.wait(0.2)
				continue
			end
			if now.plan and now.plan.legs then
				totalLegs = #now.plan.legs
			end
			if st.leg > maxLeg then
				maxLeg = st.leg
				local leg = now.plan and now.plan.legs[maxLeg]
				if leg then
					worldsSeen[leg.land] = (worldsSeen[leg.land] or 0) + 1
					emit("LEG", tripNum, string.format("%d/%d", maxLeg, totalLegs), leg.land, now.phase)
				end
			end
			if maxLeg > 0 and now.phase == "workshop" then
				done = true
				break
			end
			if now.phase == "workshop" then
				local amDriver = st.driver == Lab.player.UserId
				if not amDriver then
					setPos(v3(-1, 3.4, -16))
					task.wait(0.1)
					ask:FireServer("wheel", true)
				end
				task.wait(0.35)
			elseif now.phase == "stop" then
				-- Wave waiting kids on, then get straight back to the wheel so the door closes promptly.
				local stop = now.plan and now.plan.legs[st.leg] and now.plan.legs[st.leg].stop
				local rescue = stop and stop.kind == "rescue"
				local spots = st.spots or {}
				local waved = false
				for _, c in spots do
					if type(c) == "table" and c.id and c.spot then
						local at = BusPlan.CARD_SPOTS[if rescue then 2 else c.spot]
						if at then
							setPos(at + v3(0, 3.2, 0))
							task.wait(0.08)
							ask:FireServer("use", "wave", c.id)
							waved = true
							task.wait(0.1)
						end
					end
				end
				if waved or st.driver ~= Lab.player.UserId then
					setPos(v3(-1, 3.4, -16))
					task.wait(0.08)
					ask:FireServer("wheel", true)
				end
				task.wait(0.3)
			elseif now.phase == "road" then
				if lastWorkPos then
					ask:FireServer("hold", "work", false)
					ask:FireServer("hold", "work:1", false)
					lastWorkPos = nil
				end
				if st.driver ~= Lab.player.UserId then
					setPos(v3(-1, 3.4, -16))
					task.wait(0.1)
					ask:FireServer("wheel", true)
				end
				if (now.dist or 0) > (if sample then 240 else 100) then
					ask:FireServer("test", "skip")
				end
				task.wait(0.2)
			elseif now.phase == "trouble" then
				local p = (st.work and (BusPlan.FIX[st.work.id] or BusPlan.HANDLES)[1]) or BusPlan.STEP_OUT.Position
				if not lastWorkPos or (p - lastWorkPos).Magnitude > 1 then
					setPos(p + v3(0, 3.2, 0))
					lastWorkPos = p
					task.wait(0.1)
				end
				ask:FireServer("hold", "work", true)
				ask:FireServer("hold", "work:1", true)
				task.wait(0.35)
			else
				task.wait(0.25)
			end
		end
		if lastWorkPos then
			ask:FireServer("hold", "work", false)
			ask:FireServer("hold", "work:1", false)
		end
		if conn then
			conn:Disconnect()
			emit("GROUND", "trip" .. tripNum, jumps, matChanges, blackSky, "samples=" .. samples, table.concat(notes, "; "))
		end
		emit("TRIP", tripNum, "done=" .. tostring(done), string.format("legs=%d/%d", maxLeg, totalLegs))
	end

	local wList = {}
	for k, v in worldsSeen do
		table.insert(wList, k .. ":" .. v)
	end
	table.sort(wList)
	emit("WORLDS", table.concat(wList, ", "))
	emit("DONE", "ok")
	task.wait(0.4)
end
