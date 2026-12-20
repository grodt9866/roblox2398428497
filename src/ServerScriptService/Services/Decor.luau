--!strict
-- Shared decor kit for every map (Kai, 2026-12-20: "make the maps more detailed"). Small props built from Parts in
-- code (no assets): barrels, taped crate stacks, plants and bushes, benches, cones, bins, buoys, wall pipes,
-- posters, vents, trims, floor lines, bunting, hazard stripes and ceiling light panels.
--
-- Rules every piece follows:
--   * A seeded Random per map, so a map looks the same every game.
--   * Anchored, CanCollide/CanQuery/CanTouch off and no shadows. Hands spherecast with RespectCanCollide, so decor
--     can never catch a hand or block a body; it is only something to look at.
--   * Every prop is checked against the map's real geometry (Decor.block) and keep-clear spots (spawns, the monster
--     cage, the recycler, the hub, loot spawns) before it is placed, so it never covers a path or a platform.
-- All positions here are map-local: relative to the map origin `o`, floor at y = 0.
local Decor = {}

export type Box = { min: Vector3, max: Vector3 }
export type Theme = {
	trim: Color3, -- base and top trims (window frames on glass walls)
	band: Color3?, -- painted stripe along solid walls
	accents: { Color3 }, -- barrels, crate tape, posters, flags
	props: { string }, -- floor props along the walls (keys of PROPS)
	posters: { string }?, -- wall poster texts (solid walls only)
	glass: boolean?, -- see-through walls: no posters, pipes or vents; frame posts instead
	pipes: boolean?,
	vents: boolean?,
	bunting: boolean?,
	floorLine: Color3?, -- painted walkway line along the walls
	roofProps: boolean?, -- small props on flat roofs (Rooftops)
}
-- a tiny seeded random (Park-Miller), the same every game for the same seed
export type Rng = {
	NextNumber: (Rng, number?, number?) -> number,
	NextInteger: (Rng, number, number) -> number,
	state: number,
}

local function newRng(seed: number): Rng
	local rng = {} :: Rng
	rng.state = math.max(1, math.floor(seed) % 2147483646)
	function rng.NextNumber(self: Rng, lo: number?, hi: number?): number
		self.state = (self.state * 16807) % 2147483647
		local u = self.state / 2147483647
		local a, b = lo or 0, hi or 1
		return a + (b - a) * u
	end
	function rng.NextInteger(self: Rng, lo: number, hi: number): number
		return math.min(hi, lo + math.floor(self:NextNumber() * (hi - lo + 1)))
	end
	return rng
end

export type Ctx = {
	folder: Folder,
	o: CFrame,
	rng: Rng,
	blocked: { Box },
	clear: { { at: Vector3, r: number } },
	count: number,
}

local UPRIGHT = CFrame.Angles(0, 0, math.rad(90)) -- Roblox cylinders run along X; this stands them up
local DARK = Color3.fromRGB(60, 58, 66)
local CRATE = Color3.fromRGB(214, 164, 100)
local LEAF = { Color3.fromRGB(80, 170, 80), Color3.fromRGB(110, 195, 90), Color3.fromRGB(60, 150, 90) }
local FLOWER = {
	Color3.fromRGB(255, 120, 150),
	Color3.fromRGB(255, 210, 80),
	Color3.fromRGB(170, 130, 240),
	Color3.fromRGB(255, 255, 255),
	Color3.fromRGB(255, 150, 80),
}
local POT = Color3.fromRGB(206, 120, 80)
local LIGHT = Color3.fromRGB(255, 246, 225)
local STEEL = Color3.fromRGB(170, 175, 185)
local HAZARD = Color3.fromRGB(250, 205, 60)

-- ── building blocks ─────────────────────────────────────────────────────────────────────────────────────────────

local function dpart(ctx: Ctx, name: string, size: Vector3, cf: CFrame, color: Color3, material: Enum.Material?): Part
	local p = Instance.new("Part")
	p.Name = name
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Size = size
	p.CFrame = ctx.o * cf
	p.Color = color
	p.Material = material or Enum.Material.SmoothPlastic
	p.TopSurface = Enum.SurfaceType.Smooth
	p.BottomSurface = Enum.SurfaceType.Smooth
	p.Parent = ctx.folder
	ctx.count += 1
	return p
end

-- upright cylinder standing on `base` (height h, diameter d)
local function cyl(ctx: Ctx, name: string, base: CFrame, h: number, d: number, color: Color3, material: Enum.Material?): Part
	local p = dpart(ctx, name, Vector3.new(h, d, d), base * CFrame.new(0, h / 2, 0) * UPRIGHT, color, material)
	p.Shape = Enum.PartType.Cylinder
	return p
end

local function ball(ctx: Ctx, name: string, cf: CFrame, d: number, color: Color3, material: Enum.Material?): Part
	local p = dpart(ctx, name, Vector3.one * d, cf, color, material)
	p.Shape = Enum.PartType.Ball
	return p
end

local function pick<T>(ctx: Ctx, list: { T }): T
	return list[ctx.rng:NextInteger(1, #list)]
end

local function label(board: BasePart, text: string, faces: { Enum.NormalId }, color: Color3?)
	for _, face in faces do
		local gui = Instance.new("SurfaceGui")
		gui.Face = face
		gui.PixelsPerStud = 30
		local l = Instance.new("TextLabel")
		l.Size = UDim2.fromScale(0.9, 0.8)
		l.Position = UDim2.fromScale(0.05, 0.1)
		l.BackgroundTransparency = 1
		l.Text = text
		l.TextScaled = true
		l.TextWrapped = true
		l.Font = Enum.Font.FredokaOne
		l.TextColor3 = color or Color3.fromRGB(43, 29, 22)
		l.Parent = gui
		gui.Parent = board
	end
end

-- ── context, blocking and free-space checks ────────────────────────────────────────────────────────────────────

function Decor.new(parent: Instance, o: CFrame, seed: number): Ctx
	local folder = Instance.new("Folder")
	folder.Name = "Decor"
	folder.Parent = parent
	return { folder = folder, o = o, rng = newRng(seed), blocked = {}, clear = {}, count = 0 }
end

-- a stable seed from a map id, so each map has its own layout that never changes
function Decor.seedFor(id: string): number
	local s = 17
	for i = 1, #id do
		s = (s * 31 + string.byte(id, i)) % 1000003
	end
	return s
end

function Decor.blockBox(ctx: Ctx, min: Vector3, max: Vector3)
	table.insert(ctx.blocked, { min = min, max = max })
end

-- Mark a real map part as solid for decor placement. padXZ widens it sideways; fullHeight covers floor to sky
-- (moving High Water parts, whose height changes with the tide).
function Decor.block(ctx: Ctx, p: BasePart, padXZ: number?, fullHeight: number?)
	local cf = ctx.o:ToObjectSpace(p.CFrame)
	local hs = p.Size / 2
	local r, u, l = cf.RightVector, cf.UpVector, cf.LookVector
	local ext = Vector3.new(
		math.abs(r.X) * hs.X + math.abs(u.X) * hs.Y + math.abs(l.X) * hs.Z,
		math.abs(r.Y) * hs.X + math.abs(u.Y) * hs.Y + math.abs(l.Y) * hs.Z,
		math.abs(r.Z) * hs.X + math.abs(u.Z) * hs.Y + math.abs(l.Z) * hs.Z
	)
	local pad = padXZ or 0
	local min = cf.Position - ext - Vector3.new(pad, 0, pad)
	local max = cf.Position + ext + Vector3.new(pad, 0, pad)
	if fullHeight then
		min = Vector3.new(min.X, -1, min.Z)
		max = Vector3.new(max.X, fullHeight, max.Z)
	end
	Decor.blockBox(ctx, min, max)
end

-- keep a round spot (radius r, from floor up to 14 studs above `at`) free of decor
function Decor.keepClear(ctx: Ctx, at: Vector3, r: number)
	table.insert(ctx.clear, { at = at, r = r })
end

function Decor.isFree(ctx: Ctx, min: Vector3, max: Vector3): boolean
	for _, b in ctx.blocked do
		if
			min.X < b.max.X
			and max.X > b.min.X
			and min.Y < b.max.Y
			and max.Y > b.min.Y
			and min.Z < b.max.Z
			and max.Z > b.min.Z
		then
			return false
		end
	end
	for _, c in ctx.clear do
		local dx = math.clamp(c.at.X, min.X, max.X) - c.at.X
		local dz = math.clamp(c.at.Z, min.Z, max.Z) - c.at.Z
		if dx * dx + dz * dz < c.r * c.r and min.Y < c.at.Y + 14 and max.Y > c.at.Y - 3 then
			return false
		end
	end
	return true
end

-- ── props (cf = floor centre, map-local) ───────────────────────────────────────────────────────────────────────

type Builder = (Ctx, CFrame, Theme) -> ()
local PROPS: { [string]: { size: Vector3, build: Builder } } = {}

PROPS.barrel = {
	size = Vector3.new(3, 4, 3),
	build = function(ctx, cf, theme)
		local color = pick(ctx, theme.accents)
		cyl(ctx, "Barrel", cf, 3.6, 2.6, color, Enum.Material.Metal)
		for _, y in { 0.7, 2.7 } do
			cyl(ctx, "BarrelRing", cf * CFrame.new(0, y, 0), 0.25, 2.72, DARK)
		end
	end,
}

PROPS.crates = {
	size = Vector3.new(4, 8, 4),
	build = function(ctx, cf, theme)
		local y = 0
		for i = 1, ctx.rng:NextInteger(1, 3) do
			local s = 3.4 - i * 0.5
			local at = cf
				* CFrame.new(ctx.rng:NextNumber(-0.2, 0.2), y + s / 2, ctx.rng:NextNumber(-0.2, 0.2))
				* CFrame.Angles(0, ctx.rng:NextNumber(-0.3, 0.3), 0)
			dpart(ctx, "Crate", Vector3.new(s, s, s), at, CRATE, Enum.Material.WoodPlanks)
			dpart(ctx, "CrateTape", Vector3.new(s + 0.06, 0.45, s + 0.06), at, pick(ctx, theme.accents))
			y += s
		end
	end,
}

PROPS.plant = {
	size = Vector3.new(3, 4.5, 3),
	build = function(ctx, cf)
		cyl(ctx, "Pot", cf, 1.6, 1.9, POT, Enum.Material.Slate)
		for i = 1, 3 do
			local a = i * 2.1 + ctx.rng:NextNumber(0, 0.5)
			ball(ctx, "Leaves", cf * CFrame.new(math.cos(a) * 0.5, 2.4 + i * 0.4, math.sin(a) * 0.5), 1.8, pick(ctx, LEAF), Enum.Material.Grass)
		end
	end,
}

PROPS.bush = {
	size = Vector3.new(4.5, 3.5, 4.5),
	build = function(ctx, cf)
		for i = 1, 3 do
			local a = i * 2.1
			ball(ctx, "Bush", cf * CFrame.new(math.cos(a) * 0.9, 1.3, math.sin(a) * 0.9), 2.6 + ctx.rng:NextNumber(0, 0.6), pick(ctx, LEAF), Enum.Material.Grass)
		end
		if ctx.rng:NextNumber() < 0.6 then
			ball(ctx, "Flower", cf * CFrame.new(0.4, 2.7, 0.2), 0.6, pick(ctx, FLOWER), Enum.Material.Neon)
		end
	end,
}

PROPS.flowers = {
	size = Vector3.new(3, 1.2, 3),
	build = function(ctx, cf)
		local color = pick(ctx, FLOWER)
		for i = 1, 4 do
			local a = i * 1.6 + ctx.rng:NextNumber(0, 0.4)
			ball(ctx, "Flower", cf * CFrame.new(math.cos(a) * 0.9, 0.6, math.sin(a) * 0.9), 0.7, color)
		end
		ball(ctx, "FlowerLeaves", cf * CFrame.new(0, 0.1, 0), 2.2, LEAF[2], Enum.Material.Grass).Size = Vector3.new(2.4, 0.5, 2.4)
	end,
}

PROPS.bench = {
	size = Vector3.new(6, 3, 6),
	build = function(ctx, cf, theme)
		local wood = Color3.fromRGB(196, 146, 92)
		dpart(ctx, "BenchSeat", Vector3.new(5, 0.4, 1.6), cf * CFrame.new(0, 1.6, 0), wood, Enum.Material.WoodPlanks)
		dpart(ctx, "BenchBack", Vector3.new(5, 1.2, 0.3), cf * CFrame.new(0, 2.6, 0.75), wood, Enum.Material.WoodPlanks)
		for _, x in { -2, 2 } do
			dpart(ctx, "BenchLeg", Vector3.new(0.4, 1.4, 1.4), cf * CFrame.new(x, 0.7, 0), theme.trim, Enum.Material.Metal)
		end
	end,
}

PROPS.cone = {
	size = Vector3.new(2, 2, 2),
	build = function(ctx, cf)
		local orange = Color3.fromRGB(255, 130, 40)
		dpart(ctx, "ConeBase", Vector3.new(1.6, 0.2, 1.6), cf * CFrame.new(0, 0.1, 0), orange)
		cyl(ctx, "Cone", cf * CFrame.new(0, 0.2, 0), 1.5, 0.9, orange)
		cyl(ctx, "ConeStripe", cf * CFrame.new(0, 0.9, 0), 0.3, 0.95, Color3.new(1, 1, 1))
	end,
}

PROPS.toolbox = {
	size = Vector3.new(3, 2, 3),
	build = function(ctx, cf, theme)
		dpart(ctx, "Toolbox", Vector3.new(2.5, 1.3, 1.3), cf * CFrame.new(0, 0.65, 0), pick(ctx, theme.accents), Enum.Material.Metal)
		dpart(ctx, "ToolboxHandle", Vector3.new(1.4, 0.2, 0.25), cf * CFrame.new(0, 1.45, 0), DARK)
	end,
}

PROPS.bin = {
	size = Vector3.new(2.5, 3.5, 2.5),
	build = function(ctx, cf)
		cyl(ctx, "Bin", cf, 2.8, 2, Color3.fromRGB(90, 170, 110), Enum.Material.Metal)
		cyl(ctx, "BinLid", cf * CFrame.new(0, 2.8, 0), 0.3, 2.2, DARK)
	end,
}

PROPS.buoy = {
	size = Vector3.new(2.5, 2.5, 2.5),
	build = function(ctx, cf)
		ball(ctx, "Buoy", cf * CFrame.new(0, 1.1, 0), 2.2, Color3.fromRGB(235, 80, 70))
		cyl(ctx, "BuoyBand", cf * CFrame.new(0, 0.85, 0), 0.5, 2.3, Color3.new(1, 1, 1))
	end,
}

PROPS.rope = {
	size = Vector3.new(3, 1, 3),
	build = function(ctx, cf)
		cyl(ctx, "RopeCoil", cf, 0.7, 2.6, Color3.fromRGB(190, 150, 100), Enum.Material.Fabric)
		cyl(ctx, "RopeCore", cf, 0.75, 1.1, Color3.fromRGB(120, 90, 60))
	end,
}

PROPS.ice = {
	size = Vector3.new(3, 4.5, 3),
	build = function(ctx, cf)
		local blue = Color3.fromRGB(190, 230, 255)
		dpart(ctx, "IceBlock", Vector3.new(2.6, 2.6, 2.6), cf * CFrame.new(0, 1.3, 0) * CFrame.Angles(0, 0.3, 0), blue, Enum.Material.Ice).Transparency =
			0.2
		dpart(ctx, "IceBlock", Vector3.new(1.6, 1.6, 1.6), cf * CFrame.new(0.2, 3.4, 0) * CFrame.Angles(0, 0.9, 0), blue, Enum.Material.Ice).Transparency =
			0.2
	end,
}

PROPS.acunit = {
	size = Vector3.new(3.5, 2.5, 3.5),
	build = function(ctx, cf)
		dpart(ctx, "ACUnit", Vector3.new(3, 1.8, 2.4), cf * CFrame.new(0, 0.9, 0), STEEL, Enum.Material.Metal)
		local fan = dpart(ctx, "ACFan", Vector3.new(0.1, 1.6, 1.6), cf * CFrame.new(0, 1.85, 0) * UPRIGHT, DARK)
		fan.Shape = Enum.PartType.Cylinder
	end,
}

PROPS.antenna = {
	size = Vector3.new(2, 5, 2),
	build = function(ctx, cf)
		dpart(ctx, "AntennaPole", Vector3.new(0.25, 4.5, 0.25), cf * CFrame.new(0, 2.25, 0), STEEL, Enum.Material.Metal)
		for i, w in { 1.8, 1.2 } do
			dpart(ctx, "AntennaBar", Vector3.new(w, 0.15, 0.15), cf * CFrame.new(0, 2.6 + i * 0.7, 0), STEEL)
		end
		ball(ctx, "AntennaTip", cf * CFrame.new(0, 4.6, 0), 0.4, Color3.fromRGB(255, 90, 80), Enum.Material.Neon)
	end,
}

-- Place a prop with its floor centre at `at` (map-local). Returns false (and builds nothing) if it would touch the
-- map or a keep-clear spot.
function Decor.place(ctx: Ctx, kind: string, at: Vector3, yaw: number, theme: Theme): boolean
	local spec = PROPS[kind]
	if not spec then
		return false
	end
	local f = spec.size
	local min = at - Vector3.new(f.X / 2, -0.05, f.Z / 2)
	local max = at + Vector3.new(f.X / 2, f.Y, f.Z / 2)
	if not Decor.isFree(ctx, min, max) then
		return false
	end
	spec.build(ctx, CFrame.new(at) * CFrame.Angles(0, yaw, 0), theme)
	Decor.blockBox(ctx, min, max)
	return true
end

-- ── wall pieces ────────────────────────────────────────────────────────────────────────────────────────────────

type Wall = { origin: Vector3, along: Vector3, inward: Vector3, len: number }

local function wallsOf(size: Vector3): { Wall }
	local hx, hz = size.X / 2, size.Z / 2
	return {
		{ origin = Vector3.new(-hx, 0, -hz + 0.5), along = Vector3.xAxis, inward = Vector3.zAxis, len = size.X },
		{ origin = Vector3.new(-hx, 0, hz - 0.5), along = Vector3.xAxis, inward = -Vector3.zAxis, len = size.X },
		{ origin = Vector3.new(-hx + 0.5, 0, -hz), along = Vector3.zAxis, inward = Vector3.xAxis, len = size.Z },
		{ origin = Vector3.new(hx - 0.5, 0, -hz), along = Vector3.zAxis, inward = -Vector3.xAxis, len = size.Z },
	}
end

-- a CFrame on a wall's inner face: X runs along the wall, -Z (the Front face) looks into the room
local function onWall(w: Wall, t: number, y: number, out: number): CFrame
	local p = w.origin + w.along * t + w.inward * out + Vector3.new(0, y, 0)
	return CFrame.lookAt(p, p + w.inward)
end

local function wallBox(w: Wall, t0: number, t1: number, y0: number, y1: number, out: number): (Vector3, Vector3)
	local a = w.origin + w.along * t0 + Vector3.new(0, y0, 0)
	local b = w.origin + w.along * t1 + w.inward * out + Vector3.new(0, y1, 0)
	return a:Min(b), a:Max(b)
end

local function poster(ctx: Ctx, w: Wall, t: number, y: number, text: string, color: Color3): boolean
	local min, max = wallBox(w, t - 3.4, t + 3.4, y - 2.4, y + 2.4, 0.6)
	if not Decor.isFree(ctx, min, max) then
		return false
	end
	dpart(ctx, "PosterFrame", Vector3.new(6.6, 4.6, 0.12), onWall(w, t, y, 0.06), Color3.new(1, 1, 1))
	local board = dpart(ctx, "Poster", Vector3.new(6, 4, 0.12), onWall(w, t, y, 0.18), color)
	label(board, text, { Enum.NormalId.Front })
	return true
end

local function vent(ctx: Ctx, w: Wall, t: number, y: number)
	local min, max = wallBox(w, t - 1.8, t + 1.8, y - 1.3, y + 1.3, 0.5)
	if not Decor.isFree(ctx, min, max) then
		return
	end
	dpart(ctx, "Vent", Vector3.new(3.2, 2.2, 0.25), onWall(w, t, y, 0.12), STEEL, Enum.Material.Metal)
	for i = -1, 1 do
		dpart(ctx, "VentSlat", Vector3.new(2.8, 0.2, 0.12), onWall(w, t, y + i * 0.6, 0.3), DARK)
	end
end

-- two pipes along a wall at height y, cut wherever something is in the way, with brackets every 12 studs
local function pipes(ctx: Ctx, w: Wall, y: number, colors: { Color3 })
	local step = 4
	local runStart: number? = nil
	local function emit(t0: number, t1: number)
		if t1 - t0 < 6 then
			return
		end
		for i, c in colors do
			local p = dpart(ctx, "Pipe", Vector3.new(t1 - t0, 0.8, 0.8), onWall(w, (t0 + t1) / 2, y + (i - 1) * 1.3, 0.7), c, Enum.Material.Metal)
			p.Shape = Enum.PartType.Cylinder
		end
		local t = t0 + 2
		while t < t1 - 1 do
			dpart(ctx, "PipeBracket", Vector3.new(0.4, 1.3 * #colors + 0.6, 0.8), onWall(w, t, y + (#colors - 1) * 0.65, 0.4), DARK)
			t += 12
		end
	end
	local t = 1
	while t + step <= w.len - 1 do
		local min, max = wallBox(w, t, t + step, y - 0.6, y + 1.3 * #colors, 1.2)
		if Decor.isFree(ctx, min, max) then
			runStart = runStart or t
		elseif runStart then
			emit(runStart, t)
			runStart = nil
		end
		t += step
	end
	if runStart then
		emit(runStart, t)
	end
end

-- ── whole-room dressing ────────────────────────────────────────────────────────────────────────────────────────

-- Dress the inside of a rectangular room (size = width, wall height, depth; walls 1 thick centred on the edges):
-- trims, frames or painted bands, pipes, posters, vents, a walkway line, floor props along the walls and in the
-- corners, and bunting overhead. Everything is checked against the blocked parts and keep-clear spots.
function Decor.dressWalls(ctx: Ctx, size: Vector3, theme: Theme)
	local H = size.Y
	local walls = wallsOf(size)
	local accents = theme.accents
	for _, w in walls do
		-- base and top trims
		dpart(ctx, "BaseTrim", Vector3.new(w.len, 1, 0.3), onWall(w, w.len / 2, 0.5, 0.15), theme.trim)
		dpart(ctx, "TopTrim", Vector3.new(w.len, 1, 0.4), onWall(w, w.len / 2, H - 0.5, 0.2), theme.trim)
		if theme.glass then
			-- frame posts so the glass reads as a real glasshouse wall
			local t = 10
			while t < w.len - 5 do
				dpart(ctx, "FramePost", Vector3.new(0.5, H, 0.35), onWall(w, t, H / 2, 0.18), theme.trim)
				t += 20
			end
		elseif theme.band then
			dpart(ctx, "WallBand", Vector3.new(w.len, 0.6, 0.12), onWall(w, w.len / 2, 3.4, 0.06), theme.band)
		end
		if theme.floorLine then
			dpart(ctx, "FloorLine", Vector3.new(w.len - 7, 0.05, 0.5), onWall(w, w.len / 2, 0.03, 3.5), theme.floorLine)
		end
	end
	if not theme.glass then
		if theme.pipes then
			for i, w in walls do
				pipes(ctx, w, math.min(H - 5, 15), { accents[(i % #accents) + 1], STEEL })
			end
		end
		if theme.vents then
			for _, w in walls do
				local t = 22
				while t < w.len - 4 do
					vent(ctx, w, t, math.min(H - 4, 19))
					t += 40
				end
			end
		end
		local texts = theme.posters
		if texts and #texts > 0 then
			local n = 0
			for _, w in walls do
				local t = 12 + ctx.rng:NextNumber(0, 6)
				while t < w.len - 6 do
					if poster(ctx, w, t, 7.5, texts[(n % #texts) + 1], accents[(n % #accents) + 1]) then
						n += 1
					end
					t += 26 + ctx.rng:NextNumber(0, 6)
				end
			end
		end
	end
	-- floor props along every wall, then the corners
	local props = theme.props
	for _, w in walls do
		local t = 4 + ctx.rng:NextNumber(0, 4)
		while t < w.len - 4 do
			local kind = props[ctx.rng:NextInteger(1, #props)]
			local spec = PROPS[kind]
			if not spec then
				t += 8
				continue
			end
			local out = math.max(spec.size.X, spec.size.Z) / 2 + 0.6
			local at = w.origin + w.along * t + w.inward * out
			local yaw = if kind == "bench"
				then math.atan2(-w.inward.X, -w.inward.Z) -- back (+Z) to the wall
				else ctx.rng:NextNumber(0, math.pi * 2)
			Decor.place(ctx, kind, at, yaw, theme)
			t += 7 + ctx.rng:NextNumber(0, 6)
		end
	end
	local hx, hz = size.X / 2, size.Z / 2
	for _, c in { Vector3.new(-1, 0, -1), Vector3.new(1, 0, -1), Vector3.new(-1, 0, 1), Vector3.new(1, 0, 1) } do
		Decor.place(ctx, pick(ctx, props), Vector3.new(c.X * (hx - 3.2), 0, c.Z * (hz - 3.2)), ctx.rng:NextNumber(0, 6), theme)
	end
	if theme.bunting then
		Decor.buntingAcross(ctx, size, accents)
	end
end

-- ── overhead and floor pieces ──────────────────────────────────────────────────────────────────────────────────

-- a sagging string of diamond flags from a to b (map-local); no space check, the caller picks clear spots
function Decor.bunting(ctx: Ctx, a: Vector3, b: Vector3, colors: { Color3 }, sag: number?)
	local s = sag or 2
	local mid = (a + b) / 2 - Vector3.new(0, s, 0)
	for _, seg in { { a, mid }, { mid, b } } do
		local p0, p1 = seg[1], seg[2]
		dpart(ctx, "BuntingString", Vector3.new(0.12, 0.12, (p1 - p0).Magnitude), CFrame.lookAt((p0 + p1) / 2, p1), DARK)
	end
	local len = (b - a).Magnitude
	local n = math.max(1, math.floor(len / 5))
	local flat = (b - a) * Vector3.new(1, 0, 1)
	local yaw = if flat.Magnitude > 0 then math.atan2(-flat.X, -flat.Z) else 0
	for i = 1, n - 1 do
		local t = i / n
		local p = a:Lerp(b, t) - Vector3.new(0, s * (1 - (2 * t - 1) ^ 2) + 0.75, 0)
		dpart(ctx, "Flag", Vector3.new(1.1, 1.1, 0.08), CFrame.new(p) * CFrame.Angles(0, yaw + math.pi / 2, 0) * CFrame.Angles(0, 0, math.rad(45)), colors[(i % #colors) + 1])
	end
end

-- up to three bunting lines across the room overhead, each only where it crosses nothing
function Decor.buntingAcross(ctx: Ctx, size: Vector3, colors: { Color3 })
	local hx, hz, H = size.X / 2, size.Z / 2, size.Y
	local placed = 0
	local function try(a: Vector3, b: Vector3): boolean
		local min = a:Min(b) - Vector3.new(0.5, 3, 0.5)
		local max = a:Max(b) + Vector3.new(0.5, 0.5, 0.5)
		if Decor.isFree(ctx, min, max) then
			Decor.bunting(ctx, a, b, colors)
			Decor.blockBox(ctx, min, max)
			placed += 1
			return true
		end
		return false
	end
	local base = math.min(H - 3, 20)
	for _, f in { -0.5, 0, 0.5, -0.25, 0.25 } do
		if placed >= 3 then
			break
		end
		for _, y in { base, base + 5, base - 5 } do
			if y > 9 and y < H - 1 then
				local x = f * hx
				if try(Vector3.new(x, y, -hz + 1), Vector3.new(x, y, hz - 1)) then
					break
				end
				local z = f * hz
				if try(Vector3.new(-hx + 1, y, z), Vector3.new(hx - 1, y, z)) then
					break
				end
			end
		end
	end
end

-- yellow and dark hazard tiles painted on the floor in a square around `at` (the monster cage spot)
function Decor.hazardRing(ctx: Ctx, at: Vector3, half: number)
	local tile = 1.75
	local n = math.floor(half * 2 / tile + 0.5)
	local span = n * tile
	for side = 0, 3 do
		local yaw = side * math.pi / 2
		local base = CFrame.new(at) * CFrame.Angles(0, yaw, 0)
		for i = 0, n - 1 do
			local x = -span / 2 + tile * (i + 0.5)
			dpart(ctx, "HazardTile", Vector3.new(tile, 0.06, 0.9), base * CFrame.new(x, 0.04, -half - 0.45), if i % 2 == 0 then HAZARD else DARK)
		end
	end
end

-- small props on flat roofs (parts at least `minArea` on top, up high): AC units and antennas near the corners
function Decor.roofProps(ctx: Ctx, parts: { BasePart }, theme: Theme)
	for _, p in parts do
		local top = ctx.o:ToObjectSpace(p.CFrame).Position.Y + p.Size.Y / 2
		if p.Size.Y <= 1 and p.Size.X * p.Size.Z > 300 and top > 6 then
			local c = ctx.o:ToObjectSpace(p.CFrame).Position
			local hx, hz = p.Size.X / 2 - 3, p.Size.Z / 2 - 3
			for _, k in { { -1, -1 }, { 1, 1 }, { 1, -1 }, { -1, 1 } } do
				if ctx.rng:NextNumber() < 0.5 then
					local kind = if ctx.rng:NextNumber() < 0.6 then "acunit" else "antenna"
					Decor.place(ctx, kind, Vector3.new(c.X + k[1] * hx, top, c.Z + k[2] * hz), ctx.rng:NextNumber(0, 6), theme)
				end
			end
		end
	end
end

-- A freestanding sign: two posts and a board with text on both faces. cf = floor centre, board faces along -Z.
function Decor.signpost(ctx: Ctx, cf: CFrame, text: string, color: Color3, width: number?)
	local w = width or 10
	local wood = Color3.fromRGB(150, 105, 65)
	for _, x in { -w / 2 + 0.6, w / 2 - 0.6 } do
		dpart(ctx, "SignPost", Vector3.new(0.5, 6, 0.5), cf * CFrame.new(x, 3, 0), wood, Enum.Material.Wood)
	end
	local board = dpart(ctx, "SignBoard", Vector3.new(w, 2.8, 0.3), cf * CFrame.new(0, 5, 0), color, Enum.Material.WoodPlanks)
	label(board, text, { Enum.NormalId.Front, Enum.NormalId.Back })
end

-- Ceiling light panels (neon panel + a downward SurfaceLight, no shadows) at height y on an x/z grid. Skips spots
-- that are in the way unless opts.force. `hang` adds a rod up to the ceiling. Returns how many lights it made.
function Decor.ceilingLights(
	ctx: Ctx,
	y: number,
	xs: { number },
	zs: { number },
	opts: { brightness: number, range: number, hang: number?, force: boolean?, size: number? }
): number
	local made = 0
	local s = opts.size or 4
	for _, x in xs do
		for _, z in zs do
			local min = Vector3.new(x - s / 2, y - 0.3, z - s / 2)
			local max = Vector3.new(x + s / 2, y + 0.3 + (opts.hang or 0), z + s / 2)
			if opts.force or Decor.isFree(ctx, min, max) then
				local panel = dpart(ctx, "CeilingLight", Vector3.new(s, 0.3, s), CFrame.new(x, y, z), LIGHT, Enum.Material.Neon)
				dpart(ctx, "CeilingLightRim", Vector3.new(s + 0.4, 0.2, s + 0.4), CFrame.new(x, y + 0.22, z), STEEL, Enum.Material.Metal)
				if opts.hang and opts.hang > 0 then
					dpart(ctx, "LightRod", Vector3.new(0.15, opts.hang, 0.15), CFrame.new(x, y + opts.hang / 2, z), DARK)
				end
				local light = Instance.new("SurfaceLight")
				light.Face = Enum.NormalId.Bottom
				light.Angle = 120
				light.Brightness = opts.brightness
				light.Range = opts.range
				light.Shadows = false
				light.Color = LIGHT
				light.Parent = panel
				made += 1
			end
		end
	end
	return made
end

-- ── themes ─────────────────────────────────────────────────────────────────────────────────────────────────────

local function rgb(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local THEMES: { [string]: Theme } = {
	depot = {
		trim = rgb(90, 140, 190),
		band = rgb(250, 200, 60),
		accents = { rgb(230, 90, 80), rgb(80, 150, 220), rgb(110, 190, 110), rgb(250, 190, 60) },
		props = { "crates", "crates", "barrel", "plant", "toolbox", "cone", "bin" },
		posters = { "The Depot", "Lift with your legs!", "Aisle 7", "Smile, you're on banana cam", "Snack break 3pm", "Stack it safe" },
		pipes = true,
		vents = true,
		bunting = false, -- the roof lamps and lights hang there
		floorLine = rgb(250, 205, 60),
	},
	greenhouse = {
		trim = rgb(245, 245, 240),
		accents = { rgb(255, 120, 150), rgb(255, 210, 80), rgb(170, 130, 240), rgb(110, 200, 230) },
		props = { "plant", "plant", "bush", "bush", "bench", "crates", "flowers" },
		glass = true,
		bunting = true,
	},
	rooftops = {
		trim = rgb(110, 95, 110),
		band = rgb(255, 170, 120),
		accents = { rgb(240, 110, 90), rgb(90, 160, 220), rgb(250, 200, 70), rgb(150, 210, 120) },
		props = { "bin", "cone", "crates", "plant", "bench", "barrel" },
		posters = { "Rooftop Run", "Mind the gap!", "Sunset Ave", "Banana Bar", "Monkey Mail" },
		bunting = true,
		roofProps = true,
	},
	coldstorage = {
		trim = rgb(110, 150, 195),
		band = rgb(120, 200, 240),
		accents = { rgb(80, 150, 220), rgb(240, 240, 250), rgb(250, 200, 60), rgb(110, 200, 200) },
		props = { "crates", "ice", "barrel", "cone", "toolbox" },
		posters = { "Cold Storage", "Keep it cool!", "Freezer 3", "Mind the ice!", "Mittens on!" },
		pipes = true,
		vents = true,
		bunting = true,
		floorLine = rgb(120, 190, 240),
	},
	foundry = {
		trim = rgb(90, 90, 100),
		band = rgb(250, 200, 60),
		accents = { rgb(240, 120, 50), rgb(250, 200, 60), rgb(90, 150, 210), rgb(220, 80, 70) },
		props = { "barrel", "barrel", "crates", "toolbox", "cone" },
		posters = { "The Foundry", "Hard hats on!", "Hot stuff!", "Safety first", "Shift 2: you rock" },
		pipes = true,
		vents = true,
		bunting = true,
		floorLine = rgb(250, 205, 60),
	},
	stormdock = {
		trim = rgb(240, 240, 235),
		accents = { rgb(235, 80, 70), rgb(70, 140, 210), rgb(250, 200, 60), rgb(255, 255, 255) },
		props = { "barrel", "buoy", "rope", "crates", "rope" },
		glass = true,
		bunting = true,
	},
	spillway = {
		trim = rgb(225, 225, 215),
		accents = { rgb(235, 90, 70), rgb(250, 200, 60), rgb(90, 170, 220), rgb(120, 200, 120) },
		props = { "buoy", "bush", "cone", "barrel", "flowers" },
		glass = true,
		bunting = true,
	},
}

Decor.THEMES = THEMES

function Decor.theme(id: string): Theme
	return THEMES[id] or THEMES.depot
end

return Decor
