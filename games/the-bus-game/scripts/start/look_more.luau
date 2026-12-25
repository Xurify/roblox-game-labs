--!nocheck
-- more screens for look.luau: the first picture with its two buttons, and the real title that takes over
return function(screen, goods)
	local R = require("@lune/roblox")
	local function evening(then_)
		return function(fake)
			fake.replace["first/Photo"] = function()
				return {}
			end
			fake.replace["first/TitleIcons"] = function()
				return fake.req("shared/TitleIcons")
			end
			fake.replace["first/TitlePlan"] = function()
				return fake.req("shared/Sim/TitlePlan")
			end
			local E = fake.req("first/Evening")
			E.open()
			-- the picture itself is put there by hand: there is no EditableImage here
			local page = fake.find("Page")
			local l = fake.make("ImageLabel")
			l.Size, l.Position = R.UDim2.fromScale(1, 1), R.UDim2.new()
			l.BackgroundTransparency, l.Shown, l.ZIndex = 1, "evening", 1
			l.Parent = page
			fake.run(0.5)
			if then_ then
				then_(fake, E)
			end
		end
	end
	local function title(reached)
		return function(fake, E)
			local early = fake.make("ScreenGui")
			early.Name, early.DisplayOrder = "Signs", 3
			early.Parent = fake.gui
			local Start = fake.req("client/Ui/Start")
			Start.build(early)
			local function nothing() end
			Start.title(nothing, reached, {
				there = true,
				animal = "bear",
				stripe = 1,
				coat = nothing,
				set = nothing,
				stage = nothing,
				others = nothing,
			})
			E.words(false)
			fake.run(1)
		end
	end
	screen("title-first", 1600, 900, nil, evening())
	screen("title", 1600, 900, nil, evening(title(6)))
	screen("title-new", 1920, 1080, nil, evening(title(1)))
	screen("title-phone-first", 844, 390, { phone = true }, evening())
	screen("title-phone", 844, 390, { phone = true }, evening(title(6)))
	screen(
		"title-closer",
		1600,
		900,
		nil,
		evening(function(fake, E)
			E.words(false)
			E.closer()
			fake.run(6)
		end)
	)
end
