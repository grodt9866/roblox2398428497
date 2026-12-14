local Cosmetics = require("../src/ReplicatedStorage/Shared/Config/Cosmetics")
local Store = require("../src/ReplicatedStorage/Shared/Config/Store")
local StoreCore = require("../src/ReplicatedStorage/Shared/Core/StoreCore")
local PlayerDataCore = require("../src/ReplicatedStorage/Shared/Core/PlayerDataCore")
local MonkeyAbilities = require("../src/ReplicatedStorage/Shared/Config/MonkeyAbilities")
local Shop = require("../src/ReplicatedStorage/Shared/Core/Shop")
local Modes = require("../src/ReplicatedStorage/Shared/Config/Modes")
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
	t.test("abilities_are_expensive_with_long_cooldowns", function()
		Expect.truthy(#MonkeyAbilities.list >= 4, "several")
		for _, a in MonkeyAbilities.list do
			Expect.truthy(a.price >= 2500, a.id .. " is expensive")
			Expect.truthy(a.cooldown == 0 or a.cooldown >= 30, a.id .. " has a long cooldown")
		end
		Expect.truthy(MonkeyAbilities.tuning.dashScale <= 1.35, "dash is mild")
	end)
	t.test("abilities_buy_equip_and_survive_a_save", function()
		local d = PlayerDataCore.default()
		d.bananas = 10000
		local ok, why = Shop.buy(d, "ab_dash") -- needs level 2
		Expect.truthy(not ok and why and why:find("level"), "locked")
		d.xp = 1e6
		Expect.truthy(Shop.buy(d, "ab_dash"), "bought")
		Expect.truthy(Shop.equip(d, "ab_dash"), "equipped")
		Expect.eq(d.equipped.ability, "ab_dash")
		local back = PlayerDataCore.sanitize(d)
		Expect.eq(back.equipped.ability, "ab_dash")
		Expect.eq(PlayerDataCore.sanitize({ equipped = { ability = "ab_life" } }).equipped.ability, "none")
	end)
	t.test("every_mode_needs_two_real_players", function()
		for _, m in Modes.list do
			Expect.eq(m.minPlayers, 2)
		end
	end)
end
