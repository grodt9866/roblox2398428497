--!strict
-- Cosmetics bought with bananas (earned by playing, or bought in Robux packs: Config/Store). No random boxes.
-- Purely visual: they never change speed or reach. Colours are {r, g, b} so Lune tests can read this file.
-- Hat parts: shape, size {x,y,z}, offset from the head centre {x,y,z} (front is -Z), optional tilt {x,y,z} in degrees.
export type Part = { shape: string, size: { number }, at: { number }, tilt: { number }?, color: { number } }
export type Item = {
	id: string,
	kind: "fur" | "hat",
	name: string,
	price: number,
	level: number?, -- rank level needed to buy it (Core/Progression)
	fur: { number }?,
	face: { number }?,
	material: string?, -- Enum.Material name for the fur
	see: number?, -- see-through amount (Ghost)
	eyes: { number }?, -- glowing pupils
	effects: { string }?,
	rainbow: string?,
	crazy: boolean?, -- the big-money tier (shown with a CRAZY tag)
	glow: { number }?, -- colour of the sparkles / glow light
	pattern: { kind: string, colors: { { number } }, neon: boolean? }?,
	parts: { Part }?,
}

local items: { Item } = {
	-- furs (Kai, 2026-12-14: "make better monkey skins", "different colors and combos and some crazy ones for a
	-- lot of money"). Built by Rig/SkinBuilder. pattern = { kind = "stripes" | "spots" | "patches",
	-- colors = { {r,g,b}, ... } (cycled), neon? }. effects: "sparkle" | "fire" | "glow" | "smoke".
	-- rainbow: "fur" | "pattern" cycles colours, "glitch" flickers (client FX, Controllers/SkinFx).
	{ id = "fur_brown", kind = "fur", name = "Classic Brown", price = 0, fur = { 122, 78, 45 }, face = { 232, 201, 160 } },
	{ id = "fur_cocoa", kind = "fur", name = "Cocoa Patches", price = 50, fur = { 78, 53, 36 }, face = { 217, 180, 138 }, pattern = { kind = "patches", colors = { { 150, 108, 72 } } } },
	{ id = "fur_ginger", kind = "fur", name = "Ginger Tabby", price = 80, fur = { 210, 128, 60 }, face = { 245, 220, 185 }, pattern = { kind = "stripes", colors = { { 150, 80, 34 } } } },
	{ id = "fur_ash", kind = "fur", name = "Ash Spots", price = 100, fur = { 140, 140, 150 }, face = { 222, 216, 206 }, pattern = { kind = "spots", colors = { { 70, 70, 80 } } } },
	{ id = "fur_sky", kind = "fur", name = "Cloudy Sky", price = 120, fur = { 110, 170, 235 }, face = { 236, 244, 252 }, pattern = { kind = "patches", colors = { { 250, 250, 250 } } } },
	{ id = "fur_panda", kind = "fur", name = "Panda", price = 150, fur = { 250, 250, 250 }, face = { 250, 250, 250 }, pattern = { kind = "patches", colors = { { 25, 25, 25 } } } },
	{ id = "fur_bee", kind = "fur", name = "Bumble Bee", price = 150, fur = { 255, 205, 40 }, face = { 255, 240, 170 }, pattern = { kind = "stripes", colors = { { 25, 25, 25 } } } },
	{ id = "fur_tangerine", kind = "fur", name = "Tiger", price = 180, fur = { 245, 140, 40 }, face = { 255, 240, 220 }, eyes = { 255, 210, 40 }, pattern = { kind = "stripes", colors = { { 30, 24, 20 } } } },
	{ id = "fur_zebra", kind = "fur", name = "Zebra", price = 180, fur = { 245, 245, 245 }, face = { 230, 230, 230 }, pattern = { kind = "stripes", colors = { { 25, 25, 25 } } } },
	{ id = "fur_melon", kind = "fur", name = "Watermelon", price = 200, fur = { 60, 160, 70 }, face = { 255, 120, 140 }, pattern = { kind = "stripes", colors = { { 30, 90, 40 } } } },
	{ id = "fur_candy", kind = "fur", name = "Candy Cane", price = 200, fur = { 250, 250, 250 }, face = { 255, 230, 230 }, pattern = { kind = "stripes", colors = { { 230, 30, 50 } } } },
	{ id = "fur_bubblegum", kind = "fur", name = "Bubblegum", price = 220, fur = { 255, 150, 200 }, face = { 255, 236, 244 }, pattern = { kind = "spots", colors = { { 250, 250, 250 }, { 120, 220, 255 } } } },
	{ id = "fur_mint", kind = "fur", name = "Mint Chip", price = 220, fur = { 150, 225, 190 }, face = { 236, 250, 240 }, pattern = { kind = "spots", colors = { { 70, 45, 30 } } } },
	{ id = "fur_berry", kind = "fur", name = "Berry Swirl", price = 250, fur = { 170, 70, 130 }, face = { 250, 214, 230 }, pattern = { kind = "stripes", colors = { { 255, 160, 210 } } } },
	{ id = "fur_cherry", kind = "fur", name = "Leopard", price = 250, fur = { 214, 164, 84 }, face = { 245, 225, 180 }, eyes = { 120, 200, 80 }, pattern = { kind = "spots", colors = { { 60, 40, 24 } } } },
	{ id = "fur_lime", kind = "fur", name = "Neon Lime", price = 300, fur = { 150, 240, 60 }, face = { 240, 255, 220 }, material = "Neon", pattern = { kind = "stripes", colors = { { 40, 90, 30 } } } },
	{ id = "fur_snow", kind = "fur", name = "Snowball", price = 300, fur = { 240, 242, 248 }, face = { 250, 225, 220 }, material = "Snow", eyes = { 90, 170, 255 } },
	{ id = "fur_robo", kind = "fur", name = "Robo", price = 350, fur = { 150, 155, 165 }, face = { 200, 205, 212 }, material = "DiamondPlate", eyes = { 60, 170, 255 }, effects = { "glow" }, glow = { 60, 170, 255 } },
	{ id = "fur_midnight", kind = "fur", name = "Shadow", price = 350, fur = { 22, 20, 28 }, face = { 60, 56, 70 }, eyes = { 255, 40, 40 }, effects = { "glow" }, glow = { 255, 40, 40 } },
	{ id = "fur_ocean", kind = "fur", name = "Deep Sea", price = 400, fur = { 20, 90, 120 }, face = { 150, 220, 230 }, material = "Glass", eyes = { 60, 255, 230 }, effects = { "glow" }, glow = { 60, 255, 230 }, pattern = { kind = "spots", colors = { { 60, 255, 230 } }, neon = true } },
	{ id = "fur_grape", kind = "fur", name = "Galaxy", price = 450, fur = { 44, 24, 78 }, face = { 120, 90, 170 }, eyes = { 210, 150, 255 }, effects = { "sparkle" }, glow = { 220, 190, 255 }, pattern = { kind = "spots", colors = { { 250, 250, 250 }, { 190, 150, 255 } }, neon = true } },
	{ id = "fur_gold", kind = "fur", name = "Golden", price = 500, fur = { 222, 170, 60 }, face = { 255, 236, 190 }, material = "Foil", eyes = { 255, 160, 30 }, effects = { "sparkle" }, glow = { 255, 220, 100 } },
	{ id = "fur_lava", kind = "fur", name = "Lava", price = 600, fur = { 40, 30, 28 }, face = { 90, 60, 50 }, material = "Basalt", eyes = { 255, 140, 30 }, effects = { "fire" }, pattern = { kind = "stripes", colors = { { 255, 110, 20 } }, neon = true } },
	{ id = "fur_toxic", kind = "fur", name = "Toxic Waste", price = 3000, fur = { 120, 255, 40 }, face = { 200, 255, 120 }, material = "Neon", eyes = { 200, 40, 255 }, effects = { "smoke", "glow" }, glow = { 120, 255, 40 }, pattern = { kind = "spots", colors = { { 150, 40, 220 } }, neon = true }, crazy = true },
	{ id = "fur_ghost", kind = "fur", name = "Ghost", price = 3500, fur = { 210, 225, 235 }, face = { 255, 255, 255 }, material = "Glass", see = 0.45, eyes = { 120, 200, 255 }, effects = { "glow", "sparkle" }, glow = { 170, 220, 255 }, crazy = true },
	{ id = "fur_electric", kind = "fur", name = "Electric", price = 5000, fur = { 40, 200, 255 }, face = { 200, 245, 255 }, material = "Neon", eyes = { 255, 255, 255 }, effects = { "sparkle", "glow" }, glow = { 120, 230, 255 }, pattern = { kind = "stripes", colors = { { 250, 250, 250 }, { 255, 250, 120 } }, neon = true }, crazy = true },
	{ id = "fur_disco", kind = "fur", name = "Disco", price = 6000, fur = { 250, 250, 250 }, face = { 250, 250, 250 }, material = "Neon", eyes = { 255, 255, 255 }, effects = { "sparkle", "glow" }, glow = { 255, 120, 255 }, rainbow = "fur", crazy = true },
	{ id = "fur_rainbow", kind = "fur", name = "Prism", price = 7000, fur = { 250, 250, 250 }, face = { 255, 255, 255 }, effects = { "sparkle" }, glow = { 250, 250, 250 }, rainbow = "pattern", pattern = { kind = "stripes", colors = { { 255, 70, 70 }, { 255, 170, 40 }, { 255, 230, 60 }, { 80, 210, 90 }, { 70, 150, 255 }, { 170, 90, 230 } }, neon = true }, crazy = true },
	{ id = "fur_inferno", kind = "fur", name = "Inferno", price = 9000, fur = { 30, 20, 18 }, face = { 255, 120, 30 }, material = "Basalt", eyes = { 255, 240, 60 }, effects = { "fire", "glow", "smoke" }, glow = { 255, 120, 30 }, pattern = { kind = "patches", colors = { { 255, 90, 10 }, { 255, 200, 40 } }, neon = true }, crazy = true },
	{ id = "fur_cosmic", kind = "fur", name = "Cosmic", price = 12000, fur = { 30, 10, 60 }, face = { 80, 40, 140 }, material = "ForceField", eyes = { 255, 255, 255 }, effects = { "sparkle", "glow" }, glow = { 180, 120, 255 }, rainbow = "pattern", pattern = { kind = "spots", colors = { { 250, 250, 250 } }, neon = true }, crazy = true },
	{ id = "fur_glitch", kind = "fur", name = "Glitch", price = 15000, fur = { 255, 0, 200 }, face = { 0, 255, 255 }, material = "Neon", eyes = { 0, 255, 0 }, effects = { "glow" }, glow = { 255, 0, 200 }, rainbow = "glitch", pattern = { kind = "patches", colors = { { 0, 255, 255 }, { 0, 0, 0 } }, neon = true }, crazy = true },
	{ id = "fur_diamond", kind = "fur", name = "Diamond", price = 18000, fur = { 200, 240, 255 }, face = { 240, 252, 255 }, material = "Glass", see = 0.2, eyes = { 0, 200, 255 }, effects = { "sparkle", "glow" }, glow = { 200, 240, 255 }, pattern = { kind = "spots", colors = { { 250, 250, 250 } }, neon = true }, crazy = true },
	{ id = "fur_legend", kind = "fur", name = "Golden God", price = 25000, level = 10, fur = { 255, 200, 40 }, face = { 255, 250, 220 }, material = "Foil", eyes = { 255, 255, 255 }, effects = { "fire", "sparkle", "glow" }, glow = { 255, 220, 120 }, rainbow = "pattern", pattern = { kind = "patches", colors = { { 255, 245, 200 } }, neon = true }, crazy = true },
	-- hats
	{
		id = "hat_party",
		kind = "hat",
		name = "Party Hat",
		price = 75,
		parts = {
			{ shape = "Cylinder", size = { 0.14, 0.6, 0.6 }, at = { 0, 0.62, 0 }, tilt = { 0, 0, 90 }, color = { 255, 110, 160 } },
			{ shape = "Cylinder", size = { 0.18, 0.42, 0.42 }, at = { 0, 0.76, 0 }, tilt = { 0, 0, 90 }, color = { 255, 214, 80 } },
			{ shape = "Cylinder", size = { 0.18, 0.26, 0.26 }, at = { 0, 0.92, 0 }, tilt = { 0, 0, 90 }, color = { 110, 200, 255 } },
			{ shape = "Ball", size = { 0.18, 0.18, 0.18 }, at = { 0, 1.06, 0 }, color = { 255, 255, 255 } },
		},
	},
	{
		id = "hat_hard",
		kind = "hat",
		name = "Hard Hat",
		price = 150,
		parts = {
			{ shape = "Ball", size = { 0.95, 0.6, 0.95 }, at = { 0, 0.5, 0 }, color = { 255, 200, 40 } },
			{ shape = "Cylinder", size = { 0.06, 1.15, 1.15 }, at = { 0, 0.42, -0.06 }, tilt = { 0, 0, 90 }, color = { 240, 185, 30 } },
		},
	},
	{
		id = "hat_propeller",
		kind = "hat",
		name = "Propeller Cap",
		price = 200,
		parts = {
			{ shape = "Ball", size = { 0.9, 0.5, 0.9 }, at = { 0, 0.5, 0 }, color = { 80, 140, 255 } },
			{ shape = "Cylinder", size = { 0.25, 0.08, 0.08 }, at = { 0, 0.82, 0 }, tilt = { 0, 0, 90 }, color = { 60, 60, 60 } },
			{ shape = "Block", size = { 0.9, 0.04, 0.14 }, at = { 0, 0.95, 0 }, color = { 255, 80, 80 } },
			{ shape = "Block", size = { 0.14, 0.04, 0.9 }, at = { 0, 0.95, 0 }, color = { 255, 220, 60 } },
		},
	},
	{
		id = "hat_flowers",
		kind = "hat",
		name = "Flower Crown",
		price = 250,
		parts = {
			{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, at = { 0.42, 0.45, 0 }, color = { 255, 140, 180 } },
			{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, at = { -0.42, 0.45, 0 }, color = { 255, 230, 90 } },
			{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, at = { 0, 0.45, 0.42 }, color = { 170, 140, 255 } },
			{ shape = "Ball", size = { 0.24, 0.24, 0.24 }, at = { 0, 0.45, -0.42 }, color = { 255, 255, 255 } },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, at = { 0.3, 0.47, 0.3 }, color = { 140, 220, 120 } },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, at = { -0.3, 0.47, -0.3 }, color = { 140, 220, 120 } },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, at = { 0.3, 0.47, -0.3 }, color = { 255, 170, 90 } },
			{ shape = "Ball", size = { 0.2, 0.2, 0.2 }, at = { -0.3, 0.47, 0.3 }, color = { 255, 170, 90 } },
		},
	},
	{
		id = "hat_bow",
		kind = "hat",
		name = "Big Bow",
		price = 120,
		parts = {
			{ shape = "Ball", size = { 0.36, 0.3, 0.2 }, at = { -0.24, 0.62, 0.1 }, color = { 240, 60, 90 } },
			{ shape = "Ball", size = { 0.36, 0.3, 0.2 }, at = { 0.24, 0.62, 0.1 }, color = { 240, 60, 90 } },
			{ shape = "Ball", size = { 0.16, 0.16, 0.16 }, at = { 0, 0.62, 0.1 }, color = { 200, 40, 70 } },
		},
	},
	{
		id = "hat_crown",
		kind = "hat",
		name = "Banana Crown",
		price = 500,
		parts = {
			{ shape = "Cylinder", size = { 0.3, 0.8, 0.8 }, at = { 0, 0.62, 0 }, tilt = { 0, 0, 90 }, color = { 255, 214, 60 } },
			{ shape = "Ball", size = { 0.16, 0.16, 0.16 }, at = { 0.34, 0.82, 0 }, color = { 255, 240, 140 } },
			{ shape = "Ball", size = { 0.16, 0.16, 0.16 }, at = { -0.34, 0.82, 0 }, color = { 255, 240, 140 } },
			{ shape = "Ball", size = { 0.16, 0.16, 0.16 }, at = { 0, 0.82, 0.34 }, color = { 255, 240, 140 } },
			{ shape = "Ball", size = { 0.16, 0.16, 0.16 }, at = { 0, 0.82, -0.34 }, color = { 255, 90, 90 } },
		},
	},
}

local byId: { [string]: Item } = {}
for _, it in items do
	byId[it.id] = it
end

return {
	items = items,
	byId = byId,
	defaultFur = "fur_brown",
}
