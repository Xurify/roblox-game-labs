--!strict
-- The interface as one object: play screen, dossier, morning paper, tester. Main only ever talks to this.
local Ui = script.Parent.Ui
local Paint = require(script.Parent.Kit.Paint)
local Menu = require(Ui.Menu)
local Play = require(Ui.Play)
local Results = require(Ui.Results)
local Tester = require(Ui.Tester)
local Title = require(Ui.Title)

local Hud = {}

export type Callbacks = {
	onAction: () -> (),
	onSprintToggle: (active: boolean) -> (),
	onGadget: (gadgetId: string) -> (),
	onLoud: () -> (),
	onMeta: (payload: any) -> (),
	onTrade: (payload: any) -> (),
	onTester: (payload: any) -> (),
}

function Hud.create(_playerGui: PlayerGui, callbacks: Callbacks)
	local menu: any
	local phase = ""
	local started = false
	local play = Play.create({
		onAction = callbacks.onAction,
		onSprintToggle = callbacks.onSprintToggle,
		onGadget = callbacks.onGadget,
		onLoud = callbacks.onLoud,
		onMenu = function()
			menu.toggle()
		end,
	})
	play.setVisible(false)
	local function refresh()
		play.setVisible(started and not menu.isOpen() and not Results.open())
	end
	-- The dossier's art is painted after the museum opens.
	Paint.later = true
	menu = Menu.create({
		onMeta = callbacks.onMeta,
		onTrade = callbacks.onTrade,
		onChange = function()
			Paint.budget = if menu.isOpen() then 0.025 else 0.006
			refresh()
		end,
	})
	local tester = Tester.create(callbacks.onTester)
	Paint.later = false

	local hud = {}
	function hud.begin()
		started = true
		refresh()
		Paint.budget = 0.006
		task.delay(20, function()
			Paint.later = true
			Results.warm()
			Paint.later = false
		end)
	end
	function hud.toggleDrawer()
		if started and not Results.open() then
			menu.toggle()
		end
	end
	function hud.closeAll(): boolean
		if Results.open() then
			Results.close()
			refresh()
			return true
		elseif menu.isOpen() then
			menu.toggle()
			return true
		end
		return false
	end
	function hud.toggleTester()
		tester()
	end
	function hud.updateState(state: any)
		local before = phase
		phase = state.phase or ""
		if before == "intermission" and phase ~= "intermission" and started then
			task.spawn(Title.wipe, function()
				Results.close()
				refresh()
			end)
		end
		play.state(state)
	end
	function hud.updateProfile(profile: any)
		play.profile(profile)
		play.badge(menu.profile(profile))
	end
	function hud.updateTrade(trade: any)
		menu.trade(trade)
	end
	function hud.showToast(text: string, _color: { number }?, kind: string?)
		if started then
			play.event(kind or "", text)
		end
	end
	function hud.showResults(results: any)
		task.delay(1.6, function()
			if menu.isOpen() then
				menu.toggle()
			end
			Results.show(results, function()
				Results.close()
				refresh()
			end)
			refresh()
		end)
	end
	function hud.step(dt: number)
		play.step(dt)
	end
	return hud
end

return Hud
