return function(Lab)
	local A = game:GetService("AssetService") local L = game:GetService("Lighting")
	for _, o in L:GetChildren() do if o:IsA("Sky") or o:IsA("Atmosphere") then o:Destroy() end end
	local s = Instance.new("Sky")
	local function bake(im) local _, b = (A :: any):CreateDataModelContentAsync(Content.fromObject(im)) return b end
	local function solid(c) local im = A:CreateEditableImage({ Size = Vector2.new(128,128) }) im:DrawRectangle(Vector2.zero, Vector2.new(128,128), c, 0, Enum.ImageCombineType.Overwrite) return im end
	local cols = { SkyboxFrontContent = Color3.new(1,0,0), SkyboxBackContent = Color3.new(0,1,0), SkyboxLeftContent = Color3.new(0,0,1), SkyboxRightContent = Color3.new(1,1,0) }
	for k, c in cols do (s :: any)[k] = bake(solid(c)) end
	for _, k in { "SkyboxUpContent", "SkyboxDownContent" } do
		local im = solid(Color3.new(0.4,0.4,0.4))
		local O = Enum.ImageCombineType.Overwrite
		im:DrawRectangle(Vector2.new(30,0), Vector2.new(68,24), Color3.new(1,1,1), 0, O) -- top white
		im:DrawRectangle(Vector2.new(30,104), Vector2.new(68,24), Color3.new(0,0,0), 0, O) -- bottom black
		im:DrawRectangle(Vector2.new(0,30), Vector2.new(24,68), Color3.new(1,0.5,0), 0, O) -- left orange
		im:DrawRectangle(Vector2.new(104,30), Vector2.new(24,68), Color3.new(1,0,1), 0, O); -- right magenta
		(s :: any)[k] = bake(im)
	end
	s.Parent = L
	Lab.gui.Parent.PlayerGui:ClearAllChildren()
	local e = Vector3.new(0, 300, 0)
	Lab.cam(e, e + Vector3.new(0, 1, -1.2), 110) Lab.wait(1) Lab.shot("up")
	Lab.cam(e, e + Vector3.new(0, -1, -1.2), 110) Lab.wait(1) Lab.shot("down")
	Lab.finish()
end
