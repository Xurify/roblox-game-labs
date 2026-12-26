--!strict
--[[ Portrait: a photograph of the real one, not a drawing: the figure itself sits for it inside a ViewportFrame. Until it has been
made the painted face stands there.
  Portrait.folk = kit.folk                     set once
  Portrait.put(parent, who, x, y, w, h, o) -> { frame, wave(), talk(seconds), step(dt) }
      who = { kind, look, home }     o = { z?, painted: GuiObject?, grey?, turn?, near?, up?, back? }
  Portrait.crew = Crew.Figure if that part is there; who = { kind = animal, look = stripe, crew = true }, then also dye(colour)
  Portrait.look(plan, kid) -> kind, look, home      how this kid looks today: the plan knows
A ViewportFrame shows nothing in a SurfaceGui that lies in the world: there the gui hangs in PlayerGui and is only stuck to its part. ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Town = require(ReplicatedStorage.Shared.Town)
local Look = require(script.Parent.Look)
local Surface = require(script.Parent.Parent.Kit.Surface)

local Portrait = {}
Portrait.folk = nil :: any
Portrait.crew = nil :: any
Portrait.failed = {} :: { [string]: string } -- for the demo
export type Who = { kind: string, look: number, home: string?, crew: boolean? }
export type Shown = {
	frame: ViewportFrame,
	wave: () -> (),
	talk: (number) -> (),
	dye: (Color3) -> (),
	step: (number) -> (),
	ready: () -> boolean,
}
type How = { z: number?, painted: GuiObject?, grey: boolean?, turn: number?, near: number?, up: number?, back: Color3? }

function Portrait.look(plan: any?, kid: string): Who
	local info = Town.KIDS[kid] or { kind = "hare", home = "lantern" }
	local kind = Town.kind(kid) or info.kind
	local look = Town.look(kid)
	local function see(w: any)
		if w.rider.kid == kid and w.rider.kind == kind then
			look = w.rider.look
		end
	end
	if plan then
		for _, leg in plan.legs do
			for _, w in leg.stop.waiting do
				see(w)
			end
			if leg.wave then
				for _, k in leg.wave.kids do
					see(k.wait)
				end
			end
		end
	end
	return { kind = kind, look = look, home = Town.homeOf(kid) or info.home }
end

-- one of us, dressed as somebody of the Folk part: the same few functions
local function dressed(world: Instance, who: Who): any
	local f = Portrait.crew.new(world, who.kind, who.look)
	-- no blinking in a photograph: a blink changes the size of parts, and then Roblox builds the whole small picture anew: it flickers
	f.blinkAt = math.huge
	local open = 0
	local one = { model = f.model }
	function one.place() end
	function one.step(_: any, dt: number)
		open -= dt
		f.arms = open > 0
		f:step(dt, CFrame.identity)
	end
	function one.head(): CFrame
		return f.head.part.CFrame
	end
	function one.wave(_: any, seconds: number)
		open = seconds
		f:pop()
	end
	function one.dye(_: any, colour: Color3)
		local rubber = colour:Lerp(Color3.fromRGB(44, 38, 58), 0.42)
		f.strip.part.Color, f.belt.part.Color = colour, colour
		for _, side in f.side do
			side.cuff.part.Color, side.boot.part.Color = colour, rubber
		end
	end
	function one.destroy()
		f:destroy()
	end
	return one
end

function Portrait.put(parent: Instance, who: Who, x: number, y: number, w: number, h: number, o: How?): Shown
	local p = (o or {}) :: How
	local f = Instance.new("ViewportFrame")
	f.Name = "Portrait"
	f.BackgroundTransparency = if p.back then 0 else 1
	f.BackgroundColor3 = p.back or Look.INK
	f.BorderSizePixel = 0
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = UDim2.fromOffset(x, y)
	f.Size = UDim2.fromOffset(w, h)
	f.ZIndex = p.z or 2
	f.Ambient = Color3.fromHex(if p.grey then "7A8496" else "B9A9A4")
	f.LightColor = Color3.fromHex(if p.grey then "8A97AC" else "FFE9C8")
	f.LightDirection = Vector3.new(0.5, -0.8, 0.9)
	if p.grey then
		f.ImageColor3 = Color3.fromHex("9AA6B8")
	end
	-- with a wall of its own it may stand there before the one who is photographed comes
	f.Visible = false
	local world = Instance.new("WorldModel")
	Surface.bare(world)
	world.Parent = f
	local cam = Instance.new("Camera")
	cam.FieldOfView = 24
	cam.Parent = f
	f.CurrentCamera = cam
	f.Parent = parent
	local figure: any = nil
	local speech = 0
	f.Destroying:Once(function()
		if figure then
			pcall(figure.destroy, figure)
			figure = nil
		end
	end)
	local folk: any = if who.crew then Portrait.crew else Portrait.folk
	local dye: Color3? = nil
	if folk then
		task.spawn(function()
			local ok, made
			if who.crew then
				ok, made = pcall(dressed, world, who)
			else
				ok, made = pcall(folk.new, world, who.kind, who.look, { home = who.home })
			end
			if not ok or not made then
				Portrait.failed[who.kind] = tostring(made)
				return
			end
			if not f.Parent then
				pcall(made.destroy, made)
				return
			end
			figure = made
			pcall(function()
				if made.nextBlink then
					made.nextBlink = math.huge
				end
				made:place(CFrame.lookAt(Vector3.zero, Vector3.new(0, 0, -1)))
				for _ = 1, 4 do
					made:step(0.05)
				end
				local head: CFrame = made:head()
				local at: Vector3 = head.Position
				local box: CFrame, size: Vector3 = head, Vector3.one * 4
				if not who.crew then -- what one of us does not wear just now waits far below the ground
					box, size = made.model:GetBoundingBox()
				end
				-- the cap of a fish sits on its bowl: from as near as the others one would neither see it nor its ribbon
				local bowl = not who.crew and made.rig ~= nil and made.rig.capBall ~= nil
				local near = (p.near or 1) * math.clamp(size.Y, 2, 5) * (if bowl then 1.98 else 1.62)
				local a = math.rad(p.turn or 14)
				local to =
					Vector3.new(0, at.Y + (box.Position.Y - at.Y) * 0.1 + (p.up or 0) + (if bowl then 0.5 else 0), at.Z)
				cam.CFrame = CFrame.lookAt(to + Vector3.new(math.sin(a) * near, near * 0.05, -math.cos(a) * near), to)
			end)
			f.Visible = true
			if dye then
				pcall(made.dye, made, dye)
			end
			if speech > 0 then
				pcall(made.talk, made, speech)
			end
			if p.painted then
				p.painted.Visible = false
			end
		end)
	end
	return {
		frame = f,
		ready = function()
			return figure ~= nil
		end,
		wave = function()
			if figure then
				pcall(figure.wave, figure, 1.2)
			end
		end,
		dye = function(colour: Color3)
			dye = colour
			if figure then
				pcall(figure.dye, figure, colour)
			end
		end,
		talk = function(seconds: number)
			speech = seconds
			if figure then
				pcall(figure.talk, figure, seconds)
			end
		end,
		step = function(dt: number)
			if figure then
				pcall(figure.step, figure, dt)
			end
		end,
	}
end

return Portrait
