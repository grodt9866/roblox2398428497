local Expect = {}

local function fmt(v: any): string
	if typeof(v) == "Vector3" then
		return string.format("(%.3f, %.3f, %.3f)", v.X, v.Y, v.Z)
	end
	return tostring(v)
end

function Expect.near(a: number, b: number, eps: number)
	if a ~= a or math.abs(a - b) > eps then
		error(string.format("expected %s ≈ %s (±%s)", fmt(a), fmt(b), fmt(eps)), 2)
	end
end

function Expect.vecNear(a: any, b: any, eps: number)
	if (a - b).Magnitude > eps or a.X ~= a.X then
		error(string.format("expected %s ≈ %s (±%s)", fmt(a), fmt(b), fmt(eps)), 2)
	end
end

function Expect.truthy(x: any, msg: string?)
	if not x then
		error(msg or "expected truthy", 2)
	end
end

function Expect.lte(a: number, b: number)
	if not (a <= b) then
		error(string.format("expected %s <= %s", fmt(a), fmt(b)), 2)
	end
end

function Expect.gte(a: number, b: number)
	if not (a >= b) then
		error(string.format("expected %s >= %s", fmt(a), fmt(b)), 2)
	end
end

return Expect
