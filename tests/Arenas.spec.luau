local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Arenas = require("../src/ReplicatedStorage/Shared/Config/Arenas")
local ArenaSchema = require("../src/ReplicatedStorage/Shared/Core/ArenaSchema")
local Hunt = require("../src/ReplicatedStorage/Shared/Config/Hunt")
local HuntRound = require("../src/ReplicatedStorage/Shared/Core/HuntRound")
local Sonar = require("../src/ReplicatedStorage/Shared/Core/Sonar")
local Expect = require("./helpers/Expect")

local function rng()
	return 0.5
end

return function(t)
	t.test("arenas_all_valid", function()
		Expect.truthy(#Arenas.list >= 2, "at least two new arenas")
		for _, a in Arenas.list do
			local ok, why = ArenaSchema.validate(a)
			Expect.truthy(ok, a.id .. ": " .. tostring(why))
		end
	end)
	t.test("arenas_schema_rejects_bad", function()
		local a = Arenas.list[1]
		local bad = table.clone(a)
		bad.spawns = { a.spawns[1] }
		Expect.truthy(not ArenaSchema.validate(bad), "too few spawns")
		bad = table.clone(a)
		bad.monsterSpawn = a.spawns[1] + Vec.new(1, 0, 0)
		Expect.truthy(not ArenaSchema.validate(bad), "monster too close to survivors")
		bad = table.clone(a)
		bad.spawns = table.clone(a.spawns)
		bad.spawns[1] = Vec.new(a.size.X, 0, 0)
		Expect.truthy(not ArenaSchema.validate(bad), "spawn outside the map")
	end)
	t.test("arenas_rotation_never_repeats", function()
		local ids = { "depot", "greenhouse", "rooftops" }
		local last = nil
		for _ = 1, 20 do
			local pick = ArenaSchema.pickNext(ids, last, rng)
			Expect.truthy(pick ~= last, "same arena twice in a row")
			last = pick
		end
		Expect.truthy(ArenaSchema.pickNext({ "depot" }, "depot", rng) == "depot", "only one arena")
	end)
	t.test("hunt_optout_respected", function()
		local r = HuntRound.new(Hunt)
		for _ = 1, 10 do
			local m = HuntRound.pickMonster(r, { 1, 2, 3 }, rng, { [1] = true, [2] = true })
			Expect.truthy(m == 3, "only player 3 wants to be the monster")
			r.lastMonster = nil
		end
		local m = HuntRound.pickMonster(r, { 1, 2 }, rng, { [1] = true, [2] = true })
		Expect.truthy(m == 1 or m == 2, "everyone opted out: someone still has to be it")
	end)
	t.test("sonar_decoy_shows_as_ping", function()
		local sn = Sonar.new()
		Sonar.decoy(sn, Vec.new(50, 0, 0), 9)
		local pings = Sonar.pulse(sn, 10, {}, rng, Hunt)
		Expect.truthy(#pings == 1 and pings[1].id == 0, "decoy pinged")
		Expect.truthy(#Sonar.pulse(sn, 10 + Hunt.sonarWindow + 1, {}, rng, Hunt) == 0, "old decoy gone")
	end)
end
