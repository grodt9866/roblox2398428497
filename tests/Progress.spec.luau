local Cosmetics = require("../src/ReplicatedStorage/Shared/Config/Cosmetics")
local PlayerDataCore = require("../src/ReplicatedStorage/Shared/Core/PlayerDataCore")
local Rewards = require("../src/ReplicatedStorage/Shared/Core/Rewards")
local Shop = require("../src/ReplicatedStorage/Shared/Core/Shop")
local Expect = require("./helpers/Expect")

return function(t)
	t.test("data_default_owns_free_items", function()
		local d = PlayerDataCore.default()
		Expect.truthy(d.bananas == 0 and d.wins == 0, "starts empty")
		Expect.truthy(d.owned[Cosmetics.defaultFur] and d.equipped.fur == Cosmetics.defaultFur, "free fur owned+worn")
		Expect.truthy(d.equipped.hat == "none", d.equipped.hat)
		Expect.truthy(not d.seenTutorial, "tutorial not seen")
	end)
	t.test("data_sanitize_survives_garbage", function()
		for _, raw in { nil, 5, "x", { bananas = "lots" }, { owned = 3, equipped = { fur = 9 } } } do
			local d = PlayerDataCore.sanitize(raw)
			Expect.truthy(type(d.bananas) == "number" and d.owned[Cosmetics.defaultFur], "usable")
		end
	end)
	t.test("data_sanitize_keeps_good_values_and_drops_unknown", function()
		local d = PlayerDataCore.sanitize({
			version = 1,
			bananas = 120.7,
			wins = 3,
			owned = { fur_ginger = true, hacked_item = true },
			equipped = { fur = "fur_ginger", hat = "hat_party" }, -- hat not owned
			seenTutorial = true,
			settings = { thirdPerson = true, sensitivity = 99 },
		})
		Expect.truthy(d.bananas == 120 and d.wins == 3, "numbers kept (whole)")
		Expect.truthy(d.owned.fur_ginger and not d.owned.hacked_item, "unknown items dropped")
		Expect.truthy(d.equipped.fur == "fur_ginger", "owned fur stays equipped")
		Expect.truthy(d.equipped.hat == "none", "unowned hat unequipped")
		Expect.truthy(d.seenTutorial and d.settings.thirdPerson, "flags kept")
		Expect.lte(d.settings.sensitivity, 2)
	end)
	t.test("data_sanitize_clamps_negative_and_huge", function()
		local d = PlayerDataCore.sanitize({ bananas = -50, wins = 1e12 })
		Expect.truthy(d.bananas == 0, "no negative bananas")
		Expect.lte(d.wins, PlayerDataCore.MAX_COUNT)
	end)
	t.test("rewards_survivor_win_beats_early_catch", function()
		local win = Rewards.forRound({ role = "Survivor", won = true, catches = 0, survivedSeconds = 120 })
		local early = Rewards.forRound({ role = "Survivor", won = false, catches = 0, survivedSeconds = 10 })
		local late = Rewards.forRound({ role = "Survivor", won = false, catches = 0, survivedSeconds = 100 })
		Expect.gte(win, late + 1)
		Expect.gte(late, early + 1)
		Expect.gte(early, 1) -- everyone who played gets something
	end)
	t.test("rewards_monster_paid_per_catch_and_win", function()
		local none = Rewards.forRound({ role = "Monster", won = false, catches = 0, survivedSeconds = 0 })
		local two = Rewards.forRound({ role = "Monster", won = false, catches = 2, survivedSeconds = 0 })
		local all = Rewards.forRound({ role = "Monster", won = true, catches = 3, survivedSeconds = 0 })
		Expect.gte(two, none + 1)
		Expect.gte(all, two + 1)
		Expect.lte(Rewards.forRound({ role = "Monster", won = true, catches = 1000, survivedSeconds = 0 }), Rewards.MAX)
	end)
	t.test("shop_buy_and_equip", function()
		local d = PlayerDataCore.default()
		local item = Cosmetics.byId.hat_party
		local ok, why = Shop.buy(d, "hat_party")
		Expect.truthy(not ok and why == "Not enough bananas", tostring(why))
		d.bananas = item.price + 5
		ok = Shop.buy(d, "hat_party")
		Expect.truthy(ok and d.bananas == 5 and d.owned.hat_party, "bought")
		ok, why = Shop.buy(d, "hat_party")
		Expect.truthy(not ok and why == "Already yours", tostring(why))
		Expect.truthy(Shop.equip(d, "hat_party") and d.equipped.hat == "hat_party", "equipped")
		Expect.truthy(Shop.equip(d, "none") and d.equipped.hat == "none", "hat off")
	end)
	t.test("shop_rejects_unknown_and_unowned", function()
		local d = PlayerDataCore.default()
		d.bananas = 1e6
		Expect.truthy(not Shop.buy(d, "free_robux"), "unknown item")
		Expect.truthy(not Shop.equip(d, "fur_ginger"), "can't wear what you don't own")
		Expect.truthy(d.bananas == 1e6, "nothing spent")
	end)
	t.test("cosmetics_catalog_is_valid", function()
		local seen = {}
		for _, c in Cosmetics.items do
			Expect.truthy(not seen[c.id], "duplicate id " .. c.id)
			seen[c.id] = true
			Expect.truthy(c.kind == "fur" or c.kind == "hat", c.id)
			Expect.truthy(type(c.price) == "number" and c.price >= 0, c.id)
			Expect.truthy(type(c.name) == "string" and #c.name > 0, c.id)
		end
		Expect.truthy(Cosmetics.byId[Cosmetics.defaultFur].price == 0, "default fur is free")
	end)
	t.test("data_lock_states", function()
		Expect.truthy(PlayerDataCore.lockState(nil, "A", 1000) == "free", "new player")
		Expect.truthy(PlayerDataCore.lockState({ bananas = 1 }, "A", 1000) == "free", "old save, no lock")
		Expect.truthy(PlayerDataCore.lockState({ _lock = { job = "A", at = 990 } }, "A", 1000) == "mine", "ours")
		Expect.truthy(PlayerDataCore.lockState({ _lock = { job = "B", at = 990 } }, "A", 1000) == "held", "other server")
		Expect.truthy(
			PlayerDataCore.lockState({ _lock = { job = "B", at = 1000 - PlayerDataCore.LOCK_STALE - 1 } }, "A", 1000) == "free",
			"stale lock (crashed server) can be taken"
		)
		Expect.truthy(PlayerDataCore.lockState({ _lock = "junk" }, "A", 1000) == "free", "broken lock")
	end)
	t.test("data_sanitize_ignores_lock_field", function()
		local d = PlayerDataCore.sanitize({ bananas = 5, _lock = { job = "B", at = 1 } }) :: any
		Expect.truthy(d.bananas == 5 and d._lock == nil, "lock not part of data")
	end)
end
