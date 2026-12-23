-- How much live image and mesh memory a client gets, and which maps may be baked.
return function(Lab)
	local A = game:GetService("AssetService")
	local function img(n, r)
		local i = A:CreateEditableImage({ Size = Vector2.new(n, n) })
		if i then
			i:DrawRectangle(Vector2.zero, i.Size, Color3.new(r, r, r), 0, Enum.ImageCombineType.Overwrite)
		end
		return i
	end
	local function baked(n, r)
		local i = img(n, r)
		local _, c = A:CreateDataModelContentAsync(Content.fromObject(i))
		i:Destroy()
		return c
	end
	for _, case in
		{
			{
				"all live",
				function()
					return {
						ColorMap = Content.fromObject(img(8, 1)),
						NormalMap = Content.fromObject(img(8, 0.5)),
						RoughnessMap = Content.fromObject(img(8, 0.5)),
					}
				end,
			},
			{
				"colour live, rest baked",
				function()
					return {
						ColorMap = Content.fromObject(img(8, 1)),
						NormalMap = baked(8, 0.5),
						RoughnessMap = baked(8, 0.5),
					}
				end,
			},
			{
				"no colour, rest baked",
				function()
					return { NormalMap = baked(8, 0.5), RoughnessMap = baked(8, 0.5) }
				end,
			},
			{
				"no colour, normal live",
				function()
					return { NormalMap = Content.fromObject(img(8, 0.5)) }
				end,
			},
		}
	do
		local ok, e = pcall(function()
			return A:CreateSurfaceAppearanceAsync(case[2]())
		end)
		Lab.log("CASE", case[1], ok, tostring(e))
	end
	for _, n in { 1024, 512, 256 } do
		local held = {}
		while #held < 400 do
			local ok, i = pcall(img, n, 1)
			if not ok or not i then
				break
			end
			table.insert(held, i)
		end
		Lab.log("IMAGES", n, #held)
		for _, i in held do
			i:Destroy()
		end
		task.wait(0.5)
	end
	local meshes = {}
	while #meshes < 40 do
		local ok, m = pcall(function()
			return A:CreateEditableMesh()
		end)
		if not ok or not m then
			break
		end
		table.insert(meshes, m)
	end
	Lab.log("MESHES", #meshes)
	local left = 0
	while left < 60 do
		local i = img(512, 1)
		if not i then
			break
		end
		left += 1
	end
	Lab.log("512 IMAGES BESIDE THEM", left)
end
