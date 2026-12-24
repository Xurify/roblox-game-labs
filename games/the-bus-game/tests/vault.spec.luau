-- Saving fails, the server closes, somebody leaves too early: nothing they earned is lost.
local Profile = require("../src/shared/Sim/Profile")
local Vault = require("../src/shared/Sim/Vault")

-- a clock of its own: waiting costs no time, so an outage of ten minutes is tested at once
local function world()
	local w = { now = 0, off = false, kept = {}, told = {}, sleepers = {}, warned = 0 }
	local function wake(co)
		local ok, seconds = coroutine.resume(co)
		if not ok then
			error(seconds)
		end
		if coroutine.status(co) ~= "dead" then
			table.insert(w.sleepers, { co = co, at = w.now + seconds })
		end
	end
	function w.go(f)
		wake(coroutine.create(f))
	end
	function w.run(seconds)
		local till = w.now + seconds
		while true do
			local best
			for i, s in w.sleepers do
				if s.at <= till and (not best or s.at < w.sleepers[best].at) then
					best = i
				end
			end
			if not best then
				break
			end
			local s = table.remove(w.sleepers, best)
			w.now = math.max(w.now, s.at)
			wake(s.co)
		end
		w.now = till
	end
	local function copy(x)
		if type(x) ~= "table" then
			return x
		end
		local c = {}
		for k, v in x do
			c[k] = copy(v)
		end
		return c
	end
	local store = {
		UpdateAsync = function(_, key, change)
			coroutine.yield(0.1)
			if w.off then
				error("off")
			end
			local new = change(copy(w.kept[key]))
			if new then
				w.kept[key] = copy(new)
			end
			if w.deaf then
				error("arrived, but the answer did not")
			end
			return new
		end,
	}
	function w.server(name)
		return Vault.new({
			open = function()
				return store
			end,
			me = name,
			clock = function()
				return w.now
			end,
			wait = function(s)
				coroutine.yield(s)
			end,
			spawn = w.go,
			copy = copy,
			merge = Profile.merge,
			told = function(id, ok)
				table.insert(w.told, id .. (if ok then "ok" else "bad"))
			end,
			warn = function()
				w.warned += 1
			end,
		})
	end
	return w
end
local function load(w, v, id)
	local r
	w.go(function()
		local data, ok = v:load(id)
		r = { data = Profile.read(data), ok = ok }
	end)
	w.run(60)
	return r
end
local function rich(coins)
	local d = Profile.new()
	d.coins = coins
	return d
end

return function(t)
	t.test("the store is off for ten minutes: the player hears it once, and the newest is written after it", function()
		local w = world()
		local v = w.server("A")
		t.ok(load(w, v, 1).ok)
		w.off = true
		for coins = 1, 20 do
			v:store(1, rich(coins))
			w.run(30)
		end
		t.eq(table.concat(w.told, " "), "1bad")
		w.off = false
		w.run(40)
		t.eq(table.concat(w.told, " "), "1bad 1ok")
		t.eq(w.kept.p1.data.coins, 20)
		t.eq(w.kept.p1.owner, "A")
	end)
	t.test("one try that fails is nobody's business", function()
		local w = world()
		local v = w.server("A")
		load(w, v, 1)
		w.off = true
		v:store(1, rich(5))
		w.run(1)
		w.off = false
		w.run(5)
		t.eq(#w.told, 0)
		t.eq(w.kept.p1.data.coins, 5)
	end)
	t.test("somebody leaves while the store is off and comes back: they find what they had", function()
		local w = world()
		local v = w.server("A")
		load(w, v, 1)
		w.off = true
		v:store(1, rich(70), true)
		w.run(10)
		local back = load(w, v, 1)
		t.ok(back.ok)
		t.eq(back.data.coins, 70)
		w.off = false
		v:store(1, rich(80))
		w.run(60)
		t.eq(w.kept.p1.data.coins, 80)
		t.eq(w.kept.p1.owner, "A", "still ours, although the leaving was queued")
	end)
	t.test("the save cannot be read: they play, and both are put together when it can", function()
		local w = world()
		w.kept.p1 = { data = rich(100) }
		w.kept.p1.data.home = { kid_01 = 2 }
		local v = w.server("A")
		w.off = true
		local first = load(w, v, 1)
		t.ok(not first.ok)
		t.eq(first.data.coins, 0)
		local mine = first.data
		v:again(1, function()
			return true
		end, function(saved)
			mine = Profile.merge(saved, mine)
			v:store(1, mine)
		end)
		Profile.earn(mine, 30, { "kid_01" })
		w.run(120)
		t.eq(w.told[1], "1bad")
		w.off = false
		w.run(60)
		t.eq(w.told[2], "1ok")
		t.eq(w.kept.p1.data.coins, 130)
		t.eq(w.kept.p1.data.home.kid_01, 3)
	end)
	t.test("they leave before it could be read: what they earned is added once, also when an answer is lost", function()
		local w = world()
		w.kept.p1 = { data = rich(100) }
		local v = w.server("A")
		w.off = true
		t.ok(not load(w, v, 1).ok)
		v:owe(1, rich(30))
		w.run(100)
		t.eq(w.kept.p1.data.coins, 100)
		w.off, w.deaf = false, true
		w.run(40)
		w.deaf = false
		w.run(60)
		t.eq(w.kept.p1.data.coins, 130)
		t.eq(w.kept.p1.owner, nil)
	end)
	t.test("it is not added while another server plays with that save", function()
		local w = world()
		w.kept.p1 = { owner = "B", data = rich(100) }
		local a, b = w.server("A"), w.server("B")
		a:owe(1, rich(30))
		w.run(60)
		t.eq(w.kept.p1.data.coins, 100)
		b:store(1, rich(150), true)
		w.run(60)
		t.eq(w.kept.p1.data.coins, 180)
	end)
	t.test("the server closes: it waits for the store, but not for ever", function()
		local w = world()
		local v = w.server("A")
		load(w, v, 1)
		w.off = true
		v:store(1, rich(9), true)
		w.run(50) -- by now the pauses are long
		local all
		w.go(function()
			all = v:flush(20)
		end)
		w.run(5)
		w.off = false
		w.run(5)
		t.ok(all, "written within seconds after the store is back")
		t.eq(w.kept.p1.data.coins, 9)
	end)
end
