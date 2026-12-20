--!strict
-- Part-built figures (no Humanoid): bot crewmates, raider boarders, vault guardians, hub folk.
-- Each figure is welded to a base part (a ship deck, the vault floor, the plaza) and walks by
-- rewriting its Weld.C0 in the base's local space, so it rides moving decks for free.
local Ctx = require(script.Parent.Ctx)
local Build = require(script.Parent.Build)

local Figures = {}

export type Figure = {
	id: number,
	model: Model,
	root: Part,
	weld: Weld,
	base: BasePart,
	pos: Vector3, -- local to base
	goal: Vector3?,
	face: number,
	hp: number,
	maxHp: number,
	damage: number,
	team: string, -- "crew" | "raider" | "guardian" | "hub"
	name: string,
	alive: boolean,
	setHp: (number) -> (),
	cd: number,
	busy: any?, -- current job (crate, target)
	owner: any?, -- ship or room this figure belongs to
	speed: number,
	bob: number,
	onDeath: ((Figure, Player?) -> ())?,
}

local all: { [number]: Figure } = {}
local serial = 0

local PALETTE = {
	crew = {
		body = Color3.fromRGB(70, 110, 160),
		trim = Color3.fromRGB(230, 200, 140),
		tag = Color3.fromRGB(110, 200, 255),
	},
	raider = {
		body = Color3.fromRGB(120, 30, 30),
		trim = Color3.fromRGB(40, 30, 30),
		tag = Color3.fromRGB(255, 90, 80),
	},
	guardian = {
		body = Color3.fromRGB(70, 70, 80),
		trim = Color3.fromRGB(110, 230, 255),
		tag = Color3.fromRGB(140, 230, 255),
	},
	hub = {
		body = Color3.fromRGB(150, 110, 70),
		trim = Color3.fromRGB(240, 220, 180),
		tag = Color3.fromRGB(255, 230, 180),
	},
}

local SKIN = {
	Color3.fromRGB(255, 220, 185),
	Color3.fromRGB(220, 170, 120),
	Color3.fromRGB(160, 110, 70),
	Color3.fromRGB(110, 75, 50),
}

local function piece(
	model: Model,
	root: Part,
	size: Vector3,
	offset: CFrame,
	color: Color3,
	mat: Enum.Material?,
	shape: Enum.PartType?
): Part
	local p = Build.part({
		Name = "Piece",
		Size = size,
		CFrame = root.CFrame * offset,
		Color = color,
		Material = mat or Enum.Material.SmoothPlastic,
		Anchored = false,
		CanCollide = false,
		CanQuery = false,
		CanTouch = false,
		Massless = true,
		CollisionGroup = "Fx",
	})
	if shape then
		p.Shape = shape
	end
	p.Parent = model
	Build.weld(root, p)
	return p
end

-- Build a figure standing on `base` at local position `pos` (feet on the base's top surface).
function Figures.spawn(
	base: BasePart,
	pos: Vector3,
	team: string,
	name: string,
	hp: number,
	damage: number,
	scale: number?
): Figure
	serial += 1
	local s = scale or 1
	local pal = PALETTE[team] or PALETTE.hub
	local model = Instance.new("Model")
	model.Name = "Figure_" .. name
	local root = Build.part({
		Name = "Root",
		Size = Vector3.new(2, 2.4, 1.2) * s,
		Color = pal.body,
		Material = Enum.Material.Fabric,
		Anchored = false,
		CanCollide = false,
		CanQuery = true,
		CanTouch = false,
		Massless = true,
		CollisionGroup = "Fx",
	})
	root.CFrame = base.CFrame * CFrame.new(pos + Vector3.new(0, 3.2 * s, 0))
	root.Parent = model
	model.PrimaryPart = root
	local rng = Ctx.Rng.new(serial * 7919)
	local skin = SKIN[rng.int(1, #SKIN)]
	piece(model, root, Vector3.new(1.5, 1.5, 1.5) * s, CFrame.new(0, 2 * s, 0), skin, nil, Enum.PartType.Ball)
	piece(model, root, Vector3.new(0.8, 2, 0.8) * s, CFrame.new(-0.55 * s, -2.2 * s, 0), pal.trim)
	piece(model, root, Vector3.new(0.8, 2, 0.8) * s, CFrame.new(0.55 * s, -2.2 * s, 0), pal.trim)
	piece(model, root, Vector3.new(0.6, 2, 0.6) * s, CFrame.new(-1.3 * s, 0, 0) * CFrame.Angles(0, 0, 0.2), skin)
	piece(model, root, Vector3.new(0.6, 2, 0.6) * s, CFrame.new(1.3 * s, 0, 0) * CFrame.Angles(0, 0, -0.2), skin)
	-- headgear tells teams apart at a glance
	if team == "raider" then
		piece(model, root, Vector3.new(1.8, 0.4, 1.8) * s, CFrame.new(0, 2.85 * s, 0), Color3.fromRGB(30, 20, 20))
		piece(
			model,
			root,
			Vector3.new(0.3, 1.6, 0.3) * s,
			CFrame.new(1.4 * s, 0.6 * s, -0.6 * s),
			Color3.fromRGB(200, 200, 210),
			Enum.Material.Metal
		)
	elseif team == "guardian" then
		piece(model, root, Vector3.new(2.4, 0.6, 1.6) * s, CFrame.new(0, 1.2 * s, 0), pal.trim, Enum.Material.Neon)
	elseif team == "crew" then
		piece(model, root, Vector3.new(1.7, 0.5, 1.7) * s, CFrame.new(0, 2.85 * s, 0), Color3.fromRGB(200, 150, 70))
	else
		piece(model, root, Vector3.new(1.9, 0.3, 1.9) * s, CFrame.new(0, 2.75 * s, 0), pal.trim, Enum.Material.Fabric)
	end
	local weld = Instance.new("Weld")
	weld.Part0 = base
	weld.Part1 = root
	weld.C0 = CFrame.new(pos + Vector3.new(0, base.Size.Y / 2 + 3.2 * s, 0))
	weld.Parent = root
	local _, setHp = Build.healthTag(root, name, 3.6 * s, pal.tag, 120)
	if team == "hub" then
		local tag = root:FindFirstChild("Tag")
		if tag and tag:IsA("BillboardGui") then
			tag.MaxDistance = 90
			tag.AlwaysOnTop = false
		end
	end
	model.Parent = base
	local fig: Figure = {
		id = serial,
		model = model,
		root = root,
		weld = weld,
		base = base,
		pos = pos,
		goal = nil,
		face = 0,
		hp = hp,
		maxHp = hp,
		damage = damage,
		team = team,
		name = name,
		alive = true,
		setHp = setHp,
		cd = 0,
		busy = nil,
		owner = nil,
		speed = 9,
		bob = rng.range(0, 6),
		onDeath = nil,
	}
	if team == "hub" then
		setHp(1)
		local bar = root:FindFirstChild("Tag")
		local back = bar and bar:FindFirstChildOfClass("Frame")
		if back then
			back.Visible = false
		end
	end
	all[serial] = fig
	return fig
end

function Figures.remove(fig: Figure)
	fig.alive = false
	all[fig.id] = nil
	if fig.model.Parent then
		fig.model:Destroy()
	end
end

-- World position of a figure.
function Figures.worldPos(fig: Figure): Vector3
	return fig.root.Position
end

-- Damage; returns true if this blow felled it.
function Figures.damage(fig: Figure, amount: number, by: Player?): boolean
	if not fig.alive then
		return false
	end
	fig.hp -= amount
	fig.setHp(fig.hp / fig.maxHp)
	if fig.hp <= 0 then
		fig.alive = false
		all[fig.id] = nil
		Ctx.fxAll("boom", { pos = fig.root.Position, size = 4, color = { 255, 230, 200 } })
		-- topple, then vanish
		local model = fig.model
		fig.weld.C0 = fig.weld.C0 * CFrame.Angles(math.rad(80), 0, 0) * CFrame.new(0, -1.5, 0)
		task.delay(0.8, function()
			if model.Parent then
				model:Destroy()
			end
		end)
		if fig.onDeath then
			(fig.onDeath :: (Figure, Player?) -> ())(fig, by)
		end
		return true
	end
	return false
end

function Figures.heal(fig: Figure)
	fig.hp = fig.maxHp
	fig.setHp(1)
end

-- Walk every figure toward its goal (10 Hz is plenty: welds interpolate nothing, but the
-- steps are short and the bob hides the stride).
function Figures.tick(dt: number, clock: number)
	for _, fig in all do
		if fig.alive and fig.weld.Parent then
			local goal = fig.goal
			if goal then
				local d = goal - fig.pos
				local flat = Vector3.new(d.X, 0, d.Z)
				local dist = flat.Magnitude
				if dist > 0.4 then
					local step = math.min(dist, fig.speed * dt)
					fig.pos += flat.Unit * step
					fig.face = math.atan2(-flat.X, -flat.Z)
				end
			end
			local s = fig.root.Size.X / 2
			local bob = math.abs(math.sin(clock * 7 + fig.bob)) * 0.35 * (if fig.goal then 1 else 0.3)
			fig.weld.C0 = CFrame.new(fig.pos + Vector3.new(0, fig.base.Size.Y / 2 + 3.2 * s + bob, 0))
				* CFrame.Angles(0, fig.face, 0)
		end
	end
end

-- Living figures on a base (deck) for a team.
function Figures.on(base: BasePart, team: string?): { Figure }
	local out = {}
	for _, fig in all do
		if fig.alive and fig.base == base and (team == nil or fig.team == team) then
			table.insert(out, fig)
		end
	end
	return out
end

function Figures.all(): { [number]: Figure }
	return all
end

-- Nearest living figure of a team to a world position.
function Figures.nearest(pos: Vector3, team: string, range: number): Figure?
	local best, bestD = nil, range
	for _, fig in all do
		if fig.alive and fig.team == team then
			local d = (fig.root.Position - pos).Magnitude
			if d < bestD then
				best, bestD = fig, d
			end
		end
	end
	return best
end

return Figures
