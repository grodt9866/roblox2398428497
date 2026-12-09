local Vec = require("../src/ReplicatedStorage/Shared/Util/Vec")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Expect = require("./helpers/Expect")

return function(t)
	t.test("vec_works", function()
		Expect.near(Vec.new(1, 2, 3).Y, 2, 0)
	end)
	t.test("movement_max_fling", function()
		Expect.near(Movement.maxFling, 45, 0)
	end)
end
