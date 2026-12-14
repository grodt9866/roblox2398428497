--!strict
-- Animated skins (Config/Cosmetics `rainbow`): parts tagged SkinRainbow cycle through the rainbow, SkinGlitch
-- parts flicker between glitch colours. Drawn on each client only (the server just tags the parts).
local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local SkinFx = {}

local GLITCH = {
	Color3.fromRGB(255, 0, 200),
	Color3.fromRGB(0, 255, 255),
	Color3.fromRGB(0, 255, 0),
	Color3.fromRGB(10, 10, 10),
	Color3.fromRGB(255, 255, 255),
}

function SkinFx.init()
	local nextGlitch = 0
	RunService.RenderStepped:Connect(function()
		local t = os.clock()
		for _, p in CollectionService:GetTagged("SkinRainbow") do
			if p:IsA("BasePart") then
				local phase = p:GetAttribute("Phase")
				local h = (t * 0.3 + (if typeof(phase) == "number" then phase else 0)) % 1
				p.Color = Color3.fromHSV(h, 0.85, 1)
			end
		end
		if t >= nextGlitch then
			nextGlitch = t + 0.08
			for _, p in CollectionService:GetTagged("SkinGlitch") do
				if p:IsA("BasePart") and math.random() < 0.35 then
					p.Color = GLITCH[math.random(1, #GLITCH)]
				end
			end
		end
	end)
end

return SkinFx
