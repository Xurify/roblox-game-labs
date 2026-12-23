--!strict
-- Front door to the interface: flight instruments, prompts, notes and the captain's table.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Config = require(ReplicatedStorage.Shared.Config)

local Art = require(script.Parent.Art)
local ChaseCam = require(script.Parent.ChaseCam)
local Fx = require(script.Parent.Fx)
local Input = require(script.Parent.Input)
local Motion = require(script.Parent.Kit.Motion)
local Sfx = require(script.Parent.Kit.Sfx)
local ShipCarry = require(script.Parent.ShipCarry)
local Chart = require(script.Parent.ui.Chart)
local Flight = require(script.Parent.ui.Flight)
local Locker = require(script.Parent.ui.Locker)
local Logbook = require(script.Parent.ui.Logbook)
local Look = require(script.Parent.ui.Look)
local Market = require(script.Parent.ui.Market)
local Notes = require(script.Parent.ui.Notes)
local Page = require(script.Parent.ui.Page)
local Prompts = require(script.Parent.ui.Prompts)
local Shipyard = require(script.Parent.ui.Shipyard)
local Sounds = require(script.Parent.Sounds)
local Table = require(script.Parent.ui.Table)

local Hud = {
	onPresent = function() end,
}

local latest: { [string]: any } = {}
local onStage = false -- the title is over and the captain has the ship

-- The server names a mutation by id in some places and by its proper name in others.
local function rarity(mutation: any): any
	for _, m in Config.Mutations.List do
		if m.id == mutation or m.name == mutation then
			return m
		end
	end
	return nil
end

local function tint(mutation: any): Color3
	local m = rarity(mutation)
	return if m then Art.Mutation[m.id] else Color3.fromRGB(214, 156, 98)
end

local function screenOf(at: Vector3?): Vector2
	local cam = Workspace.CurrentCamera
	if not cam then
		return Vector2.zero
	end
	local view = cam.ViewportSize
	if at then
		local p, front = cam:WorldToViewportPoint(at)
		if front then
			return Vector2.new(math.clamp(p.X, 0, view.X), math.clamp(p.Y, 0, view.Y))
		end
	end
	return view / 2
end

local function stowed(payload: any)
	if payload.crate == false then
		return
	end
	local color = tint(payload.mutation)
	local cf = ShipCarry.read()
	Notes.fly(
		function(parent)
			return Look.crate(parent, 46, color)
		end,
		screenOf(if cf then cf.Position else nil),
		Flight.holdPoint(),
		0.45,
		function()
			Flight.stow(color)
		end
	)
	if payload.mutation then
		local name = payload.mutation
		local mult = tonumber(payload.mult) or 1
		local m = rarity(payload.mutation)
		if m then
			name = m.name
			mult = m.mult
		end
		Notes.rare(name, (Config.MaterialNames :: any)[payload.material] or "Salvage", mult, color)
	end
end

-- The page is the one thing on screen while it is up: tags and pennants wait behind it.
local function turnPage(info: any)
	Table.close()
	Notes.quiet = true
	Notes.guide(nil)
	Notes.dropPlace()
	Prompts.show(false)
	local ship = ShipCarry.read()
	info.here = if ship then ship.Position else nil
	Page.open(info)
end

local function banked(payload: any)
	local page = payload.page or {}
	local gleam = tonumber(payload.gleam) or 0
	local up = (tonumber(payload.rank) or 1) > (tonumber(payload.oldRank) or 1)
	Flight.unload(function(from, i)
		for _ = 1, 3 do
			task.delay(math.random() * 0.12, function()
				Notes.fly(
					function(parent)
						return Look.coin(parent, 30)
					end,
					from,
					Flight.pursePoint(),
					0.55 + math.random() * 0.2,
					function()
						Sfx.play("coin", { vol = 0.6, step = i })
					end,
					true
				)
			end)
		end
	end, gleam)
	-- The harbour has its moment first: bell, cheer, coins. Then the page.
	task.delay(0.95, function()
		if up then
			Motion.kickFov(4)
		end
		turnPage({
			title = tostring(payload.dockName or "Haven"),
			crates = tonumber(page.crates) or 0,
			gleam = gleam,
			page = page,
			rank = if up then payload.rank else nil,
			unlocks = payload.unlocks,
			fit = if page.first or not page.next then Shipyard.fits(latest) else nil,
		})
	end)
end

local function voyaged(page: any)
	task.delay(0.9, function()
		turnPage({ title = "Lost", crates = tonumber(page.crates) or 0, gleam = 0, page = page, fee = page.fee })
	end)
end

local function lanterned(payload: any)
	local at = Vector3.new(tonumber(payload.x) or 0, tonumber(payload.y) or 0, tonumber(payload.z) or 0)
	if payload.stage == "left" then
		Sounds.lantern("left")
		Fx.burst(at, { color = Color3.fromRGB(255, 214, 130), n = 26, size = 1.8, speed = 20, life = 1.6, light = 1 })
		Notes.say("Your lantern burns here. Salvage drifts to its light", Art.Cream)
	elseif payload.stage == "home" then
		local n = tonumber(payload.crates) or 0
		Sounds.lantern("home")
		Motion.kickFov(3)
		Fx.burst(at, { color = Color3.fromRGB(255, 214, 130), n = 40, size = 2.4, speed = 34, life = 1.4, light = 1 })
		for i = 1, tonumber(payload.stowed) or 0 do
			task.delay(0.12 + i * 0.16, function()
				Notes.fly(
					function(parent)
						return Look.crate(parent, 50, Art.Copper)
					end,
					screenOf(at),
					Flight.holdPoint(),
					0.5,
					function()
						Flight.stow(Color3.fromRGB(214, 156, 98))
						Sfx.play("stow")
					end
				)
			end)
		end
		local words = if n == 0
			then "Your lantern is home. It had gathered nothing yet"
			elseif n == 1 then "Your lantern brought 1 crate"
			else string.format("Your lantern brought %d crates", n)
		if n > 0 and type(payload.who) == "string" and payload.who ~= "" then
			words ..= string.format(", worth %d%% more", tonumber(payload.bonus) or 0)
		end
		Notes.say(words, Art.Cream)
	elseif payload.stage == "flame" then
		Sounds.lantern("flame")
		Notes.say(tostring(payload.name) .. " passed your lantern and left a flame", Art.Cream)
	elseif payload.stage == "news" then
		-- First the light itself, then the line.
		task.spawn(function()
			while not onStage do
				task.wait(0.2)
			end
			task.wait(1.6)
			ChaseCam.look(at)
			task.wait(0.9)
			local crates, flames = tonumber(payload.crates) or 0, tonumber(payload.flames) or 0
			Notes.lantern(crates, flames, tostring(payload.who or ""), tonumber(payload.bonus) or 0, function()
				Sounds.lantern("flame")
			end)
			task.wait(4)
			ChaseCam.look(nil)
		end)
	end
end

function Hud.toggleTab(tab: string?)
	if onStage then
		if Page.isOpen() then
			Page.close(true)
		end
		Table.open(if tab == "bazaar" then "market" elseif tab == "hangar" or not tab then "yard" else tab)
	end
end

function Hud.close()
	if Page.isOpen() then
		Page.close()
		return
	end
	Table.close()
end

-- H puts the desk away from any tab, and brings the shipyard up when there is none.
function Hud.toggleDesk()
	if Table.isOpen() then
		Table.close()
	else
		Hud.toggleTab("hangar")
	end
end

function Hud.isOpen(): boolean
	return Table.isOpen() or Page.isOpen()
end

-- When the winch last came back empty.
local emptyAt = -math.huge

function Hud.announce(text: string, color: Color3?)
	if text:sub(1, 16) == "Nothing in reach" then
		-- Said once. A captain who keeps pulling gets a soft click and a shake of the rope corners, and the
		-- words only come back after ten seconds without an empty pull.
		Prompts.miss()
		local again = os.clock() - emptyAt < 10
		emptyAt = os.clock()
		if again then
			Sfx.play("slack")
			return
		end
	end
	Notes.say(text, color)
end

function Hud.updateState(state: { [string]: any })
	if state.sinking and not latest.sinking then
		-- Going down: put the desk away and let the captain see it.
		Table.close()
		Sfx.play("sunk")
		Motion.shake(0.4)
	end
	latest = state
	Flight.update(state)
	Prompts.update(state)
	Table.update(state)
	Table.flag("log", Logbook.waiting(state))
end

function Hud.updateMarket(market: { [string]: any })
	Table.market(market)
end

-- Called once the title has lifted.
function Hud.present()
	onStage = true
	Flight.show(true)
	Prompts.show(true)
	Notes.resume()
	Input.showTouch(true)
	Hud.onPresent()
end

function Hud.presented(): boolean
	return onStage
end

function Hud.start()
	Players.LocalPlayer:WaitForChild("PlayerGui", 10)
	Look.prepare()
	Flight.start()
	Prompts.start()
	Input.aim = Prompts.aim
	Notes.start()
	Table.add("yard", "Shipyard", "hammer-code", Shipyard.make)
	Table.add("chart", "Chart", "compass", Chart.make)
	Table.add("market", "Market", "shopping-basket", Market.make)
	Table.add("log", "Logbook", "book-open", Logbook.make)
	Table.add("paint", "Paints", "paint-bucket", Locker.make)
	Table.start()
	Flight.onSatchel = function()
		Hud.toggleTab("hangar")
	end
	Fx.onStow = stowed
	Fx.onCharted = function(payload: any)
		Notes.place(tostring(payload.name or ""), tonumber(payload.gleam) or 0)
	end
	Fx.onBank = banked
	Fx.onVoyage = voyaged
	Fx.onLantern = lanterned
	Page.start()
	Page.onClose = function()
		if not Table.isOpen() then
			Notes.resume()
			Prompts.show(onStage)
		end
	end
	Page.onYard = function()
		Hud.toggleTab("hangar")
	end
	Page.onSail = function(to: any)
		-- A real place: the compass takes it, the bell rings and the ship is under way.
		Flight.course = {
			id = if to.kind == "lantern" then "lantern" else "voyage",
			name = to.name,
			x = to.x,
			z = to.z,
		}
		Input.sailTo(Vector3.new(to.x, to.y, to.z), 90)
		Sfx.play("castOff")
		Notes.say("Course set: " .. tostring(to.name), Art.Cream)
	end
end

return Hud
