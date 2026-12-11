--!strict
-- How loud things are (GDD §5): loudness 0..1, 0 = silent. Used by the server (authoritative) and by the
-- client's noise meter (display only).
local NoiseModel = {}

-- prevVel/vel: velocities one sample apart; grounded: touching the floor or a surface now (feet or hands).
function NoiseModel.movement(prevVel: Vector3, vel: Vector3, grounded: boolean, cfg: any): number
	if not grounded then
		return 0
	end
	local loud = 0
	local flat = math.sqrt(vel.X * vel.X + vel.Z * vel.Z)
	if flat > cfg.sprintAbove then
		loud = cfg.sprintLoud
	elseif flat > cfg.moveAbove then
		loud = cfg.walkLoud
	end
	local impact = -prevVel.Y
	if impact > cfg.landMinImpact then
		local landing = math.clamp((impact - cfg.landMinImpact) / (cfg.landFullImpact - cfg.landMinImpact), 0, 1)
		loud = math.max(loud, landing)
	end
	return loud
end

-- kind "drop" (loot hits the floor: weight from Config/Loot) or "deposit" (the recycler).
function NoiseModel.event(kind: string, weight: number, cfg: any): number
	if kind == "deposit" then
		return cfg.depositLoud
	end
	return math.clamp(cfg.dropBase + cfg.dropPerWeight * weight, 0, 1)
end

return NoiseModel
