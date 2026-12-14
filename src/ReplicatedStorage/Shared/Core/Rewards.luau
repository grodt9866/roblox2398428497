--!strict
-- Bananas earned for one Hunt round. Everyone who played earns something; winning earns more.
export type Result = { role: string, won: boolean, catches: number, survivedSeconds: number }

local Rewards = {}
Rewards.MAX = 150
Rewards.PLAYED = 5
Rewards.SURVIVOR_WIN = 30
Rewards.PER_10_SECONDS = 1 -- survivors: for every 10 s you lasted
Rewards.PER_CATCH = 10
Rewards.MONSTER_WIN = 40

function Rewards.forRound(r: Result): number
	local b = Rewards.PLAYED
	if r.role == "Monster" then
		b += Rewards.PER_CATCH * math.max(0, math.floor(r.catches))
		if r.won then
			b += Rewards.MONSTER_WIN
		end
	else
		b += Rewards.PER_10_SECONDS * math.max(0, math.floor(r.survivedSeconds / 10))
		if r.won then
			b += Rewards.SURVIVOR_WIN
		end
	end
	return math.min(b, Rewards.MAX)
end

return Rewards
