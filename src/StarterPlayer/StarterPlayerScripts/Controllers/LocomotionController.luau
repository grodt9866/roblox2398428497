--!strict
-- Runs the pure movement core on the client every physics step and applies the result to
-- the local character: Root velocity toward the stepped position, AlignPosition targets for hands.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local Movement = require(Shared.Config.Movement)
local Hunt = require(Shared.Config.Hunt)
local LocomotionCore = require(Shared.Core.LocomotionCore)
local AssistDriver = require(Shared.Core.AssistDriver)
local SwingDriver = require(Shared.Core.SwingDriver)
local MovementScale = require(Shared.Core.MovementScale)
local HandAction = require(Shared.Core.HandAction)
local HandVisual = require(Shared.Core.HandVisual)
local RobloxWorld = require(Shared.Adapters.RobloxWorld)
local InputController = require(script.Parent.InputController)
local CameraController = require(script.Parent.CameraController)
local CarryController = require(script.Parent.CarryController)

local LocomotionController = {
	paused = false, -- the title screen is up: don't move
}

type Rig = {
	model: Model,
	root: BasePart,
	handL: BasePart,
	handR: BasePart,
	orient: AlignOrientation,
	state: LocomotionCore.State,
	assist: AssistDriver.AssistState,
	swing: SwingDriver.SwingState,
}

local rig: Rig? = nil

-- Round speed mutator (Turbo): the server sets your MoveScale attribute for a Salvage run; scale our Movement copy.
local baseMovement = table.clone(Movement)
local function applyMoveScale()
	local scale = Players.LocalPlayer:GetAttribute("MoveScale")
	if typeof(scale) ~= "number" or scale ~= scale or scale < 0.05 or scale > 2 then
		scale = 1
	end
	local slow = Players.LocalPlayer:GetAttribute("CarrySlow") -- one hand on a heavy item
	if typeof(slow) ~= "number" or slow ~= slow or slow < 0.3 or slow > 1 then
		slow = 1
	end
	local base = baseMovement
	if Players.LocalPlayer:GetAttribute("HuntRole") == "Monster" then
		-- the Hunt monster: faster on the ground, worse at climbing (Config/Hunt)
		base = table.clone(baseMovement)
		for k, v in Hunt.monster do
			base[k] = v
		end
	end
	for k, v in MovementScale.apply(base, (scale :: number) * (slow :: number)) do
		local movementAny: any = Movement
		movementAny[k] = v
	end
end
Players.LocalPlayer:GetAttributeChangedSignal("MoveScale"):Connect(applyMoveScale)
Players.LocalPlayer:GetAttributeChangedSignal("CarrySlow"):Connect(applyMoveScale)
Players.LocalPlayer:GetAttributeChangedSignal("HuntRole"):Connect(applyMoveScale)
applyMoveScale()
local world = RobloxWorld.new({})
local EYE = Vector3.new(0, 0.85, 0)

local function characterList(): { Instance }
	local list = {}
	for _, p in Players:GetPlayers() do
		if p.Character then
			table.insert(list, p.Character)
		end
	end
	return list
end

local function setup(model: Model)
	local root = model:WaitForChild("HumanoidRootPart") :: BasePart
	local humanoid = model:WaitForChild("Humanoid") :: Humanoid
	humanoid:ChangeState(Enum.HumanoidStateType.Physics)
	humanoid.AutoRotate = false
	root.CustomPhysicalProperties = PhysicalProperties.new(1, 0, 0, 100, 100) -- no friction: the core moves us

	-- Cancel Roblox gravity on the root: the core applies its own.
	local att = Instance.new("Attachment")
	att.Name = "CoreAttachment"
	att.Parent = root
	local antiGravity = Instance.new("VectorForce")
	antiGravity.Attachment0 = att
	antiGravity.RelativeTo = Enum.ActuatorRelativeTo.World
	antiGravity.ApplyAtCenterOfMass = true
	antiGravity.Force = Vector3.new(0, root.AssemblyMass * workspace.Gravity, 0)
	antiGravity.Parent = root
	local orient = Instance.new("AlignOrientation")
	orient.Mode = Enum.OrientationAlignmentMode.OneAttachment
	orient.Attachment0 = att
	orient.RigidityEnabled = true
	orient.Parent = root

	rig = {
		model = model,
		root = root,
		handL = model:WaitForChild("HandL") :: BasePart,
		handR = model:WaitForChild("HandR") :: BasePart,
		orient = orient,
		state = LocomotionCore.new(root.Position),
		assist = AssistDriver.new(),
		swing = SwingDriver.new(),
	}
	world.setIgnore(characterList())
end

-- Hunt monster lunge (server-confirmed): freeze for the wind-up, then pounce.
local frozenUntil = 0
local pounceAt: number? = nil
local pounceSpeed = Hunt.lungeSpeed
function LocomotionController.lunge(windup: number, speed: number?)
	frozenUntil = os.clock() + windup
	pounceAt = frozenUntil
	pounceSpeed = speed or Hunt.lungeSpeed
end

-- After a climb-over, a hand still held down doesn't re-grab until you let go and click again.
local heldThroughMantle = { L = false, R = false }
local function updatePlant(r: Rig, side: "L" | "R", want: boolean, aimFrom: Vector3, aim: Vector3)
	if not want then
		heldThroughMantle[side] = false
	end
	if r.state.mantle then
		if r.swing[side].active then
			SwingDriver.release(r.swing, side)
		end
		heldThroughMantle[side] = want
		return
	end
	if heldThroughMantle[side] then
		return
	end
	local active = r.swing[side].active
	if want and not active then
		SwingDriver.plant(r.swing, side, r.state, aimFrom, aim, world, Movement) -- retried each frame while held
	elseif not want and active then
		SwingDriver.release(r.swing, side)
	end
end

-- Click handling per hand: a fresh press on outlined loot grabs it (and that press never plants);
-- a hand holding loot doesn't plant on the world.
local pressed = { L = false, R = false }
local pressGrabbed = { L = false, R = false }
local function handWants(side: "L" | "R", want: boolean): boolean
	local holding = Players.LocalPlayer:GetAttribute("Held" .. side) ~= nil
	if want and not pressed[side] then
		local action = HandAction.onPress(holding, CarryController.targetId())
		pressGrabbed[side] = action == "grab"
		if action == "grab" then
			CarryController.grabWith(side)
		end
	end
	pressed[side] = want
	if not want then
		pressGrabbed[side] = false
	end
	return want and not holding and not pressGrabbed[side]
end

local function onStep(dt: number)
	local r = rig
	if not r or not r.model.Parent then
		return
	end
	local camera = workspace.CurrentCamera
	local snap = InputController.read(camera)
	local look = CameraController.lookVector()
	local s = r.state
	local now = os.clock()
	if LocomotionController.paused or now < frozenUntil then
		-- title screen up, or the monster's lunge wind-up: crouch in place (then pounce along the view)
		snap.move = Vector3.zero
		snap.jump = false
		snap.plantL, snap.plantR, snap.handToggle = false, false, false
	elseif pounceAt and now >= pounceAt then
		pounceAt = nil
		local flat = Vector3.new(look.X, 0, look.Z)
		flat = if flat.Magnitude > 1e-3 then flat.Unit else Vector3.new(0, 0, -1)
		s.vel = flat * pounceSpeed + Vector3.new(0, Hunt.lungeUp, 0)
		s.grounded = false
		s.coyote = 0
		s.noGrab = math.max(s.noGrab, 0.4)
	end
	s.root = r.root.Position -- accept what Roblox physics did (pushed by boxes, etc.)
	local aimFrom = s.root + EYE

	local wantL, wantR = snap.plantL, snap.plantR
	if snap.handToggle and not wantL and not wantR then
		-- phone Hand toggle: keep whichever hand is already planted, else pick the side you're looking toward
		if r.swing.L.active then
			wantL = true
		elseif r.swing.R.active then
			wantR = true
		else
			local right = camera.CFrame.RightVector
			if look:Dot(right) >= 0 then
				wantR = true
			else
				wantL = true
			end
		end
	end
	local jump = snap.jump
	if jump and (r.swing.L.active or r.swing.R.active) then
		-- Jump while planted = let go and fling along the camera (GDD §3).
		wantL, wantR = false, false
	end
	wantL, wantR = handWants("L", wantL), handWants("R", wantR)
	updatePlant(r, "L", wantL, aimFrom, look)
	updatePlant(r, "R", wantR, aimFrom, look)

	local left, right
	local swinging = r.swing.L.active or r.swing.R.active
	if swinging then
		left, right = SwingDriver.intents(r.swing, s, snap.stick, look, dt, Movement)
	else
		left, right = AssistDriver.intents(r.assist, s, snap.move, dt, Movement, snap.sprint)
	end
	local before = s.root
	LocomotionCore.step(
		s,
		{ left = left, right = right, jump = jump, aim = look, noFling = not swinging, move = snap.move },
		world,
		dt,
		Movement
	)

	if dt > 0 then
		r.root.AssemblyLinearVelocity = (s.root - before) / dt
	end
	local yaw = math.atan2(-look.X, -look.Z)
	r.orient.CFrame = CFrame.Angles(0, yaw, 0)
	local driveL = r.handL:FindFirstChild("Drive") :: AlignPosition
	local driveR = r.handR:FindFirstChild("Drive") :: AlignPosition
	-- a hand holding loot is drawn on the loot it holds
	local heldL, heldR = CarryController.heldPart("L"), CarryController.heldPart("R")
	driveL.Position = if heldL
		then heldL.Position
		else HandVisual.follow(driveL.Position, s.left.pos, s.left.planted, dt)
	driveR.Position = if heldR
		then heldR.Position
		else HandVisual.follow(driveR.Position, s.right.pos, s.right.planted, dt)
end

function LocomotionController.init()
	local player = Players.LocalPlayer
	player.CharacterAdded:Connect(setup)
	if player.Character then
		task.spawn(setup, player.Character)
	end
	Players.PlayerAdded:Connect(function(p)
		p.CharacterAdded:Connect(function()
			world.setIgnore(characterList())
		end)
	end)
	for _, p in Players:GetPlayers() do
		p.CharacterAdded:Connect(function()
			world.setIgnore(characterList())
		end)
	end
	RunService.PreSimulation:Connect(onStep)
end

return LocomotionController
