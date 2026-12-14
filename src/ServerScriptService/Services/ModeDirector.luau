--!strict
-- Runs the game: lobby vote (Hunt / Salvage / High Water) -> play the winning mode -> back to the lobby.
-- Only players who pressed Play on the title screen ("Ready") vote and play.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Modes = require(Shared.Config.Modes)
local ModeVote = require(Shared.Core.ModeVote)
local TokenBucket = require(Shared.Core.TokenBucket)
local Remotes = require(Shared.Net.Remotes)
local HuntService = require(script.Parent.HuntService)
local SalvageService = require(script.Parent.SalvageService)
local HighWaterService = require(script.Parent.HighWaterService)

local ModeDirector = {}

local vote = ModeVote.new()
local voteLimit = TokenBucket.new(4)
local readyLimit = TokenBucket.new(2)
local phase = "Vote" -- "Vote" | "Playing"
local phaseEnds = 0
local current: string? = nil

local function ready(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Ready") then
			table.insert(out, p)
		end
	end
	return out
end

local function broadcast()
	local list = ready()
	local available = ModeVote.available(Modes.list, #list)
	local counts = ModeVote.counts(vote)
	local left = math.max(0, math.ceil(phaseEnds - os.clock()))
	for _, p in Players:GetPlayers() do
		Remotes.get("LobbyState"):FireClient(p, {
			phase = phase,
			secondsLeft = left,
			counts = counts,
			available = available,
			myVote = vote.votes[p.UserId] or "",
			mode = current or "",
			ready = #list,
		})
	end
end

local function onVote(player: Player, mode: any)
	if typeof(mode) ~= "string" or #mode > 20 or not player:GetAttribute("Ready") then
		return
	end
	if not TokenBucket.take(voteLimit, player, os.clock()) or phase ~= "Vote" then
		return
	end
	if ModeVote.cast(vote, player.UserId, mode, ModeVote.available(Modes.list, #ready())) then
		broadcast()
	end
end

local function onReady(player: Player)
	if not TokenBucket.take(readyLimit, player, os.clock()) or player:GetAttribute("Ready") then
		return
	end
	player:SetAttribute("Ready", true)
	broadcast()
end

local function play(mode: string)
	if mode == "Hunt" then
		HuntService.playOnce()
	elseif mode == "Salvage" then
		SalvageService.playOnce()
	elseif mode == "HighWater" then
		HighWaterService.playOnce(nil)
	end
end

function ModeDirector.init()
	workspace:SetAttribute("Mode", "Lobby")
	Remotes.get("VoteMode").OnServerEvent:Connect(onVote)
	Remotes.get("Ready").OnServerEvent:Connect(onReady)
	Players.PlayerRemoving:Connect(function(p)
		ModeVote.forget(vote, p.UserId)
		TokenBucket.forget(voteLimit, p)
		TokenBucket.forget(readyLimit, p)
	end)
	task.spawn(function()
		local last: string? = nil
		local first = true
		while true do
			if #ready() == 0 then
				phase, phaseEnds = "Vote", os.clock()
				broadcast()
				task.wait(1)
				continue
			end
			-- lobby vote
			phase = "Vote"
			phaseEnds = os.clock() + (if first then Modes.firstVoteSeconds else Modes.voteSeconds)
			first = false
			while os.clock() < phaseEnds and #ready() > 0 do
				broadcast()
				task.wait(0.5)
			end
			local available = ModeVote.available(Modes.list, #ready())
			local mode = ModeVote.winner(vote, available, math.random, last)
			vote = ModeVote.new()
			if mode then
				last, current = mode, mode
				phase = "Playing"
				workspace:SetAttribute("Mode", mode)
				for _, p in ready() do
					p:SetAttribute("InGame", true)
				end
				Remotes.get("Toast"):FireAllClients("Next up: " .. Modes.byId[mode].name .. "!")
				broadcast()
				local ok, err = pcall(play, mode)
				if not ok then
					warn("[Modes] " .. mode .. " failed: " .. tostring(err))
				end
				for _, p in Players:GetPlayers() do
					p:SetAttribute("InGame", nil)
				end
				current = nil
				workspace:SetAttribute("Mode", "Lobby")
			end
		end
	end)
	-- keep the "game in progress" banner fresh for people waiting in the lobby
	task.spawn(function()
		while true do
			task.wait(1)
			if phase == "Playing" then
				broadcast()
			end
		end
	end)
end

return ModeDirector
