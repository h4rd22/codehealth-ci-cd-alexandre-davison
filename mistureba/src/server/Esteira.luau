--!strict
-- Esteira: Misturebas desfilam por uma passarela no meio do mapa.
-- Cada uma mostra nome, raridade e preço. Quem apertar primeiro compra com moedas
-- e ela vai para a base. O servidor confere tudo (preço, moedas, se ainda existe).

local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Config = require(ReplicatedStorage.Shared.Config)
local Util = require(ReplicatedStorage.Shared.Util)
local Criaturas = require(script.Parent.Criaturas)
local Mapa = require(script.Parent.Mapa)

local Esteira = {}

type Opcoes = {
	sortear: (raridade: string) -> string, -- id com mutação ("tubarone*dourada")
	comprar: (jogador: Player, id: string, preco: number) -> boolean,
	anunciar: (texto: string, cor: Color3, tipo: string?) -> (),
}

-- subir: quanto o pivô fica acima dos pés (calculado uma vez só, não a cada quadro)
type Item = { modelo: Model, raiz: BasePart?, subir: number, x: number, id: string, preco: number, vendido: boolean }

local COMPRIMENTO = Mapa.RAIO_CAMPO * 2 + 8
local ALTURA = 0.35
local rng = Random.new()

local function precoDe(id: string): number
	local base = Config.PorId[Util.idBase(id)]
	local mut = string.match(id, "%*(.+)$")
	local mult = if mut and Config.MutacaoPorId[mut] then Config.MutacaoPorId[mut].multiplicador else 1
	return math.max(Config.Esteira.precoMinimo, math.floor(base.renda * mult * Config.Esteira.segundosPreco))
end

local function construirPassarela(): Folder
	local pasta = Instance.new("Folder")
	pasta.Name = "Esteira"
	pasta.Parent = workspace
	local tapete = Instance.new("Part")
	tapete.Name = "Tapete"
	tapete.Anchored = true
	tapete.CanCollide = true
	tapete.Size = Vector3.new(COMPRIMENTO, 0.3, 7)
	tapete.CFrame = CFrame.new(0, 0.15, 0)
	tapete.Color = Color3.fromRGB(200, 60, 90)
	tapete.Material = Enum.Material.Fabric
	tapete.TopSurface = Enum.SurfaceType.Smooth
	tapete.Parent = pasta
	-- faixas douradas nas bordas
	for _, z in { -3.7, 3.7 } do
		local faixa = Instance.new("Part")
		faixa.Anchored = true
		faixa.CanCollide = false
		faixa.Size = Vector3.new(COMPRIMENTO, 0.5, 0.4)
		faixa.CFrame = CFrame.new(0, 0.25, z)
		faixa.Color = Color3.fromRGB(255, 205, 60)
		faixa.Material = Enum.Material.Neon
		faixa.Parent = pasta
	end
	-- placa grande no começo
	local placa = Instance.new("Part")
	placa.Anchored = true
	placa.CanCollide = false
	placa.Transparency = 1
	placa.Size = Vector3.new(1, 1, 1)
	placa.CFrame = CFrame.new(-COMPRIMENTO / 2, 9, 0)
	placa.Parent = pasta
	local quadro = Instance.new("BillboardGui")
	quadro.Size = UDim2.fromOffset(260, 60)
	quadro.AlwaysOnTop = false
	quadro.MaxDistance = 160
	quadro.Parent = placa
	local t = Instance.new("TextLabel")
	t.Size = UDim2.fromScale(1, 1)
	t.BackgroundTransparency = 1
	t.Font = Enum.Font.FredokaOne
	t.TextScaled = true
	t.Text = "DESFILE DAS MISTUREBAS"
	t.TextColor3 = Color3.fromRGB(255, 220, 90)
	t.TextStrokeTransparency = 0
	t.Parent = quadro
	return pasta
end

local function etiqueta(modelo: Model, id: string, preco: number)
	local raiz = modelo.PrimaryPart
	if not raiz then
		return
	end
	local def = Config.PorId[Util.idBase(id)]
	local info = Config.Raridades[def.raridade]
	local mut = string.match(id, "%*(.+)$")
	local mutDef = mut and Config.MutacaoPorId[mut]
	local _, tamanho = modelo:GetBoundingBox()
	local quadro = Instance.new("BillboardGui")
	quadro.Name = "Etiqueta"
	quadro.Size = UDim2.fromOffset(200, 78)
	quadro.StudsOffsetWorldSpace = Vector3.new(0, tamanho.Y / 2 + 2.2, 0)
	quadro.MaxDistance = 70
	quadro.Parent = raiz
	local lista = Instance.new("UIListLayout")
	lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lista.Parent = quadro
	local function linha(texto: string, cor: Color3, altura: number)
		local l = Instance.new("TextLabel")
		l.Size = UDim2.new(1, 0, 0, altura)
		l.BackgroundTransparency = 1
		l.Font = Enum.Font.FredokaOne
		l.TextScaled = true
		l.Text = texto
		l.TextColor3 = cor
		l.TextStrokeTransparency = 0
		l.Parent = quadro
	end
	if mutDef then
		linha(string.upper(mutDef.nome), mutDef.cor, 18)
	end
	linha(def.nome, Color3.new(1, 1, 1), 22)
	linha(info.nome, info.cor, 18)
	linha(Util.numero(preco) .. " moedas", Color3.fromRGB(255, 220, 80), 20)
end

function Esteira.iniciar(opcoes: Opcoes)
	construirPassarela()
	local pastaItens = Instance.new("Folder")
	pastaItens.Name = "Desfile"
	pastaItens.Parent = workspace
	local itens: { Item } = {}
	local limiteAnuncio = table.find(Config.OrdemRaridades, Config.Esteira.anunciarAPartirDe) or 4

	local function novo()
		local raridade = Util.sortearPeso(Config.Esteira.pesos, rng)
		local id = opcoes.sortear(raridade)
		local preco = precoDe(id)
		local modelo = Criaturas.modelo(id)
		modelo.Parent = pastaItens
		modelo:PivotTo(CFrame.new())
		local caixaCf, caixaTam = modelo:GetBoundingBox()
		local item: Item = {
			modelo = modelo,
			raiz = modelo.PrimaryPart,
			subir = -(caixaCf.Position.Y - caixaTam.Y / 2),
			x = -COMPRIMENTO / 2,
			id = id,
			preco = preco,
			vendido = false,
		}
		etiqueta(modelo, id, preco)
		local raiz = modelo.PrimaryPart
		if raiz then
			local prompt = Instance.new("ProximityPrompt")
			prompt.Name = "Comprar"
			prompt.ActionText = "Comprar"
			prompt.ObjectText = Util.numero(preco) .. " moedas"
			prompt.HoldDuration = 0.3
			prompt.MaxActivationDistance = 11
			prompt.RequiresLineOfSight = false
			prompt.KeyboardKeyCode = Enum.KeyCode.E
			prompt.Parent = raiz
			prompt.Triggered:Connect(function(jogador)
				if item.vendido then
					return
				end
				if opcoes.comprar(jogador, item.id, item.preco) then
					item.vendido = true
					modelo:Destroy()
				end
			end)
		end
		table.insert(itens, item)
		if (table.find(Config.OrdemRaridades, raridade) or 1) >= limiteAnuncio then
			local info = Config.Raridades[raridade]
			opcoes.anunciar(
				"Uma Mistureba " .. string.upper(info.nome) .. " está no DESFILE! Corre comprar!",
				info.cor,
				raridade
			)
		end
	end

	local proxima = 0
	RunService.Heartbeat:Connect(function(dt)
		proxima -= dt
		if proxima <= 0 then
			proxima = Config.Esteira.intervalo
			novo()
		end
		for i = #itens, 1, -1 do
			local item = itens[i]
			item.x += Config.Esteira.velocidade * dt
			if item.vendido or item.x > COMPRIMENTO / 2 then
				if item.modelo.Parent then
					item.modelo:Destroy()
				end
				table.remove(itens, i)
			else
				-- LEVE: só a peça-raiz se move (as outras estão soldadas nela), então o
				-- servidor manda 1 posição por Mistureba em vez de dezenas de peças
				local pulo = math.abs(math.sin(item.x * 1.3)) * 0.4
				local cf = CFrame.new(item.x, ALTURA + pulo + item.subir, 0) * CFrame.Angles(0, -math.pi / 2, 0)
				local raiz = item.raiz
				if raiz and raiz.Anchored then
					raiz.CFrame = cf * raiz.PivotOffset:Inverse()
				else
					item.modelo:PivotTo(cf)
				end
			end
		end
	end)
end

return Esteira
