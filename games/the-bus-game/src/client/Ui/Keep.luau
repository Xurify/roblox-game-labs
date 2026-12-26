--!strict
--[[ Keep: what stays and what is lost. The settings come from the save and go back into it, and one plain sentence at the
bottom of the picture says when saving fails or the connection is gone. It never stops the game and nobody has to press it.
  Keep.build(parent)
  Keep.step(dt, busy)     busy: something large lies in front of you, the sentence waits ]]
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Words = require(ReplicatedStorage.Shared.Words)
local Board = require(script.Parent.Board)
local Look = require(script.Parent.Look)
local Move = require(script.Parent.Move)
local Set = require(script.Parent.Set)

local Keep = {}
Keep.QUIET = 5 -- seconds without a word from the server. It says ten times a second where the bus is

local frame: Frame
local label: TextLabel
local size: UIScale
local k = Move.spring(0, 16, 0.9)
local silent = 0
local heard = false
local saving = true
local thanks = 0
local shown = ""

function Keep.build(parent: Instance)
	frame = Instance.new("Frame")
	frame.Name = "Keep"
	frame.AnchorPoint = Vector2.new(0.5, 1)
	frame.BackgroundColor3 = Color3.fromHex("2B1D22")
	frame.BackgroundTransparency = 0.12
	frame.BorderSizePixel = 0
	frame.Size = UDim2.fromOffset(300, 48)
	frame.Visible = false
	frame.ZIndex = 6
	frame.Parent = parent
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
	size = Move.scale(frame, 1)
	label = Instance.new("TextLabel")
	label.Name = "Text"
	label.BackgroundTransparency = 1
	label.Size = UDim2.fromScale(1, 1)
	label.FontFace = Look.BIG
	label.TextSize = 25
	label.TextColor3 = Color3.fromHex("FFF4DC")
	label.Text = ""
	label.ZIndex = 7
	label.Parent = frame

	local remotes = ReplicatedStorage:FindFirstChild("Remotes")
	local tell = if remotes then remotes:FindFirstChild("Tell") else nil
	local drive = if remotes then remotes:FindFirstChild("Drive") else nil
	if tell and tell:IsA("RemoteEvent") then
		tell.OnClientEvent:Connect(function(topic: string, d: any)
			silent = 0
			if topic == "state" and d.you and d.you.set then
				Board.load(d.you.set)
			elseif topic == "set" then
				Board.load(d)
			elseif topic == "save" then
				if d.ok and not saving then
					thanks = 3
				end
				saving = d.ok == true
			end
		end)
	end
	if drive and drive:IsA("UnreliableRemoteEvent") then
		drive.OnClientEvent:Connect(function()
			silent, heard = 0, true
		end)
	end
	local ask = if remotes then remotes:FindFirstChild("Ask") else nil
	if ask and ask:IsA("RemoteEvent") then
		local waiting: { [string]: number } = {}
		Board.changed = function(name: string, v: number)
			local first = next(waiting) == nil
			waiting[name] = v
			if first then
				-- a knob that is being turned says a lot of numbers: only the last one counts
				task.delay(0.5, function()
					ask:FireServer("set", waiting)
					waiting = {}
				end)
			end
		end
	end
end

function Keep.step(dt: number, busy: boolean)
	-- frames, not the clock: a picture that stood still for ten seconds is not a lost connection
	-- in the yard there is no bus of ours that the server could tell us about
	silent = if Players.LocalPlayer:GetAttribute("Yard") then 0 else silent + (if heard then dt else 0)
	thanks = math.max(0, thanks - (if busy then 0 else dt))
	local say = if silent > Keep.QUIET
		then "conn_wait"
		elseif not saving then "save_wait"
		elseif thanks > 0 then "save_ok"
		else ""
	k.to = if say ~= "" and not busy then 1 else 0
	if say ~= "" and say ~= shown then
		shown = say
		label.Text = Words.get(say)
		frame.Size = UDim2.fromOffset((utf8.len(label.Text) or #label.Text) * 9.4 + 44, 48)
	end
	local x = k:step(dt)
	frame.Visible = x > 0.02
	if frame.Visible then
		local f = math.max(Move.fitted, if Set.small() then 0.9 else 0.6)
		size.Scale = math.min(f, Set.view().X * 0.94 / frame.Size.X.Offset)
		frame.Position = UDim2.new(0.5, 0, 1, (1 - x) * 70 - 12)
	end
end

return Keep
