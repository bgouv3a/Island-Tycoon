--!strict
-- selene: allow(undefined_variable)
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Logic = ReplicatedStorage.Shared.Logic
	local Boats = require(Logic.Boats)
	local Exploration = require(Logic.Exploration)
	local Collect = require(Logic.Collect)
	local Economy = require(ReplicatedStorage.Shared.Config.Economy)

	local CATALOG: Boats.Catalog = { Skiff = { Name = "Barco", Price = { Wood = 60, Planks = 20, Coins = 150 }, RequiredStage = 2 } }
	local function request(distance: number?): Boats.Request
		return { OwnerSlot = 1, TargetSlot = 1, BoatId = "Skiff", Distance = distance or 4, Reach = 14 }
	end
	local function rich(stage: number): { [string]: any }
		return { Stage = stage, Resources = { Wood = 100, Planks = 30, Coins = 200 } }
	end

	describe("Boats.Buy", function()
		it("compra uma vez, cobra o preço inteiro e registra o barco", function()
			local data = rich(2)
			expect(Boats.Buy(data, request(), CATALOG)).to.equal("Ok")
			expect(Boats.Owns(data, "Skiff")).to.equal(true)
			expect(data.Resources.Wood).to.equal(40)
			expect(data.Resources.Planks).to.equal(10)
			expect(data.Resources.Coins).to.equal(50)
			expect(data.Stats.BoatsBought).to.equal(1)
			expect(Boats.Buy(data, request(), CATALOG)).to.equal("AlreadyOwned")
			expect(data.Resources.Coins).to.equal(50)
		end)

		it("exige a Ilha produtiva", function()
			local data = rich(1)
			expect(Boats.Buy(data, request(), CATALOG)).to.equal("StageLocked")
			expect(data.Boats).to.equal(nil)
			expect(data.Resources.Coins).to.equal(200)
		end)

		it("recusa sem saldo, fora do alcance, barco desconhecido e ilha alheia sem alterar nada", function()
			local poor: { [string]: any } = { Stage = 2, Resources = { Wood = 100, Planks = 19, Coins = 200 } }
			expect(Boats.Buy(poor, request(), CATALOG)).to.equal("Insufficient")
			expect(poor.Resources.Wood).to.equal(100)
			local data = rich(2)
			expect(Boats.Buy(data, request(40), CATALOG)).to.equal("OutOfReach")
			expect(Boats.Buy(data, request(0 / 0), CATALOG)).to.equal("OutOfReach")
			local unknown = request()
			unknown.BoatId = "Yacht"
			expect(Boats.Buy(data, unknown, CATALOG)).to.equal("UnknownBoat")
			local other = request()
			other.TargetSlot = 3
			expect(Boats.Buy(data, other, CATALOG)).to.equal("NotOwner")
			expect(data.Boats).to.equal(nil)
		end)

		it("o barco da configuração custa madeira, tábuas e moedas e exige a Vila tropical", function()
			local skiff = Economy.Boats.Skiff
			expect(skiff.Price.Wood ~= nil and skiff.Price.Planks ~= nil and skiff.Price.Coins ~= nil).to.equal(true)
			expect(skiff.RequiredStage).to.equal(3)
		end)
	end)

	describe("Exploration", function()
		it("registra cada marco uma única vez", function()
			local data: { [string]: any } = {}
			local marks = Exploration.NewMarks(data, { InCommerce = true, InWild = false, AtHome = false })
			expect(#marks).to.equal(1)
			Exploration.Apply(data, marks)
			Exploration.Apply(data, marks)
			expect(data.Stats.VisitedCommerce).to.equal(1)
			expect(#Exploration.NewMarks(data, { InCommerce = true, InWild = false, AtHome = false })).to.equal(0)
		end)

		it("só conta a volta para casa depois de descobrir a Ilha selvagem", function()
			local data: { [string]: any } = {}
			expect(#Exploration.NewMarks(data, { InCommerce = false, InWild = false, AtHome = true })).to.equal(0)
			Exploration.Apply(data, Exploration.NewMarks(data, { InCommerce = false, InWild = true, AtHome = false }))
			local marks = Exploration.NewMarks(data, { InCommerce = false, InWild = false, AtHome = true })
			expect(marks[1]).to.equal("ReturnedHome")
		end)
	end)

	describe("Coleta compartilhada", function()
		it("um nó compartilhado aceita qualquer jogador com recuperação própria", function()
			-- O servidor usa NodeSlot = ilha do jogador para nós compartilhados.
			local base = { OwnerSlot = 3, NodeSlot = 3, Now = 10, Distance = 4, Reach = 14 }
			local first = table.clone(base) :: any
			first.ReadyAt = 0
			expect(Collect.Evaluate(first)).to.equal("Ok")
			local again = table.clone(base) :: any
			again.ReadyAt = 18
			expect(Collect.Evaluate(again)).to.equal("Cooldown")
		end)
	end)
end
