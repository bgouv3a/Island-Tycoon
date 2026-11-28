--!strict
--[[
	Compra de barcos. Lógica pura, sem serviços do Roblox.

	- O perfil guarda só os barcos comprados (Boats: barco → true). A posição nunca é salva.
	- Preço, estágio exigido e posse são verificados e aplicados na mesma chamada: o mesmo barco
	  nunca é pago duas vezes.
	- Ordem: ilha → dono → barco → já comprado → estágio → alcance → saldo.
]]

local Cost = require(script.Parent.Cost)
local Stats = require(script.Parent.Stats)

local Boats = {}

export type Definition = { Name: string, Price: Cost.Cost, RequiredStage: number }
export type Catalog = { [string]: Definition }

export type Request = {
	OwnerSlot: number?,
	TargetSlot: number,
	BoatId: string,
	Distance: number,
	Reach: number,
}

export type Result = "Ok" | "NoIsland" | "NotOwner" | "UnknownBoat" | "AlreadyOwned" | "StageLocked" | "OutOfReach" | "Insufficient" | "Invalid"

function Boats.Owns(data: { [string]: any }, boatId: string): boolean
	local owned = data.Boats
	return type(owned) == "table" and owned[boatId] == true
end

function Boats.Buy(data: { [string]: any }, request: Request, catalog: Catalog): Result
	if request.OwnerSlot == nil then
		return "NoIsland"
	end
	if request.OwnerSlot ~= request.TargetSlot then
		return "NotOwner"
	end
	local definition = catalog[request.BoatId]
	if definition == nil then
		return "UnknownBoat"
	end
	if Boats.Owns(data, request.BoatId) then
		return "AlreadyOwned"
	end
	local stage = data.Stage
	if type(stage) ~= "number" or stage ~= stage or stage < definition.RequiredStage then
		return "StageLocked"
	end
	if not (request.Distance <= request.Reach) then
		return "OutOfReach"
	end
	if type(data.Resources) ~= "table" then
		return "Invalid"
	end
	if not Cost.Spend(data.Resources, definition.Price) then
		return "Insufficient"
	end
	if type(data.Boats) ~= "table" then
		data.Boats = {}
	end
	data.Boats[request.BoatId] = true
	Stats.Add(data, "BoatsBought", 1)
	return "Ok"
end

return Boats
