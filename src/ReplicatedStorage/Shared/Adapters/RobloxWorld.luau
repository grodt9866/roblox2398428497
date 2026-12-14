--!strict
-- LocomotionCore World backed by workspace:Spherecast.
local LocomotionCore = require(script.Parent.Parent.Core.LocomotionCore)

local RobloxWorld = {}

function RobloxWorld.new(ignore: { Instance }): LocomotionCore.World & { setIgnore: (list: { Instance }) -> () }
	local params = RaycastParams.new()
	params.FilterType = Enum.RaycastFilterType.Exclude
	params.FilterDescendantsInstances = ignore
	params.IgnoreWater = true
	-- only solid things: carried loot (non-solid while held), ropes and water are not something to stand on or climb
	params.RespectCanCollide = true

	local world = {}
	function world.sphereCast(from: Vector3, to: Vector3, radius: number): LocomotionCore.Hit?
		local dir = to - from
		if dir.Magnitude < 1e-4 then
			return nil
		end
		local result = workspace:Spherecast(from, radius, dir, params)
		if not result then
			return nil
		end
		return {
			position = from + dir.Unit * result.Distance, -- sphere centre at contact
			normal = result.Normal,
			slippery = result.Instance:GetAttribute("Surface") == "Slippery",
		}
	end
	function world.setIgnore(list: { Instance })
		params.FilterDescendantsInstances = list
	end
	return world
end

return RobloxWorld
