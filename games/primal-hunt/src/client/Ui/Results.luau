--!strict
-- After the hunt: what happened, what you carry home, how close the next unlock is.
local Client = script.Parent.Parent
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Motion = require(Client.Kit.Motion)
local Portrait = require(script.Parent.Portrait)
local Sfx = require(Client.Kit.Sfx)
local State = require(Client.State)

local Results = { agains = false }
local U, V = UDim2.new, Vector2.new
local O, S = UDim2.fromOffset, UDim2.fromScale
local canvas: Frame
local dim: Frame
local run = 0

Results.again = (nil :: any) :: () -> ()

function Results.start()
	dim = Brush.canvas("ResultsDim", 14, true)
	dim.Visible = false
	Brush.art(dim, "vignette", {}, Brush.Soot, 0.1)
	canvas = Brush.canvas("Results", 16)
	canvas.Visible = false
end

function Results.hide()
	run += 1
	canvas.Visible, dim.Visible = false, false
	canvas:ClearAllChildren()
	local s = Instance.new("UIScale")
	s.Scale = Brush.scale()
	s.Parent = canvas
end

function Results.show(msg: any)
	Results.hide()
	Results.agains = false
	local me = run
	canvas.Visible, dim.Visible = true, true
	local won = msg.won == true

	local head = Brush.box(canvas, { size = O(900, 210), pos = U(0, 70, 0, 70) }, "Head")
	local stroke =
		Brush.art(head, "stroke", { size = O(0, 170), pos = O(-40, 26) }, if won then Brush.Blood else Brush.Soot, 0.04)
	stroke.Rotation = -2
	Motion.spring(stroke, { Size = O(760, 170) }, 3.4, 0.85)
	local big = Brush.text(
		head,
		if won
			then "The hunt is yours"
			else (if State.side == "monster" then "They brought you down" else "It got away"),
		{ size = O(900, 120), pos = O(24, 28), z = 2 },
		{ size = 104, face = Brush.Heavy, outline = 2 }
	)
	Motion.enter(big, 1.5, 4, 0.6)
	Brush.text(
		head,
		tostring(msg.reason or ""),
		{ size = O(800, 34), pos = O(30, 138), z = 2 },
		{ size = 24, face = Brush.Strong, outline = 2 }
	)
	Sfx.play(if won then "bigDrum" else "drum")

	-- the skin, hung to dry
	local skin = Brush.box(canvas, { size = O(520, 520), pos = U(1, -60, 0.5, -60), anchor = V(1, 0.5) }, "Skin")
	local pelt = Brush.art(skin, "pelt", { size = O(440, 520), pos = S(0.5, 0.5), anchor = V(0.5, 0.5) })
	pelt.Rotation = 3
	local tr = msg.trophy
	local species = (tr and tr.Species) or "Thornmaw"
	local tint = if tr and tr.Mutation then Cast.mutationColor(tr.Mutation) else nil
	local hold = Brush.box(skin, { size = O(420, 360), pos = S(0.5, 0.44), anchor = V(0.5, 0.5), z = 3 })
	if tr then
		Portrait.show(
			hold,
			Portrait.trophy(species, math.max(1, msg.stageReached or 1), tint),
			{ yaw = 28, pitch = 10, zoom = 1.1, spin = 16 }
		)
		Brush.text(
			skin,
			(if tr.Mutation then tr.Mutation .. " " else "") .. tr.Species .. " " .. string.lower(tostring(tr.Kind)),
			{ size = O(420, 40), pos = S(0.5, 0.8), anchor = V(0.5, 0.5), z = 4 },
			{
				size = 32,
				face = Brush.Display,
				color = Brush.Ink,
				align = "center",
			}
		)
	else
		Brush.art(
			skin,
			"paw",
			{ size = O(200, 200), pos = S(0.5, 0.45), anchor = V(0.5, 0.5), z = 3 },
			Brush.Faded,
			0.3
		)
		Brush.text(
			skin,
			"No trophy this time",
			{ size = O(420, 40), pos = S(0.5, 0.72), anchor = V(0.5, 0.5), z = 4 },
			{ size = 28, face = Brush.Display, color = Brush.Ink, align = "center" }
		)
	end
	Motion.enter(skin, 0.6, 3, 0.55)

	-- the tally
	local rows = Brush.box(canvas, { size = O(560, 300), pos = U(0, 100, 0, 296) }, "Rows")
	Brush.line(rows, 4, true)
	for i, line in msg.lines or {} do
		if i > 6 then
			break
		end
		task.delay(0.35 + i * 0.16, function()
			if me ~= run then
				return
			end
			local r = Brush.box(rows, { size = O(560, 36) }, "Row")
			r.LayoutOrder = i
			Brush.text(r, tostring(line.label), { size = O(420, 36) }, { size = 24, face = Brush.Body, outline = 2 })
			local n = Brush.text(
				r,
				"0",
				{ size = O(120, 36), pos = O(430, 0) },
				{ size = 30, face = Brush.Heavy, color = Brush.Amber, align = "right", outline = 2 }
			)
			Motion.count(n, 0, line.xp or 0, 0.4)
			Motion.enter(r, 0.8, 5, 0.6)
			Sfx.play("tap", { pitch = 0.9 + i * 0.07, vol = 0.6 })
		end)
	end

	-- the way up
	local low = Brush.box(canvas, { size = O(900, 190), pos = U(0, 100, 1, -40), anchor = V(0, 1) }, "Low")
	Brush.art(low, "bone", { size = O(54, 54), pos = O(0, 0) }, Brush.Bone)
	local bones = Brush.text(
		low,
		"0",
		{ size = O(160, 56), pos = O(66, -2) },
		{ size = 48, face = Brush.Heavy, outline = 2 }
	)
	Motion.count(bones, 0, msg.bones or 0, 1.1)
	local bar = Brush.bar(low, { size = O(420, 34), pos = O(0, 62) }, Brush.Amber)
	bar.set(0, true)
	task.delay(1.1, function()
		if me == run then
			bar.set(msg.nextProgress or 0)
			Sfx.play("rally", { vol = 0.5 })
		end
	end)
	Brush.text(
		low,
		"Next: " .. tostring(msg.nextLabel or ""),
		{ size = O(420, 28), pos = O(4, 98) },
		{ size = 22, face = Brush.Strong, outline = 2 }
	)
	local again: any
	again = Brush.button(
		low,
		{ size = O(300, 84), pos = O(470, 44) },
		{ text = "Hunt again", kind = "blood", size = 42 },
		function()
			Results.again()
			again.text("Drums ready")
			again.enable(false)
		end
	)
	if msg.unlocks and #msg.unlocks > 0 then
		local what = msg.unlocks[1]
		local words = if type(what) == "table"
			then tostring(what.Display or what.label or what.Label or "New")
			else tostring(what)
		local tag = Brush.art(canvas, "scrap", { size = O(420, 80), pos = U(1, -110, 1, -46), anchor = V(1, 1), z = 5 })
		Brush.text(
			tag,
			"Unlocked: " .. words,
			{ size = U(1, -40, 1, -8), pos = O(20, 2), z = 6 },
			{ size = 24, face = Brush.Strong, color = Brush.Ink, align = "center", wrap = true }
		)
		Motion.enter(tag, 0.4, 3.5, 0.5)
	end
	Motion.spring(low, { Position = U(0, 100, 1, -40) }, 3, 0.8)
end

return Results
