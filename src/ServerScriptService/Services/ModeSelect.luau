--!strict
-- The mode you picked on the title screen (Kai, 2026-12-14: "select the game mode before you even go into the
-- game"). Hunt, Salvage and High Water each run their own games side by side for the players who picked them.
-- You can change mode (or go back to the title screen) only while you're not in a game.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Modes = require(Shared.Config.Modes)
local TokenBucket = require(Shared.Core.TokenBucket)
local Remotes = require(Shared.Net.Remotes)
local SalvageService = require(script.Parent.SalvageService)
local CharacterService = require(script.Parent.CharacterService)
local PartyService = require(script.Parent.PartyService)

local ModeSelect = {}

local limit = TokenBucket.new(3)

local function apply(player: Player, mode: string)
	player:SetAttribute("Mode", mode)
	if mode == "Salvage" and SalvageService.joinable() then
		SalvageService.join(player) -- co-op: hop into a run that's already going
	elseif not player.Character then
		CharacterService.spawn(player) -- you were out (caught / drowned): back to the lobby to wait for the next game
	end
end

local function onPick(player: Player, mode: any)
	if typeof(mode) ~= "string" or #mode > 20 or not Modes.byId[mode] then
		return
	end
	if not TokenBucket.take(limit, player, os.clock()) or player:GetAttribute("InGame") then
		return
	end
	apply(player, mode)
	-- a party leader's pick takes the whole party along (anyone not in the middle of a game)
	for _, m in PartyService.followers(player) do
		if not m:GetAttribute("InGame") and m:GetAttribute("Mode") ~= mode then
			apply(m, mode)
			Remotes.get("Toast"):FireClient(m, ("Your party leader picked %s"):format(Modes.byId[mode].name))
		end
	end
end

local function onLeave(player: Player)
	if not TokenBucket.take(limit, player, os.clock()) or player:GetAttribute("InGame") then
		return
	end
	player:SetAttribute("Mode", nil)
	if not player.Character then
		CharacterService.spawn(player)
	end
end

function ModeSelect.init()
	Remotes.get("PickMode").OnServerEvent:Connect(onPick)
	Remotes.get("LeaveMode").OnServerEvent:Connect(onLeave)
	Players.PlayerRemoving:Connect(function(p)
		TokenBucket.forget(limit, p)
	end)
end

return ModeSelect
