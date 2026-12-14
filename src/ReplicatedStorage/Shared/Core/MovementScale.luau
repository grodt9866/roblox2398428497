--!strict
-- Speed mutators (Turbo): returns a copy of the movement config with the speed values scaled.
local SCALED = { "assistRunSpeed", "walkSpeed", "chainSpeed", "maxFling", "jumpSpeed", "wallJumpSpeed" }

local MovementScale = {}

function MovementScale.apply(base: any, scale: number): any
	local c = table.clone(base)
	for _, k in SCALED do
		-- never fling faster than normal: the server's movement guard caps flings at the normal maxFling
		c[k] = base[k] * (if k == "maxFling" then math.min(scale, 1) else scale)
	end
	return c
end

return MovementScale
