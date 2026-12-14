--!strict
-- High Water (GDD §4.3): 7 rounds on Storm Dock or Spillway. The tide rises each round; a monkey who stays in the
-- water too long is taken by the Drowner (a pale lure light and bubbles warn first). Floating crates ride the tide
-- and sink while you stand on them, pallets and logs drift, crane hooks swing, sluice gates rise and fall.
-- The server owns the water level, who's in the water, eliminations and rewards.
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage.Shared
local HighWater = require(Shared.Config.HighWater)
local Arenas = require(Shared.Config.Arenas)
local HighWaterRound = require(Shared.Core.HighWaterRound)
local Rewards = require(Shared.Core.Rewards)
local Remotes = require(Shared.Net.Remotes)
local ArenaBuilder = require(script.Parent.ArenaBuilder)
local CharacterService = require(script.Parent.CharacterService)
local PlayerDataService = require(script.Parent.PlayerDataService)

local HighWaterService = {}

local ORIGIN = Vector3.new(300, 0, 350)
local LOBBY_SECONDS = 10
local TICK = 0.1
local WATER_DEPTH = 80
local LURE = Color3.fromRGB(225, 255, 235)
local EEL = Color3.fromRGB(40, 70, 80)
local FOAM = Color3.fromRGB(240, 250, 255)

local run: HighWaterRound.Run? = nil

local function toastMode(text: string)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") == "HighWater" then
			Remotes.get("Toast"):FireClient(p, text)
		end
	end
end

local function rootOf(p: Player): BasePart?
	local c = p.Character
	return c and c.PrimaryPart
end

local function lobbyPoint(): CFrame
	local pad = workspace:FindFirstChild("SpawnPad", true)
	if pad and pad:IsA("BasePart") then
		return pad.CFrame * CFrame.new(0, pad.Size.Y / 2 + 1.5, 0)
	end
	return CFrame.new(0, 10, 0)
end

local function ball(parent: Instance, size: number, color: Color3, neon: boolean?): Part
	local p = Instance.new("Part")
	p.Shape = Enum.PartType.Ball
	p.Size = Vector3.one * size
	p.Color = color
	p.Material = if neon then Enum.Material.Neon else Enum.Material.SmoothPlastic
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.Parent = parent
	return p
end

-- The warning: a pale lure light bobs up next to you and bubbles rise.
local function lure(at: Vector3, seconds: number)
	local m = Instance.new("Model")
	m.Name = "DrownerLure"
	local light = ball(m, 1.2, LURE, true)
	local glow = Instance.new("PointLight")
	glow.Color = LURE
	glow.Range = 12
	glow.Brightness = 3
	glow.Parent = light
	local stalk = Instance.new("Part")
	stalk.Size = Vector3.new(0.25, 3, 0.25)
	stalk.Color = EEL
	stalk.Anchored, stalk.CanCollide, stalk.CanQuery, stalk.CanTouch = true, false, false, false
	stalk.Parent = m
	m.Parent = workspace
	task.spawn(function()
		local t0 = os.clock()
		while os.clock() - t0 < seconds and m.Parent do
			local t = os.clock() - t0
			local p = at + Vector3.new(2.5 * math.sin(t * 3), 0.6 + 0.3 * math.sin(t * 9), 2.5 * math.cos(t * 3))
			light.CFrame = CFrame.new(p)
			stalk.CFrame = CFrame.new(p - Vector3.new(0, 2, 0))
			if math.random() < 0.4 then
				local bub = ball(workspace, 0.4 + math.random() * 0.4, FOAM)
				bub.Transparency = 0.3
				bub.CFrame = CFrame.new(at + Vector3.new(math.random() * 3 - 1.5, -1, math.random() * 3 - 1.5))
				task.delay(0.6, function()
					bub:Destroy()
				end)
			end
			task.wait(0.05)
		end
		m:Destroy()
	end)
end

-- The Drowner: a long pale-eyed eel lunges up out of the water and pulls the monkey under. Non-graphic.
local function drowner(at: Vector3)
	local m = Instance.new("Model")
	m.Name = "Drowner"
	local segs = {}
	for i = 1, 6 do
		table.insert(segs, ball(m, 3.2 - i * 0.3, EEL))
	end
	local head = segs[1]
	for _, side in { -1, 1 } do
		local eye = ball(m, 0.6, LURE, true)
		eye.Name = "Eye"
		eye:SetAttribute("Side", side)
	end
	local light = ball(m, 1, LURE, true)
	light.Name = "Lure"
	m.Parent = workspace
	-- splash
	for _ = 1, 10 do
		local s = ball(workspace, 0.6 + math.random(), FOAM)
		s.CFrame = CFrame.new(at + Vector3.new(math.random() * 4 - 2, math.random() * 2, math.random() * 4 - 2))
		task.delay(0.7, function()
			s:Destroy()
		end)
	end
	task.spawn(function()
		local t0 = os.clock()
		local LIFE = 1.1
		while os.clock() - t0 < LIFE do
			local t = (os.clock() - t0) / LIFE
			local rise = math.sin(t * math.pi) * 5 -- up, then back under
			for i, s in segs do
				local back = (i - 1) * 1.6
				s.CFrame = CFrame.new(at + Vector3.new(-back * 0.5, rise - back * 0.9 - 1, back * 0.3))
			end
			local hp = head.Position
			for _, e in m:GetChildren() do
				if e.Name == "Eye" then
					e.CFrame = CFrame.new(hp + Vector3.new(0.9, 0.7, (e:GetAttribute("Side") :: number) * 0.8))
				end
			end
			light.CFrame = CFrame.new(hp + Vector3.new(1.5, 2.6, 0))
			task.wait(0.03)
		end
		m:Destroy()
	end)
end

type Mover = { part: BasePart, kind: string, home: CFrame, amp: number, sink: number, index: number }

local function moveParts(movers: { Mover }, r: HighWaterRound.Run, level: number, dt: number, alive: { Vector3 })
	local t = os.clock()
	for _, mv in movers do
		local p, home = mv.part, mv.home
		if mv.kind == "float" or mv.kind == "drift" then
			local half = p.Size.Y / 2
			local top = p.Position.Y + half
			local occupied = false
			for _, pos in alive do
				local d = pos - p.Position
				if math.abs(d.X) < p.Size.X / 2 + 0.5 and math.abs(d.Z) < p.Size.Z / 2 + 0.5 and pos.Y > top - 1 and pos.Y < top + 5 then
					occupied = true
					break
				end
			end
			if mv.kind == "float" then
				mv.sink = math.clamp(
					mv.sink + (if occupied then HighWater.sinkSpeed else -HighWater.riseBack) * dt,
					0,
					HighWater.maxSink
				)
			end
			local y = math.max(home.Position.Y, ORIGIN.Y + level + half - 0.6 - mv.sink)
			local off = Vector3.zero
			if mv.kind == "drift" and r.round >= HighWater.driftFromRound then
				off = Vector3.new(mv.amp * math.sin(t * math.pi * 2 / 10 + mv.index), 0, 0)
			end
			p.CFrame = CFrame.new(home.Position.X + off.X, y, home.Position.Z) * home.Rotation
		elseif mv.kind == "hook" then
			local rope = p:FindFirstChild("Rope") :: BasePart?
			local len = if rope then (rope:GetAttribute("Length") :: number) else 10
			local pivot = home.Position + Vector3.new(0, p.Size.Y / 2 + len, 0)
			local angle = 0
			if r.round >= HighWater.swingFromRound then
				angle = math.asin(math.clamp(mv.amp / len, 0, 0.9)) * math.sin(t * math.pi * 2 / 4 + mv.index)
			end
			local hookAt = pivot + Vector3.new(0, -len * math.cos(angle), len * math.sin(angle))
			p.CFrame = CFrame.new(hookAt - Vector3.new(0, p.Size.Y / 2, 0))
			if rope then
				rope.CFrame = CFrame.lookAt((pivot + hookAt) / 2, hookAt)
			end
		elseif mv.kind == "gate" then
			local y = home.Position.Y + mv.amp * (0.5 - 0.5 * math.cos(t * math.pi * 2 / 10 + mv.index * 2.1))
			p.CFrame = CFrame.new(home.Position.X, y, home.Position.Z) * home.Rotation
		end
	end
end

local function broadcast(r: HighWaterRound.Run, now: number, mapName: string)
	local left = math.max(0, math.ceil(r.phaseEnds - now))
	local aliveN = HighWaterRound.aliveCount(r)
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") ~= "HighWater" then
			continue
		end
		local playing = table.find(r.players, p.UserId) ~= nil
		local title, info
		if r.phase == "Intro" then
			title = ("High Water: %s"):format(mapName)
			info = ("Get high and stay dry! Water in %d"):format(left)
		elseif r.phase == "Round" then
			title = ("Round %d / %d  ·  %d"):format(r.round, HighWater.rounds, left)
			info = ("%d monkeys dry · Stay out of the water!"):format(aliveN)
		elseif r.phase == "Break" then
			title = ("Round %d done! Tide rises in %d"):format(r.round, left)
			info = ("%d monkeys dry"):format(aliveN)
		else
			title = if aliveN > 0 then "The dry monkeys win!" else "The Drowner got everyone!"
			info = "Back to the lobby in " .. left
		end
		local role = if not playing then "Watching" elseif r.alive[p.UserId] then "Dry" else "Out"
		Remotes.get("ModeState"):FireClient(p, {
			mode = "HighWater",
			title = title,
			info = info,
			role = role,
			danger = r.phase == "Round",
		})
	end
end

local function payOut(r: HighWaterRound.Run)
	for _, id in r.players do
		local p = Players:GetPlayerByUserId(id)
		if p then
			local rounds, won = HighWaterRound.standing(r, id)
			local bananas = Rewards.forHighWater(rounds, won)
			PlayerDataService.reward(p, bananas, (" (%d rounds dry%s)"):format(rounds, if won then ", you won!" else ""), function(d)
				d.rounds += 1
				if won then
					d.wins += 1
				end
			end)
		end
	end
end

-- Play one High Water game with everyone who picked High Water. Returns when it's over.
local function playOnce(mapId: string?)
	local ids, maps = {}, {}
	for _, a in Arenas.list do
		if a.mode == "HighWater" then
			table.insert(maps, a.id)
		end
	end
	local id = mapId or maps[math.random(1, #maps)]
	local a = Arenas.byId[id]
	local participants: { Player } = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") == "HighWater" then
			table.insert(ids, p.UserId)
			table.insert(participants, p)
		end
	end
	if #ids == 0 then
		return
	end
	local map = ArenaBuilder.build(id, ORIGIN)
	local water = Instance.new("Part")
	water.Name = "Water"
	water.Anchored, water.CanCollide, water.CanQuery, water.CanTouch = true, false, false, false
	water.Size = Vector3.new(a.size.X - 1, WATER_DEPTH, a.size.Z - 1)
	water.Color = Color3.fromRGB(70, 150, 215)
	water.Material = Enum.Material.Glass
	water.Transparency = 0.35
	water.Parent = map

	local movers: { Mover } = {}
	for _, d in map:GetDescendants() do
		if d:IsA("BasePart") and d:GetAttribute("Kind") then
			table.insert(movers, {
				part = d,
				kind = d:GetAttribute("Kind") :: string,
				home = d:GetAttribute("Home") :: CFrame,
				amp = d:GetAttribute("Amp") :: number,
				sink = 0,
				index = #movers + 1,
			})
		end
	end

	local r = HighWaterRound.new(HighWater, ids, os.clock())
	run = r
	local spots = {}
	for _, s in a.spawns do
		table.insert(spots, CFrame.new(ORIGIN + s))
	end
	CharacterService.modes.HighWater = {
		spawnAt = spots,
		spawnPointFor = function(p: Player): CFrame?
			return if r.alive[p.UserId] then nil else lobbyPoint()
		end,
	}
	for _, p in participants do
		p:SetAttribute("InGame", true)
		task.spawn(CharacterService.spawn, p)
	end
	toastMode(
		("High Water on %s! The tide rises every round. Climb high, stay dry: the Drowner waits in the water."):format(a.name)
	)

	local level = HighWaterRound.waterLevel(r, os.clock())
	local lastT = os.clock()
	local warned: { [number]: boolean } = {}
	local alivePos: { Vector3 } = {}
	local hb = RunService.Heartbeat:Connect(function()
		local now = os.clock()
		local dt = math.min(now - lastT, 0.1)
		lastT = now
		level = HighWaterRound.waterLevel(r, now)
		water.CFrame = CFrame.new(ORIGIN.X, ORIGIN.Y + level - WATER_DEPTH / 2, ORIGIN.Z)
		local ok, err = pcall(moveParts, movers, r, level, dt, alivePos)
		if not ok then
			warn("[HighWater] " .. tostring(err))
		end
	end)

	local nextBroadcast = 0
	local paid = false
	while true do
		local now = os.clock()
		HighWaterRound.tick(r, now)
		if r.phase == "Results" and now >= r.phaseEnds then
			break
		end
		table.clear(alivePos)
		for _, p in participants do
			local root = if p.Parent then rootOf(p) else nil
			if not p.Parent then
				HighWaterRound.leave(r, p.UserId)
			elseif r.alive[p.UserId] and root then
				table.insert(alivePos, root.Position)
				local inWater = root.Position.Y - ORIGIN.Y < level - 0.4
				if inWater and not warned[p.UserId] and (r.phase == "Round" or r.phase == "Break") then
					warned[p.UserId] = true
					lure(Vector3.new(root.Position.X, ORIGIN.Y + level, root.Position.Z), HighWaterRound.drownerDelay(HighWater, r.round))
				elseif not inWater then
					warned[p.UserId] = nil
				end
				if HighWaterRound.wet(r, now, p.UserId, inWater) then
					drowner(Vector3.new(root.Position.X, ORIGIN.Y + level, root.Position.Z))
					p:SetAttribute("InGame", nil) -- out: free to watch, wait for the next game or change mode
					local c = p.Character
					p.Character = nil
					if c then
						c:Destroy()
					end
					toastMode(
						("The Drowner got %s! %d left."):format(p.DisplayName, HighWaterRound.aliveCount(r))
					)
				end
			end
		end
		if now >= nextBroadcast then
			nextBroadcast = now + 0.25
			broadcast(r, now, a.name)
		end
		if r.phase == "Results" and not paid then
			paid = true
			payOut(r)
		end
		task.wait(TICK)
	end

	hb:Disconnect()
	run = nil
	CharacterService.modes.HighWater = nil
	map:Destroy()
	for _, p in participants do
		p:SetAttribute("InGame", nil)
		-- back to the lobby, unless they already left for another mode
		if p.Parent and p:GetAttribute("Mode") == "HighWater" then
			task.spawn(CharacterService.spawn, p)
		end
	end
end

local function waiting(): { Player }
	local out = {}
	for _, p in Players:GetPlayers() do
		if p:GetAttribute("Mode") == "HighWater" then
			table.insert(out, p)
		end
	end
	return out
end

-- Runs games back to back while anyone has High Water picked; a short countdown in the lobby between them.
local MIN_REAL = 2

function HighWaterService.init()
	task.spawn(function()
		while true do
			-- Kai, 2026-12-14: no game until at least 2 real players picked it
			if #waiting() < MIN_REAL then
				for _, p in waiting() do
					Remotes.get("ModeState"):FireClient(p, {
						mode = "HighWater",
						title = "High Water",
						info = ("Waiting for players: %d / %d"):format(#waiting(), MIN_REAL),
						role = "Waiting",
						danger = false,
					})
				end
				task.wait(1)
				continue
			end
			local start = os.clock() + LOBBY_SECONDS
			while os.clock() < start and #waiting() >= MIN_REAL do
				for _, p in waiting() do
					Remotes.get("ModeState"):FireClient(p, {
						mode = "HighWater",
						title = "High Water",
						info = ("Next game in %d · %d monkeys ready"):format(math.ceil(start - os.clock()), #waiting()),
						role = "Waiting",
						danger = false,
					})
				end
				task.wait(0.5)
			end
			if #waiting() >= MIN_REAL then
				local ok, err = pcall(playOnce, nil)
				if not ok then
					warn("[HighWater] game failed: " .. tostring(err))
					CharacterService.modes.HighWater = nil
					run = nil
					local leftover = workspace:FindFirstChild("Arena_stormdock") or workspace:FindFirstChild("Arena_spillway")
					if leftover then
						leftover:Destroy()
					end
					for _, p in waiting() do
						p:SetAttribute("InGame", nil)
						task.spawn(CharacterService.spawn, p)
					end
					task.wait(5)
				end
			end
		end
	end)
end

function HighWaterService.isPlaying(userId: number): boolean
	local r = run
	return r ~= nil and r.alive[userId] == true
end

return HighWaterService
