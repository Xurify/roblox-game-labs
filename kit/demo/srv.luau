return function()
	local A = game:GetService("AssetService")
	local em = A:CreateEditableMesh()
	local a, b, c, d = em:AddVertex(Vector3.new(-2,0,-2)), em:AddVertex(Vector3.new(2,0,-2)), em:AddVertex(Vector3.new(0,0,2)), em:AddVertex(Vector3.new(0,3,0))
	em:AddTriangle(a,b,c) em:AddTriangle(a,d,b) em:AddTriangle(b,d,c) em:AddTriangle(c,d,a)
	local p = A:CreateMeshPartAsync(Content.fromObject(em)) p.Name = "ServerMesh" p.Anchored = true p.Position = Vector3.new(14, 4, -4) p.Color = Color3.new(1,0,0) p.Parent = workspace
	print("LAB_SRV made", p.MeshSize)
end
