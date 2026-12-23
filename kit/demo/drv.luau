return function(Lab)
	local ps = Lab.player:WaitForChild("PlayerScripts")
	local Kit = ps:WaitForChild("Kit")
	local Screen = require(Kit.Screen)
	local Motion = require(Kit.Motion)
	local Sfx = require(Kit.Sfx)
	local Icons = require(Kit.Icons)
	Screen.hideCore()
	Screen.closeChat()
	local bg = Screen.layer("Bg", 1, true)
	local f = Instance.new("Frame") f.Size = UDim2.fromScale(1,1) f.BackgroundColor3 = Color3.fromRGB(30,34,60) f.Parent = bg
	local hud = Screen.layer("Hud", 5)
	local tb = Screen.topbar()
	Lab.log("viewport", Screen.viewport(), "compact", Screen.compact(), "scale", Screen.scale(), "topbar", tb.x, tb.y, tb.w, tb.h, "hud", hud.AbsolutePosition, hud.AbsoluteSize, "bg", bg.AbsolutePosition, bg.AbsoluteSize)
	local strip = Instance.new("Frame") strip.Position = UDim2.fromOffset(tb.x, tb.y) strip.Size = UDim2.fromOffset(tb.w, tb.h) strip.BackgroundColor3 = Color3.fromRGB(80,200,120) strip.Parent = hud
	local row = Instance.new("Frame") row.BackgroundTransparency = 1 row.Position = UDim2.fromOffset(20, 90) row.Size = UDim2.new(1,-40,0,200) row.Parent = hud
	local g = Instance.new("UIGridLayout") g.CellSize = UDim2.fromOffset(44,44) g.Parent = row
	for _, n in {"trophy","sword","star","shield-check","bullet-flying","flame","snowflake","crown","gear","x","check-large","lightning-bolt","compass","heart","backpack","hammer-code","music-note","speaker","trash-can","wallet","sun","moon","skull","bomb","wrench"} do
		Icons.make(row, n, 36, Color3.new(1,1,1))
	end
	local b = Instance.new("TextButton") b.Size = UDim2.fromOffset(200,64) b.Position = UDim2.new(0.5,-100,1,-90) b.Text = "PLAY" b.TextSize = 28 b.Parent = hud
	Motion.button(b, { onDown = function() Sfx.play("tap") end })
	Motion.enter(b)
	local label = Instance.new("TextLabel") label.Size = UDim2.fromOffset(200,50) label.Position = UDim2.new(0.5,-100,1,-160) label.TextSize = 30 label.Parent = hud
	Motion.count(label, 0, 1250, 1)
	for _, n in {"hover","tap","back","open","error","coin","reward","whoosh","hit","heavyHit","clang","explosion"} do Sfx.play(n) task.wait(0.1) end
	Sfx.play("explosion", { at = Vector3.new(0,5,0) })
	local loop = Sfx.loop({ s = "fall", pitch = 0.8, vol = 0.3 }) loop.set(0.6, 1.4) task.wait(0.5) loop.stop()
	local song = Sfx.music({ bpm = 90, scale = Sfx.Scales.pentatonic, voices = { { steps = "0..2..4.", vol = 0.3, echo = 0.6 }, { steps = "0.......", octave = -2 } } })
	Motion.shake(0.6) Motion.kickFov(8)
	Lab.wait(1.5)
	Lab.log("label", label.Text, "scale", b.MotionScale.Scale, "fov", workspace.CurrentCamera.FieldOfView)
	Motion.pop(label)
	Lab.shot("kit")
	song.stop()
	Lab.log("sounds left", #game:GetService("SoundService").KitSounds:GetChildren())
	Lab.wait(2.5)
	Lab.shot("a")
	Lab.wait(38)
	Lab.shot("b")
	Lab.wait(4)
	Lab.shot("c")
	Lab.log("sounds after", #game:GetService("SoundService").KitSounds:GetChildren(), "icon w", row:FindFirstChild("Icon").TextBounds)
	Lab.finish()
end
