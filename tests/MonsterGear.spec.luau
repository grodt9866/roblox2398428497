local MonsterGear = require("../src/ReplicatedStorage/Shared/Config/MonsterGear")
local MonsterAttacks = require("../src/ReplicatedStorage/Shared/Core/MonsterAttacks")
local Progression = require("../src/ReplicatedStorage/Shared/Core/Progression")
local PlayerDataCore = require("../src/ReplicatedStorage/Shared/Core/PlayerDataCore")
local Shop = require("../src/ReplicatedStorage/Shared/Core/Shop")
local Cosmetics = require("../src/ReplicatedStorage/Shared/Config/Cosmetics")
local Expect = require("./helpers/Expect")

return function(t)
	t.test("progression_levels_and_ranks", function()
		Expect.eq(Progression.level(0), 1)
		Expect.eq(Progression.level(99), 1)
		Expect.eq(Progression.level(100), 2)
		Expect.eq(Progression.level(100 + 150), 3)
		local _, into, need = Progression.level(120)
		Expect.eq(into, 20)
		Expect.eq(need, 150)
		Expect.eq(Progression.level(1e9), Progression.MAX_LEVEL)
		Expect.eq(Progression.rank(1).name, "Sprout")
		Expect.eq(Progression.rank(3).name, "Climber")
		Expect.eq(Progression.rank(30).name, "Jungle Legend")
	end)
	t.test("progression_grant_pays_bananas_and_xp_and_levels_up", function()
		local d = PlayerDataCore.default()
		local xp, up = Progression.grant(d, 10)
		Expect.eq(xp, 40)
		Expect.eq(d.bananas, 10)
		Expect.eq(up, nil)
		local _, up2 = Progression.grant(d, 40)
		Expect.eq(up2, 2)
		local xp3 = Progression.grant(d, 0) -- playing alone still gives XP
		Expect.eq(xp3, Progression.PER_GAME)
	end)
	t.test("gear_weapons_trade_off_and_stay_in_limits", function()
		local bare = MonsterGear.stats("mw_claws")
		Expect.eq(bare.catchRadius, MonsterGear.base.catchRadius)
		local hooks = MonsterGear.stats("mw_hooks")
		Expect.truthy(hooks.catchRadius > bare.catchRadius and hooks.lungeCooldown > bare.lungeCooldown, "hooks trade")
		for _, it in MonsterGear.items do
			if it.kind == "mweapon" then
				local s = MonsterGear.stats(it.id)
				-- the lunge must stay under the movement guard's fling cap (45) with the 16 up-hop
				Expect.truthy(math.sqrt(s.lungeSpeed ^ 2 + 16 ^ 2) < 45, it.id)
				Expect.truthy(s.catchRadius >= 3 and s.catchRadius <= 7, it.id)
			end
		end
		Expect.eq(MonsterGear.stats("nope").catchRadius, MonsterGear.base.catchRadius)
	end)
	t.test("attacks_cooldowns_and_level_locks", function()
		local s = MonsterAttacks.new(1, "mw_spikes")
		Expect.truthy(MonsterAttacks.use(s, "lunge", 0), "first lunge")
		Expect.truthy(not MonsterAttacks.use(s, "lunge", 1), "on cooldown")
		Expect.truthy(MonsterAttacks.use(s, "lunge", s.stats.lungeCooldown + 0.01), "ready again")
		Expect.truthy(MonsterAttacks.use(s, "roar", 0), "roar at level 1")
		Expect.eq(MonsterAttacks.readyIn(s, "snare", 0), math.huge) -- needs level 5
		Expect.truthy(not MonsterAttacks.use(s, "snare", 0), "locked")
		Expect.truthy(not MonsterAttacks.use(s, "fly", 0), "unknown")
		local high = MonsterAttacks.new(5, nil)
		Expect.truthy(MonsterAttacks.use(high, "snare", 0), "unlocked at 5")
	end)
	t.test("shop_buys_monster_gear_with_level_lock", function()
		local d = PlayerDataCore.default()
		d.bananas = 5000
		local ok, why = Shop.buy(d, "mskin_void") -- needs level 8
		Expect.truthy(not ok and why and why:find("level"), "locked")
		Expect.truthy(Shop.buy(d, "mskin_moss"), "moss")
		Expect.truthy(Shop.equip(d, "mskin_moss"), "equip skin")
		Expect.eq(d.equipped.mskin, "mskin_moss")
		Expect.eq(d.equipped.fur, Cosmetics.defaultFur) -- monkey look untouched
		d.xp = 1e6
		Expect.truthy(Shop.buy(d, "mw_chains"), "chains")
		Shop.equip(d, "mw_chains")
		Expect.eq(d.equipped.mweapon, "mw_chains")
		d.bananas = 1e6
		Expect.truthy(Shop.buy(d, "fur_legend"), "monkey skin at high level")
	end)
	t.test("sanitize_keeps_gear_and_xp_and_drops_bad", function()
		local d = PlayerDataCore.sanitize({
			xp = 500,
			owned = { mskin_ember = true, mw_bell = true, mw_fake = true },
			equipped = { mskin = "mskin_ember", mweapon = "mw_hooks" }, -- hooks not owned
		})
		Expect.eq(d.xp, 500)
		Expect.truthy(d.owned.mskin_ember and d.owned.mw_bell and not d.owned.mw_fake, "owned")
		Expect.eq(d.equipped.mskin, "mskin_ember")
		Expect.eq(d.equipped.mweapon, MonsterGear.defaultWeapon)
		local fresh = PlayerDataCore.sanitize(nil)
		Expect.truthy(fresh.owned[MonsterGear.defaultSkin] and fresh.owned[MonsterGear.defaultWeapon], "defaults owned")
	end)
	t.test("every_shop_item_id_is_unique", function()
		local seen = {}
		for _, list in { Cosmetics.items, MonsterGear.items } do
			for _, it in list do
				Expect.truthy(not seen[it.id], it.id)
				seen[it.id] = true
			end
		end
	end)
	t.test("every_weapon_has_a_catch_style", function()
		local known = { burst = true, smash = true, snip = true, chop = true, gulp = true, yank = true }
		local styles = {}
		for _, it in MonsterGear.items do
			if it.kind == "mweapon" then
				Expect.truthy(it.style and known[it.style], it.id)
				styles[it.style :: string] = true
			end
		end
		for s in known do
			Expect.truthy(styles[s], "some weapon uses " .. s)
		end
	end)
end
