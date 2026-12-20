--!strict
-- Outfit-for-outfit trading between two players. Two-step: both set offers, both lock,
-- both confirm. Any offer change unlocks both sides. Execution re-validates ownership.

export type Outfit = { uid: string, base: string, mutation: string? }
export type Wardrobe = { outfits: { Outfit }, equipped: string, nextUid: number }
export type Side = { user: number, offer: { string }, locked: boolean, confirmed: boolean }
export type Session = { a: Side, b: Side, done: boolean }

local Trade = {}
Trade.MaxItems = 4
Trade.Untradeable = { trench = true, noir = true } -- starter and paid outfits stay put

function Trade.new(userA: number, userB: number): Session
	return {
		a = { user = userA, offer = {}, locked = false, confirmed = false },
		b = { user = userB, offer = {}, locked = false, confirmed = false },
		done = false,
	}
end

function Trade.side(s: Session, user: number): (Side?, Side?)
	if s.a.user == user then
		return s.a, s.b
	elseif s.b.user == user then
		return s.b, s.a
	end
	return nil, nil
end

local function find(w: Wardrobe, uid: string): (Outfit?, number)
	for i, o in w.outfits do
		if o.uid == uid then
			return o, i
		end
	end
	return nil, 0
end

function Trade.tradeable(w: Wardrobe, uid: string): boolean
	local o = find(w, uid)
	return o ~= nil and not (Trade.Untradeable :: any)[o.base]
end

function Trade.setOffer(s: Session, user: number, uids: { string }, w: Wardrobe): (boolean, string?)
	local me, other = Trade.side(s, user)
	if not me or not other or s.done then
		return false, "session"
	end
	if #uids > Trade.MaxItems then
		return false, "too many"
	end
	local seen: { [string]: boolean } = {}
	for _, uid in uids do
		if seen[uid] or not Trade.tradeable(w, uid) then
			return false, "not tradeable"
		end
		seen[uid] = true
	end
	me.offer = table.clone(uids)
	-- any change resets both locks so nobody gets switched on
	me.locked, me.confirmed, other.locked, other.confirmed = false, false, false, false
	return true, nil
end

function Trade.lock(s: Session, user: number): boolean
	local me = Trade.side(s, user)
	if not me or s.done then
		return false
	end
	me.locked = true
	return true
end

function Trade.confirm(s: Session, user: number): boolean
	local me, other = Trade.side(s, user)
	if not me or not other or not me.locked or not other.locked or s.done then
		return false
	end
	me.confirmed = true
	return true
end

function Trade.ready(s: Session): boolean
	return s.a.confirmed and s.b.confirmed and (#s.a.offer + #s.b.offer) > 0
end

-- Swap. wa/wb are the wardrobes of s.a.user and s.b.user.
function Trade.execute(s: Session, wa: Wardrobe, wb: Wardrobe): (boolean, string?)
	if s.done or not Trade.ready(s) then
		return false, "not ready"
	end
	for _, uid in s.a.offer do
		if not Trade.tradeable(wa, uid) then
			return false, "a changed"
		end
	end
	for _, uid in s.b.offer do
		if not Trade.tradeable(wb, uid) then
			return false, "b changed"
		end
	end
	local function move(from: Wardrobe, to: Wardrobe, uids: { string })
		for _, uid in uids do
			local o, i = find(from, uid)
			if o then
				table.remove(from.outfits, i)
				if from.equipped == uid then
					from.equipped = from.outfits[1].uid
				end
				-- fresh uid on the receiving side keeps uids unique per wardrobe
				table.insert(to.outfits, { uid = "o" .. to.nextUid, base = o.base, mutation = o.mutation })
				to.nextUid += 1
			end
		end
	end
	move(wa, wb, s.a.offer)
	move(wb, wa, s.b.offer)
	s.done = true
	return true, nil
end

return Trade
