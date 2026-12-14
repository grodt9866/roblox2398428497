--!strict
-- Spawns a part-built monkey for each player and hands physics ownership to them.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local MonkeyRig = require(ReplicatedStorage.Shared.Rig.MonkeyRig)
local HatBuilder = require(ReplicatedStorage.Shared.Rig.HatBuilder)
local Cosmetics = require(ReplicatedStorage.Shared.Config.Cosmetics)
local PlayerDataService = require(script.Parent.PlayerDataService)

local CharacterService = {}

local RESPAWN_DELAY = 3
local FURS = { -- ART_DIRECTION default + a few starter colours
	{ Color3.fromHex("7A4E2D"), Color3.fromHex("E8C9A0") },
	{ Color3.fromHex("4E3524"), Color3.fromHex("D9B48A") },
	{ Color3.fromHex("A86B3C"), Color3.fromHex("F0D6B0") },
	{ Color3.fromHex("5C5C66"), Color3.fromHex("D8D2C8") },
}

-- Set by SalvageService/HuntService during a run: spawn (and fall-respawn) inside the facility instead of the lobby.
CharacterService.spawnAt = nil :: { CFrame }?
-- Set by HuntService: a player-specific spawn (the monster's cage), checked first.
CharacterService.spawnPointFor = nil :: ((Player) -> CFrame?)?

local function spawnPoint(player: Player): CFrame
	-- still on the title screen (or between games): the lobby
	local hook = if player:GetAttribute("Ready") then CharacterService.spawnPointFor else nil
	local spots = if player:GetAttribute("Ready") then CharacterService.spawnAt else nil
	if not player:GetAttribute("Ready") then
		local pad = workspace:FindFirstChild("SpawnPad", true)
		if pad and pad:IsA("BasePart") then
			return pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + 1.5, 0)
		end
	end
	local own = hook and hook(player)
	if own then
		return own
	end
	if spots and #spots > 0 then
		return spots[math.random(1, #spots)]
	end
	local pad = workspace:FindFirstChild("SpawnPad", true)
	if pad and pad:IsA("BasePart") then
		return pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + 1.5, 0)
	end
	return CFrame.new(0, 10, 0)
end

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

-- Spawn (or respawn) a player's monkey. `at` keeps them where they are (e.g. after changing their look).
function CharacterService.spawn(player: Player, at: CFrame?)
	local old = player.Character
	if old then
		old:Destroy()
	end
	local data = PlayerDataService.get(player)
	local furItem = data and Cosmetics.byId[data.equipped.fur]
	local colours = FURS[(player.UserId % #FURS) + 1]
	if furItem and furItem.fur and furItem.face then
		colours = { rgb(furItem.fur), rgb(furItem.face) }
	end
	local model = MonkeyRig.build(colours[1], colours[2])
	if data and data.equipped.hat ~= "none" then
		HatBuilder.attach(model, data.equipped.hat)
	end
	model.Name = player.Name
	model:PivotTo(at or spawnPoint(player))
	model.Parent = workspace
	player.Character = model

	local root = model.PrimaryPart :: BasePart
	root:SetNetworkOwner(player)
	for _, side in { "L", "R" } do
		local hand = model:FindFirstChild("Hand" .. side) :: BasePart
		hand:SetNetworkOwner(player)
	end

	local humanoid = model:FindFirstChildOfClass("Humanoid") :: Humanoid
	humanoid.Died:Once(function()
		task.wait(RESPAWN_DELAY)
		if player.Parent == Players and player.Character == model then
			CharacterService.spawn(player)
		end
	end)
end

local FALL_LIMIT_Y = -40 -- below this you have fallen off the map: respawn on the pad

function CharacterService.init()
	Players.CharacterAutoLoads = false
	task.spawn(function()
		while true do
			task.wait(0.5)
			for _, player in Players:GetPlayers() do
				local root = player.Character and player.Character.PrimaryPart
				if root and root.Position.Y < FALL_LIMIT_Y then
					CharacterService.spawn(player)
				end
			end
		end
	end)
	Players.PlayerAdded:Connect(CharacterService.spawn)
	for _, p in Players:GetPlayers() do
		task.spawn(CharacterService.spawn, p)
	end
	Players.PlayerRemoving:Connect(function(player)
		if player.Character then
			player.Character:Destroy()
		end
	end)
end

return CharacterService
