--!strict
-- Experience and ranks (Kai, 2026-12-14). Every game you play gives XP; XP fills levels; levels give a rank name.
-- Levels unlock monster attacks and gear (Config/MonsterGear).
local Progression = {}

Progression.PER_GAME = 20 -- XP just for playing a game
Progression.PER_BANANA = 2 -- plus 2 XP for every banana you earned
Progression.MAX_LEVEL = 50

export type Rank = { name: string, from: number, color: { number } }
Progression.ranks = {
	{ name = "Sprout", from = 1, color = { 140, 200, 110 } },
	{ name = "Climber", from = 3, color = { 110, 190, 230 } },
	{ name = "Swinger", from = 6, color = { 120, 130, 240 } },
	{ name = "Canopy", from = 10, color = { 190, 110, 230 } },
	{ name = "Treetop", from = 15, color = { 240, 170, 60 } },
	{ name = "Jungle Legend", from = 25, color = { 255, 90, 80 } },
} :: { Rank }

-- XP needed to go from `level` to the next one.
function Progression.need(level: number): number
	return 100 + 50 * (level - 1)
end

-- Level for a total XP, plus how far into that level you are and what the level needs.
function Progression.level(xp: number): (number, number, number)
	local level, left = 1, math.max(0, math.floor(xp))
	while level < Progression.MAX_LEVEL and left >= Progression.need(level) do
		left -= Progression.need(level)
		level += 1
	end
	return level, left, Progression.need(level)
end

function Progression.rank(level: number): Rank
	local out = Progression.ranks[1]
	for _, r in Progression.ranks do
		if level >= r.from then
			out = r
		end
	end
	return out
end

-- Pay a player for one game: bananas plus XP. Returns the XP gained and the new level if they levelled up.
function Progression.grant(d: any, bananas: number): (number, number?)
	bananas = math.max(0, math.floor(bananas))
	local before = Progression.level(d.xp or 0)
	local xp = Progression.PER_GAME + Progression.PER_BANANA * bananas
	d.bananas += bananas
	d.xp = (d.xp or 0) + xp
	local after = Progression.level(d.xp)
	return xp, if after > before then after else nil
end

return Progression
