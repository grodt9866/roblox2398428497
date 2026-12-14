--!strict
-- When you're out of a game (caught in Hunt, taken by the Drowner) you can keep watching, or leave: "Next game"
-- puts you back in the lobby to wait for your mode's next game, "Change mode" brings the title screen back.
-- The mouse is freed while this shows. Keys: Enter = Next game, M = Change mode; gamepad: d-pad + (A).
local GuiService = game:GetService("GuiService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local Remotes = require(ReplicatedStorage.Shared.Net.Remotes)
local CameraController = require(script.Parent.CameraController)
local MenuHud = require(script.Parent.MenuHud)

local OutPanel = {}

local INK = Color3.fromRGB(43, 29, 22)
local CREAM = Color3.fromRGB(255, 250, 240)
local LEAF = Color3.fromRGB(120, 200, 130)

local function button(parent: Instance, text: string, pos: UDim2, color: Color3): TextButton
	local b = Instance.new("TextButton")
	b.Size = UDim2.fromOffset(200, 60)
	b.Position = pos
	b.AnchorPoint = Vector2.new(0.5, 0)
	b.BackgroundColor3 = color
	b.TextColor3 = INK
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.Text = text
	Instance.new("UICorner", b).CornerRadius = UDim.new(0, 12)
	b.Parent = parent
	return b
end

function OutPanel.init()
	local player = Players.LocalPlayer
	local gui = Instance.new("ScreenGui")
	gui.Name = "OutPanel"
	gui.ResetOnSpawn = false
	gui.DisplayOrder = 3
	gui.Enabled = false
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local frame = Instance.new("Frame")
	frame.Size = UDim2.fromOffset(460, 140)
	frame.Position = UDim2.new(0.5, 0, 1, -300)
	frame.AnchorPoint = Vector2.new(0.5, 0)
	frame.BackgroundColor3 = CREAM
	frame.BackgroundTransparency = 0.1
	Instance.new("UICorner", frame).CornerRadius = UDim.new(0, 14)
	frame.Parent = gui
	local title = Instance.new("TextLabel")
	title.BackgroundTransparency = 1
	title.Size = UDim2.new(1, -20, 0, 40)
	title.Position = UDim2.fromOffset(10, 8)
	title.Font = Enum.Font.FredokaOne
	title.TextScaled = true
	title.TextColor3 = INK
	title.Text = "You're out! Keep watching, or:"
	title.Parent = frame
	local nextGame = button(frame, "Next game", UDim2.new(0.28, 0, 0, 64), LEAF)
	local change = button(frame, "Change mode", UDim2.new(0.72, 0, 0, 64), CREAM)
	gui.Parent = player:WaitForChild("PlayerGui")
	local function rescale()
		local cam = workspace.CurrentCamera
		local h = if cam then cam.ViewportSize.Y else 720
		scale.Scale = math.clamp(h / 720, 0.7, 1.4)
	end
	rescale()

	local function goNext()
		local mode = player:GetAttribute("Mode")
		if typeof(mode) == "string" then
			Remotes.get("PickMode"):FireServer(mode) -- same mode: back to the lobby, in the next game
		end
	end
	local function goChange()
		Remotes.get("LeaveMode"):FireServer()
		MenuHud.onChangeMode()
	end
	nextGame.Activated:Connect(goNext)
	change.Activated:Connect(goChange)
	UserInputService.InputBegan:Connect(function(input, processed)
		if processed or not gui.Enabled then
			return
		end
		if input.KeyCode == Enum.KeyCode.Return then
			goNext()
		elseif input.KeyCode == Enum.KeyCode.M then
			goChange()
		end
	end)

	-- out = you picked a mode, you're not in its game any more, and you have no monkey (you're spectating)
	local wasOut = false
	RunService.RenderStepped:Connect(function()
		local out = player:GetAttribute("Mode") ~= nil
			and player:GetAttribute("InGame") ~= true
			and not (player.Character and player.Character.PrimaryPart)
			and not MenuHud.titleUp
		gui.Enabled = out
		if out ~= wasOut then
			CameraController.mouseFree = out
			if out and UserInputService.GamepadEnabled then
				GuiService.SelectedObject = nextGame
			elseif not out and GuiService.SelectedObject and GuiService.SelectedObject:IsDescendantOf(gui) then
				GuiService.SelectedObject = nil
			end
		end
		wasOut = out
	end)
end

return OutPanel
