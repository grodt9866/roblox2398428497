--!strict
-- First-person camera by default (close third person as a setting). Driven only by the mouse,
-- the right stick, or a touch drag that is not the joystick or a button: never by hand control.
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")
local UserInputService = game:GetService("UserInputService")

local TouchControls = require(script.Parent.TouchControls)

local CameraController = {
	thirdPerson = false,
	mouseFree = false, -- set by the Studio tuning panel
	yaw = 0,
	pitch = 0,
	sensitivity = 1, -- player setting (0.3–2), saved with your progress
	follow = nil :: BasePart?, -- Hunt spectating: when you have no character, watch this player from behind
	titleOrbit = false, -- the title screen: slowly circle the lobby
}

local MOUSE_SENS = 0.0035
local PAD_SENS = 3.2 -- rad/s at full stick
local TOUCH_SENS = 0.006
local EYE = Vector3.new(0, 0.85, 0) -- eye height above the root centre
local THIRD_BACK = 7

local HEAD_PARTS =
	{ "Head", "Mask", "Muzzle", "EarL", "EarR", "EyeL", "EyeR", "PupilL", "PupilR", "Body", "Belly" }

local function setLocalHidden(character: Model, hidden: boolean)
	for _, name in HEAD_PARTS do
		local p = character:FindFirstChild(name, true)
		if p and p:IsA("BasePart") then
			p.LocalTransparencyModifier = if hidden then 1 else 0
		end
	end
	local hat = character:FindFirstChild("Hat")
	if hat then
		for _, d in hat:GetDescendants() do
			if d:IsA("BasePart") then
				d.LocalTransparencyModifier = if hidden then 1 else 0
			end
		end
	end
end

function CameraController.lookVector(): Vector3
	return CFrame.fromEulerAnglesYXZ(CameraController.pitch, CameraController.yaw, 0).LookVector
end

function CameraController.init()
	local camera = workspace.CurrentCamera
	camera.CameraType = Enum.CameraType.Scriptable
	local dragTouch: InputObject? = nil

	UserInputService.InputChanged:Connect(function(input, processed)
		if input.UserInputType == Enum.UserInputType.MouseMovement then
			CameraController.yaw -= input.Delta.X * MOUSE_SENS * CameraController.sensitivity
			CameraController.pitch -= input.Delta.Y * MOUSE_SENS * CameraController.sensitivity
		elseif input == dragTouch and not processed then
			CameraController.yaw -= input.Delta.X * TOUCH_SENS * CameraController.sensitivity
			CameraController.pitch -= input.Delta.Y * TOUCH_SENS * CameraController.sensitivity
		end
	end)
	UserInputService.TouchStarted:Connect(function(input, processed)
		if not processed and dragTouch == nil and not TouchControls.isStickTouch(input) then
			dragTouch = input
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == dragTouch then
			dragTouch = nil
		end
	end)

	RunService:BindToRenderStep("SimianCamera", Enum.RenderPriority.Camera.Value, function(dt)
		if CameraController.titleOrbit then
			UserInputService.MouseBehavior = Enum.MouseBehavior.Default
			local pad = workspace:FindFirstChild("SpawnPad", true)
			local centre = if pad and pad:IsA("BasePart") then pad.Position else Vector3.zero
			local a = os.clock() * 0.08
			camera.CFrame = CFrame.lookAt(centre + Vector3.new(math.cos(a) * 30, 16, math.sin(a) * 30), centre + Vector3.new(0, 4, 0))
			return
		end
		if not TouchControls.enabled then
			UserInputService.MouseBehavior = if CameraController.mouseFree
				then Enum.MouseBehavior.Default
				else Enum.MouseBehavior.LockCenter
		end
		for _, state in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
			if state.KeyCode == Enum.KeyCode.Thumbstick2 and state.Position.Magnitude > 0.15 then
				CameraController.yaw -= state.Position.X * PAD_SENS * CameraController.sensitivity * dt
				CameraController.pitch += state.Position.Y * PAD_SENS * CameraController.sensitivity * dt
			end
		end
		CameraController.pitch = math.clamp(CameraController.pitch, -1.45, 1.45)

		local character = Players.LocalPlayer.Character
		local root = character and character.PrimaryPart
		local rot = CFrame.fromEulerAnglesYXZ(CameraController.pitch, CameraController.yaw, 0)
		if not root then
			local target = CameraController.follow
			if target and target.Parent then
				camera.CFrame = rot + target.Position - rot.LookVector * (THIRD_BACK + 3) + Vector3.new(0, 2, 0)
			end
			return
		end
		local eye = root.Position + EYE
		if CameraController.thirdPerson then
			camera.CFrame = rot + eye - rot.LookVector * THIRD_BACK + Vector3.new(0, 1, 0)
			setLocalHidden(character :: Model, false)
		else
			camera.CFrame = rot + eye
			setLocalHidden(character :: Model, true)
		end
	end)
end

return CameraController
