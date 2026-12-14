--!strict
-- Lobby vote for the next mode. Pure: the ModeDirector feeds it votes and asks for the winner.
local ModeVote = {}

export type Vote = { votes: { [number]: string } }

function ModeVote.new(): Vote
	return { votes = {} }
end

-- Modes that can run with this many ready players, in list order.
function ModeVote.available(modes: { any }, players: number): { string }
	local out = {}
	for _, m in modes do
		if players >= m.minPlayers then
			table.insert(out, m.id)
		end
	end
	return out
end

local function has(list: { string }, id: string): boolean
	return table.find(list, id) ~= nil
end

-- A player votes (or changes their vote). Only modes that can run count.
function ModeVote.cast(v: Vote, id: number, mode: string, available: { string }): boolean
	if not has(available, mode) then
		return false
	end
	v.votes[id] = mode
	return true
end

function ModeVote.forget(v: Vote, id: number)
	v.votes[id] = nil
end

function ModeVote.counts(v: Vote): { [string]: number }
	local c: { [string]: number } = {}
	for _, mode in v.votes do
		c[mode] = (c[mode] or 0) + 1
	end
	return c
end

-- Most votes wins; a tie is broken at random. No votes: a random mode, avoiding the last one if there's a choice.
function ModeVote.winner(v: Vote, available: { string }, rng: () -> number, last: string?): string?
	if #available == 0 then
		return nil
	end
	local c = ModeVote.counts(v)
	local best, bestN = {}, 0
	for _, id in available do
		local n = c[id] or 0
		if n > bestN then
			best, bestN = { id }, n
		elseif n == bestN and n > 0 then
			table.insert(best, id)
		end
	end
	if bestN == 0 then
		for _, id in available do
			if id ~= last or #available == 1 then
				table.insert(best, id)
			end
		end
	end
	return best[math.clamp(math.floor(rng() * #best) + 1, 1, #best)]
end

return ModeVote
