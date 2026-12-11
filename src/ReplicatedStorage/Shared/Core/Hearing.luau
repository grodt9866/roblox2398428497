--!strict
-- What a monster hears (GDD §5): interest = loudness × hearRange − distance. Above 0 means heard.
export type Noise = { pos: Vector3, loudness: number, userId: number? }

local Hearing = {}

function Hearing.interest(noise: Noise, listenerPos: Vector3, cfg: any): number
	return noise.loudness * cfg.hearRange - (noise.pos - listenerPos).Magnitude
end

-- The noise with the highest interest, or nil when nothing is heard.
function Hearing.pick(noises: { Noise }, listenerPos: Vector3, cfg: any): Noise?
	local best, bestInterest = nil, 0
	for _, n in noises do
		local i = Hearing.interest(n, listenerPos, cfg)
		if i > bestInterest then
			best, bestInterest = n, i
		end
	end
	return best
end

return Hearing
