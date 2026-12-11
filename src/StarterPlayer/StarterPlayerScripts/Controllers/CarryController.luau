--!strict
-- Grabbing and dropping loot (client side). Sends intent only; the server decides (ItemService).
-- Use (E / X / Use button): grab the nearest item in reach that you are looking at, with a free hand
-- (both free hands for heavy items). Drop (Q / B / Drop button): tap to drop, hold to throw.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local Remotes = require(Shared.Net.Remotes)
local InputController = require(script.Parent.InputController)
local TouchControls = require(script.Parent.TouchControls)

local CarryController = {}

local GRAB_RANGE = Movement.grabRange -- the server allows +1 for lag
local AIM_COS = 0.8 -- the item must be within ~37° of where you look

local player = Players.LocalPlayer
local currentTarget: BasePart? = nil -- the outlined item a click or Use would grab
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

-- The loot item in reach that is closest to the centre of your view.
local function bestItem(root: BasePart, camera: Camera): BasePart?
	local folder = workspace:FindFirstChild("SalvageItems")
	if not folder then
		return nil
	end
	local eye = camera.CFrame.Position
	local look = camera.CFrame.LookVector
	local best, bestCos = nil, AIM_COS
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("ItemId") then
			local radius = (p:GetAttribute("Radius") :: number?) or 0.6
			local near = math.min(
				(p.Position - shoulder(root, "L")).Magnitude,
				(p.Position - shoulder(root, "R")).Magnitude
			) - radius
			local dir = p.Position - eye
			local cos = if dir.Magnitude > 1e-3 then look:Dot(dir.Unit) else 1
			if near <= GRAB_RANGE and cos > bestCos then
				best, bestCos = p, cos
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
	local item = bestItem(root, camera)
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

-- Show which item Use would grab: an outline plus a hint.
local highlight = Instance.new("Highlight")
highlight.FillTransparency = 0.6
highlight.OutlineColor = Color3.fromRGB(255, 214, 80)
highlight.FillColor = Color3.fromRGB(255, 214, 80)
local hintGui = Instance.new("BillboardGui")
hintGui.Size = UDim2.fromOffset(140, 36)
hintGui.StudsOffset = Vector3.new(0, 1.8, 0)
hintGui.AlwaysOnTop = true
local hint = Instance.new("TextLabel")
hint.Size = UDim2.fromScale(1, 1)
hint.BackgroundColor3 = Color3.fromRGB(255, 250, 240)
hint.BackgroundTransparency = 0.15
hint.TextColor3 = Color3.fromRGB(43, 29, 22)
hint.Font = Enum.Font.FredokaOne
hint.TextScaled = true
hint.Parent = hintGui
Instance.new("UICorner", hint).CornerRadius = UDim.new(0, 8)

local function updateTarget()
	local char = player.Character
	local root = char and char.PrimaryPart
	local camera = workspace.CurrentCamera
	local item = if root and camera and #freeSides() > 0 then bestItem(root, camera) else nil
	currentTarget = item
	if item then
		highlight.Adornee = item
		highlight.Parent = item
		hintGui.Adornee = item
		hintGui.Parent = player:FindFirstChild("PlayerGui")
		local key = if UserInputService.TouchEnabled
			then "Use"
			elseif UserInputService.GamepadEnabled then "X"
			else "E"
		hint.Text = key .. ": grab " .. item.Name
	else
		highlight.Parent = nil
		hintGui.Parent = nil
	end
end

-- Id of the outlined loot item, if any (clicking a hand on it grabs it).
function CarryController.targetId(): string?
	local t = currentTarget
	if t and t.Parent then
		local id = t:GetAttribute("ItemId")
		return if typeof(id) == "string" then id else nil
	end
	return nil
end

-- Grab the outlined item with one hand ("L"/"R"). The server checks reach and decides.
function CarryController.grabWith(side: string)
	local id = CarryController.targetId()
	if id and player:GetAttribute("Held" .. side) == nil then
		Remotes.get("GrabItem"):FireServer(id, side)
	end
end

-- The loot part a hand is holding, if any (so the hand can be drawn on it).
function CarryController.heldPart(side: string): BasePart?
	local id = player:GetAttribute("Held" .. side)
	local folder = workspace:FindFirstChild("SalvageItems")
	if id == nil or not folder then
		return nil
	end
	for _, p in folder:GetChildren() do
		if p:IsA("BasePart") and p:GetAttribute("ItemId") == id then
			return p
		end
	end
	return nil
end

function CarryController.init()
	RunService.RenderStepped:Connect(updateTarget)
	table.insert(InputController.listeners, onSnap)
	player:GetAttributeChangedSignal("HeldL"):Connect(updateDropButton)
	player:GetAttributeChangedSignal("HeldR"):Connect(updateDropButton)
end

return CarryController
