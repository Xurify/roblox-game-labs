--!strict
--[[ The end: all lamps go on, the seasons flow into each other, both families see each other for the first time. Then the
best fright of the round from both sides (Stage). "Again" is there after three seconds and works at any moment.

  End.show(world, data, again)   End.hide() ]]
local Profile = require(game:GetService("ReplicatedStorage").Shared.Sim.Profile)
local Folk = require(script.Parent.Look.Folk)
local Season = require(script.Parent.Look.Season)
local Sound = require(script.Parent.Sound)
local Stage = require(script.Parent.Stage)
local Ui = require(script.Parent.Ui)
local Watch = require(script.Parent.Watch)
local World = require(script.Parent.Look.World)

local End = {}

type Shown = { person: Folk.Person, at: Vector3, yaw: number, family: number, tag: BillboardGui, id: number }
local NEW = { music = "New in the hall: a music box", jack = "New in the nursery: a jack-in-the-box" }

local gui = Ui.screen("End", 20)
gui.Enabled = false
local run = 0

local function ease(t: number): number
	t = math.clamp(t, 0, 1)
	return t * t * (3 - 2 * t)
end

local function fade(o: any, on: boolean, time: number)
	Ui.tween(o, time, { TextTransparency = if on then 0 else 1 })
	local s = o:FindFirstChildOfClass("UIStroke")
	if s then
		Ui.tween(s, time, { Transparency = if on then 0.25 else 1 })
	end
end
local function hidden(l: TextLabel): TextLabel
	l.TextTransparency = 1
	(l:FindFirstChildOfClass("UIStroke") :: UIStroke).Transparency = 1
	return l
end

function End.hide()
	run += 1
	gui.Enabled = false
	gui:FindFirstChild("All")
	for _, c in gui:GetChildren() do
		if not c:IsA("UIScale") then
			c:Destroy()
		end
	end
	local old = workspace:FindFirstChild("Everybody")
	if old then
		old:Destroy()
	end
	local stage = workspace:FindFirstChild("Stage")
	if stage then
		stage:Destroy()
	end
end

function End.show(world: World.World, data: any, again: () -> ())
	End.hide()
	run += 1
	local mine = run
	local me = data.people[data.you]
	local from = me.family
	local won = data.winner == from
	gui.Enabled = true
	Sound.play("over")
	Sound.music("end", 3)
	for _, p in world.props do
		if p.kind == "lamp" or p.kind == "fire" then
			p.set(true)
			world:wake(p.id)
		end
	end

	-- everybody, where they stood in the last moment
	local folder = Instance.new("Folder")
	folder.Name = "Everybody"
	folder.Parent = workspace
	local all: { Shown } = {}
	for i, p in data.people do
		local person = Folk.new(p.name, p.family, folder)
		person:light(false)
		-- those who had run out stand on the porch
		local at = world:at(if p.out then 37 + (i % 4) * 4 else p.x, if p.out then -8 else p.z, p.y)
		local yaw, best = p.yaw, math.huge
		for _, q in data.people do
			if q.family ~= p.family then
				local d = (q.x - p.x) ^ 2 + (q.z - p.z) ^ 2 + (q.y - p.y) ^ 2 * 9
				if d < best then
					best, yaw = d, math.atan2(-(q.x - p.x), -(q.z - p.z))
				end
			end
		end
		-- names of people who stand close together go on top of each other
		local pile = 0
		for _, q in all do
			if math.abs(q.at.X - at.X) < 6 and math.abs(q.at.Y - at.Y) < 5 then
				pile += 1
			end
		end
		local tag = Instance.new("BillboardGui")
		tag.Size = UDim2.fromOffset(200, 60)
		tag.StudsOffsetWorldSpace = Vector3.new(0, 7.4 + pile * 2.1, 0)
		tag.AlwaysOnTop = true
		tag.LightInfluence = 0
		tag.Adornee = person.rig.groups.body.parts[1].part
		tag.Enabled = false
		tag.Parent = folder
		Ui.text(
			tag,
			if p.id == data.you then "You" else p.name,
			21,
			{ Position = UDim2.fromScale(0.5, 0.35), TextColor3 = Ui.side(p.family) }
		)
		if p.bot then
			Ui.text(tag, "bot", 18, { Position = UDim2.fromScale(0.5, 0.78) })
		end
		if p.family ~= from then
			person:fade(0)
		end
		table.insert(all, { person = person, at = at, yaw = yaw, family = p.family, tag = tag, id = p.id })
	end

	local headline = hidden(
		Ui.text(
			gui,
			if data.winner == 0 then "Nobody won" elseif won then "You keep the house" else "They keep the house",
			66,
			{ Name = "Headline", Position = UDim2.new(0.5, 0, 0, 74) }
		)
	)
	local us, them = data.a, data.b
	if from == 2 then
		us, them = data.b, data.a
	end
	local a = hidden(
		Ui.text(
			gui,
			tostring(us),
			60,
			{ FontFace = Ui.Number, TextColor3 = Ui.side(from), Position = UDim2.new(0.5, -62, 0, 150) }
		)
	)
	local dash = hidden(Ui.text(gui, ":", 50, { Position = UDim2.new(0.5, 0, 0, 146) }))
	local b = hidden(
		Ui.text(
			gui,
			tostring(them),
			60,
			{ FontFace = Ui.Number, TextColor3 = Ui.side(3 - from), Position = UDim2.new(0.5, 62, 0, 150) }
		)
	)

	local after: Profile.After = data.after
	local number = hidden(
		Ui.text(
			gui,
			if data.best > 0 then "Your strongest fright: " .. data.best else "You frightened nobody",
			34,
			{ Position = UDim2.new(0.5, 0, 1, -218) }
		)
	)
	local line = ""
	if after.record and data.best > 0 then
		line = "New best!" .. (if after.mark then "  Next: " .. after.mark else "")
	elseif data.profile.best > 0 and after.mark then
		line = "Best: " .. data.profile.best .. "   Next: " .. after.mark
	end
	local second = hidden(Ui.text(gui, line, 27, { TextColor3 = Ui.Gold, Position = UDim2.new(0.5, 0, 1, -176) }))
	local third = hidden(Ui.text(gui, "", 27, { TextColor3 = Ui.Gold, Position = UDim2.new(0.5, 0, 1, -260) }))
	if after.unlocked then
		third.Text = NEW[after.unlocked] or ""
	elseif after.up ~= 0 then
		third.Text = "Next: level " .. after.level
	end
	local pressed = false
	local button: TextButton
	button = Ui.button(gui, "Again", UDim2.fromOffset(300, 92), UDim2.new(0.5, 0, 1, 90), function()
		if not pressed then
			pressed = true
			button.Text = "..."
			again()
		end
	end)

	local cam = workspace.CurrentCamera
	local start, fov0 = cam.CFrame, cam.FieldOfView
	-- room for the texts under the house; on a phone they take more of the picture
	local small = if cam.ViewportSize.Y < 600 then 1 else 0.75
	local home = CFrame.lookAt(world:at(43, -84 - 12 * small, 23), world:at(43, 10, 18 - 5 * small))
	local stage: Stage.Stage? = nil
	local shownStage = false
	local caption: { TextLabel } = {}
	local t = 0
	local step = 0
	Watch.state = "end"

	task.spawn(function()
		while mine == run do
			local dt = task.wait()
			if mine ~= run then
				return -- the next round has begun: do not touch the house any more
			end
			t += dt
			for _, s in all do
				s.person:place(s.at, s.yaw, 0, dt)
			end
			local set = stage
			if set then
				if set:step(dt) then
					step += dt
					if step > 1.3 then
						set:destroy()
						stage = nil
						for _, c in caption do
							c:Destroy()
						end
						headline.Visible, a.Visible, b.Visible, dash.Visible = true, true, true, true
						number.Visible, second.Visible, third.Visible = true, true, true
						Watch.beat("stage over")
					end
				end
				continue
			end
			local k = ease(t / 2.8)
			local drift = CFrame.new(math.sin(t * 0.22) * 1.6, 0, 0)
			cam.CFrame = start:Lerp(home * drift, k)
			cam.FieldOfView = fov0 + (40 - fov0) * k
			world:front(ease((t - 0.5) / 1.5))
			if t > 1.8 then
				local w = ease((t - 1.8) / 4)
				world:merge(from, w)
				Season.merge(from, w)
			end
			local show = math.clamp((t - 2.4) / 1.6, 0, 1)
			if show < 1 or not all[1].tag.Enabled then
				for _, s in all do
					if s.family ~= from then
						s.person:fade(show)
					end
					s.tag.Enabled = show >= 1
				end
			end
			if t > 0.9 and headline.TextTransparency == 1 and not headline:GetAttribute("On") then
				headline:SetAttribute("On", true)
				for _, l in { headline, a, b, dash } do
					fade(l, true, 0.5)
				end
			end
			if t > 3 and not number:GetAttribute("On") then
				number:SetAttribute("On", true)
				fade(number, true, 0.4)
				fade(second, true, 0.6)
				fade(third, true, 0.6)
				Ui.tween(button, 0.5, { Position = UDim2.new(0.5, 0, 1, -92) }, Enum.EasingStyle.Back)
				Watch.beat("again ready")
				if after.record and data.best > 0 then
					Sound.play("got")
				end
			end
			if t > 7.2 and not shownStage and data.clip then
				shownStage = true
				local scare = data.clip.scare
				local by, victim = data.people[scare.by], data.people[scare.victim]
				data.clip.names = {}
				for i, p in data.people do
					data.clip.names[i] = p.name
				end
				local ok, made = pcall(Stage.new, data.clip)
				if ok then
					stage = made
					step = 0
					headline.Visible, a.Visible, b.Visible, dash.Visible = false, false, false, false
					number.Visible, second.Visible, third.Visible = false, false, false
					local function name(p: any): string
						return if p.id == data.you then "You" else p.name
					end
					caption = {
						Ui.text(
							gui,
							(if by.id == data.you then "Your best fright: " else "Best fright: ") .. scare.strength,
							50,
							{ Position = UDim2.new(0.5, 0, 0, 78) }
						),
						Ui.text(
							gui,
							name(by) .. " did this",
							32,
							{ TextColor3 = Ui.side(by.family), Position = UDim2.new(0.25, 0, 0, 150) }
						),
						Ui.text(
							gui,
							name(victim) .. " saw this",
							32,
							{ TextColor3 = Ui.side(victim.family), Position = UDim2.new(0.75, 0, 0, 150) }
						),
					}
					Watch.beat("stage", scare.strength)
				else
					warn("[The Other Family] stage: " .. tostring(made))
				end
			end
		end
	end)
end

return End
