--!strict
-- Runs Salvage runs on The Depot for the players who picked Salvage: lobby countdown → RoundSetup → build →
-- RunState loop (4 Hz) → results → back to the lobby. Players who pick Salvage mid-run jump straight in.
-- Hunt and High Water run at the same time in their own areas.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local Depot = require(Shared.Config.Maps.Depot)
local MapConfigSchema = require(Shared.Core.MapConfigSchema)
local RoundSetup = require(Shared.Core.RoundSetup)
local RunState = require(Shared.Core.RunState)
local TokenBucket = require(Shared.Core.TokenBucket)
local Remotes = require(Shared.Net.Remotes)
local DepotBuilder = require(script.Parent.DepotBuilder)
local ItemService = require(script.Parent.ItemService)
local RecyclerService = require(script.Parent.RecyclerService)
local CharacterService = require(script.Parent.CharacterService)
local MovementGuardService = require(script.Parent.MovementGuardService)
local MonsterService = require(script.Parent.MonsterService)
local PlayerDataService = require(script.Parent.PlayerDataService)
local Rewards = require(Shared.Core.Rewards)

local SalvageService = {}

local ORIGIN = Vector3.new(300, 0, -350)
local LOBBY_SECONDS = 12
local RESULTS_SECONDS = 10
local BASE_CAPS = { maxSpeed = Movement.maxFling, terminal = Movement.terminalFall }

local run: RunState.Run? = nil
local built: Model? = nil
local moveScale = 1

local function toastMode(text: string)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") == "Salvage" then
			Remotes.get("Toast"):FireClient(p, text)
		end
	end
end
local voteLimit = TokenBucket.new(2)

local function readyPlayers(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") == "Salvage" then
			table.insert(out, p)
		end
	end
	return out
end

local function userIds(): { number }
	local ids = {}
	for _, p in readyPlayers() do
		table.insert(ids, p.UserId)
	end
	return ids
end

local function atHub(): { number }
	local ids = {}
	local hub = ORIGIN + Depot.salvage.hub
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character.PrimaryPart
		if r then
			local d = r.Position - hub
			if Vector3.new(d.X, 0, d.Z).Magnitude <= Depot.salvage.extractRadius and math.abs(d.Y) < 8 then
				table.insert(ids, p.UserId)
			end
		end
	end
	return ids
end

local function broadcast(phase: string, secondsLeft: number, mutators: { string })
	local r = run
	local votes = 0
	if r then
		for _ in r.votes do
			votes += 1
		end
	end
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") ~= "Salvage" then
			continue
		end
		Remotes.get("RunState"):FireClient(p, {
			phase = phase,
			secondsLeft = math.max(0, math.floor(secondsLeft)),
			pool = if r then r.pool else 0,
			share = if r then (r.perPlayer[p.UserId] or 0) else 0,
			votes = votes,
			players = #readyPlayers(),
			mutators = mutators,
		})
	end
end

local function respawnAll()
	for _, p in readyPlayers() do
		task.spawn(CharacterService.spawn, p)
	end
end

-- Play one Salvage run (the ModeDirector calls this). Returns when it's over.
local function playOnce()
	local round = RoundSetup.build(Depot, "Salvage", os.time(), nil)

	MovementGuardService.setCaps(round.guardCaps)
	ItemService.setCaps(round.guardCaps)

	local model = DepotBuilder.build(Depot, round.variantId, ORIGIN)
	built = model
	ItemService.spawn(round.lootPlan, ORIGIN)
	local r = RunState.new(Depot.salvage.runSeconds, os.clock())
	run = r
	RecyclerService.setHopper(model:FindFirstChild("Hopper") :: BasePart, function(credits)
		RunState.credit(r, credits)
	end)

	local spots = {}
	for _, p in Depot.spawnSets.Salvage do
		table.insert(spots, CFrame.new(ORIGIN + p))
	end
	CharacterService.modes.Salvage = { spawnAt = spots }
	moveScale = round.moveScale
	MonsterService.start(ORIGIN, Depot, function()
		return r.phase == "Active"
	end)
	for _, p in readyPlayers() do
		p:SetAttribute("InGame", true)
		p:SetAttribute("MoveScale", moveScale)
	end
	toastMode("Salvage run starting! Grab loot (E) and throw it in the Recycler. Something is listening: walk quietly, Shift sprints loudly.")
	task.wait(1)
	respawnAll()

	while r.phase ~= "Results" do
		RunState.tick(r, os.clock(), atHub(), userIds())
		ItemService.setEnabled(r.phase == "Active")
		local left = if r.phase == "Intro" then r.introEndsAt - os.clock() else r.endsAt - os.clock()
		broadcast(r.phase, left, round.mutators)
		if #Players:GetPlayers() == 0 then
			break -- everyone left: end the run
		end
		task.wait(0.25)
	end

	-- run over: no more grabs or payouts during the results screen
	MonsterService.stop()
	for id, share in r.perPlayer do
		local p = Players:GetPlayerByUserId(id)
		local bananas = Rewards.forSalvage(share)
		if p then
			PlayerDataService.reward(p, bananas, " from the Recycler", function(d)
				d.rounds += 1
			end)
		end
	end
	ItemService.setEnabled(false)
	RecyclerService.setHopper(nil, nil)
	ItemService.clear()
	local resultsEnd = os.clock() + RESULTS_SECONDS
	while os.clock() < resultsEnd do
		broadcast("Results", resultsEnd - os.clock(), round.mutators)
		task.wait(0.5)
	end

	RecyclerService.setHopper(nil, nil)
	ItemService.clear()
	CharacterService.modes.Salvage = nil
	for _, p in readyPlayers() do
		p:SetAttribute("InGame", nil)
		p:SetAttribute("MoveScale", nil)
	end
	respawnAll()
	model:Destroy()
	built = nil
	run = nil
	MovementGuardService.setCaps(BASE_CAPS)
	ItemService.setCaps(BASE_CAPS)
end

local function onVote(player: Player)
	if not TokenBucket.take(voteLimit, player, os.clock()) then
		return
	end
	if run then
		RunState.vote(run, player.UserId)
	end
end

function SalvageService.init()
	local ok, why = MapConfigSchema.validate(Depot)
	if not ok then
		warn("[Salvage] Depot config invalid: " .. tostring(why))
		return
	end
	Remotes.get("VoteExtract").OnServerEvent:Connect(onVote)
	Players.PlayerRemoving:Connect(function(p)
		TokenBucket.forget(voteLimit, p)
	end)
	SalvageService.startLoop()
end

local function safeRun()
	local okRun, err = pcall(playOnce)
	if not okRun then
		warn("[Salvage] run failed: " .. tostring(err))
		CharacterService.modes.Salvage = nil
		MonsterService.stop()
		ItemService.setEnabled(false)
		RecyclerService.setHopper(nil, nil)
		ItemService.clear()
		if built then
			built:Destroy()
			built = nil
		end
		run = nil
		MovementGuardService.setCaps(BASE_CAPS)
		ItemService.setCaps(BASE_CAPS)
		for _, p in readyPlayers() do
			p:SetAttribute("InGame", nil)
			p:SetAttribute("MoveScale", nil)
		end
		respawnAll()
		task.wait(5)
	end
end

-- A run is on that a new Salvage player can join.
function SalvageService.joinable(): boolean
	local r = run
	return r ~= nil and r.phase ~= "Results"
end

-- Someone picked Salvage while a run is on: put them in it.
function SalvageService.join(p: Player)
	if SalvageService.joinable() then
		p:SetAttribute("InGame", true)
		p:SetAttribute("MoveScale", moveScale)
		task.spawn(CharacterService.spawn, p)
	end
end

local MIN_REAL = 2

function SalvageService.startLoop()
	task.spawn(function()
		while true do
			-- Kai, 2026-12-14: no game until at least 2 real players picked it
			if #readyPlayers() < MIN_REAL then
				if #readyPlayers() > 0 then
					broadcast("Waiting", 0, {})
				end
				task.wait(1)
				continue
			end
			local lobbyEnd = os.clock() + LOBBY_SECONDS
			while os.clock() < lobbyEnd and #readyPlayers() >= MIN_REAL do
				broadcast("Lobby", lobbyEnd - os.clock(), {})
				task.wait(0.5)
			end
			if #readyPlayers() >= MIN_REAL then
				safeRun()
			end
		end
	end)
end

return SalvageService
