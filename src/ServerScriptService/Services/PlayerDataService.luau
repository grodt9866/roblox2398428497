--!strict
-- Saves each player's progress (bananas, wins, cosmetics, settings) in a DataStore. Loads on join with retries,
-- autosaves every 2 minutes, saves on leave and on shutdown. A session lock (PlayerDataCore.lockState) stops two
-- servers overwriting each other when you switch servers quickly. If loading fails, the player plays with a fresh
-- record that is NOT saved, so a DataStore outage can never wipe a real save.
-- In Studio, saving needs: Game Settings → Security → "Enable Studio Access to API Services".
local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local PlayerDataCore = require(Shared.Core.PlayerDataCore)
local Progression = require(Shared.Core.Progression)
local Remotes = require(Shared.Net.Remotes)

local PlayerDataService = {}

local STORE_NAME = "SimianPlayers_v1"
local AUTOSAVE = 120
local RETRIES = 3

type Session = { data: PlayerDataCore.Data, canSave: boolean, changes: number, savedChanges: number }
local sessions: { [Player]: Session } = {}
local pending: { [Player]: { (PlayerDataCore.Data) -> () } } = {} -- changes made before the data finished loading
local LOAD_LOCK_TRIES = 6 -- another server still holds the save: wait for it (up to ~30 s), then play unsaved
local JOB = if game.JobId ~= "" then game.JobId else "studio"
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
		local rank = Instance.new("StringValue")
		rank.Name = "Rank"
		rank.Parent = ls
		for _, n in { "Level", "Wins", "Bananas" } do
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
	local level = Progression.level(d.xp)
	local levelValue = (ls :: Instance):FindFirstChild("Level") :: IntValue
	local rankValue = (ls :: Instance):FindFirstChild("Rank") :: StringValue
	levelValue.Value = level
	rankValue.Value = Progression.rank(level).name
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
		xp = d.xp,
		owned = table.clone(d.owned),
		equipped = table.clone(d.equipped),
		seenTutorial = d.seenTutorial,
		settings = table.clone(d.settings),
		saving = s.canSave,
	})
end

-- Write the player's data (every autosave also refreshes our session lock), keeping our session lock (or releasing it when they leave). Refuses to write over a
-- record another server has locked.
local function save(p: Player, release: boolean?)
	local s = sessions[p]
	local st = store
	if not s or not s.canSave or not st then
		return
	end
	local upTo = s.changes
	local record: any = PlayerDataCore.sanitize(s.data) -- a deep copy: later changes can't slip in half-saved
	record._lock = if release then nil else { job = JOB, at = os.time() }
	local refused = false
	local ok = withRetries(function()
		st:UpdateAsync(key(p), function(old)
			if PlayerDataCore.lockState(old, JOB, os.time()) == "held" then
				refused = true
				return nil -- another server owns this save now: don't overwrite it
			end
			return record
		end)
		return true
	end)
	if ok and not refused then
		s.savedChanges = math.max(s.savedChanges, upTo)
	elseif refused then
		warn("[PlayerData] save refused: another server holds " .. key(p))
		s.canSave = false
	end
end

local function load(p: Player)
	local st = store
	local data, canSave = PlayerDataCore.default(), false
	if st then
		for attempt = 1, LOAD_LOCK_TRIES do
			local held = false
			local ok, raw = withRetries(function()
				return st:UpdateAsync(key(p), function(old)
					if PlayerDataCore.lockState(old, JOB, os.time()) == "held" then
						held = true
						return nil
					end
					local claimed: any = if type(old) == "table" then old else {}
					claimed._lock = { job = JOB, at = os.time() }
					return claimed
				end)
			end)
			if ok and not held then
				data, canSave = PlayerDataCore.sanitize(raw), true
				break
			elseif not ok or attempt == LOAD_LOCK_TRIES or p.Parent ~= Players then
				break
			end
			task.wait(5) -- your last server is still saving: give it a moment
		end
	end
	sessions[p] = { data = data, canSave = canSave, changes = 0, savedChanges = 0 }
	if p.Parent ~= Players then
		save(p, true) -- left while loading: let go of the lock straight away
		sessions[p] = nil
		pending[p] = nil
		return
	end
	local queued = pending[p]
	pending[p] = nil
	if queued then
		for _, fn in queued do
			fn(data)
		end
		sessions[p].changes += 1
	end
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
		-- still loading: apply it once the data arrives (rewards are never dropped)
		if p.Parent == Players then
			local q = pending[p] or {}
			table.insert(q, fn)
			pending[p] = q
		end
		return
	end
	fn(s.data)
	s.changes += 1
	push(p)
end

-- Save right now; true once everything changed so far is safely saved (Robux purchases wait for this).
function PlayerDataService.saveNow(p: Player): boolean
	local s = sessions[p]
	if not s or not s.canSave then
		return false
	end
	local want = s.changes
	save(p)
	return s.savedChanges >= want
end

-- Pay a player for one game: bananas plus XP (Core/Progression), with a toast and a level-up message.
-- `extra` changes anything else (wins, rounds...) in the same save.
function PlayerDataService.reward(p: Player, bananas: number, note: string, extra: ((PlayerDataCore.Data) -> ())?)
	PlayerDataService.update(p, function(d)
		local xp, up = Progression.grant(d, bananas)
		if extra then
			extra(d)
		end
		Remotes.get("Toast"):FireClient(p, ("+%d bananas, +%d XP%s"):format(math.max(0, math.floor(bananas)), xp, note))
		if up then
			local r = Progression.rank(up)
			task.delay(1.5, function()
				Remotes.get("Toast"):FireClient(p, ("LEVEL UP! Level %d: %s"):format(up, r.name))
			end)
		end
	end)
end

function PlayerDataService.init()
	Players.PlayerAdded:Connect(load)
	for _, p in Players:GetPlayers() do
		task.spawn(load, p)
	end
	Players.PlayerRemoving:Connect(function(p)
		save(p, true)
		sessions[p] = nil
		pending[p] = nil
	end)
	game:BindToClose(function()
		local waiting = 0
		for p in sessions do
			waiting += 1
			task.spawn(function()
				save(p, true)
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
