--!strict
-- Shared server registry: config, sims, live records and cross-module hooks.
-- Modules require Ctx instead of each other when a call would point "upward" (no cycles).
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage:WaitForChild("Shared", 10) :: Folder
local Sim = Shared:WaitForChild("Sim", 10) :: Folder

export type Press = { at: number, consumed: boolean }

export type Brain = {
	nextThink: number,
	pressAt: number?,
	pressFor: string?,
	dashAt: number?,
	dashDir: Vector3?,
	lastFakeAt: number,
	wander: Vector3?,
}

export type Stats = {
	kos: number,
	catches: number,
	perfects: number,
	specialKos: number,
	hits: number,
	rally: number,
	empty: boolean,
}

export type Fighter = {
	id: string,
	name: string,
	player: Player?,
	isBot: boolean,
	model: Model,
	root: BasePart,
	humanoid: Humanoid,
	hand: BasePart,
	team: string,
	hp: number,
	ko: boolean,
	koUntil: number,
	shieldUntil: number,
	holding: Ball?,
	carrying: Fighter?,
	carriedBy: Fighter?,
	curled: boolean,
	curlUntil: number,
	lastCurl: number,
	lastDash: number,
	iframesUntil: number,
	lastThrow: number,
	lastFake: number,
	holdSince: number,
	press: Press?,
	cagedUntil: number,
	charged: boolean,
	heated: boolean, -- perfect catch: the next throw knocks out in one hit
	stats: Stats,
	skill: string,
	rookie: boolean,
	perk: string,
	inMatch: boolean,
	brain: Brain,
	lastHitBy: Fighter?,
	look: any,
	color: Color3,
	userId: number,
}

export type Flight = {
	plan: any,
	startAt: number,
	speed: number,
	thrower: Fighter,
	target: Fighter?,
	style: string,
	kind: string, -- "throw" | "pass" | "return" | "cannon"
	soft: boolean,
	endVel: Vector3,
	pending: { victim: Fighter, impactAt: number, deadline: number, pos: Vector3 }?,
	rider: Fighter?,
	ignore: { [string]: boolean },
	charge: number,
	heated: boolean?,
	lesson: boolean?,
}

export type Ball = {
	id: string,
	kind: string,
	mutation: string?,
	part: BasePart,
	state: string, -- "loose" | "held" | "flight"
	holder: Fighter?,
	flight: Flight?,
	fuseAt: number?,
	bornAt: number,
	lastThrower: Fighter?,
	weld: WeldConstraint?,
	claimed: boolean,
	rally: number, -- quick returns in a row
	caughtAt: number?, -- set while a caught ball is in the hands
}

export type ArenaInfo = {
	id: string,
	name: string,
	center: Vector3,
	halfWidth: number,
	halfDepth: number,
	floorY: number,
	killY: number,
	pads: { Vector3 },
	spawnsA: { Vector3 },
	spawnsB: { Vector3 },
	spawnsF: { Vector3 },
	gap: number, -- half-width of a central void (Skyway), 0 when the floor is solid
}

local Ctx = {
	Config = require(Shared:WaitForChild("Config", 10) :: ModuleScript) :: any,
	Sim = {
		Catch = require(Sim:WaitForChild("Catch", 10) :: ModuleScript) :: any,
		Trajectory = require(Sim:WaitForChild("Trajectory", 10) :: ModuleScript) :: any,
		BotBrain = require(Sim:WaitForChild("BotBrain", 10) :: ModuleScript) :: any,
		Feud = require(Sim:WaitForChild("Feud", 10) :: ModuleScript) :: any,
		Round = require(Sim:WaitForChild("Round", 10) :: ModuleScript) :: any,
		Economy = require(Sim:WaitForChild("Economy", 10) :: ModuleScript) :: any,
		Profile = require(Sim:WaitForChild("Profile", 10) :: ModuleScript) :: any,
		Progression = require(Sim:WaitForChild("Progression", 10) :: ModuleScript) :: any,
		Trade = require(Sim:WaitForChild("Trade", 10) :: ModuleScript) :: any,
		Crew = require(Sim:WaitForChild("Crew", 10) :: ModuleScript) :: any,
		Rng = require(Sim:WaitForChild("Rng", 10) :: ModuleScript) :: any,
	},
	fighters = {} :: { [string]: Fighter },
	balls = {} :: { [string]: Ball },
	-- set by Match: the arena in play, or nil between rounds
	arena = nil :: ArenaInfo?,
	frozen = false, -- the walk-out before a round: nobody moves the ball yet
	-- hooks filled in by higher-level modules
	hooks = {} :: {
		prompt: ((Player, string) -> ())?,
		dropHeld: ((Fighter) -> ())?,
		onKo: ((Fighter, Fighter?, string, number?) -> ())?,
		spawnPoint: ((Fighter) -> Vector3)?,
		respawned: ((Fighter) -> ())?,
		incoming: ((Fighter, Ball?, number, boolean, Fighter) -> ())?,
		claimMutation: ((Player, string, string) -> ())?,
		eventChanged: ((string?) -> ())?,
		metaChanged: ((Player?) -> ())?,
		dayChanged: (() -> ())?,
		isTeamPassive: ((string) -> boolean)?,
	},
	random = Random.new(),
}

function Ctx.rand(): number
	return Ctx.random:NextNumber()
end

-- Server clock for netcode and flights: epoch seconds shared with clients.
function Ctx.now(): number
	return workspace:GetServerTimeNow()
end

function Ctx.color(rgb: { number }): Color3
	return Color3.fromRGB(rgb[1], rgb[2], rgb[3])
end

function Ctx.v3(v: Vector3): { x: number, y: number, z: number }
	return { x = v.X, y = v.Y, z = v.Z }
end

function Ctx.vec(t: { x: number, y: number, z: number }): Vector3
	return Vector3.new(t.x, t.y, t.z)
end

-- Are a and b on opposite sides? In Scramble every fighter is its own team.
function Ctx.enemies(a: Fighter, b: Fighter): boolean
	return a ~= b and a.team ~= b.team
end

function Ctx.folder(name: string): Folder
	local f = workspace:FindFirstChild(name)
	if f and f:IsA("Folder") then
		return f
	end
	local made = Instance.new("Folder")
	made.Name = name
	made.Parent = workspace
	return made
end

return Ctx
