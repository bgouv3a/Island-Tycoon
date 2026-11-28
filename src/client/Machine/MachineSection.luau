--!strict
--[[
	Tipos compartilhados do painel de máquina: o anfitrião (MachineController) oferece mensagem de
	status e tremida; cada parte (Supply, Upgrade) é uma seção que o painel mostra, atualiza e esconde.
]]

export type Host = {
	SetStatus: (text: string, color: Color3?) -> (),
	Shake: () -> (),
}

export type Section = {
	Show: (model: Model, siteId: string, part: BasePart) -> (),
	Hide: () -> (),
	Refresh: () -> (),
	SetVisible: (visible: boolean) -> (),
}

return {}
