--!strict
-- Phone/tablet controls (GDD §3): left-thumb joystick, right-side Jump / Hand (toggle) / Sprint (toggle) / Use / Drop.
-- Buttons are at least 72 px and scale with the screen through UIScale.
local Players = game:GetService("Players")
local UserInputService = game:GetService("UserInputService")

local TouchControls = {
	stick = Vector2.zero, -- x = strafe, y = forward, magnitude 0..1
	handOn = false, -- Hand toggle state
	sprintOn = false, -- Sprint toggle state
	jumpQueued = false,
	useQueued = false,
	dropDown = false,
	enabled = false,
}

local MIN_BUTTON = 72
local STICK_RADIUS = 60

local function button(parent: Instance, name: string, text: string, pos: UDim2): TextButton
	local b = Instance.new("TextButton")
	b.Name = name
	b.Text = text
	b.Size = UDim2.fromOffset(MIN_BUTTON, MIN_BUTTON)
	b.Position = pos
	b.AnchorPoint = Vector2.new(0.5, 0.5)
	b.BackgroundColor3 = Color3.fromRGB(255, 250, 240)
	b.BackgroundTransparency = 0.25
	b.TextColor3 = Color3.fromRGB(43, 29, 22)
	b.Font = Enum.Font.FredokaOne
	b.TextScaled = true
	b.AutoButtonColor = true
	local corner = Instance.new("UICorner")
	corner.CornerRadius = UDim.new(0.5, 0)
	corner.Parent = b
	b.Parent = parent
	return b
end

function TouchControls.init()
	if not UserInputService.TouchEnabled then
		return
	end
	TouchControls.enabled = true
	local gui = Instance.new("ScreenGui")
	gui.Name = "TouchControls"
	gui.ResetOnSpawn = false
	gui.IgnoreGuiInset = true
	local scale = Instance.new("UIScale")
	scale.Parent = gui
	local function rescale()
		local cam = workspace.CurrentCamera
		local short = math.min(cam.ViewportSize.X, cam.ViewportSize.Y)
		-- tablets (short side > 700 px) get 20% larger buttons (GDD §3)
		scale.Scale = math.max(1, short / 400) * (if short > 700 then 1.2 else 1)
	end
	rescale()
	workspace.CurrentCamera:GetPropertyChangedSignal("ViewportSize"):Connect(rescale)

	local jump = button(gui, "Jump", "Jump", UDim2.new(1, -70, 1, -80))
	local hand = button(gui, "Hand", "Hand", UDim2.new(1, -160, 1, -70))
	local use = button(gui, "Use", "Use", UDim2.new(1, -80, 1, -170))
	local drop = button(gui, "Drop", "Drop", UDim2.new(1, -170, 1, -160))
	local sprint = button(gui, "Sprint", "Sprint", UDim2.new(1, -250, 1, -70))
	drop.Visible = false -- shown while carrying (CarryController)
	local touchAny: any = TouchControls
	touchAny.dropButton = drop

	jump.Activated:Connect(function()
		TouchControls.jumpQueued = true
	end)
	hand.Activated:Connect(function()
		TouchControls.handOn = not TouchControls.handOn
		hand.BackgroundColor3 = if TouchControls.handOn then Color3.fromRGB(255, 200, 90) else Color3.fromRGB(255, 250, 240)
	end)
	sprint.Activated:Connect(function()
		TouchControls.sprintOn = not TouchControls.sprintOn
		sprint.BackgroundColor3 = if TouchControls.sprintOn
			then Color3.fromRGB(255, 200, 90)
			else Color3.fromRGB(255, 250, 240)
	end)
	use.Activated:Connect(function()
		TouchControls.useQueued = true
	end)
	drop.MouseButton1Down:Connect(function()
		TouchControls.dropDown = true
	end)
	drop.MouseButton1Up:Connect(function()
		TouchControls.dropDown = false
	end)

	-- Joystick: a touch that starts on the left 40% of the screen (and not on a button).
	local base = Instance.new("Frame")
	base.Name = "Stick"
	base.Size = UDim2.fromOffset(STICK_RADIUS * 2, STICK_RADIUS * 2)
	base.AnchorPoint = Vector2.new(0.5, 0.5)
	base.BackgroundTransparency = 0.6
	base.Visible = false
	Instance.new("UICorner", base).CornerRadius = UDim.new(0.5, 0)
	base.Parent = gui

	local stickInput: InputObject? = nil
	local origin = Vector2.zero
	UserInputService.TouchStarted:Connect(function(input, processed)
		if processed or stickInput then
			return
		end
		local p = Vector2.new(input.Position.X, input.Position.Y)
		if p.X < workspace.CurrentCamera.ViewportSize.X * 0.4 then
			stickInput = input
			origin = p
			base.Position = UDim2.fromOffset(p.X / scale.Scale, p.Y / scale.Scale)
			base.Visible = true
		end
	end)
	UserInputService.TouchMoved:Connect(function(input)
		if input == stickInput then
			local d = (Vector2.new(input.Position.X, input.Position.Y) - origin) / (STICK_RADIUS * scale.Scale)
			if d.Magnitude > 1 then
				d = d.Unit
			end
			TouchControls.stick = Vector2.new(d.X, -d.Y)
		end
	end)
	UserInputService.TouchEnded:Connect(function(input)
		if input == stickInput then
			stickInput = nil
			TouchControls.stick = Vector2.zero
			base.Visible = false
		end
	end)

	gui.Parent = Players.LocalPlayer:WaitForChild("PlayerGui")
end

-- True if this touch belongs to the joystick (so the camera ignores it).
function TouchControls.isStickTouch(input: InputObject): boolean
	return TouchControls.enabled
		and input.UserInputType == Enum.UserInputType.Touch
		and input.Position.X < workspace.CurrentCamera.ViewportSize.X * 0.4
end

return TouchControls
