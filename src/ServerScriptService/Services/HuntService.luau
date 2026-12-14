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
local ListenerModel = require(script.Parent.ListenerModel)
local PlayerDataService = require(script.Parent.PlayerDataService)
local Rewards = require(Shared.Core.Rewards)

local HuntService = {}

local ORIGIN = Vector3.new(300, 0, 0)
local TICK = 0.25
local SAMPLE = 0.1
local STUFFING = Color3.fromRGB(250, 244, 226)
local ICHOR = Color3.fromRGB(16, 14, 18)

local round = HuntRound.new(Hunt)
-- The ModeDirector runs one Hunt game at a time (HuntService.playOnce); between games the round stays Waiting.
local active = false
local done = false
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
			PlayerDataService.update(p, function(d)
				d.bananas += bananas
				d.rounds += 1
				d.catches += e.catches
				if won then
					d.wins += 1
					if isMonster then
						d.monsterWins += 1
					end
				end
			end)
			Remotes.get("Toast"):FireClient(p, ("+%d bananas%s"):format(bananas, if won then " (you won!)" else ""))
		end
	end
	entries = {}
end

local function playerById(id: number?): Player?
	return if id then Players:GetPlayerByUserId(id) else nil
end

-- only players who pressed Play on the title screen take part
local function ids(): { number }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Ready") then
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
	local rig = ListenerModel.build(start)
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
	CharacterService.spawnAt = spots
	CharacterService.spawnPointFor = function(p: Player): CFrame?
		if p.UserId == round.monster then
			return monsterAt
		elseif round.alive[p.UserId] then
			return nil -- the facility spawns
		end
		return lobbyPoint() -- joined mid-round: wait in the lobby for the next round
	end
	lungeAt = -math.huge
	setRoles()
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
			task.spawn(CharacterService.spawn, p)
		end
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

local function endRound()
	dropCage()
	dropBody()
	CharacterService.spawnAt = nil
	CharacterService.spawnPointFor = nil
	if map then
		map:Destroy()
		map = nil
	end
	setRoles()
	for _, p in Players:GetPlayers() do
		task.spawn(CharacterService.spawn, p) -- everyone back to the lobby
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
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r and round.alive[p.UserId] and (r.Position - mr.Position).Magnitude <= Hunt.catchRadius then
			if HuntRound.catch(round, os.clock(), monster.UserId, p.UserId) then
				puff(r.Position)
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
	for _, n in NoiseService.drain() do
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
end

local function pulse()
	local monster = playerById(round.monster)
	if not monster then
		return
	end
	local positions: { [number]: Vector3 } = {}
	for _, p in Players:GetPlayers() do
		local r = rootOf(p)
		if r and round.alive[p.UserId] then
			positions[p.UserId] = r.Position
		end
	end
	local out = {}
	for _, ping in Sonar.pulse(sonar, os.clock(), positions, roll, Hunt) do
		table.insert(out, ping.pos)
	end
	Remotes.get("SonarPing"):FireClient(monster, out)
end

local nextPulse = math.huge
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
			players = #Players:GetPlayers(),
			minPlayers = Hunt.minPlayers,
			monsterName = if monster then monster.DisplayName else "",
			winner = round.lastWinner or "",
			sonarIn = if round.phase == "Hunt" then math.max(0, math.ceil(nextPulse - now)) else -1,
		})
	end
end

local function onLunge(player: Player)
	local now = os.clock()
	if not TokenBucket.take(lungeLimit, player, now) then
		return
	end
	if round.phase ~= "Hunt" or player.UserId ~= round.monster then
		return
	end
	if now - lungeAt < Hunt.lungeCooldown then
		return
	end
	lungeAt = now
	Remotes.get("Lunge"):FireClient(player, Hunt.lungeWindup)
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

-- Play one Hunt game (the ModeDirector calls this). Returns when it's over.
function HuntService.playOnce()
	done = false
	round.phase, round.phaseEnds = "Intermission", os.clock() -- straight to picking the monster
	active = true
	local giveUp = os.clock() + Hunt.headStart + Hunt.huntSeconds + Hunt.results + 30
	while not done and os.clock() < giveUp do
		task.wait(0.2)
	end
	if not done then
		warn("[Hunt] game didn't finish in time: ending it")
		active = false
		endRound()
		round.phase = "Waiting"
	end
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
	Players.PlayerRemoving:Connect(function(p)
		HuntRound.leave(round, p.UserId, os.clock())
		TokenBucket.forget(lungeLimit, p)
		TokenBucket.forget(decoyLimit, p)
		lastDecoy[p.UserId] = nil
		lastPos[p.UserId] = nil
		Sonar.forget(sonar, p.UserId)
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
				if active then
					HuntRound.tick(round, now, ids(), roll, optOut)
				end
				if round.phase ~= prev then
					local was = prev
					prev = round.phase -- set first: if a handler errors, it isn't run again next tick
					if round.phase == "HeadStart" then
						startRound()
					elseif round.phase == "Hunt" then
						dropCage()
						huntStartedAt = now
						nextPulse = now + Hunt.sonarEvery
						toast("The monster is loose! Survive 2:00. Moving or making noise shows up on its sonar.")
					elseif round.phase == "Results" then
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
					-- one game per playOnce: back to Waiting when it's over (or couldn't start)
					if was == "Results" or (was == "Intermission" and round.phase == "Waiting") then
						active, done = false, true
						round.phase, prev = "Waiting", "Waiting"
					end
				end
				if round.phase == "Hunt" then
					if now >= nextSample then
						nextSample = now + SAMPLE
						sampleSonar()
					end
					if now >= nextPulse then
						nextPulse = now + Hunt.sonarEvery
						pulse()
					end
				else
					NoiseService.drain() -- nobody is listening: don't let noise pile up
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
