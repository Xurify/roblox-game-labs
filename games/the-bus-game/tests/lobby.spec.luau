--!nocheck
-- server/Lobby with stand-ins for Roblox and for the trip: who goes where, and what happens when the way out is refused
local fs = require("@lune/fs")
local luau = require("@lune/luau")
local R = require("@lune/roblox")
local task_ = require("@lune/task")
local Depot = require("../src/shared/Sim/Depot")
local Profile = require("../src/shared/Sim/Profile")
local Run = require("../src/shared/Sim/Run")
local Sample = require("./plain").Sample
local Tune = require("../src/shared/Sim/Tune")

local function compile(path, env)
	return luau.load(fs.readFile(path), { debugName = path, environment = env })()
end

-- the real plan, with places of Roblox: the yard turns them
local BusPlan = compile("src/shared/BusPlan.luau", { Vector3 = R.Vector3, Vector2 = R.Vector2, CFrame = R.CFrame })

-- o: { studio?, own?, friends = { "1:2" }, refuse? }
local function server(o)
	local w = { now = 100, told = {}, trip = {}, sent = {}, stored = {}, wish = nil, players = {}, refuse = false }
	local any
	any = setmetatable({}, {
		__index = function()
			return any
		end,
		__call = function()
			return any
		end,
	})
	local failed
	local services = {
		HttpService = {
			GenerateGUID = function()
				return "server " .. #w.sent + 1
			end,
		},
		Players = {
			GetPlayers = function()
				return w.players
			end,
		},
		ReplicatedStorage = { Shared = "shared" },
		RunService = {
			IsStudio = function()
				return o.studio == true
			end,
		},
		TeleportService = {
			TeleportInitFailed = {
				Connect = function(_, fn)
					failed = fn
				end,
			},
			TeleportAsync = function(_, place, list, options)
				if w.refuse then
					error("no way")
				end
				table.insert(w.sent, { place = place, list = list, options = options })
			end,
		},
	}
	local env = {
		game = {
			GameId = 7,
			PlaceId = 70,
			PrivateServerId = if o.own then "x" else "",
			PrivateServerOwnerId = 0,
			GetService = function(_, n)
				return services[n]
			end,
		},
		workspace = {
			GetServerTimeNow = function()
				return w.now
			end,
		},
		Instance = {
			new = function(class)
				return {
					ClassName = class,
					SetTeleportData = function(self, data)
						self.data = data
					end,
					Sit = function(self, human)
						human.SeatPart = self
					end,
					Destroy = function() end,
				}
			end,
		},
		Vector3 = R.Vector3,
		CFrame = R.CFrame,
		task = { spawn = task_.spawn, wait = function() end },
		os = {
			clock = function()
				return w.now
			end,
		},
		warn = function() end,
		Enum = any,
		script = { Parent = setmetatable({}, {
			__index = function(_, k)
				return k
			end,
		}) },
	}
	local plan = compile("src/shared/DepotPlan.luau", {
		require = function(n)
			return if n == "BusPlan" then BusPlan else Tune
		end,
		script = {
			Parent = setmetatable({ Sim = { Tune = "Tune" } }, {
				__index = function(_, k)
					return k
				end,
			}),
		},
		Vector3 = R.Vector3,
		CFrame = R.CFrame,
	})
	w.plan = plan
	local modules = {
		BusPlan = BusPlan,
		DepotPlan = plan,
		Sample = Sample,
		["Sim.Depot"] = Depot,
		["Sim.Profile"] = Profile,
		["Sim.Run"] = Run,
		["Sim.Tune"] = Tune,
		Yard = { build = function() end },
		Save = {
			load = function(id)
				local p = Profile.new()
				p.reached = (o.reached or {})[id] or 1
				return p, true
			end,
			store = function(id, _, last)
				w.stored[id] = last
			end,
			free = function() end,
		},
		Trip = {
			free = function()
				return #w.trip == 0
			end,
			room = function()
				return #w.trip < 4
			end,
			users = function()
				return table.clone(w.trip)
			end,
			has = function(p)
				return table.find(w.trip, p.UserId) ~= nil
			end,
			join = function(p)
				table.insert(w.trip, p.UserId)
			end,
			leave = function(p)
				table.remove(w.trip, table.find(w.trip, p.UserId))
			end,
			wish = function(trip)
				w.wish = trip
				return true
			end,
			act = function() end,
			folder = function() end,
			addBot = function()
				table.insert(w.trip, -100)
			end,
		},
	}
	services.ReplicatedStorage.Shared = setmetatable({
		Sim = setmetatable({}, {
			__index = function(_, k)
				return "Sim." .. k
			end,
		}),
	}, {
		__index = function(_, k)
			return k
		end,
	})
	env.require = function(n)
		return assert(modules[n], "no module " .. tostring(n))
	end
	local Lobby = compile("src/server/Lobby.luau", env)
	Lobby.start(function(player, topic, data)
		table.insert(w.told, { player.UserId, topic, data })
	end)
	w.lobby = Lobby
	function w.comes(id)
		local root = {
			Name = "HumanoidRootPart",
			Size = R.Vector3.one,
			Position = R.Vector3.zero,
			IsA = function()
				return true
			end,
		}
		local human = {
			HipHeight = 2,
			IsA = function()
				return true
			end,
			Died = { Once = function() end },
		}
		local body = {
			FindFirstChild = function()
				return root
			end,
			FindFirstChildOfClass = function()
				return human
			end,
			WaitForChild = function()
				return human
			end,
			PivotTo = function(_, at)
				root.Position = at.Position
			end,
		}
		local p = {
			UserId = id,
			Parent = true,
			PartyId = (o.party or {})[id] or "",
			Character = body,
			root = root,
			human = human,
			LoadCharacterAsync = function() end,
			IsFriendsWithAsync = function(_, other)
				return table.find(o.friends or {}, math.min(id, other) .. ":" .. math.max(id, other)) ~= nil
			end,
			GetJoinData = function()
				return { TeleportData = o.arrives }
			end,
		}
		table.insert(w.players, p)
		Lobby.join(p)
		Lobby.act(p, "ready")
		return p
	end
	function w.goes(p)
		table.remove(w.players, table.find(w.players, p))
		p.Parent = nil
		Lobby.leave(p)
	end
	function w.wait(seconds)
		for _ = 1, seconds * 5 do
			w.now += 0.2
			Lobby.step(0.2)
		end
	end
	function w.into(p, bus, seat)
		p.root.Position = (plan.BUS[bus] * R.CFrame.new(0, 3, -9)).Position
		w.wait(0.4)
		if seat then
			p.root.Position = plan.seat(bus, seat).Position
			Lobby.act(p, "depot", "sit", seat)
		end
	end
	function w.heard(p, topic, key)
		for i = #w.told, 1, -1 do
			local e = w.told[i]
			if e[1] == p.UserId and e[2] == topic and (not key or e[3][key] ~= nil) then
				return e[3]
			end
		end
		return nil
	end
	function w.initFailed(...)
		failed(...)
	end
	return w
end

return function(t)
	t.test("alone on an open server: the first has the bus here, a stranger gets a server of their own", function()
		local w = server({})
		local a = w.comes(1)
		t.eq(table.concat(w.trip, " "), "1", "the first is on the trip at once")
		local b = w.comes(2)
		t.eq(table.concat(w.trip, " "), "1", "a stranger is not")
		t.eq(w.heard(b, "me").guest, true, "the title of the stranger knows it")
		t.ok(w.heard(b, "state"), "and has a bus to show")
		w.lobby.act(b, "alone")
		t.eq(#w.sent, 1, "one press")
		t.eq(w.sent[1].list[1], b)
		t.eq(#w.sent[1].list, 1)
		t.ok(w.sent[1].options.ReservedServerId, "a reserved server")
		t.eq(w.stored[2], true, "their save is free for the other server")
		t.eq(table.concat(w.trip, " "), "1", "and nobody has joined the trip")
		w.goes(a)
	end)

	t.test("a friend or somebody of the same party gets on, also when the trip is under way", function()
		local w = server({ friends = { "1:2" }, party = { [1] = "p", [3] = "p" } })
		w.comes(1)
		w.comes(2)
		w.comes(3)
		w.comes(4)
		t.eq(table.concat(w.trip, " "), "1 2 3", "friend and party, not the stranger")
	end)

	t.test("when nobody plays here any more, the next one who presses Drive has this bus", function()
		local w = server({})
		local a = w.comes(1)
		local b = w.comes(2)
		w.goes(a)
		w.lobby.act(b, "alone")
		t.eq(#w.sent, 0, "no teleport")
		t.eq(table.concat(w.trip, " "), "2")
		t.eq(w.heard(b, "depot", "on").on, false, "the game is told to go in")
	end)

	t.test("a group leaves together for one server, with the stage the one at the wheel has chosen", function()
		local w = server({ reached = { [2] = 6 } })
		local a, b = w.comes(1), w.comes(2)
		for _, p in { a, b } do
			w.lobby.act(p, "depot", "enter")
			t.eq(w.heard(p, "depot", "on").on, true)
		end
		t.eq(#w.trip, 0, "whoever goes into the yard leaves the trip")
		w.into(a, 2, 0)
		w.into(b, 2)
		w.lobby.act(a, "depot", "drive", 6)
		w.wait(0.4)
		t.eq(#w.sent, 1, "one teleport")
		t.eq(#w.sent[1].list, 2, "for both")
		t.eq(w.sent[1].options.data.trip, 6)
	end)

	t.test("refused: everybody is told, still sits together, and the next try works", function()
		local w = server({})
		local a, b = w.comes(1), w.comes(2)
		w.lobby.act(a, "depot", "enter")
		w.lobby.act(b, "depot", "enter")
		w.into(a, 1, 0)
		w.into(b, 1)
		w.refuse = true
		w.lobby.act(a, "depot", "drive", 1)
		w.wait(0.4)
		t.eq(#w.sent, 0)
		t.ok(w.heard(a, "depot", "refused"), "the driver is told")
		t.ok(w.heard(b, "depot", "refused"), "and the other one")
		t.eq(#w.heard(a, "depot", "buses").buses[1].list, 2, "still together")
		t.eq(w.heard(a, "depot", "buses").buses[1].going, false)
		w.refuse = false
		w.lobby.act(a, "depot", "drive", 1)
		w.wait(0.4)
		t.eq(#w.sent, 1, "again")
		t.eq(#w.sent[1].list, 2)
	end)

	t.test("Roblox refuses one of them later: whoever is still here can try again", function()
		local w = server({})
		local a, b = w.comes(1), w.comes(2)
		w.lobby.act(a, "depot", "enter")
		w.lobby.act(b, "depot", "enter")
		w.into(a, 1, 0)
		w.into(b, 1)
		w.lobby.act(a, "depot", "drive", 1)
		w.wait(0.4)
		w.goes(b)
		w.initFailed(a, "Unauthorized", "no", 70, w.sent[1].options)
		w.wait(0.4)
		t.ok(w.heard(a, "depot", "refused"), "told")
		t.eq(#w.heard(a, "depot", "buses").buses[1].list, 1)
		w.lobby.act(a, "depot", "drive", 1)
		w.wait(0.4)
		t.eq(#w.sent, 2, "the second try")
	end)

	t.test("in Studio there is no teleport: the group starts on this server", function()
		local w = server({ studio = true })
		local a, b = w.comes(1), w.comes(-2)
		w.lobby.act(a, "depot", "enter")
		w.lobby.act(b, "depot", "enter")
		w.into(a, 1, 0)
		w.into(b, 1)
		w.lobby.act(a, "depot", "drive", 1)
		w.wait(0.4)
		t.eq(#w.sent, 0, "no teleport")
		t.eq(#w.trip, 2, "both on the trip")
		t.eq(w.wish, 1)
		t.eq(w.heard(b, "depot", "on").on, false)
	end)

	t.test("on a server of its own the group is on the trip at once, with the chosen stage", function()
		local w = server({ own = true, arrives = { depot = 1, trip = 11 } })
		w.comes(1)
		w.comes(2)
		t.eq(table.concat(w.trip, " "), "1 2", "strangers to each other, but one group")
		t.eq(w.wish, 11)
	end)
end
