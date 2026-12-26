--!strict
--[[ Offers: what the paws can do with the kids' own things and the shelves. Ride calls it while it makes the list of prompts and
gives its own `add` (job, at, icon, options). Nothing here says whose a thing is: that is written on it.
  Offers.add(add, o)           o = { state, me, item, within, trip, stand, view }
  Offers.leading(add, o)       with a kid by the paw: its own thing
  Offers.asks(state, id) -> boolean      this one waits for something, so E beside it means "Give back"
  Offers.parked(state, id) -> boolean    this extinguisher is not at its hook
  Offers.taken(state, used)              seats on which something lies, whatever it is: Trip.lies on the server
  Offers.mess(add, o)                    what lies about, and mop, broom and cloth ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local BusPlan = require(ReplicatedStorage.Shared.BusPlan)
local Mess = require(ReplicatedStorage.Shared.Sim.Mess)
local Tune = require(ReplicatedStorage.Shared.Sim.Tune)

local Offers = {}
local v3 = Vector3.new
local PROMPT = Tune.SHELF.PROMPT
type Add = (job: string, at: any, icon: string, o: any?) -> ()

local function rider(state: any, id: number?): any
	for _, r in state.riders do
		if r.rider.id == id then
			return r
		end
	end
	return nil
end
function Offers.taken(state: any, used: { [number]: boolean })
	for _, th in if state.shelf then state.shelf.list else {} do
		if th.where == "seat" then
			used[th.n] = true
		end
	end
	for _, m in state.mess or {} do
		if m.seat then
			used[m.seat] = true
		end
	end
	for _, n in if state.rack then state.rack.damp else {} do
		used[n] = true
	end
	-- the drawing case, when whoever drew with it has left it there
	local case = state.draw and state.draw.case
	if case and case.at == "seat" then
		local sits = false
		for _, r in state.riders or {} do
			sits = sits or r.seat == case.seat and r.rider.id == case.owner
		end
		if not sits then
			used[case.seat] = true
		end
	end
end
-- the right tool is offered as long as there is something for it
local WIPE: { [string]: { any } } = {
	mop = { "mop", "mop_take", v3(0, 0, -0.45) },
	broom = { "sweep", "broom_take", v3(0, 0, 0.45) },
	rag = { "wipe_seat", "rag_take", Vector3.zero },
}
function Offers.mess(add: Add, o: any)
	local needs: { [string]: boolean } = {}
	for _, m in o.state.mess do
		local tool = Mess.TOOL[m.what or "water"]
		needs[tool] = true
		if not o.item or Mess.TOOLS[o.item] then
			local at = if m.seat then BusPlan.SEATS[m.seat].at.Position + v3(0, 0.3, 0) else v3(m.at.X, 0.3, m.at.Z)
			add("mess:" .. m.id, at, WIPE[tool][1], { near = 0.05 })
		end
	end
	for tool, w in WIPE do
		if o.item == tool or needs[tool] then
			local at = (if tool == "rag" then BusPlan.CLOTH else BusPlan.BROOM).Position + w[3]
			add(tool, at, if o.item == tool then "put_back" else w[2])
		end
	end
end
-- the extinguisher is not at its hook: somebody has put it up, or it has fallen down
function Offers.parked(state: any, id: number): boolean
	for _, th in if state.shelf then state.shelf.list else {} do
		if th.ext == id then
			return true
		end
	end
	return false
end
function Offers.asks(state: any, id: number): boolean
	local r = rider(state, id)
	if r and r.want == "mine" then
		return true
	end
	for _, th in if state.shelf then state.shelf.list else {} do
		local away = th.where == "shelf" or th.where == "floor" or th.where == "paw"
		if th.owner == id and away and r and (r.up or not th.big or th.kept) then
			return true
		end
	end
	return false
end

-- where the paw goes: the middle of the thing
local function spot(state: any, th: any): Vector3?
	if th.where == "shelf" then
		return BusPlan.SHELVES[th.n] + v3(0, PROMPT.HIGH, 0)
	elseif th.where == "seat" then
		return BusPlan.SEATS[th.n].at.Position + v3(0, 0.9, 0)
	elseif th.where == "floor" then
		return th.at + v3(0, 0.5, 0)
	elseif th.where == "lap" then
		local r = rider(state, th.n)
		return if r and not r.up and not r.arms then BusPlan.SEATS[r.seat].at * v3(0, 0.5, -1.2) else nil
	end
	return nil
end
function Offers.leading(add: Add, o: any)
	for _, r in o.state.riders do
		if r.arms ~= o.me or not r.up then
			continue
		end
		for _, th in if o.state.shelf then o.state.shelf.list else {} do
			local at = spot(o.state, th)
			if at and not th.tool and th.home == r.rider.home and (th.where == "shelf" or th.where == "floor") then
				add("pick:" .. th.id, at, "own_take", { range = 9, near = 0.1, rim = o.view:model(th) })
			end
		end
	end
end
function Offers.add(add: Add, o: any)
	local state, item = o.state, o.item
	if not state.shelf or not o.within or state.phase == "workshop" then
		return
	end
	local full: { [number]: boolean } = {}
	for _, th in state.shelf.list do
		if th.where == "shelf" then
			full[th.n] = true
		end
		local at = spot(state, th)
		if at and not item then
			-- the window right below comes first when somebody looks at it, and the kid before what lies on its lap
			local near = if th.where == "shelf" then PROMPT.NEAR elseif th.where == "lap" then -0.1 else 0.08
			add("pick:" .. th.id, at, "own_take", { range = PROMPT.RANGE, near = near, rim = o.view:model(th) })
		end
	end
	local tool = (item == "blanket" or item == "extinguisher") and o.trip >= Tune.SHELF.PARK_FROM
	if string.sub(item or "", 1, 4) ~= "own_" and not tool then
		return
	end
	for n, place in BusPlan.SHELVES do
		if full[n] then
			continue
		end
		local at = place + v3(0, PROMPT.HIGH, 0)
		if item == "extinguisher" then
			-- only for whoever looks up at it: the foam must come at once everywhere else
			add("shelf:" .. n, function(): Vector3?
				return if workspace.CurrentCamera.CFrame.LookVector.Y > 0.3 then at else nil
			end, "shelf_put", { range = PROMPT.RANGE, near = PROMPT.NEAR })
		else
			add("shelf:" .. n, at, "shelf_put", { range = PROMPT.RANGE, near = PROMPT.NEAR })
		end
	end
end

return Offers
