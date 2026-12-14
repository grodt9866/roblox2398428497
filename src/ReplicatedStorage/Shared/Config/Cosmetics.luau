--!strict
-- Cosmetics bought with bananas earned by playing (no Robux, no random boxes: docs/research/DESIGN_RESEARCH).
-- Purely visual: they never change speed or reach. Colours are {r, g, b} so Lune tests can read this file.
-- Hat parts: shape, size {x,y,z}, offset from the head centre {x,y,z} (front is -Z), optional tilt {x,y,z} in degrees.
export type Part = { shape: string, size: { number }, at: { number }, tilt: { number }?, color: { number } }
export type Item = {
	id: string,
	kind: "fur" | "hat",
	name: string,
	price: number,
	fur: { number }?,
	face: { number }?,
	parts: { Part }?,
}

local items: { Item } = {
	-- furs
	{ id = "fur_brown", kind = "fur", name = "Classic Brown", price = 0, fur = { 122, 78, 45 }, face = { 232, 201, 160 } },
	{ id = "fur_cocoa", kind = "fur", name = "Cocoa", price = 50, fur = { 78, 53, 36 }, face = { 217, 180, 138 } },
	{ id = "fur_ginger", kind = "fur", name = "Ginger", price = 80, fur = { 168, 107, 60 }, face = { 240, 214, 176 } },
	{ id = "fur_ash", kind = "fur", name = "Ash Grey", price = 120, fur = { 92, 92, 102 }, face = { 216, 210, 200 } },
	{ id = "fur_snow", kind = "fur", name = "Snow", price = 200, fur = { 236, 236, 240 }, face = { 250, 222, 214 } },
	{ id = "fur_mint", kind = "fur", name = "Mint", price = 300, fur = { 120, 200, 170 }, face = { 236, 250, 240 } },
	{ id = "fur_berry", kind = "fur", name = "Berry", price = 300, fur = { 170, 70, 130 }, face = { 250, 214, 230 } },
	{ id = "fur_gold", kind = "fur", name = "Golden", price = 600, fur = { 222, 170, 60 }, face = { 255, 236, 190 } },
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
