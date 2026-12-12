-- Kai, 2026-12-12: "I can fly when I double jump". Holding into a single wall and mashing Jump must not climb it.
local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Core = require("../src/ReplicatedStorage/Shared/Core/LocomotionCore")
local Assist = require("../src/ReplicatedStorage/Shared/Core/AssistDriver")
local FakeWorld = require("./helpers/FakeWorld")
local Expect = require("./helpers/Expect")

local DT = 1 / 60
local FLOOR = { min = Vec.new(-500, -1, -500), max = Vec.new(500, 0, 500) }
local WALL = { min = Vec.new(-500, 0, -40), max = Vec.new(500, 60, -39) }
local IN = Vec.new(0, 0, -1)

local function suite(t, mode)
	for _, sprint in { true, false } do
		for _, period in { 6, 10, 15, 20, 30 } do
			t.test(("no_fly_mash_jump_into_wall_%s_every%d"):format(if sprint then "sprint" else "walk", period), function()
				local w = FakeWorld.new({ FLOOR, WALL }, mode)
				local s = Core.new(Vec.new(0, Movement.bodyRadius, 0))
				local a = Assist.new()
				local maxY = 0
				for f = 1, 480 do
					local jump = f > 60 and f % period == 0
					local l, r = Assist.intents(a, s, IN, DT, Movement, sprint)
					Core.step(s, { left = l, right = r, jump = jump, aim = IN, noFling = true, move = IN }, w, DT, Movement)
					maxY = math.max(maxY, s.root.Y)
				end
				-- one jump (~2.8) plus one wall kick (~2.6) at most: never a climb
				Expect.lte(maxY, Movement.bodyRadius + 6.5)
			end)
		end
	end
end

return function(t)
	suite(t, nil)
	suite({
		test = function(name, fn)
			t.test(name .. " [robloxLike]", fn)
		end,
	}, { robloxLike = true })
end
