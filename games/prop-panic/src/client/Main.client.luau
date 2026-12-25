--!strict
-- Client entry point: opens the house, reads input, and hands the screens one plain view of the round each frame.
-- The server decides everything; this file only sends intents.
local CollectionService = game:GetService("CollectionService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10)
local Config = require(Shared:WaitForChild("Config", 10)) :: any
local Net = require(Shared:WaitForChild("Net", 10))

local Here = script.Parent
local Kit = Here.Kit
local Paint = require(script.Parent.Kit.Paint)
local Screen = require(Kit.Screen)
local Sfx = require(Kit.Sfx)
local Sound = require(Here.Sound)
local House = require(Here.House)
local Collector = require(Here.House.Collector)
local Critters = require(Here.House.Critters)
local Keys = require(Here.House.Keys)
local Felt = require(Here.UI.Felt)
local Hud = require(Here.UI.Hud)
local Names = require(Here.UI.Names)
local Results = require(Here.UI.Results)
local Signs = require(Here.UI.Signs)
local Title = require(Here.UI.Title)
local Effects = require(Here.Effects)
local Closeup = require(Here.Closeup)
local AlbumStand = require(Here.House.AlbumStand)
local ClearView = require(Here.House.ClearView)
local Panels = require(Here.Panels)
local TesterUI = require(Here.TesterUI)

local me = Players.LocalPlayer
local myId = "P" .. me.UserId
local RI, AI = Net.RoundInfo, Net.ActorInfo

local nice = Names.toy

-- what the server last told us about us ----------------------------------------
local hideFor = Config.Round.HideSeconds
local mine = {
	role = "none",
	state = "free",
	hearts = Config.Round.PropHearts,
	locked = false,
	kind = "",
	class = "Decoy",
	hunterType = "Collector",
	last = -999,
	sneeze = 0,
	boo = 0, -- his back is turned until then
}
local channel = { on = false, kind = "", ends = 0, long = 5 }
local profile: any = nil
local nextUp = ""

local ICON: { [string]: string } = {
	Decoy = "two-stacked-squares",
	Shifter = "two-arrows-to-center",
	Smoke = "smoke",
	Spring = "arrow-large-up",
}
local TRICK: { [string]: string } =
	{ Decoy = "Decoy", Shifter = "Shrink", Smoke = "Dash", Spring = "Bounce", Collector = "Rattle", Warden = "Net" }

local function cooldown(): number
	if mine.role == "hunter" then
		return if mine.hunterType == "Warden" then Config.Hunter.NetCooldown else Config.Round.RattleCooldown
	end
	for _, c in Config.Classes do
		if c.id == mine.class then
			return c.cooldown
		end
	end
	return 20
end

local function send(action: string, payload: any?)
	Net.Intent:FireServer(action, payload or {})
end

local cachedChar: Model? = nil
local cachedRoot: BasePart? = nil
local cachedHum: Humanoid? = nil

local function refreshChar()
	local char = me.Character
	if char ~= cachedChar then
		cachedChar = char
		local root = char and char:FindFirstChild("HumanoidRootPart")
		cachedRoot = if root and root:IsA("BasePart") then root else nil
		cachedHum = if char then char:FindFirstChildOfClass("Humanoid") else nil
	elseif char then
		if not (cachedRoot and cachedRoot.Parent == char) then
			local root = char:FindFirstChild("HumanoidRootPart")
			cachedRoot = if root and root:IsA("BasePart") then root else nil
		end
		if not (cachedHum and cachedHum.Parent == char) then
			cachedHum = char:FindFirstChildOfClass("Humanoid")
		end
	end
end

local function rootPart(): BasePart?
	refreshChar()
	return cachedRoot
end

local hallStalls: { BasePart } = {}
local function trackStall(inst: Instance)
	if inst:IsA("BasePart") and not table.find(hallStalls, inst) then
		table.insert(hallStalls, inst)
	end
end
for _, inst in CollectionService:GetTagged("PP_HallStall") do
	trackStall(inst)
end
CollectionService:GetInstanceAddedSignal("PP_HallStall"):Connect(trackStall)
CollectionService:GetInstanceRemovedSignal("PP_HallStall"):Connect(function(inst: Instance)
	local i = table.find(hallStalls, inst :: any)
	if i then
		table.remove(hallStalls, i)
	end
end)

-- toys within reach -------------------------------------------------------------
type Near = { model: Model, kind: string, dist: number }
local shelf: { Near } = {}
local aimed: Model? = nil

local function toyOf(inst: Instance?): Model?
	local cur = inst
	while cur and cur ~= workspace do
		if cur:IsA("Model") and cur:GetAttribute("Disguisable") then
			return cur
		end
		cur = cur.Parent
	end
	return nil
end

local function look()
	aimed = nil
	local root = rootPart()
	if mine.role == "hunter" or mine.state ~= "free" or not root then
		shelf = {}
		return
	end
	local range = Config.Prop.DisguiseRange
	local pos = root.Position
	local camera = workspace.CurrentCamera
	local best: { [string]: Near } = {}
	local front: Model? = nil
	local score = 0.4
	for _, m in CollectionService:GetTagged("PP_Prop") do
		if m:IsA("Model") and m:GetAttribute("Disguisable") and m.Parent then
			local at = m:GetPivot().Position
			local d = (at - pos).Magnitude
			if d <= range then
				local kind = tostring(m:GetAttribute("Kind"))
				if kind ~= mine.kind then
					local old = best[kind]
					if not old or d < old.dist then
						best[kind] = { model = m, kind = kind, dist = d }
					end
					local dir = at + Vector3.new(0, 1.5, 0) - camera.CFrame.Position
					local s = dir.Unit:Dot(camera.CFrame.LookVector) - d / range * 0.12
					if s > math.max(score, 0.8) then
						score, front = s, m
					end
				end
			end
		end
	end
	-- keep toys on the peg they already hang on
	local kept: { Near } = {}
	local used: { [string]: boolean } = {}
	for _, n in shelf do
		if best[n.kind] and #kept < 5 then
			table.insert(kept, best[n.kind])
			used[n.kind] = true
		end
	end
	local rest: { Near } = {}
	for kind, n in best do
		if not used[kind] then
			table.insert(rest, n)
		end
	end
	table.sort(rest, function(a: Near, b: Near)
		return a.dist < b.dist
	end)
	for _, n in rest do
		if #kept < 5 then
			table.insert(kept, n)
		end
	end
	shelf = kept
	aimed = front
	if not aimed then
		local close = 9.5
		for _, n in kept do
			if n.dist < close then
				close = n.dist
				aimed = n.model
			end
		end
	end
end

local lastPick = 0
local function become(target: Model?)
	if not target then
		Hud.slip("Walk up to a toy first", "hand-grip")
		Sfx.play("dull")
		return
	end
	if os.clock() - lastPick < 0.25 then
		return
	end
	lastPick = os.clock()
	send("disguise", { target = target })
end

local STALLS: { [string]: { string } } = {
	Album = { "Toys", "Open the album" },
	Tricks = { "Wardrobe", "Learn a trick" },
	["Dress up"] = { "Wardrobe", "Dress up" },
	Cart = { "Shop", "Look in the cart" },
	Trade = { "Swap", "Swap toys" },
}

-- the one button that does the sensible thing ------------------------------------
type Todo = { act: string, text: string, icon: string, at: Vector3?, model: Model?, page: string? }
local todo: Todo? = nil

local function decide(): Todo?
	local root = rootPart()
	if mine.role == "hunter" or not root then
		return nil
	end
	if mine.state == "boxed" then
		return { act = "rattle", text = "Rattle", icon = "bell" }
	end
	local pos = root.Position
	if mine.role == "prop" then
		if channel.on then
			return { act = "interact", text = "Let go", icon = "x-small" }
		end
		local box = RI:GetAttribute("ToyBox")
		if
			typeof(box) == "Vector3"
			and (tonumber(RI:GetAttribute("PropsBoxed")) or 0) > 0
			and (box - pos).Magnitude < Config.Round.RescueRadius + 2
		then
			return { act = "interact", text = "Free your friend", icon = "gift-box", at = box + Vector3.new(0, 7, 0) }
		end
		if mine.boo > workspace:GetServerTimeNow() and RI:GetAttribute("Phase") == "Hunt" then
			local away, him = Collector.nearest(pos)
			if him and away < Config.Boo.Reach then
				return {
					act = "boo",
					text = "Say boo! (E) · Sly shift (X)",
					icon = "megaphone",
					at = him.at.Position + Vector3.new(0, 11, 0),
				}
			end
		end
		if RI:GetAttribute("Phase") == "Hunt" then
			for _, at in Keys.at do
				if (at - pos).Magnitude < Config.Round.KeyRadius + 1.5 then
					return {
						act = "interact",
						text = "Wind the key",
						icon = "arrow-rotate-right",
						at = at + Vector3.new(0, 6.4, 0),
					}
				end
			end
		end
	end
	if RI:GetAttribute("Phase") == "Lobby" or mine.role == "none" then
		for _, s in hallStalls do
			local stall = STALLS[tostring(s:GetAttribute("Page"))]
			if stall and s.Parent then
				local front = s.Position + s.CFrame.LookVector * -4
				local dx, dz = front.X - pos.X, front.Z - pos.Z
				if dx * dx + dz * dz < 72.25 then
					return {
						act = "open",
						text = stall[2],
						icon = "book-open",
						at = s.Position + Vector3.new(0, 7.5, 0),
						page = stall[1],
					}
				end
			end
		end
	end
	if aimed then
		local kind = tostring(aimed:GetAttribute("Kind"))
		local tall = tonumber(aimed:GetAttribute("Height")) or 3
		return {
			act = "become",
			text = "Be the " .. string.lower(nice(kind)),
			icon = "face-winking",
			at = aimed:GetPivot().Position + Vector3.new(0, tall + 1, 0),
			model = aimed,
		}
	end
	return nil
end

local function context()
	local t = todo
	if not t then
		become(nil)
		return
	end
	Signs.press()
	if t.act == "become" then
		become(t.model)
	elseif t.act == "open" then
		Panels.toggle(t.page)
	else
		send(t.act)
	end
end
local function pick(i: number)
	local n = shelf[i]
	if n and mine.role ~= "hunter" and mine.state == "free" then
		become(n.model)
	end
end

local actions: Hud.Actions = {
	context = context,
	lock = function()
		if mine.role == "prop" and mine.state == "free" then
			Sfx.play(if mine.locked then "letgo" else "freeze")
		end
		send("lock", { on = not mine.locked })
	end,
	ability = function()
		send("ability")
	end,
	taunt = function()
		send(if mine.state == "boxed" then "rattle" else "taunt")
	end,
	menu = function()
		Panels.toggle(nil)
	end,
	pick = pick,
	pinch = function()
		Sfx.play("pinch")
		send("pinch")
	end,
	tag = function()
		send("tag")
	end,
}

-- opening the house ----------------------------------------------------------------
Paint.budget = 0.02 -- the curtain hides the long frames
Screen.hideCore()
Screen.closeChat()
Sound.start()
Hud.mount(actions)
Signs.start()
Effects.start()
ClearView.start()
Closeup.start()
Results.mount()
Results.ready = function(kind: string?, hunter: boolean)
	Net.Intent:FireServer("ready", { kind = kind, hunter = hunter })
end
Panels.mount()
TesterUI.mount()
Signs.show(false)

local begun = false
task.spawn(function()
	Title.play(
		function()
			return House.ready
		end,
		House.built,
		function(): CFrame?
			local root = rootPart()
			if not root then
				return nil
			end
			local flat = root.CFrame
			return CFrame.lookAt(
				flat.Position + flat.LookVector * -13 + Vector3.new(0, 5.6, 0),
				flat.Position + flat.LookVector * 6 + Vector3.new(0, 3, 0)
			)
		end,
		function()
			begun = true
			send("curtain")
			Paint.budget = 0.003
			Hud.show(true)
			Signs.show(true)
		end
	)
end)

-- the curtain and its letters get their first frames before the house starts building
task.delay(0.1, House.start)

-- input ------------------------------------------------------------------------------
local PICKS = {
	[Enum.KeyCode.One] = 1,
	[Enum.KeyCode.Two] = 2,
	[Enum.KeyCode.Three] = 3,
	[Enum.KeyCode.Four] = 4,
	[Enum.KeyCode.Five] = 5,
}
UserInputService.InputBegan:Connect(function(input: InputObject, processed: boolean)
	local kc = input.KeyCode
	if kc == Enum.KeyCode.F2 and RunService:IsStudio() then
		TesterUI.toggle()
		return
	end
	if processed or not begun then
		return
	end
	if kc == Enum.KeyCode.B or kc == Enum.KeyCode.ButtonSelect then
		Panels.toggle(nil)
		return
	end
	if Panels.isOpen() then
		if kc == Enum.KeyCode.ButtonB then
			Panels.close()
		end
		return
	end
	if Results.isOpen() then
		if kc == Enum.KeyCode.E or kc == Enum.KeyCode.Return or kc == Enum.KeyCode.ButtonX then
			Results.go()
		end
		return
	end
	local click = input.UserInputType == Enum.UserInputType.MouseButton1
	if mine.role == "hunter" then
		if kc == Enum.KeyCode.E or kc == Enum.KeyCode.ButtonX or click then
			send("tag")
			Felt.tapKey("E")
		elseif kc == Enum.KeyCode.F or kc == Enum.KeyCode.Q or kc == Enum.KeyCode.R or kc == Enum.KeyCode.ButtonY then
			send("ability")
			Felt.tapKey("F")
		end
		return
	end
	if kc == Enum.KeyCode.Z or (kc == Enum.KeyCode.Space and mine.sneeze > 0.08 and mine.role == "prop") then
		actions.pinch()
		Felt.tapKey("Z")
	elseif kc == Enum.KeyCode.E or kc == Enum.KeyCode.ButtonX then
		Felt.tapKey("E")
		context()
	elseif kc == Enum.KeyCode.Q or kc == Enum.KeyCode.ButtonB then
		Felt.tapKey("Q")
		actions.lock()
	elseif kc == Enum.KeyCode.F or kc == Enum.KeyCode.ButtonY then
		Felt.tapKey("F")
		actions.ability()
	elseif kc == Enum.KeyCode.R then
		send(if mine.state == "boxed" then "rattle" else "interact")
	elseif kc == Enum.KeyCode.X or kc == Enum.KeyCode.ButtonL1 then
		send("shift")
	elseif kc == Enum.KeyCode.T or kc == Enum.KeyCode.DPadUp or kc == Enum.KeyCode.ButtonR1 then
		Felt.tapKey("T")
		actions.taunt()
	elseif PICKS[kc] then
		Felt.tapKey(tostring(PICKS[kc]))
		pick(PICKS[kc])
	elseif click or input.UserInputType == Enum.UserInputType.Touch then
		-- pointing straight at a toy becomes that toy
		local camera = workspace.CurrentCamera
		local ray = camera:ScreenPointToRay(input.Position.X, input.Position.Y)
		local params = RaycastParams.new()
		params.FilterType = Enum.RaycastFilterType.Exclude
		if me.Character then
			params.FilterDescendantsInstances = { me.Character }
		end
		local hit = workspace:Raycast(ray.Origin, ray.Direction * 80, params)
		local m = hit and toyOf(hit.Instance)
		if m then
			become(m)
		end
	end
end)

-- news from the server ------------------------------------------------------------------
local function setState(st: any)
	if type(st) ~= "table" then
		return
	end
	profile = st
	Panels.setState(st)
	AlbumStand.set(st.profile)
	nextUp = ""
	local level = st.profile and tonumber(st.profile.level) or 1
	local l, reward = Names.nextReward(level)
	if l and reward then
		nextUp = string.format("Level %d: %s", l, reward)
	end
end
Net.Profile.OnClientEvent:Connect(setState)
Net.Fx.OnClientEvent:Connect(Effects.onFx)

Net.Notify.OnClientEvent:Connect(function(kind: string, payload: any)
	local d: { [string]: any } = if type(payload) == "table" then payload else {}
	if kind == "announce" then
		Hud.announce((string.gsub(tostring(d.text or ""), " %(bot%)", "")), d.color)
	elseif kind == "toast" or kind == "feed" then
		Hud.slip((string.gsub(tostring(d.text or ""), " %(bot%)", "")))
	elseif kind == "unlock" then
		Sound.unlock()
		Hud.announce(tostring(d.text or ""), Felt.Mint, string.format("Level %d", tonumber(d.level) or 0))
	elseif kind == "channel" then
		channel.on = d.active == true
		if channel.on then
			channel.kind = tostring(d.kind or "key")
			channel.long = tonumber(d.duration) or 5
			channel.ends = tonumber(d.endsAt) or (workspace:GetServerTimeNow() + channel.long)
		end
	elseif kind == "radarWarn" then
		Hud.announce("The clock is about to chime", Felt.Berry, "Hold still or be heard")
		Sfx.play("lastMinute")
	elseif kind == "phase" then
		local ph = tostring(d.phase or "")
		if ph == "Hide" then
			Results.hide()
			Panels.close()
			local hunter = mine.role == "hunter"
			Sfx.play("ready")
			hideFor = tonumber(d.seconds) or Config.Round.HideSeconds
			if hideFor > Config.Round.HideSeconds and not hunter then
				Hud.announce("You are a toy. Hide!", Felt.Mint, "Copy a thing in the room, then hold still", 7)
				Hud.announce("Someone comes looking", Felt.Mint, "He takes anything that moves", 5)
			else
				Hud.announce(if hunter then "You carry the lantern" else "Quick, become something!", Felt.Mint)
			end
		elseif ph == "Hunt" then
			Sfx.play("chime")
			task.delay(0.9, Sfx.play, "door", nil)
			Hud.announce(
				if mine.role == "hunter" then "Find the toys that breathe" else "The Collector is here",
				Felt.Coral,
				if mine.role == "hunter" then nil else "Wind keys to run the clock down"
			)
			if mine.role == "hunter" then
				-- the camera steps in behind him, looking into the room
				task.delay(0.25, function()
					local root = rootPart()
					local camera = workspace.CurrentCamera
					if root and camera.CameraType == Enum.CameraType.Custom then
						local at = root.Position + Vector3.new(0, 2, 0)
						camera.CFrame = CFrame.lookAt(at - root.CFrame.LookVector * 13 + Vector3.new(0, 4, 0), at)
					end
				end)
			end
		elseif ph == "Lobby" then
			Results.hide()
		end
	elseif kind == "results" then
		Results.show(d, profile)
	end
end)

task.spawn(function()
	local ok, res = pcall(function()
		return Net.Request:InvokeServer("getState")
	end)
	if ok and type(res) == "table" then
		setState(res.state)
	end
end)

-- every frame --------------------------------------------------------------------------------
local function friends(): { Hud.Friend }
	local list: { Hud.Friend } = {}
	for _, a in AI:GetChildren() do
		if a:GetAttribute("Role") == "prop" then
			table.insert(list, {
				id = a.Name,
				name = (string.gsub(tostring(a:GetAttribute("Name") or ""), " %(bot%)$", "")),
				kind = tostring(a:GetAttribute("Kind") or ""),
				boxed = a:GetAttribute("State") == "boxed",
				me = a.Name == myId,
			})
		end
	end
	table.sort(list, function(a: Hud.Friend, b: Hud.Friend)
		return a.id < b.id
	end)
	while #list > 4 do
		table.remove(list)
	end
	return list
end

local function moving(): number
	refreshChar()
	local hum = cachedHum
	return if hum then hum.MoveDirection.Magnitude else 0
end

local seen = 0
local crew: { Hud.Friend } = {}
local nextClick = 0
local wasRole = ""
local myInfo: Instance? = nil
local pegsReuse: { Hud.Shelf } = {}
local pinsReuse: { Signs.Pin } = {}
local hudView: Hud.View = {
	phase = "Lobby",
	left = 0,
	total = 1,
	mapName = "Willow House",
	keys = 0,
	keysTotal = Config.Round.KeysPerRound,
	friends = crew,
	hunter = false,
	playing = false,
	boxed = false,
	kind = "",
	kindName = "",
	hearts = Config.Round.PropHearts,
	locked = false,
	hidden = false,
	danger = 0,
	pulse = 0,
	sneeze = 0,
	ability = "Trick",
	abilityIcon = "tag-sparkle",
	cool = 0,
	coolLeft = 0,
	coins = 0,
	level = 1,
	xp = 0,
	nextUp = "",
	shelf = pegsReuse,
	aimed = 0,
	context = nil,
	contextIcon = nil,
	channel = -1,
	channelText = "Winding the key",
	lightsIn = 0,
	lightsOut = false,
}
RunService:BindToRenderStep("PropPanicMain", Enum.RenderPriority.Camera.Value + 5, function(dt)
	Effects.step(dt)
	if not (myInfo and myInfo.Parent == AI) then
		myInfo = AI:FindFirstChild(myId)
	end
	local info = myInfo
	if info then
		mine.role = tostring(info:GetAttribute("Role") or "none")
		mine.state = tostring(info:GetAttribute("State") or "free")
		mine.hearts = tonumber(info:GetAttribute("Hearts")) or Config.Round.PropHearts
		mine.locked = info:GetAttribute("Locked") == true
		mine.kind = tostring(info:GetAttribute("Kind") or "")
		mine.class = tostring(info:GetAttribute("Class") or "Decoy")
		mine.hunterType = tostring(info:GetAttribute("HunterType") or "Collector")
		mine.last = tonumber(info:GetAttribute("LastAbility")) or -999
		mine.sneeze = tonumber(info:GetAttribute("Tickle")) or 0
		mine.boo = tonumber(info:GetAttribute("BooUntil")) or 0
	end
	if not begun then
		return
	end
	local camera = workspace.CurrentCamera
	local camPos = camera.CFrame.Position
	if os.clock() - seen > 0.2 then
		seen = os.clock()
		look()
		crew = friends()
		if mine.role == "hunter" then
			Collector.peek(myId, camPos)
		end
	end
	todo = decide()

	local phase = tostring(RI:GetAttribute("Phase") or "Lobby")
	local now = workspace:GetServerTimeNow()
	local hunt = phase == "Hunt"
	local left = if hunt
		then tonumber(RI:GetAttribute("Clock")) or 0
		else math.max(0, (tonumber(RI:GetAttribute("PhaseEndsAt")) or 0) - now)
	local R = Config.Round
	local total = if hunt
		then R.ClockSeconds
		elseif phase == "Hide" then hideFor
		elseif phase == "Results" then R.ResultsSeconds
		else R.IntermissionSeconds
	local hunter = mine.role == "hunter"
	local playing = mine.role ~= "none" and (hunt or phase == "Hide")
	if wasRole ~= mine.role then
		wasRole = mine.role
		Hud.setHunterRow(hunter)
	end
	local root = rootPart()
	local pos = if root then root.Position else Vector3.zero
	local danger = if playing and not hunter then Critters.danger(pos, 62) else 0
	Sound.intensity(if hunt then math.clamp(0.25 + danger, 0, 1) else 0)
	Sound.last(hunt and left > 0 and left <= 30)
	-- Look up the nearest Collector at most once per frame.
	local nearPos, nearRig = math.huge, nil :: Collector.Rig?
	if hunt and not hunter then
		nearPos, nearRig = Collector.nearest(pos)
	end
	-- the heart is a warning, not a clock: it speaks when he looks your way from nearby, or stands over you
	local pulse = danger
	if hunt and not hunter and nearRig then
		local camAway = (nearRig.at.Position - camPos).Magnitude
		Sound.breathe(nearRig.at.Position + Vector3.new(0, 9, 0), camAway)
		if camAway < 20 then
			pulse = math.max(pulse, 0.5)
		end
	end
	if channel.on and root and os.clock() > nextClick then
		-- the spring tightens: every click a little higher
		local k = math.clamp(1 - (channel.ends - now) / math.max(0.1, channel.long), 0, 1)
		nextClick = os.clock() + 0.24 - k * 0.09
		Sfx.play("wind", { at = pos, pitch = 0.85 + k * 0.5 })
	end
	local long = cooldown()
	local wait = math.max(0, mine.last + long - now)
	Closeup.allowed = playing
		and not hunter
		and mine.state == "free"
		and not channel.on
		and moving() < 0.1
		and not Panels.isOpen()
		and not Results.isOpen()
	Hud.cinema(Closeup.active or Results.isOpen())
	-- he leans over your twitching nose: keep him and you in one picture
	local him: Vector3? = nil
	if
		hunt
		and not hunter
		and mine.state == "free"
		and (Closeup.active or mine.sneeze > 0.05 or mine.boo > now or Effects.scaring())
	then
		if nearRig and nearPos < 22 then
			-- in the close-up he is bent double over you
			him = nearRig.at.Position + Vector3.new(0, if Closeup.active then 5 else 7, 0)
		end
	end
	ClearView.step(
		camPos,
		-- until the results card is up, too: the round often ends with the lens deep in the furniture
		if root and (playing or phase == "Results") and not Title.playing then pos + Vector3.new(0, 1, 0) else nil,
		dt,
		him,
		hunter
	)
	local shelfOn = not hunter
		and mine.state == "free"
		and not Panels.isOpen()
		and not Results.isOpen()
		and not Closeup.active
	table.clear(pegsReuse)
	local at = 0
	if shelfOn then
		for i, n in shelf do
			pegsReuse[i] = { kind = n.kind, name = nice(n.kind) }
			if n.model == aimed then
				at = i
			end
		end
	end
	local p = profile and profile.profile
	local lv = profile and profile.levelInfo
	hudView.phase = phase
	hudView.left = left
	hudView.total = total
	hudView.mapName = tostring(RI:GetAttribute("MapName") or "Willow House")
	hudView.keys = tonumber(RI:GetAttribute("KeysDone")) or 0
	hudView.keysTotal = tonumber(RI:GetAttribute("KeysTotal")) or R.KeysPerRound
	hudView.friends = crew
	hudView.hunter = hunter
	hudView.playing = playing
	hudView.boxed = mine.state == "boxed"
	hudView.kind = mine.kind
	hudView.kindName = if mine.kind == "" then "" else nice(mine.kind)
	hudView.hearts = mine.hearts
	hudView.locked = mine.locked
	hudView.hidden = mine.kind ~= "" and danger < 0.4
	hudView.danger = danger
	hudView.pulse = pulse
	hudView.sneeze = if playing and not hunter and mine.state == "free" then mine.sneeze else 0
	hudView.ability = TRICK[if hunter then mine.hunterType else mine.class] or "Trick"
	hudView.abilityIcon = if hunter
		then (if mine.hunterType == "Warden" then "two-arrows-to-center" else "bell")
		else ICON[mine.class] or "tag-sparkle"
	hudView.cool = math.clamp(wait / math.max(1, long), 0, 1)
	hudView.coolLeft = wait
	hudView.coins = p and tonumber(p.coins) or 0
	hudView.level = p and tonumber(p.level) or 1
	hudView.xp = lv and math.clamp((lv.into or 0) / math.max(1, lv.need or 1), 0, 1) or 0
	hudView.nextUp = nextUp
	hudView.shelf = pegsReuse
	hudView.aimed = at
	hudView.context = todo and todo.text
	hudView.contextIcon = todo and todo.icon
	hudView.channel = if channel.on
		then math.clamp(1 - (channel.ends - now) / math.max(0.1, channel.long), 0, 1)
		else -1
	hudView.channelText = if channel.kind == "rescue" then "Opening the toy box" else "Winding the key"
	hudView.lightsIn = tonumber(RI:GetAttribute("SecondsToLightsOut")) or 0
	hudView.lightsOut = RI:GetAttribute("LightsOut") == true
	Hud.step(hudView, dt)

	-- the world's own tags
	local clear = not Panels.isOpen() and not Results.isOpen() and not Closeup.active
	-- a frozen toy is busy being furniture: no offers to turn into something else
	local quiet = (mine.locked or (mine.kind ~= "" and hunt and nearPos < 24)) and todo ~= nil and todo.act == "become"
	-- on a phone one banner at a time: the offer waits for the ribbon
	if clear and todo and todo.at and not quiet and not (Screen.compact() and Hud.ribboned()) then
		Signs.prompt(todo.at, "E", todo.text, todo.icon)
	else
		Signs.prompt(nil, "E", nil)
	end
	table.clear(pinsReuse)
	Keys.winding = nil
	if clear and hunt and mine.role == "prop" and mine.state == "free" then
		local best, id = math.huge, nil :: string?
		for k, where in Keys.at do
			local d = (where - pos).Magnitude
			if d < best then
				best, id = d, k
			end
		end
		if id then
			if best > R.KeyRadius + 2 then
				table.insert(pinsReuse, { id = "key" .. id, at = Keys.at[id] + Vector3.new(0, 5.5, 0), kind = "key" })
			elseif channel.on and channel.kind == "key" then
				Keys.winding = id
			end
		end
		local box = RI:GetAttribute("ToyBox")
		if typeof(box) == "Vector3" and (tonumber(RI:GetAttribute("PropsBoxed")) or 0) > 0 then
			if (box - pos).Magnitude > R.RescueRadius + 3 then
				table.insert(pinsReuse, { id = "box", at = box + Vector3.new(0, 6, 0), kind = "box", note = "Help!" })
			end
		end
	end
	Signs.pins(pinsReuse)
	Signs.step(dt, if root and playing then pos else nil)
end)

print(string.format("[%s] client ready (%s)", Config.Title, Config.Build))
