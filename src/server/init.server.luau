--!strict
--[[
	Bootstrap do servidor. A ordem importa: NetService antes de DataService.
	Novos serviços devem ser adicionados aqui, e não iniciados em outros scripts.
]]

local NetService = require(script.Services.NetService)
local DataService = require(script.Services.DataService)
local IslandService = require(script.Services.IslandService)
local BuildService = require(script.Services.BuildService)
local ProductionService = require(script.Services.ProductionService)
local RegionService = require(script.Services.RegionService)
local MarketService = require(script.Services.MarketService)
local BoatService = require(script.Services.BoatService)
local ProjectService = require(script.Services.ProjectService)
local VisitService = require(script.Services.VisitService)
local ExpansionService = require(script.Services.ExpansionService)
local ObjectiveService = require(script.Services.ObjectiveService)

NetService.Init()
DataService.Init()
IslandService.Init()
BuildService.Init()
ProductionService.Init()
RegionService.Init()
MarketService.Init()
BoatService.Init()
ProjectService.Init()
VisitService.Init()
ExpansionService.Init()
ObjectiveService.Init()
