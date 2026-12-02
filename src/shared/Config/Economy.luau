--!strict
--[[
	Economia do Island Tycoon: recursos, preços, custos, melhorias, expansões e recompensas.
	Todos os números de balanceamento ficam aqui (valores PROVISÓRIOS, ver docs/decisoes.md D-034).

	Referência de ritmo usada no balanceamento (estimativa, a confirmar em teste com jogadores):
	- coleta manual: cerca de 0,6 madeira/s andando entre as palmeiras;
	- Serraria nível 1: 0,2 madeira/s (vale menos que a coleta, mas trabalha sozinha);
	- Serraria nível 5: 1 madeira/s (passa a coleta manual: a automação compensa).

	Identificadores (Coins, Wood, Stone, E1, ...) são salvos no perfil: podem mudar de nome
	exibido e de valor, mas nunca de identificador.
]]

export type Cost = { [string]: number } -- recurso → quantidade

export type UpgradeLevel = {
	Amount: number, -- unidades por ciclo
	IntervalSeconds: number,
	Capacity: number,
	InputCapacity: number?, -- estoque de entrada (só máquinas que consomem matéria-prima)
	Cost: Cost?, -- custo para chegar a este nível (o nível 1 não tem custo)
}

export type OrderTemplate = { Id: string, Name: string, Needs: Cost, Reward: number }

export type Objective = {
	Id: string,
	Text: string,
	Kind: "Stat" | "Buildings" | "Producers" | "Level" | "Expansion" | "Structure" | "Stage" | "Project",
	Key: string?, -- estatística (Stat), área (Expansion) ou estrutura (Structure)
	Target: number,
	Reward: Cost,
	-- Alvo do feixe-guia no cliente. Boat = píer da própria ilha; Commerce/Wild = regiões compartilhadas;
	-- Home = a própria ilha.
	Guide: "Tree" | "Site" | "Producer" | "Rock" | "Market" | "Expansion" | "Stage" | "Boat" | "Commerce" | "Wild" | "Copper" | "Home" | "Project",
	GuideKey: string?, -- estrutura alvo quando Guide = Producer (padrão: Sawmill)
}

local Economy = {
	CurrencyId = "Coins",

	-- Recursos conhecidos, na ordem de exibição. Um material novo (ex.: Planks, tábuas feitas
	-- na Serraria a partir de madeira) entra aqui e passa a aparecer no HUD e no perfil.
	Resources = {
		Coins = { Name = "Moedas", Order = 1 },
		Wood = { Name = "Madeira", Order = 2 },
		Stone = { Name = "Pedra", Order = 3 },
		Planks = { Name = "Tábuas", Order = 4 }, -- material processado (Carpintaria: 2 madeira → 1 tábua)
		Copper = { Name = "Cobre", Order = 5 }, -- só na Ilha selvagem; sem venda nem uso ainda (uso futuro)
	},

	-- Recursos coletáveis à mão (palmeiras e rochas da ilha).
	Nodes = {
		Tree = { ResourceId = "Wood", Amount = 2, CooldownSeconds = 6, ReachStuds = 14 },
		Rock = { ResourceId = "Stone", Amount = 2, CooldownSeconds = 12, ReachStuds = 14 },
		-- Veios compartilhados da Ilha selvagem: o tempo de recuperação é por jogador.
		Copper = { ResourceId = "Copper", Amount = 1, CooldownSeconds = 8, ReachStuds = 14 },
	},

	-- Mercado no píer: venda de recursos por moedas.
	Market = {
		ReachStuds = 16,
		MaxLot = 200, -- máximo vendido por pedido (MaxLot × maior preço ≤ 1000, limite do ResourceLedger)
		Prices = { Wood = 1, Stone = 3, Planks = 5 }, -- moedas por unidade
	},

	-- Pedidos comerciais do píer: 3 vagas, preenchidas em ordem fixa por Templates (em ciclo).
	-- Pagam cerca de 1,4 a 1,6 vez a venda direta, sempre consumindo os recursos inteiros na entrega.
	-- Sem sorteio, sem prazo e sem renovação diária: o próximo pedido só aparece após uma entrega.
	Orders = {
		Slots = 3,
		Templates = {
			{ Id = "O1", Name = "Lenha para o farol", Needs = { Wood = 20 }, Reward = 32 },
			{ Id = "O2", Name = "Pedras para o cais", Needs = { Stone = 10 }, Reward = 45 },
			{ Id = "O3", Name = "Tábuas para barcos", Needs = { Planks = 6 }, Reward = 45 },
			{ Id = "O4", Name = "Reforma da vila", Needs = { Wood = 30, Stone = 8 }, Reward = 80 },
			{ Id = "O5", Name = "Assoalho do armazém", Needs = { Planks = 12 }, Reward = 90 },
			{ Id = "O6", Name = "Muro do porto", Needs = { Stone = 20 }, Reward = 90 },
			{ Id = "O7", Name = "Casa de praia", Needs = { Wood = 40, Planks = 8 }, Reward = 120 },
			{ Id = "O8", Name = "Estaleiro", Needs = { Planks = 20, Stone = 12 }, Reward = 190 },
		} :: { OrderTemplate },
	},

	-- Estágios da ilha. O estágio 2 é liberado pelo jogador (botão) quando os requisitos são cumpridos.
	-- Barcos. O barco comprado fica salvo (Boats); a posição não é salva: ele aparece no píer.
	Boats = {
		Skiff = {
			Name = "Barco",
			Price = { Wood = 60, Planks = 20, Coins = 150 } :: Cost,
			RequiredStage = 3, -- Vila tropical
			MaxSpeed = 36, -- studs/s
			Acceleration = 14, -- studs/s²
			TurnSpeed = 1.5, -- rad/s em velocidade máxima
			RecoverCooldownSeconds = 5,
		},
	},

	-- Estágios da ilha (Gameplay 2.0). O servidor avança sozinho quando os requisitos são cumpridos.
	-- Estágios com Planned = true são a continuação planejada (ainda sem requisitos jogáveis).
	Stages = {
		{ Name = "Ilha abandonada" },
		{
			Name = "Acampamento",
			Requirements = {
				{ Kind = "Project", Key = "pier", Target = 1, Text = "Reconstruir o píer" },
				{ Kind = "Structure", Key = "Cabin", Target = 1, Text = "Construir uma cabana" },
			},
			Reward = { Coins = 15 } :: Cost,
			Benefits = { "Serraria", "Caminhos e jardim", "Expansão: Enseada Leste" },
		},
		{
			Name = "Vila tropical",
			Requirements = {
				{ Kind = "Expansion", Key = "E1", Target = 1, Text = "Expandir para a Enseada Leste" },
				{ Kind = "Structure", Key = "Sawmill", Target = 1, Text = "Construir uma Serraria" },
			},
			Reward = { Coins = 25 } :: Cost,
			Benefits = { "Pedreira e Carpintaria", "Mercado do porto e pedidos", "Barco e outras ilhas" },
		},
		{ Name = "Ilha desenvolvida", Planned = true, OrderBonus = 0.25, Benefits = { "Em breve" } },
		{ Name = "Paraíso tropical", Planned = true, Benefits = { "Em breve" } },
	},

	-- Reconstruções: projetos únicos que mudam o visual da ilha (posições em Gameplay.Projects).
	Projects = {
		pier = { Name = "Reconstruir o píer", Stage = 1, Cost = { Wood = 5 } :: Cost },
		trail = { Name = "Abrir caminhos", Stage = 2, Cost = { Wood = 10, Coins = 10 } :: Cost },
		garden = { Name = "Jardim da praça", Stage = 2, Cost = { Coins = 15 } :: Cost },
		market = { Name = "Mercado do porto", Stage = 3, Cost = { Coins = 40, Wood = 20 } :: Cost },
	},

	-- Estruturas: custo em recursos. MaxPerIsland limita quantas o jogador pode ter (opcional).
	Structures = {
		-- RequiredStage: estágio da ilha que libera a estrutura (Gameplay 2.0).
		Fence = { Name = "Cerca", Cost = 2, Kind = "Decor", RequiredStage = 2, MaxPerStage = { 0, 2, 4, 6, 8 } },
		Cabin = { Name = "Cabana", Cost = 8, Kind = "Home", RequiredStage = 1, MaxPerStage = { 1, 2, 3, 4, 5 } },
		-- MaxPerStage: limite por estágio da ilha (índice = estágio).
		Sawmill = { Name = "Serraria", Cost = 15, Kind = "Producer", RequiredStage = 2, MaxPerIsland = 2, MaxPerStage = { 0, 1, 2, 2, 3 } },
		-- Price: custo com vários recursos (substitui Cost em madeira).
		Quarry = { Name = "Pedreira", Cost = 0, Price = { Wood = 20, Coins = 30 } :: Cost, Kind = "Producer", RequiredStage = 3, MaxPerIsland = 1, MaxPerStage = { 0, 0, 1, 2, 2 } },
		Workshop = { Name = "Carpintaria", Cost = 0, Price = { Wood = 40, Stone = 10, Coins = 50 } :: Cost, Kind = "Producer", RequiredStage = 3, MaxPerIsland = 1, MaxPerStage = { 0, 0, 1, 2, 2 } },
	},

	-- Melhorias das construções produtivas, por estrutura. O índice é o nível.
	Upgrades = {
		Sawmill = {
			{ Amount = 1, IntervalSeconds = 5, Capacity = 30 },
			{ Amount = 1, IntervalSeconds = 3, Capacity = 45, Cost = { Coins = 25, Stone = 4 } },
			{ Amount = 2, IntervalSeconds = 4, Capacity = 60, Cost = { Coins = 60, Stone = 10 } },
			{ Amount = 2, IntervalSeconds = 3, Capacity = 90, Cost = { Coins = 140, Stone = 20 } },
			{ Amount = 3, IntervalSeconds = 3, Capacity = 120, Cost = { Coins = 300, Stone = 40 } },
		} :: { UpgradeLevel },
		-- Pedreira: 0,125 pedra/s no nível 1 (a coleta manual rende cerca de 0,3/s).
		Quarry = {
			{ Amount = 1, IntervalSeconds = 8, Capacity = 20 },
			{ Amount = 1, IntervalSeconds = 6, Capacity = 30, Cost = { Coins = 40, Wood = 10 } },
			{ Amount = 2, IntervalSeconds = 8, Capacity = 40, Cost = { Coins = 90, Wood = 25 } },
			{ Amount = 2, IntervalSeconds = 6, Capacity = 60, Cost = { Coins = 180, Wood = 40 } },
		} :: { UpgradeLevel },
		-- Carpintaria: consome 2 madeira por tábua (Gameplay.Production.Producers.Workshop.Input).
		Workshop = {
			{ Amount = 1, IntervalSeconds = 6, Capacity = 20, InputCapacity = 30 },
			{ Amount = 1, IntervalSeconds = 4, Capacity = 30, InputCapacity = 50, Cost = { Coins = 60, Stone = 10 } },
			{ Amount = 2, IntervalSeconds = 5, Capacity = 40, InputCapacity = 80, Cost = { Coins = 140, Stone = 20, Planks = 10 } },
		} :: { UpgradeLevel },
	},

	-- Expansões territoriais. Os pontos de construção de cada área estão em Config/Gameplay.
	Expansions = {
		E1 = { Name = "Enseada Leste", Cost = { Coins = 40, Wood = 20 } :: Cost, RequiredStage = 2 },
	},

	-- Objetivos iniciais, em ordem. Recompensas moderadas, entregues pelo servidor ao concluir.
	Objectives = {
		{ Id = "CollectWood", Text = "Colete madeira nas palmeiras", Kind = "Stat", Key = "WoodCollected", Target = 4, Reward = { Wood = 2 }, Guide = "Tree" },
		{ Id = "RebuildPier", Text = "Reconstrua o píer (5 madeira)", Kind = "Project", Key = "pier", Target = 1, Reward = { Coins = 5 }, Guide = "Project", GuideKey = "pier" },
		{ Id = "SellWood", Text = "Venda madeira no mercado do píer", Kind = "Stat", Key = "CoinsEarned", Target = 5, Reward = { Wood = 3 }, Guide = "Market" },
		{ Id = "FirstCabin", Text = "Construa sua cabana (8 madeira)", Kind = "Structure", Key = "Cabin", Target = 1, Reward = { Coins = 10 }, Guide = "Site" },
		{ Id = "BuildSawmill", Text = "Construa a Serraria (15 madeira)", Kind = "Structure", Key = "Sawmill", Target = 1, Reward = { Coins = 10 }, Guide = "Site" },
		{ Id = "Harvest", Text = "Recolha a madeira da Serraria", Kind = "Stat", Key = "Harvested", Target = 1, Reward = { Wood = 5 }, Guide = "Producer" },
		{ Id = "Expand", Text = "Expanda a ilha: Enseada Leste", Kind = "Expansion", Key = "E1", Target = 1, Reward = { Coins = 20 }, Guide = "Expansion" },
		{ Id = "CollectStone", Text = "Colete pedra na Enseada Leste", Kind = "Stat", Key = "StoneCollected", Target = 4, Reward = { Coins = 10 }, Guide = "Rock" },
		{ Id = "OpenTrails", Text = "Abra os caminhos da ilha", Kind = "Project", Key = "trail", Target = 1, Reward = { Wood = 5 }, Guide = "Project", GuideKey = "trail" },
		{ Id = "BuildQuarry", Text = "Construa uma Pedreira", Kind = "Structure", Key = "Quarry", Target = 1, Reward = { Wood = 10 }, Guide = "Site" },
		{ Id = "BuildWorkshop", Text = "Construa uma Carpintaria", Kind = "Structure", Key = "Workshop", Target = 1, Reward = { Coins = 20 }, Guide = "Site" },
		{ Id = "MakePlanks", Text = "Produza 5 tábuas na Carpintaria", Kind = "Stat", Key = "PlanksProduced", Target = 5, Reward = { Wood = 10 }, Guide = "Producer", GuideKey = "Workshop" },
		{ Id = "PortMarket", Text = "Reconstrua o mercado do porto", Kind = "Project", Key = "market", Target = 1, Reward = { Stone = 5 }, Guide = "Project", GuideKey = "market" },
		{ Id = "BuildBoat", Text = "Construa seu barco no píer", Kind = "Stat", Key = "BoatsBought", Target = 1, Reward = { Planks = 5 }, Guide = "Boat" },
	} :: { Objective },
}

return Economy
