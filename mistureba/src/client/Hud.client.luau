--!strict
-- Tela do jogador: moedas, botões, painéis (Ovos, Fusão, Base, Loja),
-- avisos, anúncios e o cartão de "Você ganhou!".

local MarketplaceService = game:GetService("MarketplaceService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")
local UserInputService = game:GetService("UserInputService")

local Config = require(ReplicatedStorage:WaitForChild("Shared"):WaitForChild("Config"))
local Util = require(ReplicatedStorage.Shared:WaitForChild("Util"))
local Remotes = ReplicatedStorage:WaitForChild("Remotes")

local jogador = Players.LocalPlayer
local camera = workspace.CurrentCamera

local function ev(nome: string): RemoteEvent
	return Remotes:WaitForChild(nome) :: RemoteEvent
end

------------------------------------------------------------------------
-- Estilo
------------------------------------------------------------------------
local FONTE = Enum.Font.FredokaOne
local COR_FUNDO = Color3.fromRGB(35, 30, 60)
local COR_CARTAO = Color3.fromRGB(55, 48, 90)
local COR_VERDE = Color3.fromRGB(80, 210, 110)
local COR_AMARELO = Color3.fromRGB(255, 205, 60)
local COR_VERMELHO = Color3.fromRGB(235, 80, 80)
local COR_AZUL = Color3.fromRGB(80, 160, 255)
local COR_ROXO = Color3.fromRGB(170, 100, 255)

local function cantos(obj: GuiObject, raio: number?)
	local c = Instance.new("UICorner")
	c.CornerRadius = UDim.new(0, raio or 12)
	c.Parent = obj
end

local function borda(obj: GuiObject, cor: Color3?, grossura: number?)
	local b = Instance.new("UIStroke")
	b.Color = cor or Color3.new(0, 0, 0)
	b.Thickness = grossura or 3
	b.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	b.Parent = obj
end

local function rotulo(pai: Instance, props: { [string]: any }): TextLabel
	local t = Instance.new("TextLabel")
	t.BackgroundTransparency = 1
	t.Font = FONTE
	t.TextColor3 = Color3.new(1, 1, 1)
	t.TextScaled = true
	t.TextStrokeTransparency = 0.4
	for k, v in props do
		(t :: any)[k] = v
	end
	t.Parent = pai
	return t
end

local function botao(pai: Instance, texto: string, cor: Color3, props: { [string]: any }?): TextButton
	local b = Instance.new("TextButton")
	b.Font = FONTE
	b.Text = texto
	b.TextScaled = true
	b.TextColor3 = Color3.new(1, 1, 1)
	b.TextStrokeTransparency = 0.3
	b.BackgroundColor3 = cor
	b.AutoButtonColor = true
	cantos(b)
	borda(b, cor:Lerp(Color3.new(0, 0, 0), 0.5), 3)
	local pad = Instance.new("UIPadding")
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.PaddingLeft = UDim.new(0, 6)
	pad.PaddingRight = UDim.new(0, 6)
	pad.Parent = b
	for k, v in props or {} do
		(b :: any)[k] = v
	end
	-- brilho de "bala": claro em cima, um pouco mais escuro embaixo (funciona com qualquer cor)
	local brilho = Instance.new("UIGradient")
	brilho.Color = ColorSequence.new({
		ColorSequenceKeypoint.new(0, Color3.new(1, 1, 1)),
		ColorSequenceKeypoint.new(0.5, Color3.fromRGB(235, 235, 235)),
		ColorSequenceKeypoint.new(1, Color3.fromRGB(175, 175, 175)),
	})
	brilho.Rotation = 90
	brilho.Parent = b
	local escala = Instance.new("UIScale")
	escala.Parent = b
	-- cresce um pouco com o mouse em cima e dá um pulinho ao clicar
	b.MouseEnter:Connect(function()
		TweenService:Create(escala, TweenInfo.new(0.12), { Scale = 1.05 }):Play()
	end)
	b.MouseLeave:Connect(function()
		TweenService:Create(escala, TweenInfo.new(0.12), { Scale = 1 }):Play()
	end)
	b.MouseButton1Down:Connect(function()
		escala.Scale = 0.9
		TweenService:Create(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end)
	b.Parent = pai
	return b
end

-- Ícones desenhados (folha arte/hud_icones.png, grade 4x4 de 256 px)
local ICONES: { [string]: number } = {
	ovos = 0,
	fusao = 1,
	base = 2,
	loja = 3,
	dex = 4,
	missoes = 5,
	trocar = 6,
	melhorar = 7,
	roleta = 8,
	moeda = 9,
	bolha = 10,
	cadeado = 11,
	soltar = 12,
	ajustes = 13,
	presente = 14,
	coroa = 15,
}
local TEM_ICONES = type(Config.HudIcones) == "number" and Config.HudIcones > 0

local function icone(pai: Instance, nome: string, props: { [string]: any }?): ImageLabel?
	local n = ICONES[nome]
	if not TEM_ICONES or n == nil then
		return nil
	end
	local img = Instance.new("ImageLabel")
	img.Name = "Icone"
	img.BackgroundTransparency = 1
	img.Image = "rbxassetid://" .. tostring(Config.HudIcones)
	img.ImageRectSize = Vector2.new(256, 256)
	img.ImageRectOffset = Vector2.new((n % 4) * 256, (n // 4) * 256)
	img.ScaleType = Enum.ScaleType.Fit
	for k, v in props or {} do
		(img :: any)[k] = v
	end
	img.Parent = pai
	return img
end

-- coloca um ícone grande à esquerda do texto de um botão (emoji se a folha não estiver ligada)
local function iconeNoBotao(b: TextButton, nome: string, emoji: string?, tamanho: number?)
	local t = tamanho or 40
	local pad = b:FindFirstChildOfClass("UIPadding")
	if pad then
		pad.PaddingLeft = UDim.new(0, t + 8)
	end
	local props = {
		AnchorPoint = Vector2.new(0, 0.5),
		Position = UDim2.new(0, -(t + 4), 0.5, 0),
		Size = UDim2.fromOffset(t, t),
		ZIndex = b.ZIndex + 1,
	}
	if icone(b, nome, props) then
		return
	end
	if emoji then
		local figura = Instance.new("TextLabel")
		figura.BackgroundTransparency = 1
		for k, v in props do
			(figura :: any)[k] = v
		end
		figura.TextScaled = true
		figura.Text = emoji
		figura.Parent = b
	elseif pad then
		pad.PaddingLeft = UDim.new(0, 6)
	end
end

------------------------------------------------------------------------
-- Tela base
------------------------------------------------------------------------
local tela = Instance.new("ScreenGui")
tela.Name = "Mistureba"
tela.ResetOnSpawn = false
tela.IgnoreGuiInset = false
tela.ZIndexBehavior = Enum.ZIndexBehavior.Sibling
tela.Parent = jogador:WaitForChild("PlayerGui")

-- tudo fica menor em celular
local escalaTela = Instance.new("UIScale")
escalaTela.Parent = tela
local function ajustarEscala()
	local menor = math.min(camera.ViewportSize.X, camera.ViewportSize.Y)
	escalaTela.Scale = math.clamp(menor / 800, 0.55, 1.2)
end
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarEscala)
ajustarEscala()

-- Moedas no topo: moeda que gira, número que sobe contando, renda por segundo e multiplicador
local barraMoedas = Instance.new("Frame")
barraMoedas.AnchorPoint = Vector2.new(0.5, 0)
barraMoedas.Position = UDim2.new(0.5, 0, 0, 8)
barraMoedas.Size = UDim2.fromOffset(340, 76)
barraMoedas.BackgroundColor3 = Color3.new(1, 1, 1)
barraMoedas.BackgroundTransparency = 0.08
cantos(barraMoedas, 20)
borda(barraMoedas, COR_AMARELO, 3)
barraMoedas.Parent = tela
local fundoMoedas = Instance.new("UIGradient")
fundoMoedas.Color = ColorSequence.new(Color3.fromRGB(70, 50, 120), Color3.fromRGB(30, 26, 55))
fundoMoedas.Rotation = 90
fundoMoedas.Parent = barraMoedas

local moeda = Instance.new("Frame")
moeda.AnchorPoint = Vector2.new(0.5, 0.5)
moeda.Position = UDim2.fromOffset(40, 38)
moeda.Size = UDim2.fromOffset(54, 54)
moeda.BackgroundColor3 = Color3.new(1, 1, 1)
cantos(moeda, 27)
borda(moeda, Color3.fromRGB(190, 110, 10), 3)
moeda.Parent = barraMoedas
local corMoeda = Instance.new("UIGradient")
corMoeda.Color = ColorSequence.new(Color3.fromRGB(255, 240, 120), Color3.fromRGB(255, 160, 30))
corMoeda.Rotation = 45
corMoeda.Parent = moeda
local letraMoeda = rotulo(moeda, {
	Size = UDim2.fromScale(0.7, 0.7),
	Position = UDim2.fromScale(0.15, 0.15),
	Text = "M",
	TextColor3 = Color3.fromRGB(170, 95, 0),
	TextStrokeTransparency = 1,
})
-- com a folha de ícones, a moeda desenhada substitui o círculo
if icone(moeda, "moeda", { Size = UDim2.fromScale(1.25, 1.25), Position = UDim2.fromScale(-0.125, -0.125) }) then
	moeda.BackgroundTransparency = 1
	letraMoeda.Visible = false
	local contorno = moeda:FindFirstChildOfClass("UIStroke")
	if contorno then
		contorno.Enabled = false
	end
	corMoeda.Enabled = false
end

local textoMoedas = rotulo(barraMoedas, {
	Size = UDim2.new(1, -86, 0, 42),
	Position = UDim2.fromOffset(76, 4),
	Text = "0",
	TextColor3 = COR_AMARELO,
	TextXAlignment = Enum.TextXAlignment.Left,
})
local escalaMoedas = Instance.new("UIScale")
escalaMoedas.Parent = textoMoedas
local textoRenda = rotulo(barraMoedas, {
	Size = UDim2.new(1, -170, 0, 24),
	Position = UDim2.fromOffset(78, 46),
	Text = "+0/s",
	TextColor3 = COR_VERDE,
	TextXAlignment = Enum.TextXAlignment.Left,
})
-- bônus total da renda (VIP, renascimentos, Dex e Renda Turbo juntos)
local chipMult = rotulo(barraMoedas, {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -10, 0, 46),
	Size = UDim2.fromOffset(76, 24),
	BackgroundTransparency = 0,
	BackgroundColor3 = COR_ROXO,
	Text = "x1",
	Visible = false,
})
cantos(chipMult, 12)

-- a moeda dá uma girada de vez em quando
task.spawn(function()
	while true do
		task.wait(4)
		local ida = TweenService:Create(moeda, TweenInfo.new(0.18), { Size = UDim2.fromOffset(6, 54) })
		ida:Play()
		ida.Completed:Wait()
		TweenService:Create(moeda, TweenInfo.new(0.18), { Size = UDim2.fromOffset(54, 54) }):Play()
	end
end)

local moedasAlvo, moedasMostradas, ultimoTextoMoedas = 0, 0, -1
-- chuva de moedas (definida mais abaixo, no bloco de comemorações)
local chuvaMoedas: ((ganho: number, renda: number) -> ())? = nil
local function mostrarMoedas(novas: number, rendaAtual: number)
	local diferenca = novas - moedasAlvo
	moedasAlvo = novas
	if diferenca == 0 then
		return
	end
	escalaMoedas.Scale = if diferenca > 0 then 1.12 else 0.92
	TweenService:Create(escalaMoedas, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	textoMoedas.TextColor3 = if diferenca > 0 then COR_AMARELO else Color3.fromRGB(255, 120, 120)
	if diferenca < 0 then
		task.delay(0.35, function()
			textoMoedas.TextColor3 = COR_AMARELO
		end)
	end
	-- ganho grande (venda, prêmio, roleta...) sobe um "+N" na tela
	if math.abs(diferenca) > math.max(rendaAtual * 3, 10) then
		if diferenca > 0 and chuvaMoedas then
			chuvaMoedas(diferenca, rendaAtual)
		end
		local voa = rotulo(tela, {
			AnchorPoint = Vector2.new(0.5, 0),
			Position = UDim2.new(0.5, 40, 0, 70),
			Size = UDim2.fromOffset(220, 34),
			Text = (if diferenca > 0 then "+" else "-") .. Util.numero(math.abs(diferenca)),
			TextColor3 = if diferenca > 0 then COR_VERDE else COR_VERMELHO,
			ZIndex = 5,
		})
		TweenService:Create(voa, TweenInfo.new(1.2), {
			Position = UDim2.new(0.5, 40, 0, if diferenca > 0 then 20 else 110),
			TextTransparency = 1,
			TextStrokeTransparency = 1,
		}):Play()
		task.delay(1.3, function()
			voa:Destroy()
		end)
	end
end
game:GetService("RunService").Heartbeat:Connect(function(dt)
	if moedasMostradas ~= moedasAlvo then
		moedasMostradas += (moedasAlvo - moedasMostradas) * math.min(1, dt * 8)
		if math.abs(moedasAlvo - moedasMostradas) < 1 then
			moedasMostradas = moedasAlvo
		end
		local inteiro = math.floor(moedasMostradas + 0.5)
		if inteiro ~= ultimoTextoMoedas then
			ultimoTextoMoedas = inteiro
			textoMoedas.Text = Util.numero(inteiro)
		end
	end
end)

-- Clima do servidor: faixa embaixo das moedas com o relógio
local faixaClima = Instance.new("Frame")
faixaClima.AnchorPoint = Vector2.new(0.5, 0)
faixaClima.Position = UDim2.new(0.5, 0, 0, 90)
faixaClima.Size = UDim2.fromOffset(340, 30)
faixaClima.BackgroundColor3 = COR_FUNDO
faixaClima.BackgroundTransparency = 0.25
cantos(faixaClima, 15)
local bordaClima = Instance.new("UIStroke")
bordaClima.Thickness = 2
bordaClima.Color = Color3.fromRGB(120, 120, 150)
bordaClima.Parent = faixaClima
faixaClima.Parent = tela
local textoClima = rotulo(faixaClima, {
	Size = UDim2.new(1, -16, 0, 22),
	Position = UDim2.fromOffset(8, 3),
	Text = "",
	RichText = true,
})
local descClima = rotulo(faixaClima, {
	Size = UDim2.new(1, -16, 0, 20),
	Position = UDim2.fromOffset(8, 27),
	Text = "",
	TextColor3 = Color3.fromRGB(230, 230, 250),
})

-- Linha de status (carregando, cadeado, sorte, proteção)
local textoStatus = rotulo(tela, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 146),
	Size = UDim2.fromOffset(560, 26),
	Text = "",
	RichText = true,
})

-- Mistureba Procurada da hora (fim de jogo): cartão à direita com o relógio
local cartaoProcurada = Instance.new("Frame")
cartaoProcurada.AnchorPoint = Vector2.new(1, 0)
cartaoProcurada.Position = UDim2.new(1, -10, 0.5, -170)
cartaoProcurada.Size = UDim2.fromOffset(230, 92)
cartaoProcurada.BackgroundColor3 = COR_FUNDO
cartaoProcurada.BackgroundTransparency = 0.15
cantos(cartaoProcurada, 14)
local bordaProcurada = Instance.new("UIStroke")
bordaProcurada.Thickness = 3
bordaProcurada.Color = Color3.fromRGB(255, 120, 60)
bordaProcurada.Parent = cartaoProcurada
cartaoProcurada.Parent = tela
rotulo(cartaoProcurada, {
	Size = UDim2.new(1, -12, 0, 22),
	Position = UDim2.fromOffset(6, 4),
	Text = "PROCURADA",
	TextColor3 = Color3.fromRGB(255, 140, 70),
})
local nomeProcurada = rotulo(cartaoProcurada, {
	Size = UDim2.new(1, -12, 0, 24),
	Position = UDim2.fromOffset(6, 26),
	Text = "",
})
local chanceProcurada = rotulo(cartaoProcurada, {
	Size = UDim2.new(1, -12, 0, 18),
	Position = UDim2.fromOffset(6, 50),
	Text = "",
	TextColor3 = Color3.fromRGB(230, 230, 250),
})
local relogioProcurada = rotulo(cartaoProcurada, {
	Size = UDim2.new(1, -12, 0, 18),
	Position = UDim2.fromOffset(6, 70),
	Text = "",
	RichText = true,
	TextColor3 = COR_AMARELO,
})

-- Botões da esquerda
local menu = Instance.new("Frame")
menu.BackgroundTransparency = 1
menu.AnchorPoint = Vector2.new(0, 0.5)
menu.Position = UDim2.new(0, 10, 0.5, 0)
menu.Size = UDim2.fromOffset(120, 640)
menu.Parent = tela
local listaMenu = Instance.new("UIListLayout")
listaMenu.Padding = UDim.new(0, 10)
listaMenu.SortOrder = Enum.SortOrder.LayoutOrder
listaMenu.Parent = menu
-- no celular o menu vira 2 colunas lá em cima, longe do controle de andar (que fica embaixo à esquerda)
local gradeMenu = Instance.new("UIGridLayout")
gradeMenu.CellSize = UDim2.fromOffset(120, 62)
gradeMenu.CellPadding = UDim2.fromOffset(8, 8)
gradeMenu.FillDirectionMaxCells = 2
gradeMenu.SortOrder = Enum.SortOrder.LayoutOrder
local TOQUE = UserInputService.TouchEnabled and not UserInputService.KeyboardEnabled
local function dica(tecla: string): string
	return if TOQUE then "" else " (" .. tecla .. ")"
end
local function ajustarMenu()
	local compacto = TOQUE or camera.ViewportSize.Y < 560
	if compacto then
		listaMenu.Parent = nil
		gradeMenu.Parent = menu
		menu.AnchorPoint = Vector2.new(0, 0)
		menu.Position = UDim2.fromOffset(10, 10)
		menu.Size = UDim2.fromOffset(250, 350)
	else
		gradeMenu.Parent = nil
		listaMenu.Parent = menu
		menu.AnchorPoint = Vector2.new(0, 0.5)
		menu.Position = UDim2.new(0, 10, 0.5, 0)
		menu.Size = UDim2.fromOffset(120, 640)
	end
end

local botaoOvos = botao(menu, "OVOS", COR_AMARELO, { Size = UDim2.fromOffset(120, 62), LayoutOrder = 1 })
local botaoFusao = botao(menu, "FUSÃO", COR_ROXO, { Size = UDim2.fromOffset(120, 62), LayoutOrder = 2 })
local botaoBase = botao(menu, "BASE", COR_AZUL, { Size = UDim2.fromOffset(120, 62), LayoutOrder = 3 })
local botaoLoja = botao(menu, "LOJA", COR_VERDE, { Size = UDim2.fromOffset(120, 62), LayoutOrder = 4 })
local botaoDex = botao(menu, "DEX", Color3.fromRGB(60, 200, 190), { Size = UDim2.fromOffset(120, 62), LayoutOrder = 5 })
local botaoMissoes =
	botao(menu, "MISSÕES", Color3.fromRGB(255, 150, 60), { Size = UDim2.fromOffset(120, 62), LayoutOrder = 6 })
local COR_TROCA = Color3.fromRGB(70, 200, 230)
local botaoTrocar = botao(menu, "TROCAR", COR_TROCA, { Size = UDim2.fromOffset(120, 62), LayoutOrder = 8 })
local botaoMelhorar =
	botao(menu, "MELHORAR", Color3.fromRGB(255, 160, 40), { Size = UDim2.fromOffset(120, 62), LayoutOrder = 9 })
local botaoRoleta =
	botao(menu, "ROLETA", Color3.fromRGB(255, 90, 160), { Size = UDim2.fromOffset(120, 62), LayoutOrder = 7 })
-- ícone em cada botão do menu (desenho da folha de ícones, ou emoji se ela estiver desligada)
for b, par in
	{
		[botaoOvos] = { "ovos", "🥚" },
		[botaoFusao] = { "fusao", "🧪" },
		[botaoBase] = { "base", "🏠" },
		[botaoLoja] = { "loja", "🛒" },
		[botaoDex] = { "dex", "📖" },
		[botaoMissoes] = { "missoes", "📜" },
		[botaoTrocar] = { "trocar", "🤝" },
		[botaoMelhorar] = { "melhorar", "⭐" },
		[botaoRoleta] = { "roleta", "🎡" },
	}
do
	iconeNoBotao(b, par[1], par[2], if TEM_ICONES then 42 else 34)
end

local alertaRoleta = rotulo(botaoRoleta, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -4, 0, 4),
	Size = UDim2.fromOffset(26, 26),
	BackgroundTransparency = 0,
	BackgroundColor3 = COR_VERMELHO,
	Text = "!",
	Visible = false,
})
-- bolinha "!" quando tem prêmio de missão para pegar
local alertaMissoes = rotulo(botaoMissoes, {
	AnchorPoint = Vector2.new(0.5, 0.5),
	Position = UDim2.new(1, -4, 0, 4),
	Size = UDim2.fromOffset(26, 26),
	BackgroundTransparency = 0,
	BackgroundColor3 = COR_VERMELHO,
	Text = "!",
	Visible = false,
})
cantos(alertaMissoes, 13)
ajustarMenu()
camera:GetPropertyChangedSignal("ViewportSize"):Connect(ajustarMenu)

-- Botões de ação (direita embaixo)
local acoes = Instance.new("Frame")
acoes.BackgroundTransparency = 1
acoes.AnchorPoint = Vector2.new(1, 1)
acoes.Position = UDim2.new(1, -12, 1, -110)
acoes.Size = UDim2.fromOffset(150, 230)
acoes.Parent = tela
local listaAcoes = Instance.new("UIListLayout")
listaAcoes.Padding = UDim.new(0, 10)
listaAcoes.HorizontalAlignment = Enum.HorizontalAlignment.Right
listaAcoes.Parent = acoes
local botaoTapa = botao(
	acoes,
	"BOLHA" .. dica("F"),
	Color3.fromRGB(90, 170, 255),
	{ Size = UDim2.fromOffset(150, 64), LayoutOrder = 1 }
)
local botaoTrancar =
	botao(acoes, "TRANCAR" .. dica("T"), COR_VERDE, { Size = UDim2.fromOffset(150, 64), LayoutOrder = 2 })
local botaoSoltar = botao(acoes, "SOLTAR" .. dica("G"), Color3.fromRGB(120, 120, 140), {
	Size = UDim2.fromOffset(150, 64),
	LayoutOrder = 3,
	Visible = false,
})
iconeNoBotao(botaoTapa, "bolha", nil, 44)
iconeNoBotao(botaoTrancar, "cadeado", nil, 44)
iconeNoBotao(botaoSoltar, "soltar", nil, 44)

------------------------------------------------------------------------
-- Estado vindo do servidor
------------------------------------------------------------------------
type EstadoTela = {
	moedas: number,
	renda: number,
	criaturas: { [string]: string },
	trancadas: { [string]: boolean }?,
	fusao: { auto: boolean, ate: string, mutacoes: boolean }?,
	descontoFusao: number?,
	temas: { [string]: boolean }?,
	tema: string?,
	guardadas: number,
	vagas: number,
	precoMelhoria: number?,
	descobertas: { [string]: boolean },
	renascimentos: number,
	precoRenascer: number,
	cadeadoAte: number,
	cadeadoLivreEm: number,
	sorteAte: number,
	passes: { [string]: boolean },
	ovos: { string },
	roubo: string?,
	protegidoAte: number,
	presenteEm: number,
	roletaEm: number,
	proximoPresenteEspecial: boolean,
	missoes: { { texto: string, meta: number, progresso: number, pega: boolean } },
	missoesFinal: boolean,
	premioMissao: number,
	bonusDex: number,
	baseIndice: number,
	upgrades: { [string]: number },
	clima: string?,
	pocoes: number?,
	mutacoes: { [string]: boolean }?,
	ajustes: { ocultar: { [string]: boolean }, som: boolean, leve: boolean, musica: boolean? }?,
	climaAte: number?,
	proximoClima: number?,
	rastros: { [string]: boolean },
	rastro: string?,
	multiplicador: number?,
	horaDaMistura: number?,
	pacoteInicial: boolean?,
	premium: boolean?,
	brilhantes: number?,
	garantia: { [string]: number }?,
	procuradaHora: number?,
}

local estado: EstadoTela? = nil
local aoMudarEstado: { () -> () } = {}
-- aviso no rodapé feito pela própria tela (a função de verdade é ligada mais embaixo)
local avisoLocal: (string, Color3) -> () = function(_texto: string, _cor: Color3) end

------------------------------------------------------------------------
-- Painéis
------------------------------------------------------------------------
local painelAberto: Frame? = nil

local ICONE_PAINEL: { [string]: string } = {
	["Ovos"] = "ovos",
	["Fusão"] = "fusao",
	["Minha base"] = "base",
	["Misturedex"] = "dex",
	["Missões do dia"] = "missoes",
	["Loja"] = "loja",
	["Roleta grátis"] = "roleta",
	["Trocar com quem?"] = "trocar",
	["Troca"] = "trocar",
	["Melhorias"] = "melhorar",
	["Configurações"] = "ajustes",
}

local function novoPainel(titulo: string, cor: Color3): (Frame, ScrollingFrame)
	local painel = Instance.new("Frame")
	painel.AnchorPoint = Vector2.new(0.5, 0.5)
	painel.Position = UDim2.fromScale(0.5, 0.52)
	painel.Size = UDim2.fromOffset(620, 460)
	painel.BackgroundColor3 = Color3.new(1, 1, 1)
	painel.Visible = false
	cantos(painel, 18)
	borda(painel, cor, 4)
	painel.Parent = tela
	local fundo = Instance.new("UIGradient")
	fundo.Color = ColorSequence.new(Color3.fromRGB(58, 46, 104), Color3.fromRGB(28, 24, 50))
	fundo.Rotation = 90
	fundo.Parent = painel

	-- faixa colorida do título
	local cabecalho = Instance.new("Frame")
	cabecalho.Size = UDim2.new(1, 0, 0, 60)
	cabecalho.BackgroundColor3 = cor
	cabecalho.BorderSizePixel = 0
	cantos(cabecalho, 18)
	cabecalho.Parent = painel
	local corCabecalho = Instance.new("UIGradient")
	corCabecalho.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(150, 150, 150))
	corCabecalho.Rotation = 90
	corCabecalho.Transparency = NumberSequence.new(0.15, 0.55)
	corCabecalho.Parent = cabecalho

	-- ícone grande "saindo" do canto do título
	local nomeIcone = ICONE_PAINEL[titulo]
	local comIcone = nomeIcone ~= nil
		and icone(painel, nomeIcone, {
				Position = UDim2.fromOffset(-14, -22),
				Size = UDim2.fromOffset(78, 78),
				ZIndex = 3,
				Rotation = -8,
			})
			~= nil
	rotulo(painel, {
		Size = UDim2.new(1, if comIcone then -140 else -80, 0, 44),
		Position = UDim2.fromOffset(if comIcone then 72 else 16, 8),
		Text = string.upper(titulo),
		TextColor3 = Color3.new(1, 1, 1),
		TextStrokeTransparency = 0,
		TextStrokeColor3 = cor:Lerp(Color3.new(0, 0, 0), 0.6),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local fechar = botao(painel, "X", COR_VERMELHO, {
		Size = UDim2.fromOffset(44, 44),
		Position = UDim2.new(1, -54, 0, 8),
	})
	fechar.MouseButton1Click:Connect(function()
		painel.Visible = false
		painelAberto = nil
	end)

	local rolagem = Instance.new("ScrollingFrame")
	rolagem.Position = UDim2.fromOffset(12, 60)
	rolagem.Size = UDim2.new(1, -24, 1, -72)
	rolagem.BackgroundTransparency = 1
	rolagem.BorderSizePixel = 0
	rolagem.ScrollBarThickness = 8
	rolagem.AutomaticCanvasSize = Enum.AutomaticSize.Y
	rolagem.CanvasSize = UDim2.new()
	rolagem.Parent = painel
	return painel, rolagem
end

local function abrir(painel: Frame)
	if painelAberto and painelAberto ~= painel then
		painelAberto.Visible = false
	end
	painel.Visible = not painel.Visible
	painelAberto = if painel.Visible then painel else nil
	if painel.Visible then
		local escala = painel:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		escala.Parent = painel
		escala.Scale = 0.8
		TweenService:Create(escala, TweenInfo.new(0.3, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end

local function limpar(container: Instance)
	for _, filho in container:GetChildren() do
		if not filho:IsA("UILayout") and not filho:IsA("UIPadding") then
			filho:Destroy()
		end
	end
end

local function lista(pai: Instance, espaco: number?): UIListLayout
	local l = Instance.new("UIListLayout")
	l.Padding = UDim.new(0, espaco or 8)
	l.SortOrder = Enum.SortOrder.LayoutOrder
	l.Parent = pai
	return l
end

-- Linha de chances, ex.: "Comum 75% · Raro 22% · Épico 3%"
local function textoChances(pesos: { [string]: number }): string
	local partes = {}
	for _, ch in Util.chances(pesos) do
		local info = Config.Raridades[ch.raridade]
		local cor = "#" .. info.cor:ToHex()
		local numero = if ch.porcento < 1
			then string.format("%.1f", ch.porcento)
			else string.format("%d", math.floor(ch.porcento + 0.5))
		table.insert(partes, string.format('<font color="%s">%s %s%%</font>', cor, info.nome, numero))
	end
	return table.concat(partes, "  ·  ")
end

-- "Dourada 6% (x2) · Diamante 2% (x3) · Arco-íris 0,5% (x5)"
local function textoMutacoes(): string
	local partes = {}
	for _, m in Config.Mutacoes do
		if m.soClima then
			continue
		end
		local numero = string.gsub(tostring(m.chance), "%.", ",")
		table.insert(
			partes,
			string.format('<font color="#%s">%s %s%% (x%d)</font>', m.cor:ToHex(), m.nome, numero, m.multiplicador)
		)
	end
	return table.concat(partes, "  ·  ")
end

local function cartao(pai: Instance, altura: number, ordem: number): Frame
	local f = Instance.new("Frame")
	f.Size = UDim2.new(1, -12, 0, altura)
	f.BackgroundColor3 = COR_CARTAO
	f.LayoutOrder = ordem
	cantos(f, 12)
	local luz = Instance.new("UIGradient")
	luz.Color = ColorSequence.new(Color3.fromRGB(255, 255, 255), Color3.fromRGB(190, 185, 215))
	luz.Rotation = 90
	luz.Parent = f
	borda(f, Color3.fromRGB(95, 85, 150), 1.5)
	f.Parent = pai
	return f
end

------------------------------------------------------------------------
-- Painel: Ovos (loja de moedas)
------------------------------------------------------------------------
local painelOvos, rolagemOvos = novoPainel("Ovos", COR_AMARELO)
lista(rolagemOvos)
for i, ovo in Config.OvosLoja do
	local c = cartao(rolagemOvos, 110, i)
	rotulo(c, {
		Size = UDim2.new(0.6, 0, 0, 36),
		Position = UDim2.fromOffset(14, 8),
		Text = ovo.nome,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	rotulo(c, {
		Size = UDim2.new(1, -28, 0, 26),
		Position = UDim2.fromOffset(14, 48),
		Text = "Chances: " .. textoChances(ovo.pesos),
		RichText = true,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local comprar = botao(c, Util.numero(ovo.preco) .. " moedas", COR_VERDE, {
		Size = UDim2.fromOffset(170, 40),
		Position = UDim2.new(1, -184, 0, 8),
	})
	comprar.MouseButton1Click:Connect(function()
		ev("ComprarOvo"):FireServer(ovo.id)
	end)
	table.insert(aoMudarEstado, function()
		local pode = estado ~= nil and estado.moedas >= ovo.preco
		comprar.BackgroundColor3 = if pode then COR_VERDE else Color3.fromRGB(110, 110, 120)
	end)
	-- Garantia: quantos ovos faltam para a raridade vir com certeza
	local garantia = Config.Garantia[ovo.id]
	if garantia then
		local info = Config.Raridades[garantia.raridade]
		local textoGarantia = rotulo(c, {
			Size = UDim2.new(1, -28, 0, 22),
			Position = UDim2.fromOffset(14, 80),
			Text = "",
			RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left,
			TextColor3 = Color3.fromRGB(230, 230, 250),
		})
		table.insert(aoMudarEstado, function()
			local feitos = if estado and estado.garantia then estado.garantia[ovo.id] or 0 else 0
			textoGarantia.Text = string.format(
				'Garantia: <font color="#%s"><b>%s</b></font> em no máximo %d ovos (%d/%d)',
				info.cor:ToHex(),
				info.nome,
				garantia.ovos - feitos,
				feitos,
				garantia.ovos
			)
		end)
	end
end
rotulo(rolagemOvos, {
	Size = UDim2.new(1, -12, 0, 24),
	LayoutOrder = 98,
	Text = "Mutações (qualquer ovo): " .. textoMutacoes(),
	RichText = true,
})
rotulo(rolagemOvos, {
	Size = UDim2.new(1, -12, 0, 24),
	LayoutOrder = 99,
	Text = "Dica: ovos da chuva no meio do mapa são de graça!",
	TextColor3 = Color3.fromRGB(200, 200, 230),
})
-- Sua sorte de mutação agora (multiplica a chance real de cada mutação)
local textoSorte = rotulo(rolagemOvos, {
	Size = UDim2.new(1, -12, 0, 26),
	LayoutOrder = 97,
	Text = "",
	RichText = true,
	TextColor3 = Color3.fromRGB(200, 255, 200),
})
table.insert(aoMudarEstado, function()
	if not estado then
		return
	end
	local partes = {}
	local total = 1
	if estado.passes.sortedupla then
		total *= Config.SorteDuplaMutacao
		table.insert(partes, "Sorte Dupla x" .. Config.SorteDuplaMutacao)
	end
	local trevo = Util.efeitoUpgrade(estado.upgrades, "sorte")
	if trevo > 0 then
		total *= 1 + trevo
		table.insert(partes, "Trevo +" .. math.floor(trevo * 100 + 0.5) .. "%")
	end
	if (estado.pocoes or 0) > 0 then
		total *= Config.PocaoMultiplicador
		table.insert(partes, "Poção x" .. Config.PocaoMultiplicador)
	end
	local numero = string.gsub(string.format("%.1f", total), "%.0$", "")
	textoSorte.Text = "Sua sorte de mutação: <b>x"
		.. string.gsub(numero, "%.", ",")
		.. "</b>"
		.. (if #partes > 0 then "  (" .. table.concat(partes, " · ") .. ")" else "  (melhore com o Trevo da Sorte!)")
end)

------------------------------------------------------------------------
-- Painel: Fusão
------------------------------------------------------------------------
local painelFusao, rolagemFusao = novoPainel("Fusão", COR_ROXO)
local escolhidas: { string } = {}
local topoFusao = Instance.new("Frame")
topoFusao.Size = UDim2.new(1, -12, 0, 184)
topoFusao.BackgroundTransparency = 1
topoFusao.LayoutOrder = 0
topoFusao.Parent = rolagemFusao
lista(rolagemFusao)
local textoFusao = rotulo(topoFusao, {
	Size = UDim2.new(1, -190, 0, 60),
	Position = UDim2.fromOffset(4, 0),
	Text = "Escolha 2 Misturebas da mesma raridade.",
	TextXAlignment = Enum.TextXAlignment.Left,
	TextWrapped = true,
})
rotulo(topoFusao, {
	Size = UDim2.new(1, -190, 0, 24),
	Position = UDim2.fromOffset(4, 64),
	Text = "Psiu: algumas duplas têm receitas secretas...",
	TextColor3 = Color3.fromRGB(150, 255, 220),
	TextXAlignment = Enum.TextXAlignment.Left,
})
local textoHeranca = rotulo(topoFusao, {
	Size = UDim2.new(1, -8, 0, 24),
	Position = UDim2.fromOffset(4, 92),
	Text = "",
	TextColor3 = Color3.fromRGB(255, 220, 120),
	TextXAlignment = Enum.TextXAlignment.Left,
})
local function atualizarHeranca()
	local sorte = estado ~= nil and estado.passes.sortedupla == true
	local chance = if sorte then Config.FusaoHerdarMutacaoSorte else Config.FusaoHerdarMutacao
	textoHeranca.Text = "Mutações (Dourada, Gigante, Mini...) têm "
		.. math.floor(chance * 100 + 0.5)
		.. "% de chance de passar na fusão"
		.. (if sorte then " (Sorte Dupla!)" else "")
end
atualizarHeranca()
table.insert(aoMudarEstado, atualizarHeranca)
local botaoFundir = botao(topoFusao, "FUNDIR!", COR_ROXO, {
	Size = UDim2.fromOffset(170, 60),
	Position = UDim2.new(1, -174, 0, 10),
})
-- 2ª linha: fundir tudo de uma vez e o modo automático
local NOMES_ATE = { comum = "Comuns", raro = "Raras", epico = "Épicas", lendario = "Lendárias" }
local function linhaFusao(texto: string, cor: Color3, x: number, largura: number): TextButton
	return botao(topoFusao, texto, cor, {
		Size = UDim2.new(largura, -6, 0, 54),
		Position = UDim2.new(x, 0, 0, 124),
	})
end
local botaoFundirTudo = linhaFusao("FUNDIR TUDO", COR_ROXO, 0, 0.28)
local botaoAuto = linhaFusao("AUTO: DESLIGADO", Color3.fromRGB(110, 110, 120), 0.28, 0.27)
local botaoAte = linhaFusao("Até: Épicas", COR_AZUL, 0.55, 0.22)
local botaoMutacoes = linhaFusao("Mutações: guardar", COR_AMARELO, 0.77, 0.23)

local function ajusteFusao(): { auto: boolean, ate: string, mutacoes: boolean }
	local f = estado and estado.fusao
	return {
		auto = f ~= nil and f.auto == true,
		ate = if f then f.ate else Config.AutoFusao.ate,
		mutacoes = f ~= nil and f.mutacoes == true,
	}
end
local function mudarFusao(mudar: (f: { auto: boolean, ate: string, mutacoes: boolean }) -> ())
	local f = ajusteFusao()
	mudar(f)
	if estado then
		estado.fusao = f -- muda na hora; o servidor confirma em seguida
	end
	ev("AutoFusao"):FireServer(f)
end
local function atualizarBotoesFusao()
	local f = ajusteFusao()
	botaoAuto.Text = if f.auto then "AUTO: LIGADO" else "AUTO: DESLIGADO"
	botaoAuto.BackgroundColor3 = if f.auto then COR_VERDE else Color3.fromRGB(110, 110, 120)
	botaoAte.Text = "Até: " .. (NOMES_ATE[f.ate] or f.ate)
	botaoMutacoes.Text = if f.mutacoes then "Mutações: fundir" else "Mutações: guardar"
	botaoMutacoes.BackgroundColor3 = if f.mutacoes then COR_VERMELHO else COR_AMARELO
end
atualizarBotoesFusao()
table.insert(aoMudarEstado, atualizarBotoesFusao)
botaoFundirTudo.MouseButton1Click:Connect(function()
	ev("FundirTudo"):FireServer()
end)
botaoAuto.MouseButton1Click:Connect(function()
	mudarFusao(function(f)
		f.auto = not f.auto
	end)
	atualizarBotoesFusao()
end)
botaoAte.MouseButton1Click:Connect(function()
	mudarFusao(function(f)
		local opcoes = Config.AutoFusao.opcoesAte
		local i = table.find(opcoes, f.ate) or 0
		f.ate = opcoes[i % #opcoes + 1]
	end)
	atualizarBotoesFusao()
end)
botaoMutacoes.MouseButton1Click:Connect(function()
	mudarFusao(function(f)
		f.mutacoes = not f.mutacoes
	end)
	atualizarBotoesFusao()
end)

local function custoFusaoTela(raridade: string): number
	local desconto = if estado then estado.descontoFusao or 0 else 0
	return math.floor((Config.CustoFusao[raridade] or 0) * (1 - desconto))
end

local grade = Instance.new("Frame")
grade.Size = UDim2.new(1, -12, 0, 0)
grade.AutomaticSize = Enum.AutomaticSize.Y
grade.BackgroundTransparency = 1
grade.LayoutOrder = 1
grade.Parent = rolagemFusao
local layoutGrade = Instance.new("UIGridLayout")
layoutGrade.CellSize = UDim2.fromOffset(136, 92)
layoutGrade.CellPadding = UDim2.fromOffset(8, 8)
layoutGrade.SortOrder = Enum.SortOrder.LayoutOrder
layoutGrade.Parent = grade

local function previaFusao(): (string, boolean)
	if not estado or #escolhidas < 2 then
		return "Escolha 2 Misturebas da mesma raridade.", false
	end
	local idA, idB = estado.criaturas[escolhidas[1]], estado.criaturas[escolhidas[2]]
	if not idA or not idB then
		return "Escolha 2 Misturebas.", false
	end
	local a, b = Config.PorId[idA], Config.PorId[idB]
	local custo = custoFusaoTela(a.raridade)
	if Util.receita(idA, idB) then
		return "RECEITA SECRETA! Custa " .. Util.numero(custo) .. " moedas.", true
	end
	if a.raridade ~= b.raridade then
		return "As duas precisam ser da mesma raridade.", false
	end
	local proxima = Util.proximaRaridade(a.raridade)
	if not proxima or proxima == "secreto" then
		return "Essa dupla não tem receita... ainda!", false
	end
	return "Vira uma Mistureba "
		.. Config.Raridades[proxima].nome
		.. " aleatória. Custa "
		.. Util.numero(custo)
		.. " moedas.",
		true
end

local function desenharFusao()
	limpar(grade)
	if not estado then
		return
	end
	local trancadas = estado.trancadas or {}
	-- remove escolhas que não existem mais (ou que foram trancadas)
	for i = #escolhidas, 1, -1 do
		if not estado.criaturas[escolhidas[i]] or trancadas[escolhidas[i]] then
			table.remove(escolhidas, i)
		end
	end
	local vagas = {}
	for vaga in estado.criaturas do
		table.insert(vagas, vaga)
	end
	table.sort(vagas, function(x, y)
		local a, b = Config.PorId[estado.criaturas[x]], Config.PorId[estado.criaturas[y]]
		local ra = table.find(Config.OrdemRaridades, a.raridade) or 0
		local rb = table.find(Config.OrdemRaridades, b.raridade) or 0
		if ra ~= rb then
			return ra > rb
		end
		return a.nome < b.nome
	end)
	for ordem, vaga in vagas do
		local def = Config.PorId[estado.criaturas[vaga]]
		local info = Config.Raridades[def.raridade]
		local selecionada = table.find(escolhidas, vaga) ~= nil
		local presa = trancadas[vaga] == true
		local b = botao(
			grade,
			"",
			if selecionada then Color3.fromRGB(110, 90, 170) elseif presa then Color3.fromRGB(70, 66, 90) else COR_CARTAO,
			{ LayoutOrder = ordem }
		)
		borda(b, if selecionada then Color3.new(1, 1, 1) else info.cor, if selecionada then 4 else 2)
		rotulo(b, { Size = UDim2.fromScale(1, 0.55), Text = (if presa then "🔒 " else "") .. def.nome })
		rotulo(b, {
			Size = UDim2.fromScale(1, 0.4),
			Position = UDim2.fromScale(0, 0.58),
			Text = if presa then "Trancada" else info.nome,
			TextColor3 = if presa then Color3.fromRGB(200, 200, 215) else info.cor,
		})
		b.MouseButton1Click:Connect(function()
			if presa then
				avisoLocal("Essa está trancada. Destranque no cadeadinho em Minha base.", Color3.fromRGB(255, 200, 80))
				return
			end
			local i = table.find(escolhidas, vaga)
			if i then
				table.remove(escolhidas, i)
			else
				table.insert(escolhidas, vaga)
				if #escolhidas > 2 then
					table.remove(escolhidas, 1)
				end
			end
			desenharFusao()
		end)
	end
	local texto, pode = previaFusao()
	textoFusao.Text = texto
	botaoFundir.BackgroundColor3 = if pode then COR_ROXO else Color3.fromRGB(110, 110, 120)
end

botaoFundir.MouseButton1Click:Connect(function()
	if #escolhidas == 2 then
		ev("Fundir"):FireServer(escolhidas[1], escolhidas[2])
		escolhidas = {}
	end
end)

------------------------------------------------------------------------
-- Painel: Base (vender e aumentar)
------------------------------------------------------------------------
local painelBase, rolagemBase = novoPainel("Minha base", COR_AZUL)
lista(rolagemBase)

local function desenharBasePainel()
	limpar(rolagemBase)
	if not estado then
		return
	end
	local n = 0
	for _ in estado.criaturas do
		n += 1
	end
	local topo = cartao(rolagemBase, 70, 0)
	local textoVagas = string.format("Vagas: %d / %d", n, estado.vagas)
	if estado.guardadas > 0 then
		textoVagas ..= string.format("  (%d guardadas)", estado.guardadas)
	end
	rotulo(topo, {
		Size = UDim2.new(0.55, 0, 1, -16),
		Position = UDim2.fromOffset(14, 8),
		Text = textoVagas,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local preco = estado.precoMelhoria
	local aumentar = botao(
		topo,
		if preco then "+2 vagas: " .. Util.numero(preco) else "Base no máximo",
		if preco and estado.moedas >= preco then COR_VERDE else Color3.fromRGB(110, 110, 120),
		{ Size = UDim2.fromOffset(220, 50), Position = UDim2.new(1, -230, 0, 10) }
	)
	aumentar.MouseButton1Click:Connect(function()
		ev("MelhorarBase"):FireServer()
	end)

	-- Renascer
	local cartaoRenascer = cartao(rolagemBase, 76, 1)
	local bonusAtual = math.floor(estado.renascimentos * Config.Renascer.bonusPorRenascimento * 100)
	local bonusNovo = math.floor((estado.renascimentos + 1) * Config.Renascer.bonusPorRenascimento * 100)
	rotulo(cartaoRenascer, {
		Size = UDim2.new(1, -250, 0, 30),
		Position = UDim2.fromOffset(14, 6),
		Text = string.format("Renascer (bônus atual: +%d%%)", bonusAtual),
		TextColor3 = Color3.fromRGB(255, 140, 255),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	rotulo(cartaoRenascer, {
		Size = UDim2.new(1, -250, 0, 34),
		Position = UDim2.fromOffset(14, 38),
		Text = string.format(
			"Começa do zero, mas ganha +%d%% de moedas para sempre e um Ovo do Renascimento.%s",
			bonusNovo,
			(function()
				for _, premio in Config.Renascer.rastros do
					if premio.vezes > estado.renascimentos then
						for _, r in Config.Rastros do
							if r.id == premio.rastro then
								return string.format(" Rastro %s no %dº!", r.nome, premio.vezes)
							end
						end
					end
				end
				return ""
			end)()
		),
		TextWrapped = true,
		TextColor3 = Color3.fromRGB(210, 210, 235),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local podeRenascer = estado.moedas >= estado.precoRenascer
	local renascer = botao(
		cartaoRenascer,
		Util.numero(estado.precoRenascer),
		if podeRenascer then Color3.fromRGB(200, 90, 230) else Color3.fromRGB(110, 110, 120),
		{ Size = UDim2.fromOffset(220, 56), Position = UDim2.new(1, -230, 0, 10) }
	)
	local confirmarRenascer = false
	renascer.MouseButton1Click:Connect(function()
		if not confirmarRenascer then
			confirmarRenascer = true
			renascer.Text = "Tem certeza?"
			task.delay(3, function()
				if renascer.Parent then
					confirmarRenascer = false
					renascer.Text = Util.numero(estado and estado.precoRenascer or 0)
				end
			end)
			return
		end
		ev("Renascer"):FireServer()
	end)

	-- Vender várias de uma vez (só destravadas e sem mutação)
	local trancadas = estado.trancadas or {}
	local cartaoVenda = cartao(rolagemBase, 104, 2)
	rotulo(cartaoVenda, {
		Size = UDim2.new(1, -28, 0, 28),
		Position = UDim2.fromOffset(14, 6),
		Text = "Vender todas de uma raridade (as trancadas 🔒 e as com mutação ficam)",
		TextColor3 = Color3.fromRGB(255, 200, 120),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	for i, raridade in Config.AutoFusao.opcoesAte do
		local info = Config.Raridades[raridade]
		local quantas, valor = 0, 0
		for vaga, id in estado.criaturas do
			local def = Config.PorId[id]
			if def.raridade == raridade and not def.mutacao and not trancadas[vaga] then
				quantas += 1
				valor += def.renda * Config.VendaSegundos
			end
		end
		local textoVenda = string.format("%s (%d)", info.nome, quantas)
		local b = botao(
			cartaoVenda,
			textoVenda,
			if quantas > 0 then info.cor:Lerp(Color3.new(0, 0, 0), 0.25) else Color3.fromRGB(110, 110, 120),
			{
				Size = UDim2.new(0.25, -10, 0, 54),
				Position = UDim2.new((i - 1) * 0.25, 10, 0, 40),
			}
		)
		local confirmar = false
		b.MouseButton1Click:Connect(function()
			if quantas == 0 then
				return
			end
			if not confirmar then
				confirmar = true
				b.Text = "+" .. Util.numero(valor) .. "?"
				task.delay(3, function()
					if b.Parent then
						confirmar = false
						b.Text = textoVenda
					end
				end)
				return
			end
			ev("VenderRaridade"):FireServer(raridade)
		end)
	end

	local vagas = {}
	for vaga in estado.criaturas do
		table.insert(vagas, vaga)
	end
	table.sort(vagas, function(a, b)
		return (tonumber(a) or 0) < (tonumber(b) or 0)
	end)
	for ordem, vaga in vagas do
		local def = Config.PorId[estado.criaturas[vaga]]
		local info = Config.Raridades[def.raridade]
		local presa = trancadas[vaga] == true
		local c = cartao(rolagemBase, 56, ordem + 2)
		-- cadeadinho: trancada não vai para fusão, venda nem troca
		local cadeado =
			botao(c, if presa then "🔒" else "🔓", if presa then COR_AMARELO else Color3.fromRGB(95, 90, 120), {
				Size = UDim2.fromOffset(52, 40),
				Position = UDim2.new(1, -262, 0, 8),
			})
		cadeado.MouseButton1Click:Connect(function()
			ev("TrancarMistureba"):FireServer(vaga)
		end)
		rotulo(c, {
			Size = UDim2.new(1, -280, 0, 30),
			Position = UDim2.fromOffset(14, 4),
			Text = def.nome .. "  (" .. info.nome .. ")",
			TextColor3 = info.cor,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		rotulo(c, {
			Size = UDim2.new(1, -280, 0, 18),
			Position = UDim2.fromOffset(14, 34),
			Text = "+" .. Util.numero(def.renda) .. " moedas/s" .. (if presa then "  · trancada" else ""),
			TextColor3 = COR_VERDE,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local vender = botao(
			c,
			"Vender: " .. Util.numero(def.renda * Config.VendaSegundos),
			if presa then Color3.fromRGB(110, 110, 120) else COR_VERMELHO,
			{
				Size = UDim2.fromOffset(190, 40),
				Position = UDim2.new(1, -200, 0, 8),
			}
		)
		local confirmar = false
		vender.MouseButton1Click:Connect(function()
			if not confirmar then
				confirmar = true
				vender.Text = "Tem certeza?"
				task.delay(2.5, function()
					if vender.Parent then
						confirmar = false
						vender.Text = "Vender: " .. Util.numero(def.renda * Config.VendaSegundos)
					end
				end)
				return
			end
			ev("Vender"):FireServer(vaga)
		end)
	end
end

------------------------------------------------------------------------
-- Painel: Misturedex (coleção)
------------------------------------------------------------------------
local painelDex, rolagemDex = novoPainel("Misturedex", Color3.fromRGB(60, 200, 190))
local layoutDex = Instance.new("UIGridLayout")
layoutDex.CellSize = UDim2.fromOffset(136, 132)
layoutDex.CellPadding = UDim2.fromOffset(8, 8)
layoutDex.SortOrder = Enum.SortOrder.LayoutOrder
layoutDex.Parent = rolagemDex

local function desenharDex()
	limpar(rolagemDex)
	if not estado then
		return
	end
	local achadas = 0
	for i, def in Config.Criaturas do
		local info = Config.Raridades[def.raridade]
		local tem = estado.descobertas[def.id] == true
		if tem then
			achadas += 1
		end
		local c = Instance.new("Frame")
		c.LayoutOrder = (table.find(Config.OrdemRaridades, def.raridade) or 9) * 100 + i
		c.BackgroundColor3 = if tem then COR_CARTAO else Color3.fromRGB(30, 28, 45)
		cantos(c, 12)
		borda(c, if tem then info.cor else Color3.fromRGB(70, 70, 90), 2)
		c.Parent = rolagemDex
		rotulo(c, {
			Size = UDim2.new(1, -8, 0, 44),
			Position = UDim2.fromOffset(4, 6),
			Text = if tem then def.nome else "???",
			TextWrapped = true,
		})
		rotulo(c, {
			Size = UDim2.new(1, -8, 0, 24),
			Position = UDim2.fromOffset(4, 52),
			Text = info.nome,
			TextColor3 = info.cor,
		})
		rotulo(c, {
			Size = UDim2.new(1, -8, 0, 22),
			Position = UDim2.fromOffset(4, 80),
			Text = if tem then "+" .. Util.numero(def.renda) .. "/s" else "",
			TextColor3 = COR_VERDE,
		})
		-- chance real na chuva (aparece mesmo antes de achar, para dar vontade)
		rotulo(c, {
			Size = UDim2.new(1, -8, 0, 22),
			Position = UDim2.fromOffset(4, 104),
			Text = Util.textoUmEm(def.id),
			TextColor3 = Util.corUmEm(def.id),
		})
	end
	local titulo = painelDex:FindFirstChildOfClass("TextLabel")
	if titulo then
		local bonus, proximo = Util.bonusDex(achadas)
		local mutAchadas = 0
		for _ in estado.mutacoes or {} do
			mutAchadas += 1
		end
		local texto = string.format(
			"Misturedex  %d/%d  ·  +%d%% renda  ·  Mutações %d/%d",
			achadas,
			#Config.Criaturas,
			math.floor(bonus * 100),
			mutAchadas,
			#Config.Mutacoes
		)
		if proximo then
			texto ..= string.format("  (%d: +%d%%)", proximo.achadas, math.floor(proximo.bonus * 100))
		end
		local brilhantes = estado.brilhantes or 0
		local bonusB, proximoB = Util.bonusBrilhantes(brilhantes)
		texto ..= string.format("  ·  Brilhantes %d (+%d%%", brilhantes, math.floor(bonusB * 100))
		if proximoB then
			texto ..= string.format(", %d: +%d%%", proximoB.achadas, math.floor(proximoB.bonus * 100))
		end
		texto ..= ")"
		titulo.Text = texto
		titulo.TextScaled = true
	end
end

------------------------------------------------------------------------
-- Painel: Missões do dia
------------------------------------------------------------------------
local painelMissoes, rolagemMissoes = novoPainel("Missões do dia", Color3.fromRGB(255, 150, 60))
lista(rolagemMissoes)

local function desenharMissoes()
	limpar(rolagemMissoes)
	if not estado or not estado.missoes then
		return
	end
	for i, m in estado.missoes do
		local c = cartao(rolagemMissoes, 92, i)
		rotulo(c, {
			Size = UDim2.new(1, -230, 0, 32),
			Position = UDim2.fromOffset(14, 6),
			Text = m.texto,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
		local barra = Instance.new("Frame")
		barra.Size = UDim2.new(1, -230, 0, 20)
		barra.Position = UDim2.fromOffset(14, 46)
		barra.BackgroundColor3 = Color3.fromRGB(40, 38, 60)
		cantos(barra, 10)
		barra.Parent = c
		local cheio = Instance.new("Frame")
		cheio.Size = UDim2.fromScale(math.clamp(m.progresso / m.meta, 0, 1), 1)
		cheio.BackgroundColor3 = if m.progresso >= m.meta then COR_VERDE else Color3.fromRGB(255, 150, 60)
		cantos(cheio, 10)
		cheio.Parent = barra
		rotulo(barra, {
			Size = UDim2.fromScale(1, 1),
			Text = string.format("%d / %d", m.progresso, m.meta),
			TextStrokeTransparency = 0.3,
		})
		local pronto = m.progresso >= m.meta
		local b = botao(
			c,
			if m.pega then "Pego!" elseif pronto then "PEGAR" else "+" .. Util.numero(estado.premioMissao),
			if m.pega then COR_AZUL elseif pronto then COR_VERDE else Color3.fromRGB(110, 110, 120),
			{ Size = UDim2.fromOffset(190, 50), Position = UDim2.new(1, -200, 0, 20) }
		)
		if pronto and not m.pega then
			b.MouseButton1Click:Connect(function()
				ev("PegarMissao"):FireServer(i)
			end)
		end
	end
	local final = cartao(rolagemMissoes, 60, 10)
	local ovoFinal = Config.Missoes.ovoFinal
	for _, ovo in Config.OvosLoja do
		if ovo.id == ovoFinal then
			ovoFinal = ovo.nome
		end
	end
	rotulo(final, {
		Size = UDim2.new(1, -28, 1, -8),
		Position = UDim2.fromOffset(14, 4),
		Text = if estado.missoesFinal
			then "Você completou tudo hoje! Novas missões amanhã."
			else "Complete as 3 e ganhe um " .. ovoFinal .. " grátis!",
		TextColor3 = COR_AMARELO,
		TextWrapped = true,
	})
end

------------------------------------------------------------------------
-- Painel: Loja (Robux)
------------------------------------------------------------------------
local painelLoja, rolagemLoja = novoPainel("Loja", COR_VERDE)
lista(rolagemLoja)

-- Janela para escolher quem vai ganhar o presente (só jogadores deste servidor)
local janelaPresente = Instance.new("Frame")
janelaPresente.AnchorPoint = Vector2.new(0.5, 0.5)
janelaPresente.Position = UDim2.fromScale(0.5, 0.5)
janelaPresente.Size = UDim2.fromOffset(380, 360)
janelaPresente.BackgroundColor3 = COR_FUNDO
janelaPresente.Visible = false
janelaPresente.ZIndex = 20
cantos(janelaPresente, 16)
borda(janelaPresente, Color3.fromRGB(230, 90, 190), 4)
janelaPresente.Parent = tela
local tituloPresente = rotulo(janelaPresente, {
	Size = UDim2.new(1, -20, 0, 36),
	Position = UDim2.fromOffset(10, 8),
	Text = "Para quem?",
	ZIndex = 21,
})
local listaPresente = Instance.new("ScrollingFrame")
listaPresente.Position = UDim2.fromOffset(12, 52)
listaPresente.Size = UDim2.new(1, -24, 1, -116)
listaPresente.BackgroundTransparency = 1
listaPresente.BorderSizePixel = 0
listaPresente.AutomaticCanvasSize = Enum.AutomaticSize.Y
listaPresente.CanvasSize = UDim2.new()
listaPresente.ScrollBarThickness = 6
listaPresente.ZIndex = 21
listaPresente.Parent = janelaPresente
lista(listaPresente, 6)
local fecharPresente = botao(janelaPresente, "Cancelar", COR_VERMELHO, {
	Size = UDim2.fromOffset(160, 44),
	AnchorPoint = Vector2.new(0.5, 1),
	Position = UDim2.new(0.5, 0, 1, -10),
	ZIndex = 21,
})
fecharPresente.MouseButton1Click:Connect(function()
	janelaPresente.Visible = false
end)

local function escolherAmigo(chave: string, nome: string)
	for _, filho in listaPresente:GetChildren() do
		if filho:IsA("GuiButton") or filho:IsA("TextLabel") then
			filho:Destroy()
		end
	end
	tituloPresente.Text = nome .. ": para quem?"
	local algum = false
	for _, outro in Players:GetPlayers() do
		if outro ~= jogador then
			algum = true
			local b = botao(listaPresente, outro.DisplayName, Color3.fromRGB(230, 90, 190), {
				Size = UDim2.new(1, -10, 0, 46),
				ZIndex = 22,
			})
			b.MouseButton1Click:Connect(function()
				janelaPresente.Visible = false
				ev("Presentear"):FireServer(outro.UserId, chave)
			end)
		end
	end
	if not algum then
		rotulo(listaPresente, {
			Size = UDim2.new(1, -10, 0, 60),
			Text = "Ninguém mais no servidor. Chame um amigo com o botão CONVIDAR!",
			TextWrapped = true,
			ZIndex = 22,
		})
	end
	janelaPresente.Visible = true
end

local function itemLoja(
	ordem: number,
	nome: string,
	descricao: string,
	preco: number,
	id: number,
	ehPasse: boolean,
	chave: string,
	extra: string?
)
	local c = cartao(rolagemLoja, if extra then 136 else 86, ordem)
	rotulo(c, {
		Size = UDim2.new(1, -230, 0, 34),
		Position = UDim2.fromOffset(14, 6),
		Text = nome,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	rotulo(c, {
		Size = UDim2.new(1, -230, 0, 40),
		Position = UDim2.fromOffset(14, 40),
		Text = descricao,
		TextWrapped = true,
		TextColor3 = Color3.fromRGB(210, 210, 235),
		TextXAlignment = Enum.TextXAlignment.Left,
		TextYAlignment = Enum.TextYAlignment.Top,
	})
	if extra then
		rotulo(c, {
			Size = UDim2.new(1, -28, 0, 44),
			Position = UDim2.fromOffset(14, 84),
			Text = extra,
			RichText = true,
			TextXAlignment = Enum.TextXAlignment.Left,
		})
	end
	local b = botao(c, preco .. " Robux", COR_VERDE, {
		Size = UDim2.fromOffset(190, 50),
		Position = UDim2.new(1, -200, 0, 16),
	})
	local ehPresente = (Config.Produtos :: any)[chave] ~= nil and (Config.Produtos :: any)[chave].passe ~= nil
	local function atualizar()
		if id == 0 then
			b.Text = "Em breve"
			b.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
		elseif chave == "pacote" and estado and estado.pacoteInicial then
			b.Text = "Você já tem!"
			b.BackgroundColor3 = COR_AZUL
		elseif ehPresente then
			b.Text = "Presentear " .. preco
			b.BackgroundColor3 = Color3.fromRGB(230, 90, 190)
		elseif ehPasse and estado and estado.passes[chave] then
			b.Text = "Você tem!"
			b.BackgroundColor3 = COR_AZUL
		else
			b.Text = preco .. " Robux"
			b.BackgroundColor3 = COR_VERDE
		end
	end
	table.insert(aoMudarEstado, atualizar)
	atualizar()
	b.MouseButton1Click:Connect(function()
		if id == 0 or (ehPasse and estado and estado.passes[chave]) then
			return
		end
		if chave == "pacote" and estado and estado.pacoteInicial then
			return
		end
		if ehPresente then
			escolherAmigo(chave, nome)
			return
		end
		if ehPasse then
			MarketplaceService:PromptGamePassPurchase(jogador, id)
		else
			MarketplaceService:PromptProductPurchase(jogador, id)
		end
	end)
end

local ordemLoja = 1
if Config.Produtos.pacote.id ~= 0 then
	local p = Config.Produtos.pacote
	itemLoja(
		ordemLoja,
		p.nome,
		p.descricao,
		p.preco,
		p.id,
		false,
		"pacote",
		"Ovo Arco-íris: " .. textoChances(Config.OvoArcoIrisPesos)
	)
	ordemLoja += 1
end
for _, chave in { "vip", "sortedupla", "mochila", "rapido", "cadeado", "basegrande" } do
	local p = Config.Gamepasses[chave]
	itemLoja(ordemLoja, p.nome, p.descricao, p.preco, p.id, true, chave, nil)
	ordemLoja += 1
end
for _, chave in { "presentevip", "presentesorte" } do
	local p = (Config.Produtos :: any)[chave]
	if p.id ~= 0 then -- só aparece depois de criado no Creator Hub
		itemLoja(ordemLoja, p.nome, p.descricao, p.preco, p.id, false, chave, nil)
		ordemLoja += 1
	end
end
for _, chave in { "pocao", "sorte", "ovoarcoiris", "presente", "moedas" } do
	local p = Config.Produtos[chave]
	local extra = if chave == "ovoarcoiris"
		then "Chances: " .. textoChances(Config.OvoArcoIrisPesos) .. "\nMutações: " .. textoMutacoes()
		else nil
	itemLoja(ordemLoja, p.nome, p.descricao, p.preco, p.id, false, chave, extra)
	ordemLoja += 1
end

------------------------------------------------------------------------
-- Avisos (canto) e anúncios (faixa grande)
------------------------------------------------------------------------
local pilhaAvisos = Instance.new("Frame")
pilhaAvisos.BackgroundTransparency = 1
pilhaAvisos.AnchorPoint = Vector2.new(0.5, 1)
pilhaAvisos.Position = UDim2.new(0.5, 0, 1, -20)
pilhaAvisos.Size = UDim2.fromOffset(560, 160)
pilhaAvisos.Parent = tela
local listaAvisos = lista(pilhaAvisos, 6)
listaAvisos.VerticalAlignment = Enum.VerticalAlignment.Bottom
listaAvisos.HorizontalAlignment = Enum.HorizontalAlignment.Center

local contadorAviso = 0
local function mostrarAviso(texto: string, cor: Color3)
	contadorAviso += 1
	local f = Instance.new("Frame")
	f.Size = UDim2.fromOffset(540, 40)
	f.BackgroundColor3 = COR_FUNDO
	f.BackgroundTransparency = 0.15
	f.LayoutOrder = contadorAviso
	cantos(f, 10)
	borda(f, cor, 2)
	rotulo(f, { Size = UDim2.new(1, -16, 1, -8), Position = UDim2.fromOffset(8, 4), Text = texto, TextColor3 = cor })
	f.Parent = pilhaAvisos
	local filhos = pilhaAvisos:GetChildren()
	if #filhos > 5 then
		for _, filho in filhos do
			if filho:IsA("Frame") then
				filho:Destroy()
				break
			end
		end
	end
	task.delay(4, function()
		f:Destroy()
	end)
end
ev("Aviso").OnClientEvent:Connect(mostrarAviso)
avisoLocal = mostrarAviso

local faixa = rotulo(tela, {
	AnchorPoint = Vector2.new(0.5, 0),
	Position = UDim2.new(0.5, 0, 0, 120),
	Size = UDim2.fromOffset(760, 52),
	Text = "",
	Visible = false,
	TextStrokeTransparency = 0,
})
local idFaixa = 0
ev("Anuncio").OnClientEvent:Connect(function(texto: string, cor: Color3, tipo: string?)
	-- a tela de Configurações deixa esconder anúncios por raridade
	if tipo and estado and estado.ajustes and estado.ajustes.ocultar[tipo] then
		return
	end
	idFaixa += 1
	local meu = idFaixa
	faixa.Text = texto
	faixa.TextColor3 = cor
	faixa.Visible = true
	faixa.TextTransparency = 1
	TweenService:Create(faixa, TweenInfo.new(0.3), { TextTransparency = 0 }):Play()
	task.delay(5, function()
		if meu == idFaixa then
			faixa.Visible = false
		end
	end)
end)

------------------------------------------------------------------------
-- Cartão "Você pegou!" — limpo, no estilo dos jogos de pet de sucesso:
-- a Mistureba em 3D balançando, um selo com a raridade, o nome grande e UMA linha
-- com renda e chance. Os prêmios extras (nova na Misturedex, mutação...) viram
-- etiquetinhas no próprio cartão em vez de vários avisos espalhados pela tela.
-- Toque no cartão para fechar.
------------------------------------------------------------------------
-- (fica dentro de um bloco "do": o HUD tem tantas variáveis que o Luau fica sem espaço)
local tocar: (tom: number, volume: number) -> ()
local festa: (nivel: number, cor: Color3) -> ()
do
	local Modelos = require(ReplicatedStorage.Shared:WaitForChild("Modelos"))
	local RunService = game:GetService("RunService")

	local LARGURA_GANHOU = 320
	local cartaoGanhou = Instance.new("TextButton")
	cartaoGanhou.Text = ""
	cartaoGanhou.AutoButtonColor = false
	cartaoGanhou.AnchorPoint = Vector2.new(0.5, 0.5)
	cartaoGanhou.Position = UDim2.fromScale(0.5, 0.45)
	cartaoGanhou.Size = UDim2.fromOffset(LARGURA_GANHOU, 306)
	cartaoGanhou.BackgroundColor3 = COR_FUNDO
	cartaoGanhou.BackgroundTransparency = 0.05
	cartaoGanhou.Visible = false
	cartaoGanhou.ZIndex = 2
	cantos(cartaoGanhou, 26)
	local bordaGanhou = Instance.new("UIStroke")
	bordaGanhou.Thickness = 4
	bordaGanhou.ApplyStrokeMode = Enum.ApplyStrokeMode.Border
	bordaGanhou.Parent = cartaoGanhou
	local fundoGanhou = Instance.new("UIGradient")
	fundoGanhou.Rotation = 90
	fundoGanhou.Parent = cartaoGanhou
	local escalaGanhou = Instance.new("UIScale")
	escalaGanhou.Parent = cartaoGanhou
	cartaoGanhou.Parent = tela

	-- brilho redondo atrás do bicho
	local haloGanhou = Instance.new("Frame")
	haloGanhou.AnchorPoint = Vector2.new(0.5, 0.5)
	haloGanhou.Position = UDim2.new(0.5, 0, 0, 128)
	haloGanhou.Size = UDim2.fromOffset(190, 190)
	haloGanhou.BackgroundTransparency = 0.78
	haloGanhou.BorderSizePixel = 0
	haloGanhou.ZIndex = 2
	cantos(haloGanhou, 95)
	haloGanhou.Parent = cartaoGanhou

	local vpGanhou = Instance.new("ViewportFrame")
	vpGanhou.AnchorPoint = Vector2.new(0.5, 0.5)
	vpGanhou.Position = UDim2.new(0.5, 0, 0, 128)
	vpGanhou.Size = UDim2.fromOffset(240, 200)
	vpGanhou.BackgroundTransparency = 1
	vpGanhou.Ambient = Color3.fromRGB(190, 190, 205)
	vpGanhou.LightColor = Color3.new(1, 1, 1)
	vpGanhou.LightDirection = Vector3.new(-1, -1.5, -1)
	vpGanhou.ZIndex = 3
	vpGanhou.Parent = cartaoGanhou
	local camGanhou = Instance.new("Camera")
	camGanhou.FieldOfView = 40
	camGanhou.Parent = vpGanhou
	vpGanhou.CurrentCamera = camGanhou

	-- selo com a raridade, meio para fora do cartão
	local seloGanhou = Instance.new("Frame")
	seloGanhou.AnchorPoint = Vector2.new(0.5, 0.5)
	seloGanhou.Position = UDim2.fromScale(0.5, 0)
	seloGanhou.Size = UDim2.fromOffset(200, 36)
	seloGanhou.ZIndex = 4
	cantos(seloGanhou, 18)
	borda(seloGanhou, Color3.new(1, 1, 1), 2)
	seloGanhou.Parent = cartaoGanhou
	local seloTexto = rotulo(seloGanhou, {
		Size = UDim2.new(1, -20, 1, -8),
		Position = UDim2.fromOffset(10, 4),
		Text = "",
		TextStrokeTransparency = 0.5,
		ZIndex = 5,
	})

	local ganhouNome = rotulo(cartaoGanhou, {
		Size = UDim2.new(1, -28, 0, 42),
		Position = UDim2.fromOffset(14, 230),
		Text = "",
		TextStrokeTransparency = 0.2,
		ZIndex = 4,
	})
	-- De Lendária para cima o nome vem na cor da raridade, com um brilho passando (dopamina!)
	local brilhoNome = Instance.new("UIGradient")
	brilhoNome.Enabled = false
	brilhoNome.Parent = ganhouNome
	local escalaNome = Instance.new("UIScale")
	escalaNome.Parent = ganhouNome
	local ganhouInfo = rotulo(cartaoGanhou, {
		Size = UDim2.new(1, -40, 0, 24),
		Position = UDim2.fromOffset(20, 274),
		Text = "",
		RichText = true,
		TextStrokeTransparency = 0.5,
		ZIndex = 4,
	})
	local escalaInfo = Instance.new("UIScale")
	escalaInfo.Parent = ganhouInfo
	local chipsGanhou = Instance.new("Frame")
	chipsGanhou.BackgroundTransparency = 1
	chipsGanhou.Size = UDim2.new(1, -20, 0, 26)
	chipsGanhou.Position = UDim2.fromOffset(10, 304)
	chipsGanhou.ZIndex = 4
	chipsGanhou.Parent = cartaoGanhou
	local listaChips = Instance.new("UIListLayout")
	listaChips.FillDirection = Enum.FillDirection.Horizontal
	listaChips.HorizontalAlignment = Enum.HorizontalAlignment.Center
	listaChips.Padding = UDim.new(0, 6)
	listaChips.SortOrder = Enum.SortOrder.LayoutOrder
	listaChips.Parent = chipsGanhou

	local idGanhou = 0
	local giroGanhou: RBXScriptConnection? = nil
	local modeloGanhou: Model? = nil
	local mostradoEm, nivelMostrado = 0, 0

	local function limparModeloGanhou()
		if giroGanhou then
			giroGanhou:Disconnect()
			giroGanhou = nil
		end
		if modeloGanhou then
			modeloGanhou:Destroy()
			modeloGanhou = nil
		end
	end

	local function fecharGanhou()
		idGanhou += 1
		local meu = idGanhou
		TweenService
			:Create(escalaGanhou, TweenInfo.new(0.18, Enum.EasingStyle.Quad, Enum.EasingDirection.In), { Scale = 0.4 })
			:Play()
		task.delay(0.18, function()
			if meu == idGanhou then
				cartaoGanhou.Visible = false
				limparModeloGanhou()
			end
		end)
	end
	cartaoGanhou.Activated:Connect(fecharGanhou)

	-- Efeitos de chocar: som que sobe de tom, raios girando e confete.
	-- Só das Épicas para cima tem festa; as comuns aparecem e somem sem barulho visual.
	function tocar(tom: number, volume: number)
		if estado and estado.ajustes and estado.ajustes.som == false then
			return
		end
		local som = Instance.new("Sound")
		som.SoundId = "rbxasset://sounds/electronicpingshort.wav"
		som.PlaybackSpeed = tom
		som.Volume = volume
		som.Parent = tela
		som:Play()
		som.Ended:Once(function()
			som:Destroy()
		end)
	end

	-- Sons da biblioteca do Roblox (APM e Pro Sound Effects, livres para qualquer jogo)
	local SOM_BRILHO = "rbxassetid://9116395089"
	local SOM_VITORIA = "rbxassetid://1836954427"
	local function tocarId(id: string, volume: number)
		if estado and estado.ajustes and estado.ajustes.som == false then
			return
		end
		local som = Instance.new("Sound")
		som.SoundId = id
		som.Volume = volume
		som.Parent = tela
		som:Play()
		som.Ended:Once(function()
			som:Destroy()
		end)
		task.delay(10, function()
			som:Destroy()
		end)
	end

	local camadaFesta = Instance.new("Frame")
	camadaFesta.Size = UDim2.fromScale(1, 1)
	camadaFesta.BackgroundTransparency = 1
	camadaFesta.ZIndex = 0
	camadaFesta.Parent = tela

	function festa(nivel: number, cor: Color3)
		local leve = estado and estado.ajustes and estado.ajustes.leve
		-- som: uma nota por nível, subindo
		task.spawn(function()
			for i = 1, math.min(nivel, 5) do
				tocar(0.8 + i * 0.18, 0.3 + nivel * 0.04)
				task.wait(0.08)
			end
		end)
		tocarId(SOM_BRILHO, 0.25 + nivel * 0.07)
		if nivel >= 4 then
			tocarId(SOM_VITORIA, 0.45)
		end
		if leve or nivel < 3 then
			return
		end
		local centro = cartaoGanhou.Position
		-- raios girando atrás do cartão (Lendária para cima)
		if nivel >= 4 then
			local raios = Instance.new("Frame")
			raios.AnchorPoint = Vector2.new(0.5, 0.5)
			raios.Position = centro
			raios.Size = UDim2.fromOffset(10, 10)
			raios.BackgroundTransparency = 1
			raios.Parent = camadaFesta
			for i = 1, 6 do
				local r = Instance.new("Frame")
				r.AnchorPoint = Vector2.new(0.5, 0.5)
				r.Position = UDim2.fromScale(0.5, 0.5)
				r.Size = UDim2.fromOffset(900, 40)
				r.Rotation = i * 30
				r.BackgroundColor3 = cor
				r.BackgroundTransparency = 0.7
				r.BorderSizePixel = 0
				local g = Instance.new("UIGradient")
				g.Transparency = NumberSequence.new({
					NumberSequenceKeypoint.new(0, 1),
					NumberSequenceKeypoint.new(0.5, 0),
					NumberSequenceKeypoint.new(1, 1),
				})
				g.Parent = r
				r.Parent = raios
			end
			local duracao = 2.4 + nivel * 0.3
			TweenService:Create(raios, TweenInfo.new(duracao, Enum.EasingStyle.Linear), { Rotation = 90 }):Play()
			task.delay(duracao, function()
				raios:Destroy()
			end)
		end
		-- confete (Épica para cima)
		local cores = { cor, COR_AMARELO, Color3.new(1, 1, 1) }
		for _ = 1, 4 + nivel * 3 do
			local p = Instance.new("Frame")
			p.AnchorPoint = Vector2.new(0.5, 0.5)
			p.Position = centro
			local lado = math.random(8, 14)
			p.Size = UDim2.fromOffset(lado, lado * 0.6)
			p.Rotation = math.random(0, 360)
			p.BackgroundColor3 = cores[math.random(1, #cores)]
			p.BorderSizePixel = 0
			p.Parent = camadaFesta
			local angulo = math.random() * math.pi * 2
			local dist = math.random(200, 280 + nivel * 40)
			local destino = centro + UDim2.fromOffset(math.cos(angulo) * dist, math.sin(angulo) * dist + 100)
			local t = 0.9 + math.random() * 0.6
			TweenService:Create(p, TweenInfo.new(t, Enum.EasingStyle.Quad, Enum.EasingDirection.Out), {
				Position = destino,
				Rotation = p.Rotation + math.random(-360, 360),
				BackgroundTransparency = 1,
			}):Play()
			task.delay(t, function()
				p:Destroy()
			end)
		end
	end

	local function chip(texto: string, cor: Color3, ordem: number)
		local c = rotulo(chipsGanhou, {
			Size = UDim2.fromOffset(0, 24),
			AutomaticSize = Enum.AutomaticSize.X,
			TextScaled = false,
			TextSize = 15,
			Text = texto,
			TextColor3 = Color3.new(1, 1, 1),
			TextStrokeTransparency = 0.5,
			BackgroundTransparency = 0,
			BackgroundColor3 = cor:Lerp(Color3.new(0, 0, 0), 0.45),
			LayoutOrder = ordem,
			ZIndex = 5,
		})
		cantos(c, 12)
		borda(c, cor, 2)
		local pad = Instance.new("UIPadding")
		pad.PaddingLeft = UDim.new(0, 10)
		pad.PaddingRight = UDim.new(0, 10)
		pad.Parent = c
	end

	local function mostrarGanhou(id: string, extras: any)
		local def = Config.PorId[id]
		if not def then
			return
		end
		local info = Config.Raridades[def.raridade]
		local mut = def.mutacao and Config.MutacaoPorId[def.mutacao]
		local nivel = (table.find(Config.OrdemRaridades, def.raridade) or 1) + (if mut then 1 else 0)
		-- várias de uma vez (fundir tudo, presentes): não troca uma rara por uma comum na sua cara
		if cartaoGanhou.Visible and os.clock() - mostradoEm < 1 and nivel < nivelMostrado then
			return
		end
		mostradoEm, nivelMostrado = os.clock(), nivel
		idGanhou += 1
		local meu = idGanhou
		local cor = if mut then mut.cor else info.cor

		seloGanhou.BackgroundColor3 = info.cor:Lerp(Color3.new(0, 0, 0), 0.15)
		seloTexto.Text = if mut then string.upper(info.nome .. " · " .. mut.nome) else string.upper(info.nome)
		ganhouNome.Text = def.nome
		local nomeRaro = (table.find(Config.OrdemRaridades, def.raridade) or 1) >= 4
		ganhouNome.TextColor3 = Color3.new(1, 1, 1)
		brilhoNome.Enabled = nomeRaro
		if nomeRaro then
			brilhoNome.Color = ColorSequence.new({
				ColorSequenceKeypoint.new(0, info.cor),
				ColorSequenceKeypoint.new(0.45, info.cor),
				ColorSequenceKeypoint.new(0.5, info.cor:Lerp(Color3.new(1, 1, 1), 0.75)),
				ColorSequenceKeypoint.new(0.55, info.cor),
				ColorSequenceKeypoint.new(1, info.cor),
			})
			escalaNome.Scale = 1.35
			TweenService:Create(escalaNome, TweenInfo.new(0.5, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
		else
			escalaNome.Scale = 1
		end
		local function textoInfo(chance: string): string
			return string.format(
				'<font color="#%s">+%s/s</font>     <font color="#%s">%s</font>',
				COR_VERDE:ToHex(),
				Util.numero(def.renda),
				Util.corUmEm(id):ToHex(),
				chance
			)
		end
		ganhouInfo.Text = textoInfo(Util.textoUmEm(id))
		-- Épica para cima: a chance "conta" de 1 até o valor real e dá um pulo (suspense!)
		local alvoChance = Util.umEm(id)
		if alvoChance and alvoChance >= 100 and nivel >= 3 then
			task.spawn(function()
				local passos = 16
				for k = 1, passos do
					if meu ~= idGanhou then
						return
					end
					ganhouInfo.Text = textoInfo("1 em " .. Util.numero(math.floor(alvoChance ^ (k / passos))))
					task.wait(0.035)
				end
				ganhouInfo.Text = textoInfo(Util.textoUmEm(id) .. "!")
				escalaInfo.Scale = 1.4
				TweenService:Create(escalaInfo, TweenInfo.new(0.4, Enum.EasingStyle.Back), { Scale = 1 }):Play()
				tocar(2, 0.4)
			end)
		else
			escalaInfo.Scale = 1
		end
		bordaGanhou.Color = cor
		haloGanhou.BackgroundColor3 = cor
		fundoGanhou.Color = ColorSequence.new(COR_FUNDO:Lerp(cor, 0.22), COR_FUNDO)

		-- etiquetas de prêmio (no máximo 3)
		for _, c in chipsGanhou:GetChildren() do
			if c:IsA("TextLabel") then
				c:Destroy()
			end
		end
		local n = 0
		if type(extras) == "table" then
			for _, extra in extras do
				if
					n < 3
					and type(extra) == "table"
					and type(extra.texto) == "string"
					and typeof(extra.cor) == "Color3"
				then
					n += 1
					chip(extra.texto, extra.cor, n)
				end
			end
		end
		chipsGanhou.Visible = n > 0
		cartaoGanhou.Size = UDim2.fromOffset(LARGURA_GANHOU, if n > 0 then 340 else 308)

		-- a Mistureba em 3D, balançando de um lado para o outro
		limparModeloGanhou()
		local ok, modelo = pcall(Modelos.modelo, id)
		if ok and modelo then
			for _, d in modelo:GetDescendants() do
				if d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Light") or d:IsA("Sound") then
					d:Destroy()
				end
			end
			modelo:PivotTo(CFrame.new())
			modelo.Parent = vpGanhou
			modeloGanhou = modelo
			local caixaCf, caixa = modelo:GetBoundingBox()
			local centro = caixaCf.Position
			local raio = caixa.Magnitude / 2
			local distancia = raio / math.tan(math.rad(20)) * 0.78
			local inicio = os.clock()
			giroGanhou = RunService.RenderStepped:Connect(function()
				local t = os.clock() - inicio
				if brilhoNome.Enabled then
					brilhoNome.Offset = Vector2.new((t * 0.9) % 2 - 1, 0)
				end
				local chegada = 1 - (1 - math.min(t / 0.4, 1)) ^ 3
				local ang = math.pi + math.sin(t * 1.3) * 0.65
				local d = distancia * (1.6 - 0.6 * chegada)
				camGanhou.CFrame =
					CFrame.lookAt(centro + Vector3.new(math.sin(ang) * d, raio * 0.3, math.cos(ang) * d), centro)
			end)
		end

		cartaoGanhou.Visible = true
		escalaGanhou.Scale = 0.4
		TweenService:Create(escalaGanhou, TweenInfo.new(0.35, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		festa(nivel, cor)
		task.delay(2.2 + nivel * 0.35, function()
			if meu == idGanhou then
				fecharGanhou()
			end
		end)
	end

	ev("Chocou").OnClientEvent:Connect(function(id: any, extras: any)
		if type(id) ~= "string" then
			return
		end
		local def = Config.PorId[id]
		if not def then
			return
		end
		local nivelBase = table.find(Config.OrdemRaridades, def.raridade) or 1
		task.spawn(function()
			-- Lendária+ tem a revelação em tela cheia (Visual.client): o cartão vem depois dela
			if nivelBase >= 4 then
				task.wait(0.3)
				local telas = jogador:WaitForChild("PlayerGui")
				local limite = os.clock() + 12
				while telas:FindFirstChild("Revelacao") and os.clock() < limite do
					task.wait(0.1)
				end
			end
			mostrarGanhou(id, extras)
		end)
	end)
end

------------------------------------------------------------------------
-- Comemorações (dopamina!): chuva de moedas nos ganhos grandes e cartão grande
-- para conquistas (marco da Misturedex, Coleção Brilhante, prêmio do dia).
-- Tudo some sozinho em poucos segundos; fica dentro de "do" por causa do limite do Luau.
------------------------------------------------------------------------
do
	local telaFesta = Instance.new("ScreenGui")
	telaFesta.Name = "Comemorar"
	telaFesta.ResetOnSpawn = false
	telaFesta.IgnoreGuiInset = tela.IgnoreGuiInset
	telaFesta.DisplayOrder = 95
	telaFesta.Parent = jogador:WaitForChild("PlayerGui")

	-- moedinhas saem do meio da tela e voam até o contador lá em cima, cada uma com um "plim"
	local chuvaAte = 0
	chuvaMoedas = function(ganho: number, renda: number)
		local leve = estado and estado.ajustes and estado.ajustes.leve
		if leve or os.clock() < chuvaAte then
			return
		end
		chuvaAte = os.clock() + 0.8
		local vezes = ganho / math.max(renda, 1)
		local quantas = math.clamp(math.floor(4 + math.log(math.max(vezes, 1), 2) * 1.5), 5, 16)
		local tamanhoTela = telaFesta.AbsoluteSize
		local alvo = moeda.AbsolutePosition + moeda.AbsoluteSize / 2
		for i = 1, quantas do
			task.delay(i * 0.045, function()
				local m = Instance.new("Frame")
				m.AnchorPoint = Vector2.new(0.5, 0.5)
				m.Size = UDim2.fromOffset(30, 30)
				m.BackgroundColor3 = Color3.fromRGB(255, 205, 50)
				m.BorderSizePixel = 0
				local c = Instance.new("UICorner")
				c.CornerRadius = UDim.new(0.5, 0)
				c.Parent = m
				local b = Instance.new("UIStroke")
				b.Color = Color3.fromRGB(190, 110, 10)
				b.Thickness = 3
				b.Parent = m
				if
					icone(m, "moeda", { Size = UDim2.fromScale(1.3, 1.3), Position = UDim2.fromScale(-0.15, -0.15) })
				then
					m.BackgroundTransparency = 1
					b.Enabled = false
				end
				local inicio =
					Vector2.new(tamanhoTela.X / 2 + math.random(-140, 140), tamanhoTela.Y * 0.55 + math.random(-60, 60))
				m.Position = UDim2.fromOffset(inicio.X, inicio.Y)
				m.Parent = telaFesta
				-- primeiro "pula" para cima, depois voa até o contador
				local pulo = inicio + Vector2.new(math.random(-60, 60), -math.random(40, 90))
				local subida = TweenService:Create(
					m,
					TweenInfo.new(0.22, Enum.EasingStyle.Quad, Enum.EasingDirection.Out),
					{ Position = UDim2.fromOffset(pulo.X, pulo.Y) }
				)
				subida:Play()
				subida.Completed:Wait()
				local voo = TweenService:Create(
					m,
					TweenInfo.new(0.45 + math.random() * 0.15, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
					{ Position = UDim2.fromOffset(alvo.X, alvo.Y), Size = UDim2.fromOffset(18, 18) }
				)
				voo:Play()
				voo.Completed:Wait()
				m:Destroy()
				tocar(1.2 + i * 0.05, 0.18)
				escalaMoedas.Scale = 1.15
				TweenService:Create(escalaMoedas, TweenInfo.new(0.15), { Scale = 1 }):Play()
			end)
		end
	end

	-- cartão grande de conquista
	local cartaoConquista = Instance.new("Frame")
	cartaoConquista.AnchorPoint = Vector2.new(0.5, 0.5)
	cartaoConquista.Position = UDim2.fromScale(0.5, 0.3)
	cartaoConquista.Size = UDim2.fromOffset(440, 150)
	cartaoConquista.BackgroundColor3 = COR_FUNDO
	cartaoConquista.Visible = false
	cantos(cartaoConquista, 24)
	borda(cartaoConquista, COR_AMARELO, 4)
	local bordaCartao = cartaoConquista:FindFirstChildOfClass("UIStroke") :: UIStroke
	local escalaCartao = Instance.new("UIScale")
	escalaCartao.Parent = cartaoConquista
	cartaoConquista.Parent = tela
	local titulo = rotulo(cartaoConquista, {
		Size = UDim2.new(1, -24, 0, 52),
		Position = UDim2.fromOffset(12, 12),
		Text = "",
		TextStrokeTransparency = 0.2,
	})
	local brilhoTitulo = Instance.new("UIGradient")
	brilhoTitulo.Parent = titulo
	local texto = rotulo(cartaoConquista, {
		Size = UDim2.new(1, -30, 0, 30),
		Position = UDim2.fromOffset(15, 68),
		Text = "",
		TextWrapped = true,
	})
	local dias = Instance.new("Frame")
	dias.BackgroundTransparency = 1
	dias.Size = UDim2.new(1, -30, 0, 34)
	dias.Position = UDim2.fromOffset(15, 106)
	dias.Parent = cartaoConquista
	local listaDias = Instance.new("UIListLayout")
	listaDias.FillDirection = Enum.FillDirection.Horizontal
	listaDias.HorizontalAlignment = Enum.HorizontalAlignment.Center
	listaDias.Padding = UDim.new(0, 8)
	listaDias.SortOrder = Enum.SortOrder.LayoutOrder
	listaDias.Parent = dias

	local idCartao = 0
	local inicioBrilho = 0
	local conexaoBrilho: RBXScriptConnection? = nil
	ev("Celebrar").OnClientEvent:Connect(function(dados: any)
		if type(dados) ~= "table" or type(dados.titulo) ~= "string" or type(dados.texto) ~= "string" then
			return
		end
		local cor = if typeof(dados.cor) == "Color3" then dados.cor else COR_AMARELO
		local nivel = if type(dados.nivel) == "number" then math.clamp(dados.nivel, 1, 6) else 4
		idCartao += 1
		local meu = idCartao
		titulo.Text = dados.titulo
		titulo.TextColor3 = Color3.new(1, 1, 1)
		brilhoTitulo.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, cor),
			ColorSequenceKeypoint.new(0.45, cor),
			ColorSequenceKeypoint.new(0.5, cor:Lerp(Color3.new(1, 1, 1), 0.8)),
			ColorSequenceKeypoint.new(0.55, cor),
			ColorSequenceKeypoint.new(1, cor),
		})
		texto.Text = dados.texto
		bordaCartao.Color = cor
		-- bolinhas dos dias seguidos (prêmio do dia)
		limpar(dias)
		local temDias = type(dados.dia) == "number" and type(dados.total) == "number"
		dias.Visible = temDias
		cartaoConquista.Size = UDim2.fromOffset(440, if temDias then 150 else 110)
		if temDias then
			for d = 1, math.min(dados.total, 10) do
				local bola = rotulo(dias, {
					Size = UDim2.fromOffset(34, 34),
					Text = tostring(d),
					LayoutOrder = d,
					BackgroundTransparency = 0,
					BackgroundColor3 = if d < dados.dia
						then cor:Lerp(Color3.new(0, 0, 0), 0.35)
						elseif d == dados.dia then cor
						else COR_CARTAO,
					TextColor3 = if d <= dados.dia then Color3.new(1, 1, 1) else Color3.fromRGB(150, 150, 180),
				})
				cantos(bola, 17)
				if d == dados.dia then
					borda(bola, Color3.new(1, 1, 1), 3)
					local pulo = Instance.new("UIScale")
					pulo.Scale = 1.6
					pulo.Parent = bola
					TweenService:Create(pulo, TweenInfo.new(0.6, Enum.EasingStyle.Elastic), { Scale = 1.15 }):Play()
				end
			end
		end
		cartaoConquista.Visible = true
		escalaCartao.Scale = 0.3
		TweenService:Create(escalaCartao, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
		festa(nivel, cor)
		inicioBrilho = os.clock()
		if not conexaoBrilho then
			conexaoBrilho = game:GetService("RunService").RenderStepped:Connect(function()
				brilhoTitulo.Offset = Vector2.new(((os.clock() - inicioBrilho) * 0.9) % 2 - 1, 0)
			end)
		end
		task.delay(3.4, function()
			if meu ~= idCartao then
				return
			end
			local some = TweenService:Create(
				escalaCartao,
				TweenInfo.new(0.2, Enum.EasingStyle.Quad, Enum.EasingDirection.In),
				{ Scale = 0.3 }
			)
			some:Play()
			some.Completed:Wait()
			if meu == idCartao then
				cartaoConquista.Visible = false
				if conexaoBrilho then
					conexaoBrilho:Disconnect()
					conexaoBrilho = nil
				end
			end
		end)
	end)
end

------------------------------------------------------------------------
-- Painel: Roleta grátis (um giro a cada 10 minutos jogando, chances na tela)
------------------------------------------------------------------------
local COR_ROLETA = Color3.fromRGB(255, 90, 160)
local painelRoleta, rolagemRoleta = novoPainel("Roleta grátis", COR_ROLETA)
local LARGURA_CARTA, PASSO_CARTA = 120, 130
local DURACAO_GIRO = 4

local janela = Instance.new("Frame")
janela.Size = UDim2.new(1, -16, 0, 150)
janela.Position = UDim2.fromOffset(4, 4)
janela.BackgroundColor3 = Color3.fromRGB(25, 22, 45)
janela.ClipsDescendants = true
cantos(janela, 14)
borda(janela, COR_ROLETA, 3)
janela.Parent = rolagemRoleta

local fita = Instance.new("Frame")
fita.BackgroundTransparency = 1
fita.Size = UDim2.new(0, 0, 1, -20)
fita.Position = UDim2.new(0.5, -LARGURA_CARTA / 2, 0, 10)
fita.Parent = janela

-- setinha no meio que mostra o prêmio
local marcador = Instance.new("Frame")
marcador.AnchorPoint = Vector2.new(0.5, 0)
marcador.Position = UDim2.fromScale(0.5, 0)
marcador.Size = UDim2.new(0, 6, 1, 0)
marcador.BackgroundColor3 = COR_AMARELO
marcador.BorderSizePixel = 0
marcador.ZIndex = 5
marcador.Parent = janela

local function cartaPremio(i: number, premio: Config.PremioRoleta)
	local c = Instance.new("Frame")
	c.Size = UDim2.new(0, LARGURA_CARTA, 1, 0)
	c.Position = UDim2.fromOffset((i - 1) * PASSO_CARTA, 0)
	c.BackgroundColor3 = premio.cor:Lerp(Color3.new(0, 0, 0), 0.35)
	cantos(c, 12)
	borda(c, premio.cor, 3)
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(Color3.new(1, 1, 1), Color3.fromRGB(170, 170, 170))
	g.Parent = c
	rotulo(c, {
		Size = UDim2.new(1, -10, 0, 50),
		Position = UDim2.fromOffset(5, 10),
		Text = if premio.ovo then "OVO" else "$",
		TextColor3 = premio.cor,
	})
	rotulo(c, {
		Size = UDim2.new(1, -10, 0, 54),
		Position = UDim2.fromOffset(5, 62),
		Text = premio.nome,
		TextWrapped = true,
	})
	c.Parent = fita
end

local function montarFita(premios: { number })
	limpar(fita)
	for i, idx in premios do
		cartaPremio(i, Config.Roleta.premios[idx])
	end
end

local function premioAleatorio(): number
	local total = 0
	for _, p in Config.Roleta.premios do
		total += p.peso
	end
	local alvo = math.random() * total
	for i, p in Config.Roleta.premios do
		alvo -= p.peso
		if alvo <= 0 then
			return i
		end
	end
	return 1
end

-- fita parada mostrando os prêmios
do
	local inicial = {}
	for i = 1, #Config.Roleta.premios do
		inicial[i] = i
	end
	montarFita(inicial)
	fita.Position = UDim2.new(0.5, -LARGURA_CARTA / 2 - PASSO_CARTA * 2, 0, 10)
end

local botaoGirar = botao(rolagemRoleta, "GIRAR!", COR_ROLETA, {
	Size = UDim2.fromOffset(260, 64),
	Position = UDim2.new(0.5, -130, 0, 166),
})

local chancesRoleta = {}
do
	local total = 0
	for _, p in Config.Roleta.premios do
		total += p.peso
	end
	for _, p in Config.Roleta.premios do
		table.insert(
			chancesRoleta,
			string.format('<font color="#%s">%s %s%%</font>', p.cor:ToHex(), p.nome, Util.numero(p.peso / total * 100))
		)
	end
end
rotulo(rolagemRoleta, {
	Size = UDim2.new(1, -16, 0, 120),
	Position = UDim2.fromOffset(8, 244),
	Text = "Chances: "
		.. table.concat(chancesRoleta, " · ")
		.. "\nUm giro grátis a cada 10 minutos jogando (menos com a Roleta Rápida).",
	RichText = true,
	TextWrapped = true,
	TextScaled = false,
	TextSize = 20,
	TextYAlignment = Enum.TextYAlignment.Top,
})

local girando = false
botaoGirar.MouseButton1Click:Connect(function()
	if girando or not estado or workspace:GetServerTimeNow() < estado.roletaEm then
		return
	end
	ev("GirarRoleta"):FireServer()
end)

ev("Roleta").OnClientEvent:Connect(function(escolhido: number)
	girando = true
	if not painelRoleta.Visible then
		abrir(painelRoleta)
	end
	local cartas = {}
	local alvo = 34
	for i = 1, alvo + 4 do
		cartas[i] = if i == alvo then escolhido else premioAleatorio()
	end
	montarFita(cartas)
	fita.Position = UDim2.new(0.5, -LARGURA_CARTA / 2, 0, 10)
	local final = -LARGURA_CARTA / 2
		- (alvo - 1) * PASSO_CARTA
		+ math.random(-LARGURA_CARTA * 0.35, LARGURA_CARTA * 0.35)
	local giro = TweenService:Create(
		fita,
		TweenInfo.new(DURACAO_GIRO, Enum.EasingStyle.Quint, Enum.EasingDirection.Out),
		{ Position = UDim2.new(0.5, final, 0, 10) }
	)
	giro:Play()
	-- "tic" cada vez que uma carta passa pela setinha, ficando mais grave no fim
	local ultima = 0
	local conexao
	conexao = game:GetService("RunService").RenderStepped:Connect(function()
		local x = -fita.Position.X.Offset - LARGURA_CARTA / 2
		local atual = math.floor(x / PASSO_CARTA + 0.5)
		if atual ~= ultima then
			ultima = atual
			tocar(1.7 - math.clamp(atual / alvo, 0, 1) * 0.6, 0.25)
		end
	end)
	giro.Completed:Once(function()
		conexao:Disconnect()
		local premio = Config.Roleta.premios[escolhido]
		marcador.BackgroundColor3 = premio.cor
		TweenService:Create(marcador, TweenInfo.new(0.6), { BackgroundColor3 = COR_AMARELO }):Play()
		if premio.segundos then
			-- ovo já ganha a festa do cartão de chocar; moedas ganham a festa aqui
			festa(if premio.segundos >= 600 then 5 elseif premio.segundos >= 180 then 4 else 3, premio.cor)
		end
		task.delay(0.6, function()
			girando = false
		end)
	end)
end)

------------------------------------------------------------------------
-- Troca entre jogadores (o servidor confere tudo; aqui é só a tela)
------------------------------------------------------------------------
type TrocaTela = {
	com: string,
	minhasVagas: { string },
	minhas: { string },
	deles: { string },
	rendaMinha: number,
	rendaDeles: number,
	euAceitei: boolean,
	elesAceitaram: boolean,
	faltam: number?,
}

-- Lista de jogadores para pedir troca
local painelJogadores, rolagemJogadores = novoPainel("Trocar com quem?", COR_TROCA)
lista(rolagemJogadores)
local function desenharJogadores()
	limpar(rolagemJogadores)
	local n = 0
	for _, p in Players:GetPlayers() do
		if p ~= jogador then
			n += 1
			local c = cartao(rolagemJogadores, 70, n)
			rotulo(c, {
				Size = UDim2.new(1, -230, 0, 40),
				Position = UDim2.fromOffset(14, 15),
				Text = p.DisplayName,
				TextXAlignment = Enum.TextXAlignment.Left,
			})
			local b = botao(c, "Pedir troca", COR_TROCA, {
				Size = UDim2.fromOffset(190, 52),
				Position = UDim2.new(1, -200, 0, 9),
			})
			b.MouseButton1Click:Connect(function()
				ev("PedirTroca"):FireServer(p)
				painelJogadores.Visible = false
				painelAberto = nil
			end)
		end
	end
	if n == 0 then
		local c = cartao(rolagemJogadores, 70, 1)
		rotulo(c, {
			Size = UDim2.new(1, -28, 1, -16),
			Position = UDim2.fromOffset(14, 8),
			Text = "Ninguém mais no servidor ainda. Chame um amigo!",
			TextWrapped = true,
		})
	end
end
Players.PlayerAdded:Connect(function()
	if painelJogadores.Visible then
		desenharJogadores()
	end
end)
Players.PlayerRemoving:Connect(function()
	task.defer(function()
		if painelJogadores.Visible then
			desenharJogadores()
		end
	end)
end)

-- Pedido que chega de outro jogador
local cartaoPedido = Instance.new("Frame")
cartaoPedido.AnchorPoint = Vector2.new(0.5, 0)
cartaoPedido.Position = UDim2.new(0.5, 0, 0, 90)
cartaoPedido.Size = UDim2.fromOffset(440, 120)
cartaoPedido.BackgroundColor3 = COR_FUNDO
cartaoPedido.Visible = false
cartaoPedido.ZIndex = 20
cantos(cartaoPedido, 16)
borda(cartaoPedido, COR_TROCA, 4)
cartaoPedido.Parent = tela
local textoPedido = rotulo(cartaoPedido, {
	Size = UDim2.new(1, -20, 0, 44),
	Position = UDim2.fromOffset(10, 6),
	ZIndex = 21,
})
local aceitarPedido = botao(cartaoPedido, "Ver troca", COR_VERDE, {
	Size = UDim2.fromOffset(200, 54),
	Position = UDim2.fromOffset(12, 58),
	ZIndex = 21,
})
local recusarPedido = botao(cartaoPedido, "Agora não", COR_VERMELHO, {
	Size = UDim2.fromOffset(200, 54),
	Position = UDim2.new(1, -212, 0, 58),
	ZIndex = 21,
})
local pedidoDe: Player? = nil
local idPedido = 0
ev("PedidoTroca").OnClientEvent:Connect(function(de: Player)
	pedidoDe = de
	idPedido += 1
	local meu = idPedido
	textoPedido.Text = de.DisplayName .. " quer trocar Misturebas com você!"
	cartaoPedido.Visible = true
	tocar(1.4, 0.4)
	task.delay(20, function()
		if meu == idPedido then
			cartaoPedido.Visible = false
		end
	end)
end)
aceitarPedido.MouseButton1Click:Connect(function()
	if pedidoDe then
		ev("ResponderTroca"):FireServer(pedidoDe, true)
	end
	pedidoDe = nil
	cartaoPedido.Visible = false
end)
recusarPedido.MouseButton1Click:Connect(function()
	if pedidoDe then
		ev("ResponderTroca"):FireServer(pedidoDe, false)
	end
	pedidoDe = nil
	cartaoPedido.Visible = false
end)

-- Janela da troca
local painelTroca, rolagemTrocaVazia = novoPainel("Troca", COR_TROCA)
rolagemTrocaVazia.Visible = false
local tituloTroca = painelTroca:FindFirstChildOfClass("TextLabel") :: TextLabel
local fecharTroca = painelTroca:FindFirstChildOfClass("TextButton") :: TextButton

local function caixaLado(x: number): (Frame, TextLabel, Frame, TextLabel)
	local caixa = Instance.new("Frame")
	caixa.Position = UDim2.fromOffset(x, 56)
	caixa.Size = UDim2.fromOffset(292, 150)
	caixa.BackgroundColor3 = COR_CARTAO
	cantos(caixa, 12)
	caixa.Parent = painelTroca
	local titulo = rotulo(caixa, {
		Size = UDim2.new(1, -16, 0, 30),
		Position = UDim2.fromOffset(8, 4),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local fila = Instance.new("Frame")
	fila.BackgroundTransparency = 1
	fila.Position = UDim2.fromOffset(6, 38)
	fila.Size = UDim2.new(1, -12, 0, 80)
	fila.Parent = caixa
	local l = Instance.new("UIListLayout")
	l.FillDirection = Enum.FillDirection.Horizontal
	l.Padding = UDim.new(0, 4)
	l.Parent = fila
	local status = rotulo(caixa, {
		Size = UDim2.new(1, -16, 0, 26),
		Position = UDim2.fromOffset(8, 120),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	return caixa, titulo, fila, status
end
local _, tituloMeu, filaMinha, statusMeu = caixaLado(12)
local _, tituloDeles, filaDeles, statusDeles = caixaLado(316)

local function cartaMistureba(pai: Instance, id: string, largura: number, altura: number): Frame
	local def = Config.PorId[id]
	local info = Config.Raridades[def.raridade]
	local mut = def.mutacao and Config.MutacaoPorId[def.mutacao]
	local c = Instance.new("Frame")
	c.Size = UDim2.fromOffset(largura, altura)
	c.BackgroundColor3 = info.cor:Lerp(Color3.new(0, 0, 0), 0.55)
	cantos(c, 10)
	borda(c, if mut then mut.cor else info.cor, 3)
	rotulo(c, {
		Size = UDim2.new(1, -6, 0.34, 0),
		Position = UDim2.fromOffset(3, 2),
		Text = def.nome,
		TextWrapped = true,
	})
	rotulo(c, {
		Size = UDim2.new(1, -6, 0.2, 0),
		Position = UDim2.fromScale(0, 0.36) + UDim2.fromOffset(3, 0),
		Text = if mut then mut.nome else info.nome,
		TextColor3 = if mut then mut.cor else info.cor,
	})
	rotulo(c, {
		Size = UDim2.new(1, -6, 0.2, 0),
		Position = UDim2.fromScale(0, 0.57) + UDim2.fromOffset(3, 0),
		Text = "+" .. Util.numero(def.renda) .. "/s",
		TextColor3 = COR_VERDE,
	})
	rotulo(c, {
		Size = UDim2.new(1, -6, 0.2, 0),
		Position = UDim2.fromScale(0, 0.78) + UDim2.fromOffset(3, 0),
		Text = Util.textoUmEm(id),
		TextColor3 = Util.corUmEm(id),
	})
	c.Parent = pai
	return c
end

rotulo(painelTroca, {
	Size = UDim2.new(1, -24, 0, 24),
	Position = UDim2.fromOffset(12, 212),
	Text = "Toque nas suas Misturebas para oferecer (até 4):",
	TextXAlignment = Enum.TextXAlignment.Left,
})
local gradeSuas = Instance.new("ScrollingFrame")
gradeSuas.Position = UDim2.fromOffset(12, 240)
gradeSuas.Size = UDim2.new(1, -24, 0, 124)
gradeSuas.BackgroundTransparency = 1
gradeSuas.BorderSizePixel = 0
gradeSuas.ScrollBarThickness = 8
gradeSuas.AutomaticCanvasSize = Enum.AutomaticSize.Y
gradeSuas.CanvasSize = UDim2.new()
gradeSuas.Parent = painelTroca
local layoutSuas = Instance.new("UIGridLayout")
layoutSuas.CellSize = UDim2.fromOffset(112, 58)
layoutSuas.CellPadding = UDim2.fromOffset(6, 6)
layoutSuas.SortOrder = Enum.SortOrder.LayoutOrder
layoutSuas.Parent = gradeSuas

local avisoTroca = rotulo(painelTroca, {
	Size = UDim2.fromOffset(330, 76),
	Position = UDim2.fromOffset(12, 372),
	TextWrapped = true,
	TextXAlignment = Enum.TextXAlignment.Left,
})
local botaoAceitarTroca = botao(painelTroca, "ACEITAR", COR_VERDE, {
	Size = UDim2.fromOffset(140, 64),
	Position = UDim2.fromOffset(350, 380),
})
local botaoCancelarTroca = botao(painelTroca, "CANCELAR", COR_VERMELHO, {
	Size = UDim2.fromOffset(112, 64),
	Position = UDim2.fromOffset(496, 380),
})

local troca: TrocaTela? = nil
local fimContagem: number? = nil

local function desenharTroca()
	local t = troca
	if not t then
		return
	end
	tituloTroca.Text = "Troca com " .. t.com
	tituloMeu.Text = "Você dá"
	tituloDeles.Text = t.com .. " dá"
	for _, fila in { filaMinha, filaDeles } do
		for _, f in fila:GetChildren() do
			if f:IsA("Frame") then
				f:Destroy()
			end
		end
	end
	for _, id in t.minhas do
		cartaMistureba(filaMinha, id, 67, 80)
	end
	for _, id in t.deles do
		cartaMistureba(filaDeles, id, 67, 80)
	end
	statusMeu.Text = "+"
		.. Util.numero(t.rendaMinha)
		.. "/s"
		.. (if t.euAceitei then '   <font color="#80FF90">ACEITOU</font>' else "")
	statusMeu.RichText = true
	statusDeles.Text = "+"
		.. Util.numero(t.rendaDeles)
		.. "/s"
		.. (if t.elesAceitaram then '   <font color="#80FF90">ACEITOU</font>' else "")
	statusDeles.RichText = true

	-- suas Misturebas da base para escolher
	limpar(gradeSuas)
	if estado then
		local vagas = {}
		for vaga in estado.criaturas do
			table.insert(vagas, vaga)
		end
		table.sort(vagas, function(a, b)
			return (tonumber(a) or 0) < (tonumber(b) or 0)
		end)
		for i, vaga in vagas do
			local id = estado.criaturas[vaga]
			local carta = cartaMistureba(gradeSuas, id, 112, 58)
			carta.LayoutOrder = i
			if estado.trancadas and estado.trancadas[vaga] then
				-- trancada não entra na troca
				carta.BackgroundTransparency = 0.6
				rotulo(carta, {
					Size = UDim2.fromOffset(26, 26),
					Position = UDim2.new(1, -28, 0, 2),
					Text = "🔒",
					ZIndex = 6,
				})
				continue
			end
			local escolhida = table.find(t.minhasVagas, vaga) ~= nil
			if escolhida then
				carta.BackgroundColor3 = COR_VERDE:Lerp(Color3.new(0, 0, 0), 0.3)
			end
			local clique = Instance.new("TextButton")
			clique.BackgroundTransparency = 1
			clique.Text = ""
			clique.Size = UDim2.fromScale(1, 1)
			clique.ZIndex = 5
			clique.Parent = carta
			clique.MouseButton1Click:Connect(function()
				local nova = table.clone(t.minhasVagas)
				local pos = table.find(nova, vaga)
				if pos then
					table.remove(nova, pos)
				elseif #nova < 4 then
					table.insert(nova, vaga)
				end
				ev("OfertaTroca"):FireServer(nova)
			end)
		end
	end

	botaoAceitarTroca.Text = if t.euAceitei then "DESFAZER" else "ACEITAR"
	botaoAceitarTroca.BackgroundColor3 = if t.euAceitei then COR_AMARELO else COR_VERDE
	fimContagem = if t.faltam then os.clock() + t.faltam else nil
end

local function atualizarAvisoTroca()
	local t = troca
	if not t then
		return
	end
	if fimContagem then
		local falta = math.max(0, math.ceil(fimContagem - os.clock()))
		avisoTroca.Text = string.format("Fechando em %d... Mudou de ideia? Clique em CANCELAR.", falta)
		avisoTroca.TextColor3 = COR_AMARELO
	elseif #t.minhas > 0 and #t.deles == 0 then
		avisoTroca.Text = "Cuidado: você vai DAR sem receber nada em troca."
		avisoTroca.TextColor3 = Color3.fromRGB(255, 120, 120)
	elseif t.rendaMinha > t.rendaDeles * 1.5 and #t.deles > 0 then
		avisoTroca.Text = "Cuidado: você dá mais renda do que recebe."
		avisoTroca.TextColor3 = Color3.fromRGB(255, 170, 90)
	else
		avisoTroca.Text = "Confira tudo antes de aceitar. Se algo mudar, os dois aceitam de novo."
		avisoTroca.TextColor3 = Color3.new(1, 1, 1)
	end
end

ev("Troca").OnClientEvent:Connect(function(novo: TrocaTela?)
	local antes = troca
	troca = novo
	if not novo then
		painelTroca.Visible = false
		fimContagem = nil
		return
	end
	if not antes then
		if painelAberto then
			painelAberto.Visible = false
			painelAberto = nil
		end
		painelTroca.Visible = true
		cartaoPedido.Visible = false
		tocar(1.2, 0.4)
	elseif novo.elesAceitaram and not antes.elesAceitaram then
		tocar(1.6, 0.4)
	end
	desenharTroca()
	atualizarAvisoTroca()
end)

botaoAceitarTroca.MouseButton1Click:Connect(function()
	if troca then
		ev("AceitarTroca"):FireServer(not troca.euAceitei)
	end
end)
botaoCancelarTroca.MouseButton1Click:Connect(function()
	ev("CancelarTroca"):FireServer()
end)
-- o X da janela também cancela
fecharTroca.MouseButton1Click:Connect(function()
	if troca then
		ev("CancelarTroca"):FireServer()
	end
end)
task.spawn(function()
	while true do
		task.wait(0.25)
		if troca and painelTroca.Visible then
			atualizarAvisoTroca()
		end
	end
end)

------------------------------------------------------------------------
-- Painel: Melhorias (onde gastar moedas para sempre) e Rastros (enfeites)
------------------------------------------------------------------------
local COR_MELHORAR = Color3.fromRGB(255, 160, 40)
local painelMelhorar, rolagemMelhorar = novoPainel("Melhorias", COR_MELHORAR)
lista(rolagemMelhorar)

local function textoEfeito(u: Config.Upgrade, nivel: number): string
	local v = nivel * u.porNivel
	if u.id == "cadeado" then
		return "+" .. v .. "s"
	elseif u.id == "fusao" then
		return "-" .. math.floor(v * 100 + 0.5) .. "%"
	elseif u.id == "roleta" then
		return "-" .. v .. "s"
	elseif u.id == "cofrinho" then
		return "+" .. v .. "h"
	end
	return "+" .. math.floor(v * 100 + 0.5) .. "%"
end

local function titulo(texto: string, ordem: number, cor: Color3)
	rotulo(rolagemMelhorar, {
		Size = UDim2.new(1, -12, 0, 34),
		Text = texto,
		TextColor3 = cor,
		LayoutOrder = ordem,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
end

local atualizarMelhorias: { () -> () } = {}
titulo("Para sempre (não somem ao Renascer)", 0, COR_MELHORAR)
for i, u in Config.Upgrades do
	local c = cartao(rolagemMelhorar, 104, i)
	borda(c, u.cor, 2)
	rotulo(c, {
		Size = UDim2.new(1, -220, 0, 32),
		Position = UDim2.fromOffset(14, 6),
		Text = u.nome,
		TextColor3 = u.cor,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	rotulo(c, {
		Size = UDim2.new(1, -220, 0, 24),
		Position = UDim2.fromOffset(14, 38),
		Text = u.descricao,
		TextColor3 = Color3.fromRGB(210, 210, 235),
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	-- barrinha com um pedaço por nível
	local barra = Instance.new("Frame")
	barra.BackgroundTransparency = 1
	barra.Position = UDim2.fromOffset(14, 70)
	barra.Size = UDim2.new(1, -220, 0, 20)
	barra.Parent = c
	local gradeNiveis = Instance.new("UIListLayout")
	gradeNiveis.FillDirection = Enum.FillDirection.Horizontal
	gradeNiveis.Padding = UDim.new(0, 3)
	gradeNiveis.Parent = barra
	local pedacos = {}
	for n = 1, u.max do
		local pedaco = Instance.new("Frame")
		pedaco.Size = UDim2.new(1 / u.max, -3, 1, 0)
		pedaco.BackgroundColor3 = Color3.fromRGB(80, 75, 110)
		pedaco.LayoutOrder = n
		cantos(pedaco, 4)
		pedaco.Parent = barra
		pedacos[n] = pedaco
	end
	local efeito = rotulo(c, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 6),
		Size = UDim2.fromOffset(190, 28),
		Text = "",
		TextColor3 = COR_VERDE,
	})
	local comprar = botao(c, "", COR_VERDE, {
		AnchorPoint = Vector2.new(1, 0),
		Position = UDim2.new(1, -14, 0, 40),
		Size = UDim2.fromOffset(190, 52),
	})
	local nivelVisto = -1
	local function atualizar()
		if not estado then
			return
		end
		local nivel = (estado.upgrades or {})[u.id] or 0
		for n, pedaco in pedacos do
			pedaco.BackgroundColor3 = if n <= nivel then u.cor else Color3.fromRGB(80, 75, 110)
		end
		if nivelVisto >= 0 and nivel > nivelVisto and pedacos[nivel] then
			local brilho = pedacos[nivel]
			brilho.BackgroundColor3 = Color3.new(1, 1, 1)
			TweenService:Create(brilho, TweenInfo.new(0.5), { BackgroundColor3 = u.cor }):Play()
		end
		nivelVisto = nivel
		efeito.Text = "Nível " .. nivel .. "/" .. u.max .. "  " .. textoEfeito(u, nivel)
		if nivel >= u.max then
			comprar.Text = "MÁXIMO!"
			comprar.BackgroundColor3 = COR_AZUL
		else
			local preco = Util.precoUpgrade(u, nivel)
			comprar.Text = Util.numero(preco)
			comprar.BackgroundColor3 = if estado.moedas >= preco then COR_VERDE else Color3.fromRGB(110, 110, 120)
		end
	end
	comprar.MouseButton1Click:Connect(function()
		ev("ComprarUpgrade"):FireServer(u.id)
	end)
	table.insert(atualizarMelhorias, atualizar)
end

titulo("Rastros (só enfeite, seguem você)", 50, Color3.fromRGB(150, 220, 255))
for i, r in Config.Rastros do
	local c = cartao(rolagemMelhorar, 74, 50 + i)
	local amostra = Instance.new("Frame")
	amostra.Position = UDim2.fromOffset(14, 14)
	amostra.Size = UDim2.fromOffset(90, 46)
	amostra.BackgroundColor3 = Color3.new(1, 1, 1)
	cantos(amostra, 10)
	amostra.Parent = c
	local pontos = {}
	for k, cor in r.cores do
		table.insert(pontos, ColorSequenceKeypoint.new((k - 1) / math.max(1, #r.cores - 1), cor))
	end
	local degrade = Instance.new("UIGradient")
	degrade.Color = ColorSequence.new(pontos)
	degrade.Parent = amostra
	rotulo(c, {
		Size = UDim2.new(1, -330, 0, 40),
		Position = UDim2.fromOffset(116, 16),
		Text = r.nome,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local acao = botao(c, "", COR_VERDE, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(190, 52),
	})
	acao.MouseButton1Click:Connect(function()
		ev("Rastro"):FireServer(r.id)
	end)
	table.insert(atualizarMelhorias, function()
		if not estado then
			return
		end
		if (estado.rastros or {})[r.id] then
			local usando = estado.rastro == r.id
			acao.Text = if usando then "TIRAR" else "USAR"
			acao.BackgroundColor3 = if usando then COR_VERMELHO else COR_AZUL
		elseif r.especial then
			acao.Text = if r.especial == "pacote"
				then "Pacote Inicial"
				else "Renasça " .. (string.match(r.especial, "%d+") or "") .. "x"
			acao.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
		else
			acao.Text = Util.numero(r.preco)
			acao.BackgroundColor3 = if estado.moedas >= r.preco then COR_VERDE else Color3.fromRGB(110, 110, 120)
		end
	end)
end
titulo("Temas da base (só enfeite, todo mundo vê)", 80, Color3.fromRGB(255, 180, 230))
for i, tema in Config.TemasBase do
	local c = cartao(rolagemMelhorar, 74, 80 + i)
	-- amostra: chão com a faixa e um pedestal
	local amostra = Instance.new("Frame")
	amostra.Position = UDim2.fromOffset(14, 12)
	amostra.Size = UDim2.fromOffset(90, 50)
	amostra.BackgroundColor3 = tema.chao
	cantos(amostra, 10)
	borda(amostra, tema.faixa, 4)
	amostra.Parent = c
	local parede = Instance.new("Frame")
	parede.Size = UDim2.new(1, 0, 0, 14)
	parede.BackgroundColor3 = tema.parede
	parede.BorderSizePixel = 0
	cantos(parede, 8)
	parede.Parent = amostra
	local pedestal = Instance.new("Frame")
	pedestal.AnchorPoint = Vector2.new(0.5, 0)
	pedestal.Position = UDim2.new(0.5, 0, 0, 22)
	pedestal.Size = UDim2.fromOffset(22, 22)
	pedestal.BackgroundColor3 = tema.pedestal
	cantos(pedestal, 11)
	pedestal.Parent = amostra
	rotulo(c, {
		Size = UDim2.new(1, -330, 0, 40),
		Position = UDim2.fromOffset(116, 16),
		Text = tema.nome,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local acao = botao(c, "", COR_VERDE, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -14, 0.5, 0),
		Size = UDim2.fromOffset(190, 52),
	})
	acao.MouseButton1Click:Connect(function()
		ev("Tema"):FireServer(tema.id)
	end)
	table.insert(atualizarMelhorias, function()
		if not estado then
			return
		end
		if (estado.temas or {})[tema.id] then
			local usando = estado.tema == tema.id
			acao.Text = if usando then "TIRAR" else "USAR"
			acao.BackgroundColor3 = if usando then COR_VERMELHO else COR_AZUL
		else
			acao.Text = Util.numero(tema.preco)
			acao.BackgroundColor3 = if estado.moedas >= tema.preco then COR_VERDE else Color3.fromRGB(110, 110, 120)
		end
	end)
end

table.insert(aoMudarEstado, function()
	if painelMelhorar.Visible then
		for _, f in atualizarMelhorias do
			f()
		end
	end
end)

------------------------------------------------------------------------
-- Clima: relógio na faixa, céu e partículas mudam durante o evento
------------------------------------------------------------------------
local Lighting = game:GetService("Lighting")
local climaAgora: string? = nil
local climaFim = 0
local climaProximo = 0

local corClima = Instance.new("ColorCorrectionEffect")
corClima.Name = "ClimaMistureba"
corClima.Parent = Lighting
local luzOriginal = {
	ClockTime = Lighting.ClockTime,
	Ambient = Lighting.Ambient,
	OutdoorAmbient = Lighting.OutdoorAmbient,
}

-- uma placa invisível em cima da câmera solta as partículas do clima
local chuvaClima = Instance.new("Part")
chuvaClima.Name = "ChuvaClima"
chuvaClima.Anchored = true
chuvaClima.CanCollide = false
chuvaClima.CanQuery = false
chuvaClima.CanTouch = false
chuvaClima.Transparency = 1
chuvaClima.Size = Vector3.new(90, 1, 90)
chuvaClima.Parent = workspace
local particulasClima = Instance.new("ParticleEmitter")
particulasClima.Texture = "rbxasset://textures/particles/sparkles_main.dds"
particulasClima.EmissionDirection = Enum.NormalId.Bottom
particulasClima.Speed = NumberRange.new(10, 16)
particulasClima.Lifetime = NumberRange.new(3, 4)
particulasClima.Size = NumberSequence.new(1.2, 0.6)
particulasClima.LightEmission = 0.8
particulasClima.RotSpeed = NumberRange.new(-90, 90)
particulasClima.Rate = 0
particulasClima.Parent = chuvaClima
game:GetService("RunService").RenderStepped:Connect(function()
	if climaAgora then
		chuvaClima.CFrame = CFrame.new(camera.CFrame.Position + Vector3.new(0, 30, 0))
	end
end)

local function aplicarClima(id: string?)
	local def = Util.clima(id)
	local info = TweenInfo.new(2)
	if not def then
		particulasClima.Rate = 0
		TweenService:Create(corClima, info, { TintColor = Color3.new(1, 1, 1), Saturation = 0, Brightness = 0 }):Play()
		TweenService:Create(Lighting, info, luzOriginal):Play()
		bordaClima.Color = Color3.fromRGB(120, 120, 150)
		return
	end
	bordaClima.Color = def.cor
	local tinta = Color3.new(1, 1, 1):Lerp(def.cor, 0.18)
	local colorido = def.id == "arcoiris" or def.id == "misturona"
	local saturacao = if def.id == "misturona" then 0.45 elseif colorido then 0.35 else 0.1
	TweenService:Create(corClima, info, { TintColor = tinta, Saturation = saturacao, Brightness = 0.03 }):Play()
	if def.id == "estelar" then
		-- noite, mas com luz suficiente para enxergar tudo
		TweenService:Create(Lighting, info, {
			ClockTime = 0.5,
			Ambient = Color3.fromRGB(110, 100, 170),
			OutdoorAmbient = Color3.fromRGB(140, 130, 200),
		}):Play()
	else
		TweenService:Create(Lighting, info, luzOriginal):Play()
	end
	if colorido then
		particulasClima.Color = ColorSequence.new({
			ColorSequenceKeypoint.new(0, Color3.fromRGB(255, 80, 80)),
			ColorSequenceKeypoint.new(0.33, Color3.fromRGB(255, 230, 80)),
			ColorSequenceKeypoint.new(0.66, Color3.fromRGB(80, 220, 255)),
			ColorSequenceKeypoint.new(1, Color3.fromRGB(200, 90, 255)),
		})
	else
		particulasClima.Color = ColorSequence.new(def.cor, Color3.new(1, 1, 1))
	end
	local leve = estado ~= nil and estado.ajustes ~= nil and estado.ajustes.leve
	local taxa = if def.id == "misturona" then 80 elseif def.id == "doces" then 60 else 35
	particulasClima.Rate = taxa * (if leve then 0.3 else 1)
	if def.id == "misturona" then
		-- confete grande quando a Hora da Mistura começa
		local escala = faixaClima:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		escala.Parent = faixaClima
		escala.Scale = 1.8
		TweenService:Create(escala, TweenInfo.new(0.8, Enum.EasingStyle.Elastic), { Scale = 1 }):Play()
		particulasClima:Emit(if leve then 40 else 150)
	end
end

local function mudarClima(id: string?, ate: number?, proximo: number?)
	local mudou = id ~= climaAgora
	climaAgora = id
	climaFim = ate or 0
	climaProximo = proximo or 0
	if mudou then
		aplicarClima(id)
		local escala = faixaClima:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
		escala.Parent = faixaClima
		escala.Scale = 1.3
		TweenService:Create(escala, TweenInfo.new(0.5, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	end
end
ev("Clima").OnClientEvent:Connect(mudarClima)
table.insert(aoMudarEstado, function()
	if estado then
		mudarClima(estado.clima, estado.climaAte, estado.proximoClima)
	end
end)

local function relogio(segundos: number): string
	segundos = math.max(0, math.ceil(segundos))
	return string.format("%d:%02d", segundos // 60, segundos % 60)
end

task.spawn(function()
	while true do
		local t = workspace:GetServerTimeNow()
		local id, hora, fim = Util.procurada(t)
		local def = Config.PorId[id]
		local info = Config.Raridades[def.raridade]
		nomeProcurada.Text = def.nome
		nomeProcurada.TextColor3 = info.cor
		bordaProcurada.Color = info.cor
		chanceProcurada.Text = info.nome .. " · " .. Util.textoUmEm(id)
		if estado and estado.procuradaHora == hora then
			relogioProcurada.Text = '<font color="#50D26E">PEGA!</font> Nova em ' .. relogio(fim - t)
		else
			relogioProcurada.Text = "Prêmio: 10 min de moedas · " .. relogio(fim - t)
		end
		task.wait(1)
	end
end)
task.spawn(function()
	while true do
		local t = workspace:GetServerTimeNow()
		local def = Util.clima(climaAgora)
		if def then
			textoClima.Text = string.format(
				'<font color="#%s">%s</font>  %s',
				def.cor:ToHex(),
				string.upper(def.nome),
				relogio(climaFim - t)
			)
			descClima.Text = def.descricao
			faixaClima.Size = UDim2.fromOffset(380, 52)
		elseif climaProximo > 0 then
			local texto = "Próximo clima em " .. relogio(climaProximo - t)
			local hm = estado and estado.horaDaMistura
			if hm and hm > t then
				local falta = hm - t
				local quando = if falta < 3600
					then relogio(falta)
					elseif falta < 86400 then string.format("%dh%02d", falta // 3600, (falta % 3600) // 60)
					else string.format("%dd %dh", falta // 86400, (falta % 86400) // 3600)
				texto ..= '   <font color="#ff6ec8">HORA DA MISTURA</font> em ' .. quando
				faixaClima.Size = UDim2.fromOffset(440, 28)
			else
				faixaClima.Size = UDim2.fromOffset(240, 28)
			end
			textoClima.Text = texto
			descClima.Text = ""
		else
			textoClima.Text = ""
		end
		faixaClima.Visible = textoClima.Text ~= ""
		task.wait(0.5)
	end
end)

------------------------------------------------------------------------
-- Configurações (engrenagem no canto): anúncios, som e modo leve
------------------------------------------------------------------------
local COR_AJUSTES = Color3.fromRGB(150, 160, 190)
local painelAjustes, rolagemAjustes = novoPainel("Configurações", COR_AJUSTES)
lista(rolagemAjustes)
local botaoAjustes = botao(tela, "AJUSTES", Color3.fromRGB(90, 95, 130), {
	AnchorPoint = Vector2.new(1, 0),
	Position = UDim2.new(1, -12, 0, 12),
	Size = UDim2.fromOffset(110, 46),
})
iconeNoBotao(botaoAjustes, "ajustes", nil, 32)

local function ajustesAtuais(): { ocultar: { [string]: boolean }, som: boolean, leve: boolean, musica: boolean? }
	local a = estado and estado.ajustes
	if not a then
		return { ocultar = {}, som = true, leve = false, musica = true }
	end
	return a
end

local function salvarAjustes(a: { ocultar: { [string]: boolean }, som: boolean, leve: boolean, musica: boolean? })
	if estado then
		estado.ajustes = a
	end
	ev("Ajustes"):FireServer(a)
end

local atualizarAjustes: { () -> () } = {}
local function linhaAjuste(ordem: number, texto: string, cor: Color3, ligado: () -> boolean, trocar: () -> ())
	local c = cartao(rolagemAjustes, 64, ordem)
	rotulo(c, {
		Size = UDim2.new(1, -170, 1, -16),
		Position = UDim2.fromOffset(14, 8),
		Text = texto,
		TextColor3 = cor,
		TextXAlignment = Enum.TextXAlignment.Left,
	})
	local b = botao(c, "", COR_VERDE, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(140, 46),
	})
	local function atualizar()
		local sim = ligado()
		b.Text = if sim then "SIM" else "NÃO"
		b.BackgroundColor3 = if sim then COR_VERDE else Color3.fromRGB(120, 120, 135)
	end
	b.MouseButton1Click:Connect(function()
		trocar()
		atualizar()
	end)
	table.insert(atualizarAjustes, atualizar)
end

rotulo(rolagemAjustes, {
	Size = UDim2.new(1, -12, 0, 30),
	LayoutOrder = 0,
	Text = "Mostrar anúncios no meio da tela:",
	TextXAlignment = Enum.TextXAlignment.Left,
})
local tiposAnuncio = {
	{ "lendario", "Lendárias" },
	{ "mitico", "Míticas" },
	{ "secreto", "Secretas" },
	{ "jogadores", "Renascer, Dex e missões" },
}
for i, t in tiposAnuncio do
	local chave, nome = t[1], t[2]
	local info = Config.Raridades[chave]
	linhaAjuste(i, nome, if info then info.cor else Color3.new(1, 1, 1), function()
		return not ajustesAtuais().ocultar[chave]
	end, function()
		local a = table.clone(ajustesAtuais())
		a.ocultar = table.clone(a.ocultar)
		a.ocultar[chave] = if a.ocultar[chave] then nil else true
		salvarAjustes(a)
	end)
end
linhaAjuste(20, "Sons", Color3.new(1, 1, 1), function()
	return ajustesAtuais().som
end, function()
	local a = table.clone(ajustesAtuais())
	a.som = not a.som
	salvarAjustes(a)
end)
linhaAjuste(21, "Música de fundo", Color3.new(1, 1, 1), function()
	return ajustesAtuais().musica ~= false
end, function()
	local a = table.clone(ajustesAtuais())
	a.musica = a.musica == false
	salvarAjustes(a)
end)
linhaAjuste(22, "Modo leve (menos efeitos, bom para celular)", Color3.new(1, 1, 1), function()
	return ajustesAtuais().leve
end, function()
	local a = table.clone(ajustesAtuais())
	a.leve = not a.leve
	salvarAjustes(a)
end)
-- Códigos de presente
do
	local c = cartao(rolagemAjustes, 64, 25)
	local caixaCodigo = Instance.new("TextBox")
	caixaCodigo.Size = UDim2.new(1, -190, 1, -18)
	caixaCodigo.Position = UDim2.fromOffset(12, 9)
	caixaCodigo.BackgroundColor3 = Color3.fromRGB(30, 26, 52)
	caixaCodigo.Font = FONTE
	caixaCodigo.TextScaled = true
	caixaCodigo.TextColor3 = Color3.new(1, 1, 1)
	caixaCodigo.PlaceholderText = "Digite um código"
	caixaCodigo.PlaceholderColor3 = Color3.fromRGB(150, 145, 180)
	caixaCodigo.Text = ""
	caixaCodigo.ClearTextOnFocus = false
	caixaCodigo.Parent = c
	cantos(caixaCodigo)
	local pad = Instance.new("UIPadding")
	pad.PaddingLeft = UDim.new(0, 8)
	pad.PaddingRight = UDim.new(0, 8)
	pad.PaddingTop = UDim.new(0, 4)
	pad.PaddingBottom = UDim.new(0, 4)
	pad.Parent = caixaCodigo
	local resgatar = botao(c, "RESGATAR", COR_VERDE, {
		AnchorPoint = Vector2.new(1, 0.5),
		Position = UDim2.new(1, -12, 0.5, 0),
		Size = UDim2.fromOffset(160, 46),
	})
	local function enviar()
		if caixaCodigo.Text ~= "" then
			ev("Codigo"):FireServer(caixaCodigo.Text)
			caixaCodigo.Text = ""
		end
	end
	resgatar.MouseButton1Click:Connect(enviar)
	caixaCodigo.FocusLost:Connect(function(enter)
		if enter then
			enviar()
		end
	end)
	rotulo(rolagemAjustes, {
		Size = UDim2.new(1, -12, 0, 24),
		LayoutOrder = 24,
		Text = "CÓDIGOS: tente MISTURA (novos códigos saem no grupo do jogo!)",
		TextColor3 = Color3.fromRGB(255, 230, 120),
	})
end

rotulo(rolagemAjustes, {
	Size = UDim2.new(1, -12, 0, 24),
	LayoutOrder = 30,
	Text = "Os climas sempre aparecem, para ninguém perder o evento.",
	TextColor3 = Color3.fromRGB(190, 190, 215),
})
botaoAjustes.MouseButton1Click:Connect(function()
	for _, f in atualizarAjustes do
		f()
	end
	abrir(painelAjustes)
end)

------------------------------------------------------------------------
-- Botões e teclas
------------------------------------------------------------------------
botaoOvos.MouseButton1Click:Connect(function()
	abrir(painelOvos)
end)
botaoFusao.MouseButton1Click:Connect(function()
	escolhidas = {}
	desenharFusao()
	abrir(painelFusao)
end)
botaoBase.MouseButton1Click:Connect(function()
	desenharBasePainel()
	abrir(painelBase)
end)
botaoDex.MouseButton1Click:Connect(function()
	desenharDex()
	abrir(painelDex)
end)
botaoLoja.MouseButton1Click:Connect(function()
	abrir(painelLoja)
end)
botaoTrocar.MouseButton1Click:Connect(function()
	if troca then
		painelTroca.Visible = true
		return
	end
	desenharJogadores()
	abrir(painelJogadores)
end)
botaoRoleta.MouseButton1Click:Connect(function()
	abrir(painelRoleta)
end)
botaoMelhorar.MouseButton1Click:Connect(function()
	for _, f in atualizarMelhorias do
		f()
	end
	abrir(painelMelhorar)
end)
botaoMissoes.MouseButton1Click:Connect(function()
	desenharMissoes()
	abrir(painelMissoes)
end)

local bolhaPronta = true
local function tapa()
	if not bolhaPronta then
		return
	end
	bolhaPronta = false
	ev("Tapa"):FireServer()
	local espera = Config.Jogador.esperaTapa
	botaoTapa.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
	local escala = botaoTapa:FindFirstChildOfClass("UIScale") or Instance.new("UIScale")
	escala.Parent = botaoTapa
	escala.Scale = 0.85
	TweenService:Create(escala, TweenInfo.new(0.25, Enum.EasingStyle.Back), { Scale = 1 }):Play()
	task.delay(espera, function()
		bolhaPronta = true
		botaoTapa.BackgroundColor3 = Color3.fromRGB(90, 170, 255)
	end)
end
botaoTapa.MouseButton1Click:Connect(tapa)
botaoTrancar.MouseButton1Click:Connect(function()
	ev("Trancar"):FireServer()
end)
botaoSoltar.MouseButton1Click:Connect(function()
	ev("Soltar"):FireServer()
end)

UserInputService.InputBegan:Connect(function(entrada, processado)
	if processado then
		return
	end
	if entrada.KeyCode == Enum.KeyCode.F then
		tapa()
	elseif entrada.KeyCode == Enum.KeyCode.T then
		ev("Trancar"):FireServer()
	elseif entrada.KeyCode == Enum.KeyCode.G then
		ev("Soltar"):FireServer()
	end
end)

------------------------------------------------------------------------
-- Atualização da tela
------------------------------------------------------------------------
local function atualizarStatus()
	if not estado then
		return
	end
	local t = workspace:GetServerTimeNow()
	local partes = {}
	if estado.roubo then
		table.insert(
			partes,
			'<font color="#FF7070">Carregando ' .. Config.PorId[estado.roubo].nome .. "! Corra para sua base!</font>"
		)
	elseif #estado.ovos > 0 then
		table.insert(
			partes,
			'<font color="#FFE070">Carregando ' .. #estado.ovos .. " ovo(s). Leve para sua base!</font>"
		)
	end
	if t < estado.cadeadoAte then
		table.insert(
			partes,
			string.format('<font color="#80FF90">Trancada: %d s</font>', math.ceil(estado.cadeadoAte - t))
		)
	end
	if t < estado.protegidoAte then
		table.insert(
			partes,
			string.format('<font color="#90D0FF">Proteção de novato: %d s</font>', math.ceil(estado.protegidoAte - t))
		)
	end
	if (estado.pocoes or 0) > 0 then
		table.insert(partes, string.format('<font color="#C890FF">Poção: %d ovo(s)</font>', estado.pocoes or 0))
	end
	if t < estado.sorteAte then
		table.insert(
			partes,
			string.format('<font color="#80FFB0">Sorte 2x: %d min</font>', math.ceil((estado.sorteAte - t) / 60))
		)
	end
	if estado.presenteEm and estado.presenteEm > t then
		local falta = math.ceil(estado.presenteEm - t)
		table.insert(
			partes,
			string.format(
				'<font color="#FFD070">%s grátis em %d:%02d</font>',
				if estado.proximoPresenteEspecial then "Ovo Brilhante" else "Ovo",
				falta // 60,
				falta % 60
			)
		)
	end
	textoStatus.Text = table.concat(partes, "   ")

	if t < estado.cadeadoAte then
		botaoTrancar.Text = string.format("TRANCADA %d", math.ceil(estado.cadeadoAte - t))
		botaoTrancar.BackgroundColor3 = COR_AZUL
	elseif t < estado.cadeadoLivreEm then
		botaoTrancar.Text = string.format("RECARGA %d", math.ceil(estado.cadeadoLivreEm - t))
		botaoTrancar.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
	else
		botaoTrancar.Text = "TRANCAR" .. dica("T")
		botaoTrancar.BackgroundColor3 = COR_VERDE
	end
	botaoSoltar.Visible = estado.roubo ~= nil or #estado.ovos > 0

	local faltaRoleta = math.ceil((estado.roletaEm or 0) - t)
	alertaRoleta.Visible = faltaRoleta <= 0
	if faltaRoleta <= 0 then
		botaoRoleta.Text = "ROLETA"
		botaoGirar.Text = if girando then "GIRANDO..." else "GIRAR!"
		botaoGirar.BackgroundColor3 = COR_ROLETA
	else
		local texto = string.format("%d:%02d", faltaRoleta // 60, faltaRoleta % 60)
		botaoRoleta.Text = "ROLETA " .. texto
		botaoGirar.Text = if girando then "GIRANDO..." else "Próximo giro em " .. texto
		botaoGirar.BackgroundColor3 = Color3.fromRGB(110, 110, 120)
	end
end

local assinaturaMissoes = ""
ev("Estado").OnClientEvent:Connect(function(novo: EstadoTela)
	local mudouCriaturas = true
	if estado then
		mudouCriaturas = false
		for vaga, id in novo.criaturas do
			if estado.criaturas[vaga] ~= id then
				mudouCriaturas = true
			end
		end
		for vaga in estado.criaturas do
			if novo.criaturas[vaga] == nil then
				mudouCriaturas = true
			end
		end
		mudouCriaturas = mudouCriaturas
			or estado.vagas ~= novo.vagas
			or estado.precoMelhoria ~= novo.precoMelhoria
			or estado.renascimentos ~= novo.renascimentos
	end
	estado = novo
	mostrarMoedas(novo.moedas, novo.renda)
	textoRenda.Text = "+" .. Util.numero(novo.renda) .. "/s"
	local mult = novo.multiplicador or 1
	chipMult.Visible = mult > 1.001
	chipMult.Text = "x" .. string.gsub(string.format("%.1f", mult), "%.0$", "")
	for _, f in aoMudarEstado do
		f()
	end
	atualizarStatus()
	local temPremio = false
	for _, m in novo.missoes or {} do
		if m.progresso >= m.meta and not m.pega then
			temPremio = true
		end
	end
	alertaMissoes.Visible = temPremio
	local assinatura = tostring(novo.missoesFinal) .. Util.numero(novo.premioMissao)
	for _, m in novo.missoes or {} do
		assinatura ..= "|" .. m.progresso .. tostring(m.pega)
	end
	if assinatura ~= assinaturaMissoes then
		assinaturaMissoes = assinatura
		if painelMissoes.Visible then
			desenharMissoes()
		end
	end
	if mudouCriaturas then
		if painelFusao.Visible then
			desenharFusao()
		end
		if painelBase.Visible then
			desenharBasePainel()
		end
		if painelDex.Visible then
			desenharDex()
		end
		if troca and painelTroca.Visible then
			desenharTroca()
		end
	end
end)

task.spawn(function()
	while true do
		task.wait(0.25)
		atualizarStatus()
	end
end)
