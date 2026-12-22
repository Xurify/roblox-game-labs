--!strict
-- Dress: the server owns plain gameplay parts, the client puts the beautiful version on top.
-- Tag a server part or model, then register how it should look. Handles streaming, respawns and removal.
--
--   Dress.on("Pine", function(inst, keep)
--       local base = inst :: BasePart
--       Dress.hide(base)                                   -- the plain part stays as the collider
--       keep(Mesh.place(templates.pine, base.CFrame, workspace.CurrentCamera))
--   end)
-- Everything passed to keep() is destroyed or disconnected when the tagged instance goes away.
local CollectionService = game:GetService("CollectionService")

local Dress = {}
Dress.busy = 0 -- how many things are being dressed right now

local function clean(thing: any)
	local kind = typeof(thing)
	if kind == "RBXScriptConnection" then
		(thing :: RBXScriptConnection):Disconnect()
	elseif kind == "Instance" then
		(thing :: Instance):Destroy()
	elseif kind == "function" then
		(thing :: () -> ())()
	end
end

export type Keep = (thing: any) -> any

function Dress.on(tag: string, fn: (inst: Instance, keep: Keep) -> ())
	local bags: { [Instance]: { any } } = {}
	local function added(inst: Instance)
		if bags[inst] then
			return
		end
		local bag: { any } = {}
		bags[inst] = bag
		Dress.busy += 1
		task.spawn(function()
			local ok, err = pcall(fn, inst, function(thing: any): any
				if bags[inst] == bag then
					table.insert(bag, thing)
				else
					clean(thing)
				end
				return thing
			end)
			Dress.busy -= 1
			if not ok then
				warn("[Kit] dress " .. tag .. " failed: " .. tostring(err))
			end
		end)
	end
	local function removed(inst: Instance)
		local bag = bags[inst]
		bags[inst] = nil
		for _, thing in bag or {} do
			clean(thing)
		end
	end
	CollectionService:GetInstanceAddedSignal(tag):Connect(added)
	CollectionService:GetInstanceRemovedSignal(tag):Connect(removed)
	for _, inst in CollectionService:GetTagged(tag) do
		added(inst)
	end
end

-- Hides a server part on this client only; it keeps colliding and can still be raycast.
function Dress.hide(inst: Instance)
	local function one(d: Instance)
		if d:IsA("BasePart") then
			d.LocalTransparencyModifier = 1
			d.CastShadow = false
		elseif d:IsA("Decal") then
			d.Transparency = 1
		end
	end
	one(inst)
	for _, d in inst:GetDescendants() do
		one(d)
	end
end

return Dress
