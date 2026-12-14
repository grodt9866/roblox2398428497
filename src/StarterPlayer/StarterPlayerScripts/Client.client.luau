-- Client entry point: initialise controllers in order.
local Players = game:GetService("Players")
local Controllers = script.Parent:WaitForChild("Controllers")

-- Our own controls replace Roblox's default movement (and its touch thumbstick/jump button).
local playerModule = Players.LocalPlayer:WaitForChild("PlayerScripts"):WaitForChild("PlayerModule", 10)
if playerModule then
	local ok, err = pcall(function()
		local playerControls: any = require(playerModule :: ModuleScript)
		playerControls:GetControls():Disable()
	end)
	if not ok then
		warn("[Client] could not disable default controls: " .. tostring(err))
	end
end

-- No Reset button: it would let a cornered monkey escape the monster (falls off the map respawn by themselves).
task.spawn(function()
	local StarterGui = game:GetService("StarterGui")
	for _ = 1, 10 do
		if pcall(function()
			StarterGui:SetCore("ResetButtonCallback", false)
		end) then
			return
		end
		task.wait(1)
	end
end)

require(Controllers.InputController).init()
require(Controllers.CameraController).init()
require(Controllers.LocomotionController).init()
require(Controllers.ArmVisuals).init()
require(Controllers.CarryController).init()
require(Controllers.SalvageHud).init()
require(Controllers.HuntHud).init()
require(Controllers.SkinFx).init()
require(Controllers.MonsterAttackHud).init()
require(Controllers.MonkeyAbilityHud).init()
require(Controllers.MenuHud).init()
require(Controllers.HighWaterHud).init()
require(Controllers.OutPanel).init()
require(Controllers.PartyHud).init()
require(Controllers.TitleScreen).init()
require(Controllers.TuningPanel).init()
