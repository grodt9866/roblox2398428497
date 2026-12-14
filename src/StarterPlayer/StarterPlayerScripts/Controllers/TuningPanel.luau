--!strict
-- Studio-only live tuning (F2). Edits the client's Movement table, tells the server guard
-- the new max fling, and prints the values so Kai can paste them back into Config/Movement.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Movement = require(ReplicatedStorage.Shared.Config.Movement) :: any
local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local Monsters = require(ReplicatedStorage.Shared.Config.Monsters)
local CameraController = require(script.Parent.CameraController)

local TuningPanel = {}

type Field = { key: string, step: number, min: number, max: number }
local FIELDS: { Field } = {
	{ key = "reach", step = 0.1, min = 1, max = 5 },
	-- the Listener (sent to the server, Studio only)
	{ key = "listener.patrolSpeed", step = 1, min = 0, max = 30 },
	{ key = "listener.chaseSpeed", step = 1, min = 0, max = 40 },
	{ key = "listener.hearRange", step = 5, min = 0, max = 200 },
	-- grabbing and swinging control
	{ key = "plantAssist", step = 1, min = 0, max = 30 },
	{ key = "swingEase", step = 0.02, min = 0, max = 0.4 },
	{ key = "swingPullDot", step = 0.05, min = 0.5, max = 1 },
	{ key = "climbPullY", step = 0.05, min = 0, max = 1 },
	{ key = "climbLookY", step = 0.05, min = -1, max = 1 },
	{ key = "mantleHeight", step = 0.1, min = 0, max = 5 },
	{ key = "mantleTime", step = 0.05, min = 0.1, max = 1 },
	{ key = "flingMinHold", step = 0.02, min = 0, max = 0.5 },
	{ key = "grabEase", step = 0.02, min = 0, max = 0.4 },
	{ key = "maxFling", step = 1, min = 10, max = 120 },
	{ key = "flingMax", step = 0.05, min = 1, max = 3 },
	{ key = "chainSpeed", step = 1, min = 5, max = 80 },
	{ key = "assistRunSpeed", step = 1, min = 5, max = 60 },
	{ key = "walkSpeed", step = 1, min = 3, max = 40 },
	{ key = "jumpSpeed", step = 1, min = 5, max = 80 },
	{ key = "gravityY", step = 5, min = -400, max = -10 },
	-- air steering
	{ key = "airTurnRate", step = 30, min = 0, max = 1080 },
	{ key = "airTurnKeep", step = 0.05, min = 0.3, max = 1 },
	-- wall jump
	{ key = "wallJumpSpeed", step = 1, min = 10, max = 50 },
	{ key = "wallJumpPush", step = 0.05, min = 0, max = 1.5 },
	{ key = "wallJumpCooldown", step = 0.05, min = 0, max = 1 },
	{ key = "maxWallJumps", step = 1, min = 1, max = 20 },
	{ key = "wallProbe", step = 0.05, min = 0.1, max = 1.5 },
	-- wall run
	{ key = "wallRunMinSpeed", step = 1, min = 5, max = 45 },
	{ key = "wallRunMaxAngle", step = 5, min = 10, max = 85 },
	{ key = "wallRunTime", step = 0.05, min = 0.3, max = 3 },
	{ key = "wallRunDrop", step = 0.5, min = 0, max = 20 },
	{ key = "wallRunMaxRise", step = 0.5, min = 0, max = 20 },
	{ key = "wallRunExitSpeed", step = 1, min = 0, max = 30 },
	{ key = "wallRunSteerOff", step = 0.05, min = 0, max = 1 },
	{ key = "wallRunStick", step = 0.5, min = 0, max = 10 },
	{ key = "wallRunPopOff", step = 1, min = 0, max = 20 },
}

local function get(key: string): number
	local listenerKey = key:match("^listener%.(.+)$")
	if listenerKey then
		return (Monsters.listener :: any)[listenerKey]
	end
	return if key == "gravityY" then Movement.gravity.Y else Movement[key]
end

local function set(key: string, v: number)
	local listenerKey = key:match("^listener%.(.+)$")
	if listenerKey then
		local listenerAny: any = Monsters.listener
		listenerAny[listenerKey] = v
	elseif key == "gravityY" then
		Movement.gravity = Vector3.new(0, v, 0)
	else
		Movement[key] = v
	end
end

local function dump()
	local parts = {}
	for _, f in FIELDS do
		table.insert(parts, ("%s = %s"):format(f.key, tostring(get(f.key))))
	end
	print("[Tuning] " .. table.concat(parts, ", "))
	local l = Monsters.listener
	Remotes.get("TuningApplied"):FireServer({
		maxFling = Movement.maxFling,
		listener = { patrolSpeed = l.patrolSpeed, chaseSpeed = l.chaseSpeed, hearRange = l.hearRange },
	})
end

function TuningPanel.init()
	if not RunService:IsStudio() then
		return
	end
	local gui = Instance.new("ScreenGui")
	gui.Name = "TuningPanel"
	gui.ResetOnSpawn = false
	gui.Enabled = false
	local frame = Instance.new("ScrollingFrame") -- many settings: scroll inside the panel
	frame.Size = UDim2.fromOffset(310, math.min(34 * #FIELDS + 10, 440))
	frame.CanvasSize = UDim2.fromOffset(0, 34 * #FIELDS + 10)
	frame.ScrollBarThickness = 8
	frame.Position = UDim2.fromOffset(10, 60)
	frame.BackgroundColor3 = Color3.fromRGB(30, 30, 34)
	frame.BackgroundTransparency = 0.2
	frame.Parent = gui
	for i, f in FIELDS do
		local row = Instance.new("TextLabel")
		row.Size = UDim2.fromOffset(200, 30)
		row.TextScaled = false
		row.Position = UDim2.fromOffset(8, 5 + (i - 1) * 34)
		row.BackgroundTransparency = 1
		row.TextColor3 = Color3.new(1, 1, 1)
		row.TextXAlignment = Enum.TextXAlignment.Left
		row.Font = Enum.Font.BuilderSans
		row.TextSize = 18
		row.Parent = frame
		local function refresh()
			row.Text = ("%s: %.2f"):format(f.key, get(f.key))
		end
		refresh()
		for j, sign in { -1, 1 } do
			local b = Instance.new("TextButton")
			b.Size = UDim2.fromOffset(36, 30)
			b.Position = UDim2.fromOffset(210 + (j - 1) * 42, 5 + (i - 1) * 34)
			b.Text = if sign < 0 then "–" else "+"
			b.TextSize = 22
			b.Parent = frame
			b.Activated:Connect(function()
				set(f.key, math.clamp(get(f.key) + sign * f.step, f.min, f.max))
				refresh()
				dump()
			end)
		end
	end
	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
	UserInputService.InputBegan:Connect(function(input, processed)
		if not processed and input.KeyCode == Enum.KeyCode.F2 then
			gui.Enabled = not gui.Enabled
			CameraController.mouseFree = gui.Enabled
		end
	end)
end

return TuningPanel
