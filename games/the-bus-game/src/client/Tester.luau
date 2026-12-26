--!strict
-- Studio only: F2 or the small T opens a list to jump about with. Not part of the game.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Cursor = require(script.Parent.Cursor)
local Hands = require(script.Parent.Hands)

local Tester = {}
local IN_LINE = 5
-- what is written on the button, what the server is asked, with which value
Tester.LIST = {
	{ "Sound", { "Listen", "listen" }, { "Portraits: next ten", "portraits" } },
	{
		"My paws",
		{ "Now", "stance", "now" },
		{ "1 Low", "stance", "low" },
		{ "2 Ready", "stance", "ready" },
		{ "3 Together", "stance", "together" },
		{ "4 Sides", "stance", "sides" },
		{ "5 Only walking", "stance", "walk" },
	},
	{
		"Stages",
		{ "Only the bus", "stages", 1 },
		{ "Boat open", "stages", 6 },
		{ "All open", "stages", 21 },
	},
	{
		"Yard",
		{ "To the yard", "depot", "enter" },
		{ "Three strangers", "depot", "strangers" },
		{ "Fill my bus", "depot", "full" },
		{ "Next way out fails", "depot", "refuse" },
		{ "Strangers go", "depot", "clear" },
	},
	{
		"Trip",
		{ "1", "trip", 1 },
		{ "2", "trip", 2 },
		{ "3 boat", "trip", 3 },
		{ "4", "trip", 4 },
		{ "5 storm", "trip", 5 },
		{ "7", "trip", 7 },
		{ "8 shelves", "trip", 8 },
		{ "10", "trip", 10 },
		{ "11 dive", "trip", 11 },
		{ "12", "trip", 12 },
		{ "13 in the sun", "trip", 13 },
		{ "14 deep, rolling", "trip", 14 },
		{ "15 red button", "trip", 15 },
		{ "16 blimp", "trip", 16 },
		{ "17 hole", "trip", 17 },
		{ "18 fuse, sand", "trip", 18 },
		{ "19 lock", "trip", 19 },
		{ "20 broken bus", "trip", 20 },
		{ "21 boat, dive", "trip", 21 },
		{ "22 blimp, boat", "trip", 22 },
		{ "23 blimp, dive", "trip", 23 },
		{ "First time", "first" },
	},
	{
		"Quiet trip",
		{ "Trip 13: sun", "trip", 13 },
		{ "Splash now", "splash_now" },
	},
	{
		"No end",
		{ "23 quiet", "trip", 23 },
		{ "25 every vehicle", "trip", 25 },
		{ "30 Marge", "trip", 30 },
		{ "35 bus nine", "trip", 35 },
		{ "40 inspection", "trip", 40 },
		{ "57 hardest", "trip", 57 },
		{ "60", "trip", 60 },
		{ "Marge counts", "count" },
	},
	{
		"Best",
		{ "None", "best", 0 },
		{ "Trip 12", "best", 12 },
		{ "Trip 34", "best", 34 },
		{ "Trip 60", "best", 60 },
		{ "End: storm", "end", "storm" },
	},
	{
		"Twist",
		{ "Hedgehogs", "twist", "hedgehogs" },
		{ "Cake", "twist", "cake" },
		{ "Power cut", "twist", "dark" },
		{ "Asleep", "twist", "asleep" },
		{ "Twins", "twist", "class" },
	},
	{
		"",
		{ "Bags", "twist", "bags" },
		{ "Fakes", "twist", "fakes" },
		{ "Fog", "twist", "fog" },
		{ "Wind", "twist", "wind" },
		{ "Two: cake, fog", "twist", "cake+fog" },
		{ "None", "twist", "" },
		{ "From the seed", "twist", "seed" },
	},
	{
		"Clock",
		{ "Skip road", "skip" },
		{ "Lead 10", "lead", 10 },
		{ "Caught", "lead", 0.1 },
		{ "Lead 110", "lead", 110 },
		{ "End: storm", "end", "storm" },
		{ "End: courage", "end", "courage" },
	},
	{ "Alien", { "Copy", "alien", "copy" }, { "Thing", "alien", "thing" }, { "Mischief", "mischief" } },
	{
		"Fakes",
		{ "Feeler", "slip", "feeler" },
		{ "Paper flap", "slip", "patch" },
		{ "Tail", "slip", "tail" },
		{ "Lamp", "bold", "lamp" },
		{ "Scares", "bold", "scare" },
		{ "To the wheel", "bold", "wheel" },
		{ "To the door", "bold", "door" },
	},
	{
		"Card",
		{ "Wrong photo", "fault", "photo" },
		{ "Wrong color", "fault", "colour" },
		{ "Wrong number", "fault", "number" },
		{ "Right card, still a fake", "fault", "none" },
	},
	{
		"On the roof",
		{ "Suitcase loose", "roof", "case" },
		{ "Parcel loose", "roof", "parcel" },
		{ "Ladder loose", "roof", "ladder" },
		{ "It falls off", "roof", "falls" },
	},
	{ "One of us", { "A fake copies you", "copycat" }, { "Trip 17", "trip", 17 } },
	{
		"Danger",
		{ "Hitchhiker", "danger", "hitchhiker" },
		{ "Tapper", "danger", "tapper" },
		{ "Fire", "danger", "fire" },
		{ "Lantern Fish", "danger", "lanternfish" },
		{ "Substitute", "meet", "substitute" },
		{ "Other Bus", "meet", "otherbus" },
		{ "Wet prints", "meet", "boots" },
		{ "Wrong station", "meet", "falsestation" },
		{ "Big Eye", "meet", "eye" },
		{ "Two lights", "meet", "light" },
		{ "Tapper is a friend", "befriend", "tapper" },
		{ "Hitchhiker is a friend", "befriend", "hitchhiker" },
		{ "Tapper, hot kid", "clash", "tapper" },
		{ "Fire, thirsty kid", "clash", "fire" },
		{ "Lamp out", "lamp" },
	},
	{
		"Kids",
		{ "Cold", "want", "cold" },
		{ "Hot", "want", "hot" },
		{ "Thirsty", "want", "thirsty" },
		{ "Scared", "want", "scared" },
		{ "Asleep", "want", "asleep" },
		{ "To a stop, one asleep", "sleeper" },
		{ "One freezes, clock", "frozen" },
		{ "Shivers: cold", "ail", "cold" },
		{ "Shivers: sick", "ail", "sick" },
		{ "One floats", "aloft" },
		{ "One has had enough", "packs" },
	},
	{
		"Blimp",
		{ "Fire is low", "blimp", "low" },
		{ "A hole", "blimp", "hole" },
		{ "Too heavy", "blimp", "heavy" },
		{ "All well", "blimp", "full" },
	},
	{
		"Paws",
		{ "To a stop, two asleep", "sleepers" },
		{ "Friend takes other paw", "friendpaw" },
		{ "Swing", "swing" },
		{ "One wanders off", "rover" },
		{ "One packs its bag", "packs" },
	},
	{
		"Shelf",
		{ "Kid with a big thing", "shelf", "big" },
		{ "A shelf drops its thing", "shelf", "falls" },
		{ "Scared, teddy is up", "shelf", "teddy" },
		{ "A fake claims a bag", "shelf", "claim" },
		{ "Back from last time", "shelf", "kept" },
	},
	{
		"Clean bus",
		{ "Make a mess", "mess", "one" },
		{ "Filthy bus", "mess", "filthy" },
		{ "Clean all", "mess", "clean" },
		{ "Thing on every seat", "mess", "seats" },
	},
	{
		"Seat all",
		{ "Cats", "class", "cat" },
		{ "Mice", "class", "mouse" },
		{ "Owls", "class", "owl" },
		{ "Frogs", "class", "frog" },
		{ "Cows", "class", "cow" },
	},
	{
		"Buckleys",
		{ "Elfi and Josie", "buckleys" },
		{ "Walkie-talkie: next hold", "walkie" },
		{ "Trip with the farm", "farm" },
	},
	{
		"Fish",
		{ "Trip 11", "trip", 11 },
		{ "All bowls sink", "bowl" },
		{ "One asks", "want", "dry" },
		{ "A fake copies one", "alien", "copy" },
	},
	{
		"Kyutis",
		{ "Nika gets on", "nika" },
		{ "Nika and Lana on the bus", "sisters" },
		{ "Lana's bowl on or off", "airbowl" },
		{ "Trip to the Kyutis", "kyutis" },
	},
	{
		"Courage",
		{ "Fright", "scare", 25 },
		{ "Curl up", "scare", 100 },
		{ "Bot curls up", "friend", 100 },
	},
	{
		"Blankets",
		{ "None dry", "dry", 0 },
		{ "All damp", "damp" },
		{ "All dry", "dry", 6 },
		{ "Clock 40 s", "clock", 40 },
	},
	{
		"People",
		{ "The boss gets on next", "boss" },
		{ "... and Benno is there", "boss", "trainee" },
		{ "False boss: his badge", "caller", "false:2" },
		{ "False boss: his boots", "caller", "false:3" },
		{ "False boss: his curl", "caller", "false:4" },
		{ "The real one, there", "caller", "real" },
		{ "Lou: a knock", "moves", "gate" },
		{ "Lou: the box", "moves", "box" },
		{ "Lou: the radio", "moves", "radio" },
	},
	{
		"Stories",
		{ "Benno, next step", "story", "trainee" },
		{ "Ira and Tessa, next", "story", "ira" },
		{ "Mrs. Park, next", "story", "park" },
		{ "Forget stories", "untell" },
	},
	{
		"Nika",
		{ "Talk 1", "step", "nika 1" },
		{ "Talk 2", "step", "nika 2 1" },
		{ "Talk 3", "step", "nika 3 -1" },
		{ "Fork, give", "step", "nika 4 2" },
		{ "Fork, keep", "step", "nika 4 -2" },
	},
	{
		"Later",
		{ "Song, back", "step", "nika 5 2 back" },
		{ "Song, kept", "step", "nika 5 -2 keep" },
		{ "Told, back", "step", "nika 6 2 back" },
		{ "Told, kept", "step", "nika 6 -2 keep" },
		{ "Benno", "step", "benno 1 0 keep" },
	},
	{
		"Lana",
		{ "The label", "step", "lana 1" },
		{ "Dark house", "step", "lana 2" },
		{ "The crack", "step", "lana 3" },
		{ "The picture", "step", "lana 4" },
		{ "The lamp", "step", "lana 5" },
	},
	{
		"Sky",
		{ "Two moons", "step", "sky 1" },
		{ "Hay bale", "step", "sky 2" },
		{ "It waits", "step", "sky 3" },
		{ "The face", "step", "sky 4" },
		{ "School", "step", "sky 5" },
	},
	{
		"End",
		{ "Greta 1", "step", "greta 1" },
		{ "Greta 2", "step", "greta 2" },
		{ "Greta 3", "step", "greta 3" },
		{ "20: home", "fakes", "back" },
		{ "20: let go", "fakes", "ship" },
	},
	{
		"The bus breaks",
		{ "Flat tire", "break", "tyre" },
		{ "Engine boils", "break", "boil" },
		{ "Headlamps", "break", "lamps" },
		{ "The door jams", "break", "door" },
	},
	{
		"Gas",
		{ "A station ahead", "station" },
		{ "Tank 20", "fuel", 20 },
		{ "Tank empty", "fuel", 0 },
		{ "Tank full", "fuel", 100 },
	},
	{
		"Pranks",
		{ "Foam on me", "prank", "foam" },
		{ "Me in the box", "prank", "inbox" },
		{ "Hard brake", "brake" },
	},
	{
		"Badges",
		{ "10: the boat", "hand", "badge_10" },
		{ "25: the blimp", "hand", "badge_25" },
		{ "50: the submarine", "hand", "badge_50" },
		{ "100: the bear", "hand", "badge_100" },
		{ "All on, or none", "badges" },
	},
	{
		"Hand over",
		{ "List", "hand", "list" },
		{ "Pump", "hand", "pump" },
		{ "Pencils", "hand", "pencils" },
		{ "Pegs", "hand", "pegs" },
		{ "Thermos", "hand", "thermos" },
		{ "Key", "hand", "key" },
		{ "Stamp", "hand", "stamp" },
	},
	{
		"",
		{ "Broom", "hand", "broom" },
		{ "Corks", "hand", "corks" },
		{ "Can", "hand", "can" },
		{ "Straps", "hand", "straps" },
		{ "Oil", "hand", "oil" },
		{ "Lamp", "hand", "lamp" },
	},
	{
		"",
		{ "Jug", "hand", "jug" },
		{ "Syrup", "hand", "syrup" },
		{ "Cover", "hand", "cover" },
		{ "Needle", "hand", "needle" },
		{ "Fuse", "hand", "fuse" },
		{ "Lock", "hand", "lock" },
	},
	{
		"Lou's boat",
		{ "Begins", "step", "boat 1" },
		{ "The plank", "step", "boat 2" },
		{ "The name", "step", "boat 3" },
		{ "The end", "step", "boat 4" },
		{ "All told", "told" },
	},
	{
		"Pigeon",
		{ "Begins", "step", "pigeon 1" },
		{ "On the bus", "step", "pigeon 2" },
		{ "The wool", "step", "pigeon 3" },
		{ "The end", "step", "pigeon 4" },
	},
	{
		"Ticket",
		{ "Begins", "step", "ticket 1" },
		{ "Albert", "step", "ticket 2" },
		{ "Punch it", "step", "ticket 3" },
		{ "The end", "step", "ticket 4" },
	},
	{
		"Costume",
		{ "Takes lamp", "steal", "lamp" },
		{ "Extinguisher", "steal", "extinguisher" },
		{ "Mug", "steal", "mug" },
		{ "Blankets", "steal", "blankets" },
	},
	{
		"Panel",
		{ "Heat A", "row", 1 },
		{ "Heat C", "row", 3 },
		{ "Windows open", "motor" },
		{ "Fuse out", "blow" },
		{ "Fuse in", "mend" },
		{ "Lock wheel", "lock" },
		{ "Fake at the panel", "fiddle" },
	},
	{
		"New switches",
		{ "All four, now", "switches" },
		{ "Dark stretch", "dim" },
		{ "Splash on the glass", "splash" },
		{ "A fake runs after us", "runner" },
		{ "Trip 29", "trip", 29 },
	},
	{
		"Red button",
		{ "Seats", "silly", "bounce" },
		{ "Horn", "silly", "tune" },
		{ "Colors", "silly", "colours" },
		{ "Sneeze", "silly", "sneeze" },
		{ "Bored kid", "rover" },
		{ "Something rolls", "roll" },
	},
	{
		"Cosy",
		{ "Happy bus now", "hum" },
		{ "Quiet stretch now", "lull" },
		{ "A goodbye now", "goodbye" },
		{ "Give one thing", "keeps", "one" },
		{ "Fill all places", "keeps", "all" },
		{ "Empty them", "keeps", "none" },
	},
	{
		"Drawing",
		{ "A kid wants to draw", "draw", "ask" },
		{ "Finish the drawing", "draw", "done" },
		{ "Bump", "draw", "bump" },
		{ "A fake draws", "draw", "fake" },
	},
	{
		"Back door",
		{ "Open or shut", "hatch" },
		{ "A kid missed the bus", "missed" },
		{ "A fake opens it", "slyhatch" },
	},
	{
		"Lever",
		{ "Cloth on it", "cloth" },
		{ "Pull to boat", "pull", "boat" },
		{ "Dive", "pull", "dive" },
		{ "Wheels", "pull", "dry" },
	},
	{
		"Storm bear",
		{ "Shows itself now", "bear", "reveal" },
		{ "Lights blink now", "bear", "blink" },
		{ "Trip 5", "trip", 5 },
		{ "Trip 20", "trip", 20 },
		{ "20: into it", "wreck", 1100 },
	},
	{ "Trouble", { "Tree", "trouble", "tree" }, { "Mud", "trouble", "mud" }, { "Storm wave", "wave" } },
	{ "Crew", { "Add bot", "bot" }, { "Remove bot", "nobot" }, { "Leave and join", "late" } },
	{ "Save", { "+500 coins", "coins", 500 }, { "-500", "coins", -500 }, { "Forget all", "forget" } },
	{
		"Store",
		{ "Off", "store", "off" },
		{ "On", "store", "on" },
		{ "Not read", "unread" },
		{ "No connection 9 s", "silence", 9 },
	},
} :: { { any } }

function Tester.open(send: (string, any?) -> ())
	if not RunService:IsStudio() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "Tester"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 50
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	local panel = Instance.new("ScrollingFrame")
	panel.Size = UDim2.fromOffset(560, 372)
	panel.Position = UDim2.fromOffset(12, 52)
	panel.BackgroundColor3 = Color3.fromHex("F6EBD2")
	panel.BorderSizePixel = 0
	panel.Visible = false
	panel.Parent = gui
	local function button(parent: Instance, text: string, x: number, y: number, w: number, act: (...any) -> ())
		local b = Instance.new("TextButton")
		b.Name, b.Text = text, text
		b.Position, b.Size = UDim2.fromOffset(x, y), UDim2.fromOffset(w, 36)
		b.BackgroundColor3, b.TextColor3 = Color3.fromHex("1F4E5F"), Color3.fromHex("F7EBD0")
		b.TextSize, b.TextWrapped = 13, true
		b.FontFace = Font.fromEnum(Enum.Font.GothamMedium)
		b.BorderSizePixel = 0
		b.Parent = parent
		b.Activated:Connect(act)
		return b
	end
	local y = 8
	for _, row in Tester.LIST do
		local l = Instance.new("TextLabel")
		l.Text, l.TextSize = row[1], 15
		l.FontFace = Font.fromEnum(Enum.Font.GothamBold)
		l.BackgroundTransparency = 1
		l.TextColor3 = Color3.fromHex("33261E")
		l.Position, l.Size = UDim2.fromOffset(6, y), UDim2.fromOffset(58, 36)
		l.Parent = panel
		local n = #row - 1
		-- five in a line, or nobody can read them
		local w = (480 - (IN_LINE - 1) * 4) / IN_LINE
		for k = 2, #row do
			local b = row[k]
			local column, line = (k - 2) % IN_LINE, (k - 2) // IN_LINE
			button(panel, b[1], 68 + column * (w + 4), y + line * 40, w, function()
				if b[2] == "listen" then
					require(script.Parent.Sounds.Listen).show(gui, panel)
				elseif b[2] == "stance" then
					require(script.Parent.Crew.Paws).stance = b[3]
				elseif b[2] == "portraits" then
					require(script.Parent.Ui.Portraits).show(gui)
				elseif b[2] == "stages" then
					panel.Visible = false
					require(script.Parent.Ui.Stages).show({
						reached = b[3],
						best = if b[3] > 1 then b[3] + 2 else 0,
						drive = function(trip)
							Hands.hold(false)
							send("trip", trip)
						end,
						back = function()
							Hands.hold(false)
						end,
					})
				else
					if b[2] == "bear" then
						-- only what one sees: the server knows nothing about it
						Players.LocalPlayer:SetAttribute("BearTest", b[3])
					else
						send(b[2], b[3])
					end
				end
			end)
		end
		y += math.ceil(n / IN_LINE) * 40 + 6
	end
	panel.CanvasSize = UDim2.fromOffset(0, y)
	local function toggle()
		panel.Visible = not panel.Visible
		Cursor.need("tester", panel.Visible)
		if panel.Visible then
			Hands.hold(true)
		else
			Hands.hold(false)
		end
		local modal = panel:FindFirstChild("Modal")
		if modal then
			(modal :: TextButton).Modal = panel.Visible
		end
	end
	local modal = button(panel, "Modal", -100, -100, 1, function() end)
	modal.Text = ""
	-- at the right edge, clear of the gauges
	button(gui, "T", 0, 0, 36, toggle).Position = UDim2.new(1, -44, 0.5, -18)
	UserInputService.InputBegan:Connect(function(input)
		if input.KeyCode == Enum.KeyCode.F2 then
			toggle()
		end
	end)
end

return Tester
