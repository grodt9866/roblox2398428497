local MovementScale = require("../src/ReplicatedStorage/Shared/Core/MovementScale")
local Movement = require("../src/ReplicatedStorage/Shared/Config/Movement")
local Expect = require("./helpers/Expect")

return function(t)
	t.test("scale_copies_not_mutates", function()
		local before = Movement.maxFling
		MovementScale.apply(Movement, 2)
		Expect.near(Movement.maxFling, before, 0)
	end)

	t.test("scale_1_identity", function()
		local c = MovementScale.apply(Movement, 1)
		for k, v in Movement do
			Expect.truthy(c[k] == v, "changed " .. k)
		end
	end)

	t.test("turbo_values", function()
		local c = MovementScale.apply(Movement, 1.25)
		Expect.near(c.maxFling, Movement.maxFling, 1e-9) -- flings never beat the movement guard's cap
		Expect.near(c.assistRunSpeed, Movement.assistRunSpeed * 1.25, 1e-9)
		Expect.near(c.reach, Movement.reach, 0) -- unscaled
	end)
end
