--!strict
-- What we save for each player, and how a loaded record is cleaned before use. Anything missing, broken or unknown
-- (old saves, tampered values) falls back to a safe default, so a bad save can never break the game.
local Cosmetics = if script then require(script.Parent.Parent.Config.Cosmetics) else require("../Config/Cosmetics")
local MonkeyAbilities = if script
	then require(script.Parent.Parent.Config.MonkeyAbilities)
	else require("../Config/MonkeyAbilities")
local MonsterGear = if script then require(script.Parent.Parent.Config.MonsterGear) else require("../Config/MonsterGear")

export type Data = {
	version: number,
	bananas: number,
	wins: number,
	monsterWins: number,
	catches: number,
	rounds: number,
	xp: number,
	owned: { [string]: boolean },
	equipped: { fur: string, hat: string, mskin: string, mweapon: string, ability: string },
	seenTutorial: boolean,
	receipts: { string }, -- Robux purchases already paid (Core/StoreCore)
	settings: { thirdPerson: boolean, sensitivity: number, noMonster: boolean },
}

local PlayerDataCore = {}
PlayerDataCore.VERSION = 1
PlayerDataCore.MAX_COUNT = 1e9
-- Session lock: a saved record carries _lock = {job = server JobId, at = os.time()} while a server is using it, so
-- a second server can't load old data and later overwrite newer saves. Refreshed by every autosave (2 min); a lock
-- older than this is from a crashed server and may be taken.
PlayerDataCore.LOCK_STALE = 600

function PlayerDataCore.lockState(raw: any, jobId: string, now: number): "free" | "mine" | "held"
	local lock = type(raw) == "table" and raw._lock
	if type(lock) ~= "table" or type(lock.job) ~= "string" or type(lock.at) ~= "number" then
		return "free"
	elseif lock.job == jobId then
		return "mine"
	elseif now - lock.at > PlayerDataCore.LOCK_STALE then
		return "free"
	end
	return "held"
end

function PlayerDataCore.default(): Data
	return {
		version = PlayerDataCore.VERSION,
		bananas = 0,
		wins = 0,
		monsterWins = 0,
		catches = 0,
		rounds = 0,
		xp = 0,
		owned = { [Cosmetics.defaultFur] = true, [MonsterGear.defaultSkin] = true, [MonsterGear.defaultWeapon] = true },
		equipped = { fur = Cosmetics.defaultFur, hat = "none", mskin = MonsterGear.defaultSkin, mweapon = MonsterGear.defaultWeapon, ability = "none" },
		seenTutorial = false,
		receipts = {},
		settings = { thirdPerson = false, sensitivity = 1, noMonster = false },
	}
end

local function count(v: any): number
	if type(v) ~= "number" or v ~= v then
		return 0
	end
	return math.clamp(math.floor(v), 0, PlayerDataCore.MAX_COUNT)
end

function PlayerDataCore.sanitize(raw: any): Data
	local d = PlayerDataCore.default()
	if type(raw) ~= "table" then
		return d
	end
	for _, k in { "bananas", "wins", "monsterWins", "catches", "rounds", "xp" } do
		local dAny: any = d
		dAny[k] = count(raw[k])
	end
	if type(raw.owned) == "table" then
		for id, v in raw.owned do
			if type(id) == "string" and v == true and (Cosmetics.byId[id] or MonsterGear.byId[id] or MonkeyAbilities.byId[id]) then
				d.owned[id] = true
			end
		end
	end
	if type(raw.equipped) == "table" then
		local fur, hat = raw.equipped.fur, raw.equipped.hat
		if type(fur) == "string" and d.owned[fur] and Cosmetics.byId[fur].kind == "fur" then
			d.equipped.fur = fur
		end
		if type(hat) == "string" and d.owned[hat] and Cosmetics.byId[hat].kind == "hat" then
			d.equipped.hat = hat
		end
		local ab = raw.equipped.ability
		if type(ab) == "string" and MonkeyAbilities.byId[ab] and d.owned[ab] then
			d.equipped.ability = ab
		end
		for _, slot in { "mskin", "mweapon" } do
			local id = raw.equipped[slot]
			local gear = type(id) == "string" and MonsterGear.byId[id]
			if gear and gear.kind == slot and d.owned[id] then
				local e: any = d.equipped
				e[slot] = id
			end
		end
	end
	d.seenTutorial = raw.seenTutorial == true
	if type(raw.receipts) == "table" then
		for _, r in raw.receipts do
			if type(r) == "string" and #r <= 64 and #d.receipts < 50 then
				table.insert(d.receipts, r)
			end
		end
	end
	if type(raw.settings) == "table" then
		d.settings.thirdPerson = raw.settings.thirdPerson == true
		d.settings.noMonster = raw.settings.noMonster == true
		local s = raw.settings.sensitivity
		if type(s) == "number" and s == s then
			d.settings.sensitivity = math.clamp(s, 0.3, 2)
		end
	end
	return d
end

return PlayerDataCore
