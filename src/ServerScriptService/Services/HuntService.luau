--!strict
-- The Hunt round (GDD §4.2; Kai, 2026-12-12: the main game). Each round one player is picked as the monster (the
-- scary monkey) and has 2 minutes to catch every other monkey. Rules live in Core/HuntRound (Lune-tested); this
-- service does the Roblox side: building the arena (The Depot, Greenhouse Labs or Rooftops in rotation), spawning, the monster's cage and body, catches, sonar, lunges
-- and the HuntState broadcast.
local Debris = game:GetService("Debris")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Hunt = require(Shared.Config.Hunt)
local Depot = require(Shared.Config.Maps.Depot)
local HuntRound = require(Shared.Core.HuntRound)
local Sonar = require(Shared.Core.Sonar)
local MapConfigSchema = require(Shared.Core.MapConfigSchema)
local RoundSetup = require(Shared.Core.RoundSetup)
local TokenBucket = require(Shared.Core.TokenBucket)
local Remotes = require(Shared.Net.Remotes)
local CharacterService = require(script.Parent.CharacterService)
local DepotBuilder = require(script.Parent.DepotBuilder)
local ArenaBuilder = require(script.Parent.ArenaBuilder)
local Arenas = require(Shared.Config.Arenas)
local ArenaSchema = require(Shared.Core.ArenaSchema)
local NoiseService = require(script.Parent.NoiseService)
local ListenerModel = require(ReplicatedStorage.Shared.Rig.ListenerModel)
local CatchEffects = require(script.Parent.CatchEffects)
local HuntBots = require(script.Parent.HuntBots)
local MonkeyAbilities = require(Shared.Config.MonkeyAbilities)
local PlayerDataService = require(script.Parent.PlayerDataService)
local Rewards = require(Shared.Core.Rewards)
local MonsterGear = require(Shared.Config.MonsterGear)
local MonsterAttacks = require(Shared.Core.MonsterAttacks)
local Progression = require(Shared.Core.Progression)

local HuntService = {}

local ORIGIN = Vector3.new(300, 0, 0)
local TICK = 0.25
local SAMPLE = 0.1
local STUFFING = Color3.fromRGB(250, 244, 226)
local ICHOR = Color3.fromRGB(16, 14, 18)

local round = HuntRound.new(Hunt)
local sonar = Sonar.new()
local function roll(): number
	return math.random()
end
local function between(a: number, b: number): number
	return a + math.random() * (b - a)
end

local map: Model? = nil
local cage: Model? = nil
local body: ListenerModel.Rig? = nil
local bodyConn: RBXScriptConnection? = nil
local lungeAt = -math.huge -- when the current lunge was confirmed (server clock)
local lungeLimit = TokenBucket.new(2)
-- Kai, 2026-12-20: "the monster should be able to kill only by grabbing them". A catch needs a grab press
-- (MonsterGrab) in the last GRAB_WINDOW seconds, with the monkey in front of the monster.
local GRAB_WINDOW = 0.35
local grabLimit = TokenBucket.new(6)
local grabUntil = 0

-- who played this round, for rewards: role, catches (monster), when they were caught (survivors)
type Entry = { role: string, catches: number, caughtAt: number? }
local entries: { [number]: Entry } = {}
local arenaIds: { string } = { "depot" } -- plus every valid arena in Config/Arenas (checked in init)
local lastArena: string? = nil
local monsterHome = ORIGIN + Depot.salvage.monsterSpawn -- this round's cage spot
local decoyLimit = TokenBucket.new(1)
local lastDecoy: { [number]: number } = {}
local huntStartedAt = 0 -- 0 until the cage opens this round
local currentMonster: number? = nil -- this round's monster, kept through the results screen
local lastPos: { [number]: Vector3 } = {} -- sonar movement samples
local trail: { pos: Vector3, at: number }? = nil -- the monster's last believable position (anti-teleport catches)
-- the monster's attacks and gear this round (Config/MonsterGear); slowed monkeys; snares on the floor
local attacks: MonsterAttacks.State = MonsterAttacks.new(1, nil)
local catchStyle = "burst" -- how this round's monster takes monkeys out (its weapon)
local slowUntil: { [Player]: number } = {}
local snares: { { part: BasePart, until_: number } } = {}
-- monkeys' bought abilities (Config/MonkeyAbilities)
local AB = MonkeyAbilities.tuning
local abilityLimit = TokenBucket.new(2)
local abilityAt: { [number]: number } = {} -- last use
local luckyUsed: { [number]: boolean } = {}
local hiddenUntil: { [number]: number } = {} -- off the sonar (Smoke Bomb)
local immuneUntil: { [number]: number } = {} -- just wriggled free (Lucky Banana)
local peels: { { part: BasePart, until_: number } } = {}
local camo: { [Player]: { parts: { [BasePart]: number }, until_: number } } = {}
local ROAR_SECONDS = 3

-- change a player's speed for a while (roar, snare, Monkey Dash...)
local function slow(p: Player, scale: number, seconds: number)
	p:SetAttribute("MoveScale", scale)
	slowUntil[p] = math.max(slowUntil[p] or 0, os.clock() + seconds)
end
local SNARE_LIFE = 30
local MAX_SNARES = 2
local MAX_MOVE_SPEED = 60 -- studs/s: faster than anything legit (lunge 41, fling cap 45) plus lag slack

-- True while this player is the monster or a free monkey in the current round.
function HuntService.isPlaying(userId: number): boolean
	return (round.phase == "HeadStart" or round.phase == "Hunt")
		and (userId == round.monster or round.alive[userId] == true)
end

local function payOut(now: number)
	local monsterWon = round.lastWinner == "Monster"
	for id, e in entries do
		local p = Players:GetPlayerByUserId(id)
		if p then
			local isMonster = e.role == "Monster"
			-- no win if the hunt never started or the other side left: stops farming wins with a second account
			local fairEnd = huntStartedAt > 0 and (round.lastReason == "caught" or round.lastReason == "timer")
			local won = fairEnd and (if isMonster then monsterWon else (not monsterWon and e.caughtAt == nil))
			local survived = if isMonster or huntStartedAt <= 0
				then 0
				else math.clamp((e.caughtAt or now) - huntStartedAt, 0, Hunt.huntSeconds)
			local bananas = Rewards.forRound({ role = e.role, won = won, catches = e.catches, survivedSeconds = survived })
			PlayerDataService.reward(p, bananas, if won then " (you won!)" else "", function(d)
				d.rounds += 1
				d.catches += e.catches
				if won then
					d.wins += 1
					if isMonster then
						d.monsterWins += 1
					end
				end
			end)
		end
	end
	entries = {}
end

local function playerById(id: number?): Player?
	return if id then Players:GetPlayerByUserId(id) else nil
end

-- only players who picked Hunt on the title screen take part
local function ids(): { number }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") == "Hunt" then
			table.insert(out, p.UserId)
		end
	end
	return out
end

local function rootOf(p: Player?): BasePart?
	local c = p and p.Character
	return c and c.PrimaryPart
end

-- A caught monkey bursts into a short puff of stuffing (gore option A: nothing lingers).
local function puff(at: Vector3)
	local folder = workspace:FindFirstChild("Monsters") or workspace
	for i = 1, 16 do
		local bit = Instance.new("Part")
		bit.Shape = Enum.PartType.Ball
		local d = 0.3 + math.random() * 0.4
		bit.Size = Vector3.new(d, d, d)
		bit.Color = if i <= 3 then ICHOR else STUFFING
		bit.Material = Enum.Material.SmoothPlastic
		bit.CanQuery = false
		bit.CanTouch = false
		bit.CFrame = CFrame.new(at)
		bit.AssemblyLinearVelocity = Vector3.new(between(-14, 14), between(10, 24), between(-14, 14))
		bit.Parent = folder
		Debris:AddItem(bit, if i <= 3 then 0.6 else 1.2)
	end
end

-- The monster plays with the normal monkey body (its client owns the physics), hidden, wearing the Listener model
-- as its visible body. The model is posed here every frame to follow it.
local function hideMonkey(character: Model)
	character:SetAttribute("HuntMonster", true)
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") or d:IsA("Decal") then
			local dAny: any = d
			dAny.Transparency = 1
		elseif d:IsA("Fire") or d:IsA("Sparkles") or d:IsA("Smoke") or d:IsA("Light") then
			local dAny: any = d
			dAny.Enabled = false -- skin effects would give the hidden monkey body away
		end
	end
end

local function dropBody()
	if bodyConn then
		bodyConn:Disconnect()
		bodyConn = nil
	end
	if body then
		body.model:Destroy()
		body = nil
	end
end

local function makeBody(monster: Player)
	dropBody()
	local root = rootOf(monster)
	local start = if root then root.Position else monsterHome
	local d = PlayerDataService.get(monster)
	local skin = MonsterGear.byId[d and d.equipped.mskin or MonsterGear.defaultSkin]
	local rig = ListenerModel.build(start, {
		hide = skin and skin.hide,
		bone = skin and skin.bone,
		glow = skin and skin.glow,
		weapon = d and d.equipped.mweapon,
	})
	rig.model.Name = "Monster_" .. monster.Name
	rig.model:SetAttribute("UserId", monster.UserId)
	body = rig
	local facing = Vector3.new(0, 0, -1)
	bodyConn = RunService.Heartbeat:Connect(function()
		local r = rootOf(monster)
		if not r then
			return
		end
		local v = r.AssemblyLinearVelocity
		local flat = Vector3.new(v.X, 0, v.Z)
		if flat.Magnitude > 1 then
			facing = flat.Unit
		else
			local look = r.CFrame.LookVector
			if Vector3.new(look.X, 0, look.Z).Magnitude > 0.1 then
				facing = Vector3.new(look.X, 0, look.Z).Unit
			end
		end
		local now = os.clock()
		local state = if now - lungeAt < Hunt.lungeWindup
			then "Recover" -- crouched wind-up: everyone sees the pounce coming
			elseif flat.Magnitude > 16 then "Chase"
			elseif flat.Magnitude > 1 then "Patrol"
			else "Investigate"
		local floor = r.Position - Vector3.new(0, r.Size.Y / 2, 0)
		ListenerModel.pose(rig, floor, facing, nil, state, now)
	end)
end

local function buildCage(at: Vector3)
	local m = Instance.new("Model")
	m.Name = "MonsterCage"
	local function bar(size: Vector3, cf: CFrame, solid: boolean)
		local p = Instance.new("Part")
		p.Anchored = true
		p.Size = size
		p.CFrame = cf
		p.Color = Color3.fromRGB(70, 70, 80)
		p.Material = Enum.Material.Metal
		p.Transparency = if solid then 0 else 1 -- invisible walls between the visible bars still block
		p.Parent = m
	end
	local o = CFrame.new(at)
	local w, h = 10, 9
	-- walls (invisible but solid) and a roof
	bar(Vector3.new(w, h, 1), o * CFrame.new(0, h / 2, -w / 2), false)
	bar(Vector3.new(w, h, 1), o * CFrame.new(0, h / 2, w / 2), false)
	bar(Vector3.new(1, h, w), o * CFrame.new(-w / 2, h / 2, 0), false)
	bar(Vector3.new(1, h, w), o * CFrame.new(w / 2, h / 2, 0), false)
	bar(Vector3.new(w + 1, 1, w + 1), o * CFrame.new(0, h, 0), true)
	-- visible bars
	for i = -2, 2 do
		local x = i * (w / 4)
		for _, z in { -w / 2, w / 2 } do
			bar(Vector3.new(0.4, h, 0.4), o * CFrame.new(x, h / 2, z), true)
			bar(Vector3.new(0.4, h, 0.4), o * CFrame.new(z, h / 2, x), true)
		end
	end
	m.Parent = workspace
	cage = m
end

local function dropCage()
	if cage then
		cage:Destroy()
		cage = nil
	end
end

local function lobbyPoint(): CFrame
	local pad = workspace:FindFirstChild("SpawnPad", true)
	if pad and pad:IsA("BasePart") then
		return pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + 1.5, 0)
	end
	return CFrame.new(0, 10, 0)
end

local function setRoles()
	for _, p in Players:GetPlayers() do
		p:SetAttribute("HuntRole", HuntRound.role(round, p.UserId))
	end
end

local function toast(text: string)
	Remotes.get("Toast"):FireAllClients(text)
end

local function startRound()
	local arenaId = ArenaSchema.pickNext(arenaIds, lastArena, roll)
	lastArena = arenaId
	local spawnList, home
	if arenaId == "depot" then
		local setup = RoundSetup.build(Depot, "Salvage", os.time(), nil)
		map = DepotBuilder.build(Depot, setup.variantId, ORIGIN)
		spawnList, home = Depot.spawnSets.Salvage, Depot.salvage.monsterSpawn
	else
		local a = Arenas.byId[arenaId]
		map = ArenaBuilder.build(arenaId, ORIGIN)
		spawnList, home = a.spawns, a.monsterSpawn
	end
	monsterHome = ORIGIN + home
	workspace:SetAttribute("HuntArena", if arenaId == "depot" then "The Depot" else Arenas.byId[arenaId].name)
	local monsterAt = CFrame.new(monsterHome + Vector3.new(0, 3, 0))
	buildCage(monsterHome)
	local spots = {}
	for _, p in spawnList do
		table.insert(spots, CFrame.new(ORIGIN + p))
	end
	CharacterService.modes.Hunt = { spawnAt = spots, spawnPointFor = function(p: Player): CFrame?
		if p.UserId == round.monster then
			return monsterAt
		elseif round.alive[p.UserId] then
			return nil -- the facility spawns
		end
		return lobbyPoint() -- joined mid-round: wait in the lobby for the next round
	end }
	lungeAt = -math.huge
	setRoles()
	local md = round.monster and PlayerDataService.get(playerById(round.monster) :: Player)
	attacks = MonsterAttacks.new(if md then Progression.level(md.xp) else 1, md and md.equipped.mweapon)
	local weapon = md and MonsterGear.byId[md.equipped.mweapon]
	catchStyle = weapon and weapon.style or "burst"
	sonar = Sonar.new()
	huntStartedAt = 0
	lastDecoy = {}
	currentMonster = round.monster
	lastPos = {}
	trail = nil
	entries = {}
	for _, p in Players:GetPlayers() do
		if p.UserId == round.monster then
			entries[p.UserId] = { role = "Monster", catches = 0 }
		elseif round.alive[p.UserId] then
			entries[p.UserId] = { role = "Survivor", catches = 0 }
		end
	end
	for _, p in Players:GetPlayers() do
		if round.alive[p.UserId] or p.UserId == round.monster then
			p:SetAttribute("InGame", true)
			task.spawn(CharacterService.spawn, p)
		end
	end
	-- bots fill the empty spots (Kai, 2026-12-14)
	local humans = 1
	for _ in round.alive do
		humans += 1
	end
	local wander = {} -- not the cage: it's shut during the head start
	for _, cf in spots do
		table.insert(wander, cf.Position)
	end
	for _, id in HuntBots.spawn(math.max(0, Hunt.lobbySize - humans), spots, wander) do
		round.alive[id] = true
	end
	local monster = playerById(round.monster)
	if monster then
		task.defer(function()
			if monster.Character then
				hideMonkey(monster.Character)
			end
			makeBody(monster)
		end)
		toast(("%s is the MONSTER! Everyone else: run and hide. It's let out in %d seconds."):format(
			monster.DisplayName,
			Hunt.headStart
		))
	end
end

local function endCamo(p: Player)
	local c = camo[p]
	camo[p] = nil
	if c then
		for part, t in c.parts do
			if part.Parent then
				part.Transparency = t
			end
		end
	end
end

local function clearEffects()
	for p in camo do
		endCamo(p)
	end
	for _, pe in peels do
		pe.part:Destroy()
	end
	peels = {}
	abilityAt, luckyUsed, hiddenUntil, immuneUntil = {}, {}, {}, {}
	HuntBots.clear()
	for p in slowUntil do
		p:SetAttribute("MoveScale", nil)
	end
	slowUntil = {}
	for _, sn in snares do
		sn.part:Destroy()
	end
	snares = {}
end

local function endRound()
	clearEffects()
	dropCage()
	dropBody()
	CharacterService.modes.Hunt = nil
	if map then
		map:Destroy()
		map = nil
	end
	setRoles()
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") == "Hunt" then
			p:SetAttribute("InGame", nil)
			task.spawn(CharacterService.spawn, p) -- back to the lobby until the next round
		end
	end
end

-- The monster catches any bot it touches (called from catchCheck).
-- in reach and in front of the monster (a grab, not a bump from behind)
local function grabbable(mr: BasePart, at: Vector3): boolean
	local to = at - mr.Position
	if to.Magnitude > attacks.stats.catchRadius then
		return false
	end
	local flat = Vector3.new(to.X, 0, to.Z)
	local look = Vector3.new(mr.CFrame.LookVector.X, 0, mr.CFrame.LookVector.Z)
	return flat.Magnitude < 1.5 or look.Magnitude < 1e-3 or flat.Unit:Dot(look.Unit) > -0.2
end

local function catchBots(monster: Player, mr: BasePart)
	local now = os.clock()
	local caught = {}
	for id in HuntBots.list() do
		local pos = HuntBots.position(id)
		if
			pos
			and round.alive[id]
			and now < grabUntil
			and grabbable(mr, pos)
			and HuntRound.catch(round, now, monster.UserId, id)
		then
			table.insert(caught, id)
		end
	end
	for _, id in caught do
		local model = HuntBots.model(id)
		local name = HuntBots.name(id) or "A monkey"
		if model then
			CatchEffects.play(catchStyle, model, mr.Position)
		end
		HuntBots.remove(id)
		local me = entries[monster.UserId]
		if me then
			me.catches += 1
		end
		toast(("%s was caught! %d left."):format(name, HuntRound.survivors(round)))
		grabUntil = 0 -- one grab, one monkey
		break
	end
end

local function catchCheck()
	if round.phase ~= "Hunt" then
		return
	end
	local monster = playerById(round.monster)
	local mr = rootOf(monster)
	if not monster or not mr then
		return
	end
	-- The monster's client moves its body, so don't trust a jump no legit move could make (a teleport cheat):
	-- no catches until it's back where it could really be.
	local now = os.clock()
	local t = trail
	if t and (mr.Position - t.pos).Magnitude > MAX_MOVE_SPEED * (now - t.at) + 3 then
		if now - t.at > 2 then
			trail = { pos = mr.Position, at = now } -- held there 2 s (e.g. the movement guard accepted it)
		end
		return
	end
	trail = { pos = mr.Position, at = now }
	if now >= grabUntil then
		return -- only a grab catches
	end
	catchBots(monster, mr)
	if now >= grabUntil then
		return -- that grab already took a bot
	end
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if
			r
			and round.alive[p.UserId]
			and now >= (immuneUntil[p.UserId] or 0)
			and now < grabUntil
			and grabbable(mr, r.Position)
		then
			grabUntil = 0 -- one grab, one monkey
			local pd = PlayerDataService.get(p)
			if pd and pd.equipped.ability == "ab_life" and not luckyUsed[p.UserId] then
				-- Lucky Banana: wriggle free once per round; the monster fumbles for a moment
				luckyUsed[p.UserId] = true
				immuneUntil[p.UserId] = now + AB.luckyGrace
				slow(monster, 0.1, 1)
				CatchEffects.burst(r.Position, 8, 8)
				toast(("%s wriggled free with a Lucky Banana!"):format(p.DisplayName))
				continue
			end
			if HuntRound.catch(round, os.clock(), monster.UserId, p.UserId) then
				if p.Character then
					CatchEffects.play(catchStyle, p.Character, mr.Position)
				else
					puff(r.Position)
				end
				local me, them = entries[monster.UserId], entries[p.UserId]
				if me then
					me.catches += 1
				end
				if them then
					them.caughtAt = os.clock()
				end
				local c = p.Character
				if c then
					c:Destroy()
				end
				p:SetAttribute("HuntRole", "Spectator")
				p:SetAttribute("InGame", nil) -- out: free to watch, wait for the next game or change mode
				Sonar.forget(sonar, p.UserId)
				toast(("%s was caught! %d left."):format(p.DisplayName, HuntRound.survivors(round)))
			end
		end
	end
end

-- 10 Hz: what each survivor did (moved / made noise), for the sonar.
local function sampleSonar()
	local now = os.clock()
	local loudBy: { [number]: number } = {}
	for _, n in NoiseService.drain("Hunt") do
		if n.userId then
			loudBy[n.userId] = math.max(loudBy[n.userId] or 0, n.loudness)
		end
	end
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r and round.alive[p.UserId] then
			local prev = lastPos[p.UserId]
			local d = if prev then r.Position - prev else Vector3.zero
			local speed = Vector3.new(d.X, 0, d.Z).Magnitude / SAMPLE
			lastPos[p.UserId] = r.Position
			Sonar.record(sonar, p.UserId, now, speed, loudBy[p.UserId] or 0)
		end
	end
	for id in HuntBots.list() do
		local pos = HuntBots.position(id)
		if pos and round.alive[id] then
			local prev = lastPos[id]
			local d = if prev then pos - prev else Vector3.zero
			lastPos[id] = pos
			Sonar.record(sonar, id, now, Vector3.new(d.X, 0, d.Z).Magnitude / SAMPLE, 0)
		end
	end
end

local function pulse()
	local monster = playerById(round.monster)
	if not monster then
		return
	end
	local positions: { [number]: Vector3 } = {}
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r and round.alive[p.UserId] and os.clock() >= (hiddenUntil[p.UserId] or 0) then
			positions[p.UserId] = r.Position
		end
	end
	for id in HuntBots.list() do
		local pos = HuntBots.position(id)
		if pos and round.alive[id] then
			positions[id] = pos
		end
	end
	local out = {}
	for _, ping in Sonar.pulse(sonar, os.clock(), positions, roll, Hunt) do
		table.insert(out, ping.pos)
	end
	Remotes.get("SonarPing"):FireClient(monster, out)
end

local nextPulse = math.huge
-- what the monster's attack bar shows: each attack with seconds until ready (-1 = locked, needs a higher level)
local function attackList(now: number): { any }
	local out = {}
	for _, a in MonsterGear.attacks do
		local wait = MonsterAttacks.readyIn(attacks, a.id, now)
		table.insert(out, { id = a.id, name = a.name, level = a.level, readyIn = if wait == math.huge then -1 else math.ceil(wait) })
	end
	return out
end

-- what a monkey's ability button shows: its equipped ability and seconds until ready (-1 = used up)
local function abilityInfo(p: Player, now: number): any
	local d = PlayerDataService.get(p)
	local ab = d and MonkeyAbilities.byId[d.equipped.ability]
	if not ab or not round.alive[p.UserId] then
		return nil
	end
	local ready = if ab.cooldown <= 0
		then (if luckyUsed[p.UserId] then -1 else 0)
		else math.max(0, math.ceil(ab.cooldown - (now - (abilityAt[p.UserId] or -math.huge))))
	return { id = ab.id, name = ab.name, icon = ab.icon, passive = ab.cooldown <= 0, readyIn = ready }
end

local function broadcast()
	local now = os.clock()
	local monster = playerById(round.monster)
	local total = 0
	for _ in round.alive do
		total += 1
	end
	for _, p in Players:GetPlayers() do
		Remotes.get("HuntState"):FireClient(p, {
			phase = round.phase,
			secondsLeft = math.floor(HuntRound.secondsLeft(round, now) + 0.5),
			role = HuntRound.role(round, p.UserId),
			survivors = total,
			players = #ids(),
			minPlayers = Hunt.minPlayers,
			monsterName = if monster then monster.DisplayName else "",
			winner = round.lastWinner or "",
			sonarIn = if round.phase == "Hunt" then math.max(0, math.ceil(nextPulse - now)) else -1,
			attacks = if p.UserId == round.monster then attackList(now) else nil,
			ability = abilityInfo(p, now),
		})
	end
end

-- A short-lived ring on the floor so everyone sees a roar.
local function ring(at: Vector3, radius: number, color: Color3)
	local r = Instance.new("Part")
	r.Shape = Enum.PartType.Cylinder
	r.Anchored = true
	r.CanCollide = false
	r.CanQuery = false
	r.CanTouch = false
	r.Material = Enum.Material.Neon
	r.Color = color
	r.Transparency = 0.5
	r.Size = Vector3.new(0.2, radius * 2, radius * 2)
	r.CFrame = CFrame.new(at) * CFrame.Angles(0, 0, math.rad(90))
	r.Parent = workspace:FindFirstChild("Monsters") or workspace
	Debris:AddItem(r, 0.6)
end

-- 10 Hz: wear off slows; spring snares on the first monkey to step in.
local function tickEffects(now: number)
	for p, c in camo do
		if now >= c.until_ then
			endCamo(p)
		end
	end
	local monster = playerById(round.monster)
	local mr = rootOf(monster)
	for i = #peels, 1, -1 do
		local pe = peels[i]
		local slipped = monster and mr and (mr.Position - pe.part.Position).Magnitude <= 3.5
		if slipped and monster then
			slow(monster, 0.05, AB.peelStun)
			Remotes.get("Toast"):FireClient(monster, "You slipped on a banana peel!")
		end
		if slipped or now >= pe.until_ then
			pe.part:Destroy()
			table.remove(peels, i)
		end
	end
	for p, untilAt in slowUntil do
		if now >= untilAt or p.Parent ~= Players then
			p:SetAttribute("MoveScale", nil)
			slowUntil[p] = nil
		end
	end
	for i = #snares, 1, -1 do
		local sn = snares[i]
		local sprung = false
		if now < sn.until_ then
			for _, p in Players:GetPlayers() do
				local r = rootOf(p)
				if r and round.alive[p.UserId] and (r.Position - sn.part.Position).Magnitude <= 3.5 then
					slow(p, 0.08, attacks.stats.snareSeconds)
					Remotes.get("Toast"):FireClient(p, "You're stuck in a snare!")
					sprung = true
					break
				end
			end
		end
		if not sprung and now < sn.until_ then
			for id in HuntBots.list() do
				local pos = HuntBots.position(id)
				if pos and (pos - sn.part.Position).Magnitude <= 3.5 then
					HuntBots.slow(id, 0.08, attacks.stats.snareSeconds)
					sprung = true
					break
				end
			end
		end
		if sprung or now >= sn.until_ then
			sn.part:Destroy()
			table.remove(snares, i)
		end
	end
end

-- The monster uses one of its attacks (client asks with MonsterAttack(id) or the old Lunge remote).
local function onAttack(player: Player, id: any)
	local now = os.clock()
	if typeof(id) ~= "string" or not TokenBucket.take(lungeLimit, player, now) then
		return
	end
	if round.phase ~= "Hunt" or player.UserId ~= round.monster or not MonsterGear.attackById[id] then
		return
	end
	local r = rootOf(player)
	if not r or not MonsterAttacks.use(attacks, id, now) then
		return
	end
	local st = attacks.stats
	local floor = r.Position - Vector3.new(0, r.Size.Y / 2, 0)
	if id == "lunge" then
		lungeAt = now
		Remotes.get("Lunge"):FireClient(player, Hunt.lungeWindup, st.lungeSpeed)
	elseif id == "roar" then
		ring(floor + Vector3.new(0, 0.2, 0), st.roarRadius, Color3.fromRGB(200, 40, 40))
		for _, p in Players:GetPlayers() do
			local pr = rootOf(p)
			if pr and round.alive[p.UserId] and (pr.Position - r.Position).Magnitude <= st.roarRadius then
				slow(p, st.roarSlow, ROAR_SECONDS)
				Remotes.get("Toast"):FireClient(p, "The monster ROARED: you're slowed!")
			end
		end
		for botId in HuntBots.list() do
			local pos = HuntBots.position(botId)
			if pos and (pos - r.Position).Magnitude <= st.roarRadius then
				HuntBots.slow(botId, st.roarSlow, ROAR_SECONDS)
			end
		end
	elseif id == "echo" then
		ring(floor + Vector3.new(0, 0.2, 0), 8, Color3.fromRGB(255, 255, 255))
		pulse()
	elseif id == "snare" then
		if #snares >= MAX_SNARES then
			snares[1].part:Destroy()
			table.remove(snares, 1)
		end
		local trap = Instance.new("Part")
		trap.Name = "Snare"
		trap.Shape = Enum.PartType.Cylinder
		trap.Anchored = true
		trap.CanCollide = false
		trap.CanQuery = false
		trap.CanTouch = false
		trap.Material = Enum.Material.Slate
		trap.Color = Color3.fromRGB(30, 26, 28)
		trap.Size = Vector3.new(0.15, 5, 5)
		trap.CFrame = CFrame.new(floor + Vector3.new(0, 0.08, 0)) * CFrame.Angles(0, 0, math.rad(90))
		trap.Parent = workspace:FindFirstChild("Monsters") or workspace
		table.insert(snares, { part = trap, until_ = now + SNARE_LIFE })
	end
end

-- A monkey uses its equipped ability.
local function onAbility(player: Player)
	local now = os.clock()
	if not TokenBucket.take(abilityLimit, player, now) or round.phase ~= "Hunt" or not round.alive[player.UserId] then
		return
	end
	local d = PlayerDataService.get(player)
	local ab = d and MonkeyAbilities.byId[d.equipped.ability]
	local r = rootOf(player)
	if not ab or ab.cooldown <= 0 or not r or now - (abilityAt[player.UserId] or -math.huge) < ab.cooldown then
		return
	end
	abilityAt[player.UserId] = now
	local floor = r.Position - Vector3.new(0, r.Size.Y / 2, 0)
	if ab.id == "ab_dash" then
		slow(player, AB.dashScale, AB.dashSeconds) -- "slow" with a scale over 1 is a speed-up
	elseif ab.id == "ab_peel" then
		local peel = Instance.new("Part")
		peel.Name = "BananaPeel"
		peel.Size = Vector3.new(1.6, 0.2, 1.2)
		peel.Color = Color3.fromRGB(255, 214, 60)
		peel.Material = Enum.Material.SmoothPlastic
		peel.Anchored = true
		peel.CanCollide = false
		peel.CanQuery = false
		peel.CanTouch = false
		peel.CFrame = CFrame.new(floor + Vector3.new(0, 0.1, 0)) * CFrame.Angles(0, math.random() * 6.28, 0)
		peel.Parent = workspace:FindFirstChild("Monsters") or workspace
		table.insert(peels, { part = peel, until_ = now + AB.peelLife })
	elseif ab.id == "ab_smoke" then
		hiddenUntil[player.UserId] = now + AB.smokeSeconds
		local cloud = Instance.new("Part")
		cloud.Anchored = true
		cloud.CanCollide = false
		cloud.CanQuery = false
		cloud.CanTouch = false
		cloud.Transparency = 1
		cloud.Size = Vector3.one
		cloud.CFrame = CFrame.new(r.Position)
		local smoke = Instance.new("Smoke")
		smoke.Color = Color3.fromRGB(220, 220, 225)
		smoke.Size = 6
		smoke.Opacity = 0.5
		smoke.RiseVelocity = 3
		smoke.Parent = cloud
		cloud.Parent = workspace:FindFirstChild("Monsters") or workspace
		Debris:AddItem(cloud, 4)
	elseif ab.id == "ab_camo" and player.Character then
		endCamo(player)
		local parts: { [BasePart]: number } = {}
		for _, part in player.Character:GetDescendants() do
			if part:IsA("BasePart") and part.Transparency < 1 then
				parts[part] = part.Transparency
				part.Transparency = math.max(part.Transparency, AB.camoSee)
			end
		end
		camo[player] = { parts = parts, until_ = now + AB.camoSeconds }
	end
	Remotes.get("Toast"):FireClient(player, ab.name .. "!")
end

local function onMonsterGrab(player: Player)
	local now = os.clock()
	if round.phase ~= "Hunt" or player.UserId ~= round.monster or not TokenBucket.take(grabLimit, player, now) then
		return
	end
	grabUntil = now + GRAB_WINDOW
end

local function onLunge(player: Player)
	onAttack(player, "lunge")
end

-- A monkey throws a decoy: a fake noise a little in front of them that shows on the monster's next sonar pulse.
local function onDecoy(player: Player)
	local now = os.clock()
	if not TokenBucket.take(decoyLimit, player, now) then
		return
	end
	if round.phase ~= "Hunt" or not round.alive[player.UserId] then
		return
	end
	if now - (lastDecoy[player.UserId] or -math.huge) < Hunt.decoyCooldown then
		return
	end
	local r = rootOf(player)
	if not r then
		return
	end
	lastDecoy[player.UserId] = now
	local look = r.CFrame.LookVector
	local flat = Vector3.new(look.X, 0, look.Z)
	flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
	Sonar.decoy(sonar, r.Position + flat * Hunt.decoyDistance, now)
	Remotes.get("Decoy"):FireClient(player, Hunt.decoyCooldown)
end

function HuntService.init()
	for _, a in Arenas.list do
		local good, bad = ArenaSchema.validate(a)
		if a.mode == "HighWater" then
			continue -- High Water maps aren't Hunt arenas
		elseif good then
			table.insert(arenaIds, a.id)
		else
			warn(("[Hunt] arena %s skipped: %s"):format(a.id, tostring(bad)))
		end
	end
	Remotes.get("Decoy").OnServerEvent:Connect(onDecoy)
	local ok, why = MapConfigSchema.validate(Depot)
	if not ok then
		warn("[Hunt] Depot config invalid: " .. tostring(why))
		return
	end
	Remotes.get("Lunge").OnServerEvent:Connect(onLunge)
	Remotes.get("MonsterGrab").OnServerEvent:Connect(onMonsterGrab)
	Remotes.get("MonsterAttack").OnServerEvent:Connect(onAttack)
	Remotes.get("UseAbility").OnServerEvent:Connect(onAbility)
	Players.PlayerRemoving:Connect(function(p)
		HuntRound.leave(round, p.UserId, os.clock())
		TokenBucket.forget(lungeLimit, p)
		TokenBucket.forget(grabLimit, p)
		slowUntil[p] = nil
		TokenBucket.forget(decoyLimit, p)
		lastDecoy[p.UserId] = nil
		lastPos[p.UserId] = nil
		Sonar.forget(sonar, p.UserId)
		camo[p] = nil
		TokenBucket.forget(abilityLimit, p)
	end)
	-- the monster's body follows it through a fall-respawn
	local function watch(p: Player)
		p.CharacterAdded:Connect(function(c)
			lastPos[p.UserId] = nil
			if p.UserId == round.monster and (round.phase == "HeadStart" or round.phase == "Hunt") then
				trail = nil -- a respawn is a legit jump
				task.defer(hideMonkey, c)
			end
			-- a monkey who dies mid-round (e.g. pressed Reset) is out, not teleported to safety
			local hum = c:FindFirstChildOfClass("Humanoid")
			if hum then
				hum.Died:Once(function()
					if round.alive[p.UserId] and HuntRound.eliminate(round, os.clock(), p.UserId) then
						local e = entries[p.UserId]
						if e then
							e.caughtAt = os.clock()
						end
						local root = c.PrimaryPart
						if root then
							puff(root.Position)
						end
						if p.Character == c then
							p.Character = nil
						end
						c:Destroy()
						p:SetAttribute("HuntRole", "Spectator")
						p:SetAttribute("InGame", nil) -- out: free to watch, wait for the next game or change mode
						Sonar.forget(sonar, p.UserId)
						toast(("%s is out! %d left."):format(p.DisplayName, HuntRound.survivors(round)))
					end
				end)
			end
		end)
	end
	Players.PlayerAdded:Connect(watch)
	for _, p in Players:GetPlayers() do
		watch(p)
	end
	RunService.Heartbeat:Connect(catchCheck)

	task.spawn(function()
		local prev = round.phase
		local nextSample, nextBroadcast = 0, 0
		while true do
			local now = os.clock()
			local okTick, err = pcall(function()
				local optOut: { [number]: boolean } = {}
				for _, p in Players:GetPlayers() do
					local d = PlayerDataService.get(p)
					if d and d.settings.noMonster then
						optOut[p.UserId] = true
					end
				end
				HuntRound.tick(round, now, ids(), roll, optOut)
				if round.phase ~= prev then
					local was = prev
					prev = round.phase -- set first: if a handler errors, it isn't run again next tick
					if round.phase == "HeadStart" then
						startRound()
					elseif round.phase == "Hunt" then
						dropCage()
						huntStartedAt = now
						nextPulse = now + attacks.stats.sonarEvery
						toast("The monster is loose! Survive 2:00. Moving or making noise shows up on its sonar.")
					elseif round.phase == "Results" then
						clearEffects()
						dropCage()
						dropBody()
						setRoles()
						local m = playerById(currentMonster)
						local mc = m and m.Character
						if m and mc and mc.PrimaryPart then
							task.spawn(CharacterService.spawn, m, mc.PrimaryPart.CFrame) -- back to a monkey for the results
						end
						payOut(now)
						toast(if round.lastWinner == "Monster"
							then "The monster caught everyone!"
							elseif round.lastReason == "monsterLeft" then "The monster left: round over."
							elseif round.lastReason == "survivorsLeft" then "Everyone left: round over."
							else "Time's up: the monkeys win!")
					end
					if was == "Results" or ((was == "HeadStart" or was == "Hunt") and round.phase ~= "Hunt" and round.phase ~= "Results") then
						endRound()
					end
				end
				if round.phase == "Hunt" then
					local mroot = rootOf(playerById(round.monster))
					HuntBots.sense(if mroot then mroot.Position else nil, nextPulse - now <= 3)
					tickEffects(now)
					if now >= nextSample then
						nextSample = now + SAMPLE
						sampleSonar()
					end
					if now >= nextPulse then
						nextPulse = now + attacks.stats.sonarEvery
						pulse()
					end
				else
					NoiseService.drain("Hunt") -- nobody is listening: don't let noise pile up
				end
				if now >= nextBroadcast then
					nextBroadcast = now + TICK
					broadcast()
				end
			end)
			if not okTick then
				warn("[Hunt] " .. tostring(err))
			end
			task.wait(SAMPLE)
		end
	end)
end

return HuntService
