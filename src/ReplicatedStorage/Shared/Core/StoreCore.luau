--!strict
-- Paying out a Robux purchase exactly once. Roblox can send the same receipt more than once (e.g. if a save failed),
-- so every purchase id we've paid is kept with the player's save.
local StoreCore = {}
StoreCore.KEEP = 50 -- remember this many recent purchases

function StoreCore.grant(d: any, purchaseId: string, bananas: number): boolean
	d.receipts = d.receipts or {}
	if table.find(d.receipts, purchaseId) then
		return false -- already paid
	end
	d.bananas += math.max(0, math.floor(bananas))
	table.insert(d.receipts, purchaseId)
	while #d.receipts > StoreCore.KEEP do
		table.remove(d.receipts, 1)
	end
	return true
end

return StoreCore
