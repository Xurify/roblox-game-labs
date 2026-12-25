--!nocheck
-- What EncodingService does in Roblox: Base64 and Zstd, for the specs of the packed pictures
local serde = require("@lune/serde")
local ALPHABET = "ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789+/"
local VALUE = {}
for i = 1, 64 do
	VALUE[string.byte(ALPHABET, i)] = i - 1
end

return function(text: string): buffer
	local tail = if string.sub(text, -2) == "==" then 2 elseif string.sub(text, -1) == "=" then 1 else 0
	local n = #text // 4 * 3
	local out = buffer.create(n)
	local at = 0
	for i = 1, #text, 4 do
		local a, b, c, d = string.byte(text, i, i + 3)
		local v = VALUE[a] * 262144 + VALUE[b] * 4096 + (VALUE[c] or 0) * 64 + (VALUE[d] or 0)
		buffer.writeu8(out, at, v // 65536)
		buffer.writeu8(out, at + 1, v // 256 % 256)
		buffer.writeu8(out, at + 2, v % 256)
		at += 3
	end
	return buffer.fromstring(serde.decompress("zstd", buffer.readstring(out, 0, n - tail)))
end
