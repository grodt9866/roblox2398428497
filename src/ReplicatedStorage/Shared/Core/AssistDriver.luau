--!strict
-- Assisted movement: turns a move stick into alternating hand plants, so assisted
-- running uses exactly the same physics as manual arm locomotion.
local Vec = if script then require(script.Parent.Parent.Util.Vec) else require("../Util/Vec")
local LocomotionCore = if script then require(script.Parent.LocomotionCore) else require("./LocomotionCore")

type HandIntent = LocomotionCore.HandIntent
type State = LocomotionCore.State

export type AssistState = { active: "L" | "R", along: number, dir: Vector3? }

local REST = Vec.new(0, -0.9, 0.3)

local AssistDriver = {}

function AssistDriver.new(): AssistState
	return { active = "L", along = 0, dir = nil }
end

local function handOffset(shoulder: Vector3, dir: Vector3, along: number, lift: number, cfg: any): Vector3
	return shoulder + dir * along + Vec.new(0, cfg.assistHandDrop + lift, 0)
end

function AssistDriver.intents(
	a: AssistState,
	_s: State,
	move: Vector3,
	dt: number,
	cfg: any,
	sprint: boolean? -- false = walk; true or nil = sprint
): (HandIntent, HandIntent)
	local mag = math.min(move.Magnitude, 1)
	if mag < 0.05 then
		a.dir = nil
		return { offset = cfg.shoulderOffsetL + REST, grip = false },
			{ offset = cfg.shoulderOffsetR + REST, grip = false }
	end
	local dir = move.Unit
	local switch = false
	if a.dir == nil or (a.dir :: Vector3):Dot(dir) < cfg.assistTurnDot then
		switch = true
	end
	a.dir = dir
	local speed = if sprint == false then cfg.walkSpeed else cfg.assistRunSpeed
	a.along -= speed * cfg.assistSpeedScale * mag * dt
	if a.along < -cfg.assistStroke then
		switch = true
	end
	if switch then
		a.active = if a.active == "L" then "R" else "L"
		a.along = cfg.assistStroke
	end

	local planted = { grip = true, offset = Vec.new(0, 0, 0) }
	local free = { grip = false, offset = Vec.new(0, 0, 0) }
	if a.active == "L" then
		planted.offset = handOffset(cfg.shoulderOffsetL, dir, a.along, 0, cfg)
		free.offset = handOffset(cfg.shoulderOffsetR, dir, cfg.assistStroke, cfg.assistLift, cfg)
		return planted, free
	end
	planted.offset = handOffset(cfg.shoulderOffsetR, dir, a.along, 0, cfg)
	free.offset = handOffset(cfg.shoulderOffsetL, dir, cfg.assistStroke, cfg.assistLift, cfg)
	return free, planted
end

return AssistDriver
