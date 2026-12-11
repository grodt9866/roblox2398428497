--!strict
-- Speed mutators (Turbo): returns a copy of the movement config with the speed values scaled.
local SCALED = { "assistRunSpeed", "walkSpeed", "chainSpeed", "maxFling", "jumpSpeed", "wallJumpSpeed" }

local MovementScale = {}

function MovementScale.apply(base: any, scale: number): any
	local c = table.clone(base)
	for _, k in SCALED do
		c[k] = base[k] * scale
	end
	return c
end

return MovementScale
