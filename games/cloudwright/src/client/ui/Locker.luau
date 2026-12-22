--!strict
-- The paint locker: your ship on trestles, pots of colour, and the looks you have saved.
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Art = require(script.Parent.Parent.Art)
local Icons = require(script.Parent.Parent.Kit.Icons)
local Motion = require(script.Parent.Parent.Kit.Motion)
local Sfx = require(script.Parent.Parent.Kit.Sfx)
local ShipArt = require(script.Parent.Parent.ShipArt)
local Look = require(script.Parent.Look)
local Market = require(script.Parent.Market)
local ShipView = require(script.Parent.ShipView)
local Shipyard = require(script.Parent.Shipyard)

local Remotes = ReplicatedStorage:WaitForChild("Remotes", 10) :: Folder
local Intent = Remotes:WaitForChild("Intent", 10) :: RemoteEvent

local Locker = {}

local C = Color3.fromRGB
local W, H = 930, 640
local KINDS = { "Hull", "Rig", "Engine", "Cannons", "Winch" }
local FIRST = { "Merry", "Brave", "Lucky", "Wild", "Silver", "Old", "Quiet", "Bold" }
local SECOND = { "Heron", "Comet", "Lantern", "Petrel", "Kestrel", "Marigold", "Tempest", "Finch" }

local function shipName(): string
	return FIRST[math.random(#FIRST)] .. " " .. SECOND[math.random(#SECOND)]
end

function Locker.make(frame: Frame): any
	local state: any = nil
	local hull, sail = 1, 1 -- what is on the trestles right now
	local touched = false
	local shownKey = ""
	local view: any = nil

	Shipyard.paper(frame, W, H)
	local stage = Look.box(frame, W, H)
	stage.ZIndex = 2
	local over = Look.box(frame, W, H)
	over.ZIndex = 4
	Look.at(Look.title(over, "Paint locker", 46, C(240, 250, 240)), 40, 22, 560, 56)
	local hint = Look.text(over, "Try any colour. Your ship keeps its paint until you say so.", 21, C(190, 224, 220))
	Look.at(hint, 42, 80, 250, 100)
	hint.TextWrapped = true
	hint.TextYAlignment = Enum.TextYAlignment.Top

	local card = Look.box(frame, 490, H, UDim2.fromOffset(950, 0))
	card.ZIndex = 3
	Look.panel(card, "note", 490, H)
	local body = Look.box(card, 490, H)
	body.ZIndex = 2

	local pots: { [string]: { [number]: any } } = { hull = {}, sail = {} }
	local rings: { [string]: Frame } = {}
	local wear: any = nil
	local saves = Look.box(body, 490, 210, UDim2.fromOffset(0, 402))
	local savesKey = ""

	local function preview(kick: boolean)
		if not view or not state then
			return
		end
		local loadout: any = {}
		local key = hull .. "_" .. sail
		for _, k in KINDS do
			loadout[k] = (state.loadout and state.loadout[k]) or 1
			key ..= loadout[k]
		end
		if key ~= shownKey then
			shownKey = key
			view.set(loadout, hull, sail, function()
				if kick then
					view.kick()
				end
			end)
		end
	end

	local function draw()
		local style = state and state.style or { hull = 1, sail = 1 }
		local own = state and state.purchases or {}
		for which, ring in rings do
			local at = pots[which][if which == "hull" then hull else sail]
			if at then
				Motion.spring(ring, { Position = at.Position }, 6, 0.7)
			end
		end
		local same = style.hull == hull and style.sail == sail
		local premium = (hull == 99 and not own.hullAurora) or (sail == 99 and not own.sailEmber)
		wear.set(
			if same then "Wearing this" elseif premium then "Unlock and paint" else "Paint the ship",
			if same then "off" elseif premium then "brass" else "red",
			not same
		)
	end

	local function row(which: string, title: string, y: number, n: number, colorOf: (number) -> Color3)
		Look.at(Look.title(body, title, 32, Art.Ink), 34, y, 300, 42)
		local ring = Look.box(body, 64, 74, UDim2.fromOffset(62, y + 82), Vector2.new(0.5, 0.5))
		local c = Instance.new("UICorner")
		c.CornerRadius = UDim.new(0, 16)
		c.Parent = ring
		ring.BackgroundTransparency = 0.75
		ring.BackgroundColor3 = Art.Copper
		local s = Instance.new("UIStroke")
		s.Color = Art.Red
		s.Thickness = 3
		s.Parent = ring
		rings[which] = ring
		for i = 1, n + 1 do
			local id = if i > n then 99 else i
			local p: any = Market.pot(body, colorOf(id), 50, UDim2.fromOffset(62 + (i - 1) * 61, y + 82))
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.ZIndex = 3
			pots[which][id] = p
			local hit = Instance.new("ImageButton")
			hit.Name = string.format("Pot_%s_%d", which, id)
			hit.BackgroundTransparency = 1
			hit.ImageTransparency = 1
			hit.Size = UDim2.fromOffset(61, 74)
			hit.AnchorPoint = Vector2.new(0.5, 0.5)
			hit.Position = UDim2.fromScale(0.5, 0.5)
			hit.ZIndex = 6
			hit.Parent = p
			hit.MouseEnter:Connect(function()
				Motion.spring(Motion.scaleOf(p), { Scale = 1.14 }, 7, 0.55)
			end)
			hit.MouseLeave:Connect(function()
				Motion.spring(Motion.scaleOf(p), { Scale = 1 }, 7, 0.7)
			end)
			hit.Activated:Connect(function()
				touched = true
				if which == "hull" then
					hull = id
				else
					sail = id
				end
				Sfx.play("splat", { vol = 0.6 })
				draw()
				preview(true)
			end)
			if id == 99 then
				local spark = Icons.make(p, "star", 20, Art.Gold)
				spark.AnchorPoint = Vector2.new(0.5, 0.5)
				spark.Position = UDim2.new(1, -4, 0, 6)
				spark.ZIndex = 5
				Look.rim(spark, Art.TimberDark, 2.5)
			end
		end
	end
	row("hull", "Hull", 20, #Config.Styles.HullColors, ShipArt.hullColor)
	row("sail", "Balloon and sails", 146, #Config.Styles.SailColors, ShipArt.sailColor)

	wear = Look.button(body, {
		name = "Wear",
		text = "Paint the ship",
		w = 420,
		h = 64,
		kind = "red",
		icon = "paint-bucket",
		size = 26,
		pos = UDim2.fromOffset(35, 280),
		sound = "splat",
		click = function()
			local own = state and state.purchases or {}
			if hull == 99 and not own.hullAurora then
				Intent:FireServer("buyShop", { id = "hullAurora" })
			end
			if sail == 99 and not own.sailEmber then
				Intent:FireServer("buyShop", { id = "sailEmber" })
			end
			Intent:FireServer("setStyle", { hull = hull, sail = sail })
			touched = false
			if view then
				view.kick()
			end
		end,
	})

	Look.at(Look.title(body, "Saved ships", 32, Art.Ink), 34, 358, 300, 42)

	local function chip(parent: Instance, w: number, h: number, y: number, r: UDim, color: Color3)
		local f = Look.box(parent, w, h, UDim2.new(0.5, 0, 0.5, y), Vector2.new(0.5, 0.5))
		f.BackgroundTransparency = 0
		f.BackgroundColor3 = color
		f.ZIndex = 4
		local c = Instance.new("UICorner")
		c.CornerRadius = r
		c.Parent = f
	end

	local function drawSaves()
		local list = state.blueprints or {}
		local slots = tonumber(state.slots) or Config.Economy.HangarSlotsFree
		local key = tostring(slots)
		for _, b in list do
			key ..= b.name .. b.hull .. b.sail
		end
		if key == savesKey then
			return
		end
		savesKey = key
		saves:ClearAllChildren()
		local more = slots < Config.Economy.HangarSlotsMax
		local total = slots + (if more then 1 else 0)
		-- Three cards fit, so show the newest saved ones and the next free berth.
		local first = math.clamp(#list - 1, 1, math.max(1, total - 2))
		for n = 1, 3 do
			local i = first + n - 1
			local b = list[i]
			local spot = { w = 134, h = 124, pos = UDim2.fromOffset(35 + (n - 1) * 143, 4) }
			if b then
				local face = Look.button(saves, {
					name = "Load" .. i,
					text = "",
					w = spot.w,
					h = spot.h,
					kind = "sail",
					sound = "stow",
					pos = spot.pos,
					click = function()
						touched = false
						Intent:FireServer("loadBlueprint", { index = i })
					end,
				}).face
				chip(face, 78, 36, -30, UDim.new(1, 0), ShipArt.sailColor(b.sail))
				chip(face, 62, 16, 2, UDim.new(0.5, 0), ShipArt.hullColor(b.hull))
				local nm = Look.text(face, b.name, 18, Art.Ink, true)
				nm.AnchorPoint = Vector2.new(0.5, 0.5)
				nm.Position = UDim2.new(0.5, 0, 0.5, 34)
				nm.Size = UDim2.fromOffset(122, 40)
				nm.TextWrapped = true
				nm.ZIndex = 4
				Look.centre(nm)
			elseif i <= slots then
				Look.button(saves, {
					name = "SaveShip",
					text = "Save this",
					w = spot.w,
					h = spot.h,
					kind = "teal",
					size = 20,
					sound = "stow",
					pos = spot.pos,
					click = function()
						Intent:FireServer("saveBlueprint", { name = shipName() })
					end,
				})
			elseif i == slots + 1 and more then
				Look.button(saves, {
					name = "MoreBerths",
					text = "Add berth",
					w = spot.w,
					h = spot.h,
					kind = "brass",
					size = 20,
					pos = spot.pos,
					click = function()
						Intent:FireServer("buyShop", { id = "slot" })
					end,
				})
			end
		end
		Look.button(saves, {
			name = "Publish",
			text = string.format("Sell this look, +%d a sale", Config.Economy.BlueprintRoyalty),
			w = 420,
			h = 58,
			kind = "teal",
			icon = "building-store",
			size = 21,
			pos = UDim2.fromOffset(35, 146),
			sound = "bell",
			click = function()
				Intent:FireServer("publishBlueprint", { name = shipName() })
			end,
		})
	end

	view = ShipView.new(stage)
	view.pose(56, 7, 1.02, Vector3.new(0, 7.5, 0))

	return {
		frame = frame,
		update = function(s: any)
			state = s
			if not touched then
				local style = s.style or { hull = 1, sail = 1 }
				hull, sail = style.hull, style.sail
			end
			draw()
			drawSaves()
			preview(false)
		end,
		shown = function(on: boolean)
			view.live = on
			if on then
				touched = false
			end
		end,
	}
end

return Locker
