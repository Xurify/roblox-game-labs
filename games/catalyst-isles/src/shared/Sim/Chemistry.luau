--!strict
-- Elemental Chemistry Engine: deterministic chain resolution over a data-driven reaction matrix.
-- Pure Luau. The reaction data is injected (see ReactionData.luau) so specs and the server share it.
--
-- Rules per application (element E from source S onto target T):
--   1. If T has an aura and (E, aura) has a reaction that has not fired on T in this chain: fire it.
--   2. If (E, T.surface) has a reaction that has not fired on T in this chain: fire it.
--   3. If neither fired and E had no aura reaction at all, E becomes T's aura.
-- Fired reactions may enqueue follow-up applications ("emit") on T or its neighbors.
-- Termination: each (reaction, target) fires at most once per chain and only firing enqueues work.

export type Reaction = {
	id: string,
	name: string,
	family: string,
	incoming: string,
	on: string,
	kind: string,
	power: number,
	radius: number,
	armorBreak: number,
	tier: number,
	color: { number },
	leaveAura: string?,
	keepAura: boolean?,
	setSurface: string?,
	emit: string?,
	emitScope: string?,
	statusSeconds: number?,
	tornadoElement: string?,
}

export type Data = {
	Elements: { string },
	Statuses: { string },
	Surfaces: { string },
	CoreSurfaces: { string },
	Reactions: { Reaction },
}

export type Target = {
	id: string,
	aura: string?,
	auraSource: string?,
	surface: string,
	surfaceSource: string?,
}

export type Application = {
	target: number,
	element: string,
	source: string,
	depth: number?,
}

export type Event = {
	reaction: Reaction,
	target: number,
	depth: number,
	source: string,
	contributors: { string },
	crossPlayer: boolean,
}

export type Result = {
	events: { Event },
	steps: number,
	truncated: boolean,
}

export type Engine = {
	data: Data,
	maxDepth: number,
	maxSteps: number,
	lookupAura: (self: Engine, incoming: string, aura: string) -> Reaction?,
	lookupSurface: (self: Engine, incoming: string, surface: string) -> Reaction?,
	resolve: (
		self: Engine,
		targets: { Target },
		applications: { Application },
		neighbors: ((index: number) -> { number })?
	) -> Result,
	signature: (self: Engine, targets: { Target }, result: Result) -> string,
}

local Chemistry = {}

local function pairKey(a: string, b: string): string
	if a < b then
		return a .. "|" .. b
	end
	return b .. "|" .. a
end

local function isElement(data: Data, name: string): boolean
	return table.find(data.Elements, name) ~= nil
end

local function addContributor(list: { string }, who: string?)
	if who and not table.find(list, who) then
		table.insert(list, who)
	end
end

function Chemistry.new(data: Data, options: { maxDepth: number?, maxSteps: number? }?): Engine
	local opts: { maxDepth: number?, maxSteps: number? } = options or {}
	local pairIndex: { [string]: Reaction } = {}
	local statusIndex: { [string]: Reaction } = {}
	local surfaceIndex: { [string]: Reaction } = {}
	for _, r in data.Reactions do
		local key: string
		local index: { [string]: Reaction }
		if r.family == "pair" then
			key, index = pairKey(r.incoming, r.on), pairIndex
		elseif r.family == "status" then
			key, index = r.incoming .. ">" .. r.on, statusIndex
		else
			key, index = r.incoming .. "@" .. r.on, surfaceIndex
		end
		assert(index[key] == nil, "duplicate reaction cell " .. key)
		index[key] = r
	end

	local engine = {} :: Engine
	engine.data = data
	engine.maxDepth = opts.maxDepth or 6
	engine.maxSteps = opts.maxSteps or 256

	function engine.lookupAura(_self: Engine, incoming: string, aura: string): Reaction?
		if isElement(data, aura) then
			return pairIndex[pairKey(incoming, aura)]
		end
		return statusIndex[incoming .. ">" .. aura]
	end

	function engine.lookupSurface(_self: Engine, incoming: string, surface: string): Reaction?
		return surfaceIndex[incoming .. "@" .. surface]
	end

	function engine.resolve(
		self: Engine,
		targets: { Target },
		applications: { Application },
		neighbors: ((index: number) -> { number })?
	): Result
		local queue: { Application } = {}
		for _, app in applications do
			table.insert(
				queue,
				{ target = app.target, element = app.element, source = app.source, depth = app.depth or 0 }
			)
		end
		local fired: { [string]: boolean } = {}
		local events: { Event } = {}
		local head, steps, truncated = 1, 0, false

		local function emit(r: Reaction, app: Application, depth: number)
			local element = r.emit
			if element == nil or depth >= self.maxDepth then
				return
			end
			if r.emitScope == "Self" then
				table.insert(queue, { target = app.target, element = element, source = app.source, depth = depth + 1 })
			elseif neighbors then
				local around = table.clone(neighbors(app.target))
				table.sort(around)
				for _, n in around do
					if n ~= app.target and targets[n] then
						table.insert(queue, { target = n, element = element, source = app.source, depth = depth + 1 })
					end
				end
			end
		end

		while head <= #queue do
			steps += 1
			if steps > self.maxSteps then
				truncated = true
				break
			end
			local app = queue[head]
			head += 1
			local t = targets[app.target]
			if t == nil then
				continue
			end
			local depth = app.depth or 0
			-- Snapshot the ground: a surface changed by this application's aura reaction reacts on
			-- the next application, not this one (keeps Shatter from also making a Mud Pit).
			local groundBefore = t.surface
			local auraReaction: Reaction? = nil
			local reactedAura, reactedSurface = false, false

			local aura = t.aura
			if aura then
				auraReaction = self:lookupAura(app.element, aura)
			end
			if auraReaction then
				local key = auraReaction.id .. ":" .. app.target
				if not fired[key] then
					fired[key] = true
					reactedAura = true
					local contributors = {}
					addContributor(contributors, t.auraSource)
					addContributor(contributors, app.source)
					table.insert(events, {
						reaction = auraReaction,
						target = app.target,
						depth = depth,
						source = app.source,
						contributors = contributors,
						crossPlayer = #contributors > 1,
					})
					if not auraReaction.keepAura then
						t.aura = auraReaction.leaveAura
						t.auraSource = if auraReaction.leaveAura then app.source else nil
					end
					if auraReaction.setSurface then
						t.surface = auraReaction.setSurface
						t.surfaceSource = app.source
					end
					emit(auraReaction, app, depth)
				end
			end

			local surfaceReaction = self:lookupSurface(app.element, groundBefore)
			if surfaceReaction then
				local key = surfaceReaction.id .. ":" .. app.target
				if not fired[key] then
					fired[key] = true
					reactedSurface = true
					local contributors = {}
					addContributor(contributors, t.surfaceSource)
					addContributor(contributors, app.source)
					table.insert(events, {
						reaction = surfaceReaction,
						target = app.target,
						depth = depth,
						source = app.source,
						contributors = contributors,
						crossPlayer = #contributors > 1,
					})
					if surfaceReaction.setSurface then
						t.surface = surfaceReaction.setSurface
						t.surfaceSource = app.source
					end
					if not reactedAura and auraReaction == nil then
						t.aura = surfaceReaction.leaveAura or app.element
						t.auraSource = app.source
					end
					emit(surfaceReaction, app, depth)
				end
			end

			if not reactedAura and not reactedSurface and auraReaction == nil then
				t.aura = app.element
				t.auraSource = app.source
			end
		end

		return { events = events, steps = steps, truncated = truncated }
	end

	function engine.signature(_self: Engine, targets: { Target }, result: Result): string
		local parts = {}
		for _, e in result.events do
			table.insert(parts, `{e.reaction.id}@{e.target}d{e.depth}[{table.concat(e.contributors, ",")}]`)
		end
		for i, t in targets do
			table.insert(parts, `T{i}={t.aura or "-"}/{t.surface}`)
		end
		table.insert(parts, `s{result.steps}{if result.truncated then "!" else ""}`)
		return table.concat(parts, ";")
	end

	return engine
end

return Chemistry
