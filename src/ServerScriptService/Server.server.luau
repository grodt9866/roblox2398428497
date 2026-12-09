-- Server entry point: initialise services in order.
local Services = script.Parent.Services

require(Services.CharacterService).init()
