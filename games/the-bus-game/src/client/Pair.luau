--!strict
--[[ Pair: what one sees of kids at somebody's paw beyond the one kid on the right: a second kid on the left, a friend at the other
paw, the swing between the two. Decides nothing: the rules are in Sim/Paws, where everybody walks is in Sim/Beside.

  Pair.start(api)          what it needs from Ride, see Api
  Pair.hear[topic](data)   Ride puts these to its own
  Pair.by(fig)             for figure:lead(): asks each frame who has which paw of it, so nobody has to tell the figure twice
  Pair.step()              after the figures: which of my paws and of my friends' paws are full
  Pair.offers(add)         what can be done with a paw that is still free ]]
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Beside = require(ReplicatedStorage.Shared.Sim.Beside)

local Pair = {}
local AWAY = -1 -- by nobody's paw, but not on its seat either (Sim/Leaver, Sim/Bold)
local FAR = 14 -- studs: a friend further away than this is only just being drawn, or on the way out

export type Holder = { foot: Vector3, right: Vector3, look: Vector3, hand: Vector3 }
export type Api = {
	call: (any, string, ...any) -> any,
	kit: any,
	state: () -> any,
	figures: { [number]: any },
	position: (any) -> Vector3,
	woken: (number) -> boolean,
	holder: (number) -> (left: boolean?) -> Holder,
	friend: (number) -> any, -- the drawn animal of a friend
	paws: () -> any, -- my own two, Crew.paws
	fur: (any) -> Color3?, -- of this kid
	me: number,
	item: () -> string?,
}
local A: Api = nil :: any

local asks: { [number]: (left: boolean?) -> Holder } = {}
local function holder(user: number, left: boolean?): Holder
	local ask = asks[user]
	if not ask then
		ask = A.holder(user)
		asks[user] = ask
	end
	return ask(left)
end

function Pair.by(fig: any): () -> any
	return function()
		local user: number? = fig.arms
		if not user or user == AWAY then
			return nil
		end
		local lead = holder(user)
		local other: Holder? = nil
		if fig.friend then
			local o = holder(fig.friend)
			if ((o.foot - lead.foot) * Vector3.new(1, 0, 1)).Magnitude < FAR then
				other = o
			end
		end
		local two = false
		for _, f in A.figures do
			two = two or (f ~= fig and f.arms == user)
		end
		local at: Vector3 =
			Beside.spot(lead.foot, lead.right, lead.look, fig.side or "right", other and other.foot, two)
		-- whose paw is it that has this kid: the one on its side
		fig.leadPaw = Beside.side(lead.right, lead.foot, at, fig.leadPaw)
		if fig.leadPaw == "left" then
			lead = holder(user, true)
		end
		local swung = fig.swung
		local swing = if swung then (os.clock() - swung.at) / swung.long else 1
		if other then
			fig.friendPaw = Beside.side(other.right, other.foot, at, fig.friendPaw)
			if fig.friendPaw == "left" then
				other = holder(fig.friend, true)
			end
		end
		return {
			foot = lead.foot,
			right = lead.right,
			look = lead.look,
			hand = lead.hand,
			at = at,
			mirror = fig.leadPaw == "left", -- whoever leads it stands on its right
			other = other and other.hand,
			swing = if swing < 1 then swing else nil,
		}
	end
end

-- ---------------------------------------------------------------- what the server says
local hear: { [string]: (any) -> () } = {}
Pair.hear = hear
function hear.paw(d)
	local fig = A.figures[d.id]
	if not fig then
		return
	end
	fig.friend, fig.friendPaw = d.by, nil
	if d.by then
		A.kit.sound("kid_lift", A.position(fig))
	end
end
function hear.swing(d)
	local fig = A.figures[d.id]
	if fig and fig.friend then
		fig.swung = { at = os.clock(), long = d.seconds }
		A.call(fig.f, "giggle")
		A.kit.sound("folk_giggle", A.position(fig))
	end
end
-- somebody takes it by the paw. over: a friend leads on, and it does not even stop
function Pair.lifted(fig: any, d: any)
	fig.arms, fig.side = d.by, d.side
	fig.friend, fig.leadPaw, fig.friendPaw = nil, nil, nil
	if not d.over then
		A.call(fig.f, "lead", Pair.by(fig), false)
	end
end
function Pair.free(fig: any)
	fig.arms, fig.friend, fig.side, fig.swung = nil, nil, nil, nil
	A.call(fig.f, "lead", nil)
end
-- somebody who has just come in: it is already by somebody's paw
function Pair.seen(fig: any, s: any)
	if s.arms == AWAY then
		fig.arms = AWAY
		return
	end
	Pair.lifted(fig, { by = s.arms, side = s.side })
	fig.friend = s.friend
end

-- ---------------------------------------------------------------- whose paws are full
type Full = { left: string?, right: string?, who: string }
local full: { [number]: string } = {}
function Pair.step()
	local now: { [number]: Full } = {}
	local furs: { [string]: Color3? } = {}
	local function has(user: number, paw: string?, fig: any)
		local kind = fig.rider.kind
		if user == A.me then
			furs[if paw == "left" then "left" else "right"] = A.fur(fig)
		end
		local h: Full = now[user] or { left = nil, right = nil, who = "" }
		now[user] = h
		h.who ..= tostring(paw) .. tostring(fig.rider.kid) -- two hares have two furs
		if paw == "left" then
			h.left = kind
		else
			h.right = kind
		end
	end
	for _, fig in A.figures do
		if fig.arms and fig.arms ~= AWAY and not fig.alien then
			has(fig.arms, fig.leadPaw, fig)
			if fig.friend then
				has(fig.friend, fig.friendPaw, fig)
			end
		end
	end
	for user, h in now do
		local key = (h.left or "") .. "|" .. (h.right or "") .. "|" .. h.who
		if full[user] ~= key then
			full[user] = key
			if user == A.me then
				local paws: any = A.paws()
				local sides: any = paws and paws.handSides
				if type(sides) == "function" then
					(sides :: any)(h.right, h.left, furs.right, furs.left)
				end
			else
				A.call(
					A.friend(user),
					"holds",
					if h.left and h.right then "both" elseif h.left then "left" else "right"
				)
			end
		end
	end
	for user in full do
		if not now[user] then
			full[user] = nil
			asks[user] = nil
			A.call(A.friend(user), "holds", nil)
		end
	end
end

-- ---------------------------------------------------------------- what I can do now
type Add = (string, any, string, any?) -> ()
function Pair.offers(add: Add, alt: any?)
	local s, item = A.state(), A.item()
	if item == "alien" then
		return
	end
	if item ~= "kid" then
		for id, fig in A.figures do
			-- a kid that a friend leads: its other paw
			local led = fig.arms ~= nil and fig.arms ~= AWAY and fig.arms ~= A.me
			if led and not fig.friend and not fig.alien and not fig.out then
				add("take:" .. id, function()
					return A.position(fig) + Vector3.new(0, 1.6, 0)
				end, "carry", { near = 0.1, range = 7, rim = fig.f.model })
			end
		end
		return
	end
	local mine, n = nil, 0
	for _, fig in A.figures do
		if fig.arms == A.me then
			mine, n = fig, n + 1
		end
	end
	if n ~= 1 or not mine.up or s.phase ~= "stop" then
		return
	end
	-- one paw is still free, and somebody else gets off here, too
	for id, fig in A.figures do
		if fig.up and fig.seat and not fig.arms and not fig.alien and not fig.out then
			local function at(): Vector3
				return A.position(fig) + Vector3.new(0, 1.6, 0)
			end
			if A.woken(id) then
				add("take:" .. id, at, "carry", { rim = fig.f.model, near = 0.4, alt = alt })
			elseif fig.want == "asleep" then
				add("kid:" .. id, at, "wake", { rim = fig.f.model, near = 0.4, alt = alt })
			end
		end
	end
end

function Pair.start(api: Api)
	A = api
end

return Pair
