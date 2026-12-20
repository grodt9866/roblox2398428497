--!strict
-- Banana packs bought with Robux (Kai, 2026-12-14: "make it so that you can buy coins with Robux").
-- Each pack is a Roblox Developer Product. productId 0 = not set up yet: Kai creates the products on the Creator
-- Hub (the game must be published first) and pastes each product's ID here. `robux` is only shown in the shop; the
-- real price is whatever is set on the Creator Hub, so keep them the same.
export type Pack = { id: string, name: string, bananas: number, robux: number, productId: number }

local packs: { Pack } = {
	{ id = "pack_small", name = "Banana Bunch", bananas = 1000, robux = 49, productId = 0 },
	{ id = "pack_medium", name = "Banana Crate", bananas = 3000, robux = 129, productId = 0 },
	{ id = "pack_large", name = "Banana Truck", bananas = 7500, robux = 249, productId = 0 },
	{ id = "pack_huge", name = "Banana Mountain", bananas = 20000, robux = 499, productId = 0 },
}

local byProductId: { [number]: Pack } = {}
for _, p in packs do
	if p.productId ~= 0 then
		byProductId[p.productId] = p
	end
end

return { packs = packs, byProductId = byProductId }
