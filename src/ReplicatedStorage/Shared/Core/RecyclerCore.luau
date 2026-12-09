--!strict
-- Decides whether an item touching the Recycler hopper pays out, and to whom (ARCH §6).
local ItemCore = if script then require(script.Parent.ItemCore) else require("./ItemCore")

export type Decision = { ok: boolean, reason: string?, credits: { [number]: number }?, returnTo: Vector3? }

local THROW_WINDOW = 3 -- seconds a release still counts as "your" throw
local CREDIT_RANGE = 12 -- studs from the crediting player's root to the hopper

local RecyclerCore = {}

local function fail(item: ItemCore.Item, reason: string): Decision
	return { ok = false, reason = reason, returnTo = item.lastValid }
end

function RecyclerCore.decide(item: ItemCore.Item, rootsByUser: { [number]: Vector3 }, hopper: Vector3, now: number): Decision
	if item.state == "Deposited" then
		return { ok = false, reason = "deposited" }
	end

	local users: { number } = {}
	if item.state == "Held" then
		for _, h in { "A", "B" } do
			local u = item.holders[h]
			if u and not table.find(users, u) then
				table.insert(users, u)
			end
		end
	elseif item.releasedBy and item.releasedAt and now - item.releasedAt <= THROW_WINDOW then
		users = { item.releasedBy }
	end
	if #users == 0 then
		return fail(item, "nobody")
	end
	for _, u in users do
		local root = rootsByUser[u]
		if root == nil or (root - hopper).Magnitude > CREDIT_RANGE then
			return fail(item, "far")
		end
	end
	if not ItemCore.pathOk(item, now) then
		return fail(item, "path")
	end

	local share = math.floor(item.value / #users)
	local credits: { [number]: number } = {}
	for _, u in users do
		credits[u] = share
	end
	credits[users[1]] += item.value - share * #users -- any remainder to the first holder
	item.state = "Deposited"
	item.holders = {}
	item.owner = nil
	return { ok = true, credits = credits }
end

return RecyclerCore
