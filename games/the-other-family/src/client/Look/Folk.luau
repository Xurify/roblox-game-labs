--!strict
--[[ People: your relatives during the round, both families at the end. Plain dolls out of blocks that walk properly.

  local p = Folk.new(name, family, parent)
  p:place(position of the feet, yaw, speed, dt)   call it every frame
  p:light(on)  p:jump()  p:fade(0 to 1)  p:look(yaw offset of the head)  p.hand -> where the lantern hangs ]]
local Lantern = require(script.Parent.Lantern)
local Make = require(script.Parent.Make)
local Paint = require(script.Parent.Paint)

local Folk = {}
Folk.__index = Folk

local V, C, A = Vector3.new, CFrame.new, CFrame.Angles
local M = Enum.Material
local BALL, ROD = Enum.PartType.Ball, Enum.PartType.Cylinder

type Look = {
	size: number,
	wide: number,
	coat: string,
	hair: string,
	skin: string,
	skirt: boolean?,
	hat: string?,
	beard: boolean?,
	bun: boolean?,
}
local LOOKS: { [string]: Look } = {
	["Ada"] = { size = 0.95, wide = 0.95, coat = "C4553B", hair = "3B2620", skin = "E8B48E", skirt = true, bun = true },
	["Uncle Bo"] = { size = 1.08, wide = 1.25, coat = "4F7A5B", hair = "7A4A2B", skin = "E3A981", beard = true },
	["Grandma"] = {
		size = 0.84,
		wide = 1.12,
		coat = "8A5E8C",
		hair = "E8E4DE",
		skin = "F0C6A6",
		skirt = true,
		bun = true,
	},
	["Theo"] = { size = 1.02, wide = 0.9, coat = "D9A441", hair = "20181A", skin = "9A6242" },
	["Mr. Frost"] = { size = 1.12, wide = 0.95, coat = "3E5C86", hair = "D9DEE6", skin = "EBC5AC", hat = "top" },
	["Olga"] = { size = 0.98, wide = 1.05, coat = "7FA6C9", hair = "E3C878", skin = "F2CDB4", skirt = true, bun = true },
	["Old Nils"] = {
		size = 0.92,
		wide = 1.1,
		coat = "6B7486",
		hair = "F1F3F5",
		skin = "E6B79A",
		beard = true,
		hat = "cap",
	},
	["Freya"] = { size = 0.96, wide = 0.9, coat = "B7D3E6", hair = "A5512E", skin = "F0C3A2", skirt = true },
}
local YOU: Look = { size = 1, wide = 1, coat = "E3E0D6", hair = "5B3A26", skin = "E8B48E" }

export type Person = typeof(setmetatable(
	{} :: {
		rig: Make.Rig,
		size: number,
		phase: number,
		sway: number,
		t: number,
		hop: number,
		head: number,
		lantern: Lantern.Lantern,
		pos: Vector3,
		yaw: number,
		reach: number,
	},
	Folk
))

function Folk.new(name: string, family: number, parent: Instance): Person
	local look = LOOKS[name] or YOU
	local s, w = look.size, look.wide
	local coat, hair, skin = Make.hex(look.coat), Make.hex(look.hair), Make.hex(look.skin)
	local rig = Make.rig(name, C(0, -500, 0), parent)
	rig.joint("body", C(0, 2 * s, 0))
	rig.joint("legL", C(-0.45 * w * s, 2 * s, 0))
	rig.joint("legR", C(0.45 * w * s, 2 * s, 0))
	rig.joint("armL", C(-0.95 * w * s, 3.7 * s, 0))
	rig.joint("armR", C(0.95 * w * s, 3.7 * s, 0))
	rig.joint("head", C(0, 4.1 * s, 0))
	for _, g in { "legL", "legR" } do
		local x = (if g == "legL" then -0.45 else 0.45) * w * s
		rig.add(g, V(0.55, 2, 0.6) * s, C(x, 1 * s, 0), Paint.Ink, M.Fabric)
		rig.add(g, V(0.65, 0.4, 1) * s, C(x, 0.2 * s, -0.18 * s), Paint.WoodDark, M.Leather)
	end
	rig.add("body", V(1.75 * w, 2.1, 1.05) * s, C(0, 3 * s, 0), coat, M.Fabric)
	rig.add(
		"body",
		V(1.85 * w, if look.skirt then 1.7 else 0.7, 1.2) * s,
		C(0, (if look.skirt then 1.6 else 2) * s, 0),
		coat:Lerp(Paint.Ink, 0.12),
		M.Fabric
	)
	rig.add("body", V(1.5 * w, 0.4, 1.2) * s, C(0, 4 * s, 0), Paint.Cream:Lerp(coat, 0.4), M.Fabric)
	for i = 0, 2 do
		rig.add("body", V(0.16, 0.16, 0.1) * s, C(0, (2.5 + i * 0.5) * s, -0.55 * s), Paint.Brass, M.Metal, BALL)
	end
	for _, g in { "armL", "armR" } do
		local x = if g == "armL" then -0.95 else 0.95
		rig.add(g, V(0.5, 1.7, 0.55) * s, C(x * w * s, 3 * s, 0), coat:Lerp(Paint.Ink, 0.08), M.Fabric)
		rig.add(g, V(0.45, 0.45, 0.45) * s, C(x * w * s, 2 * s, 0), skin, nil, BALL)
	end
	rig.add("head", V(1.35, 1.35, 1.3) * s, C(0, 4.85 * s, 0), skin, nil, BALL)
	rig.add("head", V(1.45, 0.9, 1.45) * s, C(0, 5.25 * s, 0.12 * s), hair, M.Fabric, BALL)
	rig.add("head", V(0.16, 0.22, 0.1) * s, C(-0.25 * s, 4.9 * s, -0.62 * s), Paint.Ink, nil, BALL)
	rig.add("head", V(0.16, 0.22, 0.1) * s, C(0.25 * s, 4.9 * s, -0.62 * s), Paint.Ink, nil, BALL)
	rig.add("head", V(0.22, 0.22, 0.22) * s, C(0, 4.72 * s, -0.68 * s), skin:Lerp(Paint.Red, 0.25), nil, BALL)
	if look.beard then
		rig.add("head", V(1.05, 0.9, 0.7) * s, C(0, 4.35 * s, -0.4 * s), hair, M.Fabric, BALL)
	end
	if look.bun then
		rig.add("head", V(0.7, 0.7, 0.7) * s, C(0, 5.75 * s, 0.3 * s), hair, M.Fabric, BALL)
	end
	if look.hat == "top" then
		rig.add("head", V(0.15, 1.7, 1.7) * s, C(0, 5.55 * s, 0) * A(0, 0, math.pi / 2), Paint.Ink, M.Fabric, ROD)
		rig.add("head", V(1.2, 1.15, 1.15) * s, C(0, 6.1 * s, 0) * A(0, 0, math.pi / 2), Paint.Ink, M.Fabric, ROD)
	elseif look.hat == "cap" then
		rig.add("head", V(1.45, 0.5, 1.6) * s, C(0, 5.6 * s, -0.1 * s), Paint.WoodDark, M.Fabric)
	end
	return setmetatable({
		rig = rig,
		size = s,
		phase = 0,
		sway = math.random() * 6,
		t = 0,
		hop = 9,
		head = 0,
		lantern = Lantern.new(family, parent),
		pos = V(0, -500, 0),
		yaw = 0,
		reach = 1,
	}, Folk) :: Person
end

function Folk.place(self: Person, pos: Vector3, yaw: number, speed: number, dt: number)
	self.t += dt
	self.hop += dt
	local s = self.size
	local walk = math.clamp(speed / 9, 0, 1.2)
	self.phase += dt * speed * 0.62
	local swing = math.sin(self.phase) * 0.75 * walk
	local bob = math.abs(math.cos(self.phase)) * 0.16 * walk
	local up = 0
	if self.hop < 0.55 then
		up = math.sin(self.hop / 0.55 * math.pi) * 1.1
	end
	local shake = if self.hop < 1.6 then math.sin(self.hop * 46) * 0.05 * (1.6 - self.hop) else 0
	self.pos, self.yaw = pos, yaw
	local breath = math.sin(self.t * 1.8 + self.sway) * 0.02
	local r = self.rig
	r.base = C(pos + V(shake, bob + up, 0)) * A(0, yaw, 0)
	r.turn("legL", A(swing, 0, 0))
	r.turn("legR", A(-swing, 0, 0))
	r.turn("body", A(-0.05 * walk + breath, 0, math.sin(self.phase) * 0.03 * walk))
	local scared = math.clamp(1 - self.hop / 1.2, 0, 1)
	r.turn("armL", A(-swing * 0.7 + 2.7 * scared, 0, -0.08 - 0.25 * scared))
	r.turn("armR", A((1.25 + swing * 0.12) * self.reach + 1.4 * scared, 0, 0.08))
	r.turn("head", A(-0.06, self.head + math.sin(self.t * 0.7 + self.sway) * 0.12, 0))
	if self.lantern.lit then
		self.lantern:place(r.base * C(0.95 * s, 2.7 * s, -1.75 * s))
	end
end

function Folk.light(self: Person, on: boolean)
	self.lantern:on(on)
	self.reach = if on then 1 else 0.12
	if not on then
		self.lantern:place(C(0, -500, 0))
	end
end

function Folk.jump(self: Person)
	self.hop = 0
end

function Folk.fade(self: Person, alpha: number)
	for _, d in self.rig.model:GetDescendants() do
		if d:IsA("BasePart") then
			d.Transparency = 1 - alpha
		end
	end
end

function Folk.destroy(self: Person)
	self.rig.model:Destroy()
	self.lantern:destroy()
end

return Folk
