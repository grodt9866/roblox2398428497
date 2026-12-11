--!strict
-- Test-gym sections built from data, so GymBuilder (Roblox) and the Lune playtest scenarios use the exact
-- same geometry. Each box is an axis-aligned block: min/max corners in studs (floor top is y = 0).
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")

export type Box = { name: string, min: Vector3, max: Vector3 }

local DECK = 4 -- runway height above the floor (the gaps between decks are the "pits")
local WALL_H = 16
local CHIMNEY_H = 10

return {
	-- Wall-run lane: raised decks with gaps, between two long walls 8 studs apart. Run along +X down the middle,
	-- jump at the deck edge angled toward a wall, wall run across the gap; chain wall to wall for the long gap.
	wallRunLane = {
		boxes = {
			{ name = "LaneStep", min = Vec.new(-16, 0, 71), max = Vec.new(-10, DECK / 2, 77) }, -- way up
			{ name = "LaneStartDeck", min = Vec.new(-10, 0, 70), max = Vec.new(12, DECK, 78) },
			{ name = "LaneMidDeck", min = Vec.new(26, 0, 70), max = Vec.new(44, DECK, 78) },
			{ name = "LaneEndDeck", min = Vec.new(72, 0, 70), max = Vec.new(100, DECK, 78) },
			{ name = "LaneWallN", min = Vec.new(8, 0, 69), max = Vec.new(96, WALL_H, 70) },
			{ name = "LaneWallS", min = Vec.new(8, 0, 78), max = Vec.new(96, WALL_H, 79) },
		} :: { Box },
		start = Vec.new(-6, DECK + 0.9, 74), -- body centre standing on the start deck, mid-lane
		deck = DECK,
		gaps = { { 12, 26 }, { 44, 72 } }, -- x ranges of the pits
		sign = Vec.new(-19, 0, 74),
	},
	-- Wall-jump chimney: two facing walls 6 studs apart (inside), 10 tall, open sides, with a landing deck on
	-- top behind wall A. Bounce wall to wall 4-5 times and hop over wall A onto the deck.
	chimney = {
		boxes = {
			{ name = "ChimneyWallA", min = Vec.new(-86, 0, -62), max = Vec.new(-85, CHIMNEY_H, -54) },
			{ name = "ChimneyWallB", min = Vec.new(-79, 0, -62), max = Vec.new(-78, CHIMNEY_H, -54) },
			{ name = "ChimneyTopDeck", min = Vec.new(-94, CHIMNEY_H - 1, -62), max = Vec.new(-86, CHIMNEY_H, -54) },
		} :: { Box },
		height = CHIMNEY_H,
		start = Vec.new(-85 + 0.9 + 0.05, 0.9, -58), -- body centre standing against wall A, inside
		sign = Vec.new(-82, 0, -50),
	},
}
