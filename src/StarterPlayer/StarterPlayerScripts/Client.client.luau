-- Client entry point: initialise controllers in order.
local Controllers = script.Parent:WaitForChild("Controllers")

require(Controllers.InputController).init()
require(Controllers.CameraController).init()
require(Controllers.LocomotionController).init()
require(Controllers.ArmVisuals).init()
require(Controllers.TuningPanel).init()
