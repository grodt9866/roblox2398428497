--!strict
-- Cosmetics shop, settings and the first-time tutorial flag. The client only asks; every request is type-checked,
-- rate-limited and run through Core/Shop on the server. A new look shows straight away in the lobby, or next
-- round if you're in the middle of one.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Shop = require(Shared.Core.Shop)
local TokenBucket = require(Shared.Core.TokenBucket)
local Remotes = require(Shared.Net.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)
local CharacterService = require(script.Parent.CharacterService)
local HuntService = require(script.Parent.HuntService)

local ShopService = {}

local limit = TokenBucket.new(4)

local function refreshLook(p: Player)
	if HuntService.isPlaying(p.UserId) then
		return -- applies next time you spawn
	end
	local c = p.Character
	local at = if c and c.PrimaryPart then c.PrimaryPart.CFrame else nil
	CharacterService.spawn(p, at)
end

local function allowed(p: Player, id: any): boolean
	return typeof(id) == "string" and #id <= 40 and TokenBucket.take(limit, p, os.clock()) and PlayerDataService.get(p) ~= nil
end

function ShopService.init()
	Remotes.get("ShopBuy").OnServerEvent:Connect(function(p: Player, id: any)
		if not allowed(p, id) then
			return
		end
		local ok, why = false, nil
		PlayerDataService.update(p, function(d)
			ok, why = Shop.buy(d, id)
			if ok then
				Shop.equip(d, id) -- wear it straight away
			end
		end)
		if ok then
			refreshLook(p)
		else
			Remotes.get("Toast"):FireClient(p, why or "Can't buy that")
		end
	end)
	Remotes.get("ShopEquip").OnServerEvent:Connect(function(p: Player, id: any)
		if not allowed(p, id) then
			return
		end
		local ok = false
		PlayerDataService.update(p, function(d)
			ok = Shop.equip(d, id)
		end)
		if ok then
			refreshLook(p)
		end
	end)
	Remotes.get("SaveSettings").OnServerEvent:Connect(function(p: Player, t: any)
		if typeof(t) ~= "table" or not allowed(p, "settings") then
			return
		end
		local third, sens = t.thirdPerson, t.sensitivity
		if typeof(third) ~= "boolean" or typeof(sens) ~= "number" or sens ~= sens then
			return
		end
		local noMonster = t.noMonster
		if noMonster ~= nil and typeof(noMonster) ~= "boolean" then
			return
		end
		PlayerDataService.update(p, function(d)
			d.settings.thirdPerson = third
			d.settings.sensitivity = math.clamp(sens, 0.3, 2)
			d.settings.noMonster = noMonster == true
		end)
	end)
	Remotes.get("TutorialSeen").OnServerEvent:Connect(function(p: Player)
		if not allowed(p, "tutorial") then
			return
		end
		PlayerDataService.update(p, function(d)
			d.seenTutorial = true
		end)
	end)
	PlayerDataService.loaded:Connect(refreshLook) -- your saved fur and hat once your data arrives
	Players.PlayerRemoving:Connect(function(p)
		TokenBucket.forget(limit, p)
	end)
end

return ShopService
