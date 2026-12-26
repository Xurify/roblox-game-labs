--!strict
-- What the iron plaque says after a pit run or a duel, and the one line that greets you after time away.
-- Every number here comes from the server's own result; nothing is worked out on this side.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Hud = require(script.Parent.Hud)
local Net = require(script.Parent.Net)
local Result = require(script.Parent.Result)
local Sfx = require(script.Parent.Kit.Sfx)
local Title = require(script.Parent.Title)

local RoundEnd = {}
local lp = Players.LocalPlayer
local shownAt = 0
local walking = 0
local walkCloses = false

local function again(mode: string): () -> ()
	return function()
		Result.close()
		Net.send("again", { mode = mode })
	end
end

local BELL: () -> Result.Action = function()
	return { text = "Ring the bell", key = "R", code = Enum.KeyCode.R, pad = Enum.KeyCode.ButtonY, fn = again("bell") }
end

local function pit(r: any)
	local rows: { Result.Row } = {}
	if r.killer then
		table.insert(rows, {
			icon = "circle-x",
			tone = "bad",
			text = r.killer .. " flattened you",
			sub = if r.worst == r.killer or not r.worst
				then string.format("It took %d of your health", r.took)
				else string.format("%s wore you down first: %d health", r.worst, r.took),
		})
	else
		table.insert(rows, {
			icon = "check-large",
			tone = "good",
			text = "You walked out with everything",
			sub = if r.worst
				then string.format("%s hurt you most: %d health", r.worst, r.took)
				else "Nothing laid a hand on you",
		})
	end
	local verdict
	if r.first then
		verdict = "Your first mark. Now beat it"
	elseif r.isBest then
		verdict = string.format("New best. It was wave %d", r.before)
	elseif r.wave == r.best then
		verdict = "Level with your best"
	else
		local gap = r.best - r.wave
		verdict = string.format("%d %s short of your best", gap, if gap == 1 then "wave" else "waves")
	end
	walkCloses = true
	Result.show({
		side = "mid",
		caption = "Wave reached",
		rows = rows,
		number = r.wave,
		decimals = 0,
		unit = "",
		verdict = verdict,
		good = r.isBest or r.first,
		nextName = if r.boss
			then string.format("Next up: boss wave %d", r.next)
			else string.format("Next up: wave %d", r.next),
		nextValue = string.format("+%d scrap", r.pay),
		small = if r.lost > 0
			then string.format("Kept %d scrap, dropped %d", r.kept, r.lost)
			elseif r.kept > 0 then string.format("Kept all %d scrap", r.kept)
			else nil,
		primary = {
			text = "Back in the pit",
			key = "E",
			code = Enum.KeyCode.E,
			pad = Enum.KeyCode.ButtonA,
			fn = again("pit"),
		},
		secondary = BELL(),
	})
end

local function edgeRow(d: any): Result.Row
	local e = d.edge
	local tone = if d.won then "good" else "bad"
	local icon = if d.won then "check-large" else "circle-x"
	if not e or e.key == "skill" then
		return {
			icon = icon,
			tone = tone,
			text = if d.won then "You out-fought an equal weapon" else d.foe .. " landed more blows",
			sub = "The two weapons were a match",
		}
	end
	local mine, theirs = if d.won then e.win else e.lose, if d.won then e.lose else e.win
	if e.key == "reach" then
		return {
			icon = icon,
			tone = tone,
			text = if d.won then "Your reach won it" else d.foe .. " had the longer reach",
			sub = string.format("Yours %.1f m, theirs %.1f m", mine, theirs),
		}
	elseif e.key == "speed" then
		return {
			icon = icon,
			tone = tone,
			text = if d.won then "You swung faster" else d.foe .. " swung faster",
			sub = string.format("Yours every %.2f s, theirs %.2f s", mine, theirs),
		}
	end
	return {
		icon = icon,
		tone = tone,
		text = if d.won then "Your blows hit harder" else d.foe .. " hit harder",
		sub = string.format("Yours %d damage, theirs %d", math.floor(mine + 0.5), math.floor(theirs + 0.5)),
	}
end

local REBUILT = {
	damage = "%s is forging something heavier",
	reach = "%s is forging something longer",
	speed = "%s is forging something faster",
}
local COUNTER_LINE = {
	reach = "%s forged a %s to answer your reach",
	speed = "%s forged a %s to answer your speed",
	damage = "%s forged a %s to answer your power",
}
local function rebuiltLine(d: any): string?
	if d.rebuiltPart then
		local fmtLine: string? = if type(d.rebuiltVs) == "string" then COUNTER_LINE[d.rebuiltVs] else nil
		if fmtLine then
			return string.format(fmtLine, d.foe, d.rebuiltPart)
		end
		return string.format("%s forged a %s for the rematch", d.foe, d.rebuiltPart)
	end
	if d.rebuilt and REBUILT[d.rebuilt] then
		return string.format(REBUILT[d.rebuilt], d.foe)
	end
	return nil
end
local function duel(d: any)
	local verdict
	if d.w > d.l then
		verdict = if d.w + d.l == 1 then "First blood to you" else "You lead " .. d.foe
	elseif d.w < d.l then
		verdict = d.foe .. " leads"
	else
		verdict = "All square with " .. d.foe
	end
	walkCloses = false
	Result.show({
		side = "mid",
		caption = "You against " .. d.foe,
		rows = { edgeRow(d) },
		number = d.w,
		decimals = 0,
		unit = " : " .. tostring(d.l),
		verdict = verdict,
		good = d.won,
		nextName = if d.w >= d.l
			then string.format("Win the next: %d : %d", d.w + 1, d.l)
			else string.format("Close the gap: %d : %d", d.w + 1, d.l),
		nextValue = "+" .. tostring(d.pay) .. " scrap",
		small = rebuiltLine(d) or string.format("Earned %d scrap", d.scrap),
		primary = {
			text = "Again",
			key = "E",
			code = Enum.KeyCode.E,
			pad = Enum.KeyCode.ButtonA,
			fn = again("duel"),
		},
		secondary = {
			text = "Leave the ring",
			key = "C",
			code = Enum.KeyCode.C,
			pad = Enum.KeyCode.ButtonB,
			fn = function()
				Result.close()
				Net.send("leave")
			end,
		},
	})
end

function RoundEnd.start()
	local token = 0
	-- let the last blow land on screen before the plaque drops
	local function after(secs: number, fn: () -> ())
		token += 1
		local my = token
		task.delay(secs, function()
			if token == my then
				shownAt = os.clock()
				walking = 0
				fn()
			end
		end)
	end
	Net.on("pitResult", function(r)
		if r.killer then
			Sfx.play("snuff")
		end
		after(if r.killer then 0.9 else 0.35, function()
			pit(r)
		end)
	end)
	Net.on("duelResult", function(d)
		after(1.1, function()
			duel(d)
		end)
	end)
	Net.on("arena", function(d)
		-- moving on by any other door puts the plaque away
		if d.id ~= "hub" and Result.isOpen() then
			Result.close()
		end
	end)
	Net.on("back", function(d)
		task.spawn(function()
			local t0 = os.clock()
			while (Title.isOpen() or Result.isOpen()) and os.clock() - t0 < 120 do
				task.wait(0.25)
			end
			task.wait(1.6)
			local names = d.renters or {}
			local first = names[1]
			if not first then
				return
			end
			local who = if #names > 1
				then string.format("%s and %d other bot smiths", first.name, #names - 1)
				else "Bot smith " .. first.name
			Hud.announce(string.format("%s rented your %s. Their marks are on the bell", who, d.weapon), "gold")
		end)
	end)
	-- walking off is an answer too: after a pit run the plaque makes way for anyone who sets out across the hub
	RunService.Heartbeat:Connect(function(dt)
		if not (walkCloses and Result.isOpen()) or os.clock() - shownAt < 1.5 then
			return
		end
		local char = lp.Character
		local hum = char and char:FindFirstChildOfClass("Humanoid")
		if hum and hum.Health > 0 and hum.MoveDirection.Magnitude > 0.2 then
			walking += dt
			if walking > 0.9 then
				Result.close()
			end
		else
			walking = 0
		end
	end)
end

return RoundEnd
