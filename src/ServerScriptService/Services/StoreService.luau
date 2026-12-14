--!strict
-- Robux banana packs (Config/Store). Roblox calls ProcessReceipt for every purchase; we pay the bananas, save, and
-- only then tell Roblox it's done, so a purchase is never lost or paid twice (Core/StoreCore). In Studio test
-- purchases are paid without a save (Studio has no real store).
local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Store = require(Shared.Config.Store)
local StoreCore = require(Shared.Core.StoreCore)
local Remotes = require(Shared.Net.Remotes)
local PlayerDataService = require(script.Parent.PlayerDataService)

local StoreService = {}

local function process(info: any): Enum.ProductPurchaseDecision
	local p = Players:GetPlayerByUserId(info.PlayerId)
	local pack = Store.byProductId[info.ProductId]
	if not p or not pack or not PlayerDataService.get(p) then
		return Enum.ProductPurchaseDecision.NotProcessedYet -- Roblox tries again later (e.g. next time they join)
	end
	local paid = false
	PlayerDataService.update(p, function(d)
		paid = StoreCore.grant(d, tostring(info.PurchaseId), pack.bananas)
	end)
	if RunService:IsStudio() or PlayerDataService.saveNow(p) then
		if paid then
			Remotes.get("Toast"):FireClient(p, ("+%d bananas! Thanks for your purchase."):format(pack.bananas))
		end
		return Enum.ProductPurchaseDecision.PurchaseGranted
	end
	return Enum.ProductPurchaseDecision.NotProcessedYet
end

function StoreService.init()
	MarketplaceService.ProcessReceipt = function(info)
		local ok, result = pcall(process, info)
		if ok then
			return result
		end
		warn("[Store] " .. tostring(result))
		return Enum.ProductPurchaseDecision.NotProcessedYet
	end
end

return StoreService
