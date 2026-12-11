--!strict
-- Salvage items on the server (ARCH §6). ItemCore holds the rules; this module owns the parts.
-- Clients only send intent: GrabItem(id, side) and ReleaseItem(side, throw).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local Loot = require(Shared.Config.Loot)
local ItemCore = require(Shared.Core.ItemCore)
local TokenBucket = require(Shared.Core.TokenBucket)
local Remotes = require(Shared.Net.Remotes)
local Monsters = require(Shared.Config.Monsters)
local NoiseModel = require(Shared.Core.NoiseModel)
local NoiseService = require(script.Parent.NoiseService)

export type Entry = { item: ItemCore.Item, part: BasePart, weld: WeldConstraint?, fallSpeed: number? }

local ItemService = {}

local COLORS = {
	Scrap = Color3.fromRGB(170, 170, 175),
	Gold = Color3.fromRGB(255, 205, 60),
	Gems = Color3.fromRGB(80, 225, 235),
	Artifact = Color3.fromRGB(165, 105, 230),
}

local entries: { [string]: Entry } = {}
local heldBy: { [Player]: { [string]: string } } = {} -- player -> side ("L"/"R") -> item id
local folder: Folder? = nil
local caps = { maxSpeed = Movement.maxFling, terminal = Movement.terminalFall }
local killY = -40
local nextId = 0
local grabLimit = TokenBucket.new(8)
local releaseLimit = TokenBucket.new(8)
local depositCheck: ((Entry, number) -> ())? = nil
local enabled = false -- grabs only while a run is Active

ItemService.entries = entries

local function makePart(tier: string, pos: Vector3): BasePart
	local def = Loot.tiers[tier]
	local p = Instance.new("Part")
	p.Name = tier
	p.Color = COLORS[tier] or Color3.new(1, 1, 1)
	p.Material = if tier == "Scrap" then Enum.Material.Metal else Enum.Material.SmoothPlastic
	if def.hands >= 2 then
		p.Size = Vector3.new(def.radius * 2, def.radius * 1.2, def.radius * 1.2)
		for _, s in { -1, 1 } do -- two handle knobs
			local knob = Instance.new("Part")
			knob.Name = "Handle"
			knob.Shape = Enum.PartType.Ball
			knob.Size = Vector3.new(0.6, 0.6, 0.6)
			knob.Color = Color3.fromRGB(255, 250, 240)
			knob.Massless = true
			knob.CFrame = CFrame.new(pos + Vector3.new(s * (def.radius + 0.2), 0, 0))
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = p, knob
			w.Parent = knob
			knob.Parent = p
		end
	else
		p.Shape = if tier == "Gems" then Enum.PartType.Ball else Enum.PartType.Block
		p.Size = Vector3.new(def.radius * 2, def.radius * 2, def.radius * 2)
	end
	p.CFrame = CFrame.new(pos)
	return p
end

local function rootOf(player: Player): BasePart?
	local c = player.Character
	local r = c and c.PrimaryPart
	return r
end

local function shoulderOf(player: Player, side: string): Vector3?
	local root = rootOf(player)
	if not root then
		return nil
	end
	local off = if side == "L" then Movement.shoulderOffsetL else Movement.shoulderOffsetR
	return (root.CFrame * CFrame.new(off)).Position
end

local function updateCarrySlow(player: Player)
	local slow = 1
	for _, id in heldBy[player] or {} do
		local e = entries[id]
		if e then
			slow = math.min(slow, ItemCore.carrySlow(e.item))
		end
	end
	player:SetAttribute("CarrySlow", slow)
end

local function setHeldAttrs(player: Player)
	local h = heldBy[player] or {}
	player:SetAttribute("HeldL", h.L)
	player:SetAttribute("HeldR", h.R)
	updateCarrySlow(player)
end

-- Attach the item to its owner's hand (or free it when nobody holds it).
local function attach(e: Entry)
	if e.weld then
		e.weld:Destroy()
		e.weld = nil
	end
	local owner = e.item.owner and Players:GetPlayerByUserId(e.item.owner)
	if owner then
		local side = nil
		for s, id in heldBy[owner] or {} do
			if id == e.item.id then
				side = s
			end
		end
		local root = side and rootOf(owner)
		if root then
			-- Held steady in front of the body on the holding side (the hand ball rolls, the root stays upright).
			-- Heavy items held with both hands sit in the middle.
			local both = heldBy[owner].L == e.item.id and heldBy[owner].R == e.item.id
			local x = if both or e.item.hands >= 2 then 0 elseif side == "L" then -0.8 else 0.8
			e.part.Massless = true
			e.part.CanCollide = false
			e.part.AssemblyLinearVelocity = Vector3.zero
			e.part.AssemblyAngularVelocity = Vector3.zero
			e.part.CFrame = root.CFrame * CFrame.new(x, 0.3, -(Movement.bodyRadius + e.item.radius + 0.3))
			local w = Instance.new("WeldConstraint")
			w.Part0, w.Part1 = root, e.part
			w.Parent = e.part
			e.weld = w
			e.part:SetNetworkOwner(owner)
			return
		end
	end
	e.part.Massless = false
	e.part.CanCollide = true
	if e.part:IsDescendantOf(workspace) then
		e.part:SetNetworkOwner(nil) -- dropped items are simulated by the server
	end
end

local function clearHolder(player: Player, id: string)
	local h = heldBy[player]
	if h then
		for side, held in h do
			if held == id then
				h[side] = nil
			end
		end
		setHeldAttrs(player)
	end
end

local function onGrab(player: Player, id: any, side: any)
	if not TokenBucket.take(grabLimit, player, os.clock()) then
		return
	end
	if typeof(id) ~= "string" or (side ~= "L" and side ~= "R") then
		return
	end
	if not enabled then
		return
	end
	local e = entries[id]
	local shoulder = shoulderOf(player, side)
	heldBy[player] = heldBy[player] or {}
	if not e or not shoulder or heldBy[player][side] ~= nil then
		return
	end
	local handle = if e.item.holders.A == nil then "A" else "B"
	local ok = ItemCore.tryGrab(e.item, player.UserId, shoulder, handle, os.clock())
	-- tryGrab measures from the item's last sample; re-check against the live part position
	if ok and (e.part.Position - shoulder).Magnitude - e.item.radius > Movement.grabRange + 1 then
		ItemCore.release(e.item, player.UserId, os.clock())
		ok = false
	end
	if ok then
		heldBy[player][side] = id
		setHeldAttrs(player)
		attach(e)
	end
end

local function dropFrom(player: Player, side: string, throw: boolean, credit: boolean)
	local h = heldBy[player]
	local id = h and h[side]
	if not id then
		return
	end
	local e = entries[id]
	h[side] = nil
	-- a player holding both handles of a heavy item keeps it until both hands let go
	local stillHolding = false
	for _, other in h do
		if other == id then
			stillHolding = true
		end
	end
	if e and not stillHolding then
		if credit then
			ItemCore.release(e.item, player.UserId, os.clock())
		else
			ItemCore.playerLeft(e.item, player.UserId, os.clock())
		end
		attach(e)
		if throw and e.item.state == "World" then
			local root = rootOf(player)
			if root then
				-- capped so an honest running throw always passes the Recycler's path check
				e.part.AssemblyLinearVelocity =
					ItemCore.throwVelocity(root.AssemblyLinearVelocity, root.CFrame.LookVector, caps.maxSpeed)
			end
		end
	end
	setHeldAttrs(player)
end

local function onRelease(player: Player, side: any, throw: any)
	if not TokenBucket.take(releaseLimit, player, os.clock()) then
		return
	end
	if (side ~= "L" and side ~= "R") or typeof(throw) ~= "boolean" then
		return
	end
	dropFrom(player, side, throw, true)
end

local function dropAll(player: Player)
	for _, side in { "L", "R" } do
		dropFrom(player, side, false, false)
	end
end

-- Let go of everything a player holds (caught by a monster), without throw credit.
function ItemService.dropAllFor(player: Player)
	dropAll(player)
end

function ItemService.setEnabled(on: boolean)
	enabled = on
end

-- Let go of one item for a player (all hands on it), without throw credit.
local function dropItemFor(player: Player, id: string)
	for _, side in { "L", "R" } do
		local h = heldBy[player]
		if h and h[side] == id then
			dropFrom(player, side, false, false)
		end
	end
end

-- Holders who drifted too far from the item (or whose item drifted from their hand) let go.
local function enforceLeash(e: Entry)
	local shoulders: { [number]: Vector3 } = {}
	for player, h in heldBy do
		for side, id in h do
			if id == e.item.id then
				local sh = shoulderOf(player, side)
				local cur = shoulders[player.UserId]
				if sh and (cur == nil or (sh - e.part.Position).Magnitude < (cur - e.part.Position).Magnitude) then
					shoulders[player.UserId] = sh
				end
			end
		end
	end
	for _, userId in ItemCore.leash(e.item, shoulders) do
		local p = Players:GetPlayerByUserId(userId)
		if p then
			dropItemFor(p, e.item.id)
		else
			ItemCore.playerLeft(e.item, userId, os.clock())
			attach(e)
		end
	end
end

function ItemService.setDepositCheck(fn: (Entry, number) -> ())
	depositCheck = fn
end

function ItemService.setCaps(newCaps: { maxSpeed: number, terminal: number })
	caps = { maxSpeed = newCaps.maxSpeed, terminal = newCaps.terminal }
end

function ItemService.spawn(plan: { { pos: Vector3, tier: string } }, origin: Vector3)
	ItemService.clear()
	local f = Instance.new("Folder")
	f.Name = "SalvageItems"
	f.Parent = workspace
	folder = f
	killY = origin.Y - 40
	for _, spot in plan do
		nextId += 1
		local id = "item" .. nextId
		local pos = origin + spot.pos + Vector3.new(0, 1, 0)
		local item = ItemCore.new(id, spot.tier, pos, Loot)
		local p = makePart(spot.tier, pos)
		p:SetAttribute("ItemId", id)
		p:SetAttribute("Hands", item.hands)
		p:SetAttribute("Radius", item.radius)
		p.Parent = f
		entries[id] = { item = item, part = p }
	end
end

-- Remove an item for good (after a deposit).
function ItemService.remove(id: string)
	local e = entries[id]
	if not e then
		return
	end
	for player in heldBy do
		clearHolder(player, id)
	end
	entries[id] = nil
	e.part:Destroy()
end

-- Put an item back at a position (failed deposit, fell out of the map). Holders let go.
function ItemService.returnTo(id: string, pos: Vector3)
	local e = entries[id]
	if not e then
		return
	end
	for player in heldBy do
		if ItemCore.holds(e.item, player.UserId) then
			dropAll(player)
		end
	end
	e.part.AssemblyLinearVelocity = Vector3.zero
	e.part.CFrame = CFrame.new(pos + Vector3.new(0, 1, 0))
	e.item.samples = {} -- a server move is not a teleport by the item
	ItemCore.sample(e.item, os.clock(), e.part.Position, caps)
end

function ItemService.clear()
	for player in heldBy do
		heldBy[player] = {}
		setHeldAttrs(player)
	end
	for id in entries do
		entries[id] = nil
	end
	if folder then
		folder:Destroy()
		folder = nil
	end
end

local function sampleAll()
	local now = os.clock()
	for id, e in entries do
		local pos = e.part.Position
		if ItemCore.fellOut(e.item, pos, killY) then
			ItemService.returnTo(id, e.item.lastValid)
		else
			ItemCore.sample(e.item, now, pos, caps)
			-- loot hitting the floor after a drop or throw makes noise, louder for heavier loot
			local vy = e.part.AssemblyLinearVelocity.Y
			if e.item.state == "World" and (e.fallSpeed or 0) > 15 and vy > -3 then
				local weight = Loot.tiers[e.item.tier].weight
				NoiseService.emit(pos, NoiseModel.event("drop", weight, Monsters.noise), nil)
			end
			e.fallSpeed = if e.item.state == "World" then -vy else 0
			if e.item.state == "Held" then
				enforceLeash(e)
			end
			if depositCheck and entries[id] then
				depositCheck(e, now)
			end
		end
	end
end

function ItemService.init()
	Remotes.get("GrabItem").OnServerEvent:Connect(onGrab)
	Remotes.get("ReleaseItem").OnServerEvent:Connect(onRelease)
	Players.PlayerRemoving:Connect(function(player)
		dropAll(player)
		heldBy[player] = nil
		TokenBucket.forget(grabLimit, player)
		TokenBucket.forget(releaseLimit, player)
	end)
	Players.PlayerAdded:Connect(function(player)
		player.CharacterAdded:Connect(function()
			dropAll(player) -- respawned: whatever you held is dropped where it was
		end)
	end)
	task.spawn(function()
		while true do
			task.wait(0.1)
			sampleAll()
		end
	end)
end

return ItemService
