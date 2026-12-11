--!strict
-- Checks a map config (ARCH §6b) before a round uses it. Returns (ok, reason).
local MapConfigSchema = {}

local function isVec(v: any): boolean
	return typeof(v) == "Vector3" or (type(v) == "userdata" and pcall(function()
		return v.X + v.Y + v.Z
	end))
end

local function inside(p: any, size: any): boolean
	return math.abs(p.X) <= size.X / 2 and math.abs(p.Z) <= size.Z / 2 and p.Y >= 0 and p.Y <= size.Y
end

function MapConfigSchema.validate(cfg: any): (boolean, string?)
	if type(cfg) ~= "table" then
		return false, "config"
	end
	if type(cfg.name) ~= "string" then
		return false, "name"
	end
	if not isVec(cfg.size) then
		return false, "size"
	end
	if type(cfg.verticality) ~= "number" then
		return false, "verticality"
	end
	if type(cfg.lightPreset) ~= "string" then
		return false, "lightPreset"
	end
	if type(cfg.spawnSets) ~= "table" then
		return false, "spawnSets"
	end
	if type(cfg.variants) ~= "table" or #cfg.variants < 2 or #cfg.variants > 3 then
		return false, "variants (need 2-3)"
	end
	for i, v in cfg.variants do
		if type(v.id) ~= "string" or type(v.rooms) ~= "table" then
			return false, "variants[" .. i .. "]"
		end
	end
	local s = cfg.salvage
	if type(s) ~= "table" then
		return false, "salvage"
	end
	for _, key in { "hopper", "hub", "monsterSpawn" } do
		if not isVec(s[key]) then
			return false, "salvage." .. key
		end
	end
	for _, key in { "lootDensity", "extractRadius", "runSeconds" } do
		if type(s[key]) ~= "number" then
			return false, "salvage." .. key
		end
	end
	if type(s.lootSpawns) ~= "table" or #s.lootSpawns == 0 then
		return false, "salvage.lootSpawns"
	end
	for i, p in s.lootSpawns do
		if not isVec(p) or not inside(p, cfg.size) then
			return false, "salvage.lootSpawns[" .. i .. "] outside map"
		end
	end
	if type(s.patrol) ~= "table" or #s.patrol < 2 then
		return false, "salvage.patrol (need 2+)"
	end
	for i, p in s.patrol do
		if not isVec(p) or not inside(p, cfg.size) then
			return false, "salvage.patrol[" .. i .. "] outside map"
		end
	end
	return true, nil
end

return MapConfigSchema
