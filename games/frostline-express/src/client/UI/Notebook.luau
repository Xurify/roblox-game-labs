--!strict
-- Notebook: the regulars, one page each, filled in only by what you have seen yourself. It lives in the casebook as a
-- second ribbon, and the hearing cards borrow from it.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Sfx = require(Kit.Sfx)
local Config = require(ReplicatedStorage.Shared.Config)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Hud = require(script.Parent.Hud)
local P = Look.P

local Notebook = {}

local INK = P.Ink
local FADED = Color3.fromRGB(124, 96, 74)
local RED = Color3.fromRGB(176, 42, 44)
local pane: Frame?
local grid: Frame
local page: Frame
local tally: TextLabel
local picked = ""
local drawn = ""

local function solid(parent: Instance, color: Color3, props: Look.Props): Frame
	local f = Look.frame(parent, props)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	return f
end

-- What you know about a regular: nil until you have shared a train.
function Notebook.of(cast: string?): any
	local book = Bus.prof and Bus.prof.notebook
	return if book and cast then book[cast] else nil
end

function Notebook.known(): (number, number)
	local met, habits = 0, 0
	for _, c in Config.Cast do
		local p = Notebook.of(c.id)
		if p then
			met += 1
			habits += if p.habit then 1 else 0
		end
	end
	return met, habits
end

-- One line for a hearing card. Evidence, never proof: habits show in honest crew too.
function Notebook.tonight(c: any): (string?, number)
	local n = c.habits or 0
	local p = Notebook.of(c.cast)
	if n == 0 then
		return nil, 0
	end
	return `{if p and p.habit then p.habit else "Odd habit"}, {if n == 1
		then "once"
		elseif n == 2 then "twice"
		else n .. " times"}`,
		n
end

local function aboard(id: string): any
	for _, c in if Bus.snap then Bus.snap.crew else {} do
		if c.cast == id then
			return c
		end
	end
	return nil
end

local function photo(parent: Instance, c: any, met: boolean, at: UDim2, size: UDim2, zoom: number)
	local rgb = Config.CoatRGB[c.coat]
	local coat = if rgb then Color3.new(rgb[1], rgb[2], rgb[3]) else P.Velvet
	local face = solid(parent, if met then coat:Lerp(P.Ink, 0.4) else Color3.fromRGB(60, 44, 40), {
		Position = at,
		Size = size,
		ClipsDescendants = true,
	})
	Look.round(face, 5)
	Look.line(face, P.Ink, 2)
	Look.fade(face, Color3.new(1, 1, 1), Color3.fromRGB(120, 116, 140))
	if met then
		task.defer(Hud.portrait, face, { name = c.id, coatId = c.coat }, zoom)
	else
		Look.text(face, "?", 47, Color3.fromRGB(150, 118, 96), {
			FontFace = Look.Display,
			Size = UDim2.fromScale(1, 1),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
	end
end

local function big(parent: Instance, x: number, n: number, under: string, color: Color3)
	local t = Look.text(parent, tostring(n), 58, color, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(x, 262),
		Size = UDim2.fromOffset(200, 66),
	})
	Motion.pop(t, 0.35)
	Look.text(parent, under, 21, FADED, { Position = UDim2.fromOffset(x, 326), Size = UDim2.fromOffset(200, 26) })
end

local function open(id: string)
	picked = id
	page:ClearAllChildren()
	local c = Config.CastById[id]
	if not c then
		return
	end
	local p = Notebook.of(id)
	photo(page, c, p ~= nil, UDim2.fromOffset(0, 8), UDim2.fromOffset(186, 226), 2)
	Look.text(page, if p then c.id else "A stranger", 47, INK, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(210, 8),
		Size = UDim2.fromOffset(250, 58),
	})
	Look.text(page, if p then c.known else "with one odd habit", 25, FADED, {
		FontFace = Look.Italic,
		Position = UDim2.fromOffset(212, 66),
		Size = UDim2.fromOffset(250, 32),
	})
	local now = p ~= nil and aboard(id)
	local where = if now
		then (if Bus.snap.phase == "Depot" then "Waiting on the platform" else "On this train now")
		elseif p then "Not on this train"
		else "You have not met yet"
	Look.icon(page, if now then "bell" else "moon", 26, if now then RED else FADED, {
		Position = UDim2.fromOffset(212, 118),
	})
	Look.text(page, where, 21, if now then RED else FADED, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(246, 116),
		Size = UDim2.fromOffset(220, 30),
	})
	if not p then
		Look.text(
			page,
			"Twelve regulars ride this line. Finish a voyage with one and their page starts to fill.",
			21,
			INK,
			{
				FontFace = Look.Italic,
				Position = UDim2.fromOffset(0, 262),
				Size = UDim2.fromOffset(440, 60),
				TextWrapped = true,
			}
		)
		return
	end
	big(page, 0, p.trains, if p.trains == 1 then "train together" else "trains together", INK)
	big(page, 224, p.guilty, if p.guilty == 1 then "time guilty" else "times guilty", if p.guilty > 0 then RED else INK)
	solid(page, FADED, { Position = UDim2.fromOffset(0, 366), Size = UDim2.fromOffset(450, 2) })
	Look.icon(page, "eye", 44, if p.habit then RED else FADED, { Position = UDim2.fromOffset(0, 388) })
	local need = Config.CaseFile.TellKnown
	Look.text(page, if p.habit then p.habit else "No habit written down", 27, if p.habit then INK else FADED, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(60, 380),
		Size = UDim2.fromOffset(390, 36),
	})
	Look.text(
		page,
		if p.habit
			then `Seen {p.tells} times. The guilty do it far more often.`
			elseif p.tells > 0 then `Seen {p.tells} of the {need} times it takes to be sure.`
			else "Stand near and watch. Everyone has one habit.",
		21,
		FADED,
		{ Position = UDim2.fromOffset(60, 416), Size = UDim2.fromOffset(400, 28) }
	)
	Look.text(page, "Every train deals the roles afresh. The past proves nothing.", 20, FADED, {
		FontFace = Look.Italic,
		Position = UDim2.fromOffset(0, 474),
		Size = UDim2.fromOffset(450, 54),
		TextWrapped = true,
	})
end

function Notebook.refresh()
	if not pane or not pane.Visible then
		return
	end
	local key = ""
	for _, c in Config.Cast do
		local p = Notebook.of(c.id)
		key ..= if p then `{p.trains}.{p.guilty}.{p.tells}{if aboard(c.id) then "a" else ""},` else ","
	end
	if key == drawn then
		return
	end
	drawn = key
	local met, habits = Notebook.known()
	tally.Text = `{met} of {#Config.Cast} met, {habits} habits known`
	grid:ClearAllChildren()
	for i, c in Config.Cast do
		local p = Notebook.of(c.id)
		local col, row = (i - 1) % 4, (i - 1) // 4
		local b = Look.button(grid, nil, {
			Position = UDim2.fromOffset(col * 117, row * 164),
			Size = UDim2.fromOffset(108, 156),
		}, function()
			Sfx.play("page")
			open(c.id)
		end)
		photo(b, c, p ~= nil, UDim2.fromOffset(3, 4), UDim2.fromOffset(102, 116), 2)
		Look.text(b, if p then c.id else "", 20, INK, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(0, 124),
			Size = UDim2.new(1, 0, 0, 26),
			TextXAlignment = Enum.TextXAlignment.Center,
		})
		if p and p.habit then
			local badge =
				solid(b, RED, { Position = UDim2.fromOffset(74, 90), Size = UDim2.fromOffset(36, 36), ZIndex = 4 })
			Look.round(badge)
			Look.line(badge, P.Cream, 2)
			Look.icon(badge, "eye", 22, P.Cream, {
				AnchorPoint = Vector2.new(0.5, 0.5),
				Position = UDim2.fromScale(0.5, 0.5),
				ZIndex = 5,
			})
		end
	end
	if picked == "" then
		-- open on whoever you know best
		local best, most = Config.Cast[1].id, -1
		for _, c in Config.Cast do
			local p = Notebook.of(c.id)
			local w = if p then p.trains + p.tells * 3 + (if aboard(c.id) then 1 else 0) else -1
			if w > most then
				best, most = c.id, w
			end
		end
		picked = best
	end
	open(picked)
end

function Notebook.show(on: boolean)
	if pane then
		pane.Visible = on
		Notebook.refresh()
	end
end

-- Lays both pages on an open casebook.
function Notebook.build(body: Frame): Frame
	local f = Look.frame(body, { Size = UDim2.fromScale(1, 1), Visible = false })
	pane = f
	Look.text(f, "The regulars", 36, INK, {
		FontFace = Look.Display,
		Position = UDim2.fromOffset(56, 38),
		Size = UDim2.fromOffset(300, 44),
	})
	tally = Look.text(f, "", 20, FADED, {
		FontFace = Look.Italic,
		Position = UDim2.fromOffset(276, 48),
		Size = UDim2.fromOffset(240, 30),
		TextXAlignment = Enum.TextXAlignment.Right,
	})
	solid(f, FADED, { Position = UDim2.fromOffset(56, 84), Size = UDim2.fromOffset(460, 2) })
	grid = Look.frame(f, { Position = UDim2.fromOffset(52, 100), Size = UDim2.fromOffset(470, 500) })
	page = Look.frame(f, { Position = UDim2.fromOffset(616, 44), Size = UDim2.fromOffset(460, 560) })
	return f
end

return Notebook
