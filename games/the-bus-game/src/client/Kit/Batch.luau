--!strict
--[[ Batch: collects static same-material Mesh builders and merges them into as few MeshParts as possible
(splitting safely before MAX_TRIS). Eliminates per-call EditableMesh baking IPC overhead and draw calls
without removing a single triangle or changing appearance. ]]
local Mesh = require(script.Parent.Mesh)

local Batch = {}
local MAX_TRIS = 13500

type Group = {
	name: string,
	options: Mesh.BuildOptions,
	chunks: { Mesh.Builder },
}
export type Collector = {
	groups: { [string]: Group },
	order: { string },
}

function Batch.new(): Collector
	return { groups = {}, order = {} }
end

function Batch.add(collector: Collector, key: string, builder: Mesh.Builder, options: Mesh.BuildOptions)
	if #builder.f == 0 then
		return
	end
	local group = collector.groups[key]
	if not group then
		group = { name = key, options = table.clone(options), chunks = { Mesh.new() } }
		collector.groups[key] = group
		table.insert(collector.order, key)
	end
	local target = group.chunks[#group.chunks]
	local incomingTris = #builder.f // 3
	if #target.f > 0 and (#target.f // 3 + incomingTris) > MAX_TRIS then
		target = Mesh.new()
		table.insert(group.chunks, target)
	end
	target:add(builder)
	-- preserve custom per-vertex UVs if present
	local offset = #target.p - #builder.p
	for idx, uv in builder.u do
		target.u[offset + idx] = uv
	end
end

function Batch.flush(collector: Collector, parent: Instance?): { MeshPart }
	local jobs: { () -> () } = {}
	local out: { MeshPart } = {}
	for _, key in collector.order do
		local group = collector.groups[key]
		for i, chunk in group.chunks do
			if #chunk.f == 0 then
				continue
			end
			local opts = table.clone(group.options)
			opts.name = if #group.chunks == 1 then group.name else group.name .. i
			table.insert(jobs, function()
				local part = chunk:build(opts)
				if part then
					part.CFrame = CFrame.new(part:GetAttribute("Offset") :: Vector3)
					part.Parent = parent
					table.insert(out, part)
				end
			end)
		end
	end
	local left = #jobs
	for _, job in jobs do
		task.spawn(function()
			local ok, err = pcall(job)
			if not ok then
				warn("[Batch] " .. tostring(err))
			end
			left -= 1
		end)
	end
	while left > 0 do
		task.wait()
	end
	return out
end

return Batch
