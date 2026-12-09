--!strict
-- In-memory stand-in for PlayerData (Phase 3c swaps in the DataStore version with the same API).
-- Nothing here is saved between servers.
export type Data = { bananas: number }

local store: { [number]: Data } = {}

local PlayerDataStub = {}

function PlayerDataStub.get(userId: number): Data
	local d = store[userId]
	if d == nil then
		d = { bananas = 0 }
		store[userId] = d
	end
	return d
end

function PlayerDataStub.update(userId: number, fn: (Data) -> ())
	fn(PlayerDataStub.get(userId))
end

return PlayerDataStub
