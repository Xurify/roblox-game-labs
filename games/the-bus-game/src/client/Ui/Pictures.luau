--!strict
--[[ Pictures: the finished pictures of the stages, drawn from our own models outside Roblox (scripts/outside/ideas/town.html).
  Pictures.put(label, name)     shows one, now or as soon as it is unpacked. name = "stage2_slim", with "_grey" when it is locked
  Pictures.has(name)            it is there
  Pictures.hurry(names)         unpack these, the first one first ]]
local EncodingService = game:GetService("EncodingService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Canvas = require(script.Parent.Canvas)
local Goods = require(script.Parent.Goods)
local Photo = require(ReplicatedStorage.Shared.Sim.Photo)

local Pictures = {}

-- Uploaded pictures take over as soon as they stand here: stage1_wide = "rbxassetid://..."
local UPLOADED: { [string]: string } = {}

function Pictures.put(label: ImageLabel, name: string)
	local id = UPLOADED[name]
	if id then
		label.ImageContent = Content.fromUri(id)
	else
		Goods.show(label, name)
	end
end
function Pictures.has(name: string): boolean
	return UPLOADED[name] ~= nil or Goods.has(name)
end
function Pictures.hurry(names: { string })
	for i = #names, 1, -1 do
		if not UPLOADED[names[i]] then
			Goods.hurry(names[i])
		end
	end
end

-- packed text to pixels. Nothing in here needs the main thread
local function unpack_(text: string, grey: boolean): (buffer, number, number)
	local packed = EncodingService:Base64Decode(buffer.fromstring(text))
	local raw = EncodingService:DecompressBuffer(packed, Enum.CompressionAlgorithm.Zstd)
	return Photo.open(raw, Canvas.breathe, grey)
end

-- writes all of them down for Goods. A painter on another core unpacks one when somebody asks for it
function Pictures.fill()
	local folder = ReplicatedStorage.Shared:FindFirstChild("Pictures")
	for _, v in if folder then folder:GetChildren() else {} do
		if v:IsA("StringValue") then
			for _, grey in if string.find(v.Name, "_slim") then { false, true } else { false } do
				Goods.photo(v.Name .. (if grey then "_grey" else ""), function(): (buffer, number, number)
					return unpack_(v.Value, grey)
				end)
			end
		end
	end
end

return Pictures
