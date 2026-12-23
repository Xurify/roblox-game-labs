return function(Lab)
	local ps = Lab.player:WaitForChild("PlayerScripts")
	local Kit = ps:WaitForChild("Kit")
	local Mesh = require(Kit.Mesh)
	local Sky = require(Kit.Sky)
	local Light = game:GetService("Lighting")
	local AssetService = game:GetService("AssetService")
	local C = Color3.fromRGB
	Light.ClockTime = 17
	local at = Light:FindFirstChildOfClass("Atmosphere") or Instance.new("Atmosphere", Light)
	at.Density = 0.25 at.Haze = 0.6 at.Color = C(255,214,180)
	local t0 = os.clock()
	local sky = Sky.paint({ zenith = C(46,70,140), mid = C(190,140,170), horizon = C(255,196,140), ground = C(120,90,90), sun = Light:GetSunDirection(), sunColor = C(255,220,160), glow = 0.7, clouds = 0.55, cloudLight = C(255,236,214), cloudDark = C(180,120,150) })
	Lab.log("sky", sky, os.clock() - t0)
	local w = Instance.new("Folder", workspace)
	local function timed(name, fn) local t = os.clock() local r = fn() Lab.log("built", name, string.format("%.0f ms", (os.clock()-t)*1000), r) return r end
	-- hull
	local hull = timed("hull", function()
		local b = Mesh.new()
		local rings, cols = {}, {}
		for i = 0, 14 do
			local t = i / 14
			local wd = 6 * math.sin(math.pi * (0.12 + t * 0.86)) ^ 0.7
			rings[i+1] = Mesh.ring(CFrame.new(0, 3 + (t - 0.4)^2 * 7, 12 - t * 26), wd, 4.5 * (0.5 + 0.5 * math.sin(math.pi * (0.2 + t * 0.7))), 20, 2.6)
			cols[i+1] = C(176, 92, 52):Lerp(C(120, 50, 40), t)
		end
		b:loft(rings, cols)
		b:tube(Mesh.curve({Vector3.new(0,5,-13), Vector3.new(0,9,-16), Vector3.new(0,10,-19), Vector3.new(0,8,-20)}, 6), function(t) return 0.7 - t * 0.5 end, 10, C(240,190,90))
		b:shade({ tint = C(60, 40, 90) })
		return b:build({ smooth = 60 })
	end)
	if hull then Mesh.place(hull, CFrame.new(-16, 2, -20), w) end
	for i, m in { Enum.Material.SmoothPlastic, Enum.Material.Wood, Enum.Material.Metal, Enum.Material.Slate, Enum.Material.Neon, Enum.Material.Glass, Enum.Material.Fabric } do
		local b = Mesh.new()
		b:box(Vector3.new(4, 4, 4), 0.35, nil, C(230, 200, 150))
		b:shade()
		local p = b:build({ material = m, smooth = 30 })
		if p then Mesh.place(p, CFrame.new(-18 + i * 5.5, 3, -4), w) end
	end
	local tree = timed("tree", function()
		local b = Mesh.new()
		b:tube(Mesh.curve({Vector3.zero, Vector3.new(0.4,3,0), Vector3.new(-0.2,6,0.3), Vector3.new(0.3,9,0)}, 4), function(t) return 1.1 - t * 0.7 end, 9, C(110, 74, 54))
		for i, o in { {0,10,0,8}, {2.6,8.4,1,5.4}, {-2.8,8.8,-1,5}, {0.4,12.6,0.6,5.2} } do
			b:blob(Vector3.new(o[4], o[4]*0.72, o[4]), 2, CFrame.new(o[1], o[2], o[3]), C(122, 178, 82):Lerp(C(226,170,70), i / 9), Mesh.rough(0.16, 2.2, i * 3))
		end
		b:shade({ low = 0.5, high = 1.15, tint = C(40, 70, 100) })
		return b:build({ smooth = 25 })
	end)
	if tree then for i = 1, 5 do Mesh.place(tree, CFrame.new(8 + i * 7, 0.5, -30 - (i % 2) * 8) * CFrame.Angles(0, i, 0), w, 0.8 + (i % 3) * 0.3) end end
	local rock = timed("rock", function()
		local b = Mesh.new() b:blob(Vector3.new(7, 5, 6), 2, nil, C(150, 140, 150), Mesh.rough(0.22, 1.6, 4)) b:shade({ grain = 0.1 }) return b:build({ smooth = 0 }) end)
	if rock then Mesh.place(rock, CFrame.new(6, 2, -14), w) end
	local vase = timed("lathe+gear", function()
		local b = Mesh.new()
		b:lathe({ Vector2.new(0,0), Vector2.new(1.6,0), Vector2.new(2.2,1.4), Vector2.new(1.2,3.4), Vector2.new(0.8,4), Vector2.new(1.2,4.6), Vector2.new(0,4.6) }, 28, nil, C(240, 180, 70))
		local g = {}
		for i = 0, 47 do local a = i / 48 * 2 * math.pi local r = (i % 4 < 2) and 2.6 or 2.1 table.insert(g, Vector2.new(math.cos(a) * r, math.sin(a) * r)) end
		b:extrude(g, 0.8, 0.12, CFrame.new(6, 3, 0), C(150, 160, 180))
		b:shade() return b:build({ smooth = 40, material = Enum.Material.Metal }) end)
	if vase then Mesh.place(vase, CFrame.new(-4, 0.5, -12), w) end
	-- dunes
	local dune = timed("sheet", function() local b = Mesh.new()
		b:sheet(120, 120, 60, 60, function(x, z) local y = math.noise(x/26, z/26, 1) * 7 return y, C(236,190,130):Lerp(C(190,120,110), math.clamp(0.5 - y / 8, 0, 1)) end)
		return b:build({ smooth = 80 }) end)
	if dune then Mesh.place(dune, CFrame.new(0, -4, -90), w) end
	-- surface appearance from code
	local ok, err = pcall(function()
		local n = 128
		local img = AssetService:CreateEditableImage({ Size = Vector2.new(n, n) })
		img:DrawRectangle(Vector2.zero, Vector2.new(n, n), C(250, 240, 220), 0, Enum.ImageCombineType.Overwrite)
		for i = 0, 7 do img:DrawRectangle(Vector2.new(i * 16, 0), Vector2.new(8, n), C(220, 60, 60), 0, Enum.ImageCombineType.Overwrite) end
		local part = Instance.new("Part") part.Anchored = true part.Size = Vector3.new(6, 6, 1) part.Position = Vector3.new(20, 4, -10) part.Parent = w
		local tex = Instance.new("Decal") tex.ColorMapContent = Content.fromObject(img) tex.Face = Enum.NormalId.Back tex.Parent = part
		if hull and rock then
			local b = Mesh.new() b:box(Vector3.new(5,5,5), 0.4) local p = b:build() 
			local sa = AssetService:CreateSurfaceAppearanceAsync({ ColorMap = Content.fromObject(img) }) sa.Parent = p Mesh.place(p, CFrame.new(28, 4, -10), w)
		end
	end)
	Lab.log("texture", ok, err)
	local srv = workspace:FindFirstChild("ServerMesh")
	Lab.log("server mesh on client", srv, srv and srv:IsA("MeshPart") and srv.MeshSize)
	Lab.wait(1)
	Lab.cam(Vector3.new(2, 11, 22), Vector3.new(2, 5, -20), 70)
	Lab.wait(1) Lab.shot("mesh")
	Lab.cam(Vector3.new(0, 12, 0), Vector3.new(0, 30, 60), 80) Lab.wait(0.6) Lab.shot("sky")
		local sd = Light:GetSunDirection() Lab.log("sun", sd)
		Lab.cam(Vector3.new(0, 12, 0), Vector3.new(0, 12, 0) + sd * 50, 90) Lab.wait(0.6) Lab.shot("sun")
		Lab.cam(Vector3.new(0, 12, 0), Vector3.new(40, 50, 0), 100) Lab.wait(0.6) Lab.shot("up")
		Lab.cam(Vector3.new(0, 12, 0), Vector3.new(-40, 40, -40), 110) Lab.wait(0.6) Lab.shot("corner")
	Lab.finish()
end
