--!strict
-- Which way leads where, for one body size. Used by the simulated players and by the test that nobody is ever stuck.
-- The room is cut into squares of 2 studs; every square has the surfaces a body of that size can stand on.
local Room = require("./Room")
local Size = require("./Size")

local Nav = {}
local C = 2
local X1, Z1 = 478, 182

export type Node = { x: number, y: number, z: number, to: number?, cost: number, i: number, j: number }
export type Nav = { nodes: { Node }, cell: { [number]: { number } }, h: number }

local near: { Room.Solid } = {}
local function over(s: Room.Solid, x: number, z: number, r: number): boolean
	if s.r then
		local dx, dz = x - (s.x0 + s.x1) / 2, z - (s.z0 + s.z1) / 2
		return dx * dx + dz * dz < (s.r + r) * (s.r + r)
	end
	local dx, dz = x - math.clamp(x, s.x0, s.x1), z - math.clamp(z, s.z0, s.z1)
	return dx * dx + dz * dz < r * r
end

-- goal = where everything should lead; danger = how much worse a stud of open hall floor is
function Nav.build(w: Room.World, h: number, gx: number, gy: number, gz: number, danger: number): Nav
	local r, step, jump = Size.radius(h), Size.step(h), Size.jump(h) * 0.86
	local nodes: { Node } = {}
	local cell: { [number]: { number } } = {}
	local walls: { [number]: { { number } } } = {}
	for i = 0, X1 // C do
		for j = 0, Z1 // C do
			local x, z = i * C + C / 2, j * C + C / 2
			w:near(x, z, r + 0.5, near)
			local ys = { 0 }
			local block = {}
			for _, s in near do
				if not s.climb and not s.back and (not s.minH or h > s.minH) and over(s, x, z, r) then
					table.insert(block, { s.y0, s.y1 })
					if over(s, x, z, r * 0.6) then
						table.insert(ys, s.y1)
					end
				end
			end
			local k = i * 1000 + j
			walls[k] = block
			for _, y in ys do
				local ok = true
				for _, b in block do
					if b[2] > y + step and b[1] < y + h then
						ok = false
						break
					end
				end
				-- the highest of several surfaces within one step is the one you stand on
				for _, y2 in ys do
					if y2 > y and y2 <= y + step then
						ok = false
					end
				end
				if ok and y < 60 then
					table.insert(nodes, { x = x, y = y, z = z, to = nil, cost = math.huge, i = i, j = j })
					cell[k] = cell[k] or {}
					table.insert(cell[k], #nodes)
				end
			end
		end
	end
	local function clear(k: number, a: number, b: number): boolean
		for _, s in walls[k] or {} do
			if s[2] > a and s[1] < b then
				return false
			end
		end
		return walls[k] ~= nil
	end
	-- extra links: wool
	local up: { [number]: { number } } = {}
	local function find(x: number, y: number, z: number): number?
		local best, bd = nil, 6
		for i = -1, 1 do
			for j = -1, 1 do
				for _, n in cell[(x // C + i) * 1000 + z // C + j] or {} do
					local q = nodes[n]
					local d = math.abs(q.x - x) + math.abs(q.z - z) + math.abs(q.y - y) * 3
					if d < bd then
						best, bd = n, d
					end
				end
			end
		end
		return best
	end
	for _, s in Room.Solids do
		if s.climb and s.need and w.done[s.need] and h < 12 then
			local z = (s.z0 + s.z1) / 2
			local a, b = find(s.x0 - r, s.y0, z), find(s.x1 + 1, s.y1, z)
			if a and b then
				up[b] = up[b] or {}
				table.insert(up[b], a)
			end
		end
	end
	-- backwards from the goal: who can step to this node?
	local start = find(gx, gy, gz)
	local heap: { number } = {}
	if start then -- otherwise nothing leads there at this size, and every cost stays endless
		nodes[start].cost = 0
		heap[1] = start
	end
	local function push(n: number)
		table.insert(heap, n)
		local i = #heap
		while i > 1 do
			local p = i // 2
			if nodes[heap[p]].cost <= nodes[heap[i]].cost then
				break
			end
			heap[p], heap[i] = heap[i], heap[p]
			i = p
		end
	end
	local function pop(): number
		local top = heap[1]
		heap[1] = heap[#heap]
		table.remove(heap)
		local i = 1
		while true do
			local l, m = i * 2, i
			if heap[l] and nodes[heap[l]].cost < nodes[heap[m]].cost then
				m = l
			end
			if heap[l + 1] and nodes[heap[l + 1]].cost < nodes[heap[m]].cost then
				m = l + 1
			end
			if m == i then
				break
			end
			heap[m], heap[i] = heap[i], heap[m]
			i = m
		end
		return top
	end
	local closed: { [number]: boolean } = {}
	while #heap > 0 do
		local n = pop()
		if not closed[n] then
			closed[n] = true
			local a = nodes[n]
			local function link(m: number, d: number)
				local b = nodes[m]
				if not w.done.flap and b.x < 244 and a.x > 244 and b.y < 6 and b.z > 60 and b.z < 80 then
					return
				end
				if b.x > 248 and b.y < 6 and b.z > 64 then
					d *= danger
				end
				if a.cost + d < b.cost then
					b.cost, b.to = a.cost + d, n
					push(m)
				end
			end
			for _, m in up[n] or {} do
				link(m, 14)
			end
			for di = -1, 1 do
				for dj = -1, 1 do
					if di ~= 0 or dj ~= 0 then
						local k = (a.i + di) * 1000 + a.j + dj
						local d = C * math.sqrt(di * di + dj * dj)
						for _, m in cell[k] or {} do
							local b = nodes[m]
							local rise = a.y - b.y
							local diag = di == 0 or dj == 0
							if not diag then -- never across a corner, and never over the edge of something high
								diag = true
								local hi = math.max(a.y, b.y)
								for _, kq in { (a.i + di) * 1000 + a.j, a.i * 1000 + a.j + dj } do
									diag = diag and clear(kq, hi + step, hi + h)
									if hi > 3 then
										local ground = false
										for _, o in cell[kq] or {} do
											ground = ground or math.abs(nodes[o].y - hi) < step
										end
										diag = diag and ground
									end
								end
							end
							if diag then
								if rise > step and rise <= jump then
									if clear(k, a.y, a.y + h) then
										link(m, d + rise * 2)
									end
								elseif rise <= step and rise >= -step then
									link(m, d)
								elseif rise < -step and clear(a.i * 1000 + a.j, b.y + 0.01, b.y + h) then
									link(m, d + 1)
								end
							end
						end
						-- over a gap
						if (di == 0 or dj == 0) and h < 6 then
							for far = 2, 3 do
								local k2 = (a.i + di * far) * 1000 + a.j + dj * far
								for _, m in cell[k2] or {} do
									local b = nodes[m]
									if math.abs(a.y - b.y) < step and a.y > 3 then
										local gap = true
										for q = 1, far - 1 do
											local kq = (a.i + di * q) * 1000 + a.j + dj * q
											if not clear(kq, a.y + step, a.y + h + jump) then
												gap = false
											end
											for _, o in cell[kq] or {} do
												if math.abs(nodes[o].y - a.y) < step then
													gap = false
												end
											end
										end
										if gap then
											link(m, d * far + 6)
										end
									end
								end
							end
						end
					end
				end
			end
		end
	end
	return { nodes = nodes, cell = cell, h = h }
end

-- the node a body stands on
function Nav.at(n: Nav, x: number, y: number, z: number): Node?
	local best: Node?, bd = nil, math.huge
	for i = -1, 1 do
		for j = -1, 1 do
			for _, m in n.cell[(x // C + i) * 1000 + z // C + j] or {} do
				local q = n.nodes[m]
				local d = (q.x - x) ^ 2 + (q.z - z) ^ 2 + (if q.y > y + 0.7 then 60 else (y - q.y) * 2)
				if d < bd and q.cost < math.huge then
					best, bd = q, d
				end
			end
		end
	end
	return best
end

return Nav
