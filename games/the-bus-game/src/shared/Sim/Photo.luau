--!strict
--!native
--!optimize 2
--[[ Photo: unpacks the pictures of the stage screen and the title. They travel in our own files because an uploaded picture
would need an asset id. scripts/start/pack.py makes them, the way a JPEG is made: brightness and colour apart, the colour at half
the size, blocks of 8 x 8, small differences thrown away. All that lies in one row for each kind of difference, so that Zstd
packs it nearly as small as a JPEG.
  Photo.size(raw) -> w, h
  Photo.open(raw, breathe?, grey?) -> rgba, w, h      raw: after Base64 and Zstd. breathe() is called after every row of blocks.
                          grey: the picture of a stage that is locked, nearly without colour and dark ]]
local Photo = {}

Photo.VERSION = 1
Photo.HEAD = 8 + 128 -- version, planes, w, h, then the two tables
Photo.GREY = { colour = 0.22, light = 0.56 }

local readu8, readi8, readu16, writeu8 = buffer.readu8, buffer.readi8, buffer.readu16, buffer.writeu8
local readf32, writef32, fill = buffer.readf32, buffer.writef32, buffer.fill
local floor = math.floor

-- where the k-th number of a block belongs, by row and column
local ZIGZAG: { number } = {}
do
	local all: { { i: number, slant: number, along: number } } = {}
	for i = 0, 63 do
		local v, u = i // 8, i % 8
		-- every second slant runs down, the others run up
		table.insert(all, { i = i, slant = v + u, along = if (v + u) % 2 == 0 then u else v })
	end
	table.sort(all, function(a: any, b: any): boolean
		return if a.slant ~= b.slant then a.slant < b.slant else a.along < b.along
	end)
	for k, x in all do
		ZIGZAG[k] = x.i
	end
end
Photo.ZIGZAG = ZIGZAG

function Photo.size(raw: buffer): (number, number)
	return readu16(raw, 2), readu16(raw, 4)
end

-- eight numbers of a row (step 4) or of a column (step 32), from waves to brightness
local C1, C2, C3, C4, C5, C6, C7 =
	math.cos(math.pi / 16) / 2,
	math.cos(math.pi / 8) / 2,
	math.cos(3 * math.pi / 16) / 2,
	math.cos(math.pi / 4) / 2,
	math.cos(5 * math.pi / 16) / 2,
	math.cos(3 * math.pi / 8) / 2,
	math.cos(7 * math.pi / 16) / 2
local function turn(b: buffer, o: number, s: number)
	local x0, x1, x2, x3 = readf32(b, o), readf32(b, o + s), readf32(b, o + 2 * s), readf32(b, o + 3 * s)
	local x4, x5, x6, x7 = readf32(b, o + 4 * s), readf32(b, o + 5 * s), readf32(b, o + 6 * s), readf32(b, o + 7 * s)
	local p, q = (x0 + x4) * C4, (x0 - x4) * C4
	local r, t = x2 * C2 + x6 * C6, x2 * C6 - x6 * C2
	local e0, e1, e2, e3 = p + r, q + t, q - t, p - r
	local o0 = x1 * C1 + x3 * C3 + x5 * C5 + x7 * C7
	local o1 = x1 * C3 - x3 * C7 - x5 * C1 - x7 * C5
	local o2 = x1 * C5 - x3 * C1 + x5 * C7 + x7 * C3
	local o3 = x1 * C7 - x3 * C5 + x5 * C3 - x7 * C1
	writef32(b, o, e0 + o0)
	writef32(b, o + s, e1 + o1)
	writef32(b, o + 2 * s, e2 + o2)
	writef32(b, o + 3 * s, e3 + o3)
	writef32(b, o + 4 * s, e3 - o3)
	writef32(b, o + 5 * s, e2 - o2)
	writef32(b, o + 6 * s, e1 - o1)
	writef32(b, o + 7 * s, e0 - o0)
end

-- one plane: brightness or a colour. Gives a byte for every pixel, colours around 128
local function plane(
	raw: buffer,
	from: number,
	table_: number,
	w: number,
	h: number,
	breathe: () -> ()
): (buffer, number)
	local across, down = w // 8, h // 8
	local n = across * down
	local out = buffer.create(w * h)
	local block = buffer.create(256)
	local last = 0
	for row = 0, down - 1 do
		for column = 0, across - 1 do
			local i = row * across + column
			-- the mean of the block is told as the step from the one before, in two bytes
			last += readu8(raw, from + i) + readi8(raw, from + n + i) * 256
			local flat = true
			fill(block, 0, 0)
			writef32(block, 0, last * readu8(raw, table_))
			for k = 1, 63 do
				local x = readi8(raw, from + (k + 1) * n + i)
				if x ~= 0 then
					flat = false
					writef32(block, ZIGZAG[k + 1] * 4, x * readu8(raw, table_ + k))
				end
			end
			local at = row * 8 * w + column * 8
			if flat then
				local v = math.clamp(floor(readf32(block, 0) / 8 + 128.5), 0, 255)
				for y = 0, 7 do
					fill(out, at + y * w, v, 8)
				end
			else
				for y = 0, 224, 32 do
					turn(block, y, 4)
				end
				for x = 0, 28, 4 do
					turn(block, x, 32)
				end
				for y = 0, 7 do
					for x = 0, 7 do
						local v = floor(readf32(block, y * 32 + x * 4) + 128.5)
						writeu8(out, at + y * w + x, if v < 0 then 0 elseif v > 255 then 255 else v)
					end
				end
			end
		end
		breathe()
	end
	return out, from + n * 65
end

function Photo.open(raw: buffer, breathe: (() -> ())?, grey: boolean?): (buffer, number, number)
	assert(readu8(raw, 0) == Photo.VERSION, "picture: packed by another version of scripts/start/pack.py")
	local rest: () -> () = breathe or function() end
	local w, h = Photo.size(raw)
	local half, high = w // 2, h // 2
	local light, blue, red, at
	light, at = plane(raw, Photo.HEAD, 8, w, h, rest)
	blue, at = plane(raw, at, 72, half, high, rest)
	red = plane(raw, at, 72, half, high, rest)
	local a = if grey then Photo.GREY.light else 1
	local c = if grey then Photo.GREY.light * Photo.GREY.colour else 1
	local out = buffer.create(w * h * 4)
	for y = 0, h - 1 do
		-- the colour between two of its pixels is mixed, otherwise a red edge gets steps
		local cy = (y + 0.5) / 2 - 0.5
		local y0 = if cy < 0 then 0 else floor(cy)
		local y1 = if y0 + 1 < high then y0 + 1 else y0
		local fy = if cy < 0 then 0 else cy - y0
		local r0, r1 = y0 * half, y1 * half
		for x = 0, w - 1 do
			local x0 = if x % 2 == 1 then x // 2 else x // 2 - 1
			local fx = if x % 2 == 1 then 0.25 else 0.75
			local x1 = x0 + 1
			if x0 < 0 then
				x0 = 0
			end
			if x1 >= half then
				x1 = half - 1
			end
			local k00, k01, k10, k11 = (1 - fx) * (1 - fy), fx * (1 - fy), (1 - fx) * fy, fx * fy
			local u = (
				readu8(blue, r0 + x0) * k00
				+ readu8(blue, r0 + x1) * k01
				+ readu8(blue, r1 + x0) * k10
				+ readu8(blue, r1 + x1) * k11
				- 128
			) * c
			local v = (
				readu8(red, r0 + x0) * k00
				+ readu8(red, r0 + x1) * k01
				+ readu8(red, r1 + x0) * k10
				+ readu8(red, r1 + x1) * k11
				- 128
			) * c
			local l = readu8(light, y * w + x) * a + 0.5
			local r, g, b = l + 1.402 * v, l - 0.344136 * u - 0.714136 * v, l + 1.772 * u
			local i = (y * w + x) * 4
			writeu8(out, i, if r < 0 then 0 elseif r > 255 then 255 else floor(r))
			writeu8(out, i + 1, if g < 0 then 0 elseif g > 255 then 255 else floor(g))
			writeu8(out, i + 2, if b < 0 then 0 elseif b > 255 then 255 else floor(b))
			writeu8(out, i + 3, 255)
		end
		if y % 8 == 7 then
			rest()
		end
	end
	return out, w, h
end

return Photo
