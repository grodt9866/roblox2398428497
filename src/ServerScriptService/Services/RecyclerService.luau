--!strict
-- The Recycler hopper: checks each item inside it (10 Hz, from ItemService) with RecyclerCore,
-- credits bananas and tells everyone. Failed deposits go back where they last were legitimately.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage.Shared
local RecyclerCore = require(Shared.Core.RecyclerCore)
local Remotes = require(Shared.Net.Remotes)
local ItemService = require(script.Parent.ItemService)
local PlayerData = require(script.Parent.PlayerDataStub)
local NoiseService = require(script.Parent.NoiseService)
local NoiseModel = require(Shared.Core.NoiseModel)
local Monsters = require(Shared.Config.Monsters)

local RecyclerService = {}

local HALF = Vector3.new(3, 2, 3) -- hopper zone 6×4×6

local hopperPart: BasePart? = nil
local onCredit: (({ [number]: number }) -> ())? = nil

local function inside(pos: Vector3, zone: BasePart): boolean
	local d = zone.CFrame:PointToObjectSpace(pos)
	return math.abs(d.X) <= HALF.X and math.abs(d.Y) <= HALF.Y and math.abs(d.Z) <= HALF.Z
end

local function crunch(zone: BasePart)
	local t = TweenService:Create(zone, TweenInfo.new(0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.Out, 0, true), {
		Size = zone.Size * Vector3.new(1.1, 0.8, 1.1),
	})
	t:Play()
	NoiseService.emit(zone.Position, NoiseModel.event("deposit", 0, Monsters.noise), nil) -- the grinding carries
	-- sound placeholder: an original crunch sound comes with the Phase 3d audio pass
end

local function check(e: ItemService.Entry, now: number)
	local zone = hopperPart
	if not zone or not inside(e.part.Position, zone) then
		return
	end
	local roots: { [number]: Vector3 } = {}
	for _, p in Players:GetPlayers() do
		local r = p.Character and p.Character.PrimaryPart
		if r then
			roots[p.UserId] = r.Position
		end
	end
	local d = RecyclerCore.decide(e.item, roots, zone.Position - Vector3.new(0, HALF.Y, 0), now)
	if d.ok then
		local credits = d.credits :: { [number]: number }
		local names = {}
		for userId, amount in credits do
			PlayerData.update(userId, function(data)
				data.bananas += amount
			end)
			local p = Players:GetPlayerByUserId(userId)
			table.insert(names, (if p then p.DisplayName else "?") .. " +" .. amount)
		end
		ItemService.remove(e.item.id)
		crunch(zone)
		Remotes.get("Toast"):FireAllClients(("%s recycled! %s bananas"):format(e.item.tier, table.concat(names, ", ")))
		if onCredit then
			onCredit(credits)
		end
	elseif d.returnTo then
		local back = d.returnTo :: Vector3
		if inside(back, zone) then -- its last good spot is in the hopper: spit it out beside it
			back = (zone.CFrame * CFrame.new(0, -HALF.Y, HALF.Z + 3)).Position
		end
		ItemService.returnTo(e.item.id, back)
		Remotes.get("Toast"):FireAllClients("The Recycler spat that out (" .. tostring(d.reason) .. ")")
	end
end

-- Called by SalvageService each run.
function RecyclerService.setHopper(zone: BasePart?, creditFn: (({ [number]: number }) -> ())?)
	hopperPart = zone
	onCredit = creditFn
end

function RecyclerService.init()
	ItemService.setDepositCheck(check)
end

return RecyclerService
