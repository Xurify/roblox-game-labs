--!strict
-- Show Director live console: elevated studio camera over the arena, Chaos Energy bar,
-- and 5 thumb-sized (>= 56 px) event buttons with live cost & cooldown readouts.
local Workspace = game:GetService("Workspace")

local Ui = require(script.Parent.Ui)

local DirectorView = {}

local sendFn: (action: string, payload: any?) -> () = function(_action: string, _payload: any?) end
local frame: Frame
local energyFill: Frame
local energyText: TextLabel
local eventBtns: { [string]: TextButton } = {}
local active = false
local arenaCenter = Vector3.new(0, 0, 900)

local ORDER = { "SupplyDrop", "LowGravity", "GiantSize", "MeteorShower", "SuddenDeath" }
local LABELS = {
	SupplyDrop = "SUPPLY\nDROP",
	LowGravity = "LOW\nGRAVITY",
	GiantSize = "GIANT\nSIZE",
	MeteorShower = "METEOR\nSHOWER",
	SuddenDeath = "SUDDEN\nDEATH",
}

function DirectorView.init(send: (action: string, payload: any?) -> ())
	sendFn = send
	local root = Ui.gui()
	frame = Ui.frame(root, UDim2.fromOffset(560, 128), UDim2.new(0.5, -280, 1, -142), Ui.Palette.bg, 0.08)
	Ui.corner(frame, 18)
	Ui.stroke(frame, Ui.Palette.danger, 2, 0.15)
	frame.Visible = false

	Ui.label(
		frame,
		"DIRECTOR'S BOOTH",
		UDim2.fromOffset(220, 22),
		UDim2.fromOffset(16, 10),
		15,
		Ui.Palette.gold,
		Enum.Font.FredokaOne
	)
	energyText = Ui.label(
		frame,
		"ENERGY 45 / 100",
		UDim2.fromOffset(220, 22),
		UDim2.new(1, -236, 0, 10),
		14,
		Ui.Palette.cyan,
		Enum.Font.GothamBlack,
		Enum.TextXAlignment.Right
	)
	local _, eFill = Ui.bar(frame, UDim2.new(1, -32, 0, 12), UDim2.fromOffset(16, 36), Ui.Palette.cyan)
	energyFill = eFill

	local row = Ui.frame(frame, UDim2.new(1, -32, 0, 66), UDim2.fromOffset(16, 54), Ui.Palette.bg, 1)
	Ui.list(row, Enum.FillDirection.Horizontal, 8, Enum.HorizontalAlignment.Center)
	for _, id in ORDER do
		local eid = id
		local btn = Ui.button(row, LABELS[id] or id, UDim2.fromOffset(100, 62), nil, Ui.Palette.card, function()
			sendFn("directorFire", { id = eid })
		end, 12)
		Ui.stroke(btn, Ui.Palette.pink, 1.5, 0.3)
		eventBtns[id] = btn
	end
end

function DirectorView.setActive(on: boolean, center: Vector3?)
	if center then
		arenaCenter = center
	end
	if active == on then
		return
	end
	active = on
	frame.Visible = on
	local cam = Workspace.CurrentCamera
	if not cam then
		return
	end
	if on then
		cam.CameraType = Enum.CameraType.Scriptable
		cam.CFrame = CFrame.lookAt(arenaCenter + Vector3.new(0, 195, 165), arenaCenter + Vector3.new(0, 0, 0))
	else
		cam.CameraType = Enum.CameraType.Custom
	end
end

function DirectorView.update(d: { [string]: any })
	local energy = d.energy or 0
	local maxE = math.max(d.maxEnergy or 100, 1)
	energyText.Text = `ENERGY {energy} / {maxE} • {d.eventsFired or 0} AIRED`
	energyFill.Size = UDim2.fromScale(math.clamp(energy / maxE, 0, 1), 1)
	for _, ev in d.events or {} do
		local b = eventBtns[ev.id]
		if b then
			local ready = (ev.readyIn or 0) <= 0
			local label = LABELS[ev.id] or ev.name
			b.Text = if ready then `{label}\n({ev.cost} E)` else `{label}\n({ev.readyIn}s)`
			b.BackgroundColor3 = if ready then Ui.Palette.pink else Ui.Palette.card
		end
	end
end

return DirectorView
