--!strict
-- Dresses a monkey in its skin (Config/Cosmetics fur items): fur material and see-through, glowing eyes, a pattern
-- (stripes, spots or patches stuck onto the body and head) and an effect (sparkles, fire or a glow). Used by the
-- server on real characters and by the shop's previews.
local CollectionService = game:GetService("CollectionService")

local Cosmetics = require(script.Parent.Parent.Config.Cosmetics)

local SkinBuilder = {}

local function rgb(c: { number }): Color3
	return Color3.fromRGB(c[1], c[2], c[3])
end

local function stick(model: Model, to: BasePart, name: string, size: Vector3, cf: CFrame, color: Color3, neon: boolean): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Shape = Enum.PartType.Ball
	p.Size = size
	p.CFrame = cf
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.Massless = true
	p.CastShadow = false
	local w = Instance.new("WeldConstraint")
	w.Part0 = to
	w.Part1 = p
	w.Parent = p
	p.Parent = model
	return p
end

-- Points spread evenly over a sphere (golden-angle spiral), so patterns look the same every time.
local function dirs(n: number): { Vector3 }
	local out = {}
	for i = 0, n - 1 do
		local y = 1 - (i + 0.5) / n * 2
		local r = math.sqrt(1 - y * y)
		local a = i * 2.39996
		table.insert(out, Vector3.new(math.cos(a) * r, y, math.sin(a) * r))
	end
	return out
end

-- Pattern bits on one ellipsoid part (`radii` = half its size). The face side (-Z) of the head stays clear.
local function pattern(model: Model, part: BasePart, kind: string, colors: { Color3 }, neon: boolean, isHead: boolean)
	local radii = part.Size / 2
	local k = 0
	local function place(dir: Vector3, size: Vector3, tilt: number)
		if isHead and dir.Z < -0.2 then
			return
		end
		k += 1
		local pos = part.CFrame:PointToWorldSpace(Vector3.new(dir.X * radii.X, dir.Y * radii.Y, dir.Z * radii.Z) * 0.97)
		local out = part.CFrame:VectorToWorldSpace(dir)
		local cf = CFrame.lookAt(pos, pos + out) * CFrame.Angles(0, 0, tilt)
		local bit = stick(model, part, "Pattern", size, cf, colors[(k - 1) % #colors + 1], neon)
		bit:SetAttribute("Phase", k * 0.13)
	end
	if kind == "stripes" then
		-- curved bands down the back and sides
		local n = if isHead then 5 else 9
		for i = 1, n do
			local a = math.pi * 0.35 + (i - 1) / (n - 1) * math.pi * 1.3 -- around the back, skipping the front
			for _, y in { -0.45, 0, 0.45 } do
				local d = Vector3.new(math.cos(a), y, math.sin(a)).Unit
				place(d, Vector3.new(0.12, 0.42, 0.08) * (if isHead then 0.9 else 1), 0.25)
			end
		end
	elseif kind == "spots" then
		for _, d in dirs(if isHead then 14 else 22) do
			place(d, Vector3.new(0.2, 0.2, 0.07), 0)
		end
	elseif kind == "patches" then
		for _, d in dirs(if isHead then 4 else 6) do
			place(d, Vector3.new(0.5, 0.42, 0.08), 0.6)
		end
	end
end

function SkinBuilder.apply(model: Model, furId: string)
	local item = Cosmetics.byId[furId]
	if not item or item.kind ~= "fur" or not item.fur then
		return
	end
	local fur = rgb(item.fur)
	local material = if item.material then (Enum.Material :: any)[item.material] else nil
	for _, d in model:GetDescendants() do
		if d:IsA("BasePart") and d.Color == fur and d.Name ~= "HumanoidRootPart" then
			if material then
				d.Material = material
			end
			if item.see then
				d.Transparency = item.see
			end
			if item.rainbow == "fur" then
				CollectionService:AddTag(d, "SkinRainbow")
			end
		end
	end
	if item.eyes then
		local pupils = model:FindFirstChild("Pupils")
		for _, pp in if pupils then pupils:GetChildren() else {} do
			if pp:IsA("BasePart") then
				pp.Color = rgb(item.eyes)
				pp.Material = Enum.Material.Neon
			end
		end
	end
	local body = model:FindFirstChild("Body")
	local head = model:FindFirstChild("Head")
	if item.pattern then
		local colors = {}
		for _, c in item.pattern.colors do
			table.insert(colors, rgb(c))
		end
		local neon = item.pattern.neon == true
		if body and body:IsA("BasePart") then
			pattern(model, body, item.pattern.kind, colors, neon, false)
		end
		if head and head:IsA("BasePart") then
			pattern(model, head, item.pattern.kind, colors, neon, true)
		end
	end
	if item.rainbow == "pattern" or item.rainbow == "glitch" then
		for _, d in model:GetChildren() do
			if d.Name == "Pattern" then
				CollectionService:AddTag(d, if item.rainbow == "glitch" then "SkinGlitch" else "SkinRainbow")
			end
		end
		if item.rainbow == "glitch" and body then
			CollectionService:AddTag(body, "SkinGlitch")
		end
	end
	local glow = if item.glow then rgb(item.glow) else fur
	local effects = item.effects or {}
	if body and body:IsA("BasePart") then
		if table.find(effects, "sparkle") then
			local sp = Instance.new("Sparkles")
			sp.SparkleColor = glow
			sp.Parent = body
		end
		if table.find(effects, "fire") and head and head:IsA("BasePart") then
			local f = Instance.new("Fire")
			f.Size = 2
			f.Heat = 4
			f.Color = glow
			f.SecondaryColor = Color3.fromRGB(255, 80, 20)
			f.Parent = head
		end
		if table.find(effects, "smoke") then
			local sm = Instance.new("Smoke")
			sm.Color = glow
			sm.Size = 0.6
			sm.RiseVelocity = 2
			sm.Opacity = 0.15
			sm.Parent = body
		end
		if table.find(effects, "glow") then
			local l = Instance.new("PointLight")
			l.Color = glow
			l.Range = 8
			l.Brightness = 1.5
			l.Parent = body
		end
	end
end

return SkinBuilder
