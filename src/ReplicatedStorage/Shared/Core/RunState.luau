--!strict
-- Salvage run flow (ARCH §8): Intro (5 s) → Active (timer) → Results.
-- Early extraction: every player stands at the hub and has voted there.
export type Run = {
	phase: "Intro" | "Active" | "Results",
	introEndsAt: number,
	endsAt: number,
	votes: { [number]: boolean },
	atHub: { [number]: boolean },
	pool: number,
	perPlayer: { [number]: number },
}

local INTRO = 5

local RunState = {}

function RunState.new(runSeconds: number, now: number): Run
	return {
		phase = "Intro",
		introEndsAt = now + INTRO,
		endsAt = now + INTRO + runSeconds,
		votes = {},
		atHub = {},
		pool = 0,
		perPlayer = {},
	}
end

function RunState.tick(run: Run, now: number, playersAtHub: { number }, allPlayers: { number })
	run.atHub = {}
	for _, u in playersAtHub do
		run.atHub[u] = true
	end
	for u in run.votes do -- leaving the hub (or the game) cancels your vote
		if not run.atHub[u] or not table.find(allPlayers, u) then
			run.votes[u] = nil
		end
	end
	if run.phase == "Intro" and now >= run.introEndsAt then
		run.phase = "Active"
	end
	if run.phase ~= "Active" then
		return
	end
	if now >= run.endsAt then
		run.phase = "Results"
		return
	end
	if #allPlayers == 0 then
		return
	end
	for _, u in allPlayers do
		if not run.votes[u] then
			return
		end
	end
	run.phase = "Results"
end

function RunState.vote(run: Run, userId: number)
	if run.phase == "Active" and run.atHub[userId] then
		run.votes[userId] = true
	end
end

function RunState.credit(run: Run, credits: { [number]: number })
	for u, amount in credits do
		run.pool += amount
		run.perPlayer[u] = (run.perPlayer[u] or 0) + amount
	end
end

return RunState
