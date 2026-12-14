--!strict
-- Builds a cosmetic hat (Config/Cosmetics) from parts and welds it to a monkey's head.
local Cosmetics = require(script.Parent.Parent.Config.Cosmetics)

local HatBuilder = {}

local SHAPES = { Ball = Enum.PartType.Ball, Block = Enum.PartType.Block, Cylinder = Enum.PartType.Cylinder }

function HatBuilder.attach(model: Model, hatId: string)
	local item = Cosmetics.byId[hatId]
	local head = model:FindFirstChild("Head")
	if not item or item.kind ~= "hat" or not item.parts or not head or not head:IsA("BasePart") then
		return
	end
	local hat = Instance.new("Model")
	hat.Name = "Hat"
	for i, spec in item.parts do
		local p = Instance.new("Part")
		p.Name = "HatPart" .. i
		p.Shape = SHAPES[spec.shape] or Enum.PartType.Block
		p.Size = Vector3.new(spec.size[1], spec.size[2], spec.size[3])
		p.Color = Color3.fromRGB(spec.color[1], spec.color[2], spec.color[3])
		p.Material = Enum.Material.SmoothPlastic
		p.CanCollide = false
		p.CanTouch = false
		p.CanQuery = false
		p.Massless = true
		local tilt = spec.tilt or { 0, 0, 0 }
		p.CFrame = head.CFrame
			* CFrame.new(spec.at[1], spec.at[2], spec.at[3])
			* CFrame.Angles(math.rad(tilt[1]), math.rad(tilt[2]), math.rad(tilt[3]))
		local weld = Instance.new("WeldConstraint")
		weld.Part0 = head
		weld.Part1 = p
		weld.Parent = p
		p.Parent = hat
	end
	hat.Parent = model
end

return HatBuilder
