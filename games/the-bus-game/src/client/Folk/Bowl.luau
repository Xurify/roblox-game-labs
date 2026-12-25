--!strict
--!native
-- Bowl: a kid that lives under water and is no fish (Town.airy). At its own door it wears the glass bowl of the fish, full of
-- air: the ears folded inside, the cap on top. On the bus it has none. Every piece is made with the kid and only hidden, so
-- putting the bowl on never waits for anything.
-- A kind can have one when it has `lop(look, side)`: its ear as it lies inside the glass, in the frame of the head
local Folk = script.Parent
local Mesh = require(Folk.Kit.Mesh)
local Shape = require(Folk.Shape)
local Dress = require(Folk.Dress)
local Fins = require(Folk.Fins)
local v3, cf = Vector3.new, CFrame.new
local sin, cos, pi, clamp = math.sin, math.cos, math.pi, math.clamp

local Bowl = {}
Bowl.LONG = 3.2 -- seconds to put it on, less than Tune.BOWL_ON
local ALONE, LENDS = "airbowl", "airbowlhelp"
local MID: Vector3 = Fins.MID
-- shares of that time: the ears are folded and the bowl begins to rise, it is over the head and begins to come down, it sits
local RISE, OVER, SITS = 0.3, 0.5, 0.7
Bowl.OVER, Bowl.SITS = OVER, SITS
local FROM, TOP = v3(0, -0.53, -1.74), v3(0, 1.72, 0) -- before the chest, above the hair: from where it sits in the end
local SCARF = Shape.hex("F0B94A") -- the same as Nika's (Kids/Shark)

local function ease(t: number): number
	t = clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end
local function hill(t: number, edge: number): number
	return ease(math.min(t, 1 - t) / edge)
end

-- How far the bowl is from where it will sit. It never turns over: the cap stays on top and the opening below. The arms of a kid
-- end below its own hair, so it gives the bowl a good push: up round the face, a moment over the ears, down
function Bowl.way(u: number): Vector3
	if u >= OVER then
		return TOP * (1 - ease((u - OVER) / (SITS - OVER)))
	end
	-- a little down first, to get a swing
	local dip = v3(0, -0.12 * hill(math.clamp((u - RISE + 0.1) / 0.14, 0, 1), 0.5), 0)
	local a = ease((u - RISE) / (OVER - RISE)) * pi / 2
	return v3(0, FROM.Y + (TOP.Y - FROM.Y) * sin(a), FROM.Z * cos(a)) + dip
end

local function put(self: any, on: boolean)
	local g = self.airy
	g.worn = on
	self.rig = if on then g.inside else g.outside
	for _, p in g.ears do
		self:show(p, not on)
	end
	for _, p in g.lops do
		self:show(p, on)
	end
end
local function glass(self: any, on: boolean)
	local g = self.airy
	for _, p in g.glass do
		self:show(p, on)
	end
	for _, p in g.cap do
		self:show(p, not on)
	end
end

-- f:bowl(on, by, now): by = the figure beside it that helps, now = without the movement
function Bowl.set(self: any, on: boolean, by: any?, now: boolean?)
	local g = self.airy
	if not g or g.to == on then
		return
	end
	g.to, g.by, g.u = on, nil, 1
	glass(self, on)
	-- whoever sleeps, is carried, drinks or walks has no paws free
	local busy = self.wish or self.item or self.todo[1] or self.holder or self.leader or (self.ice or 0) > 0
	if on and not now and not busy then
		put(self, false)
		g.u = 0
		self:start(ALONE)
		if by and not by.gone and by.info.bits and by.info.bits[LENDS] and not by.wish and not by.item then
			g.by = by
			by.lends = self
			by:start(LENDS)
		end
	else
		put(self, on)
	end
end

-- where that is just now. On its way it stays upright whatever the head does, and settles on it in the end
local function frame(self: any, u: number): CFrame
	local head: CFrame = self.J.head or self.root
	local at = cf(head.Position) * (self.J.hips or self.root).Rotation
	return at:Lerp(head, ease((u - OVER) / (SITS - OVER))) * cf(Bowl.way(u))
end

local bits = {}
bits[ALONE] = function(self: any, P: any, u: number, _: number, before: number, sh: Vector3)
	local g = self.airy
	if not g or not g.to then
		return
	end
	g.u = u
	if before < RISE and u >= RISE then
		put(self, true) -- the folded ears, before anything is over them
		self.sq.v += 2
	end
	if before < SITS and u >= SITS then
		self.sq.v -= 4
		self:say("giggle", 0.6)
	end
	local reach = hill(u, 0.1)
	local body: CFrame = self.J.body or self.root
	local mid = body:PointToObjectSpace(frame(self, u) * MID)
	-- it holds the near side of the glass, lets go above and catches it at both sides
	local near = ease((u - OVER) / (SITS - OVER))
	local x, y, z = 0.42 + 0.3 * near, -0.3 + 0.1 * near, 0.81 - 0.51 * near
	P.L = P.L:Lerp(mid + v3(-x, y, z), reach)
	P.R = P.R:Lerp(mid + v3(x, y, z), reach)
	if u > RISE and u < SITS then
		-- both paws up beside the face, as far as they go
		local up = hill((u - RISE) / (SITS - RISE), 0.25)
		P.L = P.L:Lerp(v3(-sh.X - 0.16, sh.Y + 0.62, -0.36), up)
		P.R = P.R:Lerp(v3(sh.X + 0.16, sh.Y + 0.62, -0.36), up)
		P.quick = 260
	end
	P.gazeYaw, P.gazePitch = 0, if u < RISE then -0.25 elseif u < OVER then 0.3 else 0
	-- first the ears hang down, then they fit
	P.droop = math.max(P.droop, ease(u / RISE))
	P.browUp = 0.5
	if u > SITS then
		P.mouth = "smile"
		P.roll += sin((u - SITS) * 30) * 0.06 * (1 - u) / (1 - SITS)
	else
		P.shut = math.max(P.shut, hill(clamp((u - OVER) / (SITS - OVER), 0, 1), 0.3))
		P.mouth = "small"
	end
end
-- the sister beside it: one paw at the glass, and in the end a pat on the cap
bits[LENDS] = function(self: any, P: any, u: number, _: number, _: number, sh: Vector3)
	local kid: any = self.lends
	local _, side = self:neighbour()
	if not kid or kid.gone or side == 0 then
		return
	end
	local k = hill(u, 0.12)
	local body: CFrame = self.J.body or self.root
	local at = frame(kid, u) * (if u < SITS then MID + v3(-side * 0.86, -0.1, -0.2) else MID + v3(-side * 0.4, 1, 0))
	local to = body:PointToObjectSpace(at)
	to = v3(side * clamp(to.X * side, 0.5, 1.3), clamp(to.Y, sh.Y - 0.5, sh.Y + 0.75), clamp(to.Z, -0.9, -0.2))
	P.side += side * 0.2 * k
	P.tilt -= side * 0.08 * k
	P.gazeYaw, P.gazePitch = -side * 1.1, 0
	P.browUp, P.mouth = 0.5 * k, if u > SITS then "smile" else "small"
	if side > 0 then
		P.R = P.R:Lerp(to, k)
	else
		P.L = P.L:Lerp(to, k)
	end
end
Bowl.bits = bits
Bowl.long = { [ALONE] = Bowl.LONG, [LENDS] = Bowl.LONG }

local function after(self: any)
	local g = self.airy
	if not g or not g.to then
		return
	end
	if g.u < 1 and self.bit ~= ALONE then
		g.u = 1 -- something came in between, or it is done
		put(self, true)
	end
	local J = self.J
	local at = frame(self, g.u)
	J.bowl = at
	J.bowlcap = at * g.inside.cap
	-- closed by the scarf: it comes along and then lies round the neck
	J.bowlscarf = if g.u < SITS then at * cf(-self.rig.neck) else J.body
end

function Bowl.fits(kid: any): boolean
	return kid.lop ~= nil
end
local wrapped: { [string]: any } = {}
function Bowl.wrap(kid: any): any
	if wrapped[kid.kind] then
		return wrapped[kid.kind]
	end
	local new = table.clone(kid)
	local inside = table.clone(kid.rig)
	inside.cap, inside.capBall = Fins.CAP, { 1, 1 }
	local hold = Fins.hold(kid.rig.neck)
	new.bits, new.long, new.after = bits, Bowl.long, after
	new.jobs = function(look: number, o: any): { [string]: Shape.Job }
		local list = table.clone((kid.jobs(look, o)))
		local made = Fins.glass()
		local home: string? = o and o.home
		list.bowl_glass, list.bowl_light, list.bowl_back = made.head_bowl, made.head_light, made.head_air
		list.bowlcap = {
			key = "cap" .. (home or "") .. "ball",
			make = function()
				return Dress.cap(home, inside.capBall)
			end,
		}
		list.bowlscarf = {
			key = "bowlscarf",
			make = function()
				local b = Mesh.new()
				local path = {}
				for i = 0, 40 do
					local a = i / 40 * 2 * pi
					path[i + 1] = v3(sin(a) * 0.5, 0.7 + 0.015 * sin(a * 3), cos(a) * 0.49 - 0.03)
				end
				b:tube(path, function()
					return 0.135
				end, 12, SCARF)
				for i, p in b.p do
					b.c[i] = SCARF:Lerp(Shape.WHITE, 0.1 + 0.1 * sin(math.atan2(p.X, p.Z) * 14))
				end
				return Shape.wear(b, "Scarf", "knit", 1.1)
			end,
		}
		for s = -1, 1, 2 do
			list[if s < 0 then "lop_L" else "lop_R"] = {
				key = kid.kind .. "lop" .. look .. (if s < 0 then "L" else "R"),
				make = function()
					return Shape.felt(kid.lop(look, s), "Lop")
				end,
			}
		end
		return list
	end
	new.setup = function(self: any)
		local g: any = {
			to = false,
			worn = false,
			u = 1,
			ears = {},
			lops = {},
			glass = {},
			cap = {},
			outside = self.rig,
			inside = inside,
		}
		for _, p in self.pieces do
			local j: string = p.joint
			if j == "earL" or j == "earR" then
				table.insert(g.ears, p)
			elseif j == "lop" then
				table.insert(g.lops, p)
				p.joint = "head"
			elseif j == "bowl" or j == "bowlscarf" then
				table.insert(g.glass, p)
			elseif j == "bowlcap" then
				table.insert(g.glass, p)
				p.part.Size *= Fins.CAP_SIZE
				p.base = p.part.Size
				p.off = cf(p.off.Position * Fins.CAP_SIZE)
			elseif j == "cap" then
				table.insert(g.cap, p)
			end
			if p.part.Name == "Head" then
				self.model.PrimaryPart = p.part
			end
		end
		self.airy = g
		put(self, false)
		glass(self, false)
	end
	new.hold = function(self: any, P: any)
		local g = self.airy
		if g and g.worn and g.u >= 1 then
			hold(self, P)
		end
	end
	wrapped[kid.kind] = new
	return new
end

return Bowl
