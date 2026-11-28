-- TesteSave: confere se um save antigo (versão 1, com 9 raridades) carrega certo na versão nova.
-- Roda sozinho ao dar Play no Studio e escreve no Output:
--   [TesteSave] OK ...       tudo certo
--   [TesteSave] FALHOU: ...  algo quebrou (o jogo continua, é só um aviso)
-- Não roda no jogo publicado e não toca no DataStore (usa só as funções puras do Salvamento).

local RunService = game:GetService("RunService")
if not RunService:IsStudio() then
	return
end

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Salvamento = require(script.Parent:WaitForChild("Salvamento"))

local T = Salvamento._teste
local falhas = {}
local function confere(ok, texto)
	if not ok then
		table.insert(falhas, texto)
	end
end

local raridadeExiste = {}
for _, r in ipairs(Config.Raridades) do
	raridadeExiste[r.id] = true
end

-- Save como era gravado antes da troca para 7 raridades
local function saveAntigo()
	return {
		versao = 1,
		dados = {
			nivel = 20,
			ouro = 5000,
			fase = 8,
			faseMax = 9,
			proximoId = 7,
			autoVenda = "incomum",
			configForja = { auto = true, ate = "epico", mesmoNivel = false },
			equipado = { arma = 4, anel = 6 },
			itens = {
				{ id = 1, slot = "arma", raridade = "comum", nivel = 3, valor = 4, joias = {} },
				{ id = 2, slot = "elmo", raridade = "incomum", nivel = 5, valor = 2, joias = {} },
				{ id = 3, slot = "botas", raridade = "raro", nivel = 6, valor = 3, joias = {} },
				{ id = 4, slot = "arma", raridade = "epico", nivel = 9, valor = 30, joias = {} },
				{ id = 5, slot = "armadura", raridade = "lendario", nivel = 12, valor = 50, joias = {} },
				{ id = 6, slot = "anel", raridade = "mitico", nivel = 15, valor = 0.2, joias = { "a", "b", "c" } },
				{ id = 7, slot = "olho", raridade = "secreto", nivel = 1, valor = 1, joias = {} },
			},
		},
	}
end

local function rodar()
	confere(T.versao == 2, `versão do save deveria ser 2, está {T.versao}`)

	-- 1) migração da versão 1 para a atual
	local registro = T.migrar(saveAntigo())
	confere(registro.versao == T.versao, `migrar não marcou a versão nova ({registro.versao})`)
	local esperado = { "comum", "raro", "raro", "ultraRaro", "lendario", "lendario", "secreto" }
	for i, item in ipairs(registro.dados.itens) do
		confere(item.raridade == esperado[i], `item {i}: esperava {esperado[i]}, veio {item.raridade}`)
		confere(raridadeExiste[item.raridade], `item {i}: raridade "{item.raridade}" não existe no Config`)
	end
	confere(registro.dados.autoVenda == "raro", `autoVenda virou {registro.dados.autoVenda}, esperava raro`)
	confere(
		table.find(Config.AutoVendaOpcoes, registro.dados.autoVenda) ~= nil,
		"autoVenda não está nas opções do Config"
	)
	confere(registro.dados.configForja.ate == "ultraRaro", `forja "até" virou {registro.dados.configForja.ate}`)

	-- o Mítico tinha 3 joias: o Lendário novo precisa caber as 3
	for _, r in ipairs(Config.Raridades) do
		if r.id == "lendario" then
			confere((r.encaixes or 0) >= 3, "Lendário tem menos de 3 encaixes: joias do antigo Mítico sobrariam")
		end
	end

	-- 2) carregar no estado do jogo
	local st = { nivel = 1, xp = 0, ouro = 0, fase = 1, faseMax = 1, proximoId = 0 }
	local problemas = T.aplicarSave(st, registro.dados)
	confere(problemas == 0, `aplicarSave achou {problemas} problema(s) num save bom`)
	local n = 0
	for _ in pairs(st.itens) do
		n += 1
	end
	confere(n == 7, `carregou {n} itens, esperava 7`)
	confere(st.equipado.arma == 4 and st.equipado.anel == 6, "perdeu os itens equipados")
	confere(st.itens[6] and #st.itens[6].joias == 3, "o antigo Mítico perdeu joias")
	confere(st.ouro == 5000 and st.nivel == 20 and st.fase == 8, "nível, ouro ou fase mudaram")

	-- 3) save já na versão nova não muda
	local novo = { versao = T.versao, dados = { itens = { { id = 1, slot = "arma", raridade = "raro", joias = {} } } } }
	novo = T.migrar(novo)
	confere(novo.dados.itens[1].raridade == "raro", "migrar mexeu num save que já era novo")

	-- 4) save velho sem itens nem opções (jogador que mal começou)
	local vazio = T.migrar({ versao = 1, dados = { nivel = 2 } })
	confere(vazio.versao == T.versao and vazio.dados.nivel == 2, "save antigo vazio quebrou na migração")
end

local ok, erro = pcall(rodar)
if not ok then
	table.insert(falhas, "erro: " .. tostring(erro))
end
if #falhas == 0 then
	print("[TesteSave] OK: save antigo (9 raridades) carrega certo na versão", T.versao)
else
	warn("[TesteSave] FALHOU:\n  " .. table.concat(falhas, "\n  "))
end
