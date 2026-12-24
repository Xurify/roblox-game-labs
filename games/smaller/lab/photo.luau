-- Takes pictures from fixed places, without playing. ROUTE=photo bash lab/go.sh photo "town0 town12 small" 60
-- Every word is a set of views below; "name:count" fills the town with that many things first.
return function(Lab)
	local PLAN = string.split("@PLAN@", " ")
	local RS = game:GetService("ReplicatedStorage")
	local Run = game:GetService("RunService")
	local client = Lab.player:WaitForChild("PlayerScripts"):WaitForChild("Client", 20)
	local Watch = require(client:WaitForChild("Watch", 60))
	local Weave = require(client:WaitForChild("Kit"):WaitForChild("Weave"))
	local ask = RS:WaitForChild("Ask", 60)
	local t0 = os.clock()
	local gui = Lab.player:WaitForChild("PlayerGui")
	local Make = require(client:WaitForChild("Kit"):WaitForChild("Make"))
	while Make.progress < 1 and os.clock() - t0 < 150 do
		task.wait(0.2)
	end
	task.wait(1)
	local list = {}
	for k, v in Weave.took do
		table.insert(list, string.format("%s %.2f", k, v))
	end
	Lab.log("PAINTED", table.concat(list, ", "))
	local n, parts = 0, 0
	for _, d in workspace:GetDescendants() do
		n += 1
		parts += if d:IsA("BasePart") then 1 else 0
	end
	Lab.log("MADE after", string.format("%.1f s, %d instances, %d parts", os.clock(), n, parts))
	local V = Vector3.new
	local VIEWS = {
		town = {
			{ "gate", V(489, 7, 150), V(530, 9, 150), 70 },
			{ "title", V(500, 14, 146), V(530, 4.5, 150), 62 },
			{ "square", V(507, 3.4, 141), V(545, 9, 158), 70 },
			{ "house", V(520, 5.4, 163), V(516, 7, 184), 62 },
			{ "back", V(572, 24, 150), V(500, 4, 150), 70 },
		},
		look = { { "look", V(500, 14, 146), V(530, 4.5, 150), 62 }, { "gate", V(489, 7, 150), V(530, 9, 150), 70 } },
		big = {
			{ "shelf", V(66, 50, 118), V(4, 34, 84), 70 },
			{ "room", V(20, 52, 60), V(190, 18, 110), 70 },
			{ "fire", V(70, 44, 130), V(140, 14, 20), 70 },
			{ "back", V(228, 50, 60), V(40, 26, 120), 70 },
			{ "chair", V(100, 36, 100), V(190, 20, 160), 60 },
		},
		small = {
			{ "rug", V(92, 2.6, 92), V(150, 8, 60), 76 },
			{ "floor", V(84, 2.6, 118), V(46, 20, 140), 76 },
			{ "sofa", V(196, 2.4, 60), V(226, 3, 20), 76 },
			{ "chair", V(118, 2.6, 118), V(150, 14, 156), 76 },
			{ "door", V(214, 2.6, 84), V(244, 6, 70), 76 },
			{ "hall", V(262, 2.6, 80), V(440, 14, 140), 76 },
			{ "sill", V(268, 28, 178), V(400, 24, 160), 76 },
			{ "wall", V(262, 2.4, 24), V(340, 2, 24), 76 },
			{ "entry", V(424, 2.6, 142), V(449, 2, 150), 76 },
		},
	}
	local at, fov = nil, 70
	Run:BindToRenderStep("LabPhoto", Enum.RenderPriority.Camera.Value + 5, function()
		if at then
			workspace.CurrentCamera.CFrame = at
			workspace.CurrentCamera.FieldOfView = fov
		end
	end)
	for _, word in PLAN do
		local name, count = string.match(word, "^(%a+):?(%d*)$")
		local size = if name == "small" then 2 elseif name == "big" then 50 else nil
		if size then
			local Air = require(client:WaitForChild("Air"))
			Lab.log("SIZE", size, Air.test ~= nil)
			Air.test = size
		end
		if count ~= "" then
			ask:FireServer("tester", "town", tonumber(count))
			task.wait(1)
		end
		for _, o in gui:GetChildren() do
			if o:IsA("ScreenGui") then
				o.Enabled = false
			end
		end
		for _, v in VIEWS[name] or {} do
			at, fov = CFrame.lookAt(v[2], v[3]), v[4]
			local Air = require(client:WaitForChild("Air"))
			Air.from = v[2] + (v[3] - v[2]).Unit * (size or 6) * 4.6 * (if size == 50 then 0.25 else 1)
			task.wait(1.6)
			Lab.shot(word:gsub(":", "") .. "-" .. v[1])
			task.wait(0.4)
		end
	end
	Lab.log("PHOTO done")
end
