--!strict
-- The Hunt round (GDD §4.2; Kai, 2026-12-12: the main game). Pure state machine, ticked by HuntService.
-- Waiting -> Intermission -> HeadStart (monster caged) -> Hunt (2 min) -> Results -> Intermission ...
-- The monster wins by catching every monkey; the monkeys win if anyone is free when the timer ends.
export type Phase = "Waiting" | "Intermission" | "HeadStart" | "Hunt" | "Results"
export type Role = "Monster" | "Survivor" | "Spectator"
export type Round = {
	cfg: any,
	phase: Phase,
	phaseEnds: number,
	graceUntil: number,
	monster: number?,
	alive: { [number]: boolean },
	waits: { [number]: number }, -- rounds each player has waited since last being the monster
	lastMonster: number?,
	lastWinner: ("Monster" | "Monkeys")?,
	-- why the last round ended: everyone caught, the timer ran out, or the other side left (no win bonus for those)
	lastReason: ("caught" | "timer" | "monsterLeft" | "survivorsLeft")?,
}

local HuntRound = {}

function HuntRound.new(cfg: any): Round
	return {
		cfg = cfg,
		phase = "Waiting",
		phaseEnds = 0,
		graceUntil = 0,
		monster = nil,
		alive = {},
		waits = {},
		lastMonster = nil,
		lastWinner = nil,
		lastReason = nil,
	}
end

-- Fair rotation: whoever has waited longest; never the same player twice in a row if anyone else is there.
-- Players in `optOut` ("don't pick me") are skipped unless everyone opted out.
function HuntRound.pickMonster(r: Round, players: { number }, rng: () -> number, optOut: { [number]: boolean }?): number
	local pool = players
	if optOut then
		local willing = {}
		for _, id in players do
			if not optOut[id] then
				table.insert(willing, id)
			end
		end
		if #willing > 0 then
			pool = willing
		end
	end
	local best: { number } = {}
	local bestWait = -1
	for _, id in pool do
		if not (id == r.lastMonster and #pool > 1) then
			local w = r.waits[id] or 0
			if w > bestWait then
				best, bestWait = { id }, w
			elseif w == bestWait then
				table.insert(best, id)
			end
		end
	end
	table.sort(best)
	local pick = best[math.clamp(math.floor(rng() * #best) + 1, 1, #best)]
	for _, id in players do
		r.waits[id] = if id == pick then 0 else (r.waits[id] or 0) + 1
	end
	r.lastMonster = pick
	return pick
end

local function finish(r: Round, now: number, winner: "Monster" | "Monkeys", reason: any)
	r.lastReason = reason
	r.phase = "Results"
	r.phaseEnds = now + r.cfg.results
	r.lastWinner = winner
	r.monster = nil
	r.alive = {}
end

local function anyAlive(r: Round): boolean
	return next(r.alive) ~= nil
end

-- Advance the round. Returns the new phase's name when the phase changed this tick.
function HuntRound.tick(r: Round, now: number, players: { number }, rng: () -> number, optOut: { [number]: boolean }?): Phase?
	local cfg = r.cfg
	if r.phase == "Waiting" then
		if #players >= cfg.minPlayers then
			r.phase, r.phaseEnds = "Intermission", now + cfg.intermission
			return r.phase
		end
	elseif r.phase == "Intermission" then
		if #players < cfg.minPlayers then
			r.phase = "Waiting"
			return r.phase
		elseif now >= r.phaseEnds then
			r.monster = HuntRound.pickMonster(r, players, rng, optOut)
			r.alive = {}
			for _, id in players do
				if id ~= r.monster then
					r.alive[id] = true
				end
			end
			r.phase, r.phaseEnds = "HeadStart", now + cfg.headStart
			return r.phase
		end
	elseif r.phase == "HeadStart" then
		if now >= r.phaseEnds then
			r.phase, r.phaseEnds = "Hunt", now + cfg.huntSeconds
			r.graceUntil = now + cfg.graceAfterRelease
			return r.phase
		end
	elseif r.phase == "Hunt" then
		if now >= r.phaseEnds then
			finish(r, now, "Monkeys", "timer")
			return r.phase
		end
	elseif r.phase == "Results" then
		if now >= r.phaseEnds then
			r.phase = "Waiting"
			return HuntRound.tick(r, now, players, rng, optOut) or r.phase
		end
	end
	return nil
end

-- The monster touched a monkey. True if that counts as a catch.
function HuntRound.catch(r: Round, now: number, monsterId: number, victimId: number): boolean
	if r.phase ~= "Hunt" or now < r.graceUntil or monsterId ~= r.monster or not r.alive[victimId] then
		return false
	end
	r.alive[victimId] = nil
	if not anyAlive(r) then
		finish(r, now, "Monster", "caught")
	end
	return true
end

-- A monkey dropped out without being caught (pressed Reset, or died some other way). They're out of the round.
function HuntRound.eliminate(r: Round, now: number, id: number): boolean
	if (r.phase ~= "HeadStart" and r.phase ~= "Hunt") or not r.alive[id] then
		return false
	end
	r.alive[id] = nil
	if not anyAlive(r) then
		finish(r, now, "Monster", "caught")
	end
	return true
end

-- A player left the server.
function HuntRound.leave(r: Round, id: number, now: number)
	r.waits[id] = nil
	if r.phase ~= "HeadStart" and r.phase ~= "Hunt" then
		return
	end
	if id == r.monster then
		finish(r, now, "Monkeys", "monsterLeft")
	elseif r.alive[id] then
		r.alive[id] = nil
		if not anyAlive(r) then
			finish(r, now, "Monster", "survivorsLeft")
		end
	end
end

function HuntRound.role(r: Round, id: number): Role
	if id == r.monster then
		return "Monster"
	elseif r.alive[id] then
		return "Survivor"
	end
	return "Spectator"
end

function HuntRound.secondsLeft(r: Round, now: number): number
	return math.max(0, r.phaseEnds - now)
end

-- How many monkeys are still free.
function HuntRound.survivors(r: Round): number
	local n = 0
	for _ in r.alive do
		n += 1
	end
	return n
end

return HuntRound
