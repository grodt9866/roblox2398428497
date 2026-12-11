local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local HandVisual = require("../src/ReplicatedStorage/Shared/Core/HandVisual")
local Expect = require("./helpers/Expect")

return function(t)
	t.test("planted_hand_drawn_exactly", function()
		local p = HandVisual.follow(Vec.new(0, 0, 0), Vec.new(1, 0, 0), true, 1 / 60)
		Expect.vecNear(p, Vec.new(1, 0, 0), 1e-6)
	end)

	t.test("free_hand_glides_not_teleports", function()
		-- a stride swaps the back hand to the front (2 studs): drawn over a few frames
		local p = HandVisual.follow(Vec.new(0, 0, 0), Vec.new(2, 0, 0), false, 1 / 60)
		Expect.gte(p.X, 0.3)
		Expect.lte(p.X, 1.2)
		for _ = 1, 12 do
			p = HandVisual.follow(p, Vec.new(2, 0, 0), false, 1 / 60)
		end
		Expect.gte(p.X, 1.95) -- there within 0.2 s
	end)

	t.test("free_hand_snaps_after_teleport", function()
		local p = HandVisual.follow(Vec.new(0, 0, 0), Vec.new(50, 0, 0), false, 1 / 60)
		Expect.vecNear(p, Vec.new(50, 0, 0), 1e-6)
	end)

	t.test("arm_always_reaches_with_a_bend", function()
		for _, d in { 0.5, 1.24, 2.1, 3.5 } do
			local seg = HandVisual.armSegment(d)
			Expect.gte(seg * 2, d + 0.05) -- long enough: never stretched straight
			Expect.gte(seg, 0.62)
		end
	end)
end
