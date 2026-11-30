--!strict
-- Salvamento dos jogadores (DataStore).
-- Cuidados: tenta de novo quando o Roblox falha, trava o save para não ser
-- usado por dois servidores ao mesmo tempo, salva a cada minuto e ao fechar.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local RunService = game:GetService("RunService")

local Config = require(game:GetService("ReplicatedStorage").Shared.Config)

local VERSAO = 1
local NOME_STORE = "Mistureba_v1"
local TRAVA_VALIDA_SEGUNDOS = 180 -- trava de outro servidor mais velha que isso é considerada abandonada
local AUTOSAVE_SEGUNDOS = 60
local MAX_RECIBOS = 60

export type Perfil = {
	versao: number,
	moedas: number,
	criaturas: { [string]: string }, -- vaga ("1", "2"...) -> id da criatura
	guardadas: { string }, -- Misturebas esperando vaga livre (ex.: compradas com a base cheia)
	melhorias: number, -- quantas melhorias de vaga comprou com moedas
	recibos: { string }, -- últimas compras com Robux já entregues (evita entregar duas vezes)
	estatisticas: { roubos: number, fusoes: number, ovos: number },
	descobertas: { [string]: boolean }, -- Misturedex: quais já teve
	renascimentos: number,
	ultimaSaida: number, -- os.time() da última vez salvo (para ganhos offline)
	diaPremio: number, -- último dia (os.time()//86400) em que pegou o prêmio diário
	sequencia: number, -- dias seguidos pegando o prêmio
	missoes: Missoes,
	upgrades: { [string]: number }, -- melhorias compradas com moedas (id -> nível)
	rastros: { [string]: boolean }, -- rastros comprados
	rastro: string?, -- rastro equipado
	mutacoes: { [string]: boolean }, -- mutações que o jogador já tirou (coleção)
	pocoes: number, -- ovos que ainda vão chocar com a Poção de Mutação
	ajustes: { ocultar: { [string]: boolean }, som: boolean, leve: boolean, musica: boolean? }, -- tela de Configurações
	diaGrupo: number, -- último dia em que pegou o ovo do grupo
	pacoteInicial: boolean, -- já comprou o Pacote Inicial (só uma vez por conta)
	passesGanhos: { [string]: boolean }, -- passes que ganhou de presente de outro jogador
	codigos: { [string]: boolean }, -- códigos de presente já usados
	garantia: { [string]: number }, -- ovos da loja seguidos sem a raridade garantida
	brilhantes: { [string]: boolean }, -- Coleção Brilhante: Misturebas com mutação já achadas
	procurada: number, -- última hora em que pegou o prêmio da Procurada
	trancadas: { [string]: string }, -- vaga -> id da Mistureba trancada (não vai para fusão/venda/troca)
	fusao: { auto: boolean, ate: string, mutacoes: boolean }, -- fusão automática (mutacoes = funde as com mutação também)
	temas: { [string]: boolean }, -- temas da base comprados
	tema: string?, -- tema da base em uso
	trava: { servidor: string, hora: number }?,
}

-- Missões do dia: índices em Config.Missoes.lista, progresso e se já pegou o prêmio.
export type Missoes = { dia: number, ids: { number }, progresso: { number }, pegas: { boolean }, final: boolean }

local Dados = {}

local store: DataStore? = nil
local ok, erro = pcall(function()
	store = DataStoreService:GetDataStore(NOME_STORE)
end)
if not ok then
	warn("[Dados] DataStore indisponível (no Studio, ligue 'Enable Studio Access to API Services'):", erro)
end

-- Presentes de passe esperando o amigo entrar (chave = UserId de quem ganhou)
local storePresentes: DataStore? = nil
pcall(function()
	storePresentes = DataStoreService:GetDataStore("Mistureba_presentes")
end)

local perfis: { [Player]: Perfil } = {}
local carregando: { [Player]: boolean } = {}
local servidorId = if RunService:IsStudio() then "studio-" .. tostring(math.random(1, 1e9)) else game.JobId

local function perfilNovo(): Perfil
	return {
		versao = VERSAO,
		moedas = 300, -- dá para comprar o primeiro ovo logo de cara
		criaturas = { ["1"] = "chaleiruga" }, -- todo mundo começa com uma Mistureba
		guardadas = {},
		melhorias = 0,
		recibos = {},
		estatisticas = { roubos = 0, fusoes = 0, ovos = 0 },
		descobertas = { chaleiruga = true },
		renascimentos = 0,
		ultimaSaida = 0,
		diaPremio = 0,
		sequencia = 0,
		missoes = { dia = 0, ids = {}, progresso = {}, pegas = {}, final = false },
		upgrades = {},
		rastros = {},
		rastro = nil,
		pocoes = 0,
		mutacoes = {},
		ajustes = { ocultar = {}, som = true, leve = false, musica = true },
		pacoteInicial = false,
		diaGrupo = 0,
		passesGanhos = {},
		codigos = {},
		garantia = {},
		brilhantes = {},
		procurada = 0,
		trancadas = {},
		fusao = { auto = false, ate = Config.AutoFusao.ate, mutacoes = false },
		temas = {},
		tema = nil,
		trava = nil,
	}
end

-- Garante que um save antigo ou estranho tenha todos os campos.
local function corrigir(dado: any): Perfil
	local p = perfilNovo()
	if type(dado) ~= "table" then
		return p
	end
	if type(dado.moedas) == "number" and dado.moedas >= 0 and dado.moedas == dado.moedas then
		p.moedas = math.floor(dado.moedas)
	end
	if type(dado.criaturas) == "table" then
		p.criaturas = {}
		for vaga, id in dado.criaturas do
			if type(vaga) == "string" and type(id) == "string" and Config.PorId[id] then
				p.criaturas[vaga] = id
			end
		end
	end
	if type(dado.guardadas) == "table" then
		for _, id in dado.guardadas do
			if type(id) == "string" and Config.PorId[id] then
				table.insert(p.guardadas, id)
			end
		end
	end
	if type(dado.melhorias) == "number" then
		p.melhorias = math.clamp(math.floor(dado.melhorias), 0, #Config.Base.melhorias)
	end
	if type(dado.recibos) == "table" then
		for _, r in dado.recibos do
			if type(r) == "string" then
				table.insert(p.recibos, r)
			end
		end
	end
	if type(dado.estatisticas) == "table" then
		for chave, valor in dado.estatisticas do
			if type(valor) == "number" and (p.estatisticas :: any)[chave] ~= nil then
				(p.estatisticas :: any)[chave] = valor
			end
		end
	end
	if type(dado.descobertas) == "table" then
		for id, sim in dado.descobertas do
			if type(id) == "string" and sim == true and Config.PorId[id] then
				p.descobertas[id] = true
			end
		end
	end
	for _, campo in { "renascimentos", "ultimaSaida", "diaPremio", "sequencia", "diaGrupo" } do
		local v = dado[campo]
		if type(v) == "number" and v == v and v >= 0 then
			(p :: any)[campo] = math.floor(v)
		end
	end
	local m = dado.missoes
	if type(m) == "table" and type(m.dia) == "number" and type(m.ids) == "table" then
		local n = #Config.Missoes.lista
		local valido = #m.ids == Config.Missoes.porDia
		for i, idx in m.ids do
			if type(idx) ~= "number" or idx < 1 or idx > n then
				valido = false
			end
			if type(m.progresso) ~= "table" or type(m.progresso[i]) ~= "number" then
				valido = false
			end
		end
		if valido then
			p.missoes = {
				dia = m.dia,
				ids = table.clone(m.ids),
				progresso = table.clone(m.progresso),
				pegas = {},
				final = m.final == true,
			}
			for i = 1, #m.ids do
				p.missoes.pegas[i] = type(m.pegas) == "table" and m.pegas[i] == true
			end
		end
	end
	if type(dado.upgrades) == "table" then
		for _, u in Config.Upgrades do
			local v = dado.upgrades[u.id]
			if type(v) == "number" and v == v then
				p.upgrades[u.id] = math.clamp(math.floor(v), 0, u.max)
			end
		end
	end
	if type(dado.rastros) == "table" then
		for _, r in Config.Rastros do
			if dado.rastros[r.id] == true then
				p.rastros[r.id] = true
			end
		end
	end
	if type(dado.rastro) == "string" and p.rastros[dado.rastro] then
		p.rastro = dado.rastro
	end
	if type(dado.pocoes) == "number" and dado.pocoes == dado.pocoes then
		p.pocoes = math.clamp(math.floor(dado.pocoes), 0, 1000)
	end
	if type(dado.mutacoes) == "table" then
		for _, mut in Config.Mutacoes do
			if dado.mutacoes[mut.id] == true then
				p.mutacoes[mut.id] = true
			end
		end
	end
	if type(dado.ajustes) == "table" then
		local a = dado.ajustes
		if type(a.ocultar) == "table" then
			for chave, valor in a.ocultar do
				if type(chave) == "string" and #chave <= 20 and valor == true then
					p.ajustes.ocultar[chave] = true
				end
			end
		end
		p.ajustes.som = a.som ~= false
		p.ajustes.leve = a.leve == true
		p.ajustes.musica = a.musica ~= false
	end
	p.pacoteInicial = dado.pacoteInicial == true
	if type(dado.passesGanhos) == "table" then
		for chavePasse in Config.Gamepasses do
			if dado.passesGanhos[chavePasse] == true then
				p.passesGanhos[chavePasse] = true
			end
		end
	end
	if type(dado.codigos) == "table" then
		for codigo, sim in dado.codigos do
			if type(codigo) == "string" and #codigo <= 20 and sim == true then
				p.codigos[codigo] = true
			end
		end
	end
	if type(dado.garantia) == "table" then
		for ovo in Config.Garantia do
			local n = dado.garantia[ovo]
			if type(n) == "number" and n >= 0 and n == n then
				p.garantia[ovo] = math.floor(n)
			end
		end
	end
	if type(dado.brilhantes) == "table" then
		for id, sim in dado.brilhantes do
			if type(id) == "string" and sim == true and Config.PorId[id] and Config.PorId[id].mutacao then
				p.brilhantes[id] = true
			end
		end
	end
	if type(dado.procurada) == "number" and dado.procurada == dado.procurada then
		p.procurada = math.floor(dado.procurada)
	end
	if type(dado.trancadas) == "table" then
		for vaga, id in dado.trancadas do
			if type(vaga) == "string" and type(id) == "string" and p.criaturas[vaga] == id then
				p.trancadas[vaga] = id
			end
		end
	end
	if type(dado.fusao) == "table" then
		p.fusao.auto = dado.fusao.auto == true
		p.fusao.mutacoes = dado.fusao.mutacoes == true
		if table.find(Config.AutoFusao.opcoesAte, dado.fusao.ate) then
			p.fusao.ate = dado.fusao.ate
		end
	end
	if type(dado.temas) == "table" then
		for _, t in Config.TemasBase do
			if dado.temas[t.id] == true then
				p.temas[t.id] = true
			end
		end
	end
	if type(dado.tema) == "string" and p.temas[dado.tema] then
		p.tema = dado.tema
	end
	p.trava = dado.trava
	return p
end

local function tentar<T>(nome: string, funcao: () -> T): (boolean, T?)
	for tentativa = 1, 5 do
		local sucesso, resultado = pcall(funcao)
		if sucesso then
			return true, resultado
		end
		warn(string.format("[Dados] %s falhou (tentativa %d): %s", nome, tentativa, tostring(resultado)))
		task.wait(2 ^ tentativa)
	end
	return false, nil
end

local function chave(jogador: Player): string
	return "jogador_" .. jogador.UserId
end

-- Carrega o perfil e trava ele para este servidor.
function Dados.carregar(jogador: Player): Perfil?
	if perfis[jogador] then
		return perfis[jogador]
	end
	if carregando[jogador] then
		repeat
			task.wait(0.2)
		until not carregando[jogador]
		return perfis[jogador]
	end
	carregando[jogador] = true

	local perfil: Perfil? = nil
	if not store then
		perfil = perfilNovo()
	else
		for vez = 1, 6 do
			local travadoPorOutro = false
			local forcar = vez == 6 -- depois de ~30 s esperando, assume que o outro servidor caiu
			local sucesso, resultado = tentar("carregar", function()
				return (store :: DataStore):UpdateAsync(chave(jogador), function(antigo)
					local p = corrigir(antigo)
					local trava = p.trava
					local recente = trava and os.time() - trava.hora < TRAVA_VALIDA_SEGUNDOS
					if trava and trava.servidor ~= servidorId and recente and not forcar then
						travadoPorOutro = true
						return nil -- não mexe no save
					end
					p.trava = { servidor = servidorId, hora = os.time() }
					return p
				end)
			end)
			if not sucesso then
				break
			end
			if not travadoPorOutro then
				perfil = corrigir(resultado)
				break
			end
			-- o outro servidor provavelmente está salvando a saída; espera um pouco
			task.wait(6)
		end
	end

	carregando[jogador] = nil
	if perfil and jogador.Parent == Players then
		perfis[jogador] = perfil
		return perfil
	end
	return nil
end

function Dados.obter(jogador: Player): Perfil?
	return perfis[jogador]
end

-- Salva o perfil. soltar = true libera a trava (jogador saiu).
function Dados.salvar(jogador: Player, soltar: boolean?): boolean
	local perfil = perfis[jogador]
	if not perfil or not store then
		return perfil ~= nil
	end
	local sucesso = tentar("salvar", function()
		return (store :: DataStore):UpdateAsync(chave(jogador), function(antigo)
			local atual = corrigir(antigo)
			if atual.trava and atual.trava.servidor ~= servidorId then
				return nil -- outro servidor pegou o save; não sobrescreve
			end
			local copia = table.clone(perfil)
			copia.ultimaSaida = os.time()
			copia.trava = if soltar then nil else { servidor = servidorId, hora = os.time() }
			return copia
		end)
	end)
	return sucesso
end

function Dados.registrarRecibo(perfil: Perfil, idCompra: string): boolean
	if table.find(perfil.recibos, idCompra) then
		return false
	end
	table.insert(perfil.recibos, idCompra)
	while #perfil.recibos > MAX_RECIBOS do
		table.remove(perfil.recibos, 1)
	end
	return true
end

function Dados.jaRecebido(perfil: Perfil, idCompra: string): boolean
	return table.find(perfil.recibos, idCompra) ~= nil
end

-- Guarda um passe de presente para o jogador userId. Devolve true quando ficou salvo.
function Dados.guardarPresente(userId: number, passe: string, deQuem: string): boolean
	if not storePresentes then
		return false
	end
	local salvou = tentar("guardarPresente", function()
		return (storePresentes :: DataStore):UpdateAsync("p_" .. userId, function(antigo)
			local lista = if type(antigo) == "table" then antigo else {}
			table.insert(lista, { passe = passe, de = string.sub(deQuem, 1, 40) })
			while #lista > 20 do
				table.remove(lista, 1)
			end
			return lista
		end)
	end)
	return salvou
end

-- Tira os presentes guardados para este jogador e põe no perfil.
-- Devolve a lista do que chegou ({ passe, de }).
function Dados.receberPresentes(jogador: Player): { { passe: string, de: string } }
	local perfil = perfis[jogador]
	local chegou = {}
	if not perfil or not storePresentes then
		return chegou
	end
	tentar("receberPresentes", function()
		return (storePresentes :: DataStore):UpdateAsync("p_" .. jogador.UserId, function(antigo)
			chegou = {}
			if type(antigo) ~= "table" then
				return nil
			end
			for _, item in antigo do
				if type(item) == "table" and type(item.passe) == "string" and Config.Gamepasses[item.passe] then
					table.insert(chegou, { passe = item.passe, de = tostring(item.de or "um amigo") })
				end
			end
			return {}
		end)
	end)
	for _, item in chegou do
		perfil.passesGanhos[item.passe] = true
	end
	return chegou
end

function Dados.sair(jogador: Player)
	-- espera o carregamento terminar antes de salvar a saída
	while carregando[jogador] do
		task.wait(0.2)
	end
	if perfis[jogador] then
		Dados.salvar(jogador, true)
		perfis[jogador] = nil
	end
end

task.spawn(function()
	while true do
		task.wait(AUTOSAVE_SEGUNDOS)
		for jogador in perfis do
			task.spawn(Dados.salvar, jogador, false)
		end
	end
end)

game:BindToClose(function()
	local pendentes = 0
	for jogador in perfis do
		pendentes += 1
		task.spawn(function()
			Dados.salvar(jogador, true)
			pendentes -= 1
		end)
	end
	local inicio = os.clock()
	while pendentes > 0 and os.clock() - inicio < 25 do
		task.wait(0.2)
	end
end)

return Dados
