--!strict
-- Co-op PvE Sky-Whale Pods and Sky Leviathan hunts built from pure engine primitives.
-- Whales cruise gently and drop skyglow salvage; Leviathans telegraph 1.5s before
-- lunging (damage halved for rookie bracket < rank 5) and drop stormglass salvage.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Build = require(script.Parent.Build)
local Net = require(script.Parent.Net)
local Ships = require(script.Parent.Ships)
local World = require(script.Parent.World)

export type Creature = {
	id: string,
	kind: "whale" | "leviathan",
	zoneId: string,
	hp: number,
	maxHp: number,
	position: Vector3,
	velocity: Vector3,
	orbitCenter: Vector3,
	orbitRadius: number,
	orbitAngle: number,
	speed: number,
	model: Model,
	root: BasePart,
	nextLungeAt: number,
	telegraphUntil: number,
	targetShipId: string?,
	expiresAt: number,
}

local Creatures = {}

local activeList: { Creature } = {}
local nextId = 1

Creatures.isRookieShip = function(_ship: Ships.Ship): boolean
	return false
end

-- The server only moves an invisible body; Beasts.luau on the client draws the animal around it.
local function buildCreatureModel(kind: "whale" | "leviathan", pos: Vector3, hp: number): (Model, BasePart)
	local model = Instance.new("Model")
	model.Name = if kind == "whale" then "SkyWhale" else "SkyLeviathan"
	model:SetAttribute("Kind", kind)
	model:SetAttribute("Hp", hp)
	model:SetAttribute("MaxHp", hp)
	model:SetAttribute("Angry", false)
	local scale = if kind == "whale" then 1 else 1.55
	local root = Build.part(model, "Body", Vector3.new(12 * scale, 9 * scale, 28 * scale), CFrame.new(pos), {
		color = Color3.fromRGB(62, 98, 140),
		material = Enum.Material.SmoothPlastic,
		anchored = true,
		collide = false,
	})
	root.Transparency = 1
	root.CastShadow = false
	model.PrimaryPart = root
	model.Parent = World.CreaturesFolder
	return model, root
end

function Creatures.spawnWhalePod(now: number, anchorPos: Vector3?)
	local center = anchorPos or Vector3.new(-160, 175, -360)
	local cfg = Config.Creatures.Whale
	for idx = 1, 2 do
		local id = "whale_" .. tostring(nextId)
		nextId += 1
		local angle = idx * math.pi
		local radius = 95 + idx * 25
		local pos = center + Vector3.new(math.cos(angle) * radius, (idx - 1) * 14, math.sin(angle) * radius)
		local model, root = buildCreatureModel("whale", pos, cfg.hp)
		table.insert(activeList, {
			id = id,
			kind = "whale" :: "whale" | "leviathan",
			zoneId = "calm",
			hp = cfg.hp,
			maxHp = cfg.hp,
			position = pos,
			velocity = Vector3.zero,
			orbitCenter = center,
			orbitRadius = radius,
			orbitAngle = angle,
			speed = cfg.speed,
			model = model,
			root = root,
			nextLungeAt = 0,
			telegraphUntil = 0,
			targetShipId = nil,
			expiresAt = now + 420,
		})
	end
	Net.announce("A sky-whale pod surfaces in the Calm Shallows", Color3.fromRGB(130, 230, 255))
end

function Creatures.spawnLeviathan(now: number, anchorPos: Vector3?)
	local center = anchorPos or Vector3.new(120, 255, -1080)
	local cfg = Config.Creatures.Leviathan
	local id = "leviathan_" .. tostring(nextId)
	nextId += 1
	local radius = 140
	local pos = center + Vector3.new(radius, 0, 0)
	local model, root = buildCreatureModel("leviathan", pos, cfg.hp)
	table.insert(activeList, {
		id = id,
		kind = "leviathan" :: "whale" | "leviathan",
		zoneId = "gale",
		hp = cfg.hp,
		maxHp = cfg.hp,
		position = pos,
		velocity = Vector3.zero,
		orbitCenter = center,
		orbitRadius = radius,
		orbitAngle = 0,
		speed = cfg.speed,
		model = model,
		root = root,
		nextLungeAt = now + cfg.lungeCooldown,
		telegraphUntil = 0,
		targetShipId = nil,
		expiresAt = now + 600,
	})
	Net.announce("A leviathan is hunting in Gale Reach", Color3.fromRGB(255, 130, 90))
end

function Creatures.all(): { Creature }
	return activeList
end

function Creatures.nearestTo(position: Vector3, maxRange: number): Creature?
	local best: Creature? = nil
	local bestDist = maxRange
	for _, creature in activeList do
		local dist = (creature.position - position).Magnitude
		if dist <= bestDist then
			bestDist = dist
			best = creature
		end
	end
	return best
end

function Creatures.damage(creature: Creature, amount: number, now: number): boolean
	if creature.hp <= 0 then
		return false
	end
	creature.hp = math.max(0, creature.hp - amount)
	creature.model:SetAttribute("Hp", creature.hp)
	Net.fx({ kind = "creatureHit", pos = creature.position, kindName = creature.kind })

	if creature.hp <= 0 then
		-- Drop floating salvage crates around the defeated creature
		local cfg = if creature.kind == "whale" then Config.Creatures.Whale else Config.Creatures.Leviathan
		for index = 1, cfg.loot do
			local angle = (index / cfg.loot) * math.pi * 2
			local dropPos = creature.position
				+ Vector3.new(math.cos(angle) * 18, math.sin(angle * 2) * 4, math.sin(angle) * 18)
			World.spawnLootCrate(dropPos, creature.zoneId, {
				value = cfg.lootValue,
				material = cfg.material,
				qty = 2,
				mutation = if creature.kind == "leviathan" and index == 1 then "stormcharged" else nil,
				zone = creature.zoneId,
			}, now)
		end
		Net.announce(
			string.format(
				"%s beaten: %d crates of %s adrift",
				if creature.kind == "whale" then "Sky-whale" else "Leviathan",
				cfg.loot,
				Config.MaterialNames[cfg.material] or cfg.material
			),
			Color3.fromRGB(120, 255, 185)
		)
		if creature.model.Parent then
			creature.model:Destroy()
		end
		for idx, item in activeList do
			if item.id == creature.id then
				table.remove(activeList, idx)
				break
			end
		end
		return true
	end
	return false
end

function Creatures.step(dt: number, now: number)
	local leviCfg = Config.Creatures.Leviathan
	for idx = #activeList, 1, -1 do
		local creature = activeList[idx]
		if now >= creature.expiresAt then
			if creature.model.Parent then
				creature.model:Destroy()
			end
			table.remove(activeList, idx)
			continue
		end

		local angularSpeed = creature.speed / math.max(creature.orbitRadius, 30)
		creature.orbitAngle += angularSpeed * dt
		local targetPos = creature.orbitCenter
			+ Vector3.new(
				math.cos(creature.orbitAngle) * creature.orbitRadius,
				math.sin(creature.orbitAngle * 2) * 10,
				math.sin(creature.orbitAngle) * creature.orbitRadius
			)

		-- Leviathan telegraph & lunge attack against nearby ships
		if creature.kind == "leviathan" then
			if creature.telegraphUntil > 0 then
				-- The client rears the head and burns the eyes red for 1.5 s before the lunge lands.
				if now >= creature.telegraphUntil then
					creature.telegraphUntil = 0
					creature.model:SetAttribute("Angry", false)
					creature.nextLungeAt = now + leviCfg.lungeCooldown
					if creature.targetShipId then
						local ship = Ships.getById(creature.targetShipId)
						if ship and not ship.sinking then
							local dist = (Ships.worldPosition(ship) - creature.position).Magnitude
							if dist <= 190 then
								Ships.damage(ship, leviCfg.damage, now, Creatures.isRookieShip(ship), "a leviathan")
								if ship.ownerPlayer then
									Net.announce(
										"The leviathan struck your hull",
										Color3.fromRGB(255, 100, 80),
										ship.ownerPlayer
									)
								end
							end
						end
					end
					creature.targetShipId = nil
				end
			elseif now >= creature.nextLungeAt then
				-- Find closest ship within aggro range
				local nearestShip: Ships.Ship? = nil
				local bestDist = 175
				for _, ship in Ships.all() do
					if not ship.sinking then
						local dist = (Ships.worldPosition(ship) - creature.position).Magnitude
						if dist < bestDist then
							bestDist = dist
							nearestShip = ship
						end
					end
				end
				if nearestShip then
					creature.targetShipId = nearestShip.id
					creature.telegraphUntil = now + leviCfg.telegraph
					creature.model:SetAttribute("Angry", true)
					if nearestShip.ownerPlayer then
						Net.announce(
							"It is about to lunge. Turn away!",
							Color3.fromRGB(255, 165, 65),
							nearestShip.ownerPlayer
						)
						Net.fx({ kind = "telegraph", pos = creature.position }, nearestShip.ownerPlayer)
					end
				end
			end
		end

		local prevPos = creature.position
		local delta = targetPos - prevPos
		local stepDist = creature.speed * dt
		if delta.Magnitude > 0.5 then
			creature.position = prevPos + delta.Unit * math.min(stepDist, delta.Magnitude)
		end
		creature.velocity = if dt > 1e-4 then (creature.position - prevPos) / dt else Vector3.zero
		local lookDir = if delta.Magnitude > 0.1 then delta.Unit else Vector3.new(0, 0, -1)
		creature.root.CFrame = CFrame.lookAt(creature.position, creature.position + lookDir)
	end
end

return Creatures
