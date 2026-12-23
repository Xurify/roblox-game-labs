--!strict
-- Lamp: what a left-behind player does. Everyone still aboard, live, with the car they are in; hang one red lamp a leg.
-- The lamp also burns over the suspect's head for the whole train.
local CollectionService = game:GetService("CollectionService")
local UserInputService = game:GetService("UserInputService")
local Net = require(game:GetService("ReplicatedStorage").Shared.Net)
local Kit = script.Parent.Parent.Kit
local Motion = require(Kit.Motion)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Crew = require(script.Parent.Parent.World.Crew)
local Look = require(script.Parent.Look)
local Bus = require(script.Parent.Bus)
local Hud = require(script.Parent.Hud)
local P = Look.P

local Lamp = {}
local CENTER = Enum.TextXAlignment.Center
local W, H, SLOT = 868, 206, 104
local shift = 0
local lampGui: ScreenGui? = nil
local panel: Frame? = nil
local row: Frame? = nil
local lead: TextLabel? = nil
local nextTrain: TextButton? = nil
local playing = false
type Token = { b: TextButton, car: TextLabel, glow: Frame, lamp: Frame, x: number }
local tokens: { [string]: Token } = {}
local order: { string } = {} -- number keys 1 to 9, left to right
local key = ""
local signs: { [string]: BillboardGui } = {}

local function dot(parent: Instance, color: Color3, props: any): Frame
	local f = Look.frame(parent, props)
	f.BackgroundTransparency = 0
	f.BackgroundColor3 = color
	Look.round(f)
	return f
end

local function redLamp(parent: Instance, size: number, props: any): Frame
	props.Size = UDim2.fromOffset(size, size)
	local f = dot(parent, P.Red, props)
	Look.line(f, P.Brass, 3)
	Look.icon(f, "flame", math.floor(size * 0.66), P.Amber, {
		AnchorPoint = Vector2.new(0.5, 0.5),
		Position = UDim2.fromScale(0.5, 0.5),
		ZIndex = (props.ZIndex or 1) + 1,
	})
	return f
end

local function first(name: string): string
	return string.match(name, "(%S+)$") or name
end

local function ensurePanel()
	if panel then
		return
	end
	local canvas, gui = Look.canvas("Lamp", 6)
	lampGui = gui
	gui.Enabled = false
	local createdPanel = Look.plate(canvas, "wood", {
		Name = "SignalLamp",
		AnchorPoint = Vector2.new(0.5, 1),
		Position = UDim2.new(0.5, 0, 1, -14),
		Size = UDim2.fromOffset(W, H),
		Visible = false,
	})
	panel = createdPanel
	lead = Look.text(createdPanel, "", 22, P.Cream, {
		FontFace = Look.Bold,
		Position = UDim2.fromOffset(28, 14),
		Size = UDim2.fromOffset(590, 52),
		TextWrapped = true,
	})
	nextTrain = Look.sign(createdPanel, "signCream", "Next train now", "skip-end-large", P.Ink, {
		Name = "NextTrain",
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -22, 0, 12),
		Size = UDim2.fromOffset(210, 56),
	}, function()
		Bus.act("NextTrain")
		Sfx.play("stamp")
	end)
	row = Look.frame(createdPanel, { Position = UDim2.fromOffset(24, 76), Size = UDim2.fromOffset(820, 122) })
	Screen.onLayout(function()
		if Screen.compact() then
			local u = createdPanel:FindFirstChild("Small") :: UIScale? or Instance.new("UIScale")
			u.Name = "Small"
			u.Scale = 0.68
			shift = -36 -- clear of the Casebook bell
			u.Parent = createdPanel
		end
	end)
end

local function deal(aboard: { any })
	ensurePanel()
	local currentRow = row :: Frame
	for _, t in tokens do
		t.b:Destroy()
	end
	table.clear(tokens)
	table.clear(order)
	local gap = math.min(SLOT + 14, 820 / math.max(1, #aboard))
	local x0 = 410 - gap * #aboard / 2
	for i, c in aboard do
		local b = Look.button(currentRow, nil, {
			Name = "Suspect" .. i,
			Position = UDim2.fromOffset(x0 + (i - 0.5) * gap - SLOT / 2, 0),
			Size = UDim2.fromOffset(SLOT, 122),
		}, function()
			Bus.act("Lamp", c.id)
			Sfx.play("bell")
		end)
		local glow = dot(b, P.Red, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.fromScale(0.5, 0),
			Size = UDim2.fromOffset(70, 70),
			Visible = false,
		})
		local disc = dot(b, Crew.coatColor(c.coatId or 1), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 0, 0, 5),
			Size = UDim2.fromOffset(60, 60),
			ZIndex = 2,
		})
		Look.line(disc, P.Brass, 2)
		task.delay(i * 0.05, function()
			local face = if disc:IsDescendantOf(game) then Hud.portrait(disc, c, 2, 0) else nil
			if face then
				Look.round(face)
				face.ZIndex = 3
			end
		end)
		Look.key(b, tostring(i), {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, -36, 0, 0),
			ZIndex = 5,
		})
		local lamp = redLamp(b, 32, { Position = UDim2.new(0.5, 12, 0, 40), ZIndex = 4, Visible = false })
		Look.text(b, first(c.name), 22, P.Cream, {
			FontFace = Look.Bold,
			Position = UDim2.fromOffset(-6, 70),
			Size = UDim2.new(1, 12, 0, 26),
			TextXAlignment = CENTER,
		})
		local car = Look.text(b, "", 19, P.Amber, {
			Position = UDim2.fromOffset(-6, 95),
			Size = UDim2.new(1, 12, 0, 24),
			TextXAlignment = CENTER,
		})
		order[i] = c.id
		tokens[c.id] = { b = b, car = car, glow = glow, lamp = lamp, x = 0 }
	end
end

-- a red lamp over the head of whoever has been pointed at, for everyone to see
local function hang(s: any)
	local want: { [string]: boolean } = {}
	if s.phase ~= "Ended" and s.phase ~= "Depot" then
		for _, l in s.lamps or {} do
			local c = Bus.crew(l.target)
			if c and c.status == "Active" and l.leg == s.leg then
				want[l.target] = true
			end
		end
	end
	for id, g in signs do
		if not want[id] or not g.Adornee or not g.Adornee:IsDescendantOf(workspace) then
			g:Destroy()
			signs[id] = nil
		end
	end
	for id in want do
		if not signs[id] then
			for _, m in CollectionService:GetTagged("Crew") do
				local root = if m:GetAttribute("CrewId") == id then m:FindFirstChild("HumanoidRootPart") else nil
				if root and root:IsA("BasePart") then
					local g = Instance.new("BillboardGui")
					g.Name = "RedLamp"
					g.Size = UDim2.fromOffset(46, 46)
					g.StudsOffset = Vector3.new(0, 4.6, 0)
					g.AlwaysOnTop = true
					g.MaxDistance = 90
					g.Adornee = root
					redLamp(g, 38, { AnchorPoint = Vector2.new(0.5, 0.5), Position = UDim2.fromScale(0.5, 0.5) })
					g.ResetOnSpawn = false
					g.Parent = game:GetService("Players").LocalPlayer:FindFirstChild("PlayerGui")
					signs[id] = g
					break
				end
			end
		end
	end
end

local function out(s: any): boolean
	return s ~= nil and s.me ~= nil and s.me.status ~= "Active" and s.phase ~= "Ended" and s.phase ~= "Depot"
end

function Lamp.shown(on: boolean)
	playing = on
	local show = on and out(Bus.snap) and Bus.open == nil
	if show then
		ensurePanel()
	end
	if panel then
		if lampGui then
			lampGui.Enabled = show
		end
		if show and not panel.Visible then
			panel.Position = UDim2.new(0.5, shift, 1, 240)
			Motion.spring(panel, { Position = UDim2.new(0.5, shift, 1, -14) }, 2.8, 0.78)
		end
		panel.Visible = show
		Hud.signal(not (show and Screen.compact())) -- the panel covers that bell on a phone
	end
end

function Lamp.snapshot(s: any)
	hang(s)
	Lamp.shown(playing)
	if not out(s) then
		return
	end
	ensurePanel()
	local aboard, ids = {}, ""
	for _, c in s.crew do
		if c.status == "Active" and c.id ~= s.me.id then
			table.insert(aboard, c)
			ids ..= c.id .. "|"
		end
	end
	if ids ~= key then
		key = ids
		deal(aboard)
	end
	local mine = s.lamps and s.lamps[s.me.id]
	local lit = mine ~= nil and mine.leg == s.leg
	for _, c in aboard do
		local t = tokens[c.id]
		local where = string.gsub(Net.CarNames[c.car] or "Platform", " C[aA][rRb]$", "")
		where = if where == "Observation" then "Rear car" else where
		if t.car.Text ~= where then
			t.car.Text = where
		end
		local on = lit and mine.target == c.id
		if t.lamp.Visible ~= on then
			t.lamp.Visible = on
			t.glow.Visible = on
			if on then
				Motion.pop(t.b, 0.5)
			end
		end
	end
	local target = if lit then Bus.crew(mine.target) else nil
	local currentLead = lead :: TextLabel
	currentLead.Text = if target
		then `Your lamp burns for {target.name}. Move it after the next hearing.`
		elseif s.me.traitor then "Left behind, still scheming. Tap someone to hang a red lamp on them."
		else "Left behind, not beaten. Who is the traitor? Tap to hang your red lamp."
	local currentNext = nextTrain :: TextButton
	currentNext.Visible = s.canSkip == true
end

function Lamp.init()
	UserInputService.InputBegan:Connect(function(i, used)
		local n = i.KeyCode.Value - Enum.KeyCode.One.Value + 1
		if used or not panel or not panel.Visible or Bus.open ~= nil or not order[n] then
			return
		end
		Bus.act("Lamp", order[n])
		Sfx.play("bell")
	end)
end

return Lamp
