--!strict
--[[
	Números e nomes da jogabilidade: ilhas, coleta, construção, produção, mercado e expansão.
	Limites vêm daqui, e não de números espalhados pelo código. Preços, custos e recompensas
	ficam em Config/Economy.
	Valores iniciais: definidos para o MVP e ajustáveis após os testes de desempenho (Fase 7).
]]

local Economy = require(script.Parent.Economy)

local Gameplay = {
	Islands = {
		MaxPerServer = 8, -- ilhas por servidor
		Columns = 4, -- ilhas por linha na grade
		Spacing = 320, -- distância entre centros de ilhas (Gameplay 2.0: ilha maior e expansões grandes)
		-- Chegada do jogador, relativa ao centro (frente da ilha é +Z). O jogador olha para a clareira.
		SpawnOffset = Vector3.new(0, 4, 34),
	},

	Resources = {
		WoodId = "Wood", -- identificador do recurso no perfil (persistido)
		WoodName = "Madeira", -- nome exibido ao jogador
		StoneId = "Stone",
		-- Quantidade, tempo de recuperação e alcance de cada tipo de coleta: Economy.Nodes.
	},

	Build = {
		ReachStuds = 16, -- distância máxima entre o jogador e o ponto de construção
		-- Pontos fixos na clareira (X, Z), relativos ao centro da ilha. Os identificadores são
		-- salvos no perfil (Buildings): podem mudar de posição, mas nunca de nome.
		-- B1 a B4: clareira central (estruturas pequenas). B5 a B8: lotes maiores na frente e nas
		-- laterais, com espaço para a Serraria e construções futuras.
		Sites = {
			-- Ilha inicial (docs/gameplay-2.0.md). B1 é o lote da primeira cabana.
			B1 = Vector2.new(0, -6),
			B2 = Vector2.new(-20, 6),
			B3 = Vector2.new(20, 6),
			B4 = Vector2.new(-20, -20),
			B5 = Vector2.new(20, -20),
			B6 = Vector2.new(-34, -6),
			B7 = Vector2.new(34, -6),
			B8 = Vector2.new(0, -30),
			-- Enseada Leste (expansão E1).
			X1 = Vector2.new(80, -16),
			X2 = Vector2.new(96, -16),
			X3 = Vector2.new(88, 10),
		},
		-- Ponto → expansão que o libera. Pontos fora desta lista estão sempre disponíveis.
		SiteAreas = { X1 = "E1", X2 = "E1", X3 = "E1" },
		-- Estágio mínimo da ilha para o ponto aparecer e aceitar construção.
		SiteStages = { B1 = 1, B2 = 2, B3 = 2, B4 = 2, B5 = 2, B6 = 3, B7 = 3, B8 = 3, X1 = 3, X2 = 3, X3 = 3 },
		Structures = Economy.Structures,
	},

	-- Construções produtivas, por identificador de estrutura (ver Logic/Production).
	-- Produzem somente enquanto o dono está conectado; o estoque é salvo no perfil (Storage).
	Production = {
		ReachStuds = 16, -- distância máxima para recolher o estoque
		TickSeconds = 1, -- intervalo do relógio de produção no servidor
		-- Regras por nível (quantidade, intervalo, capacidade e custo): Economy.Upgrades.
		Producers = {
			Sawmill = { ResourceId = "Wood", Levels = Economy.Upgrades.Sawmill },
			Quarry = { ResourceId = "Stone", Levels = Economy.Upgrades.Quarry },
			-- Consome Input.Amount de Input.ResourceId por ciclo; sem matéria-prima, não produz.
			Workshop = { ResourceId = "Planks", Input = { ResourceId = "Wood", Amount = 2 }, Levels = Economy.Upgrades.Workshop },
		},
	},

	-- Mercado do píer (preços em Config/Economy). Posição relativa ao centro da ilha (X, Z).
	Market = {
		Offset = Vector2.new(-12, 44),
	},

	-- Regiões compartilhadas do arquipélago (fora da grade de ilhas, dentro do oceano), acessíveis
	-- de barco. Center em coordenadas do mundo (Y = altura do gramado). Radius: raio da ilha.
	Regions = {
		Commerce = { Name = "Ilha comercial", Center = Vector3.new(480, 0, 560), Radius = 52 },
		Wild = { Name = "Ilha selvagem", Center = Vector3.new(480, 0, -270), Radius = 58 },
		VisitTickSeconds = 1, -- intervalo da verificação de chegada às regiões
		HomeRadius = 60, -- distância ao centro da própria ilha que conta como "voltou para casa"
	},

	-- Reconstruções (projetos únicos). Posição do prompt/objeto relativa ao centro da ilha (X, Z).
	-- Custos, estágio e textos: Economy.Projects.
	Projects = {
		pier = { Position = Vector2.new(0, 50), ReachStuds = 14 },
		trail = { Position = Vector2.new(5, 22), ReachStuds = 14 },
		garden = { Position = Vector2.new(-9, 8), ReachStuds = 14 },
		market = { Position = Vector2.new(-5, 39), ReachStuds = 14 },
	},

	-- Visitas: intervalo mínimo entre viagens e ponto de chegada (relativo ao centro da ilha).
	Visits = { CooldownSeconds = 3 },

	Boat = {
		WaterY = -2, -- superfície da água (Environment)
		DockOffset = Vector3.new(8, 0, 70), -- ponto de surgimento do barco, relativo ao centro da ilha
		BuyReachStuds = 14, -- distância máxima do ponto de compra no píer
		-- Fora destes limites (ou muito abaixo/acima da água) o barco volta ao píer.
		MinCorner = Vector2.new(-420, -420),
		MaxCorner = Vector2.new(1380, 720),
	},

	-- Expansões: geometria da área nova, relativa ao centro da ilha (X, Z). Custo: Economy.Expansions.
	Expansions = {
		E1 = {
			Center = Vector2.new(88, -4), -- centro do gramado novo
			Radius = 24, -- raio do gramado (a praia vai até Radius + 6)
			BridgeFrom = 54, -- X onde começa a faixa de areia que liga as duas partes
			Sign = Vector2.new(52, -14), -- placa de compra, na praia leste da ilha principal
			ReachStuds = 14,
		},
	},

	Remotes = {
		-- Coleta: pedidos por jogador. Acima disso, a chamada é ignorada.
		CollectCapacity = 5,
		CollectRefillPerSecond = 2,
		-- Construção: pedidos por jogador.
		BuildCapacity = 3,
		BuildRefillPerSecond = 1,
		-- Recolher o estoque de uma construção produtiva.
		HarvestCapacity = 4,
		HarvestRefillPerSecond = 2,
		-- Venda no mercado, melhoria e expansão.
		SellCapacity = 4,
		SellRefillPerSecond = 2,
		UpgradeCapacity = 3,
		UpgradeRefillPerSecond = 1,
		ExpandCapacity = 2,
		ExpandRefillPerSecond = 0.5,
		-- Abastecer máquinas, entregar pedidos e avançar de estágio.
		SupplyCapacity = 4,
		SupplyRefillPerSecond = 2,
		DeliverCapacity = 3,
		DeliverRefillPerSecond = 1,
		StageCapacity = 2,
		StageRefillPerSecond = 0.5,
		-- Barco: comprar e chamar/recuperar.
		-- Reconstruções e visitas.
		ProjectCapacity = 3,
		ProjectRefillPerSecond = 1,
		VisitCapacity = 2,
		VisitRefillPerSecond = 0.5,
		BoatCapacity = 2,
		BoatRefillPerSecond = 0.5,
		-- Pedido do saldo inicial.
		RequestCapacity = 3,
		RequestRefillPerSecond = 1,
	},
}

return Gameplay
