--!strict
-- Two-bone arms for every monkey (local and remote), posed each frame from shoulder to hand.
-- Port of solveArm() in docs/concepts/look-samples.html (segment length 0.62, longer for far hands).
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Movement = require(ReplicatedStorage.Shared.Config.Movement)
local HandVisual = require(ReplicatedStorage.Shared.Core.HandVisual)

local ArmVisuals = {}

local TO_X = CFrame.Angles(0, math.pi / 2, 0) -- cylinder axis X onto the look direction

local function seg(p: BasePart, a: Vector3, b: Vector3)
	local len = (b - a).Magnitude
	if len < 1e-4 then
		return
	end
	p.Size = Vector3.new(len, p.Size.Y, p.Size.Z)
	p.CFrame = CFrame.lookAt((a + b) / 2, b) * TO_X
end

local function solve(model: Model, root: BasePart, side: "L" | "R")
	local arm = model:FindFirstChild("Arm" .. side)
	local hand = model:FindFirstChild("Hand" .. side) :: BasePart?
	if not arm or not hand then
		return
	end
	local s = if side == "L" then -1 else 1
	local shoulderOffset = if side == "L" then Movement.shoulderOffsetL else Movement.shoulderOffsetR
	local S = root.CFrame:PointToWorldSpace(shoulderOffset)
	local H = hand.Position
	local d = (H - S).Magnitude
	local dir = if d > 1e-4 then (H - S) / d else Vector3.yAxis
	-- Elbows bend outward, slightly down and backward (+Z is behind a Roblox character).
	local bend = root.CFrame:VectorToWorldSpace(Vector3.new(s, -0.2, 0.5)).Unit
	bend = (bend - dir * bend:Dot(dir))
	bend = if bend.Magnitude > 1e-4 then bend.Unit else Vector3.yAxis
	-- segments grow with the reach, so a far hand bends the elbow instead of stretching the arm straight
	local L = HandVisual.armSegment(d)
	local E = (S + H) / 2 + bend * math.sqrt(math.max(0, L * L - (d / 2) ^ 2))
	seg(arm:FindFirstChild("Upper") :: BasePart, S, E)
	seg(arm:FindFirstChild("Lower") :: BasePart, E, H)
	local elbow = arm:FindFirstChild("Elbow") :: BasePart
	elbow.CFrame = CFrame.new(E)
end

function ArmVisuals.init()
	RunService.RenderStepped:Connect(function()
		for _, p in Players:GetPlayers() do
			local model = p.Character
			local root = model and model.PrimaryPart
			if model and root then
				solve(model, root, "L")
				solve(model, root, "R")
			end
		end
	end)
end

return ArmVisuals
