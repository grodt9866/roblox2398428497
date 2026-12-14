# Publishing guide (for Kai)

How to put the game on Roblox once you've tested it in Studio. Roblox menus move around; if a step doesn't match,
search the Roblox Creator Hub for the setting name.

## 1. Before publishing
- **Test first** with the "Hunt round checklist" in TESTING_GUIDE.md (Test tab → Players: 2 or 3 → Start).
- **Pick the title.** It's still open (not "Grilla" or anything close to GILLA).

## 2. Publish
1. Open `build/Simian.rbxl` in Studio.
2. **File → Publish to Roblox As…** → create a new experience → name and description → Create.
3. **Game Settings → Security → turn on "Enable Studio Access to API Services".** Without this, saving (bananas,
   wins, shop items) won't work in Studio. The game still runs; it just tells you your visit isn't saved.
4. **Game Settings → Permissions:** keep it **Private** while friends test. Make it Public when you're happy.
5. Devices: PC, phone, tablet and console are all supported. Tick them under **Game Settings → Basic Info**.

## 3. Content maturity questionnaire (required)
Roblox requires this before the game can be found or played by many players (Creator Dashboard → your experience →
Audience → Maturity & Compliance). Answer honestly. Our research (docs/research/DESIGN_RESEARCH_2026-12-12.md)
suggests answers like these, but **check the current questions yourself**:
- **Violence:** unrealistic; a caught monkey bursts into a puff of stuffing and disappears. No realistic blood.
- **Blood:** none realistic. A few short black "ichor" bits appear for under a second.
- **Fear:** a scary monster chases players (repeated scary moments). This is likely **Mild** or **Moderate**.
- **No** romance, gambling, alcohol, crude humour, free-form user-made content, or paid random items.
A Moderate label hides the game from players under 9, which fits our 9–16 audience.

## 4. What's saved
Bananas, wins, monster wins, catches, rounds played, the cosmetics you own and wear, whether you've seen the
tutorial, and your camera settings. Nothing is bought with Robux. There are no paid random items.

## 5. Updating later
Change code → `rojo build -o build/Simian.rbxl` (or the Terminal command Claude gives you) → open → **File →
Publish to Roblox** (same experience). Players get the update in new servers.

## Robux banana packs (Developer Products)
1. Publish the game first (File → Publish to Roblox).
2. Creator Hub → your game → Monetization → Developer Products → Create. Make 4 products:
   Banana Bunch 99 R$, Banana Crate 249 R$, Banana Truck 499 R$, Banana Mountain 999 R$.
3. Copy each product's ID into `src/ReplicatedStorage/Shared/Config/Store.luau` (`productId = ...`), or send the IDs to Claude.
4. Rebuild and publish. In Studio, test purchases are free and don't save.
