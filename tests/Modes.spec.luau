local Modes = require("../src/ReplicatedStorage/Shared/Config/Modes")
local ModeVote = require("../src/ReplicatedStorage/Shared/Core/ModeVote")
local HighWater = require("../src/ReplicatedStorage/Shared/Config/HighWater")
local HighWaterRound = require("../src/ReplicatedStorage/Shared/Core/HighWaterRound")
local Rewards = require("../src/ReplicatedStorage/Shared/Core/Rewards")
local Arenas = require("../src/ReplicatedStorage/Shared/Config/Arenas")
local ArenaSchema = require("../src/ReplicatedStorage/Shared/Core/ArenaSchema")
local Expect = require("./helpers/Expect")

local function rng()
	return 0.5
end

-- run a High Water game forward to the given time, 0.1 s at a time
local function runTo(r, from, to)
	local t = from
	while t < to do
		t += 0.1
		HighWaterRound.tick(r, t)
	end
	return t
end

return function(t)
	t.test("vote_hunt_needs_two_players", function()
		local one = ModeVote.available(Modes.list, 1)
		Expect.truthy(table.find(one, "Hunt") == nil, "no Hunt alone")
		Expect.truthy(table.find(one, "Salvage") ~= nil and table.find(one, "HighWater") ~= nil, "solo modes")
		Expect.eq(#ModeVote.available(Modes.list, 2), 3)
		Expect.eq(#ModeVote.available(Modes.list, 0), 0)
	end)
	t.test("vote_most_votes_wins_and_change_vote", function()
		local v = ModeVote.new()
		local all = ModeVote.available(Modes.list, 3)
		ModeVote.cast(v, 1, "Salvage", all)
		ModeVote.cast(v, 2, "HighWater", all)
		ModeVote.cast(v, 3, "HighWater", all)
		Expect.eq(ModeVote.winner(v, all, rng, nil), "HighWater")
		ModeVote.cast(v, 3, "Salvage", all) -- changed their mind
		Expect.eq(ModeVote.counts(v).Salvage, 2)
		Expect.eq(ModeVote.winner(v, all, rng, nil), "Salvage")
		ModeVote.forget(v, 1)
		ModeVote.forget(v, 3)
		Expect.eq(ModeVote.winner(v, all, rng, nil), "HighWater")
	end)
	t.test("vote_rejects_unavailable_and_unknown", function()
		local v = ModeVote.new()
		local solo = ModeVote.available(Modes.list, 1)
		Expect.truthy(not ModeVote.cast(v, 1, "Hunt", solo), "Hunt not available alone")
		Expect.truthy(not ModeVote.cast(v, 1, "Nope", solo), "unknown mode")
		Expect.eq(ModeVote.counts(v).Hunt, nil)
	end)
	t.test("vote_no_votes_avoids_last_mode", function()
		local all = ModeVote.available(Modes.list, 4)
		for i = 0, 9 do
			local w = ModeVote.winner(ModeVote.new(), all, function()
				return i / 10
			end, "Hunt")
			Expect.truthy(w ~= "Hunt", "repeat avoided")
		end
		Expect.eq(ModeVote.winner(ModeVote.new(), { "Hunt" }, rng, "Hunt"), "Hunt")
		Expect.eq(ModeVote.winner(ModeVote.new(), {}, rng, nil), nil)
	end)
	t.test("vote_stale_vote_for_unavailable_mode_ignored", function()
		local v = ModeVote.new()
		ModeVote.cast(v, 1, "Hunt", ModeVote.available(Modes.list, 2))
		-- player 2 left: Hunt can't run any more
		local w = ModeVote.winner(v, ModeVote.available(Modes.list, 1), rng, nil)
		Expect.truthy(w ~= "Hunt", "stale Hunt vote can't start Hunt alone")
	end)

	t.test("highwater_tide_rises_each_round_to_seven", function()
		Expect.eq(HighWater.rounds, 7)
		local last = -math.huge
		for k = 1, 7 do
			local h = HighWaterRound.tideFor(HighWater, k)
			Expect.truthy(h > last, "tide rises in round " .. k)
			last = h
		end
		Expect.near(HighWaterRound.drownerDelay(HighWater, 1), 1.5, 1e-6)
		Expect.near(HighWaterRound.drownerDelay(HighWater, 7), 0.9, 1e-6)
	end)
	t.test("highwater_full_run_survivor_wins", function()
		local r = HighWaterRound.new(HighWater, { 1, 2 }, 0)
		Expect.eq(r.phase, "Intro")
		Expect.truthy(HighWaterRound.waterLevel(r, 0) < 0, "no water in the intro")
		local now = runTo(r, 0, HighWater.introSeconds + 0.05)
		Expect.eq(r.phase, "Round")
		Expect.eq(r.round, 1)
		-- player 2 falls in during round 2
		now = runTo(r, now, now + HighWater.roundSeconds + HighWater.breakSeconds + 1)
		Expect.eq(r.round, 2)
		Expect.truthy(not HighWaterRound.wet(r, now, 2, true), "just splashed")
		Expect.truthy(not HighWaterRound.wet(r, now + 1, 2, true), "still time to get out")
		Expect.truthy(HighWaterRound.wet(r, now + 2, 2, true), "taken")
		Expect.eq(HighWaterRound.aliveCount(r), 1)
		runTo(r, now, now + 400)
		Expect.eq(r.phase, "Results")
		Expect.eq(r.round, 7)
		local rounds, won = HighWaterRound.standing(r, 1)
		Expect.eq(rounds, 7)
		Expect.truthy(won, "player 1 won")
		local r2, won2 = HighWaterRound.standing(r, 2)
		Expect.eq(r2, 1)
		Expect.truthy(not won2, "player 2 lost")
	end)
	t.test("highwater_getting_out_resets_the_clock", function()
		local r = HighWaterRound.new(HighWater, { 1 }, 0)
		local now = runTo(r, 0, HighWater.introSeconds + 0.05)
		HighWaterRound.wet(r, now, 1, true)
		HighWaterRound.wet(r, now + 1.2, 1, false) -- climbed out in time
		Expect.truthy(not HighWaterRound.wet(r, now + 1.6, 1, true), "fresh splash")
		Expect.truthy(r.alive[1], "still in")
	end)
	t.test("highwater_everyone_out_ends_early_and_no_water_in_intro", function()
		local r = HighWaterRound.new(HighWater, { 1 }, 0)
		Expect.truthy(not HighWaterRound.wet(r, 1, 1, true), "intro is safe")
		Expect.truthy(not HighWaterRound.wet(r, 5, 1, true), "intro is safe")
		local now = runTo(r, 0, HighWater.introSeconds + 0.05)
		HighWaterRound.leave(r, 1)
		HighWaterRound.tick(r, now + 0.1)
		Expect.eq(r.phase, "Results")
		local rounds, won = HighWaterRound.standing(r, 1)
		Expect.eq(rounds, 0)
		Expect.truthy(not won, "left: no win")
	end)
	t.test("highwater_water_rises_smoothly_then_holds", function()
		local r = HighWaterRound.new(HighWater, { 1 }, 0)
		local now = runTo(r, 0, HighWater.introSeconds + 0.05)
		local start = HighWaterRound.waterLevel(r, now)
		local mid = HighWaterRound.waterLevel(r, now + HighWater.roundSeconds * HighWater.riseShare / 2)
		local full = HighWaterRound.waterLevel(r, now + HighWater.roundSeconds * 0.9)
		Expect.truthy(start < mid and mid < full, "rising")
		Expect.near(full, HighWater.tideStart, 1e-6)
	end)
	t.test("rewards_highwater_and_salvage", function()
		Expect.eq(Rewards.forHighWater(0, false), Rewards.PLAYED)
		Expect.eq(Rewards.forHighWater(7, true), Rewards.PLAYED + 7 * Rewards.PER_ROUND + Rewards.HIGH_WATER_WIN)
		Expect.truthy(Rewards.forHighWater(1e6, true) <= Rewards.MAX, "capped")
		Expect.eq(Rewards.forSalvage(-5), 0)
		Expect.eq(Rewards.forSalvage(1e9), Rewards.MAX)
	end)
	t.test("maps_every_mode_has_maps", function()
		local hunt, water = 0, 0
		for _, a in Arenas.list do
			local ok, why = ArenaSchema.validate(a)
			Expect.truthy(ok, a.id .. ": " .. tostring(why))
			if a.mode == "HighWater" then
				water += 1
				local floats = 0
				for _, b in a.blocks do
					if b.kind == "float" then
						floats += 1
					end
				end
				Expect.truthy(floats >= 6, a.id .. " has floating crates")
			else
				hunt += 1
			end
		end
		Expect.truthy(hunt >= 4, "Hunt arenas (plus The Depot)")
		Expect.truthy(water >= 2, "High Water maps")
	end)
	t.test("maps_highwater_rejects_flooded_layout", function()
		local a = Arenas.byId.stormdock
		local bad = table.clone(a)
		bad.blocks = {}
		Expect.truthy(not ArenaSchema.validate(bad), "no dry ground")
		bad = table.clone(a)
		bad.spawns = table.clone(a.spawns)
		bad.spawns[1] = a.spawns[1] - a.spawns[1] + a.spawns[2] * 0 -- (0,0,0): under the first tide
		Expect.truthy(not ArenaSchema.validate(bad), "spawn under water")
	end)
end
