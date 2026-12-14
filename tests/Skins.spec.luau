local Cosmetics = require("../src/ReplicatedStorage/Shared/Config/Cosmetics")
local Store = require("../src/ReplicatedStorage/Shared/Config/Store")
local StoreCore = require("../src/ReplicatedStorage/Shared/Core/StoreCore")
local PlayerDataCore = require("../src/ReplicatedStorage/Shared/Core/PlayerDataCore")
local Expect = require("./helpers/Expect")

local MATERIALS = { Neon = true, Snow = true, DiamondPlate = true, Glass = true, Foil = true, Basalt = true, ForceField = true }
local EFFECTS = { sparkle = true, fire = true, glow = true, smoke = true }
local PATTERNS = { stripes = true, spots = true, patches = true }

return function(t)
	t.test("skins_crazy_ones_cost_a_lot_and_plain_ones_dont", function()
		local crazy = 0
		for _, it in Cosmetics.items do
			if it.kind == "fur" then
				if it.crazy then
					crazy += 1
					Expect.truthy(it.price >= 3000, it.id)
					Expect.truthy((it.effects and #it.effects > 0) or it.rainbow, it.id .. " has an effect")
				else
					Expect.truthy(it.price <= 600, it.id .. " is an everyday skin")
				end
			end
		end
		Expect.truthy(crazy >= 8, "plenty of crazy skins")
	end)
	t.test("skins_use_known_materials_effects_patterns", function()
		for _, it in Cosmetics.items do
			if it.kind == "fur" then
				Expect.truthy(not it.material or MATERIALS[it.material], it.id)
				for _, e in it.effects or {} do
					Expect.truthy(EFFECTS[e], it.id .. " " .. e)
				end
				if it.pattern then
					Expect.truthy(PATTERNS[it.pattern.kind] and #it.pattern.colors > 0, it.id)
				end
			end
		end
	end)
	t.test("store_pays_each_purchase_once", function()
		local d = PlayerDataCore.default()
		Expect.truthy(StoreCore.grant(d, "abc", 1000), "first")
		Expect.truthy(not StoreCore.grant(d, "abc", 1000), "repeat")
		Expect.eq(d.bananas, 1000)
		for i = 1, 60 do
			StoreCore.grant(d, "p" .. i, 1)
		end
		Expect.eq(#d.receipts, StoreCore.KEEP)
		local back = PlayerDataCore.sanitize(d)
		Expect.eq(#back.receipts, StoreCore.KEEP)
		Expect.truthy(not StoreCore.grant(back, "p60", 1), "remembered after a save")
	end)
	t.test("store_packs_are_sane", function()
		Expect.truthy(#Store.packs >= 3, "packs")
		for _, p in Store.packs do
			Expect.truthy(p.bananas > 0 and p.robux > 0, p.id)
		end
	end)
end
