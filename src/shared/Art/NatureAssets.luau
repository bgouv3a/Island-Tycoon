--!strict
--[[
	Biblioteca de natureza (modelos feitos no Blender e enviados ao Roblox por Open Cloud).
	ARQUIVO GERADO por tools/assets/gen_nature_luau.py — não edite à mão.

	Cada asset: AssetId (modelo no Roblox), Height (altura em studs), Parts (nome da peça →
	cor hex e grupo), Base (grupos que ficam sempre) e Top (grupos que somem na recuperação
	dos nós de coleta). Peças do importador chegam cinza: a cor vem daqui.
	Máquinas: Functional lista as peças com papel no jogo (Base, Output, Input, Blade...) e
	Tiers dá o nível mínimo de cada peça de evolução (atributo MinLevel).
]]

export type Part = { Color: string, Group: string }
export type Asset = {
	AssetId: number,
	Height: number,
	Parts: { [string]: Part },
	Base: { string }?,
	Top: { string }?,
	Functional: { string }?,
	Tiers: { [string]: number }?,
}

local Assets: { [string]: Asset } = {
	arbusto_a = {
		AssetId = 97934156434654,
		Height = 3.15,
		Parts = {
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_Bush = { Color = "469254", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
		},
	},
	arbusto_b = {
		AssetId = 71550950384151,
		Height = 3.15,
		Parts = {
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_Bush = { Color = "469254", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Flores_FlowerPink = { Color = "FF78AA", Group = "Flores" },
			Flores_FlowerYellow = { Color = "FFD650", Group = "Flores" },
			Flores_FlowerWhite = { Color = "FFFAF0", Group = "Flores" },
		},
	},
	arbusto_c = {
		AssetId = 131853834373706,
		Height = 3.2,
		Parts = {
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_LeafRib = { Color = "B6D882", Group = "Folhas" },
			Folhas_Leaf = { Color = "469852", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
		},
	},
	arvore_tropical_a = {
		AssetId = 118428640879850,
		Height = 11.99,
		Parts = {
			Tronco_Trunk = { Color = "A87648", Group = "Tronco" },
			Tronco_TrunkDark = { Color = "845834", Group = "Tronco" },
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_Bush = { Color = "469254", Group = "Folhas" },
		},
		Base = { "Tronco" },
		Top = { "Folhas", "Flores" },
	},
	arvore_tropical_b = {
		AssetId = 103156057713864,
		Height = 10.53,
		Parts = {
			Tronco_Trunk = { Color = "A87648", Group = "Tronco" },
			Tronco_TrunkDark = { Color = "845834", Group = "Tronco" },
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
			Folhas_Leaf = { Color = "469852", Group = "Folhas" },
			Flores_FlowerFlame = { Color = "E85430", Group = "Flores" },
			Flores_FlowerOrange = { Color = "F89638", Group = "Flores" },
		},
		Base = { "Tronco" },
		Top = { "Folhas", "Flores" },
	},
	flores_a = {
		AssetId = 126426359187569,
		Height = 1.93,
		Parts = {
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_Bush = { Color = "469254", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_FernDark = { Color = "34804A", Group = "Folhas" },
			Folhas_LeafRib = { Color = "B6D882", Group = "Folhas" },
			Folhas_Fern = { Color = "5CAA58", Group = "Folhas" },
			Flores_FlowerPink = { Color = "FF78AA", Group = "Flores" },
			Flores_Gold = { Color = "F6C440", Group = "Flores" },
			Flores_FlowerFlame = { Color = "E85430", Group = "Flores" },
			Flores_FlowerYellow = { Color = "FFD650", Group = "Flores" },
		},
	},
	flores_b = {
		AssetId = 119475824065513,
		Height = 2.67,
		Parts = {
			Hastes_Fern = { Color = "5CAA58", Group = "Hastes" },
			Flores_FlowerPink = { Color = "FF78AA", Group = "Flores" },
			Flores_FlowerYellow = { Color = "FFD650", Group = "Flores" },
			Flores_Gold = { Color = "F6C440", Group = "Flores" },
			Flores_FlowerWhite = { Color = "FFFAF0", Group = "Flores" },
			Flores_FlowerViolet = { Color = "AA78DC", Group = "Flores" },
			Flores_FlowerFlame = { Color = "E85430", Group = "Flores" },
			Folhas_FernDark = { Color = "34804A", Group = "Folhas" },
			Folhas_Fern = { Color = "5CAA58", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
		},
	},
	palmeira_v2 = {
		AssetId = 87563752753151,
		Height = 16.82,
		Parts = {
			Tronco_Trunk = { Color = "A87648", Group = "Tronco" },
			Tronco_TrunkDark = { Color = "845834", Group = "Tronco" },
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_LeafRib = { Color = "B6D882", Group = "Folhas" },
			Folhas_Leaf = { Color = "469852", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
			Cocos_Coconut = { Color = "784E2E", Group = "Cocos" },
			Cocos_CoconutDark = { Color = "563622", Group = "Cocos" },
		},
		Base = { "Tronco" },
		Top = { "Folhas", "Cocos" },
	},
	palmeira_v2_b = {
		AssetId = 80197530287424,
		Height = 20.51,
		Parts = {
			Tronco_Trunk = { Color = "A87648", Group = "Tronco" },
			Tronco_TrunkDark = { Color = "845834", Group = "Tronco" },
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_LeafRib = { Color = "B6D882", Group = "Folhas" },
			Folhas_Leaf = { Color = "469852", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
			Cocos_Coconut = { Color = "784E2E", Group = "Cocos" },
			Cocos_CoconutDark = { Color = "563622", Group = "Cocos" },
		},
		Base = { "Tronco" },
		Top = { "Folhas", "Cocos" },
	},
	palmeira_v2_c = {
		AssetId = 102622314636982,
		Height = 10.16,
		Parts = {
			Tronco_Trunk = { Color = "A87648", Group = "Tronco" },
			Tronco_TrunkDark = { Color = "845834", Group = "Tronco" },
			Folhas_LeafDark = { Color = "307846", Group = "Folhas" },
			Folhas_LeafRib = { Color = "B6D882", Group = "Folhas" },
			Folhas_Leaf = { Color = "469852", Group = "Folhas" },
			Folhas_LeafLight = { Color = "68AA58", Group = "Folhas" },
			Folhas_LeafTip = { Color = "94C662", Group = "Folhas" },
			Cocos_Coconut = { Color = "784E2E", Group = "Cocos" },
		},
		Base = { "Tronco" },
		Top = { "Folhas", "Cocos" },
	},
	rocha_a = {
		AssetId = 120661187504341,
		Height = 2.46,
		Parts = {
			Rocha_RockDark = { Color = "767C88", Group = "Rocha" },
			Rocha_Rock = { Color = "969AA2", Group = "Rocha" },
			Rocha_RockLight = { Color = "B0B2B8", Group = "Rocha" },
		},
	},
	rocha_b = {
		AssetId = 93897354862148,
		Height = 1.58,
		Parts = {
			Rocha_RuinStoneDark = { Color = "8C8676", Group = "Rocha" },
			Rocha_StoneEdge = { Color = "ACA496", Group = "Rocha" },
			Rocha_RuinStone = { Color = "B8B29E", Group = "Rocha" },
		},
	},
	rocha_c = {
		AssetId = 140499636461386,
		Height = 4.34,
		Parts = {
			Rocha_RockDark = { Color = "767C88", Group = "Rocha" },
			Rocha_Rock = { Color = "969AA2", Group = "Rocha" },
			Rocha_Moss = { Color = "6E984C", Group = "Rocha" },
			Rocha_RockLight = { Color = "B0B2B8", Group = "Rocha" },
		},
	},
	vegetacao_rasteira_a = {
		AssetId = 117344319031190,
		Height = 1.85,
		Parts = {
			Capim_Leaf = { Color = "469852", Group = "Capim" },
			Capim_LeafLight = { Color = "68AA58", Group = "Capim" },
			Capim_LeafTip = { Color = "94C662", Group = "Capim" },
		},
	},
	vegetacao_rasteira_b = {
		AssetId = 76923620809841,
		Height = 1.71,
		Parts = {
			Samambaia_FernDark = { Color = "34804A", Group = "Samambaia" },
			Samambaia_LeafRib = { Color = "B6D882", Group = "Samambaia" },
			Samambaia_Fern = { Color = "5CAA58", Group = "Samambaia" },
			Samambaia_LeafLight = { Color = "68AA58", Group = "Samambaia" },
			Samambaia_LeafTip = { Color = "94C662", Group = "Samambaia" },
		},
	},
	veio_cobre = {
		AssetId = 78147320458304,
		Height = 3.52,
		Parts = {
			Base_CopperRockDark = { Color = "5C4A46", Group = "Base" },
			Base_CopperRock = { Color = "806860", Group = "Base" },
			Top_Rocha_CopperRockDark = { Color = "5C4A46", Group = "Top_Rocha" },
			Top_Rocha_CopperRock = { Color = "806860", Group = "Top_Rocha" },
			Top_Rocha_CopperRockLight = { Color = "A68A7C", Group = "Top_Rocha" },
			Top_Rocha_Patina = { Color = "5ABC9E", Group = "Top_Rocha" },
			Top_Vetas_CopperVein = { Color = "F08A48", Group = "Top_Vetas" },
			Top_Vetas_Patina = { Color = "5ABC9E", Group = "Top_Vetas" },
		},
		Base = { "Base" },
		Top = { "Top_Rocha", "Top_Vetas" },
	},
	veio_pedra = {
		AssetId = 102193330069755,
		Height = 7.07,
		Parts = {
			Base_OreRockDark = { Color = "625E72", Group = "Base" },
			Base_OreRock = { Color = "868096", Group = "Base" },
			Top_Rocha_OreRockDark = { Color = "625E72", Group = "Top_Rocha" },
			Top_Rocha_OreRock = { Color = "868096", Group = "Top_Rocha" },
			Top_Rocha_OreRockLight = { Color = "ACA6BE", Group = "Top_Rocha" },
			Top_Cristais_CrystalBlue = { Color = "A0C4EC", Group = "Top_Cristais" },
			Top_Cristais_CrystalWhite = { Color = "E2EAF8", Group = "Top_Cristais" },
		},
		Base = { "Base" },
		Top = { "Top_Rocha", "Top_Cristais" },
	},
}

return Assets
