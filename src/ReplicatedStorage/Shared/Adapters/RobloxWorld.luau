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

	local base = ignore
	-- invisible solid parts (cage bars, trigger walls, hit boxes) are never something to grab: once seen,
	-- they're left out of every later cast (Kai, 2026-12-20: "the arms will randomly get stuck to things")
	local skip: { Instance } = {}
	local function refilter()
		local list = table.clone(base)
		table.move(skip, 1, #skip, #list + 1, list)
		params.FilterDescendantsInstances = list
	end

	local world = {}
	function world.sphereCast(from: Vector3, to: Vector3, radius: number): LocomotionCore.Hit?
		local dir = to - from
		if dir.Magnitude < 1e-4 then
			return nil
		end
		local result = workspace:Spherecast(from, radius, dir, params)
		for _ = 1, 3 do
			if not result then
				return nil
			end
			local inst = result.Instance
			if not (inst:IsA("BasePart") and inst.Transparency >= 0.9) and inst:GetAttribute("NoGrab") == nil then
				break
			end
			table.insert(skip, inst)
			refilter()
			result = workspace:Spherecast(from, radius, dir, params)
		end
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
		base = list
		if #skip > 200 then
			table.clear(skip) -- the map changed many times: start over
		end
		refilter()
	end
	return world
end

return RobloxWorld
