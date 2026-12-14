--!strict
-- Saves each player's progress (bananas, wins, cosmetics, settings) in a DataStore. Loads on join with retries,
-- autosaves every 2 minutes, saves on leave and on shutdown. If loading fails, the player plays with a fresh
-- record that is NOT saved, so a DataStore outage can never wipe a real save.
-- In Studio, saving needs: Game Settings → Security → "Enable Studio Access to API Services".
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PlayerDataCore = require(Shared.Core.PlayerDataCore)
local Remotes = require(Shared.Net.Remotes)

local PlayerDataService = {}

local STORE_NAME = "SimianPlayers_v1"
local AUTOSAVE = 120
local RETRIES = 3

type Session = { data: PlayerDataCore.Data, canSave: boolean, dirty: boolean }
local sessions: { [Player]: Session } = {}
local loadedEvent = Instance.new("BindableEvent")
PlayerDataService.loaded = loadedEvent.Event -- fires (player) once their data is ready

local store: DataStore? = nil
do
	local ok, s = pcall(function()
		return DataStoreService:GetDataStore(STORE_NAME)
	end)
	if ok then
		store = s
	else
		warn("[PlayerData] DataStore unavailable (in Studio, enable API Services): " .. tostring(s))
	end
end

local function key(p: Player): string
	return "p_" .. p.UserId
end

local function withRetries(fn: () -> any): (boolean, any)
	for attempt = 1, RETRIES do
		local ok, result = pcall(fn)
		if ok then
			return true, result
		end
		warn(("[PlayerData] attempt %d failed: %s"):format(attempt, tostring(result)))
		task.wait(attempt * 2)
	end
	return false, nil
end

local function leaderstats(p: Player, d: PlayerDataCore.Data)
	local ls = p:FindFirstChild("leaderstats")
	if not ls then
		ls = Instance.new("Folder")
		ls.Name = "leaderstats"
		for _, n in { "Wins", "Bananas" } do
			local v = Instance.new("IntValue")
			v.Name = n
			v.Parent = ls
		end
		ls.Parent = p
	end
	local wins = (ls :: Instance):FindFirstChild("Wins") :: IntValue
	local bananas = (ls :: Instance):FindFirstChild("Bananas") :: IntValue
	wins.Value = d.wins
	bananas.Value = d.bananas
end

local function push(p: Player)
	local s = sessions[p]
	if not s then
		return
	end
	local d = s.data
	leaderstats(p, d)
	Remotes.get("Profile"):FireClient(p, {
		bananas = d.bananas,
		wins = d.wins,
		monsterWins = d.monsterWins,
		catches = d.catches,
		rounds = d.rounds,
		owned = table.clone(d.owned),
		equipped = table.clone(d.equipped),
		seenTutorial = d.seenTutorial,
		settings = table.clone(d.settings),
		saving = s.canSave,
	})
end

local function save(p: Player)
	local s = sessions[p]
	local st = store
	if not s or not s.canSave or not st or not s.dirty then
		return
	end
	local snapshot = s.data
	local ok = withRetries(function()
		st:UpdateAsync(key(p), function()
			return snapshot
		end)
		return true
	end)
	if ok then
		s.dirty = false
	end
end

local function load(p: Player)
	local st = store
	local data, canSave = PlayerDataCore.default(), false
	if st then
		local ok, raw = withRetries(function()
			return st:GetAsync(key(p))
		end)
		if ok then
			data, canSave = PlayerDataCore.sanitize(raw), true
		end
	end
	if p.Parent ~= Players then
		return
	end
	sessions[p] = { data = data, canSave = canSave, dirty = false }
	push(p)
	if not canSave then
		Remotes.get("Toast"):FireClient(p, "Couldn't load your saved progress, so this visit won't be saved. Rejoin later to try again.")
	end
	loadedEvent:Fire(p)
end

function PlayerDataService.get(p: Player): PlayerDataCore.Data?
	local s = sessions[p]
	return s and s.data
end

-- Change a player's data on the server; the client and leaderboard are updated after.
function PlayerDataService.update(p: Player, fn: (PlayerDataCore.Data) -> ())
	local s = sessions[p]
	if not s then
		return
	end
	fn(s.data)
	s.dirty = true
	push(p)
end

function PlayerDataService.init()
	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		save(p)
		sessions[p] = nil
	end)
	game:BindToClose(function()
		local waiting = 0
		for p in sessions do
			waiting += 1
			task.spawn(function()
				save(p)
				waiting -= 1
			end)
		end
		local deadline = os.clock() + 25
		while waiting > 0 and os.clock() < deadline do
			task.wait(0.2)
		end
	end)
	task.spawn(function()
		while true do
			task.wait(AUTOSAVE)
			for p in sessions do
				task.spawn(save, p)
			end
		end
	end)
end

return PlayerDataService
