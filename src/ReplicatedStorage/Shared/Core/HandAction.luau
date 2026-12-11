--!strict
-- What a hand press does: grab the targeted loot, or plant on the world (climb/swing), or nothing
-- because that hand is already holding loot.
export type Action = "grab" | "plant" | "busy"

local HandAction = {}

function HandAction.onPress(holding: boolean, targetId: string?): Action
	if holding then
		return "busy"
	end
	if targetId then
		return "grab"
	end
	return "plant"
end

return HandAction
