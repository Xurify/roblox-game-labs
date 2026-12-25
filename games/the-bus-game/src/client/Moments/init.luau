--!strict
--[[ Moments: how one thing becomes another. No cut and no fade to black anywhere in the game.

A moment takes the picture over from wherever it is now, with its speed, goes along its track, does things on the way (doors,
lamps, sounds) and gives the picture back to the player's own head. It can be skipped or replaced at any time: then everything
that has to be done is done at once, and the picture glides home from where it is.

  Moments.play(m)       m = { name, length, big?, track?, enter?, leave?, cues?, step?, done? }, see Moment below
  Moments.skip()        any key does this while a big one runs
  Moments.back()        the picture is in the player's head at once, without a way there. Only where nothing can be seen
  Moments.playing()     its name, or nil
  Moments.big()         true while the player cannot walk
  Moments.step(dt)      once per frame, right after Hands
Parts: Rig (camera), Mood (colour), Glass (the wet windscreen), Prints (the hands of the storm on the windows), Carry (the storm
carries the bus home), Gloves (hands on the wheel). What happens when: Scenes. How it gets into the game: Hook. ]]
local GuiService = game:GetService("GuiService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Glide = require(ReplicatedStorage.Shared.Sim.Glide)
local Hands = require(script.Parent.Hands)
local Mood = require(script.Mood)
local Rig = require(script.Rig)

local Moments = {}
Moments.rig = Rig
Moments.mood = Mood

-- { time, what to do, must }: must = it is also done, at once, when the moment is skipped
export type Cue = { any }
export type Moment = {
	name: string,
	length: number,
	big: boolean?, -- the player cannot walk, and any key skips it
	outside: boolean?, -- the bus is seen from outside: without my paws and the button signs
	track: Glide.Track?, -- x y z of the camera, x y z of what it looks at, and the field of view, over time
	from: number?, -- the track begins at this time of the moment
	enter: number?, -- seconds until the picture is on the track
	leave: number?, -- seconds from the track back to the head. It begins so long before the end
	hurry: number?, -- whoever skips it before this time only gets here at once, and sees the rest
	cues: { Cue }?,
	step: ((t: number, dt: number) -> ())?,
	done: ((skipped: boolean) -> ())?,
}

local now: Moment? = nil
local t = 0
local cue = 1
local home = false -- the picture already belongs to the head again
local onTrack = false

local out = table.create(7, 0)
local raw = table.create(7, 0)
local function source(track: Glide.Track): Rig.Source
	return function(time)
		Glide.at(track, time + track.t[1], raw)
		return Rig.pose(Vector3.new(raw[1], raw[2], raw[3]), Vector3.new(raw[4], raw[5], raw[6]), 0, raw[7], out)
	end
end
Moments.source = source

local function guard(what: string, f: (...any) -> (), ...: any)
	local ok, err = pcall(f, ...)
	if not ok then
		warn(string.format("moment %s: %s", what, tostring(err)))
	end
end

local function finish(skipped: boolean)
	local m = now
	if not m then
		return
	end
	now = nil
	local cues = m.cues or {}
	for i = cue, #cues do
		if cues[i][3] then
			guard(m.name, cues[i][2])
		end
	end
	if onTrack and not home then
		-- a long way home takes longer, also for somebody in a hurry
		local far = (Rig.head.Position - Rig.shown.Position).Magnitude
		Rig.track(nil, if skipped then math.clamp(0.45 + far * 0.022, 0.5, 1.2) else 0.4)
	end
	onTrack = false
	if m.big then
		Hands.away(false)
	end
	if m.done then
		guard(m.name, m.done, skipped)
	end
end

function Moments.play(m: Moment)
	finish(true)
	now, t, cue, home, onTrack = m, 0, 1, false, false
	Rig.outside = m.outside == true
	if m.cues then
		table.sort(m.cues, function(a: Cue, b: Cue)
			return a[1] < b[1]
		end)
	end
	if m.big then
		Hands.away(true)
	end
end
function Moments.skip()
	local m = now
	local to = m and m.hurry
	if m and to and t < to then
		local cues = m.cues or {}
		while cue <= #cues and cues[cue][1] < to do
			cue += 1
			if cues[cue - 1][3] then
				guard(m.name, cues[cue - 1][2])
			end
		end
		t = to
		return
	end
	finish(true)
end
function Moments.back()
	if onTrack and not home then
		home = true
		Rig.track(nil, 0.01)
	end
	Rig.place()
	if now and now.big then
		Hands.away(false)
	end
end
function Moments.playing(): string?
	return if now then now.name else nil
end
function Moments.big(): boolean
	return now ~= nil and now.big == true and not home
end
function Moments.time(): number
	return t
end

-- "Calm" on the settings card
local move: any = nil
local function calm(): boolean
	if move == nil then
		local ui = script.Parent:FindFirstChild("Ui")
		local m = ui and ui:FindFirstChild("Move")
		local ok, x = pcall(function()
			return m and (require :: any)(m)
		end)
		move = if ok and x then x else false
	end
	return move and move.calm() or false
end

function Moments.step(dt: number)
	dt = math.min(dt, 0.1)
	Rig.calm = GuiService.ReducedMotionEnabled or calm()
	Hands.calm = Rig.calm
	local m = now
	if m then
		t += dt
		local cues = m.cues or {}
		while now == m and cue <= #cues and cues[cue][1] <= t do
			cue += 1
			guard(m.name, cues[cue - 1][2])
		end
		if now == m and m.step then
			guard(m.name, m.step, t, dt)
		end
		local track = m.track
		if now == m and track then
			if not onTrack and t >= (m.from or 0) then
				onTrack = true
				Rig.track(source(track), m.enter or 0.6)
			end
			if onTrack and not home and t >= m.length - (m.leave or 0.8) then
				-- the player gets the head back now, the picture follows
				home = true
				Rig.track(nil, m.leave or 0.8)
				if m.big then
					Hands.away(false)
				end
			end
		end
		if now == m and t >= m.length then
			finish(false)
		end
	end
	Rig.after(dt)
	Mood.step(dt)
end

local KEYS = {
	[Enum.UserInputType.Keyboard] = true,
	[Enum.UserInputType.MouseButton1] = true,
	[Enum.UserInputType.Touch] = true,
	[Enum.UserInputType.Gamepad1] = true,
}
Moments.any = nil :: (() -> ())? -- somebody waits for any key (the title)
UserInputService.InputBegan:Connect(function(i)
	if not KEYS[i.UserInputType] or i.KeyCode == Enum.KeyCode.F2 then
		return
	end
	local any = Moments.any
	if any then
		any()
	elseif Moments.big() and t > 0.35 then
		Moments.skip()
	end
end)

RunService:BindToRenderStep("MomentsBefore", Enum.RenderPriority.Camera.Value - 1, Rig.before)

return Moments
