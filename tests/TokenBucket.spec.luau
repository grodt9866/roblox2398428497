local TokenBucket = require("../src/ReplicatedStorage/Shared/Core/TokenBucket")
local Expect = require("./helpers/Expect")

return function(t)
	t.test("bucket_limits_burst_and_refills", function()
		local b = TokenBucket.new(8)
		local allowed = 0
		for _ = 1, 20 do
			if TokenBucket.take(b, "p1", 0) then
				allowed += 1
			end
		end
		Expect.near(allowed, 8, 0)
		Expect.truthy(not TokenBucket.take(b, "p1", 0.05), "still empty")
		Expect.truthy(TokenBucket.take(b, "p1", 0.2), "refilled one after 1/8 s")
		Expect.truthy(TokenBucket.take(b, "p2", 0), "separate per key")
	end)
end
