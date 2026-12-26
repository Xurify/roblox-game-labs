--!nocheck
-- One place says what a thing is made of: every name has an answer in every version, and nobody goes past it.
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local Surfaces = require("../src/shared/Sim/Surfaces")

-- the stand-ins of the game are built only when a real part is missing, and the steps listen to what the engine calls the floor
local FREE =
	{ ["src/client/Plain/"] = true, ["src/client/Sounds/Night.luau"] = true, ["src/client/Kit/Surface.luau"] = true }
local function files(dir, fn)
	for _, name in fs.readDir(dir) do
		local path = dir .. "/" .. name
		if FREE[path] or FREE[path .. "/"] then
			continue
		elseif fs.isDir(path) then
			files(path, fn)
		elseif string.match(name, "%.luau$") then
			fn(path, fs.readFile(path))
		end
	end
end

-- the real Kit/Surface. o: { refuse = the engine gives no picture, coarse = none that is larger than 16, never = it never answers, attributes = of ReplicatedStorage }
local function engine(o)
	local w = { now = 0, warned = {}, images = {}, sleeping = {}, skins = 0, changed = {}, kept = {} }
	local attributes = o.attributes or {}
	local function part(class)
		local p = { Material = nil, at = {}, kids = {} }
		function p:IsA(c)
			return c == class or c == "BasePart"
		end
		function p:SetAttribute(k, v)
			self.at[k] = v
		end
		function p:GetAttribute(k)
			return self.at[k]
		end
		function p:FindFirstChildOfClass(c)
			for kid in self.kids do
				if kid.ClassName == c then
					return kid
				end
			end
			return nil
		end
		return p
	end
	local function skin(maps)
		local s = { ClassName = "SurfaceAppearance", maps = maps }
		function s:IsA(c)
			return c == "SurfaceAppearance"
		end
		function s:Clone()
			local q = skin(self.maps)
			q.Name, q.AlphaMode = self.Name, self.AlphaMode
			return setmetatable({}, {
				__index = q,
				__newindex = function(t, k, v)
					if k == "Parent" then
						v.kids[t] = true
						q.on, q.Parent = v, v
					else
						q[k] = v
					end
				end,
			})
		end
		function s:Destroy()
			for kid in self.on.kids do
				self.on.kids[kid] = nil
			end
		end
		return s
	end
	local assets = {
		CreateEditableImage = function(_, spec)
			if o.refuse or (o.coarse and spec.Size.X > 16) then
				return nil
			end
			local image = { size = spec.Size }
			function image:WritePixelsBuffer(_, _, b)
				self.pixels = b
			end
			table.insert(w.images, image)
			return image
		end,
		CreateSurfaceAppearanceAsync = function(_, maps)
			if o.never then
				w.task.wait(60)
			end
			w.skins += 1
			return skin(maps)
		end,
	}
	local store = {
		Shared = { Sim = { Surfaces = Surfaces, SoftLight = require("../src/shared/Sim/SoftLight") } },
		GetAttribute = function(_, k)
			return attributes[k]
		end,
		SetAttribute = function(_, k, v)
			attributes[k] = v
		end,
		GetAttributeChangedSignal = function(_, k)
			return {
				Connect = function(_, fn)
					w.changed[k] = fn
				end,
			}
		end,
		GetDescendants = function()
			return {}
		end,
	}
	local function resume(co, ...)
		local ok, why = coroutine.resume(co, ...)
		assert(ok, why)
	end
	w.task = {
		wait = function(n)
			table.insert(w.sleeping, { at = w.now + (n or 0), co = coroutine.running() })
			coroutine.yield()
		end,
		spawn = function(f, ...)
			resume(coroutine.create(f), ...)
		end,
	}
	w.task.defer = w.task.spawn
	local world = {
		GetDescendants = function()
			return w.world or {}
		end,
	}
	w.Surface = luau.load(fs.readFile("src/client/Kit/Surface.luau"), {
		debugName = "Surface",
		environment = {
			game = {
				GetService = function(_, name)
					return if name == "AssetService"
						then assets
						elseif name == "ReplicatedStorage" then store
						else {
							IsStudio = function()
								return not o.live
							end,
						}
				end,
			},
			require = function(x)
				return x
			end,
			Color3 = R.Color3,
			Enum = R.Enum,
			Vector2 = R.Vector2,
			Content = {
				none = "none",
				fromObject = function(x)
					return x
				end,
			},
			workspace = world,
			script = {
				Parent = {
					Keep = {
						skin = function(s)
							w.kept[s.Name] = true
						end,
					},
				},
			},
			os = {
				clock = function()
					return w.now
				end,
			},
			task = w.task,
			warn = function(x)
				table.insert(w.warned, x)
			end,
		},
	})()
	function w.go(seconds)
		w.task.spawn(w.Surface.start)
		local till = w.now + seconds
		while w.now < till do
			w.now += 0.1
			local due = w.sleeping
			w.sleeping = {}
			for _, s in due do
				if s.at <= w.now then
					resume(s.co)
				else
					table.insert(w.sleeping, s)
				end
			end
		end
	end
	w.part, w.attributes = part, attributes
	return w
end
local function worn(p)
	return p:FindFirstChildOfClass("SurfaceAppearance")
end

return function(t)
	t.test("every kind of thing has an answer in every version", function()
		local n = 0
		for kind, answers in Surfaces.KINDS do
			for _, version in Surfaces.VERSIONS do
				local made = answers[version]
				t.ok(made, `{kind} has no answer in {version}`)
				t.ok(
					pcall(function()
						return R.Enum.Material[made.material]
					end),
					`{kind} in {version}: the engine has no material {made.material}`
				)
				t.ok(not made.skin or Surfaces.SKINS[made.skin], `{kind} in {version}: no skin {made.skin}`)
				n += 1
			end
		end
		t.ok(n >= 80, "hardly any kinds")
	end)

	t.test("what the owner did not like is never the default, nor what comes after it", function()
		t.ok(Surfaces.DEFAULT ~= "A" and Surfaces.FALLBACK ~= "A", "the plaster is back")
		t.eq(Surfaces.LIGHT, "soft", "the old light is back")
		for kind, answers in Surfaces.KINDS do
			t.ok(not answers[Surfaces.FALLBACK].skin, `{kind} needs a picture where there may be none`)
		end
		for _, kind in { "paint", "wood", "cloth", "wool", "leaf", "leather" } do
			for _, version in { "B", "C", "D" } do
				local m = Surfaces.of(kind, version).material
				t.ok(m ~= "Plaster" and m ~= "Fabric" and m ~= "Wood", `{kind} in {version} has a pattern: {m}`)
			end
		end
		t.eq(Surfaces.of("floorboards", "C").material, "WoodPlanks", "the floor lost its boards")
	end)

	t.test("no skin can lose its pictures: every one is kept from the start", function()
		local w = engine({})
		w.go(1)
		for name in Surfaces.SKINS do
			t.ok(w.kept[name], `{name} is not kept`)
		end
		local seen = 0
		for _, path in
			{
				"src/client/Kit/Surface.luau",
				"src/client/Road/Skins.luau",
				"src/client/Dangers/LanternFishBody.luau",
			}
		do
			local text = fs.readFile(path)
			t.ok(string.find(text, "CreateSurfaceAppearanceAsync", 1, true), `{path} makes no skin any more`)
			t.ok(string.find(text, "Keep.skin(", 1, true), `{path} does not keep its skin`)
		end
		files("src/client", function(path, text)
			if string.find(text, "CreateSurfaceAppearanceAsync", 1, true) then
				seen += 1
				t.ok(string.find(text, "Keep.skin(", 1, true), `{path} does not keep its skin`)
			end
		end)
		t.eq(seen, 2, "Road/Skins and the Lantern Fish")
	end)

	t.test("nobody outside Kit/Surface names a material with a pattern", function()
		local seen = 0
		files("src/client", function(path, text)
			for name in string.gmatch(text, "Material%.(%a+)") do
				seen += 1
				for _, no in
					{ "Plaster", "Fabric", "Wood", "WoodPlanks", "SmoothPlastic", "Leather", "Metal", "Cardboard" }
				do
					t.ok(name ~= no, `{path} names {no}`)
				end
			end
		end)
		t.ok(seen > 50, "the search finds nothing")
	end)

	t.test("nobody sets a material by hand: under a skin it would not show", function()
		local seen = 0
		files("src/client", function(path, text)
			seen += 1
			local line = string.match(text, "\n%s*([%w_.]+%.Material = [^\n]*)")
			t.ok(not line, `{path}: {line}`)
		end)
		t.ok(seen > 200, "the search finds nothing")
	end)

	t.test("every name that is asked for exists", function()
		local seen = 0
		files("src/client", function(path, text)
			for _, pattern in
				{
					'%f[%w]of = "(%a+)"',
					'Surface%.put%([^\n]-, "(%a+)"%)',
					'then "(glow)" else',
					'"glow" else "(%a+)"%)',
				}
			do
				for kind in string.gmatch(text, pattern) do
					seen += 1
					t.ok(Surfaces.KINDS[kind], `{path} asks for {kind}`)
				end
			end
		end)
		t.ok(seen > 150, "the search finds nothing")
	end)

	t.test("the skin lets the painted colours through: see-through, level, rough", function()
		local w = engine({})
		w.go(1)
		t.eq(#w.warned, 0, "it warned")
		local p = w.part("MeshPart")
		w.Surface.put(p, "paint")
		local skin = worn(p)
		t.ok(skin, "no skin")
		t.eq(skin.AlphaMode, R.Enum.AlphaMode.Overlay)
		local function pixel(image)
			return buffer.readu32(image.pixels, 4)
		end
		t.eq(pixel(skin.maps.ColorMap) // 0x1000000, 0, "the colour picture covers the paint")
		t.eq(pixel(skin.maps.NormalMap), 0xFFFF7F7F, "the relief is not level")
		t.eq(pixel(skin.maps.RoughnessMap), 0xFFFFFFFF, "not quite matte")
		local q = w.part("MeshPart")
		w.Surface.put(q, "wood")
		t.eq(worn(q).maps, skin.maps, "each part has pictures of its own")
		local large, all = 0, 0
		for _, image in w.images do
			large += if image.size.X > 16 then 1 else 0
			all += image.size.X * image.size.Y * 4
		end
		t.eq(large, 4, "large pictures: two drawings, each once see-through and once white")
		t.ok(all < 1.1e6, `{all} bytes of pictures`)
	end)

	t.test("a coat with a tartan wears it in every version, and never two skins", function()
		-- the darkest and the lightest place of the picture, as light from 0 to 1; a skin shows the coat where it is see-through
		local function range(image, see)
			local lo, hi = 1, 0
			for i = 0, image.size.X * image.size.Y - 1 do
				local x = buffer.readu32(image.pixels, i * 4)
				local k = if see then 1 - x // 0x1000000 / 255 else (x % 256) / 255
				lo, hi = math.min(lo, k), math.max(hi, k)
			end
			return lo, hi
		end
		for _, version in { "B", "C", "D" } do
			for _, kind in { "tartan", "striped" } do
				local w = engine({ attributes = { SurfaceVersion = version } })
				w.go(1)
				local p = w.part("MeshPart")
				w.Surface.put(p, kind)
				local skin = worn(p)
				t.eq(skin ~= nil, version == "C", `{kind} in {version}: a skin`)
				t.eq(p.TextureContent ~= nil, version ~= "C", `{kind} in {version}: a picture beside the skin`)
				local lo, hi = range(if skin then skin.maps.ColorMap else p.TextureContent, skin ~= nil)
				t.eq(hi, 1, `{kind} in {version}: no place keeps the colour of the coat`)
				t.ok(lo < 0.75, `{kind} in {version}: nothing is drawn`)
				if skin then
					t.eq(buffer.readu32(skin.maps.RoughnessMap.pixels, 0), 0xFFFFFFFF, "not matte")
				end
				-- the same shape may be plain on somebody else (Kit/Mesh copies it)
				w.Surface.put(p, "wool")
				t.eq(p.TextureContent, if version == "C" then nil else "none", "the drawing stays on wool")
			end
		end
	end)

	t.test("in the mirror a tartan is a picture, because the skin comes off there", function()
		local w = engine({})
		w.go(1)
		local p = w.part("MeshPart")
		w.Surface.put(p, "tartan")
		local skin = worn(p)
		skin.Parent = p
		w.Surface.bare({
			GetDescendants = function()
				return { skin }
			end,
			DescendantAdded = { Connect = function() end },
		})
		t.eq(worn(p), nil, "the skin is still on")
		t.ok(p.TextureContent, "the coat is plain")
	end)

	t.test("no memory for the drawings: only the coats are plain, everything keeps its skin", function()
		local w = engine({ coarse = true })
		w.go(1)
		t.ok(#w.warned > 0, "nobody hears of it")
		local wall, coat = w.part("MeshPart"), w.part("MeshPart")
		w.Surface.put(wall, "paint")
		w.Surface.put(coat, "tartan")
		t.ok(worn(wall), "the wall lost its skin")
		t.eq(worn(coat), nil)
		t.eq(coat.Material.Name, "Cardboard")
	end)

	t.test("a lamp that goes on loses its skin and gets it back", function()
		local w = engine({})
		w.go(1)
		local p = w.part("MeshPart")
		w.Surface.put(p, "plain")
		t.ok(worn(p), "no skin before")
		w.Surface.put(p, "glow")
		t.eq(p.Material, R.Enum.Material.Neon)
		t.eq(worn(p), nil, "it cannot glow under a skin")
		w.Surface.put(p, "plain")
		t.ok(worn(p), "no skin afterwards")
	end)

	t.test("a picture is not covered by a skin, and cobbles stay stone under theirs", function()
		local w = engine({})
		w.go(1)
		local p, road = w.part("MeshPart"), w.part("MeshPart")
		w.Surface.put(p, "cloth")
		w.Surface.picture(p, "quilt")
		t.eq(worn(p), nil, "the picture is covered")
		t.eq(p.TextureContent, "quilt")
		w.Surface.put(road, "stone")
		w.Surface.picture(road, "cobbles")
		t.eq(road.Material, R.Enum.Material.Slate)
	end)

	t.test("a thing with a skin of its own wears only that one", function()
		local w = engine({})
		w.go(1)
		local p = w.part("MeshPart")
		w.Surface.put(p, "paint")
		local own = { ClassName = "SurfaceAppearance", Name = "glaze" }
		w.Surface.own(
			p,
			setmetatable({}, {
				__index = own,
				__newindex = function(self, _, part)
					part.kids[self] = true
				end,
			})
		)
		local n = 0
		for kid in p.kids do
			n += 1
			t.eq(kid.Name, "glaze")
		end
		t.eq(n, 1, "skins")
		-- a new version of the look leaves it alone
		t.eq(p:GetAttribute("Surface"), nil)
	end)

	t.test("no memory for a picture: everything is made of the calm materials", function()
		local w = engine({ refuse = true })
		w.go(1)
		t.eq(#w.warned, 1, "nobody hears of it")
		local p = w.part("MeshPart")
		w.Surface.put(p, "paint")
		t.eq(worn(p), nil)
		t.eq(p.Material.Name, Surfaces.of("paint", "B").material)
		t.eq(w.attributes.SurfaceShown, "C without skin", "the photo route would lie")
	end)

	t.test("an engine that never answers holds nobody up, and what comes too late is not worn", function()
		local w = engine({ never = true })
		w.go(5)
		local through = false
		w.task.spawn(function()
			w.Surface.start()
			through = true
		end)
		t.ok(through, "the second one still waits")
		w.go(400)
		t.ok(w.skins > 0, "it never came at all")
		local p = w.part("MeshPart")
		w.Surface.put(p, "paint")
		t.eq(worn(p), nil, "half of the game would wear it")
	end)

	t.test("the first one is stopped in the middle: the others go on after some seconds", function()
		local w = engine({ never = true })
		w.task.spawn(w.Surface.start)
		table.clear(w.sleeping) -- whoever slept never wakes up
		local through = false
		w.task.spawn(function()
			w.Surface.start()
			through = true
		end)
		t.ok(not through, "nobody waited")
		w.go(8)
		t.ok(through, "waits for ever")
	end)

	t.test("the switch works while the game runs, but only in Studio", function()
		local w = engine({ attributes = { SurfaceVersion = "B" } })
		w.go(1)
		t.eq(w.Surface.version, "B")
		local p = w.part("MeshPart")
		w.Surface.put(p, "metal")
		t.eq(p.Material.Name, "Rubber")
		w.world = { p }
		w.attributes.SurfaceVersion = "D"
		w.changed.SurfaceVersion()
		t.eq(p.Material.Name, "SmoothPlastic", "what stands there did not change")
		local live = engine({ live = true, attributes = { SurfaceVersion = "A" } })
		live.go(1)
		t.eq(live.Surface.version, Surfaces.DEFAULT, "a player got another version")
	end)
end
