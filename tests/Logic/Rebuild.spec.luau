--!strict
-- selene: allow(undefined_variable)
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local Logic = ReplicatedStorage.Shared.Logic
	local Projects = require(Logic.Projects)
	local Build = require(Logic.Build)
	local Market = require(Logic.Market)
	local Objectives = require(Logic.Objectives)
	local PlayerMigrations = require(Logic.PlayerMigrations)
	local SchemaMigrator = require(Logic.SchemaMigrator)
	local Economy = require(ReplicatedStorage.Shared.Config.Economy)

	local CATALOG: Projects.Catalog = Economy.Projects :: any
	local function request(id: string, distance: number?): Projects.Request
		return { OwnerSlot = 1, TargetSlot = 1, ProjectId = id, Distance = distance or 3, Reach = 14 }
	end

	describe("Projects (reconstruções)", function()
		it("reconstrói o píer uma única vez, cobrando o custo", function()
			local data: { [string]: any } = { Stage = 1, Resources = { Wood = 7 } }
			expect(Projects.Apply(data, request("pier"), CATALOG)).to.equal("Ok")
			expect(data.Resources.Wood).to.equal(2)
			expect(Projects.IsDone(data, "pier")).to.equal(true)
			expect(Projects.Apply(data, request("pier"), CATALOG)).to.equal("AlreadyDone")
			expect(data.Resources.Wood).to.equal(2)
		end)

		it("respeita o estágio, o alcance, o saldo e a ilha, sem alterar nada", function()
			local data: { [string]: any } = { Stage = 1, Resources = { Wood = 50, Coins = 50 } }
			expect(Projects.Apply(data, request("trail"), CATALOG)).to.equal("StageLocked")
			expect(Projects.Apply(data, request("pier", 40), CATALOG)).to.equal("OutOfReach")
			expect(Projects.Apply(data, request("castelo"), CATALOG)).to.equal("UnknownProject")
			local other = request("pier")
			other.TargetSlot = 2
			expect(Projects.Apply(data, other, CATALOG)).to.equal("NotOwner")
			local poor: { [string]: any } = { Stage = 1, Resources = { Wood = 4 } }
			expect(Projects.Apply(poor, request("pier"), CATALOG)).to.equal("Insufficient")
			expect(data.Projects).to.equal(nil)
			expect(data.Resources.Wood).to.equal(50)
		end)

		it("IsAvailable mostra só o que o estágio permite e ainda não foi feito", function()
			local data: { [string]: any } = { Stage = 2, Projects = { pier = true } }
			expect(Projects.IsAvailable(data, "pier", CATALOG)).to.equal(false)
			expect(Projects.IsAvailable(data, "trail", CATALOG)).to.equal(true)
			expect(Projects.IsAvailable(data, "market", CATALOG)).to.equal(false)
		end)
	end)

	describe("Build (estágios do Gameplay 2.0)", function()
		local catalog: Build.Catalog = {
			Sites = { B1 = true, B2 = true },
			Structures = Economy.Structures :: any,
			CurrencyId = "Wood",
			SiteStages = { B1 = 1, B2 = 2 },
		}
		local function build(site: string, structure: string): Build.Request
			return { OwnerSlot = 1, TargetSlot = 1, SiteId = site, StructureId = structure, Distance = 2, Reach = 16 }
		end

		it("na Ilha abandonada só a cabana no lote B1", function()
			local data: { [string]: any } = { Stage = 1, Resources = { Wood = 50 }, Buildings = {} }
			expect(Build.Apply(data :: any, build("B1", "Sawmill"), catalog)).to.equal("StageLocked")
			expect(Build.Apply(data :: any, build("B2", "Cabin"), catalog)).to.equal("Locked")
			expect(Build.Apply(data :: any, build("B1", "Cabin"), catalog)).to.equal("Ok")
			expect(data.Resources.Wood).to.equal(42)
		end)

		it("no Acampamento a Serraria e o ponto B2 ficam disponíveis", function()
			local data: { [string]: any } = { Stage = 2, Resources = { Wood = 50 }, Buildings = { B1 = "Cabin" } }
			expect(Build.Apply(data :: any, build("B2", "Sawmill"), catalog)).to.equal("Ok")
		end)
	end)

	describe("Mercado fechado até o píer", function()
		it("recusa vender sem o píer reconstruído", function()
			local config: Market.Config = { CurrencyId = "Coins", RequiredProject = "pier", MaxLot = 200, Prices = { Wood = 1 } }
			local data: { [string]: any } = { Resources = { Wood = 10 } }
			local sell: Market.SellRequest = { OwnerSlot = 1, TargetSlot = 1, ResourceId = "Wood", Amount = 5, Distance = 2, Reach = 16 }
			expect((Market.Sell(data, sell, config))).to.equal("Closed")
			data.Projects = { pier = true }
			expect((Market.Sell(data, sell, config))).to.equal("Ok")
		end)
	end)

	describe("Objectives (reconstruções)", function()
		it("conta projeto concluído", function()
			local definition: Objectives.Definition = { Id = "P", Text = "", Kind = "Project", Key = "pier", Target = 1, Reward = { Wood = 1 }, Guide = "Project" }
			expect(Objectives.Progress(definition, {}, { Producers = {} })).to.equal(0)
			expect(Objectives.Progress(definition, { Projects = { pier = true } }, { Producers = {} })).to.equal(1)
		end)
	end)

	describe("PlayerMigrations (v7 → v8: Gameplay 2.0)", function()
		it("perfil antigo avançado mantém tudo e recebe as reconstruções que já tinha", function()
			local data: { [string]: any } = {
				SchemaVersion = 7,
				Resources = { Coins = 409, Wood = 72 },
				Buildings = { B5 = "Sawmill", X2 = "Fence" },
				Levels = { B5 = 2 },
				Expansions = { E1 = true },
				Stage = 2,
				Objective = 18,
				Boats = { Skiff = true },
			}
			SchemaMigrator.Apply(data, 7, 8, PlayerMigrations)
			expect(data.SchemaVersion).to.equal(8)
			expect(data.Stage).to.equal(3)
			expect(data.Projects.pier).to.equal(true)
			expect(data.Projects.market).to.equal(true)
			expect(data.Objective).to.equal(0)
			expect(data.Resources.Coins).to.equal(409)
			expect(data.Levels.B5).to.equal(2)
			expect(data.Boats.Skiff).to.equal(true)
		end)

		it("perfil novo (sem construções) começa sem reconstruções", function()
			local data: { [string]: any } = { SchemaVersion = 7, Resources = {}, Buildings = {}, Stage = 1 }
			SchemaMigrator.Apply(data, 7, 8, PlayerMigrations)
			expect(next(data.Projects)).to.equal(nil)
			expect(data.Stage).to.equal(1)
		end)
	end)
end
