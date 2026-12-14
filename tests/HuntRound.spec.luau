local Hunt = require("../src/ReplicatedStorage/Shared/Config/Hunt")
local HuntRound = require("../src/ReplicatedStorage/Shared/Core/HuntRound")
local Expect = require("./helpers/Expect")

local function rng()
	return 0.5
end

-- Run the round up to the start of the hunt with players {1,2,3}; returns the round and the time.
local function toHunt(players)
	local r = HuntRound.new(Hunt)
	local now = 0
	HuntRound.tick(r, now, players, rng)
	now += Hunt.intermission
	HuntRound.tick(r, now, players, rng)
	now += Hunt.headStart
	HuntRound.tick(r, now, players, rng)
	return r, now
end

return function(t)
	t.test("hunt_waits_for_min_players", function()
		local r = HuntRound.new(Hunt)
		HuntRound.tick(r, 0, { 1 }, rng)
		Expect.truthy(r.phase == "Waiting", r.phase)
		HuntRound.tick(r, 1, { 1, 2 }, rng)
		Expect.truthy(r.phase == "Intermission", r.phase)
		HuntRound.tick(r, 2, { 1 }, rng)
		Expect.truthy(r.phase == "Waiting", "drops back when a player leaves")
	end)
	t.test("hunt_full_cycle_phases_in_order", function()
		local seen = {}
		local r = HuntRound.new(Hunt)
		local now = 0
		for _ = 1, 400 do
			local ev = HuntRound.tick(r, now, { 1, 2, 3 }, rng)
			if ev then
				table.insert(seen, ev)
			end
			now += 1
		end
		local want = { "Intermission", "HeadStart", "Hunt", "Results", "Intermission" }
		for i, w in want do
			Expect.truthy(seen[i] == w, ("step %d: %s"):format(i, tostring(seen[i])))
		end
		-- the hunt lasted the full 2 minutes (nobody was caught)
		Expect.truthy(r.lastWinner == "Monkeys", tostring(r.lastWinner))
	end)
	t.test("hunt_monster_rotates_fairly", function()
		local r = HuntRound.new(Hunt)
		local picks = {}
		for _ = 1, 6 do
			table.insert(picks, HuntRound.pickMonster(r, { 1, 2, 3 }, rng))
		end
		for i = 2, #picks do
			Expect.truthy(picks[i] ~= picks[i - 1], "never the same monster twice in a row")
		end
		local count = {}
		for _, p in picks do
			count[p] = (count[p] or 0) + 1
		end
		Expect.truthy(count[1] == 2 and count[2] == 2 and count[3] == 2, "everyone gets two turns in six rounds")
	end)
	t.test("hunt_newcomer_not_monster_twice_in_a_row", function()
		local r = HuntRound.new(Hunt)
		local first = HuntRound.pickMonster(r, { 1 }, rng)
		Expect.truthy(HuntRound.pickMonster(r, { first, 9 }, rng) == 9, "the other player goes next")
	end)
	t.test("hunt_no_catch_during_headstart", function()
		local r = HuntRound.new(Hunt)
		HuntRound.tick(r, 0, { 1, 2 }, rng)
		HuntRound.tick(r, Hunt.intermission, { 1, 2 }, rng)
		Expect.truthy(r.phase == "HeadStart", r.phase)
		local victim = if r.monster == 1 then 2 else 1
		Expect.truthy(not HuntRound.catch(r, Hunt.intermission + 1, r.monster :: number, victim), "caged")
	end)
	t.test("hunt_catch_needs_grace_and_monster", function()
		local r, now = toHunt({ 1, 2, 3 })
		local m = r.monster :: number
		local victim = if m == 1 then 2 else 1
		local other = 6 - m - victim
		Expect.truthy(not HuntRound.catch(r, now + 0.2, m, victim), "grace after the cage opens")
		Expect.truthy(not HuntRound.catch(r, now + 2, other, victim), "only the monster catches")
		Expect.truthy(HuntRound.catch(r, now + 2, m, victim), "caught")
		Expect.truthy(HuntRound.role(r, victim) == "Spectator", HuntRound.role(r, victim))
		Expect.truthy(not HuntRound.catch(r, now + 3, m, victim), "can't be caught twice")
		Expect.truthy(r.phase == "Hunt", "one monkey still free")
	end)
	t.test("hunt_all_caught_monster_wins_early", function()
		local r, now = toHunt({ 1, 2, 3 })
		local m = r.monster :: number
		for id = 1, 3 do
			if id ~= m then
				HuntRound.catch(r, now + 2, m, id)
			end
		end
		Expect.truthy(r.phase == "Results" and r.lastWinner == "Monster", r.phase)
	end)
	t.test("hunt_timer_runs_out_monkeys_win", function()
		local r, now = toHunt({ 1, 2 })
		HuntRound.tick(r, now + Hunt.huntSeconds - 1, { 1, 2 }, rng)
		Expect.truthy(r.phase == "Hunt", "still hunting at 0:01")
		HuntRound.tick(r, now + Hunt.huntSeconds, { 1, 2 }, rng)
		Expect.truthy(r.phase == "Results" and r.lastWinner == "Monkeys", r.phase)
	end)
	t.test("hunt_monster_leaves_monkeys_win", function()
		local r, now = toHunt({ 1, 2, 3 })
		HuntRound.leave(r, r.monster :: number, now + 5)
		Expect.truthy(r.phase == "Results" and r.lastWinner == "Monkeys", r.phase)
	end)
	t.test("hunt_last_survivor_leaves_monster_wins", function()
		local r, now = toHunt({ 1, 2 })
		local victim = if r.monster == 1 then 2 else 1
		HuntRound.leave(r, victim, now + 5)
		Expect.truthy(r.phase == "Results" and r.lastWinner == "Monster", r.phase)
	end)
	t.test("hunt_join_midround_spectates", function()
		local r, now = toHunt({ 1, 2 })
		HuntRound.tick(r, now + 1, { 1, 2, 7 }, rng)
		Expect.truthy(HuntRound.role(r, 7) == "Spectator", HuntRound.role(r, 7))
		Expect.truthy(not HuntRound.catch(r, now + 3, r.monster :: number, 7), "not in the round")
	end)
	t.test("hunt_seconds_left_counts_down", function()
		local r, now = toHunt({ 1, 2 })
		Expect.near(HuntRound.secondsLeft(r, now + 30), Hunt.huntSeconds - 30, 1e-6)
	end)
	t.test("hunt_end_reason_recorded", function()
		local r, now = toHunt({ 1, 2 })
		HuntRound.leave(r, r.monster :: number, now + 1)
		Expect.truthy(r.lastReason == "monsterLeft", tostring(r.lastReason))
		local r2, now2 = toHunt({ 1, 2 })
		HuntRound.tick(r2, now2 + Hunt.huntSeconds, { 1, 2 }, rng)
		Expect.truthy(r2.lastReason == "timer", tostring(r2.lastReason))
	end)
	t.test("hunt_eliminated_survivor_is_out", function()
		local r, now = toHunt({ 1, 2, 3 })
		local m = r.monster :: number
		local a = if m == 1 then 2 else 1
		local b = 6 - m - a
		Expect.truthy(HuntRound.eliminate(r, now + 1, a), "reset/died counts as out")
		Expect.truthy(HuntRound.role(r, a) == "Spectator", "out")
		Expect.truthy(not HuntRound.eliminate(r, now + 1, m), "the monster can't be eliminated")
		HuntRound.eliminate(r, now + 2, b)
		Expect.truthy(r.phase == "Results" and r.lastWinner == "Monster" and r.lastReason == "caught", r.phase)
	end)
end
