--!strict
-- selene: allow(undefined_variable)
return function()
	local ReplicatedStorage = game:GetService("ReplicatedStorage")
	local LoadNotifier = require(ReplicatedStorage.Shared.Logic.LoadNotifier)

	local function direct(callback: (string) -> (), key: string)
		callback(key)
	end

	describe("LoadNotifier (regressão da corrida de inicialização dos serviços)", function()
		it("serviço inscrito ANTES da carga é avisado", function()
			local notifier = LoadNotifier.new(direct)
			local seen = {}
			LoadNotifier.Subscribe(notifier, function(key)
				table.insert(seen, key)
			end)
			LoadNotifier.Notify(notifier, "jogador")
			expect(#seen).to.equal(1)
		end)

		it("serviço inscrito DEPOIS da carga também é avisado (caso que deixava a ilha sem construções)", function()
			local notifier = LoadNotifier.new(direct)
			LoadNotifier.Notify(notifier, "jogador")
			local seen = {}
			LoadNotifier.Subscribe(notifier, function(key)
				table.insert(seen, key)
			end)
			expect(#seen).to.equal(1)
			expect(seen[1]).to.equal("jogador")
		end)

		it("cada inscrito recebe cada chave uma única vez", function()
			local notifier = LoadNotifier.new(direct)
			local count = 0
			LoadNotifier.Subscribe(notifier, function()
				count += 1
			end)
			LoadNotifier.Notify(notifier, "jogador")
			LoadNotifier.Notify(notifier, "jogador")
			expect(count).to.equal(1)
		end)

		it("quem saiu não é avisado a inscritos futuros", function()
			local notifier = LoadNotifier.new(direct)
			LoadNotifier.Notify(notifier, "jogador")
			LoadNotifier.Forget(notifier, "jogador")
			local count = 0
			LoadNotifier.Subscribe(notifier, function()
				count += 1
			end)
			expect(count).to.equal(0)
		end)
	end)
end
