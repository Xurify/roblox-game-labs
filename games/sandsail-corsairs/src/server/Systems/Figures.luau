--!strict
-- Part-built figures (no Humanoid): bot crewmates, raider boarders, vault guardians, hub folk.
-- Each figure is welded to a base part (a ship deck, the vault floor, the plaza) and walks by
-- rewriting its Weld.C0 in the base's local space, so it rides moving decks for free.
local CollectionService = game:GetService("CollectionService")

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
	local model = Instance.new("Model")
	model.Name = "Figure_" .. name
	local root = Build.part({
		Name = "Root",
		Size = Vector3.new(2, 2.4, 1.2) * s,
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
	root.Transparency = 1
	root.CastShadow = false
	model:SetAttribute("Team", team)
	model:SetAttribute("Title", name)
	model:SetAttribute("Hp", 1)
	local weld = Instance.new("Weld")
	weld.Part0 = base
	weld.Part1 = root
	weld.C0 = CFrame.new(pos + Vector3.new(0, base.Size.Y / 2 + 3.2 * s, 0))
	weld.Parent = root
	-- Clients draw the corsair and its plate from these attributes (Look/Corsairs).
	local function setHp(f: number)
		model:SetAttribute("Hp", math.floor(math.clamp(f, 0, 1) * 100 + 0.5) / 100)
	end
	CollectionService:AddTag(model, "Figure")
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
		-- the client knocks the corsair off its feet, then it vanishes
		local model = fig.model
		model:SetAttribute("Dead", true)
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
local figureAccum = 0
function Figures.tick(dt: number, clock: number)
	figureAccum += dt
	if figureAccum < 0.066 then
		return
	end
	local stepDt = figureAccum
	figureAccum = 0
	for _, fig in all do
		if fig.alive and fig.weld.Parent then
			local goal = fig.goal
			if goal then
				local d = goal - fig.pos
				local flat = Vector3.new(d.X, 0, d.Z)
				local dist = flat.Magnitude
				if dist > 0.4 then
					local step = math.min(dist, fig.speed * stepDt)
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
