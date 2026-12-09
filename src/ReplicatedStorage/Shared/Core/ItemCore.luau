--!strict
-- Pure loot-item rules (ARCH §6): who holds what, reach checks, co-carry, and whether the item's
-- recent movement was physically possible (anti-teleport). The server is the only caller.
local MovementGuardCore = if script then require(script.Parent.MovementGuardCore) else require("./MovementGuardCore")

export type Item = {
	id: string,
	tier: string,
	value: number,
	hands: number,
	radius: number,
	state: "World" | "Held" | "Deposited",
	holders: { [string]: number }, -- handle ("A"/"B") -> userId
	owner: number?,
	lastValid: Vector3,
	samples: { { t: number, pos: Vector3, ok: boolean } },
	prevFall: number,
	releasedBy: number?,
	releasedAt: number?,
}

local GRAB_RANGE = 3.2 -- Movement.reach 2.2 + 1.0 leeway, shoulder to item surface
local KEEP = 2 -- seconds of samples kept

local ItemCore = {}

function ItemCore.new(id: string, tier: string, pos: Vector3, loot: any): Item
	local def = loot.tiers[tier]
	return {
		id = id,
		tier = tier,
		value = def.value,
		hands = def.hands,
		radius = def.radius,
		state = "World",
		holders = {},
		owner = nil,
		lastValid = pos,
		samples = {},
		prevFall = 0,
		releasedBy = nil,
		releasedAt = nil,
	}
end

local function currentPos(item: Item): Vector3
	local last = item.samples[#item.samples]
	return if last then last.pos else item.lastValid
end

local function firstHolder(item: Item): number?
	return item.holders.A or item.holders.B
end

function ItemCore.holds(item: Item, userId: number): boolean
	return item.holders.A == userId or item.holders.B == userId
end

function ItemCore.tryGrab(item: Item, userId: number, shoulder: Vector3, handle: string, _now: number): (boolean, string?)
	if item.state == "Deposited" then
		return false, "deposited"
	end
	if handle ~= "A" and handle ~= "B" then
		return false, "handle"
	end
	if handle == "B" and item.hands < 2 then
		return false, "handle"
	end
	if item.holders[handle] ~= nil then
		return false, "taken"
	end
	if (currentPos(item) - shoulder).Magnitude - item.radius > GRAB_RANGE then
		return false, "reach"
	end
	item.holders[handle] = userId
	item.state = "Held"
	if item.owner == nil then
		item.owner = userId
	end
	return true, nil
end

local function letGo(item: Item, userId: number, now: number, credit: boolean)
	for _, h in { "A", "B" } do
		if item.holders[h] == userId then
			item.holders[h] = nil
		end
	end
	local remaining = firstHolder(item)
	if remaining == nil then
		if item.state == "Held" then
			item.state = "World"
		end
		item.owner = nil
		item.releasedBy = if credit then userId else nil
		item.releasedAt = if credit then now else nil
	elseif item.owner == userId then
		item.owner = remaining
	end
end

function ItemCore.release(item: Item, userId: number, now: number)
	letGo(item, userId, now, true)
end

function ItemCore.playerLeft(item: Item, userId: number, now: number)
	letGo(item, userId, now, false)
	if item.releasedBy == userId then -- a leaver can't be credited for an earlier throw
		item.releasedBy, item.releasedAt = nil, nil
	end
end

function ItemCore.sample(item: Item, now: number, pos: Vector3, caps: any): boolean
	local prev = item.samples[#item.samples]
	local ok = true
	if prev and now > prev.t then
		local dt = now - prev.t
		local d = pos - prev.pos
		ok = MovementGuardCore.stepOk(d, dt, item.prevFall, caps)
		item.prevFall = if ok then math.max(0, -d.Y / dt) else 0
	end
	table.insert(item.samples, { t = now, pos = pos, ok = ok })
	while item.samples[1] and now - item.samples[1].t > KEEP do
		table.remove(item.samples, 1)
	end
	if ok then
		item.lastValid = pos
	end
	return ok
end

function ItemCore.pathOk(item: Item, now: number): boolean
	for _, s in item.samples do
		if now - s.t <= KEEP and not s.ok then
			return false
		end
	end
	return true
end

function ItemCore.fellOut(item: Item, pos: Vector3, killY: number): Vector3?
	if pos.Y < killY then
		return item.lastValid
	end
	return nil
end

function ItemCore.carrySlow(item: Item): number
	if item.hands >= 2 and (item.holders.A == nil or item.holders.B == nil) then
		return 0.7
	end
	return 1
end

return ItemCore
