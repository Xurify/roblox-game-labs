--!strict
-- AlbumStand: the photo album lying open in the hall, always at your last photo.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")

local Client = script.Parent.Parent
local Felt = require(Client.UI.Felt)
local Names = require(Client.UI.Names)
local Photo = require(Client.UI.Photo)

local AlbumStand = {}
local CF, ANG = CFrame.new, CFrame.Angles
local off = UDim2.fromOffset
local K = 1.15 -- the stand is placed a little larger than it was sculpted
local shown = ""
local gui: SurfaceGui? = nil

local function sheet(): SurfaceGui?
	if gui then
		return gui
	end
	local stand: BasePart? = nil
	for _, s in CollectionService:GetTagged("PP_HallStall") do
		if s:IsA("BasePart") and s:GetAttribute("Page") == "Album" then
			stand = s
		end
	end
	if not stand then
		return nil
	end
	local floor = stand.CFrame * CF(0, -stand.Size.Y / 2, 0)
	local p = Instance.new("Part")
	p.Name = "AlbumPages"
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Transparency = 1
	p.Size = Vector3.new(10 * K, 0.05, 6 * K)
	p.CFrame = floor * CF(0, 5.6 * K, 0) * ANG(math.rad(38), 0, 0) * CF(0, 1.16 * K, -0.1 * K)
	p.Parent = workspace
	local g = Instance.new("SurfaceGui")
	g.Name = "AlbumPages"
	g.Face = Enum.NormalId.Top
	g.SizingMode = Enum.SurfaceGuiSizingMode.PixelsPerStud
	g.PixelsPerStud = 60
	g.LightInfluence = 0.25
	g.Adornee = p
	g.ResetOnSpawn = false
	g.Parent = Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	gui = g
	return g
end

-- Left page: the photo. Right page: which toy, how close, how many so far.
function AlbumStand.set(p: any)
	local kind = tostring(p.lastPhoto or "")
	local shot = p.photos and p.photos[kind]
	local count = 0
	for _ in p.photos or {} do
		count += 1
	end
	local sig = kind .. tostring(shot and shot.d) .. "/" .. count
	if sig == shown then
		return
	end
	local g = sheet()
	if not g then
		return
	end
	shown = sig
	for _, c in g:GetChildren() do
		c:Destroy()
	end
	local W, H = 690, 414
	local all = Felt.box(g, "Pages", off(W, H))
	if shot then
		local print = Photo.print(all, 270, shot.shot, nil, true)
		print.frame.Position = off(34, 74)
		print.frame.Rotation = -4
		Felt.text(
			all,
			Names.toy(kind),
			50,
			Felt.Ink,
			{ font = Felt.Display, position = off(372, 84), size = off(290, 58), fit = true }
		)
		Felt.text(
			all,
			string.format("%.1f m", tonumber(shot.d) or 0),
			84,
			Felt.Berry,
			{ font = Felt.Hand, position = off(372, 146), size = off(290, 96) }
		)
		Felt.text(
			all,
			string.format("%d of %d photos", count, p.kinds or 24),
			36,
			Felt.Ink,
			{ position = off(372, 256), size = off(290, 44) }
		)
	else
		local empty = Felt.box(all, "Empty", off(250, 230), off(46, 82))
		Photo.corners(empty, 250, 230, Felt.Violet)
		Felt.text(
			all,
			"Your closest shaves go here",
			46,
			Felt.Ink,
			{ position = off(372, 100), size = off(290, 180), wrap = true }
		)
	end
end

return AlbumStand
