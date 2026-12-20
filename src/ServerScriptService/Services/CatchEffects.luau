--!strict
-- How a caught monkey goes, by the monster's weapon (Config/MonsterGear `style`). Kai, 2026-12-14: "a hammer that
-- smashes the monkeys, or scissors that cut them in half". Gore option A: cartoon only, stuffing and black goo,
-- no blood, nothing lingers more than ~2 s. Works on a copy of the monkey, so the real character can go at once.
local Debris = game:GetService("Debris")
local TweenService = game:GetService("TweenService")

local CatchEffects = {}

local STUFFING = Color3.fromRGB(250, 244, 226)
local ICHOR = Color3.fromRGB(16, 14, 18)
local LIFE = 2.6

local function rand(a: number, b: number): number
	return a + math.random() * (b - a)
end

local function folder(): Instance
	return workspace:FindFirstChild("Monsters") or workspace
end

-- A burst of stuffing (and a few blobs of black goo) at `at`.
function CatchEffects.burst(at: Vector3, count: number, spread: number?)
	local sp = spread or 14
	for i = 1, count do
		local bit = Instance.new("Part")
		bit.Shape = Enum.PartType.Ball
		local d = rand(0.3, 0.7)
		bit.Size = Vector3.new(d, d, d)
		bit.Color = if i % 5 == 0 then ICHOR else STUFFING
		bit.Material = Enum.Material.SmoothPlastic
		bit.CanQuery = false
		bit.CanTouch = false
		bit.CFrame = CFrame.new(at)
		bit.AssemblyLinearVelocity = Vector3.new(rand(-sp, sp), rand(8, 22), rand(-sp, sp))
		bit.Parent = folder()
		Debris:AddItem(bit, rand(0.8, 1.4))
	end
end

-- Copy the monkey's visible body (not its client-drawn arms) as loose parts we can play with.
local function copy(character: Model): ({ BasePart }, Vector3)
	local root = character.PrimaryPart
	local centre = if root then root.Position else character:GetPivot().Position
	local out = {}
	for _, d in character:GetDescendants() do
		if d:IsA("BasePart") and d.Transparency < 1 and not (d.Parent and d.Parent.Name:match("^Arm")) then
			local c = d:Clone()
			c:ClearAllChildren()
			c.Anchored = true
			c.CanCollide = false
			c.CanQuery = false
			c.CanTouch = false
			c.Massless = false
			c.Parent = folder()
			Debris:AddItem(c, LIFE)
			table.insert(out, c)
		end
	end
	return out, centre
end

local function fling(p: BasePart, v: Vector3)
	p.Anchored = false
	p.CanCollide = true
	p.AssemblyLinearVelocity = v
	p.AssemblyAngularVelocity = Vector3.new(rand(-8, 8), rand(-8, 8), rand(-8, 8))
end

function CatchEffects.play(style: string, character: Model, monsterAt: Vector3)
	local parts, centre = copy(character)
	local floorY = centre.Y - 0.7
	if style == "smash" then
		-- squashed flat like a pancake, stuffing squirts out the sides
		for _, p in parts do
			local flat = Vector3.new(p.Size.X * 1.5, math.max(0.08, p.Size.Y * 0.12), p.Size.Z * 1.5)
			local at = Vector3.new(p.Position.X, floorY + flat.Y / 2, p.Position.Z)
			TweenService:Create(p, TweenInfo.new(0.1, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				Size = flat,
				CFrame = CFrame.new(at),
			}):Play()
		end
		task.delay(0.1, CatchEffects.burst, Vector3.new(centre.X, floorY + 0.3, centre.Z), 18, 20)
	elseif style == "snip" then
		-- cut in half at the waist: top and bottom fly apart, goo along the cut
		local cutY = centre.Y + 0.6
		local side = (centre - monsterAt) * Vector3.new(1, 0, 1)
		side = if side.Magnitude > 0.01 then side.Unit else Vector3.new(1, 0, 0)
		for _, p in parts do
			local top = p.Position.Y > cutY
			fling(p, (if top then side * 14 + Vector3.new(0, 18, 0) else -side * 6 + Vector3.new(0, 4, 0)))
		end
		CatchEffects.burst(Vector3.new(centre.X, cutY, centre.Z), 14, 10)
		for i = 1, 6 do
			local goo = Instance.new("Part")
			goo.Shape = Enum.PartType.Ball
			goo.Size = Vector3.one * 0.35
			goo.Color = ICHOR
			goo.CanQuery = false
			goo.CanTouch = false
			goo.CFrame = CFrame.new(centre.X + math.cos(i) * 0.5, cutY, centre.Z + math.sin(i) * 0.5)
			goo.AssemblyLinearVelocity = Vector3.new(rand(-6, 6), rand(4, 10), rand(-6, 6))
			goo.Parent = folder()
			Debris:AddItem(goo, 1)
		end
	elseif style == "chop" then
		-- head pops off up, hands fly out sideways, the body topples
		for _, p in parts do
			local rel = p.Position - centre
			if p.Name:match("^Hand") then
				fling(p, Vector3.new(rel.X * 20 + rand(-6, 6), rand(10, 16), rel.Z * 20 + rand(-6, 6)))
			elseif rel.Y > 1.1 then
				fling(p, Vector3.new(0, 24, 0) + rel * 2)
			else
				fling(p, Vector3.new(rand(-3, 3), 2, rand(-3, 3)))
			end
		end
		CatchEffects.burst(centre + Vector3.new(0, 1.1, 0), 12, 8)
	elseif style == "gulp" then
		-- sucked into the monster's mouth and gone
		local mouth = monsterAt + Vector3.new(0, 6.5, 0)
		for _, p in parts do
			TweenService:Create(p, TweenInfo.new(0.35, Enum.EasingStyle.Back, Enum.EasingDirection.In), {
				Size = p.Size * 0.05,
				CFrame = CFrame.new(mouth),
			}):Play()
		end
		task.delay(0.35, CatchEffects.burst, mouth, 6, 5)
	elseif style == "yank" then
		-- reeled in on the hooks, then pop
		for _, p in parts do
			TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
				CFrame = CFrame.new(monsterAt + Vector3.new(0, 3, 0) + (p.Position - centre)),
			}):Play()
		end
		task.delay(0.25, function()
			for _, p in parts do
				p:Destroy()
			end
			CatchEffects.burst(monsterAt + Vector3.new(0, 3, 0), 16)
		end)
	else
		-- "tear" (bare hands and most weapons; Kai, 2026-12-20: "an animation where they get pulled APART"):
		-- lifted up in front of the monster, stretched apart left and right with stuffing strands between,
		-- then it rips: stuffing bursts out and the two halves fly off.
		local toMonkey = Vector3.new(centre.X - monsterAt.X, 0, centre.Z - monsterAt.Z)
		toMonkey = if toMonkey.Magnitude > 0.1 then toMonkey.Unit else Vector3.new(0, 0, -1)
		local across = toMonkey:Cross(Vector3.yAxis).Unit -- the monster's left/right as it holds the monkey
		local held = monsterAt + toMonkey * 3 + Vector3.new(0, 4.5, 0)
		local lift = held - centre
		local left, right = {}, {}
		for _, p in parts do
			table.insert(if (p.Position - centre):Dot(across) >= 0 then right else left, p)
			TweenService:Create(p, TweenInfo.new(0.25, Enum.EasingStyle.Back, Enum.EasingDirection.Out), {
				CFrame = p.CFrame + lift,
			}):Play()
		end
		-- stuffing strands that stretch as the halves part
		local strands = {}
		for i = 1, 4 do
			local s = Instance.new("Part")
			s.Name = "Stuffing"
			s.Anchored = true
			s.CanCollide = false
			s.CanQuery = false
			s.CanTouch = false
			s.Material = Enum.Material.Fabric
			s.Color = if i == 4 then ICHOR else STUFFING
			s.Size = Vector3.new(0.2, 0.2, 0.3)
			s.CFrame = CFrame.lookAt(held + Vector3.new(0, (i - 2.5) * 0.5, 0), held + across + Vector3.new(0, (i - 2.5) * 0.5, 0))
			s.Transparency = 1
			s.Parent = folder()
			Debris:AddItem(s, LIFE)
			table.insert(strands, s)
		end
		task.delay(0.25, function()
			local pull = TweenInfo.new(0.55, Enum.EasingStyle.Quad, Enum.EasingDirection.In)
			for _, group in { { list = left, dir = -1 }, { list = right, dir = 1 } } do
				for _, p in group.list do
					if p.Parent then
						-- each half leans outward as it's pulled, like it's being stretched
						local turn = CFrame.fromAxisAngle(toMonkey, math.rad(25) * group.dir)
						TweenService:Create(p, pull, {
							CFrame = (p.CFrame + across * (2.2 * group.dir)) * turn,
						}):Play()
					end
				end
			end
			for _, s in strands do
				s.Transparency = 0
				TweenService:Create(s, pull, { Size = Vector3.new(0.2, 0.2, 4.6) }):Play()
			end
		end)
		task.delay(0.85, function()
			for _, s in strands do
				s:Destroy()
			end
			CatchEffects.burst(held, 22, 12)
			for _, group in { { list = left, dir = -1 }, { list = right, dir = 1 } } do
				for _, p in group.list do
					if p.Parent then
						fling(p, across * (group.dir * rand(14, 22)) + Vector3.new(0, rand(10, 18), 0))
					end
				end
			end
		end)
	end
end

return CatchEffects
