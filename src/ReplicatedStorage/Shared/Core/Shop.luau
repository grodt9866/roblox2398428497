--!strict
-- Buying and wearing cosmetics with bananas. The server runs this; the client only asks.
local Cosmetics = if script then require(script.Parent.Parent.Config.Cosmetics) else require("../Config/Cosmetics")

local Shop = {}

-- Returns ok, and a reason to show the player when not ok.
function Shop.buy(d: any, id: string): (boolean, string?)
	local item = Cosmetics.byId[id]
	if not item then
		return false, "Unknown item"
	elseif d.owned[id] then
		return false, "Already yours"
	elseif d.bananas < item.price then
		return false, "Not enough bananas"
	end
	d.bananas -= item.price
	d.owned[id] = true
	return true, nil
end

-- Wear an owned item. "none" takes the hat off.
function Shop.equip(d: any, id: string): boolean
	if id == "none" then
		d.equipped.hat = "none"
		return true
	end
	local item = Cosmetics.byId[id]
	if not item or not d.owned[id] then
		return false
	end
	if item.kind == "fur" then
		d.equipped.fur = id
	else
		d.equipped.hat = id
	end
	return true
end

return Shop
