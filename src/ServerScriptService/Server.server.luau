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
require(Services.HuntService).init()
require(Services.SalvageService).init()
require(Services.ShopService).init()
-- Lobby vote between Hunt (the main game), Salvage and High Water (Kai, 2026-12-14: "make the game modes")
require(Services.ModeDirector).init()
