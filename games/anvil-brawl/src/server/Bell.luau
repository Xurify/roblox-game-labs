--!strict
-- The Big Bell: one swing from the pad, judged here. The client only says when it swung.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Workspace = game:GetService("Workspace")

local Shared = ReplicatedStorage.Shared
local Config = require(Shared.Config)
local Layout = require(Shared.Layout)
local BellSim = require(Shared.Sim.Bell)
local Blueprint = require(Shared.Sim.Blueprint)
local Progression = require(Shared.Sim.Progression)
local Ctx = require(script.Parent.Ctx)

local Bell = {}

local ready: { [Player]: number } = {}

-- Real marks around this player: other people on the server and the smiths who rented their design.
local function others(player: Player): { BellSim.Mark }
	local out: { BellSim.Mark } = {}
	for _, p in Players:GetPlayers() do
		if p ~= player then
			local d = Ctx.Store.get(p)
			if d and d.bell.best > 0 then
				table.insert(out, { name = p.DisplayName, h = d.bell.best, kind = "player" })
			end
		end
	end
	local d = Ctx.Store.get(player)
	if d then
		for _, r in d.renters do
			table.insert(out, { name = r.name, h = r.h, kind = "renter" })
		end
	end
	return out
end

function Bell.view(player: Player): any
	local d = Ctx.Store.get(player)
	if not d then
		return nil
	end
	local marks = others(player)
	return {
		best = d.bell.best,
		last = d.bell.last,
		swings = d.bell.swings,
		next = BellSim.nextAbove(d.bell.best, marks, Config),
		marks = marks,
	}
end

local function judge(player: Player, q: number, char: Model?)
	local d = Ctx.Store.get(player)
	local slot = d.slots[d.equipped] or d.slots[1]
	local mods = Ctx.Weapons.mods(slot.material, slot.mutation)
	local unlocked, allowed = Ctx.Store.unlocked(player)
	local budget = Progression.budget(Ctx.Store.level(player), Config)
	local function statsOf(parts: { any }): any
		return Blueprint.stats({ parts = parts }, Config, mods)
	end
	local function fits(parts: { any }): boolean
		return Blueprint.validate({ parts = parts }, budget, Config, unlocked).ok
	end
	local parts = if fits(slot.parts) then slot.parts else Config.Presets.starter.parts
	local truth = BellSim.truth(parts, q, statsOf, fits, allowed, Config)
	local first = d.bell.swings == 0
	local before = d.bell.best
	local isBest, diff = BellSim.record(d.bell, truth.h)
	Ctx.Net.pushAll("bellPuck", { m = char, h = truth.h, q = q, who = player.DisplayName, best = d.bell.best })
	Ctx.Net.push(player, "bell", {
		truth = truth,
		first = first,
		isBest = isBest,
		diff = diff,
		before = before,
		slot = d.equipped,
		weapon = slot.name,
		next = BellSim.nextAbove(truth.h, others(player), Config),
	})
	if truth.h >= Config.Bell.Top and before < Config.Bell.Top then
		Ctx.Net.pushAll("announce", {
			text = string.format("%s rang the Big Bell: %.1f m", player.DisplayName, truth.h),
			tone = "rare",
		})
	end
	Ctx.Store.markDirty(player)
end

local function onSwing(player: Player, payload: any)
	local d = Ctx.Store.get(player)
	local char = player.Character
	local root = char and char:FindFirstChild("HumanoidRootPart")
	if not d or not (root and root:IsA("BasePart")) or Ctx.Arenas.state(player).ctx ~= "hub" then
		return
	end
	if ((root.Position - Layout.BellPad) * Vector3.new(1, 0, 1)).Magnitude > Config.Bell.PadRange then
		return
	end
	local clock = os.clock()
	if (ready[player] or 0) > clock then
		return
	end
	local f = Ctx.Fighters.playerFighter(player)
	if not f or not Ctx.Fighters.swing(f) then
		return
	end
	ready[player] = clock + Config.Bell.Rest
	-- the client's press time counts only while it is close to ours; otherwise use our own clock
	local now = Workspace:GetServerTimeNow()
	local at = type(payload) == "table" and tonumber(payload.t) or now
	if at ~= at or math.abs(now - at) > Config.Bell.LagAllowance then
		at = now
	end
	judge(player, BellSim.quality(at, Config), char)
end

-- Tester: show a result at once, with a middling swing.
function Bell.demo(player: Player, q: number)
	if Ctx.Store.get(player) then
		judge(player, math.clamp(q, 0, 1), player.Character)
	end
end

function Bell.start()
	Ctx.Net.on("bell", onSwing)
	Players.PlayerRemoving:Connect(function(p)
		ready[p] = nil
	end)
end

return Bell
