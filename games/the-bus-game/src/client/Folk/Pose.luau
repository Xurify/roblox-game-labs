--!strict
--!native
--[[ Pose: how the kids and grown-ups move. Every frame the state (walking, seated, cold, asleep ...) writes what it would like
into P, then springs take the body there, so everything can change half way without a jump. ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("BusPlan", 10) :: any) :: any
local Beside = require(
	ReplicatedStorage:WaitForChild("Shared", 10):WaitForChild("Sim", 10):WaitForChild("Beside", 10) :: any
) :: any
local Shape = require(script.Parent.Shape)
local Puff = require(script.Parent.Puff)
local Goods = require(script.Parent.Goods)
local Fit = require(script.Parent.Fit)
local Walkie = require(script.Parent.Walkie)

local v3, cf, ang = Vector3.new, CFrame.new, CFrame.Angles
local sin, cos, pi, abs, exp, clamp, min, max =
	math.sin, math.cos, math.pi, math.abs, math.exp, math.clamp, math.min, math.max

local Arms = require(ReplicatedStorage.Shared.Sim.Arms)
local Surface = require(script.Parent.Parent.Kit.Surface)

return function(Folk: any)
	local T = Folk.tools
	local push, chase, ease, hill, limb, bones = T.push, T.chase, T.ease, T.hill, T.limb, T.bones
	local living: { any } = Folk.living

	-- small things they do when nothing is the matter, and how long each takes
	Folk.LONG = {
		yawn = 2.6,
		giggle = 1.9,
		sneeze = 2.1,
		swing = 4.5,
		hum = 5,
		scratch = 1.7,
		nose = 1.5,
		whisper = 3.2,
		listen = 3.2,
		proud = 1.7,
		offended = 2.6,
		huff = 1.6,
		spit = 0.7,
		squeak = 0.8,
		wake = 1.3,
		buckle = 1.15,
		nod = 1.5,
		unbuckle = 0.6,
		shake = 1.2,
		boots = 2.4,
		sing = 4,
		cheer = 1.6,
	}

	local function neighbour(self: any): (any, number)
		if self.s < 0.9 then
			return nil, 0
		end
		for _, f in living do
			if f ~= self and f.s > 0.9 then
				local d = self.root:PointToObjectSpace(f.root.Position)
				if abs(d.X) < 3.3 and abs(d.Z) < 0.6 and abs(d.Y) < 1 then
					return f, math.sign(d.X)
				end
			end
		end
		return nil, 0
	end
	Folk.neighbour = neighbour

	-- the head of the nearest one of the crew in the bus. Looked for twice a second, not with every picture
	local function nearest(self: any, eye: CFrame): Vector3
		if self.t > (self.nextNear or 0) or self.nearTo and not self.nearTo.Parent then
			self.nextNear, self.nearTo = self.t + 0.5, nil
			local far = (eye.Position - self.root.Position).Magnitude - 1 -- me, unless somebody is clearly closer
			for _, p in Players:GetPlayers() do
				local c = p ~= Players.LocalPlayer and p.Character
				local r = c and c:FindFirstChild("HumanoidRootPart")
				if r and r:IsA("BasePart") and math.abs(r.Position.X) < BusPlan.INNER_X then
					local d = (r.Position - self.root.Position).Magnitude
					if d < far then
						far, self.nearTo = d, r
					end
				end
			end
		end
		local near: BasePart? = self.nearTo
		return if near then near.Position + v3(0, 1.6, 0) else eye.Position
	end

	local function choose(self: any, far: number)
		local rng: Random = self.rng
		self.nextGaze = self.t + rng:NextNumber(1.6, 4.6)
		local r = rng:NextNumber()
		if r < 0.42 then
			-- another one, and that one often looks back
			local best, near = nil, 9
			for _, f in living do
				if f ~= self then
					local d = self.root:PointToObjectSpace(f.root.Position)
					local m = d.Magnitude * rng:NextNumber(0.7, 1.3)
					if m < near and abs(math.atan2(-d.X, -d.Z)) < 1.75 then
						best, near = f, m
					end
				end
			end
			if best then
				self.gaze = { who = best }
				if rng:NextNumber() < 0.6 and not best.wish then
					best.gaze = { who = self }
					best.nextGaze = best.t + rng:NextNumber(1.4, 3)
				end
				return
			end
		end
		if r < 0.68 and far < 16 then
			self.gaze = { cam = true }
		elseif r < 0.76 then
			self.gaze = { yaw = 0, pitch = -0.5 }
		else
			self.gaze = { yaw = rng:NextNumber(-1, 1), pitch = rng:NextNumber(-0.1, 0.35) }
		end
	end

	-- a new small thing now and then
	local function idle(self: any)
		local rng: Random = self.rng
		self.nextBit = self.t + rng:NextNumber(3.5, 9)
		if
			self.wish
			or self.item
			or self.sulking
			or self.todo[1]
			or self.cardModel
			or self.waving > 0
			or self.happy < 0.35
		then
			return
		end
		local r = rng:NextNumber()
		local own: any = self.info.idle
		if own ~= nil and (own :: any)(self, r) ~= false then
			return
		end
		if self.s > 0.9 then
			local other = neighbour(self)
			if other and r < 0.3 and not other.wish and not other.bit and not other.item then
				self:start("whisper")
				other:start("listen")
				return
			elseif r < 0.45 then
				self:start("swing")
			elseif r < 0.6 then
				self:start("hum")
				self:say("hum", 0.7)
			elseif r < 0.7 then
				self:start("yawn")
			elseif r < 0.78 then
				self:start("sneeze")
			elseif r < 0.88 then
				self:start("boots")
			else
				self:start("scratch")
			end
		elseif r < 0.35 then
			self:start("scratch")
		elseif r < 0.5 then
			self:start("nose")
		elseif r < 0.62 then
			self:start("sneeze")
		else
			self:start("boots")
		end
	end

	-- ------------------------------------------------------------ the states. P is what they ask for
	local STATE: { [string]: (self: any, P: any, t: number, dt: number, sh: Vector3, eye: CFrame) -> () } = {}
	function STATE.cold(self, P, t, _, sh)
		-- short fits of shivering, paws rubbing the arms, cap pulled down between the shoulders
		local fit = 0.55 + 0.45 * ease(sin(t * 2.3 + self.n) * 0.5 + 0.6)
		local shake = (sin(t * 49) * 0.08 + sin(t * 33) * 0.045) * fit
		P.tilt += shake
		P.roll -= shake * 1.7
		P.side += shake * 0.45
		P.bow -= 0.22
		P.pitch += 0.02
		P.down += 0.085
		local rub = sin(t * 8) * 0.075
		-- one paw above the other: short arms cannot cross over a round belly
		P.L = v3(0, sh.Y - 0.1 + rub * 0.6, sh.Z - 0.6)
		P.R = v3(0, sh.Y - 0.34 - rub * 0.6, sh.Z - 0.66)
		P.legL, P.legR = P.legL + shake * 2.4, P.legR - shake * 2.4
		P.together = 1
		P.quick = 300
		P.browUp, P.frown = 0.5, -0.45
		P.mouth, P.shut = "wavy", 0
		P.droop = 0.55
		-- up at you with big eyes, now and then over to the blankets
		P.pitch += 0.1
		if (t + self.n) % 7 < 1.8 then
			P.gazeAt = BusPlan.BLANKETS.Position
		elseif (t + self.n) % 7 < 5 then
			P.gazeCam = true
		end
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(1.8, 2.8)
			self:say("cold")
			local h = self:head()
			Puff.breath(h * v3(0, 0.3, -0.95), h.LookVector + v3(0, 0.3, 0), 0.24)
		end
	end
	function STATE.sick(self, P, t, _, sh)
		-- shivers like a cold one, but hangs to one side, holds its belly and coughs, and nobody sees its breath
		local fit = 0.4 + 0.4 * ease(sin(t * 1.7 + self.n) * 0.5 + 0.6)
		local shake = (sin(t * 45) * 0.06 + sin(t * 31) * 0.035) * fit
		P.tilt += shake + 0.14
		P.roll += 0.2 - shake * 1.4
		P.side += shake * 0.4
		P.bow -= 0.16
		P.pitch -= 0.1
		P.down += 0.1
		local rub = sin(t * 2.2) * 0.05
		P.L = v3(-0.08 + rub, sh.Y - 0.56, sh.Z - 0.62)
		P.R = v3(0.1 + rub, sh.Y - 0.6, sh.Z - 0.62)
		P.quick = 300
		P.shut, P.browUp, P.frown, P.mouth = 0.45, 0.4, -0.55, "small"
		P.droop = 0.9
		if (t + self.n) % 6 < 2.4 then
			P.gazeCam = true
		end
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(2.6, 4)
			self.sq.v -= 2.4
			self:say("sick")
		end
	end
	function STATE.hot(self, P, t, _, sh)
		-- melts: hangs back, fans its face with one paw, looks at the window
		P.bow += 0.06
		P.down += 0.04
		P.droop = 0.8
		P.shut, P.browUp, P.frown, P.mouth = 0.35, 0.4, -0.5, "small"
		P.open = 0.25 + 0.12 * sin(t * 5)
		local fan = sin(t * 11)
		P.R = v3(0.22 + fan * 0.16, sh.Y + 0.42, -0.86)
		P.roll += fan * 0.02
		if (t + self.n) % 6 < 2.2 then
			P.gazeCam = true
		else
			P.pitch += 0.12
		end
	end
	function STATE.angry(_, P, t, _, sh)
		-- a parent who has just heard how the ride was: fists on the hips, leans forward, looks straight at the bus
		local shake = if t % 2.6 < 1.1 then sin(t * 16) else 0
		P.bow -= 0.1
		P.frown, P.browUp, P.shut = 1, -0.5, 0.12
		P.mouth, P.open = "sad", 0.3 + 0.2 * math.abs(sin(t * 7))
		P.L, P.R = v3(-0.62, sh.Y - 0.52, -0.2), v3(0.62, sh.Y - 0.52, -0.2)
		P.roll += shake * 0.03
		P.gazeCam = true
	end
	function STATE.thirsty(self, P, t, dt, sh)
		-- worn out: hangs, rubs one eye, yawns, looks over to the cocoa
		P.bow -= 0.17
		P.down += 0.05
		P.pitch -= 0.06
		P.roll += sin(t * 0.9 + self.n) * 0.12
		P.shut, P.browUp, P.frown, P.mouth = 0.34, 0.35, -0.6, "small"
		P.droop = 0.7
		local u = (t + self.n) % 6.2
		if u < 2.4 then
			local k = hill(u / 2.4, 0.25)
			P.R = P.R:Lerp(v3(0.3, sh.Y + 0.68, -0.72), k)
			P.R += v3(sin(t * 12) * 0.04, cos(t * 12) * 0.03, 0) * k
			P.pitch -= 0.12 * k
			P.shut = max(P.shut, 0.9 * k)
		elseif u < 4.4 then
			local k = hill((u - 2.4) / 2, 0.3)
			P.pitch += 0.28 * k
			P.open = k
			if k > 0.3 then
				P.mouth, P.shut = "yawn", max(P.shut, k)
			end
			if u - dt < 2.7 and u >= 2.7 then
				self:say("yawn")
			end
		else
			P.gazeAt = BusPlan.TEA.Position + v3(0, 1, 0)
		end
	end
	-- a fish in the last inch of its water: keeps very still, holds the glass from below with both paws and ducks its chin,
	-- gulps, taps on the glass, and looks over to the pump
	function STATE.dry(self, P, t, _, sh)
		P.bow -= 0.04
		P.down += 0.05
		P.pitch -= 0.1
		P.roll += sin(t * 1.1 + self.n) * 0.03
		P.L, P.R = v3(-0.62, sh.Y + 0.3, -0.42), v3(0.62, sh.Y + 0.3, -0.42)
		P.browUp, P.frown, P.shut = 0.8, -0.6, 0
		P.mouth, P.open = "o", 0.2 + 0.5 * max(0, sin(t * 5.2))
		P.droop = 0.8
		local u = (t + self.n) % 5.6
		if u < 1.5 then
			-- three taps
			local tap = abs(sin(u / 1.5 * 3 * pi))
			P.R += v3(0.1, 0.06, -0.1) * tap
			P.gazeCam = true
		elseif u < 3.4 then
			P.gazeAt = BusPlan.PUMP.Position
		else
			P.gazeYaw, P.gazePitch = 0, -0.5
		end
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(3, 4.6)
			self:say("dry")
		end
	end
	-- in the sky: it has no weight any more. It hangs over its seat under the luggage rack and swims, and finds it very funny
	function STATE.aloft(self, P, t, dt, sh)
		self.loft = min(1, (self.loft or 0) + dt / 1.9)
		local k = ease(self.loft)
		P.rise += 2.7 * k + sin(t * 1.7 + self.n) * 0.16 * k
		P.side += sin(t * 0.9 + self.n * 2) * 0.22 * k
		P.tilt += sin(t * 0.7 + self.n) * 0.16 * k
		P.bow -= 0.34 * k
		P.pitch += 0.3 * k
		P.turn += sin(t * 0.43 + self.n) * 0.5 * k
		-- it swims like a dog
		local swim = t * 5.2
		P.L = P.L:Lerp(v3(-sh.X - 0.34, sh.Y + 0.1 + sin(swim) * 0.2, -0.42 + cos(swim) * 0.2), k)
		P.R = P.R:Lerp(v3(sh.X + 0.34, sh.Y + 0.1 - sin(swim) * 0.2, -0.42 - cos(swim) * 0.2), k)
		P.legL, P.legR =
			P.legL * (1 - k) + (sin(swim) * 0.5 - 0.25) * k, P.legR * (1 - k) + (-sin(swim) * 0.5 - 0.25) * k
		P.flap = max(P.flap, 0.8 * k)
		P.droop = -0.5 * k
		P.browUp, P.shut = 0.8, 0
		P.mouth, P.open = if self.loft < 0.6 then "o" else "laugh", 0.7
		if (t + self.n) % 5 < 3 then
			P.gazeCam = true
		end
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(3.5, 5.5)
			self:say(if self.rng:NextNumber() < 0.6 then "giggle" else "aloft")
		end
	end
	function STATE.scared(self, P, t, dt, sh)
		local style = self.rig.fear or "ears"
		local shake = sin(t * 41) * 0.022
		P.side += shake
		P.roll += shake * 1.2
		P.quick = 300
		P.browUp, P.frown, P.mouth = 1, -0.6, "wavy"
		P.shut = 0
		P.together = 1
		-- now and then one eye looks whether it is over
		local peek = hill(clamp(((t + self.n) % 4.2) / 1.1, 0, 1), 0.25)
		if style == "ball" then
			P.bow -= 0.62 - 0.22 * peek
			P.pitch -= 0.52 - 0.5 * peek
			P.down += 0.16
			P.legL, P.legR = P.legL + 0.35, P.legR + 0.35
			P.L, P.R = v3(-0.2, 0.0, -0.62), v3(0.2, 0.0, -0.62)
			P.bristle = 1
			P.shut = 1 - peek
		elseif style == "wings" then
			P.wrap = 1 - 0.35 * peek
			P.bow -= 0.24
			P.pitch -= 0.3 - 0.25 * peek
			P.down += 0.08
			P.L, P.R = v3(-0.16, sh.Y - 0.06, -0.62), v3(0.16, sh.Y - 0.06, -0.62)
			P.droop = 1
		else
			-- pulls the ears (or both wings) down over its eyes
			P.bow -= 0.2
			P.pitch -= 0.3 - 0.22 * peek
			P.down += 0.09
			local up = sh.Y + 0.62 - peek * 0.3
			P.L, P.R = v3(-0.36, up, -0.62), v3(0.36, up, -0.62)
			P.droop = 1.55 - peek * 0.4
			P.shut = if peek > 0.4 then 0 else 1
		end
		P.gazeYaw, P.gazePitch = sin(t * 5) * 0.4 * peek, 0
		local held: any = self.held
		if held and held.k > 0 then
			-- somebody on the same bench has its paw (Kids/Shark). It is still scared: that is for the crew
			local paw = v3(held.side * 1.15, sh.Y - 0.22, -0.42)
			P.side += held.side * 0.22 * held.k
			if held.side > 0 then
				P.R = P.R:Lerp(paw, held.k)
			else
				P.L = P.L:Lerp(paw, held.k)
			end
			held.k -= dt * 2.5
		end
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(2.4, 4)
			self:say("scared")
		end
	end
	local LYING: (any, any, number, number, Vector3, number) -> ()
	function STATE.asleep(self, P, t)
		local other, side = neighbour(self)
		local lung = sin(t * 1.55 + self.n)
		P.shut, P.browUp, P.frown = 1, -0.2, -0.15
		P.mouth = if lung > 0.1 then "o" else "small"
		P.droop = 0.8
		P.breath = 2.4
		P.still = true
		if other then
			-- a shoulder to lean on
			P.side += side * 0.34
			P.tilt -= side * 0.3
			P.roll -= side * 0.42
			P.yaw -= side * 0.2
			P.pitch -= 0.12 - lung * 0.02
		else
			-- nods off, and jerks up again a little
			local u = (t * 0.32 + self.n * 0.37) % 1
			local drop = if u < 0.86 then ease(u / 0.8) else 1 - ease((u - 0.86) / 0.08)
			P.pitch -= 0.1 + 0.42 * drop
			P.bow -= 0.16 * drop
			P.roll += 0.16
		end
		P.bubble = 0.5 + 0.5 * lung
		if t > self.nextNoise then
			self.nextNoise = t + 4.05
			self:say("sleep", 0.6)
		end
	end
	function STATE.fight(self, P, t, _, sh)
		-- both turned to each other, eyes pinched, faces held away, paws going round like a mill
		local other = self.cross
		local side = 1
		if other then
			local d = self.root:PointToObjectSpace(other.root.Position)
			side = if d.X >= 0 then 1 else -1
			P.turn = clamp(math.atan2(-d.X, -d.Z), -1.05, 1.05)
		else
			P.turn = -side * 0.8
		end
		local w = t * 17 + (if side > 0 then 0 else 1.3)
		local shove = sin(t * 5.2) -- first one gives way, then the other
		P.side += side * (0.2 + 0.16 * shove * side)
		P.bow -= 0.12 + 0.12 * shove * side
		P.pitch += 0.16
		P.roll += sin(t * 9) * 0.07
		P.yawBias = side * 0.32
		P.rise += abs(sin(w * 0.5)) * 0.07
		P.L = v3(-0.12, sh.Y + 0.12 + sin(w) * 0.24, -0.6 - cos(w) * 0.1)
		P.R = v3(0.12, sh.Y + 0.12 + sin(w + pi) * 0.24, -0.6 - cos(w + pi) * 0.1)
		P.legL, P.legR = P.legL + sin(t * 13) * 0.3, P.legR - sin(t * 13) * 0.3
		P.quick = 700
		P.frown, P.browUp = 1, -0.35
		P.mouth = if (t * 1.7 + self.n * 0.5) % 1 < 0.62 then "shout" else "wavy"
		P.open = 0.7
		P.shut = if (t + self.n) % 2.3 < 1.3 then 0.75 else 0.1
		P.bristle = 0.7
		P.droop = 0.2
		P.flap = 0.5
		if t > self.nextNoise then
			self.nextNoise = t + self.rng:NextNumber(0.9, 1.7)
			self:say("fight")
		end
	end

	-- ------------------------------------------------------------ the small things. u runs 0 to 1
	local BIT: { [string]: (self: any, P: any, u: number, t: number, before: number, sh: Vector3) -> () } = {}
	function BIT.yawn(_, P, u, _, _, sh)
		local k = hill(u, 0.28)
		P.pitch += 0.3 * k
		P.bow += 0.1 * k
		P.open = k
		P.shut = max(P.shut, k)
		P.browUp = k
		if k > 0.25 then
			P.mouth = "yawn"
		end
		P.L = P.L:Lerp(v3(-sh.X - 0.36, sh.Y + 0.5, -0.05), k)
		P.R = P.R:Lerp(v3(0.16, sh.Y + 0.36, -0.86), k)
	end
	function BIT.giggle(_, P, u, t, _, sh)
		local k = hill(u, 0.16)
		P.rise += abs(sin(t * 13)) * 0.07 * k
		P.tilt += sin(t * 13) * 0.05 * k
		P.roll += sin(t * 6.5) * 0.12 * k
		P.pitch += 0.12 * k
		if k > 0.3 then
			P.joy, P.mouth, P.open = true, "laugh", 0.55 + 0.2 * sin(t * 26)
		end
		P.L = P.L:Lerp(v3(-0.13, sh.Y + 0.2, -0.76), k * 0.95)
		P.R = P.R:Lerp(v3(0.17, sh.Y + 0.05, -0.74), k * 0.95)
		P.quick, P.flap = 200, 0.5 * k
		P.droop = 0
	end
	-- the ice lets go: a shiver from the feet to the ears, a shake, and it breathes out
	function BIT.thaw(self, P, u, t, before, sh)
		local k = hill(u, 0.12) * (1 - 0.55 * u)
		P.yaw += sin(t * 44) * 0.16 * k
		P.tilt += sin(t * 44 + 1) * 0.075 * k
		P.roll += sin(t * 39) * 0.1 * k
		P.quick, P.bristle, P.flap, P.droop = 500, k, 0.7 * k, -0.4 * k
		P.L = P.L:Lerp(v3(-0.16, sh.Y - 0.12, -0.6), hill(u, 0.2))
		P.R = P.R:Lerp(v3(0.16, sh.Y - 0.12, -0.6), hill(u, 0.2))
		P.shut = if u < 0.5 then 1 else 0.1
		P.browUp, P.mouth, P.open = 0.7, if u < 0.62 then "wavy" else "smile", 0.2
		for i = 1, 4 do
			if before < i * 0.13 and u >= i * 0.13 then
				Puff.drops(self:head() * v3(0, 0.25 - 0.2 * (i % 2), 0), Color3.fromHex("DDF1FF"), 7, 3.4, 0.07)
			end
		end
	end
	function BIT.sneeze(self, P, u, _, before, sh)
		if u < 0.52 then
			local k = ease(u / 0.5)
			P.pitch += 0.34 * k
			P.bow += 0.08 * k
			P.shut, P.browUp = 0.65 * k, k
			P.mouth, P.open = "o", 0.3 * k
			P.L = P.L:Lerp(v3(-0.18, sh.Y + 0.22, -0.8), k)
		else
			local k = exp(-(u - 0.52) * 9)
			P.pitch -= 0.62 * k
			P.bow -= 0.34 * k
			P.rise += 0.12 * k
			P.bristle, P.flap = k * 1.3, k
			P.quick = 500
			if k > 0.35 then
				P.shut, P.mouth, P.open = 1, "shout", k
			end
			if before < 0.52 then
				self.pitch.v -= 9
				self.sq.v += 5
				self:say("sneeze")
				local h = self:head()
				Puff.drops(h * v3(0, 0.3, -1), Color3.fromHex("E8F3FF"), 5, 3, 0.07)
			end
		end
	end
	function BIT.swing(_, P, u, t)
		local k = hill(u, 0.12)
		P.legL += sin(t * 5.2) * 0.42 * k
		P.legR -= sin(t * 5.2) * 0.42 * k
		P.tilt += sin(t * 5.2) * 0.05 * k
		P.bow += 0.05 * k
	end
	function BIT.hum(_, P, u, t)
		local k = hill(u, 0.12)
		P.roll += sin(t * 3.3) * 0.2 * k
		P.tilt += sin(t * 3.3) * 0.09 * k
		P.joy = k > 0.4
		P.pitch += 0.08 * k
		P.mouth, P.open = if (t * 1.05) % 1 < 0.6 then "o" else "smile", 0.3
		P.flap = 0.12 * k
	end
	function BIT.scratch(_, P, u, t, _, sh)
		local k = hill(u, 0.22)
		P.R = P.R:Lerp(v3(0.68, sh.Y + 0.66 + sin(t * 30) * 0.05, -0.1), k)
		P.roll -= 0.24 * k
		P.tilt += 0.07 * k
		P.joy = k > 0.4
		P.quick = 260
	end
	function BIT.nose(_, P, u, _, _, sh)
		local k = hill(u, 0.3)
		P.R = P.R:Lerp(v3(-0.18 + 0.4 * u, sh.Y + 0.42, -0.84), k)
		P.pitch += 0.1 * k
		if k > 0.45 then
			P.shut = 1
		end
	end
	function BIT.boots(_, P, u, t)
		local k = hill(u, 0.2)
		P.gazeYaw, P.gazePitch = 0, -0.62 * k
		P.legL += sin(t * 8) * 0.14 * k
		P.legR += sin(t * 8 + 1) * 0.14 * k
		P.toes = sin(t * 8) * 0.3 * k
	end
	function BIT.whisper(self, P, u, t, before, sh)
		local other, side = neighbour(self)
		local k = hill(u / 0.8, 0.18)
		if u < 0.8 and other then
			P.side += side * 0.5 * k
			P.tilt -= side * 0.2 * k
			P.roll -= side * 0.08 * k
			P.gazeYaw, P.gazePitch = -side * 1.05, 0.05
			local paw = v3(side * 0.36, sh.Y + 0.4, -0.72)
			if side > 0 then
				P.R = P.R:Lerp(paw, k)
			else
				P.L = P.L:Lerp(paw, k)
			end
			P.mouth, P.open = if (t * 5) % 1 < 0.5 then "o" else "small", 0.25
			P.browUp = 0.5
		end
		if before < 0.8 and u >= 0.8 then
			self:start("giggle")
		elseif before < 0.12 and u >= 0.12 then
			self:say("whisper", 0.6)
		end
	end
	function BIT.listen(self, P, u, _, before)
		local other, side = neighbour(self)
		local k = hill(u / 0.8, 0.18)
		if other then
			P.side += side * 0.3 * k
			P.tilt -= side * 0.12 * k
			P.roll -= side * 0.16 * k
			P.gazeYaw, P.gazePitch = side * 0.25, 0.12
			P.browUp = 0.7 * k
			if u > 0.5 then
				P.mouth, P.open = "o", 0.3
			end
		end
		if before < 0.84 and u >= 0.84 then
			self:start("giggle")
		end
	end
	function BIT.proud(_, P, u, _, _, sh)
		local k = hill(u, 0.15)
		P.bow += 0.16 * k
		P.pitch += 0.16 * k
		P.rise += 0.05 * k
		P.L = P.L:Lerp(v3(-sh.X - 0.17, sh.Y - 0.44, -0.18), k)
		P.R = P.R:Lerp(v3(sh.X + 0.17, sh.Y - 0.44, -0.18), k)
		if k > 0.3 then
			P.joy = true
		end
		P.mouth, P.open = "laugh", 0.5
	end
	function BIT.sing(self, P, u, _, _, sh)
		-- everybody on the same beat, heads from side to side, mouths wide open on every second one
		local beat = workspace:GetServerTimeNow() % 600 * 2.3 * 2
		local k = hill(u, 0.1)
		P.roll += sin(beat * 0.5) * 0.3 * k
		P.tilt += sin(beat * 0.5) * 0.1 * k
		P.rise += abs(sin(beat * 0.5)) * 0.06 * k
		P.pitch += (0.16 + 0.05 * sin(beat)) * k
		P.joy = k > 0.4 and (beat + self.n) % 12 < 9
		P.mouth, P.open = if (beat / pi) % 1 < 0.62 then "laugh" else "o", 0.6
		P.L = P.L:Lerp(v3(-0.3, sh.Y - 0.08 + 0.06 * sin(beat), -0.66), k)
		P.R = P.R:Lerp(v3(0.3, sh.Y - 0.08 - 0.06 * sin(beat), -0.66), k)
		P.flap = 0.25 * k
	end
	function BIT.cheer(_, P, u, t, _, sh)
		local k = hill(u, 0.14)
		P.L = P.L:Lerp(v3(-sh.X - 0.22, sh.Y + 0.62, -0.12), k)
		P.R = P.R:Lerp(v3(sh.X + 0.22, sh.Y + 0.62, -0.12), k)
		P.rise += abs(sin(t * 10)) * 0.16 * k
		P.pitch += 0.14 * k
		P.legL, P.legR = P.legL + sin(t * 20) * 0.3 * k, P.legR - sin(t * 20) * 0.3 * k
		P.joy = k > 0.3
		P.mouth, P.open, P.quick, P.flap, P.droop = "laugh", 0.8, 300, k, 0
	end
	function BIT.offended(_, P, u, t, _, sh)
		-- looks at you, then "hmph": arms crossed, nose in the air, eyes shut, turned away
		local k = hill(u, 0.1)
		P.frown, P.mouth = 1 * k, "sad"
		if u < 0.3 then
			P.gazeCam = true
			P.rise += abs(sin(t * 16)) * 0.05 * k
			P.mouth, P.open = "shout", 0.8
		else
			local a = hill((u - 0.3) / 0.7, 0.14)
			P.gazeYaw, P.gazePitch = 0.95 * a, 0.3 * a
			P.turn = 0.35 * a
			P.shut = max(P.shut, a)
		end
		P.L = P.L:Lerp(v3(0.22, sh.Y - 0.2, -0.62), k)
		P.R = P.R:Lerp(v3(-0.22, sh.Y - 0.12, -0.68), k)
		P.bristle = 0.6 * k
	end
	function BIT.huff(self, P, u, t, before, sh)
		-- refused at the door: stamps both feet, crosses arms tight, puffs an angry breath, turns chin up
		local k = hill(u, 0.1)
		local stamp = abs(sin(u * pi * 3))
		P.frown, P.browUp = 1 * k, -0.45 * k
		P.L = P.L:Lerp(v3(0.26, sh.Y - 0.2, -0.62), k)
		P.R = P.R:Lerp(v3(-0.26, sh.Y - 0.12, -0.68), k)
		P.bow -= 0.16 * k
		P.rise += stamp * 0.14 * k
		P.legL += sin(u * pi * 6) * 0.55 * k
		P.legR -= sin(u * pi * 6) * 0.55 * k
		P.roll += sin(t * 22) * 0.08 * k
		P.mouth, P.open = if u < 0.55 then "shout" else "sad", if u < 0.55 then 0.75 else 0.2
		P.bristle = 0.7 * k
		if u < 0.5 then
			P.gazeCam = true
		else
			P.gazeYaw, P.gazePitch = 0.75 * k, 0.25 * k
			P.shut = max(P.shut, 0.7 * k)
		end
		if before < 0.25 and u >= 0.25 then
			local h = self:head()
			Puff.breath(h * v3(0, 0.2, -0.95), h.LookVector + v3(0, 0.25, 0), 0.32)
			Puff.cloud(self.root.Position + v3(0, 0.12, 0), 0.65, Color3.fromHex("F4E8D2"), Color3.fromHex("D9C3A0"), 5)
		elseif before < 0.58 and u >= 0.58 then
			Puff.cloud(self.root.Position + v3(0, 0.12, 0), 0.6, Color3.fromHex("F4E8D2"), Color3.fromHex("D9C3A0"), 4)
		end
	end
	function BIT.spit(_, P, u, _, _, sh)
		-- refused fake puffs up, leans forward and spits a cute blob of goo
		local k = hill(u, 0.15)
		P.gazeCam = true
		P.frown, P.browUp = 0.8 * k, 0.4 * k
		if u < 0.35 then
			local puff = ease(u / 0.35)
			P.bow += 0.18 * puff
			P.pitch += 0.12 * puff
			P.mouth, P.open = "small", 0.15
		else
			local lunge = exp(-(u - 0.35) * 6)
			P.bow -= 0.32 * lunge
			P.pitch -= 0.08 * lunge
			P.mouth, P.open = "o", 0.9 * lunge
		end
		P.L = P.L:Lerp(v3(-sh.X - 0.35, sh.Y - 0.1, -0.3), k)
		P.R = P.R:Lerp(v3(sh.X + 0.35, sh.Y - 0.1, -0.3), k)
	end
	function BIT.squeak(_, P, u, t, before, sh)
		local k = exp(-u * 3)
		if before == 0 then
			P.jolt = true
		end
		P.rise += 0.16 * k
		P.shut, P.browUp = -0.2, 1
		P.mouth, P.open = "shout", 1
		-- holds on with everything it has
		P.L, P.R = v3(-0.62, sh.Y - 0.5, -0.05), v3(0.62, sh.Y - 0.5, -0.05)
		P.legL, P.legR = P.legL + 0.4 * k, P.legR + 0.4 * k
		P.roll += sin(t * 40) * 0.05 * k
		P.quick = 500
	end
	function BIT.wake(_, P, u, _, _, sh)
		local k = 1 - ease(u)
		P.shut = if u < 0.12 then 0.2 elseif u < 0.3 then 1 elseif u < 0.42 then 0.2 elseif u < 0.6 then 0.9 else 0.1
		P.browUp = 1
		P.pitch += 0.15 * k
		P.gazeYaw = sin(u * 9) * 0.7 * k
		P.L = P.L:Lerp(v3(-0.32, sh.Y + 0.66, -0.7), hill(u, 0.3))
		P.mouth = "o"
	end
	function BIT.nod(_, P, u)
		local k = hill(u, 0.2)
		P.gazeCam = true
		P.pitch -= (0.16 + 0.12 * sin(u * 4 * pi)) * k
		P.bow -= 0.04 * k
		P.browUp, P.mouth = 0.5 * k, "smile"
		P.joy = u > 0.35 and u < 0.8
	end
	-- pulls the belt round with both paws, looks down at it, click, and pats it
	function BIT.buckle(self, P, u)
		local fit = Fit.BELT[self.kind]
		if not fit then
			return
		end
		local k = hill(u, 0.12)
		local on = ease(clamp(self.belt, 0, 1))
		P.gazeYaw, P.gazePitch = 0, -0.6
		P.pitch -= 0.14 * k
		P.bow -= 0.12 * sin(on * pi)
		P.L = P.L:Lerp(Fit.paw(fit, -1, on), k)
		P.R = P.R:Lerp(Fit.paw(fit, 1, on), k)
		P.quick = 300
		P.mouth, P.browUp = if self.belt < 1 then "small" else "smile", 0.3
		if self.belt >= 1 and u < 0.86 then
			P.rise += 0.05 * k
		end
	end
	function BIT.unbuckle(self, P, u)
		local fit = Fit.BELT[self.kind]
		if not fit then
			return
		end
		local k = hill(u, 0.15)
		P.gazeYaw, P.gazePitch = 0, -0.6
		P.L = P.L:Lerp(Fit.paw(fit, -1, ease(self.belt)), k)
		P.R = P.R:Lerp(Fit.paw(fit, 1, ease(self.belt)), k)
		P.quick = 380
	end
	function BIT.shake(self, P, u, t, before)
		-- wet: shakes itself like a small dog
		local k = hill(u, 0.15)
		P.yawBias = sin(t * 34) * 0.4 * k
		P.tilt += sin(t * 34 + 1) * 0.16 * k
		P.shut, P.quick = max(P.shut, k), 400
		P.bristle, P.flap = k, k
		if u // 0.2 ~= before // 0.2 then
			Puff.drops(self:head().Position + v3(0, 0.6, 0), Color3.fromHex("CFE6F5"), 5, 5, 0.08)
		end
	end

	-- ------------------------------------------------------------ pulling a friend's hood open, 3 seconds
	-- takes hold, pulls, slips, lands on its bottom, shakes itself, takes hold again, and up it goes
	local function TUG(self: any, P: any, u: number, dt: number, _sh: Vector3)
		local before = u - dt
		local ball: Vector3 = self.ball or self.root * v3(0, 1.4, -1.6)
		local at = self.root:PointToObjectSpace(ball) - v3(0, self.rig.hip, 0)
		-- the edge of the hood: the top of the ball, on this side
		local edge = v3(0, at.Y + 0.55, at.Z + 0.75)
		P.gazeYaw, P.gazePitch = 0, 0.1
		P.quick, P.droop = 240, 0
		self.pulling = 0
		P.L, P.R = edge + v3(-0.2, 0, 0), edge + v3(0.2, 0, 0)
		if u < 0.35 then
			local k = ease(u / 0.35)
			P.bow -= 0.12 * k
			P.rise += 0.1 * k
			P.browUp = 0.8
		elseif u < 1.3 then
			-- one, two, three
			local w = (u - 0.35) / 0.95 * 3
			local k = abs(sin(w * pi))
			P.bow += 0.62 * k - 0.1
			self.pulling = k * 0.7
			P.pitch += 0.24 * k
			P.down += 0.12 * k
			P.legL, P.legR = 0.5 * k, 0.75 * k
			P.shut, P.frown, P.mouth, P.open = if k > 0.35 then 1 else 0, 0.8, "shout", 0.5
			if w // 1 ~= ((before - 0.35) / 0.95 * 3) // 1 then
				self:say("strain")
			end
		elseif u < 1.95 then
			-- slipped
			local k = clamp((u - 1.3) / 0.16, 0, 1)
			local up = ease((u - 1.72) / 0.22)
			P.down += 0.36 * k * (1 - up)
			P.bow += 0.34 * (1 - up)
			P.legL, P.legR = 1.3 * (1 - up), 1.2 * (1 - up)
			P.L, P.R = v3(-0.72, 0.2 + 0.5 * (1 - k), -0.1), v3(0.72, 0.2 + 0.5 * (1 - k), -0.1)
			P.shut, P.browUp, P.mouth, P.open = 0, 1, "o", 0.5
			P.yawBias = sin(u * 38) * 0.2 * (1 - up) * k
			if before < 1.46 and u >= 1.46 then
				self.sq.v -= 8
				self:say("grab", 0.7)
				Puff.cloud(
					self.root.Position + v3(0, 0.15, 0.3),
					0.8,
					Color3.fromHex("F4E8D2"),
					Color3.fromHex("D9C3A0"),
					6
				)
			end
		else
			-- the last big one
			local k = ease((u - 1.95) / 0.85)
			P.bow += 0.95 * k - 0.15
			self.pulling = k
			P.pitch += 0.35 * k
			P.down += 0.16 * k
			P.legL, P.legR = 0.95 * k, 1.1 * k
			P.roll += sin(u * 44) * 0.07 * k
			P.tilt += sin(u * 44) * 0.04 * k
			P.shut, P.frown, P.mouth, P.open = 1, 1, "shout", 0.9
			P.bristle, P.flap = k, k
			if before < 1.98 and u >= 1.98 then
				self:say("strain", 1.2)
			end
		end
	end

	-- ------------------------------------------------------------ a grown-up with its arms open, then full
	local function HUG(self: any, P: any, dt: number, sh: Vector3)
		local h = self.hugging
		local kid = h.kid
		h.t += dt
		P.joy = h.t > 0.5
		P.browUp, P.mouth, P.open = 0.8, "laugh", 0.6
		P.quick = 160
		if not h.held then
			-- down on its knees a little, arms wide
			local k = ease(h.t / 0.35)
			P.bow -= 0.3 * k
			P.down += 0.16 * k
			P.pitch += 0.1 * k
			P.L = P.L:Lerp(v3(-sh.X - 0.55, sh.Y - 0.55, -1.05), k)
			P.R = P.R:Lerp(v3(sh.X + 0.55, sh.Y - 0.55, -1.05), k)
			if kid.gone or h.t > 9 then
				self.hugging = nil
			end
			return
		end
		h.held += dt
		local u: number = h.held
		local round = ease(clamp((u - 0.15) / 1.35, 0, 1))
		self.root = cf(self.root.Position) * ang(0, h.yaw + round * 2 * pi, 0)
		P.L, P.R = v3(0.12, 0.86, -1.42), v3(-0.12, 0.62, -1.42)
		P.bow += 0.14 * sin(clamp(u / 1.6, 0, 1) * pi)
		P.rise += 0.1 * sin(clamp(u / 1.6, 0, 1) * pi)
		P.roll += 0.2
		P.gazeYaw, P.gazePitch = 0, -0.25
		if u > 1.95 or kid.gone then
			self.root = cf(self.root.Position) * ang(0, h.yaw, 0)
			self.hugging = nil
			if not kid.gone then
				kid.hugged = nil
				local from = kid.root.Position
				kid:carried(nil)
				local side = if self.n % 2 == 0 then 1 else -1
				kid:jump(from, (self.root * cf(side * 1.25, 0, -1.5)).Position, 0.34)
				kid:queue({ kind = "turn", yaw = h.yaw })
				kid:queue({
					kind = "call",
					call = function()
						kid:wave(2.6)
						self:wave(2.6)
						local after: any = h.done
						if type(after) == "function" then
							(after :: () -> ())()
						end
					end,
				})
			end
		end
	end

	-- Asleep across two arms: head in the crook of the left one, legs over the right one. Everything that can hang, hangs;
	-- one paw holds on to an ear. A frozen one lies there like a board.
	-- `holder` gives the middle of the carrier's arms, looking the way the carrier looks (LYING turns the rest)
	function LYING(self: any, P: any, t: number, dt: number, sh: Vector3, ice: number)
		local rig = self.rig
		local at: CFrame = (self.holder :: any)()
		local soft = 1 - min(1, ice * 1.6)
		-- a sleeper is heavy: it sinks when you step and comes back a little late
		local y = at.Position.Y
		if self.fresh or not self.armY then
			self.armY = { x = y, v = 0 }
		end
		local arm = self.armY
		local n = math.ceil(dt / 0.008)
		for _ = 1, n do
			arm.v += ((y - arm.x) * 190 - arm.v * 13) * dt / n
			arm.x += arm.v * dt / n
		end
		local sag = clamp(arm.x - y, -0.16, 0.1) * soft
		local step = clamp(arm.v * 0.05, -0.16, 0.16) * soft
		local lung = sin(t * 1.55 + self.n)
		-- up of the kid = to the left and a little up; its face looks up, the cheek lies outwards where everybody sees it
		local up = (v3(-0.9, 0.36 + 0.1 * ice, 0.06)).Unit
		local face = v3(0.12, 0.9, -0.12)
		face = (face - up * face:Dot(up)).Unit
		local lie = CFrame.fromMatrix(Vector3.zero, face:Cross(up) * 1, up, -face)
		local want = at * cf(0, sag, 0) * lie * ang(step, 0, 0) * cf(0, -(rig.hip + 0.34), 0)
		-- from one pair of arms into the other in half a second, never a jump
		local blend: any = self.lieFrom
		if blend then
			self.lieK = min(1, (self.lieK or 0) + dt / 0.5)
			local k = ease(self.lieK)
			local a: CFrame = blend
			want = a:Lerp(want, k) + v3(0, 0.25 * sin(k * pi), 0)
			if self.lieK >= 1 then
				self.lieFrom, self.lieK = nil, nil
			end
		end
		self.root = want
		local down = want:VectorToObjectSpace(v3(0, -1, 0))
		P.still, P.bow, P.side, P.rise, P.down, P.turn = true, 0, 0, 0, 0, 0
		P.together = 0.4
		if soft < 0.4 then
			P.tilt *= 0.5
			return
		end
		P.shut, P.browUp, P.frown, P.joy = 1, 0.1, -0.35, false
		P.mouth, P.open = if lung > 0.1 then "o" else "small", 0.2
		P.breath, P.droop = 2.6, 1.1
		P.tilt = 0
		-- head heavy in the crook of the arm, cheek against the coat
		P.pitch, P.roll, P.yaw = 0.16 + 0.05 * lung - step, -0.1, 0.34
		-- the legs hang over the arm and swing after every step
		self.legSwing = (self.legSwing or 0) + (arm.v * 0.12 - (self.legSwing or 0)) * min(1, dt * 5)
		local swing: number = clamp(self.legSwing, -0.5, 0.5)
		P.legL, P.legR = -0.95 + swing + 0.03 * sin(t * 1.3), -0.72 + swing * 0.7 + 0.03 * sin(t * 1.1 + 1)
		local reach: number = rig.arm + (rig.foreLong or 0)
		-- the outer arm falls down beside the carrier's arm
		local fall = (down + v3(-0.14, -0.2, -0.1) + v3(0, 0, -swing * 0.8)).Unit
		P.L = v3(-sh.X, sh.Y, sh.Z) + fall * reach * 0.97
		-- the inner paw has the ear, or a fold of the coat
		local ear: any = self.lyingEar
		local hold = v3(0.1, sh.Y + 0.34, -0.62)
		if ear then
			hold = self.root:PointToObjectSpace((ear :: any)()) - v3(0, rig.hip, 0)
		end
		local from = v3(sh.X, sh.Y, sh.Z)
		local way = hold - from
		P.R = from + way.Unit * min(way.Magnitude, reach + 0.18)
		P.quick = 160
		-- small: it lies close to the face of whoever carries it. None at all at its mother's cheek
		P.bubble = if self.lyingEar then nil else 0.12 + 0.3 * lung
		if t > self.nextNoise then
			self.nextNoise = t + 4.05
			self:say("sleep", 0.6)
		end
	end

	-- The mother has it: rocks a little, puts her cheek on its head, looks up once and goes back to looking at it
	local function HOLDING(self: any, P: any, t: number, dt: number)
		local h = self.holding
		if h.kid.gone then
			self.holding = nil
			return
		end
		h.t += dt
		local k = ease(h.t / 0.45)
		local rock = sin(t * 1.25)
		-- arms wide first, then closing under the kid
		local wide = 1 - ease((h.t - 0.25) / 0.5)
		P.L = P.L:Lerp(v3(-0.66 - 0.3 * wide, 0.5, -1.2 - 0.1 * wide), k)
		P.R = P.R:Lerp(v3(0.62 + 0.3 * wide, 0.42, -1.24 - 0.1 * wide), k)
		P.poleR = v3(1, -0.7, 0.1)
		P.quick = 150
		P.tilt += rock * 0.035 * k
		P.side += rock * 0.05 * k
		P.bow -= 0.07 * k
		P.still = true
		-- cheek down to its head
		local near = 0.5 + 0.5 * sin(t * 0.55 + 1)
		P.pitch -= (0.3 + 0.14 * near) * k
		P.roll += (0.16 + 0.1 * near) * k
		P.yaw += 0.3 * k
		P.browUp, P.frown = 0.55, -0.5
		if h.t < 1.1 then
			P.browUp, P.mouth, P.open = 1, "o", 0.3
		else
			P.mouth = "smile"
			P.shut = max(P.shut, 0.32 + 0.68 * (if near > 0.72 then ease((near - 0.72) / 0.14) else 0))
		end
	end

	-- Woken a moment ago: lids half down, a paw in one eye, now and then a yawn, and a cross little mouth
	local function DROWSY(self: any, P: any, t: number, sh: Vector3, free: boolean)
		local u = (t + self.n) % 5.5
		P.gazeCam = u > 3.4 and u < 4.8
		P.shut, P.browUp, P.frown, P.mouth = if P.gazeCam then 0.35 else 0.55, 0.1, 0.45, "sad"
		P.droop = 0.8
		P.bow -= 0.06
		P.pitch -= 0.08
		P.roll += sin(t * 1.1 + self.n) * 0.1
		if u < 2.2 then
			local k = hill(u / 2.2, 0.25)
			P.R = P.R:Lerp(v3(0.32, sh.Y + 0.66, -0.74), k) + v3(sin(t * 12) * 0.04, cos(t * 12) * 0.03, 0) * k
			P.shut = max(P.shut, 0.9 * k)
		elseif u < 3.4 and free then
			local k = hill((u - 2.2) / 1.2, 0.3)
			P.pitch += 0.24 * k
			P.open = k
			if k > 0.3 then
				P.mouth, P.shut = "yawn", max(P.shut, k)
			end
		end
	end

	-- ------------------------------------------------------------ everything together
	-- shoulder, elbow and paw of one arm, outside of the body (Sim/Arms)
	local function armOf(self: any, trunk: any, i: number, pole: Vector3, body: CFrame): (Vector3, Vector3, Vector3)
		local rig = self.rig
		local l = rig.limb
		if not l then
			local soft = rig.soft or { rig.arm * 0.26, rig.arm * 0.23 }
			l = {
				a = rig.arm,
				b = rig.foreLong,
				ra = soft[1],
				rb = soft[2],
				paw = soft[2] * 0.95,
				slide = rig.arm * (if rig.soft then 0.75 else 0.45),
			}
			rig.limb = l
		end
		local sh: Vector3 = rig.shoulder
		local hand: Vector3 = (if i < 0 then self.handL else self.handR).p
		return Arms.solve(trunk, l, v3(i * sh.X, sh.Y, sh.Z), hand, body:VectorToObjectSpace(pole))
	end

	function Folk.pose(self: any, dt: number, eye: CFrame, far: number)
		local rig = self.rig
		local J = self.J
		local t: number = self.t
		local s: number = self.s
		local sh: Vector3 = rig.shoulder
		local arm: number = rig.arm + (rig.foreLong or 0)
		local seated = s > 0.5
		local P: any = self.P
		if not P then
			P = {}
			self.P = P
		end
		local sitLeg = rig.sitLeg or 1.18
		P.yaw, P.pitch, P.roll, P.bow, P.tilt = 0, 0, 0, 0, 0
		P.turn, P.side, P.rise, P.down = 0, 0, 0, 0
		P.legL, P.legR, P.together, P.toes = sitLeg * s, sitLeg * s, 0, 0
		P.shut, P.browUp, P.frown, P.mouth, P.open, P.joy = 0, 0, rig.calm or 0, rig.rest or "smile", 0, false
		P.droop, P.bristle, P.flap, P.wrap = 0, 0, 0, 0
		P.quick, P.breath, P.still, P.bubble, P.jolt, P.poleR = 110, 1, false, nil, false, nil
		P.gazeAt, P.gazeYaw, P.gazePitch, P.gazeCam, P.yawBias, P.earUp = nil, nil, nil, false, 0, 0

		-- paws: hanging, or on the knees
		local hang = arm * 0.96
		if seated then
			local lap = rig.lap or v3(sh.X * 0.72, 0.12, -0.52)
			P.L, P.R = v3(-lap.X, lap.Y, lap.Z), lap
			local fit = Fit.BELT[self.kind]
			if self.belt > 0 and fit then
				-- the paws lie on the strap, not in it
				local held = v3(sh.X * 0.72, fit.y + 0.19, -fit.d - 0.06)
				P.L, P.R = P.L:Lerp(v3(-held.X, held.Y, held.Z), self.belt), P.R:Lerp(held, self.belt)
			end
		else
			P.L, P.R = v3(-sh.X - 0.14, sh.Y - hang, sh.Z - 0.05), v3(sh.X + 0.14, sh.Y - hang, sh.Z - 0.05)
			if rig.bag and (self.n + t // 9) % 3 == 0 and self.pace < 0.2 then
				-- thumbs under the straps
				P.L, P.R = v3(-0.36, sh.Y - 0.16, -0.56), v3(0.36, sh.Y - 0.16, -0.56)
			end
		end

		if t > self.nextGaze then
			choose(self, far)
		end
		if t > self.nextBit then
			idle(self)
		end
		local happy: number = self.happy
		if happy > 0.55 and seated then
			-- everybody in the bus sways to the same tune
			local beat = workspace:GetServerTimeNow() % 600 * 2.3
			P.tilt += sin(beat) * 0.035
			P.roll -= sin(beat) * 0.03
		elseif happy < 0.4 then
			P.frown, P.browUp = -0.5, 0.35
			P.mouth = "sad"
			P.pitch -= 0.1
			P.bow -= 0.08
			P.shut = 0.1
			P.droop = 0.5 * (1 - happy)
		end
		if seated then
			P.legL += sin(t * 1.3 + self.n) * 0.09
			P.legR += sin(t * 1.1 + self.n * 2) * 0.09
		end

		-- the bus leans and brakes
		P.tilt -= self.bend * 0.16
		P.roll += self.bend * 0.1
		P.side += self.bend * 0.05
		P.turn += 0
		if self.stop > 0.05 then
			-- braking throws whoever sits towards the front of the bus: in the rows that is forward, upstairs it is sideways
			local ahead = if seated then math.max(0, -self.root.LookVector.Z) else 0
			local side = if seated then -self.root.RightVector.Z else -1
			P.bow -= ahead * 0.34 * self.stop
			P.pitch += ahead * 0.2 * self.stop
			P.tilt -= side * 0.3 * self.stop
			P.side += side * 0.2 * self.stop
			P.browUp, P.shut = 0.8, -0.1
			P.mouth, P.open = "o", 0.4
			P.legL, P.legR = P.legL + 0.25 * self.stop, P.legR + 0.25 * self.stop
		end

		-- walking, every kind its own way
		local pace: number = self.pace
		local gait: string = rig.gait or "step"
		local p1 = self.phase
		if pace > 0.02 and s < 0.5 then
			local run = clamp((self.fast - 5) / 5, 0, 1)
			local up = abs(sin(p1))
			if gait == "hop" then
				P.rise += up * (0.3 + 0.16 * run) * pace
				P.bow += (-0.1 - 0.16 * cos(p1 % pi) - 0.1 * run) * pace
				P.pitch += (0.1 + 0.14 * cos(p1 % pi)) * pace
				local k = cos(p1 % pi) * 0.75 * pace
				P.legL, P.legR = P.legL - k, P.legR - k
				P.together = pace
				P.L += v3(0, 0.22, -0.28 - 0.1 * k) * pace
				P.R += v3(0, 0.22, -0.28 - 0.1 * k) * pace
			elseif gait == "waddle" then
				P.tilt += sin(p1) * 0.2 * pace
				P.turn += cos(p1) * 0.16 * pace
				P.roll -= sin(p1) * 0.14 * pace
				P.rise += up * 0.09 * pace
				P.legL += sin(p1) * 0.6 * pace
				P.legR -= sin(p1) * 0.6 * pace
				P.L = P.L:Lerp(v3(-sh.X - 0.42, sh.Y - 0.26 + run * 0.3, 0.12 + run * 0.2), pace)
				P.R = P.R:Lerp(v3(sh.X + 0.42, sh.Y - 0.26 + run * 0.3, 0.12 + run * 0.2), pace)
				P.bow -= 0.16 * run * pace
				P.pitch += 0.12 * run * pace
			elseif gait == "flutter" then
				P.rise += (0.3 + 0.1 * sin(t * 8)) * pace
				P.bow -= (0.2 + 0.12 * run) * pace
				P.pitch += 0.18 * pace
				P.legL -= (0.5 + sin(t * 9) * 0.22) * pace
				P.legR -= (0.5 - sin(t * 9) * 0.22) * pace
				P.L += v3(-0.05, 0.12, 0.18) * pace
				P.R += v3(0.05, 0.12, 0.18) * pace
				P.flap = max(P.flap, pace)
			else
				local wide = rig.swing or 0.7
				P.tilt += sin(p1) * (rig.waddle or 0.1) * pace
				P.roll -= sin(p1) * (rig.waddle or 0.1) * 0.6 * pace
				P.rise += up * (rig.bob or 0.1) * pace
				P.legL += sin(p1) * wide * pace
				P.legR -= sin(p1) * wide * pace
				P.L += v3(0, abs(sin(p1)) * 0.06, -sin(p1 + pi) * 0.3 * wide) * pace
				P.R += v3(0, abs(sin(p1)) * 0.06, -sin(p1) * 0.3 * wide) * pace
				P.bow -= 0.12 * run * pace
			end
			if run > 0.5 and happy > 0.4 then
				P.mouth, P.open = "laugh", 0.5
			end
		end

		if self.sneaks and not seated then
			P.bow -= 0.5
			P.pitch += 0.34
			P.rise -= 0.16
			P.L, P.R = v3(-0.2, sh.Y - 0.18, -0.62), v3(0.2, sh.Y - 0.14, -0.66)
			P.gazeYaw = sin(t * 4) * 0.7
			P.shut = 0.3
		elseif self.eagers and not seated then
			P.R = v3(sh.X * 0.5, sh.Y + 0.12 + sin(t * 5) * 0.05, -0.95)
			P.roll += sin(t * 5) * 0.05
			P.mouth, P.browUp = "smile", 0.5
		end

		-- in the air: arms up, legs apart
		local fly: number? = self.flight
		if fly then
			P.L, P.R = v3(-sh.X - 0.3, sh.Y + 0.5, -0.3), v3(sh.X + 0.3, sh.Y + 0.5, -0.3)
			P.legL, P.legR = 0.5 * cos(fly * pi), -0.4 * cos(fly * pi)
			P.pitch += 0.15
			P.mouth, P.open, P.browUp = "laugh", 0.9, 0.8
			P.quick, P.flap = 260, 1
		elseif self.air > 0.05 then
			P.legL, P.legR = P.legL - 0.5 * self.air, P.legR - 0.3 * self.air
			P.L += v3(-0.18, 0.4, 0) * min(1, self.air)
			P.R += v3(0.18, 0.4, 0) * min(1, self.air)
			P.flap = max(P.flap, 0.8)
		end

		-- the wish, then what it was given, then the small thing
		local wish: string? = self.wish
		if self.sits and not wish then
			(self.sits :: any)(self, P, t) -- Cosy: hums, leans on somebody
		end
		if wish and STATE[wish] then
			STATE[wish](self, P, t, dt, sh, eye)
		elseif self.groggy then
			DROWSY(self, P, t, sh, true)
		elseif self.sulking then
			-- turned away with crossed arms, looks at you from the corner of its eye when you do not
			local side = 1 - self.n % 2 * 2
			P.turn = side * 0.55
			P.L, P.R = v3(0, sh.Y - 0.34, -0.66), v3(0, sh.Y - 0.1, -0.68)
			P.frown, P.browUp, P.mouth, P.shut = 0.8, -0.2, "sad", 0.4
			P.bow -= 0.06
			P.droop = 0.6
			if (t + self.n) % 5 < 1.1 then
				P.gazeCam = true
			else
				P.gazeYaw, P.gazePitch = side * 0.5, 0.12
			end
		end
		local mugAt: CFrame? = nil
		if self.item then
			self.since += dt
			mugAt = self:care(P, dt, sh)
		end
		if self.beard > 0 or self.beardPart then
			self.beard = max(0, self.beard - dt)
			if self.beard > 0 and not self.beardPart then
				local part, off = Goods.part("beard")
				if part then
					self.beardPart = self:add(part, "mouth", off)
				end
			elseif self.beard <= 0 and self.beardPart then
				self:show(self.beardPart, false)
				self.beardPart = nil
			end
		end
		local bit: string? = self.bit
		if bit then
			local before = self.bitT / self.bitLong
			self.bitT += dt
			local u = self.bitT / self.bitLong
			if u >= 1 or (wish and bit ~= "squeak" and bit ~= "offended") then
				self.bit = nil
			else
				local own: any = self.info.bits
				local fn: any = (own and own[bit]) or BIT[bit]
				if fn ~= nil then -- some have a movement of their own in `extra` (salute, write)
					(fn :: any)(self, P, u, t, before, sh)
				end
			end
		end
		local pat: any = self.patting
		if pat then
			pat.t += dt
			if pat.kid.gone or pat.t > pat.long then
				self.patting = nil
			else
				-- a kid's shoulder is too far down for a grown-up: the paw lies on its cap. And a look down at it
				local k = ease(pat.t / 0.4) * ease((pat.long - pat.t) / 0.4)
				local small: CFrame = pat.kid.root
				local kr: any = pat.kid.rig
				local top, beside = Fit.top(kr)
				-- where the cap really is: a kid that looks down has it further in front
				local on: CFrame? = pat.kid.J.cap
				local crown = if on
					then (on * cf(0, 0.42 * (kr.capSize or 1), 0)).Position
					else small.Position + v3(0, top, 0)
				local mine = self.root:PointToObjectSpace(crown)
				local side = if mine.X >= 0 then 1 else -1
				-- on the cap beside its ball, and beside the fin of a shark. 0.34: a paw of a grown-up is 0.6 high
				local to = mine + v3(-side * max(kr.fin or 0, beside), 0.34 + 0.04 * abs(sin(pat.t * 5)) - rig.hip, 0)
				if side > 0 then
					P.R = P.R:Lerp(to, k)
				else
					P.L = P.L:Lerp(to, k)
				end
				P.tilt -= side * 0.08 * k
				P.joy, P.mouth = pat.t > 0.5 and pat.t < pat.long - 0.4, "smile"
				if self.waving <= 0 then
					P.gazeAt = small.Position + v3(0, 1.4, 0)
				end
			end
		end
		if self.waving > 0 and self.waveSoft then
			-- the arm goes up beside the head, not into it, and the paw swings from the elbow
			self.waving -= dt
			local k = min(1, self.waving * 2.5)
			local swing = sin(t * 6.2)
			local paw = v3(sh.X + arm * 0.42 + swing * 0.2, sh.Y + arm * 0.7 - abs(swing) * 0.05, sh.Z - 0.3)
			if self.waveLeft then
				P.L = P.L:Lerp(v3(-paw.X, paw.Y, paw.Z), k)
			else
				P.R = P.R:Lerp(paw, k)
			end
			P.roll += swing * 0.04 * k
			P.mouth, P.open, P.browUp = "smile", 0.3, 0.5
			P.gazeCam = true
		elseif self.waving > 0 then
			self.waving -= dt
			local out = sh.X + 0.34 + sin(t * 13) * 0.2
			if self.waveLeft then
				P.L = v3(-out, sh.Y + arm * 0.72, sh.Z - 0.22)
			else
				P.R = v3(out, sh.Y + arm * 0.72, sh.Z - 0.22)
			end
			P.roll += sin(t * 6.5) * 0.09
			P.tilt += 0.06
			P.rise += abs(sin(t * 6.5)) * 0.05
			P.mouth, P.open, P.browUp, P.quick = "laugh", 0.6, 0.6, 300
			P.gazeCam = P.gazeCam or not self.gaze or not self.gaze.who
			P.flap = max(P.flap, 0.4)
		end
		local fell: number? = self.fell
		if fell and fell > 0 then
			-- on its bottom, feet in the air, first surprised, then very pleased
			P.down += 0.42 * fell
			P.bow += 0.3 * fell
			P.legL, P.legR = 1.35 * fell, 1.2 * fell
			P.L = P.L:Lerp(v3(-0.72, 0.16, 0.22), fell)
			P.R = P.R:Lerp(v3(0.72, 0.16, 0.22), fell)
			P.browUp, P.shut, P.frown, P.flap = 1, 0, 0, fell
			if self.fellAt > 0.72 then
				P.joy, P.mouth, P.open = true, "laugh", 0.7
			else
				P.mouth, P.open = "o", 0.6
			end
		end
		local talk: number? = self.talking
		if talk then
			-- syllables: never two alike, with small pauses, the head nods along
			local u = t * 7.3 + self.n
			local open = 0.5 + 0.5 * sin(u) * cos(u * 0.37 + 1)
			local pause = (t * 0.62 + self.n * 0.31) % 1 > 0.86
			if not pause then
				P.mouth = if open > 0.72
					then "laugh"
					elseif open > 0.42 then "o"
					elseif open > 0.2 then "small"
					else P.mouth
				P.open = open
			end
			P.pitch += sin(t * 4.1) * 0.05
			P.roll += sin(t * 2.3 + self.n) * 0.05
			P.browUp += 0.35 + 0.35 * sin(t * 1.9)
			P.gazeCam = P.gazeCam or not self.gaze or not (self.gaze.who or self.gaze.at)
			self.talking = if talk > dt then talk - dt else nil
		end
		if self.surprise > 0 then
			self.surprise -= dt
			local k = min(1, self.surprise * 3)
			P.browUp, P.frown = 1, -0.1
			P.shut = min(P.shut, 0) - 0.12 * k
			P.mouth, P.open, P.joy = "o", 0.5, false
			P.droop = -0.3
			P.bow += 0.07 * k
			P.rise += 0.04 * k
		end
		if self.tug then
			TUG(self, P, self.tug, dt, sh)
		end
		local card = self.cardModel
		local side: number? = self.cardSide
		if card and side then
			-- up beside its face, one paw at the lower corner, turned to whoever wants to see it
			self.cardK = min(1, self.cardK + dt * 3.5)
			local k = ease(self.cardK)
			local paw = v3(side * 0.93, sh.Y + 0.2 + 0.03 * sin(t * 2.2 + self.n), -0.5)
			if side > 0 then
				P.R = P.R:Lerp(paw, k)
			else
				P.L = P.L:Lerp(paw, k)
			end
			local to: any = self.cardTo
			local spot: Vector3? = if to ~= nil then (to :: any)() else nil
			P.gazeYaw, P.gazePitch, P.gazeCam, P.gazeAt = nil, nil, spot == nil, spot
			if spot then
				local d = self.root:PointToObjectSpace(spot)
				P.turn = clamp(math.atan2(-d.X, -d.Z), -1, 1) * 0.6 * k
			end
			P.browUp, P.shut = max(P.browUp, 0.3), min(P.shut, 0.1)
		elseif card and not rig.cardAt then
			self.cardK = min(1, self.cardK + dt * 3.5)
			local k = ease(self.cardK)
			local lift = 0.05 * sin(t * 2.2 + self.n) + (self.cardUp or 0)
			P.L = P.L:Lerp(v3(-0.62, sh.Y - 0.3 + lift, -0.56), k)
			P.R = P.R:Lerp(v3(0.62, sh.Y - 0.3 + lift, -0.56), k)
			P.gazeCam = P.gazeCam or (t + self.n) % 5 < 3
			P.bow += 0.06 * k
		end
		if self.radio then
			Walkie.hold(self, P, dt, sh)
		end
		-- stiff with cold: arms away from the body, knees locked, one small shiver after the other
		local ice: number = self.ice or 0
		if ice > 0.01 then
			local k = min(1, ice * 1.6)
			P.still, P.joy, P.breath = true, false, 1 - 0.8 * k
			P.L = P.L:Lerp(v3(-sh.X - 0.36, sh.Y - 0.4, -0.12), k)
			P.R = P.R:Lerp(v3(sh.X + 0.36, sh.Y - 0.4, -0.12), k)
			P.legL, P.legR = P.legL * (1 - k), P.legR * (1 - k)
			P.shut, P.browUp, P.frown, P.mouth = 0, 0.9 * k, -0.7, "wavy"
			P.pitch, P.roll, P.tilt, P.bow = P.pitch * (1 - k), P.roll * (1 - k), P.tilt * (1 - k), P.bow * (1 - k)
			local tremble = if (t * 0.8 + self.n) % 1 < 0.55 then 1 else 0.25
			P.tilt += sin(t * 47) * 0.022 * tremble
			P.yaw += sin(t * 41 + 1) * 0.03 * tremble
			P.droop, P.bubble, P.quick = -0.5 * k, nil, 300
		end
		local leader: any = self.leader
		local holder: any = self.holder
		if leader ~= nil then
			-- Walks on the ground beside the leader, holding hands. Fakes wriggle and tug back.
			local info = (leader :: any)()
			if info then
				local foot: Vector3 = info.foot
				local rVec: Vector3 = info.right
				local lVec: Vector3 = info.look
				local handPos: Vector3 = info.hand
				local tugging = self.tugging == true
				local target = if tugging
					then foot + rVec * (2.15 + sin(t * 7.5) * 0.25) - lVec * (0.35 + abs(sin(t * 5.2)) * 0.32)
					else info.at or foot + rVec * 1.85 + lVec * 0.35
				local here = self.root.Position
				local via: { Vector3 }? = self.via
				if via and via[1] then
					target = via[1]
					if ((target - here) * v3(1, 0, 1)).Magnitude < 0.4 then
						table.remove(via, 1)
					end
				end
				local flat = v3(target.X - here.X, 0, target.Z - here.Z)
				local dist = flat.Magnitude
				local stepSpeed = if dist > 0.15 then clamp(dist * 7.5, 4, 22) else 0
				local move = min(dist, stepSpeed * dt)
				local nextPos = if dist > 0.05 then here + (flat / dist) * move else here
				local groundY = here.Y + (foot.Y - here.Y) * min(1, dt * 14)
				local faceDir = if dist > 0.45 and not tugging then flat / dist else lVec
				local wantYaw = math.atan2(-faceDir.X, -faceDir.Z)
				local curYaw = T.yawOf(self.root)
				local newYaw = curYaw + T.wrap(wantYaw - curYaw) * min(1, dt * 11)
				self.root = cf(nextPos.X, groundY, nextPos.Z) * ang(0, newYaw, 0)
				if move > 0.004 or tugging then
					local stride = (rig.stride or 1) * 0.9
					self.phase += (if tugging then max(move, dt * 5.5) else move) / stride * pi
					self.fast = max(stepSpeed, if tugging then 7 else 0)
					self.pace += (1 - self.pace) * min(1, dt * 14)
				end
				local up, legs, back = Beside.swing(info.swing or 0)
				if up > 0 then
					self.flung, self.air = true, up
					self.pace -= self.pace * min(1, dt * 14)
					P.legL, P.legR = legs * 1.1, legs * 0.95
					P.bow += back
					P.joy = true
				elseif self.flung then
					self.flung, self.air = false, 0
				end
				-- a paw goes up towards the hand that holds it: the left one, when its leader walks on the left
				local function reaches(paw: number, hand: Vector3): Vector3
					local localHand = self.root:PointToObjectSpace(hand) - v3(0, rig.hip + self.air, 0)
					local from = v3(paw * sh.X, sh.Y, sh.Z)
					local reach = arm * 1.25
					local delta = localHand - from
					return from
						+ (
							if delta.Magnitude > 1e-3
								then delta.Unit * min(delta.Magnitude, reach)
								else v3(paw * 0.3, 0.5, -0.3)
						)
				end
				if info.mirror then
					P.R = reaches(1, handPos)
				else
					P.L = reaches(-1, handPos)
				end
				if info.other then
					if info.mirror then
						P.L = reaches(-1, info.other)
					else
						P.R = reaches(1, info.other)
					end
				end
				P.quick = 260
				if tugging then
					-- Wriggling and tugging back against the hand
					P.bow += 0.28 + sin(t * 9) * 0.06
					P.roll += sin(t * 11) * 0.16
					P.tilt += cos(t * 10) * 0.1
					P.frown, P.browUp = 0.9, 1
					P.mouth, P.open = if sin(t * 6) > 0 then "shout" else "o", 0.7
					P.R = v3(sh.X + 0.32, sh.Y + 0.12 + sin(t * 13) * 0.16, -0.25)
					P.gazeCam = true
				else
					P.gazeCam = true
					P.mouth = "smile"
					if self.groggy then
						DROWSY(self, P, t, sh, false)
					end
				end
			end
		elseif holder ~= nil and (self.lying or ice > 0.3) then
			LYING(self, P, t, dt, sh, ice)
		elseif holder ~= nil then
			-- held up in somebody's arms: hangs and kicks
			local at: CFrame = (holder :: any)()
			self.root = at * cf(0, -(rig.hip + sh.Y * 0.8), 0)
			P.legL, P.legR = sin(t * 9) * 0.5 + 0.2, sin(t * 9 + 2) * 0.5 + 0.2
			P.L, P.R =
				v3(-sh.X - 0.3, sh.Y + 0.1 + sin(t * 9) * 0.14, -0.3),
				v3(sh.X + 0.3, sh.Y + 0.1 - sin(t * 9) * 0.14, -0.3)
			P.tilt += sin(t * 4.5) * 0.08
			if self.hugged then
				-- arms round the neck, cheek to cheek
				P.L, P.R = v3(-0.42, sh.Y + 0.42, -0.72), v3(0.42, sh.Y + 0.42, -0.72)
				P.joy, P.mouth, P.browUp = true, "smile", 0.5
				P.roll += 0.28
				P.yawBias = 0
				P.gazeYaw, P.gazePitch = 0, 0.1
			end
		end
		if self.hugging then
			HUG(self, P, dt, sh)
		end
		if self.holding then
			HOLDING(self, P, t, dt)
		end
		local extra: any = self.info.extra
		if extra ~= nil then
			(extra :: any)(self, P, dt, eye)
		end
		local hold: any = self.info.hold
		if hold ~= nil then
			(hold :: any)(self, P)
		end
		local force: any = self.force -- only the audit: holds a face still for a picture
		if force ~= nil then
			(force :: any)(P)
		end

		-- ------------------------------------------------ where it looks
		local high = (if seated then BusPlan.SEAT_Y + (rig.sitUp or 0.16) else rig.hip)
			+ rig.neck.Y
			+ (rig.face or 0.55)
		local yaw, pitch = 0, 0
		-- in a row everybody faces forward: who wants something turns to whoever can bring it, with the shoulders too
		local asks = seated and wish ~= nil and wish ~= "fight" and wish ~= "asleep"
		local g = self.gaze
		local spot: Vector3? = P.gazeAt
		if P.gazeYaw then
			yaw, pitch = P.gazeYaw, P.gazePitch or 0
		else
			if asks and (P.gazeCam or not spot) then
				spot = nearest(self, eye)
			elseif P.gazeCam or (not spot and g and g.cam) then
				spot = eye.Position
			elseif not spot and g then
				spot = if g.who then (if g.who.gone then nil else g.who:head().Position + v3(0, 0.5, 0)) else g.at
			end
			if spot then
				local d = self.root:PointToObjectSpace(spot) - v3(0, high, 0)
				yaw = math.atan2(-d.X, -d.Z)
				pitch = clamp(math.atan2(d.Y, math.sqrt(d.X * d.X + d.Z * d.Z)), -0.6, 0.6)
				if asks and abs(yaw) > 2.4 then -- behind the backs: over the shoulder on the side of the aisle
					yaw = 1.35 * math.sign(self.root:VectorToObjectSpace(v3(self.root.X, 0, 0)).X)
				elseif not asks and abs(yaw) > 1.9 then -- behind it
					yaw, pitch = 0, 0
				end
			elseif g and g.yaw then
				yaw, pitch = g.yaw, g.pitch
			end
		end
		if P.still then
			yaw, pitch = 0, 0
		end
		yaw = clamp(yaw, -1.35, 1.35)
		if seated and abs(self.root.X) > BusPlan.BENCH.X and self.root.LookVector.Z < -0.9 and not self.atPane then
			-- at the window of a row: out of it with a glance, never with the whole kid to the wall
			local wall = -math.sign(self.root.X)
			yaw = wall * min(wall * yaw, 0.6)
		end
		self.atPane = nil
		local turn = P.turn + yaw * (if P.still then 0 elseif asks then 0.42 else 0.24)
		local headYaw = clamp(yaw - self.twist.x, -1.15, 1.15) * 0.85 + P.yaw + P.yawBias
		local headPitch = pitch * 0.72 + P.pitch
		-- the eyes are there first, the head follows
		if t > self.nextDart then
			self.nextDart = t + self.rng:NextNumber(0.5, 1.7)
			self.dart = v3(self.rng:NextNumber(-1, 1), self.rng:NextNumber(-0.6, 0.6), 0) * 0.012
		end
		local e = rig.eyes
		-- the colour never leaves the white by more than a sliver
		local free = min(e.size.X, e.size.Y) / 2 * e.iris
		local room = max(0.014, e.size.X / 2 * 1.1 - free)
		local up = max(0.01, e.size.Y / 2 * 1.08 - free * (if e.one then 1 else 1.16))
		local wantX = clamp((yaw - self.twist.x - self.yaw.x) * -0.2 + self.dart.X, -room, room)
		local wantY = clamp((pitch - self.pitch.x) * 0.14 + self.dart.Y, -up, up)
		self.eyeX += (wantX - self.eyeX) * min(1, dt * 26)
		self.eyeY += (wantY - self.eyeY) * min(1, dt * 26)

		-- ------------------------------------------------ springs
		local q: number = P.quick
		if P.jolt then
			self.rise.v += 4
		end
		local soft = q > 250
		push(self.yaw, headYaw, 90, 14, dt)
		push(self.pitch, headPitch, if soft then 260 else 85, if soft then 24 else 13, dt)
		push(self.roll, P.roll, if soft then 700 else 60, if soft then 36 else 10, dt)
		push(self.tilt, P.tilt, if soft then 700 else 60, if soft then 36 else 9, dt)
		push(self.bow, P.bow, 90, 11, dt)
		push(self.twist, turn, 60, 12, dt)
		push(self.rise, P.rise - P.down, if pace > 0.3 then 900 else 170, if pace > 0.3 then 50 else 14, dt)
		push(self.brow, P.browUp, 160, 18, dt)
		push(self.frown, P.frown, 160, 18, dt)
		self.lung = (self.lung or t) + dt * (if P.breath > 1 then 1.55 else 2.5)
		local lung = sin(self.lung) * P.breath
		if P.joy and not self.lit.joy then
			-- one eye laughs with its lid
			P.shut = max(P.shut, 0.3)
		end
		self.sideX = (self.sideX or 0) + (P.side - (self.sideX or 0)) * min(1, dt * (if soft then 40 else 8))

		-- blinking
		if t > self.nextBlink then
			self.blink = 0.17
			self.nextBlink = t + (if self.rng:NextNumber() < 0.22 then 0.22 else self.rng:NextNumber(1.8, 5))
		end
		local shut: number = P.shut + max(0, -self.pitch.x * 0.12)
		if self.blink > 0 then
			-- down in 0.05 s, shut for 0.05, up in 0.07: there is always a lid where the eye was
			self.blink -= dt
			local b = 0.17 - self.blink
			self.shut = max(clamp(shut, -0.15, 1), min(1, clamp(b / 0.05, 0, 1), clamp((0.17 - b) / 0.07, 0, 1)))
		end
		self.shut += (clamp(shut, -0.15, 1) - self.shut) * min(1, dt * (if self.blink > 0 then 0 else 16))
		if self.holdShut then
			self.shut = self.holdShut
		end
		if self.fresh then
			for _, k in { "yaw", "pitch", "roll", "tilt", "bow", "twist", "rise", "brow", "frown" } do
				self[k].v = 0
			end
			self.twist.x, self.tilt.x, self.bow.x, self.rise.x = turn, P.tilt, P.bow, P.rise - P.down
			self.pitch.x, self.roll.x, self.yaw.x = headPitch, P.roll, headYaw
			self.handL.p, self.handR.p, self.handL.v, self.handR.v = P.L, P.R, Vector3.zero, Vector3.zero
			self.kickL.x, self.kickR.x = P.legL, P.legR
			for _, w in self.swings do
				w.last = nil
			end
		end

		-- ------------------------------------------------ joints
		local lift = rig.hip + (BusPlan.SEAT_Y + (rig.sitUp or 0.16) - rig.hip) * s + self.air
		local base: CFrame = self.root * cf(self.sideX, lift, 0)
		self.pivot = self.root * cf(0, self.air + BusPlan.SEAT_Y * s, 0)
		local hips = base * cf(0, max(0, self.rise.x), 0) * ang(0, self.twist.x * 0.7, 0)
		local body = base
			* cf(0, self.rise.x + lung * 0.012, 0)
			* ang(0, self.twist.x, 0)
			* ang(0, 0, self.tilt.x)
			* ang(self.bow.x, 0, 0)
		J.hips, J.body, J.shell = hips, body, body
		local neck: Vector3 = rig.neck
		local before: any = self.info.before
		if before ~= nil then
			neck += (before :: any)(self) -- the tortoise draws it in
		end
		local head = body
			* cf(neck + v3(0, lung * 0.01, 0))
			* CFrame.fromEulerAnglesYXZ(self.pitch.x - self.bow.x * 0.55, self.yaw.x, self.roll.x - self.tilt.x * 0.45)
		local headAt: any = self.info.headAt
		if headAt ~= nil then
			head = (headAt :: any)(self, head, dt) -- the heron keeps it still
		end
		J.head = head
		J.eyes = head * cf(0, e.y, e.z)
		J.iris = J.eyes * cf(self.eyeX, self.eyeY, 0)
		-- the inner corner of a lid is a little up, that makes them look dear; only when they are cross it goes down
		local mad = self.frown.x
		local slant = (-0.2 + (if mad > 0 then mad * 0.62 else mad * 0.16)) * (0.3 + 0.7 * min(1, self.shut * 3))
		local shutter = ang(Shape.SHUT * self.shut, 0, 0)
		if e.one then
			J.lidM = J.eyes * Shape.hinge(e, 0, 0) * shutter
		else
			J.lidL = J.eyes * Shape.hinge(e, -1, slant) * shutter
			J.lidR = J.eyes * Shape.hinge(e, 1, slant) * shutter
		end
		local joy: any, nap: any = self.lit.joy, self.lit.nap
		-- wide open there is no lid at all: a lid resting on the eye makes everybody look bored or cross
		local how = if P.joy and joy then 1 elseif self.shut > 0.92 and nap then 2 elseif self.shut > 0.05 then 3 else 0
		if how ~= self.closed then
			self.closed = how
			self:show(joy, how == 1)
			self:show(nap, how == 2)
			for _, p in self.open3 do
				self:show(p, if p.lid then how == 3 else how == 0 or how == 3)
			end
		end
		J.mouth = head * cf(rig.mouth) * ang(rig.mouthTip or 0, 0, 0)
		if rig.jaw then
			local open = if P.mouth == "yawn" or P.mouth == "shout" then max(0.7, P.open) else P.open
			self.open += (open - self.open) * min(1, dt * 18)
			J.jaw = head * (rig.jaw :: CFrame) * ang(-self.open * (rig.gape or 0.44), 0, 0)
		end
		self:face(P.mouth)
		if rig.brow then
			local b: Vector3 = rig.brow
			for i = -1, 1, 2 do
				J[if i < 0 then "browL" else "browR"] = head
					* cf(i * b.X, b.Y + self.brow.x * 0.075, b.Z)
					* ang(0, -i * e.turn, 0)
					* ang(0, 0, i * (self.frown.x * 0.5 - 0.14))
			end
		end
		J.snout = head
		if rig.cap then
			J.cap = head * (rig.cap :: CFrame)
			J.frost = J.cap
		end
		if rig.bag then
			J.bag = self.bagAt or body * (rig.bag :: CFrame) * ang(-self.rise.v * 0.02, 0, 0)
			self.bagAt = nil -- whoever wants it elsewhere says so with every picture
		end

		-- arms
		chase(self.handL, P.L, q, 2 * math.sqrt(q) * 0.75, dt)
		chase(self.handR, P.R, q, 2 * math.sqrt(q) * 0.75, dt)
		local front, right, down = body.LookVector, body.RightVector, -body.UpVector
		for i = -1, 1, 2 do
			local n = if i < 0 then "L" else "R"
			local from = body * v3(i * sh.X, sh.Y, sh.Z)
			local hand = body * (if i < 0 then self.handL else self.handR).p
			if rig.foreLong then
				local pole = right * i * 0.8 + down * 0.7 - front * 0.4
				if i > 0 and P.poleR then
					pole = body:VectorToWorldSpace(P.poleR)
				end
				local trunk: any = self.trunk
				if trunk and rig.soft then
					-- a kid: round in front, short in the arm. Thumbs up when a paw lies on the belly
					local s0, e0, p0 = armOf(self, trunk, i, pole, body)
					front = (front - down * 0.9).Unit
					local a, b = limb(body * s0, body * e0, front), limb(body * e0, body * p0, front)
					if rig.wingArm then
						local flat = ang(0, i * 1.25, 0)
						a, b = a * flat, b * flat
					end
					J["arm" .. n], J["fore" .. n] = a, b
				elseif trunk then
					local s0, e0, p0 = armOf(self, trunk, i, pole, body)
					J["arm" .. n], J["fore" .. n] = limb(body * s0, body * e0, front), limb(body * e0, body * p0, front)
				else
					J["arm" .. n], J["fore" .. n] = bones(from, hand, rig.arm, rig.foreLong, pole, front)
				end
			else
				-- a short arm: the shoulder comes along when it reaches
				local d = hand - from
				local m = d.Magnitude
				if m > rig.arm then
					from += d / m * min(m - rig.arm, 0.2)
				end
				local a = limb(from, hand, front)
				J["arm" .. n] = if rig.wingArm then a * ang(0, i * 1.25, 0) else a
			end
		end

		-- legs
		push(self.kickL, P.legL, 240, 20, dt)
		push(self.kickR, P.legR, 240, 20, dt)
		local leg = rig.leg
		for i = -1, 1, 2 do
			local n = if i < 0 then "L" else "R"
			local kick: number = (if i < 0 then self.kickL else self.kickR).x
			local apart = (if seated then 0.16 else 0.04) * (1 - P.together)
			if leg.shin then
				-- grown-ups have knees
				local from = hips * v3(i * leg.x, 0, 0)
				local foot = from:Lerp(from, 1)
					+ hips.LookVector * sin(kick) * leg.long * 0.9
					- v3(0, leg.long + leg.shin, 0)
				if s > 0 then
					foot = foot:Lerp(from + hips.LookVector * leg.long * 0.95 - v3(0, leg.shin * 0.95, 0), s)
				elseif pace > 0.05 then
					foot += v3(0, max(0, cos(p1 + (if i < 0 then 0 else pi))) * (rig.lift or 0.35) * pace, 0)
				end
				local knee = hips.LookVector * (if rig.bird then -1 else 1) + v3(0, 0.2, 0) -- a bird bends them backwards
				local a, b = bones(from, foot, leg.long, leg.shin, knee, hips.LookVector)
				J["leg" .. n], J["shin" .. n] = a, b
			else
				J["leg" .. n] = hips
					* cf(i * leg.x, 0, (leg.z or 0) - (rig.sitOut or 0.3) * s) -- a round tummy: seated, the feet begin in front of it
					* ang(kick, 0, 0)
					* ang(0, -i * apart, i * apart * 0.6)
			end
		end

		self:dangle(P, dt, lung)

		if card and side then
			local k = ease(self.cardK)
			J.card = body
				* cf(side * (0.7 + 0.84 * k), sh.Y - 0.5 + 1.12 * k + 0.03 * sin(t * 2.2 + self.n), -0.62)
				* ang(0.1, side * 0.12, 0)
		elseif card then
			J.card = body
				* (
					rig.cardAt
					or (cf(0, sh.Y - 0.27 + (self.cardUp or 0) + 0.05 * sin(t * 2.2 + self.n), -0.86) * ang(0.2, 0, 0))
				)
		end
		if self.radio then
			Walkie.place(self)
		end
		local after: any = self.info.after
		if after ~= nil then
			(after :: any)(self)
		end
		if mugAt then
			J.mug = mugAt
		end
		if P.bubble and rig.nose then
			self:snot(P.bubble)
		elseif self.snotPart then
			self.snotPart:Destroy()
			self.snotPart = nil
			if wish == nil then
				Puff.drops(head * (rig.nose or Vector3.zero), Color3.fromHex("DDF0FF"), 4, 2, 0.05)
			end
		end
	end

	local function tucked(self: any, name: string, at: Vector3): number
		for _, p in self.pieces do
			if p.joint == name then
				return Fit.tail(at, p.off.Position, p.base)
			end
		end
		return 0
	end
	-- what hangs from a joint and lags behind it: ears, wings, feelers, tail
	function Folk.dangle(self: any, P: any, dt: number, lung: number)
		local J = self.J
		local t: number = self.t
		for name, w in self.swings do
			local d = w.d
			local at: CFrame = J[d.parent] * d.at
			local p = at.Position
			local ax, az = 0, 0
			if w.last and dt > 0 then
				local speed = (p - w.last) / dt
				local acc = at:VectorToObjectSpace(speed - w.speed) / max(dt, 0.004)
				w.speed = speed
				local g = (d.gain or 1) * 0.014
				local down = if d.hang then -1 else 1
				ax = clamp(-acc.Z * down + acc.Y * 0.6, -45, 45) * g
				az = clamp(acc.X * down, -45, 45) * g
			end
			w.last = p
			local rx, rz = 0, 0
			local side = d.side or 0
			if d.wing then
				-- wings: folded like a coat, beating when it flies, around the body when it is afraid
				local beat = if P.flap > 0.02 then sin(t * (24 + 8 * P.flap)) * 0.55 * min(1, P.flap) else 0
				local open = 0.05 * lung + 0.5 * min(1, P.flap)
				local ry = side * (open + beat - 0.95 * P.wrap)
				J[name] = at * ang(0, ry, 0) * ang(-0.12 * P.wrap, 0, side * 0.1 * P.wrap)
				continue
			elseif d.spikes then
				-- bristles: comes forward and stands up
				self.quill = (self.quill or 0) + (P.bristle - (self.quill or 0)) * min(1, dt * 14)
				local k: number = self.quill
				J[name] = at * cf(0, 0.05 * k, 0.03 * k) * ang(0.05 * k + sin(t * 40) * 0.012 * k, 0, 0)
				continue
			elseif d.wag then
				rz = sin(t * (if self.pace > 0.2 then 16 else 9))
					* d.wag
					* (if self.happy > 0.5 then max(self.pace, P.flap, 0.12) else 0)
				local tuck = 0
				if self.s > 0.01 and not self.rig.tall then
					w.tuck = w.tuck or tucked(self, name, d.at.Position)
					tuck = w.tuck * self.s
				end
				-- away from the arm of the bench it may wag less
				J[name] = at * ang(ax * 0.3, tuck + rz * (1 - 0.8 * self.s), 0)
				continue
			elseif d.droop then
				local sag = d.droop * P.droop
				rx = sag * 0.35
				rz = -side * sag + side * (d.lift or 0) * (P.earUp or 0)
				-- an ear twitches by itself
				if (t * 0.31 + self.n * 0.17 + side * 0.2) % 1 < 0.03 then
					rz += side * 0.35
				end
			end
			local n = math.ceil(dt / 0.017)
			local h = dt / max(n, 1)
			for _ = 1, n do
				w.vx += ((rx + ax - w.x) * d.stiff - w.vx * d.damp) * h
				w.vz += ((rz + az - w.z) * d.stiff - w.vz * d.damp) * h
				w.x = clamp(w.x + w.vx * h, -1.5, 1.5)
				w.z = clamp(w.z + w.vz * h, -2, 2)
			end
			J[name] = at * ang(w.x, 0, w.z)
		end
	end

	-- the bubble at the nose of a sleeper: grows, shrinks, never quite bursts
	function Folk.snot(self: any, k: number)
		local part: Part? = self.snotPart
		if not part then
			local p = Instance.new("Part")
			p.Shape = Enum.PartType.Ball
			p.Anchored, p.CanCollide, p.CanTouch, p.CanQuery, p.CastShadow = true, false, false, false, false
			Surface.put(p, "glass")
			p.Color = Color3.fromHex("CFE9FF")
			p.Transparency, p.Reflectance = 0.45, 0.12
			p.Parent = self.model
			self.snotPart = p
			part = p
		end
		local size = 0.1 + 0.24 * ease(k)
		local q = part :: Part
		q.Size = Vector3.one * size
		q.CFrame = self.J.head * cf(self.rig.nose + v3(0.05, -size * 0.35, -size * 0.35))
	end

	local function rig_mouth(self: any): Vector3
		local rig = self.rig
		if rig.capBall then
			return v3(0, rig.shoulder.Y + 0.14, -0.88) -- as high as the glass bowl lets a mug go
		end
		return rig.neck + v3(0, rig.mouth.Y - 0.17, rig.mouth.Z - 0.2)
	end

	-- what it does with the blanket and the cocoa. Gives back where the mug is
	function Folk.care(self: any, P: any, dt: number, sh: Vector3): CFrame?
		local J = self.J
		local t: number = self.t
		local since: number = self.since
		local body: CFrame = J.body or self.root
		if self.item == "blanket" then
			local k = ease(since / 0.45)
			if self.honest then
				-- drops over the shoulders; it pulls it close, sighs and snuggles
				local drop = (1 - k) * 1.1
				local bounce = exp(-max(0, since - 0.45) * 6) * sin(max(0, since - 0.45) * 22) * 0.05
				J.blanket = body * cf(0, drop + bounce, 0)
				P.L, P.R = v3(-0.14, sh.Y - 0.2, -0.6), v3(0.14, sh.Y - 0.24, -0.62)
				P.down += 0.05 * k
				if since < 2.6 then
					P.roll += sin(since * 9) * 0.1 * hill(since / 2.6, 0.3)
					P.shut, P.browUp, P.mouth = 1, 0.4, "smile"
					P.pitch += 0.1
					if since > 0.6 then
						P.joy = true
					end
				else
					P.shut = max(P.shut, 0.04)
				end
				if since - dt < 0.6 and since >= 0.6 then
					self.sq.v -= 2.5
					self:say("ahh")
				end
			else
				-- it will not lie down on this one: floats stiffly above the cap like a small tent
				local high = 2.15 + 0.16 * sin(t * 2.6)
				J.blanket = body.Rotation * ang(0.14 * sin(t * 1.8), t * 0.55, 0.12 * sin(t * 2.2))
					+ body.Position
					+ v3(0, (1 - k) * 0.5 + high, 0)
				self:innocent(P)
			end
			return nil
		end
		if self.item == "candy" then
			J.blanket = body
			local mouth = rig_mouth(self)
			if self.honest then
				-- honest kid holds the sweet up, takes a polite happy nibble, and giggles
				local lift = hill(clamp(since / 1.8, 0, 1), 0.28)
				local rest = v3(0.22, sh.Y - 0.14, -0.78)
				local at = rest:Lerp(mouth + v3(0.06, -0.08, -0.1), lift)
				P.R = at + v3(0.14, -0.02, 0.08)
				P.pitch += 0.14 * lift
				P.roll += sin(since * 8) * 0.07 * lift
				P.browUp, P.mouth = 0.45, "smile"
				if since > 0.65 then
					P.joy = true
					P.shut = max(P.shut, 0.55 * lift)
				end
				if since < 1.8 then
					J.candy = body * cf(at) * ang(0.2, 0.4, sin(since * 6) * 0.12)
				elseif since - dt < 1.8 then
					self:drop("candy")
					self:start("giggle")
					self.item = nil
				end
			else
				-- fake kid greedily shoves the whole candy (wrapper and all) into a wide-open mouth, gulps, then stares innocently
				if since < 0.55 then
					local grab = ease(since / 0.42)
					local at = v3(0, sh.Y - 0.12, -0.82):Lerp(mouth + v3(0, -0.04, -0.04), grab)
					P.L = at + v3(-0.18, -0.02, 0.08)
					P.R = at + v3(0.18, -0.02, 0.08)
					P.pitch += 0.34 * grab
					P.browUp, P.mouth, P.open = 1, "o", 0.95
					P.shut = 0
					J.candy = body * cf(at) * ang(0.15, sin(since * 26) * 0.2, 0)
				else
					if since - dt < 0.55 then
						self:drop("candy")
						self.sq.v -= 7.5
						local headAt = self:head().Position
						Puff.bits(headAt, { Color3.fromHex("E05E49"), Color3.fromHex("FFF3DC") }, 6, 4)
						T.noise("splat", headAt, 0.35)
					end
					if since < 1.05 then
						local gulp = hill((since - 0.55) / 0.5, 0.3)
						P.pitch -= 0.24 * gulp
						P.mouth, P.shut = "small", 0.8 * gulp
					else
						self:innocent(P)
					end
					if since >= 2.8 then
						self.item = nil
					end
				end
			end
			return nil
		end
		if self.item == "water" then
			-- only a fake has this: the water stands in the air over its cap instead of running into the bowl
			local k = ease(since / 1.1)
			J.cocoa = body.Rotation * ang(0.3 * sin(t * 1.9) * k, t * 1.3 * k, 0.25 * sin(t * 2.6) * k)
				+ body.Position
				+ v3(0.08 * sin(t * 2.3), 2.55 + 0.45 * k + 0.12 * sin(t * 2.9), 0)
			self:innocent(P)
			return nil
		end
		-- cocoa
		local mouth = rig_mouth(self)
		if self.honest then
			local sip = 0
			for i = 0, 1 do
				local u = (since - 0.7 - i * 1.7) / 1.3
				if u > 0 and u < 1 then
					sip = hill(u, 0.3)
				end
				local at = 1.05 + i * 1.7
				if since - dt < at and since >= at then
					self:say("sip")
				end
			end
			local rest = v3(0, sh.Y - 0.12, -0.8)
			local at = rest:Lerp(mouth, sip)
			P.L, P.R = at + v3(-0.2, 0, 0.1), at + v3(0.2, 0, 0.1)
			P.pitch += 0.24 * sip
			P.shut = max(P.shut, sip)
			P.gazeYaw, P.gazePitch = 0, if since < 0.7 then -0.4 else -0.05
			P.mouth = if sip > 0.2 then "o" else "smile"
			if since > 4.1 then
				P.browUp = 0.5
				if since - dt <= 4.1 then
					self.beard = if self.rig.capBall then 0 else 25
					self:say("ahh")
					self:start("giggle")
				end
			end
			if since - dt < 5.6 and since >= 5.6 then
				self:drop("mug")
				self:drop("cocoa")
				self.item = nil
			end
			local m = body * cf(at) * ang(0.95 * sip, 0, 0)
			J.cocoa = m
			return m
		end
		-- the cocoa has left the mug and stands in the air above it
		local at = v3(0, sh.Y - 0.12, -0.8)
		P.L, P.R = at + v3(-0.2, 0, 0.1), at + v3(0.2, 0, 0.1)
		local m = body * cf(at)
		local k = ease((since - 0.5) / 1.1)
		J.cocoa = m
			* cf(0.08 * sin(t * 2.3) * k, k * (2.0 + 0.12 * sin(t * 2.9)), -0.1 * k)
			* ang(0.3 * sin(t * 1.9) * k, t * 1.3 * k, 0.25 * sin(t * 2.6) * k)
		self:innocent(P)
		if since < 1.8 and since > 0.5 then
			P.gazeYaw, P.gazePitch = 0, 0.35
			P.browUp, P.mouth, P.open = 1, "o", 0.4
		end
		return m
	end

	-- "I am a perfectly normal hare": looks up at it, looks at you, smiles much too long
	function Folk.innocent(self: any, P: any)
		local u = (self.t + self.n) % 3.4
		P.browUp, P.frown = 0.9, -0.2
		P.shut = 0
		if u < 1 then
			P.gazeYaw, P.gazePitch = 0, 0.55
			P.mouth = "small"
		elseif u < 2.6 then
			P.gazeCam = true
			P.mouth = "smile"
		else
			P.gazeYaw, P.gazePitch = 0.9, 0.2
			P.mouth, P.open = "o", 0.3
		end
		P.roll += 0.06 * sin(self.t * 3)
	end
end
