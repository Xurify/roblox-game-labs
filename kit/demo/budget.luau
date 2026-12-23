return function(Lab)
	local A = game:GetService("AssetService")
	local L = game:GetService("Lighting")
	local function tetra()
		local em = A:CreateEditableMesh()
		if not em then return nil end
		local a, b, c, d = em:AddVertex(Vector3.new(-2,0,-2)), em:AddVertex(Vector3.new(2,0,-2)), em:AddVertex(Vector3.new(0,0,2)), em:AddVertex(Vector3.new(0,3,0))
		em:AddTriangle(a,b,c) em:AddTriangle(a,d,b) em:AddTriangle(b,d,c) em:AddTriangle(c,d,a)
		return em
	end
	-- 1 plain
	local n = 0
	local keep = {}
	for i = 1, 30 do local ok, em = pcall(tetra) if ok and em then n += 1 table.insert(keep, em) else Lab.log("plain fail at", i, em) break end end
	Lab.log("plain live meshes", n)
	for _, e in keep do e:Destroy() end table.clear(keep)
	-- 2 data model content
	local em = tetra()
	local r = table.pack(pcall(function() return A:CreateDataModelContentAsync(Content.fromObject(em)) end))
	Lab.log("dmcontent", table.unpack(r, 1, r.n))
	-- 3 fixed
	local fixedN, t = 0, os.clock()
	for i = 1, 200 do
		local e = tetra()
		if not e then Lab.log("fixed: no em at", i) break end
		local ok, f = pcall(function() return A:CreateEditableMeshAsync(Content.fromObject(e), { FixedSize = true }) end)
		e:Destroy()
		if not ok or not f then Lab.log("fixed fail", i, f) break end
		local ok2, p = pcall(function() return A:CreateMeshPartAsync(Content.fromObject(f)) end)
		if not ok2 then Lab.log("part fail", i, p) break end
		p.Anchored = true p.Position = Vector3.new((i % 20) * 3 - 30, 3 + i // 20 * 3, -20) p.Parent = workspace
		fixedN += 1
	end
	Lab.log("fixed meshes", fixedN, os.clock() - t)
	-- 4 dm content parts
	local dmN = 0 t = os.clock()
	for i = 1, 200 do
		local e = tetra() if not e then break end
		local ok, res, content = pcall(function() return A:CreateDataModelContentAsync(Content.fromObject(e)) end)
		e:Destroy()
		if i == 1 then Lab.log("dm", ok, res, content) end
		local c = if typeof(content) == "Content" then content else res
		local ok2, p = pcall(function() return A:CreateMeshPartAsync(c) end)
		if not ok2 then Lab.log("dm part fail", i, p) break end
		p.Anchored = true p.Color = Color3.new(1,0.5,0) p.Position = Vector3.new((i % 20) * 3 - 30, 33 + i // 20 * 3, -20) p.Parent = workspace
		dmN += 1
	end
	Lab.log("dm meshes", dmN, os.clock() - t)
	-- 5 sky through dm content and direct
	local function img(c)
		local im = A:CreateEditableImage({ Size = Vector2.new(256,256) })
		im:DrawRectangle(Vector2.zero, Vector2.new(256,256), c, 0, Enum.ImageCombineType.Overwrite)
		im:DrawCircle(Vector2.new(128, 128), 50, Color3.new(1,1,1), 0, Enum.ImageCombineType.Overwrite)
		im:DrawRectangle(Vector2.new(10,10), Vector2.new(40,40), Color3.new(0,0,0), 0, Enum.ImageCombineType.Overwrite)
		return im
	end
	for _, o in L:GetChildren() do if o:IsA("Sky") or o:IsA("Atmosphere") then o:Destroy() end end
	local cols = { SkyboxFrontContent = Color3.new(1,0,0), SkyboxBackContent = Color3.new(0,1,0), SkyboxLeftContent = Color3.new(0,0,1), SkyboxRightContent = Color3.new(1,1,0), SkyboxUpContent = Color3.new(0,1,1), SkyboxDownContent = Color3.new(1,0,1) }
	local s = Instance.new("Sky")
	for k, c in cols do
		local ok, res, content = pcall(function() return A:CreateDataModelContentAsync(Content.fromObject(img(c))) end)
		local use = if typeof(content) == "Content" then content else res
		local ok2, e2 = pcall(function() (s :: any)[k] = use end)
		if k == "SkyboxUpContent" then Lab.log("sky dm", ok, res, content, ok2, e2, (s :: any)[k], (s :: any)[k].SourceType, (s :: any)[k].Uri) end
	end
	s.Parent = L
	Lab.cam(Vector3.new(0,10,10), Vector3.new(0,14,-20), 100) Lab.wait(1.5) Lab.shot("skydm")
	local s2 = Instance.new("Sky")
	for k, c in cols do (s2 :: any)[k] = Content.fromObject(img(c)) end
	Lab.log("sky obj", s2.SkyboxUpContent, s2.SkyboxUpContent.SourceType)
	s:Destroy() s2.Parent = L
	Lab.wait(1.5) Lab.shot("skyobj")
	Lab.finish()
end
