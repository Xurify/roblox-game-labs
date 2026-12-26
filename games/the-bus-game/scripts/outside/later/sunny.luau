--!nocheck
-- the quiet trip from the driver's seat and from the side of the road: houses and lamp posts of the hill, the puddles, a splash
return function(e)
	local v3, cf, ang = e.v3, e.cf, e.R.CFrame.Angles
	local c = e.R.Color3.fromRGB
	local Mesh = e.client("Kit/Mesh")
	local Homes = e.client("Road/Kit/Homes")
	local Sun = e.client("Later/Sun")
	local function put(b, at, mat, k)
		local p = b:build({ smooth = 40 })
		-- build centres a mesh: Offset leads back to where it was drawn
		p.CFrame, p.Parent = at * cf(p:GetAttribute("Offset") or v3()), e.WORLD
		p.Material = mat
		p.Transparency = k or 0
		return p
	end
	-- the street, the kerbs and the grass, as flat as here
	local ground = Mesh.new()
	ground:box(v3(26.4, 0.4, 420), 0.05, cf(0, -1.86, -150), c(168, 146, 140))
	for _, s in { -1, 1 } do
		ground:box(v3(1, 0.9, 420), 0.15, cf(s * 13.6, -1.85, -150), c(206, 188, 170))
		ground:box(v3(6, 0.5, 420), 0.05, cf(s * 17, -1.71, -150), c(196, 176, 158))
		ground:box(v3(160, 0.5, 420), 0.05, cf(s * 100, -1.75, -150), c(136, 160, 92))
	end
	put(ground, cf())
	for i, o in Homes.PLANS do
		for n = 0, 1 do
			local z = -26 - (i - 1) * 25 - n * #Homes.PLANS * 25
			if z > -230 then
				local b, g = Homes.house(o)
				local at = cf(28 + o.d / 2, -1.5, z) * ang(0, math.pi / 2, 0)
				put(b, at)
				put(g, at)
			end
		end
	end
	for i = 0, 5 do
		local b = Homes.lampPost()
		put(b, cf(-15.6, -1.5, -18 - i * 34))
	end
	local sun = Sun.new({ kit = { parent = e.WORLD, sound = function() end }, laugh = function() end, road = nil })
	for i, q in { { 0.4, 34 }, { -0.5, 78 }, { 0.6, 124 }, { -0.4, 170 } } do
		local m = sun:model(i)
		for _, p in e.kit.parts do
			if p.Parent == m then
				p.CFrame = cf(q[1] * 3.5, 0, -q[2]) * p.CFrame
				p.Parent = e.WORLD
			end
		end
	end
	local day = { sky = { "#5c9cda", "#9ecce9", "#e6f0ec" }, day = true }
	e.shot("sunny-wheel", v3(-5.2, 6, -17.1), v3(-1.4, 4.4, -40), 72, day)
	-- in the middle of a splash: where the drops are after a third of a second, by the numbers of Later/Sun
	local rng = { s = 7 }
	function rng:next(a, b)
		self.s = (self.s * 16807 + 11) % 2147483647
		return a + (b - a) * self.s / 2147483647
	end
	local under = sun:model(1)
	for _, p in e.kit.parts do
		if p.Parent == under then
			p.CFrame = cf(0, 0, -13) * p.CFrame
			p.Parent = e.WORLD
		end
	end
	for side = -1, 1, 2 do
		sun:wing(side)(1, -9)
		sun:wing(side)(0.7, 15)
		for n = 1, 12 do
			local t = rng:next(0.05, 0.3)
			local way = (v3(side * 0.8, 1.1, 0.1).Unit + v3(rng:next(-1, 1), rng:next(-1, 1), rng:next(-1, 1)) * 0.35).Unit
			local at = v3(side * 11.4 + rng:next(-0.7, 0.7), 0.5 + rng:next(-0.5, 0.5), -7 + rng:next(-1.7, 1.7))
			at += way * rng:next(7, 17) * t + v3(0, -19 * t * t, 32 * t)
			local size = rng:next(0.18, 0.5)
			local b = Mesh.new()
			b:blob(v3(size, size, size), 2, cf(), ({ c(214, 234, 244), c(240, 248, 250), c(172, 208, 230) })[n % 3 + 1])
			put(b, cf(at)).Transparency = 0.1
		end
	end
	e.shot("sunny-splash", v3(24, 6, -34), v3(6, 2.2, -3), 46, day)
	e.shot("sunny-window", v3(3.4, 5.4, 2), v3(14, 1.6, -9), 66, day)
end
