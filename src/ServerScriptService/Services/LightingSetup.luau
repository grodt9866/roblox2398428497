--!strict
-- One bright, friendly look for the whole game (ART_DIRECTION: maps are friendly and bright; only monsters are
-- scary). Set once at server start: early-afternoon sun, light ambient so shade and indoor corners never go dark,
-- a soft clear sky haze (no fog), and a very gentle warm colour lift. Indoor areas also get ceiling light panels
-- from Decor.ceilingLights in the map builders.
local Lighting = game:GetService("Lighting")

local LightingSetup = {}

local function child(className: string, name: string): Instance
	local existing = Lighting:FindFirstChild(name)
	if existing and existing.ClassName == className then
		return existing
	end
	local inst = Instance.new(className)
	inst.Name = name
	inst.Parent = Lighting
	return inst
end

function LightingSetup.apply()
	Lighting.ClockTime = 13
	Lighting.GeographicLatitude = 30
	Lighting.Brightness = 3
	Lighting.Ambient = Color3.fromRGB(150, 150, 160)
	Lighting.OutdoorAmbient = Color3.fromRGB(175, 175, 185)
	Lighting.EnvironmentDiffuseScale = 1
	Lighting.EnvironmentSpecularScale = 0.3
	Lighting.ExposureCompensation = 0.25
	Lighting.ShadowSoftness = 0.4
	Lighting.GlobalShadows = true
	Lighting.FogEnd = 100000
	Lighting.FogStart = 0

	-- soft, thin haze: just enough to give distance a sky tint, never fog
	local atmosphere = child("Atmosphere", "GrabaAtmosphere") :: Atmosphere
	atmosphere.Density = 0.22
	atmosphere.Offset = 0.1
	atmosphere.Color = Color3.fromRGB(215, 230, 245)
	atmosphere.Decay = Color3.fromRGB(190, 215, 240)
	atmosphere.Glare = 0
	atmosphere.Haze = 0.6

	-- a barely-there warm lift so colours read cheerful (no darkening, no tint you'd notice)
	local grade = child("ColorCorrectionEffect", "GrabaColour") :: ColorCorrectionEffect
	grade.Brightness = 0.02
	grade.Contrast = 0.05
	grade.Saturation = 0.1
	grade.TintColor = Color3.fromRGB(255, 252, 245)
end

return LightingSetup
