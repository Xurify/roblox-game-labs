--!strict
-- The paper doll: a small 3D copy of a mech in bare grey plastic whose parts turn yellow, then red,
-- then drop off as the real one is shot to bits. Also makes the painted portraits on cards.
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Graft = require(ReplicatedStorage.Shared.Sim.Graft)

local Art = require(script.Parent.Parent.Art)
local Look = require(script.Parent.Parent.Mech.Look)
local Pilot = require(script.Parent.Parent.Mech.Pilot)
local Rig = require(script.Parent.Parent.Mech.Rig)

local Doll = {}
local rgb = Color3.fromRGB

export type Options = {
	yaw: number?,
	pitch: number?,
	zoom: number?,
	spin: number?, -- degrees a second, round and round
	turn: number?, -- or this many degrees to either side, so the front stays in view
	ambient: Color3?,
	light: Color3?,
	dir: Vector3?,
	size: UDim2?,
	pos: UDim2?,
	anchor: Vector2?,
	z: number?,
	pose: number?,
	real: boolean?, -- a live doll in the machine's own paint instead of grey plastic
	pilot: number?, -- user id of whoever sits in it
	reveal: number?, -- seconds: starts on the pilot's face and draws back until the whole machine is in the picture
	lift: number?, -- shifts the picture up by this share of the mech's height
}

-- Blocks of a climbing Mecha, or of one part, with the places they really sit in.
function Doll.drawable(blocks: { any }): { any }
	local out = {}
	for _, b in blocks do
		if not (b.joint and b.alone) then
			table.insert(out, {
				x = b.x,
				y = b.y,
				z = b.z,
				id = b.id,
				paint = b.paint,
				big = b.big,
				seat = Vector3.new(Graft.at(b)),
			})
		end
	end
	return out
end

local function stage(parent: Instance, o: Options): (ViewportFrame, WorldModel, Camera)
	local v = Instance.new("ViewportFrame")
	v.Name = "Doll"
	v.BackgroundTransparency = 1
	v.Size = o.size or UDim2.fromScale(1, 1)
	v.Position = o.pos or UDim2.new()
	v.AnchorPoint = o.anchor or Vector2.zero
	v.ZIndex = o.z or 2
	v.LightColor = o.light or rgb(255, 240, 220)
	v.Ambient = o.ambient or rgb(132, 128, 158)
	v.LightDirection = o.dir or Vector3.new(0.7, -1, 0.8)
	local w = Instance.new("WorldModel")
	w.Parent = v
	local cam = Instance.new("Camera")
	cam.FieldOfView = 20
	cam.Parent = v
	v.CurrentCamera = cam
	v.Parent = parent
	return v, w, cam
end

local function aim(cam: Camera, model: Model, o: Options, yaw: number)
	local box, size = model:GetBoundingBox()
	local far = math.max(size.Y, size.X * 0.9, size.Z * 0.7) / 2 / math.tan(math.rad(10)) / (o.zoom or 1) * 1.12
	cam.CFrame = CFrame.new(box.Position - Vector3.new(0, size.Y * (o.lift or 0), 0))
		* CFrame.Angles(0, math.rad(yaw), 0)
		* CFrame.Angles(-math.rad(o.pitch or 8), 0, 0)
		* CFrame.new(0, 0, far + size.Z / 2)
end

-- `t` runs from 0, close to the pilot, to 1, the whole machine.
local function drawBack(cam: Camera, seat: CFrame, scale: number, o: Options, yaw: number, t: number)
	local full = cam.CFrame
	local face = CFrame.new(seat.Position + Vector3.new(0, 2.1 * scale, 0))
		* CFrame.Angles(0, math.rad(yaw), 0)
		* CFrame.Angles(-math.rad(o.pitch or 8), 0, 0)
		* CFrame.new(0, 0, 15 * scale)
	local near, far = 15 * scale, (full.Position - seat.Position).Magnitude
	local e = 1 - (1 - t) ^ 3
	-- Even steps of size, not of distance, or everything would happen in the first few frames.
	local gone = near * (far / near) ^ e
	cam.CFrame = face:Lerp(full, math.clamp((gone - near) / math.max(1, far - near), 0, 1))
end

-- Puts a player into the open cockpit of a still model: you, unless someone else is named.
local function crew(model: Model, scheme: Look.Scheme, userId: number?)
	local seat = model:GetAttribute("Seat")
	if scheme.pod and typeof(seat) == "CFrame" then
		Pilot.statue(userId or Players.LocalPlayer.UserId, scheme.pod.scale, seat, model)
	end
end
Doll.crew = crew

-- Fronts face -Z, so yaw 180 looks a mech in the eye.
function Doll.portrait(parent: Instance, blocks: { Look.Block }, scheme: Look.Scheme, options: Options?): ViewportFrame
	local o: Options = options or {}
	local v, w, cam = stage(parent, o)
	local model = Look.statue(blocks, scheme, o.pose)
	crew(model, scheme, o.pilot)
	model.Parent = w
	local yaw = o.yaw or 205
	aim(cam, model, o, yaw)
	local pod, seat = scheme.pod, model:GetAttribute("Seat")
	local reveal = if pod and typeof(seat) == "CFrame" and not GuiService.ReducedMotionEnabled then o.reveal or 0 else 0
	if o.spin or o.turn then
		local rate, wide, t = o.spin or 0, o.turn or 0, 0
		local gui: ScreenGui? = v:FindFirstAncestorOfClass("ScreenGui")
		local c: RBXScriptConnection
		c = RunService.RenderStepped:Connect(function(dt: number)
			if not v:IsDescendantOf(game) then
				c:Disconnect()
				return
			end
			if not gui then
				gui = v:FindFirstAncestorOfClass("ScreenGui")
			end
			if (not gui or gui.Enabled) and v.AbsoluteSize.X > 0 and v.Visible then
				yaw += rate * dt
				t += dt
				local now = yaw + math.sin(math.max(0, t - reveal * 0.6) * 0.55) * wide
				aim(cam, model, o, now)
				if pod and typeof(seat) == "CFrame" and t < reveal then
					drawBack(cam, seat, pod.scale, o, now, t / reveal)
				end
			end
		end)
	end
	return v
end

-- One block on its own: a weapon on the HUD, a part on the sprue.
function Doll.part(parent: Instance, id: string, options: Options?, scheme: Look.Scheme?, mut: string?): ViewportFrame
	local o: Options = options or {}
	o.yaw = o.yaw or 235
	o.pitch = o.pitch or 18
	local v, w, cam = stage(parent, o)
	local model =
		Look.statue({ { x = 0, y = 0, z = 0, id = id, mut = mut } }, scheme or Look.scheme("Scrapper", "own"), 0.2)
	model.Parent = w
	if #model:GetChildren() > 0 then
		local box, size = model:GetBoundingBox()
		local far = size.Magnitude / 2 / math.sin(math.rad(10)) / (o.zoom or 1)
		cam.CFrame = CFrame.new(box.Position)
			* CFrame.Angles(0, math.rad(o.yaw :: number), 0)
			* CFrame.Angles(-math.rad(o.pitch :: number), 0, 0)
			* CFrame.new(0, 0, far)
	end
	return v
end

export type Live = {
	view: ViewportFrame,
	watch: (id: number?) -> (),
	step: (aimPart: BasePart?) -> (),
	id: () -> number?,
}
local PLASTIC = rgb(214, 214, 220)
function Doll.live(parent: Instance, options: Options?): Live
	local o: Options = options or {}
	local v, w, cam = stage(parent, o)
	local model: Model? = nil
	local rig: Rig.Rig? = nil
	local meshes: { { part: BasePart, src: BasePart, last: number, glow: boolean, base: Color3, sheer: number } } = {}
	local flash: { [BasePart]: number } = {}
	local drawn: any = nil
	local known = false -- the pilot's own avatar was there when it was drawn
	local function watch(id: number?)
		local r = if id then Rig.get(id) else nil
		-- `parts` is a new table whenever the machine has been refitted.
		local owner = if r then r.model:GetAttribute("Owner") else nil
		local real = type(owner) == "number" and Pilot.source(owner) ~= nil
		if r == rig and (r == nil or r.parts == drawn and real == known) then
			return
		end
		rig, known = r, real
		drawn = if r then r.parts else nil
		if model then
			model:Destroy()
			model = nil
		end
		table.clear(meshes)
		table.clear(flash)
		if r == nil then
			return
		end
		local m = Look.statue(r.blocks, r.scheme, 0.5)
		for _, p in m:GetChildren() do
			if p:IsA("BasePart") then
				local k = p:GetAttribute("K") :: number
				local glow = p:GetAttribute("Glow") == true
				p.Material = Enum.Material.SmoothPlastic
				table.insert(meshes, {
					part = p,
					src = r.parts[k],
					last = -1,
					glow = glow,
					base = if o.real then p.Color else PLASTIC,
					sheer = p.Transparency, -- glass stays glass, or nobody sees who drives
				})
			end
		end
		crew(m, r.scheme, if type(owner) == "number" then owner else nil)
		m.Parent = w
		model = m
		aim(cam, m, o, o.yaw or 205)
	end
	local function step(aimed: BasePart?)
		local r = rig
		if r == nil then
			return
		end
		local now = os.clock()
		for _, e in meshes do
			local p = e.src
			local there = p.Parent == r.model
			local hp = if there then (p:GetAttribute("Hp") :: number?) or 1 else 0
			if hp ~= e.last then
				if e.last > 0 then
					flash[p] = now + 0.35
				end
				e.last = hp
			end
			local color = if hp > 0.7
				then e.base
				elseif hp > 0.35 then (if o.real then e.base:Lerp(rgb(60, 20, 20), 0.45) else Art.Yellow)
				elseif hp > 0 then Art.Red
				else rgb(20, 24, 40)
			if (flash[p] or 0) > now then
				color = if hp > 0 then Color3.new(1, 1, 1) else Art.Orange
			elseif aimed == p and hp > 0 then
				color = color:Lerp(Art.Cyan, 0.55 + math.sin(now * 14) * 0.3)
			end
			e.part.Color = color
			e.part.Transparency = if hp > 0 or (flash[p] or 0) > now then e.sheer else math.max(e.sheer, 0.72)
		end
	end
	return {
		view = v,
		watch = watch,
		step = step,
		id = function(): number?
			return if rig then rig.id else nil
		end,
	}
end

return Doll
