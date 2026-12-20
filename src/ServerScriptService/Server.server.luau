-- Server entry point: initialise services in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = script.Parent.Services

require(ReplicatedStorage.Shared.Net.Remotes).createAll()
-- One bright, friendly lighting setup for every map (Kai, 2026-12-20: "it should be well lit")
require(Services.LightingSetup).apply()
-- Monkey Grove is the lobby (Kai, 2026-12-14). The movement test gym (GymBuilder) is no longer built.
require(Services.LobbyBuilder).build()
require(Services.PlayerDataService).init()
require(Services.CharacterService).init()
require(Services.NoiseService).init()
require(Services.MovementGuardService).init()
require(Services.ItemService).init()
require(Services.RecyclerService).init()
require(Services.HuntService).init()
require(Services.SalvageService).init()
require(Services.ShopService).init()
require(Services.StoreService).init()
require(Services.HighWaterService).init()
-- Pick Hunt (the main game), Salvage or High Water on the title screen; all three run side by side (Kai, 2026-12-14)
require(Services.PartyService).init()
require(Services.ModeSelect).init()
