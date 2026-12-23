--!strict
-- Small things in rooms nobody makes you enter. One odd line each. Written for this game.
local Finds = {}

Finds.list = {
	{ id = "thimble", say = "A thimble. Somebody has papered the inside." },
	{ id = "tooth", say = "A milk tooth, carved from pine. There is a knot in it." },
	{ id = "button", say = "The top button of your coat. You are still wearing all of them." },
	{ id = "matchbox", say = "A matchbox. There is a bed in it, and the bed is warm." },
	{ id = "photograph", say = "A photograph of this room. You are not in it yet." },
	{ id = "spoon", say = "A spoon. Your reflection blinks first." },
	{ id = "marble", say = "A marble. It rolls back to you, uphill." },
	{ id = "bell", say = "A small bell. It has just stopped ringing." },
	{ id = "shoe", say = "One doll's shoe. Your size." },
	{ id = "ticket", say = "A train ticket, one way. The return half is in your handwriting." },
	{ id = "letter", say = "A letter to you. It only says: stand still, and they will take you for furniture." },
	{ id = "pencil", say = "A pencil. Someone has marked your height on the door frame. All of your heights." },
	{ id = "egg", say = "A china egg. Something inside knocks, politely." },
	{ id = "comb", say = "A comb with three hairs in it. They are thread." },
	{ id = "spool", say = "A spool of thread. The other end goes under the door." },
	{ id = "domino", say = "A domino. The next one falls over somewhere upstairs." },
	{ id = "glove", say = "A left glove. It holds on a little." },
	{ id = "moth", say = "A moth on a pin. The card says: visitor." },
	{ id = "candle", say = "A candle end. The wax ran upwards." },
	{ id = "watch", say = "A pocket watch, one minute slow. It is not broken." },
	{ id = "peg", say = "A clothes peg with a painted face. You know who it is meant to be." },
	{ id = "glue", say = "A pot of glue, still wet. So is the chair beside it." },
	{ id = "bulb", say = "A lamp the size of a pea. It goes out when you think about it." },
	{ id = "scrap", say = "A scrap of wallpaper. The pattern is the way you walked." },
}

-- Picks things you have not seen yet first. have: ids already found. next: random 0..1
function Finds.choose(count: number, have: { [string]: boolean }, next: () -> number): { number }
	local fresh, old = {}, {}
	for i, f in Finds.list do
		table.insert(if have[f.id] then old else fresh, i)
	end
	local out = {}
	for _ = 1, count do
		local from = if #fresh > 0 then fresh else old
		if #from == 0 then
			break
		end
		table.insert(out, table.remove(from, 1 + math.floor(next() * #from)) :: number)
	end
	return out
end

return Finds
