-- Server entry point: initialise services in order.
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Services = script.Parent.Services

require(ReplicatedStorage.Shared.Net.Remotes).createAll()
require(Services.GymBuilder).build()
require(Services.CharacterService).init()
require(Services.NoiseService).init()
require(Services.MovementGuardService).init()
require(Services.ItemService).init()
require(Services.RecyclerService).init()
require(Services.SalvageService).init()
