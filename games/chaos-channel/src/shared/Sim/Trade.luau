--!strict
-- Two-sided outfit trades. Offers list item uids. Changing either offer clears both confirmations;
-- the swap runs only after both sides confirm, and either validates fully or changes nothing.

export type Item = { uid: number, outfit: string, mutation: string? }
export type Holder = { inventory: { Item }, equipped: number?, nextUid: number }

export type Session = {
	a: string,
	b: string,
	offers: { [string]: { number } },
	confirmed: { [string]: boolean },
	version: number,
}

local MAX_ITEMS = 6

local Trade = {}

Trade.MAX_ITEMS = MAX_ITEMS

function Trade.open(a: string, b: string): Session
	return { a = a, b = b, offers = { [a] = {}, [b] = {} }, confirmed = { [a] = false, [b] = false }, version = 0 }
end

local function owns(h: Holder, uid: number): boolean
	for _, it in h.inventory do
		if it.uid == uid then
			return true
		end
	end
	return false
end

function Trade.validOffer(h: Holder, uids: { number }): (boolean, string?)
	if #uids > MAX_ITEMS then
		return false, "too many items"
	end
	local seen: { [number]: boolean } = {}
	for _, uid in uids do
		if type(uid) ~= "number" or seen[uid] then
			return false, "duplicate item"
		end
		seen[uid] = true
		if not owns(h, uid) then
			return false, "item not owned"
		end
	end
	return true, nil
end

function Trade.setOffer(s: Session, side: string, h: Holder, uids: { number }): (boolean, string?)
	if s.offers[side] == nil then
		return false, "not in this trade"
	end
	local ok, why = Trade.validOffer(h, uids)
	if not ok then
		return false, why
	end
	s.offers[side] = table.clone(uids)
	s.confirmed[s.a] = false
	s.confirmed[s.b] = false
	s.version += 1
	return true, nil
end

function Trade.confirm(s: Session, side: string, seenVersion: number): boolean
	if s.offers[side] == nil or seenVersion ~= s.version then
		return false -- confirming a stale view never counts
	end
	s.confirmed[side] = true
	return s.confirmed[s.a] and s.confirmed[s.b]
end

local function take(h: Holder, uid: number): Item?
	for i, it in h.inventory do
		if it.uid == uid then
			table.remove(h.inventory, i)
			if h.equipped == uid then
				h.equipped = nil
			end
			return it
		end
	end
	return nil
end

-- Atomic swap. New uids are issued on the receiving side so uids stay unique per holder.
function Trade.execute(s: Session, ha: Holder, hb: Holder): (boolean, string?)
	if not (s.confirmed[s.a] and s.confirmed[s.b]) then
		return false, "both sides must confirm"
	end
	local oa, ob = s.offers[s.a], s.offers[s.b]
	if #oa == 0 and #ob == 0 then
		return false, "empty trade"
	end
	local okA, whyA = Trade.validOffer(ha, oa)
	local okB, whyB = Trade.validOffer(hb, ob)
	if not okA then
		return false, whyA
	end
	if not okB then
		return false, whyB
	end
	local fromA, fromB = {}, {}
	for _, uid in oa do
		table.insert(fromA, take(ha, uid))
	end
	for _, uid in ob do
		table.insert(fromB, take(hb, uid))
	end
	for _, it in fromA do
		table.insert(hb.inventory, { uid = hb.nextUid, outfit = it.outfit, mutation = it.mutation })
		hb.nextUid += 1
	end
	for _, it in fromB do
		table.insert(ha.inventory, { uid = ha.nextUid, outfit = it.outfit, mutation = it.mutation })
		ha.nextUid += 1
	end
	return true, nil
end

return Trade
