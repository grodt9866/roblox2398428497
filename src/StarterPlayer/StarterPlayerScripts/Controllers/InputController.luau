--!strict
-- One frame snapshot of player intent, from PC, gamepad or touch (bindings: GDD §3).
-- Nothing here touches the camera; the camera has its own inputs (CameraController).
local GuiService = game:GetService("GuiService")
local UserInputService = game:GetService("UserInputService")

local TouchControls = require(script.Parent.TouchControls)

export type Snapshot = {
	move: Vector3, -- world-space horizontal, magnitude 0..1 (assisted run)
	stick: Vector3, -- X = strafe, Z = forward (swing control)
	plantL: boolean,
	plantR: boolean,
	handToggle: boolean, -- phone: plant the hand nearer the aim point
	jump: boolean, -- pressed this frame
	use: boolean, -- pressed this frame
	drop: boolean,
	throwHeld: boolean,
	sprint: boolean, -- Shift held, left stick clicked (until you stop), or the phone Sprint toggle
}

local InputController = {}

-- Other controllers (CarryController) see every snapshot the movement loop reads.
InputController.listeners = {} :: { (Snapshot) -> () }

local jumpQueued, useQueued = false, false
local padSprint = false -- left stick click: sprint until the stick is let go
local dropDownAt: number? = nil
local touchDropAt: number? = nil

function InputController.init()
	TouchControls.init()
	UserInputService.InputBegan:Connect(function(input, processed)
		local k = input.KeyCode
		-- Jump works even when a menu button is still selected (it used to swallow Space / A); only typing
		-- in a text box blocks it.
		if (k == Enum.KeyCode.Space or k == Enum.KeyCode.ButtonA) and not UserInputService:GetFocusedTextBox() then
			if not processed or not GuiService.SelectedObject then
				jumpQueued = true
			end
			return
		end
		if processed then
			return
		end
		if k == Enum.KeyCode.E or k == Enum.KeyCode.ButtonX then
			useQueued = true
		elseif k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then
			dropDownAt = os.clock()
		elseif k == Enum.KeyCode.ButtonL3 then
			padSprint = true
		end
	end)
	UserInputService.InputEnded:Connect(function(input)
		local k = input.KeyCode
		if k == Enum.KeyCode.Q or k == Enum.KeyCode.ButtonB then
			dropDownAt = nil
		end
	end)
end

local function keyStick(): Vector3
	local x, z = 0, 0
	if UserInputService:IsKeyDown(Enum.KeyCode.W) then
		z += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.S) then
		z -= 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.D) then
		x += 1
	end
	if UserInputService:IsKeyDown(Enum.KeyCode.A) then
		x -= 1
	end
	return Vector3.new(x, 0, z)
end

local function padStick(): Vector3
	for _, state in UserInputService:GetGamepadState(Enum.UserInputType.Gamepad1) do
		if state.KeyCode == Enum.KeyCode.Thumbstick1 then
			local p = state.Position
			if p.Magnitude > 0.15 then -- dead zone
				return Vector3.new(p.X, 0, p.Y)
			end
		end
	end
	return Vector3.zero
end

function InputController.read(camera: Camera): Snapshot
	local stick = keyStick()
	local pad = padStick()
	if pad.Magnitude < 1e-3 then
		padSprint = false -- stick let go: back to walking
	end
	if stick.Magnitude < 1e-3 then
		stick = pad
	end
	if stick.Magnitude < 1e-3 and TouchControls.enabled then
		stick = Vector3.new(TouchControls.stick.X, 0, TouchControls.stick.Y)
	end
	if stick.Magnitude > 1 then
		stick = stick.Unit
	end

	local look = camera.CFrame.LookVector
	local fwd = Vector3.new(look.X, 0, look.Z)
	fwd = if fwd.Magnitude > 1e-4 then fwd.Unit else Vector3.new(0, 0, -1)
	local right = fwd:Cross(Vector3.yAxis)

	if TouchControls.dropDown then
		touchDropAt = touchDropAt or os.clock()
	else
		touchDropAt = nil
	end
	local snap: Snapshot = {
		move = fwd * stick.Z + right * stick.X,
		stick = stick,
		plantL = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton1)
			or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonL2),
		plantR = UserInputService:IsMouseButtonPressed(Enum.UserInputType.MouseButton2)
			or UserInputService:IsGamepadButtonDown(Enum.UserInputType.Gamepad1, Enum.KeyCode.ButtonR2),
		handToggle = TouchControls.handOn,
		jump = jumpQueued or TouchControls.jumpQueued,
		use = useQueued or TouchControls.useQueued,
		drop = dropDownAt ~= nil or TouchControls.dropDown,
		sprint = UserInputService:IsKeyDown(Enum.KeyCode.LeftShift)
			or UserInputService:IsKeyDown(Enum.KeyCode.RightShift)
			or padSprint
			or TouchControls.sprintOn,
		throwHeld = (dropDownAt ~= nil and os.clock() - (dropDownAt :: number) > 0.3)
			or (touchDropAt ~= nil and os.clock() - (touchDropAt :: number) > 0.3),
	}
	jumpQueued, useQueued = false, false
	TouchControls.jumpQueued, TouchControls.useQueued = false, false
	for _, fn in InputController.listeners do
		fn(snap)
	end
	return snap
end

return InputController
