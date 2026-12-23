--!strict
-- After the hunt: the beast drawn on a hide, wearing the wounds you gave it. What really happened, one number
-- to beat, and one button straight back in. Everything else is small and sits underneath.
local GuiService = game:GetService("GuiService")

local Client = script.Parent.Parent
local Brush = require(script.Parent.Brush)
local Cast = require(Client.Actors.Cast)
local Motion = require(Client.Kit.Motion)
local Portrait = require(script.Parent.Portrait)
local Screen = require(Client.Kit.Screen)
local Sfx = require(Client.Kit.Sfx)

local Results = {}
local U, V = UDim2.new, Vector2.new
local O, S = UDim2.fromOffset, UDim2.fromScale
local MID = V(0.5, 0.5)
local canvas: Frame
local dim: Frame
local run = 0
local ready = false
local choice: { [string]: any } = {}

Results.again = (nil :: any) :: (body: { [string]: any }) -> ()
Results.leave = (nil :: any) :: () -> ()
Results.pack = 1 -- real players in the hunt

-- Where each wound goes on the drawing, as a share of it. The head points left, so its right side is up.
local PLACES: { [string]: { number } } = {
	snout = { 0.17, 0.5, -20 },
	rightShoulder = { 0.355, 0.36, 24 },
	leftShoulder = { 0.355, 0.65, -28 },
	rightFlank = { 0.585, 0.37, 14 },
	leftFlank = { 0.585, 0.64, -16 },
	tail = { 0.79, 0.49, 30 },
}

function Results.start()
	dim = Brush.canvas("ResultsDim", 14, true)
	dim.Visible = false
	Brush.art(dim, "vignette", {}, Brush.Soot, 0.1)
	canvas = Brush.canvas("Results", 16)
	canvas.Visible = false
end

function Results.hide()
	run += 1
	ready = false
	canvas.Visible, dim.Visible = false, false
	GuiService.TouchControlsEnabled = true
	canvas:ClearAllChildren()
	local s = Instance.new("UIScale")
	s.Scale = Brush.scale()
	s.Parent = canvas
end

function Results.press()
	if ready and canvas.Visible then
		ready = false
		Results.again(choice)
	end
end

-- The beast in ink with its wounds in warpaint. The deepest cut gets a ring. Also used on the lodge wall.
function Results.drawing(parent: Instance, spot: any, q: any, live: ((delay: number, fn: () -> ()) -> ())?): Frame
	local at = Brush.box(parent, spot, "Beast")
	local ink = Brush.art(
		at,
		if q.species == "Gloomwing" then "rugWing" else "rug",
		{},
		if q.mutation then (Cast.mutationColor(q.mutation) or Brush.Ink):Lerp(Brush.Ink, 0.72) else Brush.Ink,
		0.06
	)
	ink.ZIndex = 1
	local order: { any } = {}
	for zone, share in q.scars or {} do
		if PLACES[zone] and share > 0 then
			table.insert(order, { zone, share })
		end
	end
	table.sort(order, function(a: any, b: any): boolean
		return if a[2] == b[2] then a[1] < b[1] else a[2] > b[2]
	end)
	for i, o in order do
		local place = PLACES[o[1]]
		local size = 0.2 + 0.34 * math.sqrt(math.clamp(o[2], 0, 1))
		local function paint()
			local cut = Brush.art(
				at,
				if i % 2 == 1 then "claw" else "slash",
				{ size = S(size * 0.5, size), pos = S(place[1], place[2]), anchor = MID, z = 3 },
				Brush.Blood
			)
			cut.Rotation = place[3]
			if o[1] == q.worst then
				local ring = Brush.art(
					at,
					"chalk",
					{ size = S(size * 0.78, size * 1.56), pos = S(place[1], place[2]), anchor = MID, z = 4 },
					Brush.Bone,
					0
				)
				if live then
					Motion.enter(ring, 1.8, 4, 0.6)
				end
			end
			if live then
				Motion.enter(cut, 1.9, 5, 0.6)
				Sfx.play("claw", { pitch = 1.25 - o[2] * 0.5, vol = 0.35 + o[2] * 0.4 })
			end
		end
		if live then
			live(0.4 + i * 0.13, paint)
		else
			paint()
		end
	end
	return at
end

local function headline(msg: any, q: any): (string, string)
	if q.side == "monster" then
		if msg.won then
			return if q.isNew then "They are calling you" else "They still call you", q.name
		end
		return "They brought down", q.name
	end
	if msg.won then
		return if q.name ~= "" then "The lodge brought down" else "The hunt is yours",
			if q.name ~= "" then q.name else q.species .. " fell"
	end
	return if q.isNew then "It got away. They call it" else "It got away again", q.name
end

function Results.show(msg: any)
	Results.hide()
	local me = run
	local q = msg.quarry
	Results.pack = msg.pack or 1
	if msg.ahead and not msg.test then
		Cast.expect(if msg.ahead == "two beasts" then "Gloomwing" else msg.ahead)
	end
	if not q then
		return
	end
	canvas.Visible, dim.Visible = true, true
	GuiService.TouchControlsEnabled = false -- the stick and the jump button would sit on top of the card
	local won = msg.won == true
	local compact = Screen.compact()
	local view = Screen.viewport() / Brush.scale()
	local W, H = view.X, view.Y
	local function later(delay: number, fn: () -> ())
		task.delay(delay, function()
			if me == run then
				fn()
			end
		end)
	end

	---------------------------------------------------------------- the drawing
	local wide = math.min(W * 0.53, (H - 60) * 1.42)
	local tall = wide / 1.62
	local left = if compact then 40 else W * 0.045
	local skin = Brush.box(
		canvas,
		{ size = O(wide, tall), pos = U(0, left, 0.5, if compact then 8 else 6), anchor = V(0, 0.5) },
		"Hide"
	)
	local sheet = Brush.art(skin, "sheet", { size = S(1, 1) })
	sheet.Rotation = -1.2
	local over, name = headline(msg, q)
	local big = if compact then 74 else 100
	local pad = wide * 0.075
	Brush.text(
		skin,
		over,
		{ size = O(wide - pad * 2, 36), pos = O(pad, tall * 0.105), z = 4 },
		{ size = if compact then 28 else 36, face = Brush.Strong, color = Brush.Ink }
	)
	local title = Brush.text(
		skin,
		name,
		{ size = O(wide - pad * 2, big), pos = O(pad - 3, tall * 0.105 + 38), z = 4 },
		{ size = big, face = Brush.Heavy, color = Brush.Blood:Lerp(Brush.Ink, 0.22) }
	)
	title.TextScaled = false
	Motion.enter(title, 1.35, 4, 0.6)
	local span = wide * (if compact then 0.72 else 0.8)
	Results.drawing(skin, { size = O(span, span * 0.5), pos = U(0.5, 0, 0.635, 0), anchor = MID, z = 3 }, q, later)
	Motion.enter(skin, 0.86, 3.4, 0.62)
	Sfx.play(if won then "won" else "away")

	-- the head you carry home hangs off the corner of the hide
	local tr = msg.trophy
	if tr and won then
		local hook = Brush.box(
			skin,
			{ size = O(wide * 0.25, wide * 0.29), pos = S(0.95, 0.1), anchor = V(0.62, 0.4), z = 6 },
			"Trophy"
		)
		local pelt = Brush.art(hook, "pelt", {})
		pelt.Rotation = 6
		local species = if tr.Species == "Gloomwing" then "Gloomwing" else "Thornmaw"
		Portrait.show(
			hook,
			Portrait.trophy(
				species,
				math.clamp(q.stage or 1, 1, 3),
				if tr.Mutation then Cast.mutationColor(tr.Mutation) else nil
			),
			{ yaw = 160, pitch = 8, zoom = 1.15, spin = 14 }
		)
		Motion.enter(hook, 0.3, 3, 0.5)
	end

	---------------------------------------------------------------- truth, number, next
	local x = left + wide + (if compact then 26 else W * 0.035)
	local room = W - x - (if compact then 40 else W * 0.045)
	local col = Brush.box(canvas, { size = O(room, H), pos = O(x, 0) }, "Beats")
	local y = H * 0.5 - (if compact then 262 else 318)
	local back = Brush.art(
		col,
		"stroke",
		{ size = O(room + 120, if compact then 380 else 480), pos = O(-50, y - 40), z = 1 },
		Brush.Soot,
		0.16
	)
	back.Rotation = -1.5

	Brush.text(
		col,
		q.truth,
		{ size = O(room, if compact then 78 else 92), pos = O(0, y), z = 3 },
		{ size = if compact then 32 else 38, face = Brush.Strong, wrap = true, valign = "bottom", outline = 2 }
	)
	y += if compact then 82 else 98
	Brush.text(col, q.detail, { size = O(room, 60), pos = O(0, y), z = 3 }, {
		size = if compact then 32 else 36,
		face = Brush.Body,
		color = Brush.Bone,
		wrap = true,
		valign = "top",
		outline = 2,
	})
	y += if compact then 56 else 66

	local num = Brush.box(col, { size = O(room, 104), pos = O(0, y), z = 3 }, "Number")
	local figure = Brush.text(
		num,
		q.number,
		{ size = O(260, 104), pos = O(-2, 0), z = 3 },
		{ size = if compact then 84 else 100, face = Brush.Heavy, color = Brush.Amber, outline = 3 }
	)
	local grown = figure.TextBounds.X / Brush.scale()
	Brush.text(
		num,
		q.label,
		{ size = O(room - grown - 20, 40), pos = O(grown + 18, if compact then 42 else 50), z = 3 },
		{ size = 32, face = Brush.Strong, outline = 2 }
	)
	local value = tonumber((string.gsub(q.number, "%%", "")))
	if value and string.find(q.number, "%%") then
		Motion.count(figure, 100, value, 0.9, function(n: number): string
			return math.floor(n + 0.5) .. "%"
		end)
	end
	later(1.05, function()
		if q.best then
			local stamp = Brush.box(num, { size = O(150, 60), pos = O(grown + 14, -4), z = 5 }, "Best")
			Brush.art(stamp, "daub", { size = O(170, 66), pos = O(-10, -4) }, Brush.Blood)
			Brush.text(
				stamp,
				"Best yet",
				{ size = O(150, 58), z = 6 },
				{ size = 32, face = Brush.Heavy, align = "center" }
			)
			stamp.Rotation = -7
			Motion.enter(stamp, 2.2, 5, 0.6)
			Sfx.play("stamp")
		end
	end)
	y += if compact then 98 else 112
	local mark = Brush.text(col, q.next, { size = O(room, 56), pos = O(0, y), z = 3 }, {
		size = if #q.next > 32 then 36 elseif compact then 40 else 46,
		face = Brush.Heavy,
		color = Brush.Amber:Lerp(Brush.Bone, 0.5),
		outline = 2,
	})
	mark.TextTransparency = 1
	later(if q.best then 1.7 else 1.1, function()
		Motion.tween(mark, 0.3, { TextTransparency = 0 })
		if not q.best then
			Sfx.play("stamp")
		end
	end)
	y += if compact then 62 else 92

	-- one big way on
	local monster = q.side == "monster"
	local prey: string? = if monster then nil else msg.again
	choice = if monster then { side = "monster" } else { side = "hunter", quarry = prey }
	local words = if monster
		then (if msg.won then "Get away again" else "Prowl again")
		elseif prey then ("Hunt " .. prey .. (if prey == q.name and not won then " again" else ""))
		elseif msg.ahead then "Hunt " .. msg.ahead
		else "Hunt again"
	local size = if #words > 22 then 38 elseif #words > 16 then 44 else 54
	local go = Brush.button(
		col,
		{ size = O(math.min(room, 560), if compact then 96 else 108), pos = O(-6, y), z = 4 },
		{ text = words, kind = "blood", size = if compact then size - 4 else size, key = "H" },
		function()
			Results.press()
		end
	)
	Results.waiting = function()
		go.text("Waiting for the pack")
		go.enable(false)
	end
	go.root.Visible = false
	later(1.5, function()
		ready = true
		go.root.Visible = true
		Motion.enter(go.root, 0.7, 4.4, 0.55)
	end)
	y += if compact then 104 else 122

	-- the small things
	local small = Brush.box(col, { size = O(room, 120), pos = O(0, y), z = 3 }, "Small")
	small.Visible = false
	later(1.9, function()
		small.Visible = true
		Motion.enter(small, 0.92, 4, 0.8)
	end)
	local px = 0
	if prey then
		Brush.button(
			small,
			{ size = O(280, if compact then 86 else 76), pos = O(0, 0) },
			{ text = "Another beast", kind = "bone", size = 34 },
			function()
				choice = { side = "hunter", fresh = true }
				ready = true
				Results.press()
			end
		)
		px = 294
	end
	Brush.button(
		small,
		{ size = O(170, if compact then 86 else 76), pos = O(px, 0) },
		{ text = "Lodge", kind = "bone", size = 36 },
		function()
			Results.leave()
		end
	)
	if not msg.test then
		local foot = Brush.box(
			canvas,
			{ size = O(wide, 48), pos = U(0, left, 1, if compact then -10 else -24), anchor = V(0, 1) },
			"Pay"
		)
		local strip = Brush.art(foot, "stroke", { size = U(1, 40, 0, 74), pos = O(-20, -14) }, Brush.Soot, 0.14)
		strip.ZIndex = 1
		Brush.art(foot, "bone", { size = O(40, 40), pos = O(10, 2), z = 2 }, Brush.Bone)
		local bones = Brush.text(
			foot,
			"0",
			{ size = O(160, 44), pos = O(54, 0), z = 2 },
			{ size = 38, face = Brush.Heavy }
		)
		-- The pay lands last, after the mark is stamped and the way on is up.
		Motion.count(bones, 0, msg.bones or 0, 1.9, function(n: number): string
			return math.floor(n + 0.5) .. " bones"
		end)
		local bar = Brush.bar(foot, { size = O(130, 24), pos = O(208, 11), z = 2 }, Brush.Amber)
		bar.set(0, true)
		later(1.9, function()
			bar.set(msg.nextProgress or 0)
			if (msg.bones or 0) > 0 then
				Sfx.play("reward")
			end
		end)
		local unlocked = msg.unlocks and msg.unlocks[1]
		if type(unlocked) == "table" then
			unlocked = unlocked.Display or unlocked.label or unlocked.Label
		end
		Brush.text(
			foot,
			if unlocked then "New: " .. tostring(unlocked) else "Next: " .. tostring(msg.nextLabel or ""),
			{ size = U(1, -362, 0, 44), pos = O(356, 0), z = 2 },
			{ size = 32, face = Brush.Strong, color = if unlocked then Brush.Amber else Brush.Bone }
		)
	end
end

Results.waiting = function() end

return Results
