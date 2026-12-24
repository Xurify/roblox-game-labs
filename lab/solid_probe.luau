--!nocheck
--[[ solid_probe.luau: reusable world solidity, intrusion, ground stability, float, lamp shake, wheel spin,
     4-bot bounds fuzz, and multi-trip error probe for The Bus Game.
     Driven by lab/solid_probe.py via lab/lab.py. Prints machine-readable SOLID_PROBE lines. ]]
local OPTIONS = {} --OPTIONS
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
	local GROUND = BusPlan.GROUND -- -1.5

	local function emit(kind: string, ...)
		local parts = { ... }
		for i, v in parts do
			parts[i] = tostring(v)
		end
		print("SOLID_PROBE " .. kind .. "|" .. table.concat(parts, "|"))
	end

	-- Wait for game ready
	local t0 = os.clock()
	while not Lab.player:GetAttribute("Ready") do
		if os.clock() - t0 > 120 then
			emit("FATAL", "not ready after 120s")
			return
		end
		task.wait(0.1)
	end
	local Ride = require(client.Ride)
	local Road = require(client.Road)
	local Solid = require(client.Solid)
	local Hands = require(client.Hands)
	local Stock = nil
	pcall(function()
		Stock = require(client.Places.Workshop.Stock)
	end)
	task.wait(0.8)
	Ride.play()
	emit("INFO", "ready_s", string.format("%.2f", os.clock() - t0))

	local function hum()
		local c = Lab.player.Character
		return c and c:FindFirstChildOfClass("Humanoid"), Lab.root()
	end
	local function setPos(p: Vector3)
		local h, r = hum()
		if not h or not r then
			return
		end
		if h.Sit then
			h.Sit = false
			task.wait(0.12)
		end
		r.AssemblyLinearVelocity = Vector3.zero
		Lab.player.Character:PivotTo(cf(p.X, p.Y, p.Z))
		task.wait(0.08)
	end
	local function startTrip(tripNum: number): boolean
		ask:FireServer("test", "nobot")
		task.wait(0.2)
		ask:FireServer("test", "trip", tripNum)
		local ws = os.clock()
		repeat
			task.wait(0.2)
		until Ride.now().phase == "workshop" or os.clock() - ws > 6
		task.wait(0.4)
		-- Release any stale seat state from the previous trip, then sit at the wheel once and fire wheel=true
		local go = os.clock()
		local tries = 0
		repeat
			ask:FireServer("test", "nobot")
			local st = Ride.now().state
			local amDriver = st and st.driver == Lab.player.UserId
			if not amDriver then
				if tries % 2 == 0 then
					setPos(v3(-1, 3.4, -16))
					task.wait(0.15)
				end
				ask:FireServer("wheel", true)
				tries += 1
			end
			task.wait(0.45)
		until Ride.now().phase ~= "workshop" or os.clock() - go > 12
		return Ride.now().phase ~= "workshop"
	end
	local function settleInWorkshop(tripNum: number)
		ask:FireServer("test", "nobot")
		task.wait(0.2)
		ask:FireServer("test", "trip", tripNum)
		local since = os.clock()
		repeat
			ask:FireServer("test", "nobot")
			ask:FireServer("wheel", false)
			local r = Lab.root()
			if r then
				Lab.player.Character:PivotTo(cf(BusPlan.STEP_OUT.Position + v3(0, 3.4, 0)))
			end
			task.wait(0.1)
			if Ride.now().phase ~= "workshop" and os.clock() - since > 1.2 then
				ask:FireServer("test", "trip", tripNum)
				since = os.clock()
				task.wait(0.6)
			elseif not r or r.Position.X < 11 then
				since = os.clock()
			end
		until os.clock() - since > 1.8 or os.clock() - t0 > 180
		task.wait(0.6)
	end

	-- Compute world-space AABB of an oriented BasePart
	local function worldAABB(p: BasePart): (Vector3, Vector3)
		local h = p.Size * 0.5
		local c = p.CFrame
		local ex = math.abs(c.XVector.X) * h.X + math.abs(c.YVector.X) * h.Y + math.abs(c.ZVector.X) * h.Z
		local ey = math.abs(c.XVector.Y) * h.X + math.abs(c.YVector.Y) * h.Y + math.abs(c.ZVector.Y) * h.Z
		local ez = math.abs(c.XVector.Z) * h.X + math.abs(c.YVector.Z) * h.Y + math.abs(c.ZVector.Z) * h.Z
		local pos = c.Position
		return v3(pos.X - ex, pos.Y - ey, pos.Z - ez), v3(pos.X + ex, pos.Y + ey, pos.Z + ez)
	end

	local function overlaps(loA: Vector3, hiA: Vector3, loB: Vector3, hiB: Vector3): boolean
		return loA.X < hiB.X
			and hiA.X > loB.X
			and loA.Y < hiB.Y
			and hiA.Y > loB.Y
			and loA.Z < hiB.Z
			and hiA.Z > loB.Z
	end

	-- ---------------------------------------------------------------- EditableMesh vertex/triangle cache (always destroys em!)
	local meshCache: { [any]: any } = {}
	local function getMeshData(p: MeshPart, wantTris: boolean?)
		local ok, key = pcall(function()
			local mc = (p :: any).MeshContent
			return mc.Object or (mc.Uri ~= nil and mc.Uri ~= "" and mc.Uri) or p
		end)
		if not ok then
			return nil
		end
		local cached = meshCache[key]
		if cached == false then
			return nil
		end
		if cached and (not wantTris or cached.tris) then
			return cached
		end
		local em = nil
		for _ = 1, 2 do
			local good, res = pcall(function()
				return (AssetService :: any):CreateEditableMeshAsync((p :: any).MeshContent)
			end)
			if good and res then
				em = res
				break
			end
			task.wait(0.05)
		end
		if not em then
			meshCache[key] = false
			return nil
		end
		local verts = em:GetVertices()
		local posMap = {}
		local pts = {}
		local step = math.max(1, math.floor(#verts / 900))
		local lo, hi = Vector3.one * math.huge, Vector3.one * -math.huge
		for i, vid in verts do
			local pos = em:GetPosition(vid)
			if wantTris then
				posMap[vid] = pos
			end
			lo, hi = lo:Min(pos), hi:Max(pos)
			if (i - 1) % step == 0 then
				table.insert(pts, pos)
			end
		end
		local tris = nil
		if wantTris then
			tris = {}
			for _, fid in em:GetFaces() do
				local fv = em:GetFaceVertices(fid)
				local a, b, c = posMap[fv[1]], posMap[fv[2]], posMap[fv[3]]
				if a and b and c then
					table.insert(tris, { a, b, c })
				end
			end
		end
		local size = em:GetSize()
		pcall(function()
			em:Destroy()
		end)
		local data = { lo = lo, hi = hi, pts = pts, tris = tris, size = size }
		meshCache[key] = data
		return data
	end

	-- Exact triangle-surface Y sample at world (wx, wz) for a MeshPart
	local function sampleMeshY(p: MeshPart, wx: number, wz: number): number?
		local md = getMeshData(p, true)
		if not md or not md.tris then
			return nil
		end
		local k = p.Size / (md.size or p.Size)
		local inv = p.CFrame:Inverse()
		local lp = inv * v3(wx, 0, wz)
		local lx, lz = lp.X / math.max(k.X, 1e-4), lp.Z / math.max(k.Z, 1e-4)
		local bestY = nil
		for _, tri in md.tris do
			local a, b, c = tri[1], tri[2], tri[3]
			local denom = (b.Z - c.Z) * (a.X - c.X) + (c.X - b.X) * (a.Z - c.Z)
			if math.abs(denom) > 1e-5 then
				local u = ((b.Z - c.Z) * (lx - c.X) + (c.X - b.X) * (lz - c.Z)) / denom
				local v = ((c.Z - a.Z) * (lx - c.X) + (a.X - c.X) * (lz - c.Z)) / denom
				local w = 1 - u - v
				if u >= -0.02 and v >= -0.02 and w >= -0.02 then
					local ly = a.Y * u + b.Y * v + c.Y * w
					local wy = (p.CFrame * v3(lx * k.X, ly * k.Y, lz * k.Z)).Y
					if bestY == nil or wy > bestY then
						bestY = wy
					end
				end
			end
		end
		return bestY
	end

	-- ---------------------------------------------------------------- Solid wall box helpers
	local function collectSolidBoxes(): { { lo: Vector3, hi: Vector3, part: BasePart } }
		local out = {}
		local s = workspace:FindFirstChild("Solid")
		if s then
			for _, d in s:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide and d.Name ~= "Edge" then
					local lo, hi = worldAABB(d)
					table.insert(out, { lo = lo, hi = hi, part = d })
				end
			end
		end
		return out
	end

	local function isCollidablePoint(pt: Vector3, solidBoxes: { { lo: Vector3, hi: Vector3, part: BasePart } }, pad: number?): boolean
		local r = pad or 1.0
		local lo = v3(pt.X - r, pt.Y - 1.2, pt.Z - r)
		local hi = v3(pt.X + r, pt.Y + 1.2, pt.Z + r)
		for _, b in solidBoxes do
			if overlaps(lo, hi, b.lo, b.hi) then
				return true
			end
		end
		return false
	end

	local function isStockPart(inst: Instance): boolean
		if not Stock or not Stock.PARTS then
			return false
		end
		local cur: Instance? = inst
		while cur and cur ~= workspace do
			if Stock.PARTS[cur.Name] then
				return true
			end
			cur = cur.Parent
		end
		return false
	end

	local function isFigurePart(inst: Instance): boolean
		local cur: Instance? = inst
		while cur and cur ~= workspace do
			if cur:IsA("Model") and (cur:FindFirstChild("Head") or cur:FindFirstChild("Jumper") or cur.Name == "tortoise" or cur.Name == "hound") then
				return true
			end
			cur = cur.Parent
		end
		return false
	end

	local IGNORE_SUBSTR = {
		"sky", "sun", "moon", "rain", "snow", "fog", "mist", "veil", "sheet", "cloud",
		"bird", "dust", "spark", "smoke", "air", "spot", "beam", "shadow", "glow", "lit",
		"dusk", "water", "river", "sea", "foam", "puddle", "ice", "cone", "edge", "wall",
		"rope", "wire", "cord", "chalk", "dot", "bolt", "passinglight", "ring", "valley",
		"ground", "land", "road", "cobble", "path", "kerb", "floor", "walk", "lawn",
		"field", "bank", "slope", "hill", "meadow", "grass", "wash", "steam",
		"curtain", "glass", "pane", "window", "door", "hatch", "flags", "string", "swing",
		"prop", "trolley", "bridge", "hook", "quilt", "shore", "train", "puff", "balloon",
		"leaves", "cat", "sheep", "reeds", "trim",
	}
	local function isIgnoredName(name: string): boolean
		local low = string.lower(name)
		for _, tok in IGNORE_SUBSTR do
			if string.find(low, tok, 1, true) then
				return true
			end
		end
		return false
	end

	local GROUND_NAME = {
		"road", "cobble", "path", "walk", "ground", "land", "valley", "floor", "lawn", "field",
		"bank", "slope", "hill", "meadow", "grass", "kerb", "slab", "paving", "pave", "asphalt",
		"stone", "bridge", "ramp", "ford", "bed", "shore", "deck", "pier", "jetty", "yard",
		"turf", "leaves", "chalk", "puddle",
	}
	local function isGroundPart(p: BasePart): boolean
		local low = string.lower(p.Name)
		if string.find(low, "wall", 1, true) or string.find(low, "verge", 1, true) then
			return false
		end
		for _, tok in GROUND_NAME do
			if string.find(low, tok, 1, true) then
				return true
			end
		end
		return false
	end

	-- ---------------------------------------------------------------- PROBE B: Bounding-box intrusions
	local BOX_WORKSHOP = { lo = v3(-33.5, GROUND + 0.15, -54.5), hi = v3(41.5, 24.5, 43.5) }
	local BOX_SHELTER = { lo = v3(12.5, GROUND + 0.15, -44), hi = v3(37.5, 16, 14) }
	local BOX_BUS = { lo = v3(-8.4, 0.25, -23.0), hi = v3(8.4, 9.0, 24.0) }

	local function meshHasVertexInside(p: MeshPart, box: { lo: Vector3, hi: Vector3 }): Vector3?
		local md = getMeshData(p, false)
		if not md then
			return nil
		end
		local k = p.Size / (md.size or p.Size)
		for _, lp in md.pts do
			local wp = p.CFrame * (lp * k)
			if wp.X > box.lo.X and wp.X < box.hi.X and wp.Y > box.lo.Y and wp.Y < box.hi.Y and wp.Z > box.lo.Z and wp.Z < box.hi.Z then
				return wp
			end
		end
		return nil
	end

	local function checkIntrusions(label: string, target: string, box: { lo: Vector3, hi: Vector3 })
		local world = workspace:FindFirstChild("World")
		if not world then
			return 0
		end
		local road = world:FindFirstChild("Road")
		local hits = {}
		local function scan(folder: Instance?, source: string)
			if not folder then
				return
			end
			for _, d in folder:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.92 and d.Name ~= "PassingLight" and d.Name ~= "Moon" and d.Name ~= "Sun" then
					if d.Position.Y > 4000 then
						continue
					end
					if source == "Road" and (d.Name == "Sun" or string.find(d.Name, "^ring") or string.find(d.Name, "^bell") or string.find(string.lower(d.Name), "rain", 1, true)) then
						continue
					end
					if source == "Road" and d.Parent and (d.Parent.Name == "Weather" or d.Parent.Name == "Rain" or d.Parent.Name == "Mist") then
						continue
					end
					if d.Name == "Air" or d.Name == "Spark" or d.Name == "Spot" or d.Name == "Rope" then
						continue
					end
					if source == "Road" and d.Size.Magnitude < 0.5 then
						continue
					end
					local lo, hi = worldAABB(d)
					if overlaps(lo, hi, box.lo, box.hi) then
						if hi.Y <= GROUND + 0.08 and target ~= "bus" then
							continue
						end
						-- For concave shells surrounding the bus (Hall_*), test actual mesh vertices inside bus!
						local note = ""
						if d:IsA("MeshPart") and math.max(d.Size.X, d.Size.Y, d.Size.Z) > 30 and target == "bus" then
							local hitPt = meshHasVertexInside(d, box)
							if not hitPt then
								continue
							end
							note = string.format("v(%.1f,%.1f,%.1f)", hitPt.X, hitPt.Y, hitPt.Z)
						end
						table.insert(
							hits,
							string.format(
								"%s/%s@(%.1f,%.1f,%.1f)s(%.1f,%.1f,%.1f)%s",
								source,
								d.Name,
								d.Position.X,
								d.Position.Y,
								d.Position.Z,
								d.Size.X,
								d.Size.Y,
								d.Size.Z,
								note
							)
						)
					end
				end
			end
		end
		if target == "workshop" then
			scan(road, "Road")
			for _, ch in world:GetChildren() do
				if string.find(ch.Name, "^Place_") and ch.Name ~= "Place_workshop" then
					scan(ch, ch.Name)
				end
			end
		elseif target == "shelter" then
			scan(road, "Road")
			for _, ch in world:GetChildren() do
				if string.find(ch.Name, "^Place_") and ch.Name ~= "Place_shelter" then
					scan(ch, ch.Name)
				end
			end
		elseif target == "bus" then
			scan(road, "Road")
			for _, ch in world:GetChildren() do
				if string.find(ch.Name, "^Place_") then
					scan(ch, ch.Name)
				end
			end
		end
		emit("INTRUDE", label, target, #hits, table.concat(hits, "; ", 1, math.min(#hits, 8)))
		return #hits
	end

	-- ---------------------------------------------------------------- PROBE A: Walk-through / solidity check
	local function checkSolidity(label: string, walkBounds: Rect?, checkRoad: boolean, includePlaces: boolean)
		local world = workspace:FindFirstChild("World")
		if not world then
			return 0
		end
		local solidBoxes = collectSolidBoxes()
		local candidates = {}
		local function addFrom(container: Instance?, tag: string)
			if not container then
				return
			end
			for _, d in container:GetDescendants() do
				if d:IsA("BasePart") and d.Transparency < 0.5 and d.Position.Y < 4000 then
					local maxDim = math.max(d.Size.X, d.Size.Y, d.Size.Z)
					if maxDim <= 2.0 then
						continue
					end
					if isIgnoredName(d.Name) or isGroundPart(d) or isStockPart(d) or isFigurePart(d) then
						continue
					end
					local lo, hi = worldAABB(d)
					if hi.Y < GROUND + 1.5 or lo.Y > GROUND + 5.0 then
						continue
					end
					if walkBounds then
						if hi.X < walkBounds.Min.X or lo.X > walkBounds.Max.X or hi.Z < walkBounds.Min.Y or lo.Z > walkBounds.Max.Y then
							continue
						end
					elseif math.abs(d.Position.X) > 45 or math.abs(d.Position.Z) > 75 then
						continue
					end
					table.insert(candidates, { part = d, tag = tag, lo = lo, hi = hi })
				end
			end
		end
		if includePlaces then
			for _, ch in world:GetChildren() do
				if string.find(ch.Name, "^Place_") then
					addFrom(ch, ch.Name)
				end
			end
		end
		if checkRoad then
			addFrom(world:FindFirstChild("Road"), "Road")
		end

		local passedThrough = {}
		-- Also check Road props in the immediate stop zone for non-ground items without Solid coverage
		-- (skip tiny flat ground-level clutter like dropped scooter under knee height 1.7)
		for _, c in candidates do
			local p = c.part
			local lo, hi = c.lo, c.hi
			local maxDim = math.max(p.Size.X, p.Size.Y, p.Size.Z)
			if p:IsA("MeshPart") and maxDim > 6 then
				local md = getMeshData(p, false)
				if md then
					local k = p.Size / (md.size or p.Size)
					local cells = {}
					local unblocked = 0
					local samplePt = nil
					for _, localP in md.pts do
						local wp = p.CFrame * (localP * k)
						if wp.Y >= GROUND + 1.8 and wp.Y <= GROUND + 4.4 then
							if not walkBounds or (wp.X >= walkBounds.Min.X + 1.0 and wp.X <= walkBounds.Max.X - 1.0 and wp.Z >= walkBounds.Min.Y + 1.0 and wp.Z <= walkBounds.Max.Y - 1.0) then
								if math.abs(wp.X) < 9.2 and math.abs(wp.Z) < 24.5 then
									continue
								end
								local key = math.floor(wp.X / 4) .. "," .. math.floor(wp.Z / 4)
								if not cells[key] then
									cells[key] = true
									if not p.CanCollide and not isCollidablePoint(wp, solidBoxes, 1.5) then
										unblocked += 1
										samplePt = samplePt or wp
									end
								end
							end
						end
					end
					if unblocked > 0 and samplePt then
						table.insert(
							passedThrough,
							string.format("%s/%s[x%d]@(%.1f,%.1f,%.1f)", c.tag, p.Name, unblocked, samplePt.X, samplePt.Y, samplePt.Z)
						)
					end
				end
			else
				local mid = (lo + hi) * 0.5
				if math.abs(mid.X) < 9.0 and math.abs(mid.Z) < 24.5 then
					continue
				end
				if not p.CanCollide and not isCollidablePoint(v3(mid.X, GROUND + 2.8, mid.Z), solidBoxes, 1.1) then
					table.insert(
						passedThrough,
						string.format("%s/%s@(%.1f,%.1f,%.1f)s(%.1f,%.1f,%.1f)", c.tag, p.Name, mid.X, mid.Y, mid.Z, p.Size.X, p.Size.Y, p.Size.Z)
					)
				end
			end
		end
		emit("SOLID_PASS", label, #candidates, #passedThrough, table.concat(passedThrough, "; ", 1, math.min(#passedThrough, 10)))
		return #passedThrough
	end

	-- ---------------------------------------------------------------- PROBE E: Lamp shake & Wheel spin
	local function checkLampShake()
		local lamps = {}
		for _, p in workspace:GetDescendants() do
			if p:IsA("BasePart") and p.Transparency < 1 and p.Position.Magnitude < 90 then
				local low = string.lower(p.Name)
				if string.find(low, "lamp", 1, true) or string.find(low, "^post") then
					lamps[p] = { prev = p.Position, prevD = Vector3.zero, maxJerk = 0, maxMove = 0 }
				end
			end
		end
		setPos(BusPlan.STEP_OUT.Position + v3(0, 3.4, 0))
		local h = hum()
		local ws = os.clock()
		while os.clock() - ws < 3.5 do
			if h then
				h:MoveTo(v3(16, GROUND + 3.2, if (os.clock() - ws) % 2.2 < 1.1 then 18 else -22))
			end
			RunService.Heartbeat:Wait()
			for p, st in lamps do
				if p.Parent then
					local d = p.Position - st.prev
					local jerk = (d - st.prevD).Magnitude
					st.maxJerk = math.max(st.maxJerk, jerk)
					st.maxMove = math.max(st.maxMove, d.Magnitude)
					st.prev, st.prevD = p.Position, d
				end
			end
		end
		if h and Lab.root() then
			h:MoveTo(Lab.root().Position)
		end
		local bad = {}
		for p, st in lamps do
			if st.maxJerk > 0.02 then
				table.insert(bad, string.format("%s/%s:jerk=%.4f,move=%.4f", p.Parent and p.Parent.Name or "?", p.Name, st.maxJerk, st.maxMove))
			end
		end
		table.sort(bad)
		emit("LAMP_SHAKE", #bad, table.concat(bad, "; ", 1, math.min(#bad, 6)))
	end

	local function checkWheelSpin(label: string)
		local wheels = {}
		local world = workspace:FindFirstChild("World")
		local bus = world and world:FindFirstChild("Bus")
		if bus then
			for _, d in bus:GetDescendants() do
				if d:IsA("BasePart") and string.find(string.lower(d.Name), "wheel", 1, true) then
					if d.Position.Y < 2.5 and math.abs(d.Position.X) > 4.5 then
						wheels[d] = d.CFrame
					end
				end
			end
		end
		local spinCount, maxRot, maxSpd, nWheels = 0, 0, 0, 0
		for _ in wheels do
			nWheels += 1
		end
		local ws = os.clock()
		while os.clock() - ws < 2.0 do
			RunService.Heartbeat:Wait()
			local sp = Ride.now().speed or 0
			maxSpd = math.max(maxSpd, math.abs(sp))
			for w, init in wheels do
				local _, angle = (w.CFrame * init:Inverse()):ToAxisAngle()
				maxRot = math.max(maxRot, math.abs(angle))
			end
		end
		for w, init in wheels do
			local _, angle = (w.CFrame * init:Inverse()):ToAxisAngle()
			if math.abs(angle) > 1e-3 then
				spinCount += 1
			end
		end
		emit("WHEEL_SPIN", label, spinCount, string.format("maxRot=%.5f,maxSpeed=%.5f,nWheels=%d", maxRot, maxSpd, nWheels))
	end

	-- ---------------------------------------------------------------- PROBE D: Floating figures & grounded props
	local function checkFloats(label: string, includePlaces: boolean)
		local world = workspace:FindFirstChild("World")
		if not world then
			return 0
		end
		local floats = {}
		local function checkFigureModel(m: Model, owner: string)
			if isStockPart(m) then
				return
			end
			local minY, maxY = math.huge, -math.huge
			local sumX, sumZ, cnt = 0, 0, 0
			for _, p in m:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.8 and p.Name ~= "Ice" and p.Name ~= "Spot" then
					local lo, hi = worldAABB(p)
					minY = math.min(minY, lo.Y)
					maxY = math.max(maxY, hi.Y)
					sumX += p.Position.X
					sumZ += p.Position.Z
					cnt += 1
				end
			end
			if cnt == 0 or maxY > 100 then
				return
			end
			local x, z = sumX / cnt, sumZ / cnt
			local place = world:FindFirstChild(owner)
			local pivotPos = if place and place:IsA("Model") then place:GetPivot().Position else Vector3.zero
			local lx, lz = x - pivotPos.X, z - pivotPos.Z
			local floorY = GROUND
			if owner == "Place_workshop" and lx > 31 and lx < 41.5 and lz > -54.5 and lz < -43 then
				floorY = GROUND + 3.75 -- Marge's office floor
			elseif math.abs(x) < 8.6 and math.abs(z) < 24 and minY > -0.2 then
				return
			end
			local gap = minY - floorY
			if gap > 0.3 then
				table.insert(floats, string.format("%s/%s:gap=%.2f@(%.1f,%.1f,%.1f)", owner, m.Name, gap, x, minY, z))
			end
		end

		if includePlaces then
			for _, ch in world:GetChildren() do
				if string.find(ch.Name, "^Place_") then
					for _, sub in ch:GetChildren() do
						if sub:IsA("Model") and not string.find(sub.Name, "^Stock_") then
							checkFigureModel(sub, ch.Name)
						end
					end
				end
			end
		end
		-- Check cats and grounded props on Road near bus, relative to the actual road elevation at their position
		local rFolder = world:FindFirstChild("Road")
		local road = Road.now
		local path = if road and road.scene then road.scene.path else nil
		local curD = if road then road.from + road.distance else 0
		if rFolder then
			for _, p in rFolder:GetDescendants() do
				if p:IsA("BasePart") and p.Transparency < 0.8 and p.Position.Y < 4000 and math.abs(p.Position.Z) < 160 and math.abs(p.Position.X) < 35 then
					local low = string.lower(p.Name)
					if string.find(low, "lit", 1, true) then
						continue
					end
					-- Compute exact rendered road height at this prop's longitudinal distance (including pitch slope!)
					local roadY = 0
					if path and road and road.frame then
						roadY = (road.frame * path:pose(curD - p.Position.Z)).Position.Y
					end
					if string.find(low, "cat", 1, true) then
						local lo, _ = worldAABB(p)
						-- Green.wall capstones sit at LOW (-2.1) + 2.915 = +0.815 above the road surface at the cat's s.
						local wallTop = roadY + 0.815
						local gap = lo.Y - wallTop
						if math.abs(gap) > 0.35 then
							table.insert(floats, string.format("Road/%s:wallGap=%.2f@(%.1f,%.1f,%.1f)wall=%.2f", p.Name, gap, p.Position.X, lo.Y, p.Position.Z, wallTop))
						end
					elseif
						string.find(low, "bench", 1, true)
						or string.find(low, "crates", 1, true)
						or string.find(low, "bins", 1, true)
						or string.find(low, "phone", 1, true)
						or string.find(low, "letterbox", 1, true)
						or string.find(low, "churns", 1, true)
						or string.find(low, "scooter", 1, true)
					then
						local lo, _ = worldAABB(p)
						local gap = lo.Y - (roadY + GROUND + 0.06) -- pavement is roadY + (-1.44)
						if gap > 0.3 then
							table.insert(floats, string.format("Road/%s:gap=%.2f@(%.1f,%.1f,%.1f)", p.Name, gap, p.Position.X, lo.Y, p.Position.Z))
						end
					end
				end
			end
		end
		emit("FLOAT", label, #floats, table.concat(floats, "; ", 1, math.min(#floats, 8)))
		return #floats
	end

	-- ---------------------------------------------------------------- PROBE C: Ground stability (exact surface triangle!)
	local function sampleGroundUnderWheels(): { { y: number?, name: string, mat: string } }
		local road = Road.now
		local wheels = {
			v3(-7.5, GROUND, -9.2),
			v3(7.5, GROUND, -9.2),
			v3(-7.5, GROUND, 14.2),
			v3(7.5, GROUND, 14.2),
		}
		local out = {}
		local items = if road and road.scene then road.scene.items else {}
		for wi, w in wheels do
			local bestY, bestName, bestMat = nil, "NONE", "NONE"
			for _, item in items do
				if item.ground then
					local p = item.part
					local low = string.lower(p.Name)
					-- Only drivable street surface (ignore sidewalk/banks/fields/puddles/leaves/valley)
					if low == "street" or low == "bridge" or low == "ramp" then
						local lo, hi = worldAABB(p)
						if lo.X <= w.X and hi.X >= w.X and lo.Z <= w.Z and hi.Z >= w.Z and p.Position.Y < 4000 then
							local sy = if p:IsA("MeshPart") then sampleMeshY(p, w.X, w.Z) else hi.Y
							if sy and (bestY == nil or sy > bestY) then
								bestY = sy
								bestName = p.Name
								bestMat = p.Material.Name
							end
						end
					end
				end
			end
			out[wi] = { y = bestY, name = bestName, mat = bestMat }
		end
		return out
	end

	-- ---------------------------------------------------------------- PROBE G: 4-bot random-walk bounds fuzz
	local function fuzzFourBots(label: string, seconds: number)
		local bounds = Solid.bounds()
		if not bounds then
			return 0
		end
		local bots = {}
		for i = 1, 4 do
			local b = Instance.new("Part")
			b.Name = "FuzzBot" .. i
			b.Shape = Enum.PartType.Ball
			b.Size = v3(2.2, 4.0, 2.2)
			b.Transparency = 1
			b.CanCollide = true
			b.Anchored = false
			b.CFrame = cf(BusPlan.STEP_OUT.Position + v3(0, 3.2, (i - 2.5) * 1.5))
			b.Parent = workspace
			local bv = Instance.new("BodyVelocity")
			bv.MaxForce = v3(1e5, 0, 1e5)
			bv.Velocity = Vector3.zero
			bv.Parent = b
			table.insert(bots, { part = b, vel = bv, dir = v3(1, 0, 0), nextTurn = 0 })
		end
		local falls = 0
		local rng = Random.new(12345 + #label)
		local ws = os.clock()
		while os.clock() - ws < seconds do
			local nowT = os.clock() - ws
			for _, bot in bots do
				if nowT >= bot.nextTurn then
					local a = rng:NextNumber(0, math.pi * 2)
					bot.dir = v3(math.cos(a), 0, math.sin(a))
					bot.vel.Velocity = bot.dir * 22
					bot.nextTurn = nowT + rng:NextNumber(0.3, 1.2)
				end
				local p = bot.part.Position
				if p.Y < GROUND - 4 or p.X < bounds.Min.X - 3 or p.X > bounds.Max.X + 3 or p.Z < bounds.Min.Y - 3 or p.Z > bounds.Max.Y + 3 then
					falls += 1
					bot.part.CFrame = cf(BusPlan.STEP_OUT.Position + v3(0, 3.2, 0))
				end
			end
			RunService.Heartbeat:Wait()
		end
		for _, bot in bots do
			bot.part:Destroy()
		end
		emit("FALL_OFF", label, string.format("%.1fs", seconds), falls)
		return falls
	end

	-- ---------------------------------------------------------------- PROBE H: First-person camera inside solid wall/part
	local camInWallCount = 0
	local camInWallNotes = {}
	local function checkCamInWall(context: string)
		local cam = workspace.CurrentCamera
		if not cam then
			return
		end
		local p = cam.CFrame.Position
		-- Check Solid collision boxes (skip invisible Edge boundary walls)
		local solid = workspace:FindFirstChild("Solid")
		if solid then
			for _, d in solid:GetDescendants() do
				if d:IsA("BasePart") and d.CanCollide and d.Name ~= "Edge" then
					local q = d.CFrame:PointToObjectSpace(p)
					local hs = d.Size * 0.5
					if math.abs(q.X) < hs.X - 0.15 and math.abs(q.Y) < hs.Y - 0.15 and math.abs(q.Z) < hs.Z - 0.15 then
						camInWallCount += 1
						if #camInWallNotes < 8 then
							table.insert(camInWallNotes, string.format("%s:%s/%s@(%.1f,%.1f,%.1f)", context, d.Parent and d.Parent.Name or "?", d.Name, p.X, p.Y, p.Z))
						end
						return
					end
				end
			end
		end
	end

	-- ---------------------------------------------------------------- MAIN RUN
	-- Phase 1: Workshop checks (before trip 1)
	settleInWorkshop(1)
	checkCamInWall("workshop_start")
	checkIntrusions("workshop_start", "workshop", BOX_WORKSHOP)
	checkIntrusions("workshop_start", "bus", BOX_BUS)
	checkSolidity("workshop", Solid.bounds(), true, true)
	checkLampShake()
	checkWheelSpin("workshop_start")
	checkFloats("workshop", true)
	if OPTIONS.fuzz_seconds and OPTIONS.fuzz_seconds > 0 then
		fuzzFourBots("workshop", math.min(OPTIONS.fuzz_seconds, 10))
	end

	-- Phase 2: Drive trips 1..6 (checking ground every frame on trips 1, 3, 6)
	local tripsToRun = OPTIONS.trips or { 1, 2, 3, 4, 5, 6 }
	local seenWorlds = {}
	for _, tripNum in tripsToRun do
		local started = startTrip(tripNum)
		if not started then
			emit("TRIP_DONE", tripNum, "lastLeg=0", "phase=workshop_failed_start")
			continue
		end
		local tripStart = os.clock()
		local sampleGround = (tripNum == 1 or tripNum == 3 or tripNum == 6)
		local prevGround = nil
		local groundJumps, matChanges, blackSky = 0, 0, 0
		local jumpNotes = {}
		local lastLeg = 0
		local doneStops = {}
		local groundConn = nil
		local lastSample = 0
		if sampleGround then
			groundConn = RunService.Heartbeat:Connect(function()
				local now = Ride.now()
				if now.phase ~= "road" or (now.speed or 0) < 2 then
					prevGround = nil
					return
				end
				-- sample at ~30Hz (every frame when under load)
				local tNow = os.clock()
				if tNow - lastSample < 0.03 then
					return
				end
				lastSample = tNow
				local cur = sampleGroundUnderWheels()
				if prevGround then
					for wi = 1, 4 do
						local a, b = prevGround[wi], cur[wi]
						if a.y and b.y then
							local dy = math.abs(b.y - a.y)
							if dy > 0.25 then
								groundJumps += 1
								if #jumpNotes < 6 then
									table.insert(jumpNotes, string.format("w%d:%.2f->%.2f(%s->%s)@d%.0f", wi, a.y, b.y, a.name, b.name, now.dist or 0))
								end
							end
							if a.mat ~= b.mat or a.name ~= b.name then
								matChanges += 1
								if #jumpNotes < 6 then
									table.insert(jumpNotes, string.format("mat w%d:%s/%s->%s/%s@d%.0f", wi, a.name, a.mat, b.name, b.mat, now.dist or 0))
								end
							end
						elseif a.y and not b.y then
							groundJumps += 1
						end
					end
				end
				if Lighting.Brightness > 1.2 and Lighting.FogColor.R + Lighting.FogColor.G + Lighting.FogColor.B < 0.15 then
					blackSky += 1
				end
				prevGround = cur
			end)
		end

		local maxTripTime = OPTIONS.trip_seconds or 42
		while os.clock() - tripStart < maxTripTime do
			local now = Ride.now()
			local st = now.state
			if not st then
				task.wait(0.2)
				continue
			end
			if now.phase == "workshop" and lastLeg > 0 then
				break
			end
			if st.leg ~= lastLeg and st.leg > 0 then
				lastLeg = st.leg
				local leg = now.plan and now.plan.legs[lastLeg]
				if leg and not seenWorlds[leg.land] then
					seenWorlds[leg.land] = true
					emit("WORLD", leg.land, "trip=" .. tripNum, "leg=" .. lastLeg)
				end
			end
					if now.phase == "road" then
						checkCamInWall("drive")
				local h, _ = hum()
				if not Hands.driving and (not h or not h.Sit) then
					setPos(v3(-1, 3.4, -16))
					task.wait(0.15)
					ask:FireServer("wheel", true)
				end
				local leg = now.plan and now.plan.legs[st.leg]
				local land = leg and leg.land or "?"
				if (now.dist or 0) > 60 and not doneStops["bus_" .. land] then
					doneStops["bus_" .. land] = true
					checkIntrusions("drive_" .. land, "bus", BOX_BUS)
					checkFloats("drive_" .. land, false)
				end
				if (now.dist or 0) > (if sampleGround then 160 else 45) then
					ask:FireServer("test", "skip")
				end
				task.wait(0.25)
			elseif now.phase == "stop" then
				local leg = now.plan and now.plan.legs[st.leg]
				local stop = leg and leg.stop
				local id = stop and (stop.home or stop.kind) or "?"
				if stop and stop.kind ~= "workshop" and not doneStops[id] then
					doneStops[id] = true
					ask:FireServer("wheel", false)
					task.wait(0.25)
					setPos(BusPlan.STEP_OUT.Position + v3(0, 3.4, 0))
					task.wait(0.7)
					if stop.kind == "shelter" then
						checkIntrusions("stop_shelter", "shelter", BOX_SHELTER)
					end
					checkCamInWall("stop_" .. id)
					checkIntrusions("stop_" .. id, "bus", BOX_BUS)
					checkSolidity("stop_" .. id .. "_" .. (leg.land or "?"), Solid.bounds(), true, true)
					checkFloats("stop_" .. id, true)
					checkWheelSpin("stop_" .. id)
					if OPTIONS.fuzz_seconds and OPTIONS.fuzz_seconds > 0 and stop.kind == "shelter" then
						fuzzFourBots("shelter", math.min(OPTIONS.fuzz_seconds, 8))
					end
				end
				setPos(v3(-1, 3.4, -16))
				task.wait(0.15)
				ask:FireServer("wheel", true)
				task.wait(0.5)
			elseif now.phase == "trouble" then
				local p = (st.work and (BusPlan.FIX[st.work.id] or BusPlan.HANDLES)[1]) or BusPlan.STEP_OUT.Position
				setPos(p + v3(0, 3.2, 0))
				ask:FireServer("hold", "work", true)
				ask:FireServer("hold", "work:1", true)
				task.wait(0.4)
			else
				task.wait(0.25)
			end
		end
		if groundConn then
			groundConn:Disconnect()
			emit("GROUND_JUMP", "trip" .. tripNum, groundJumps, matChanges, blackSky, table.concat(jumpNotes, "; "))
		end
		emit("TRIP_DONE", tripNum, "lastLeg=" .. lastLeg, "phase=" .. (Ride.now().phase or "?"))
	end

	-- Phase 3: Workshop return check
	if Ride.now().phase == "workshop" then
		checkCamInWall("workshop_return")
		checkIntrusions("workshop_return", "workshop", BOX_WORKSHOP)
		checkWheelSpin("workshop_return")
	end

	-- Phase 4: Direct jump into each built world (HILL, LOW, RIVER), hiding Place_workshop so we check pure road worlds!
	local road = Road.now
	if road and road.jump then
		local world = workspace:FindFirstChild("World")
		local shopModel = world and world:FindFirstChild("Place_workshop")
		local savedParent = shopModel and shopModel.Parent
		if shopModel then
			shopModel.Parent = nil
		end
		local savedHolds = road.holds
		local origSetTravel = road.setTravel
		local origHold = road.hold
		road.holds = {}
		road.setTravel = function() end
		road.hold = function() end
		for _, land in { "HILL", "LOW", "RIVER" } do
			local ok, err = pcall(function()
				road:jump(land, 42, 1600, if land == "RIVER" then 720 else 420)
				for _ = 1, 20 do
					road:step(0.016)
				end
			end)
			if not ok then
				emit("INFO", "jump_err", land, tostring(err))
			end
			task.wait(0.4)
			for _ = 1, 10 do
				road:step(0.016)
			end
			-- Call landscape's each() once (RIVER sets road.sink from Shore.road height)
			if road.scene and road.scene.land and road.scene.land.each then
				pcall(road.scene.land.each, road, road.scene, road.distance, 0.016)
				road:step(0.016)
			end
			-- Toggle speed so Solid rebuilds its Passing collision boxes for this world
			road.speed = 1
			task.wait(0.18)
			road.speed = 0
			task.wait(0.28)
			-- count nearby road items and sample their names
			local nearN = 0
			local names = {}
			local rFolder = world and world:FindFirstChild("Road")
			if rFolder then
				for _, d in rFolder:GetDescendants() do
					if d:IsA("BasePart") and d.Position.Y < 4000 and math.abs(d.Position.Z) < 90 then
						nearN += 1
						if #names < 10 then
							table.insert(names, d.Name)
						end
					end
				end
			end
			emit("INFO", "jump_near", land, nearN, table.concat(names, ","))
			checkIntrusions("jump_" .. land, "bus", BOX_BUS)
			checkSolidity("jump_" .. land, nil, true, false)
			checkFloats("jump_" .. land, false)
		end
		road.setTravel = origSetTravel
		road.hold = origHold
		road.holds = savedHolds
		if shopModel then
			shopModel.Parent = savedParent
		end
	end

	emit("CAM_IN_WALL", camInWallCount, table.concat(camInWallNotes, "; "))
	emit("DONE", "ok")
	task.wait(0.5)
end
