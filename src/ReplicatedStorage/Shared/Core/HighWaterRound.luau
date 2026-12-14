--!strict
-- High Water (GDD §4.3): 7 rounds, the tide rises each round, a monkey who stays in the water too long is taken
-- by the Drowner. Pure state machine, ticked by HighWaterService.
-- Intro -> Round 1 -> Break -> Round 2 ... -> Round 7 -> Results. Everyone out also ends it.
export type Phase = "Intro" | "Round" | "Break" | "Results"
export type Run = {
	cfg: any,
	phase: Phase,
	round: number,
	phaseStarted: number,
	phaseEnds: number,
	alive: { [number]: boolean },
	outRound: { [number]: number }, -- the round each player was taken in
	wetSince: { [number]: number },
	players: { number },
}

local HighWaterRound = {}

function HighWaterRound.new(cfg: any, players: { number }, now: number): Run
	local alive = {}
	for _, id in players do
		alive[id] = true
	end
	return {
		cfg = cfg,
		phase = "Intro",
		round = 0,
		phaseStarted = now,
		phaseEnds = now + cfg.introSeconds,
		alive = alive,
		outRound = {},
		wetSince = {},
		players = table.clone(players),
	}
end

-- Water height the tide settles at in round k (round 0 = before the first round: below the floor).
function HighWaterRound.tideFor(cfg: any, k: number): number
	if k <= 0 then
		return -1
	end
	return cfg.tideStart + (math.min(k, cfg.rounds) - 1) * cfg.tidePerRound
end

-- Seconds in the water before the Drowner arrives, getting faster each round.
function HighWaterRound.drownerDelay(cfg: any, k: number): number
	local t = if cfg.rounds > 1 then math.clamp((k - 1) / (cfg.rounds - 1), 0, 1) else 1
	return cfg.drownerFirst + (cfg.drownerLast - cfg.drownerFirst) * t
end

-- Current water height: during a round it rises from last round's level to this round's.
function HighWaterRound.waterLevel(r: Run, now: number): number
	local cfg = r.cfg
	if r.phase == "Intro" then
		return HighWaterRound.tideFor(cfg, 0)
	elseif r.phase == "Round" then
		local from, to = HighWaterRound.tideFor(cfg, r.round - 1), HighWaterRound.tideFor(cfg, r.round)
		if r.round == 1 then
			from = 0
		end
		local rise = cfg.roundSeconds * cfg.riseShare
		local t = math.clamp((now - r.phaseStarted) / rise, 0, 1)
		return from + (to - from) * t
	end
	return HighWaterRound.tideFor(cfg, r.round)
end

function HighWaterRound.aliveCount(r: Run): number
	local n = 0
	for _ in r.alive do
		n += 1
	end
	return n
end

local function toResults(r: Run, now: number)
	r.phase, r.phaseStarted, r.phaseEnds = "Results", now, now + r.cfg.resultsSeconds
	r.wetSince = {}
end

-- Advance the run. Returns the new phase when it changed.
function HighWaterRound.tick(r: Run, now: number): Phase?
	if r.phase == "Results" then
		return nil
	end
	if r.phase ~= "Intro" and HighWaterRound.aliveCount(r) == 0 then
		toResults(r, now)
		return r.phase
	end
	if now < r.phaseEnds then
		return nil
	end
	if r.phase == "Intro" or r.phase == "Break" then
		r.round += 1
		r.phase, r.phaseStarted, r.phaseEnds = "Round", now, now + r.cfg.roundSeconds
	elseif r.phase == "Round" then
		if r.round >= r.cfg.rounds then
			toResults(r, now)
		else
			r.phase, r.phaseStarted, r.phaseEnds = "Break", now, now + r.cfg.breakSeconds
		end
	end
	return r.phase
end

-- Report whether a monkey is in the water. True when the Drowner takes them this call.
-- Getting out before the delay (climbing out, or a teammate's help) resets the clock.
function HighWaterRound.wet(r: Run, now: number, id: number, inWater: boolean): boolean
	if not r.alive[id] or (r.phase ~= "Round" and r.phase ~= "Break") then
		r.wetSince[id] = nil
		return false
	end
	if not inWater then
		r.wetSince[id] = nil
		return false
	end
	local since = r.wetSince[id]
	if not since then
		r.wetSince[id] = now
		return false
	end
	if now - since >= HighWaterRound.drownerDelay(r.cfg, r.round) then
		r.alive[id] = nil
		r.wetSince[id] = nil
		r.outRound[id] = r.round
		return true
	end
	return false
end

-- A player left or dropped out (e.g. pressed Reset).
function HighWaterRound.leave(r: Run, id: number)
	if r.alive[id] then
		r.alive[id] = nil
		r.outRound[id] = math.max(0, r.round - 1)
	end
	r.wetSince[id] = nil
end

-- Rounds a player fully survived, and whether they won (still in after the last round).
function HighWaterRound.standing(r: Run, id: number): (number, boolean)
	if r.alive[id] then
		local done = if r.phase == "Results" then r.round else math.max(0, r.round - 1)
		return done, r.phase == "Results" and r.round >= r.cfg.rounds
	end
	return math.max(0, (r.outRound[id] or 1) - 1), false
end

return HighWaterRound
