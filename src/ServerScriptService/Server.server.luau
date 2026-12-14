-- Server entry point: initialise services in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = script.Parent.Services

require(ReplicatedStorage.Shared.Net.Remotes).createAll()
require(Services.GymBuilder).build()
require(Services.PlayerDataService).init()
require(Services.CharacterService).init()
require(Services.NoiseService).init()
require(Services.MovementGuardService).init()
require(Services.ItemService).init()
require(Services.RecyclerService).init()
-- Kai, 2026-12-12: the Hunt round is the main game. Salvage stays in the code for later.
require(Services.HuntService).init()
require(Services.ShopService).init()
