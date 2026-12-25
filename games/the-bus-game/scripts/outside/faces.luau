--!nocheck
--[[ Every kid as it is painted on its card, beside the figure that holds it, without Studio.
  lune run scripts/outside/faces "$PWD" faces.json who.js      then scripts/outside/faces.py and figures.mjs ]]
local fs, serde, process = require("@lune/fs"), require("@lune/serde"), require("@lune/process")
local A = require("../../tests/alive")(process.args[1] .. "/src")
local Town, Faces, Canvas, Wears =
	A.req("shared/Town"), A.req("client/Ui/Faces"), A.req("client/Ui/Canvas"), A.req("client/Folk/Wears")
Canvas.breathe = function() end
Canvas.slice = math.huge
local only = {}
for i = 4, #process.args do
	only[process.args[i]] = true
end
local function shot(w, h, k, fn)
	local c = Canvas.new(w, h, k)
	fn(c)
	local out = buffer.create(c.pw * c.ph * 4)
	for i = 0, c.pw * c.ph - 1 do
		local a = buffer.readf32(c.buf, i * 16 + 12)
		for q = 0, 2 do
			buffer.writeu8(
				out,
				i * 4 + q,
				if a > 0 then math.clamp(buffer.readf32(c.buf, i * 16 + q * 4) * 255 / a, 0, 255) else 0
			)
		end
		buffer.writeu8(out, i * 4 + 3, math.clamp(a * 255, 0, 255))
	end
	return { w = c.pw, h = c.ph, raw = out }
end
local list = {}
local b64 = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local function text(b)
	local out, n = {}, buffer.len(b)
	for i = 0, n - 1, 3 do
		local v = buffer.readu8(b, i) * 65536
			+ (if i + 1 < n then buffer.readu8(b, i + 1) else 0) * 256
			+ (if i + 2 < n then buffer.readu8(b, i + 2) else 0)
		for q = 3, 0, -1 do
			local at = v // 64 ^ q % 64 + 1
			table.insert(out, string.sub(b64, at, at))
		end
	end
	return table.concat(out)
end
local figures = {}
local ids = {}
for id in Town.KIDS do
	if next(only) == nil or only[id] then
		table.insert(ids, id)
	end
end
table.sort(ids)
local function pack(q)
	return { w = q.w, h = q.h, px = text(q.raw) }
end
for _, id in ids do
	local kid = Town.KIDS[id]
	local face = pack(shot(120, 120, 1.6, function(c)
		Faces.draw[kid.kind](c, "two", Wears.of(kid.kind, Town.look(id)))
	end))
	table.insert(
		list,
		{ id = id, kind = kid.kind, face = face, cap = Faces.CAP[kid.kind], colour = Town.sign(kid.home).colour }
	)
	local f = A.new(kid.kind, Town.look(id), { home = kid.home })
	f.nextBit, f.nextBlink = math.huge, math.huge
	A.pass({ f }, 0.6)
	local one = {}
	for _, p in f.pieces do
		if p.on and p.part.geo and p.part.CFrame then
			local g, pos, col, k = p.part.geo, {}, {}, p.part.Size / p.part.full
			for i, q in g.p do
				local at = p.part.CFrame * ((q - p.part.mid) * k)
				for _, x in { at.X, at.Y, at.Z } do
					table.insert(pos, math.round(x * 1000))
				end
				for _, x in { g.c[i].R, g.c[i].G, g.c[i].B } do
					table.insert(col, math.clamp(math.round(x * 255), 0, 255))
				end
			end
			table.insert(one, {
				group = p.joint,
				name = p.part.Name,
				smooth = p.part.smooth,
				t = p.part.Transparency or 0,
				p = pos,
				c = col,
				f = g.f,
			})
		end
	end
	table.insert(figures, { id = id, parts = one })
	f:destroy()
end
fs.writeFile(
	process.args[2],
	serde.encode("json", {
		faces = list,
		cap = pack(shot(60, 40, 2.4, Faces.cap)),
		band = pack(shot(60, 40, 2.4, Faces.band)),
	})
)
fs.writeFile(process.args[3], "window.FIGURES=" .. serde.encode("json", figures))
print(#list, "kids")
