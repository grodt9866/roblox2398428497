--!strict
-- The game modes you pick on the title screen (GDD §4). Hunt is the main game (Kai, 2026-12-12).
export type Mode = { id: string, name: string, blurb: string, minPlayers: number, color: { number } }

local list: { Mode } = {
	{
		id = "Hunt",
		name = "Hunt",
		blurb = "One monkey is the monster. Monkeys: survive 2:00. Monster: grab them all (click when close).",
		minPlayers = 2,
		color = { 240, 110, 100 },
	},
	{
		id = "Salvage",
		name = "Salvage",
		blurb = "Team up in The Depot: grab loot, feed the Recycler, and don't wake the Listener.",
		minPlayers = 2,
		color = { 255, 214, 80 },
	},
	{
		id = "HighWater",
		name = "High Water",
		blurb = "7 rounds. The tide rises every round. Fall in and the Drowner gets you.",
		minPlayers = 2,
		color = { 110, 190, 240 },
	},
}
local byId: { [string]: Mode } = {}
for _, m in list do
	byId[m.id] = m
end

return {
	list = list,
	byId = byId,
}
