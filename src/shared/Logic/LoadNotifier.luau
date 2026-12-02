--!strict
--[[
	Avisos de "perfil carregado" sem corrida de inicialização. Lógica pura (testável sem o Roblox).

	- Notify(chave): avisa todos os inscritos e lembra que a chave está carregada.
	- Subscribe(callback): inscreve e avisa na hora as chaves JÁ carregadas. Assim um serviço que
	  inicia depois da carga (ex.: a inicialização anterior esperou por assets) não perde ninguém.
	- Forget(chave): a chave saiu; inscritos futuros não são avisados dela.
	Cada chave é avisada uma única vez por inscrito.

	O despacho é injetado (o DataService usa task.spawn; os testes chamam direto).
]]

local LoadNotifier = {}

export type Callback<K> = (key: K) -> ()
export type Dispatch<K> = (callback: Callback<K>, key: K) -> ()
export type Notifier<K> = {
	Callbacks: { Callback<K> },
	Loaded: { [K]: boolean },
	Dispatch: Dispatch<K>,
}

function LoadNotifier.new<K>(dispatch: Dispatch<K>): Notifier<K>
	return { Callbacks = {}, Loaded = {}, Dispatch = dispatch }
end

function LoadNotifier.Subscribe<K>(notifier: Notifier<K>, callback: Callback<K>)
	table.insert(notifier.Callbacks, callback)
	for key in notifier.Loaded do
		notifier.Dispatch(callback, key)
	end
end

function LoadNotifier.Notify<K>(notifier: Notifier<K>, key: K)
	if notifier.Loaded[key] then
		return
	end
	notifier.Loaded[key] = true
	for _, callback in notifier.Callbacks do
		notifier.Dispatch(callback, key)
	end
end

function LoadNotifier.Forget<K>(notifier: Notifier<K>, key: K)
	notifier.Loaded[key] = nil
end

return LoadNotifier
