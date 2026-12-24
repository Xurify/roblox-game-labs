--!strict
--!native
--[[ Belts: one for every seat, a soft strap in two halves and a chunky buckle. Nobody sits there: both halves lie on the
cushion. Somebody does: they come round and close in front of the belly.

  local belts = Belts.new(parent)
  belts:open(numbers)            seats that can be used (BusPlan.open), the others have none to see
  belts:step(sitting)            every frame, after the figures: { [seat] = figure }
  Belts.fits(figure)             can it wear one (the kids can, a fake in its own shape cannot)

How far a belt is closed is figure.belt (Folk: 0 to 1); a figure without one leaves its seat's belt where it lies. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mesh = require(script.Parent.Parent.Kit.Mesh)
local Fit = require(script.Parent.Parent.Folk.Fit)

local Belts = {}
Belts.__index = Belts
local v2, v3, cf = Vector2.new, Vector3.new, CFrame.new
local sin, pi = math.sin, math.pi

local LINKS = 8 -- of one half
local STRAP = Color3.fromRGB(104, 132, 188)
local SHELL = Color3.fromRGB(246, 236, 214)
local BUTTON = Color3.fromRGB(222, 98, 80)
local WIDE, THICK = 0.25, 0.055

type Spot = { at: Vector3, up: Vector3 }
type Belt = {
	n: number,
	seat: CFrame,
	links: { MeshPart },
	long: { number }, -- how long every link is just now
	shell: MeshPart,
	tongue: MeshPart,
	k: number,
	shown: boolean,
}
type Self = typeof(setmetatable({} :: { model: Model, list: { Belt }, click: ((boolean, Vector3) -> ())? }, Belts))

local function strap(): MeshPart?
	local b = Mesh.new()
	-- one link, a stud long: flat cloth with a lighter hem along both edges
	b:box(v3(WIDE, THICK, 1), 0, nil, STRAP)
	for side = -1, 1, 2 do
		b:box(v3(0.035, THICK + 0.014, 1), 0, cf(side * (WIDE / 2 - 0.012), 0, 0), STRAP:Lerp(SHELL, 0.55))
	end
	return b:build({ name = "Strap", material = Enum.Material.SmoothPlastic, smooth = 20 })
end
-- the half with the button. Y = out of the belly, Z = along the strap
local function shell(): MeshPart?
	local b = Mesh.new()
	b:box(v3(0.4, 0.15, 0.36), 0.07, nil, SHELL)
	b:lathe({ v2(0.105, 0), v2(0.105, 0.03), v2(0.07, 0.052), v2(0, 0.058) }, 18, cf(0, 0.07, 0.02), BUTTON)
	return b:build({ name = "Buckle", material = Enum.Material.SmoothPlastic, smooth = 60 })
end
local function tongue(): MeshPart?
	local b = Mesh.new()
	b:box(v3(0.31, 0.09, 0.2), 0.06, cf(0, 0, 0.06), SHELL)
	b:box(v3(0.17, 0.05, 0.2), 0.03, cf(0, 0, -0.1), SHELL:Lerp(STRAP, 0.35))
	return b:build({ name = "Tongue", material = Enum.Material.SmoothPlastic, smooth = 60 })
end

-- the points of one half, from the crease of the bench to the buckle
local function half(belt: Belt, f: any, side: number, k: number): { Spot }
	local list: { Spot } = table.create(LINKS + 1) :: any
	local fit = f and Fit.BELT[f.kind]
	local body: CFrame = f and f.J.body or belt.seat
	local swing = sin(k * pi)
	for i = 0, LINKS do
		local u = i / LINKS
		local flat, up = Fit.flat(side, u)
		local at, n = belt.seat * flat, belt.seat:VectorToWorldSpace(up)
		if fit and k > 0 then
			local on, out = Fit.worn(fit, side, u)
			-- its root stays where it is screwed to the bench
			local root = math.clamp(u * LINKS / 2, 0, 1)
			local onAt = (belt.seat * Fit.ROOT(side)):Lerp(body * on, root)
			local outer = body:VectorToWorldSpace(out)
			at = at:Lerp(onAt, k) + (outer * 0.2 + v3(0, 0.12, 0)) * swing * u
			n = n:Lerp(outer, k)
		end
		list[i + 1] = { at = at, up = n }
	end
	return list
end

local function between(a: Vector3, b: Vector3, up: Vector3): CFrame
	local d = b - a
	d = if d.Magnitude > 1e-3 then d.Unit else v3(0, 0, -1)
	local right = d:Cross(up)
	right = if right.Magnitude > 1e-3 then right.Unit else v3(1, 0, 0)
	return CFrame.fromMatrix((a + b) / 2, right, right:Cross(d), -d)
end

local function lay(belt: Belt, f: any)
	local parts: { BasePart }, at: { CFrame } = {}, {}
	for h, side in { -1, 1 } do
		local spots = half(belt, f, side, belt.k)
		for i = 1, LINKS do
			local a, b = spots[i], spots[i + 1]
			local n = (h - 1) * LINKS + i
			local long = (b.at - a.at).Magnitude + 0.05
			if math.abs(long - belt.long[n]) > 0.012 then
				belt.long[n] = long
				belt.links[n].Size = v3(WIDE, THICK, long)
			end
			table.insert(parts, belt.links[n])
			table.insert(at, between(a.at, b.at, (a.up + b.up) / 2))
		end
		local last, prev = spots[LINKS + 1], spots[LINKS]
		local d = (last.at - prev.at).Unit
		local tip = between(prev.at, last.at, last.up)
		tip = tip.Rotation + last.at + last.up.Unit * 0.02
		if side > 0 then
			table.insert(parts, belt.shell)
			table.insert(at, tip + d * 0.1)
		else
			table.insert(parts, belt.tongue)
			table.insert(at, tip + d * 0.04)
		end
	end
	workspace:BulkMoveTo(parts, at, Enum.BulkMoveMode.FireCFrameChanged)
end

function Belts.fits(f: any): boolean
	return Fit.BELT[f.kind] ~= nil and not f.costume and not f.grown
end

function Belts.new(parent: Instance): Self
	local model = Instance.new("Model")
	model.Name = "Belts"
	local self = setmetatable({ model = model, list = {} :: { Belt }, click = nil :: any }, Belts)
	local link, buckle, tip = strap(), shell(), tongue()
	if link and buckle and tip then
		for _, p in { link, buckle, tip } do
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery = true, false, false, false
			p.CastShadow = false
		end
		for n, s in BusPlan.SEATS do
			local links = {}
			for i = 1, LINKS * 2 do
				links[i] = link:Clone()
				links[i].Parent = model
			end
			local belt: Belt = {
				n = n,
				seat = s.at,
				links = links,
				long = table.create(LINKS * 2, 0),
				shell = buckle:Clone(),
				tongue = tip:Clone(),
				k = 0,
				shown = true,
			}
			belt.shell.Parent, belt.tongue.Parent = model, model
			table.insert(self.list, belt)
			lay(belt, nil)
		end
	end
	model.Parent = parent
	return self
end

function Belts.open(self: Self, open: { number })
	for _, belt in self.list do
		local on = table.find(open, belt.n) ~= nil
		if on ~= belt.shown then
			belt.shown = on
			for _, p in belt.links do
				p.Parent = if on then self.model else nil
			end
			belt.shell.Parent = if on then self.model else nil
			belt.tongue.Parent = if on then self.model else nil
		end
	end
end

function Belts.step(self: Self, sitting: { [number]: any })
	for n, belt in self.list do
		local f = sitting[n]
		local k = if f and belt.shown and Belts.fits(f) then f.belt or 0 else 0
		if k == 0 and belt.k == 0 then
			continue
		end
		local was = belt.k
		-- nobody left to follow: it falls back onto the cushion
		k = if f then k else math.max(0, was - 0.08)
		belt.k = k
		if self.click and math.abs(k - was) < 0.4 then
			if was < 1 and k >= 1 then
				self.click(true, belt.shell.Position)
			elseif was >= 1 and k < 1 then
				self.click(false, belt.shell.Position)
			end
		end
		lay(belt, f)
	end
end

return Belts
