-- Box world for tests. sphereCast marches from->to in radius/2 steps, then refines the contact.
local Vec = require("../../src/ReplicatedStorage/Shared/Util/Vec")

local FakeWorld = {}

local function closest(c, b)
	return Vec.new(
		math.clamp(c.X, b.min.X, b.max.X),
		math.clamp(c.Y, b.min.Y, b.max.Y),
		math.clamp(c.Z, b.min.Z, b.max.Z)
	)
end

function FakeWorld.new(boxes)
	local function overlapping(c, r)
		for _, b in boxes do
			if (c - closest(c, b)).Magnitude < r - 1e-4 then
				return b
			end
		end
		return nil
	end

	local world = {}
	function world.sphereCast(from, to, radius)
		local d = to - from
		local dist = d.Magnitude
		if dist < 1e-9 then
			return nil
		end
		local steps = math.ceil(dist / (radius / 2))
		for i = 1, steps do
			local t1 = i / steps
			if overlapping(from + d * t1, radius) then
				local t0 = (i - 1) / steps
				for _ = 1, 14 do
					local tm = (t0 + t1) / 2
					if overlapping(from + d * tm, radius) then
						t1 = tm
					else
						t0 = tm
					end
				end
				local p = from + d * t0
				local b = overlapping(from + d * t1, radius)
				local n = p - closest(p, b)
				n = if n.Magnitude > 1e-6 then n.Unit else Vec.new(0, 1, 0)
				return { position = p, normal = n, slippery = b.slippery == true }
			end
		end
		return nil
	end
	return world
end

return FakeWorld
