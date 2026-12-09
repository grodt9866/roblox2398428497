--!strict
-- Grabbing and dropping loot (client side). Sends intent only; the server decides (ItemService).
-- Use (E / X / Use button): grab the nearest item in reach that you are looking at, with a free hand
-- (both free hands for heavy items). Drop (Q / B / Drop button): tap to drop, hold to throw.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local Remotes = require(Shared.Net.Remotes)
local InputController = require(script.Parent.InputController)
local TouchControls = require(script.Parent.TouchControls)

local CarryController = {}

local GRAB_RANGE = 3.0 -- a little under the server's 3.2 so lag doesn't cause rejections

local player = Players.LocalPlayer
local wasDropping, wasThrow = false, false

local function shoulder(root: BasePart, side: string): Vector3
	local off = if side == "L" then Movement.shoulderOffsetL else Movement.shoulderOffsetR
	return (root.CFrame * CFrame.new(off)).Position
end

local function freeSides(): { string }
	local sides = {}
	for _, s in { "L", "R" } do
		if player:GetAttribute("Held" .. s) == nil then
			table.insert(sides, s)
		end
	end
	return sides
end

local function bestItem(root: BasePart, look: Vector3): BasePart?
	local folder = workspace:FindFirstChild("SalvageItems")
	if not folder then
		return nil
	end
	local best, bestScore = nil, math.huge
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("ItemId") then
			local radius = (p:GetAttribute("Radius") :: number?) or 0.6
			local near = math.min(
				(p.Position - shoulder(root, "L")).Magnitude,
				(p.Position - shoulder(root, "R")).Magnitude
			) - radius
			local dir = p.Position - root.Position
			local facing = if dir.Magnitude > 1e-3 then look:Dot(dir.Unit) else 1
			if near <= GRAB_RANGE and facing > 0.2 then
				local score = near - facing * 2
				if score < bestScore then
					best, bestScore = p, score
				end
			end
		end
	end
	return best
end

local function tryGrab()
	local char = player.Character
	local root = char and char.PrimaryPart
	local camera = workspace.CurrentCamera
	if not root or not camera then
		return
	end
	local item = bestItem(root, camera.CFrame.LookVector)
	local sides = freeSides()
	if not item or #sides == 0 then
		return
	end
	local id = item:GetAttribute("ItemId")
	local hands = (item:GetAttribute("Hands") :: number?) or 1
	local grab = Remotes.get("GrabItem")
	grab:FireServer(id, sides[1])
	if hands >= 2 and sides[2] then
		grab:FireServer(id, sides[2])
	end
end

local function onSnap(snap: InputController.Snapshot)
	if snap.use then
		tryGrab()
	end
	if snap.drop then
		wasThrow = wasThrow or snap.throwHeld
	elseif wasDropping then -- Drop released: tap = drop, hold = throw
		for _, s in { "L", "R" } do
			if player:GetAttribute("Held" .. s) ~= nil then
				Remotes.get("ReleaseItem"):FireServer(s, wasThrow)
			end
		end
		wasThrow = false
	end
	wasDropping = snap.drop
end

local function updateDropButton()
	local b = (TouchControls :: any).dropButton
	if b then
		b.Visible = player:GetAttribute("HeldL") ~= nil or player:GetAttribute("HeldR") ~= nil
	end
end

function CarryController.init()
	table.insert(InputController.listeners, onSnap)
	player:GetAttributeChangedSignal("HeldL"):Connect(updateDropButton)
	player:GetAttributeChangedSignal("HeldR"):Connect(updateDropButton)
end

return CarryController
