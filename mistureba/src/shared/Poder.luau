--!strict
-- Poder: eletricidade saindo do bicho e aura de energia em volta das Misturebas mais fortes.
-- Só o cliente usa (Poder.client e a revelação em Visual.client): as peças são locais,
-- nada passa pela rede. Cada raio é um ziguezague de barrinhas Neon que muda de forma
-- várias vezes por segundo e pisca, como eletricidade de verdade.
-- Leve: no máximo ~6 raios por bicho, só nos bichos perto da câmera (quem chama decide).

local Poder = {}

export type Tipo = {
	cor: Color3, -- cor do brilho do raio e da aura
	cor2: Color3, -- segunda cor (o miolo do raio pisca entre branco e ela)
	arcos: number, -- quantos raios ao mesmo tempo
	alcance: number, -- até onde o raio pula, em "raios do bicho"
	casca: number?, -- transparência da casca de energia (nil = sem casca)
}

local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

local BRANCO = Color3.new(1, 1, 1)

Poder.Lista = {
	-- Lendárias
	tomadragao = { cor = c(90, 220, 255), cor2 = c(255, 240, 110), arcos = 3, alcance = 0.75 },
	gorilava = { cor = c(255, 110, 30), cor2 = c(255, 215, 70), arcos = 2, alcance = 0.6, casca = 0.55 },
	-- Míticas
	tubarraio = { cor = c(120, 235, 255), cor2 = BRANCO, arcos = 4, alcance = 0.85, casca = 0.5 },
	corujaurora = { cor = c(110, 255, 190), cor2 = c(200, 130, 255), arcos = 3, alcance = 0.8, casca = 0.45 },
	-- Secretas
	zeusquilo = { cor = c(130, 235, 255), cor2 = c(255, 240, 120), arcos = 6, alcance = 1.0, casca = 0.3 },
	supernovaca = { cor = c(255, 120, 230), cor2 = c(130, 240, 255), arcos = 6, alcance = 1.0, casca = 0.3 },
} :: { [string]: Tipo }

function Poder.de(id: string): Tipo?
	return Poder.Lista[id]
end

local SEGMENTOS = 4
local TROCA = 0.07 -- segundos entre uma forma e outra de cada raio

type Arco = { miolo: { BasePart }, brilho: { BasePart }, proxima: number }
export type Estado = {
	modelo: Model,
	tipo: Tipo,
	pasta: Instance,
	arcos: { Arco },
	casca: BasePart?,
	centro: CFrame, -- centro do bicho relativo ao pivô do modelo
	raio: number,
	tela: boolean, -- true dentro de ViewportFrame (sem ForceField)
}

local function barrinha(pasta: Instance, cor: Color3, transp: number): BasePart
	local p = Instance.new("Part")
	p.Name = "Raio"
	p.Anchored = true
	p.CanCollide = false
	p.CanTouch = false
	p.CanQuery = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = cor
	p.Transparency = transp
	p.Size = Vector3.new(0.1, 0.1, 0.1)
	p.Parent = pasta
	return p
end

-- pasta: onde ficam as peças (uma Folder local no Workspace, ou o próprio modelo no ViewportFrame)
function Poder.criar(modelo: Model, tipo: Tipo, pasta: Instance, tela: boolean, menos: boolean?): Estado
	local caixaCf, tamanho = modelo:GetBoundingBox()
	local pivo = modelo:GetPivot()
	local estado: Estado = {
		modelo = modelo,
		tipo = tipo,
		pasta = pasta,
		arcos = {},
		casca = nil,
		centro = pivo:ToObjectSpace(caixaCf),
		raio = math.max(tamanho.X, tamanho.Y, tamanho.Z) / 2,
		tela = tela,
	}
	local n = if menos then math.max(1, math.floor(tipo.arcos / 2)) else tipo.arcos
	for _ = 1, n do
		local arco: Arco = { miolo = {}, brilho = {}, proxima = 0 }
		for _ = 1, SEGMENTOS do
			table.insert(arco.brilho, barrinha(pasta, tipo.cor, 0.45))
			table.insert(arco.miolo, barrinha(pasta, BRANCO, 0))
		end
		table.insert(estado.arcos, arco)
	end
	if tipo.casca then
		local casca = Instance.new("Part")
		casca.Name = "CascaPoder"
		casca.Shape = Enum.PartType.Ball
		casca.Anchored = true
		casca.CanCollide = false
		casca.CanTouch = false
		casca.CanQuery = false
		casca.CastShadow = false
		casca.Color = tipo.cor
		-- ForceField já vem animado pelo Roblox (brilho que corre pela bolha). No ViewportFrame
		-- ele não anima, então lá vira uma bolha Neon bem transparente.
		casca.Material = if tela then Enum.Material.Neon else Enum.Material.ForceField
		casca.Transparency = if tela then 0.88 else tipo.casca
		casca.Parent = pasta
		estado.casca = casca
	end
	return estado
end

local function esconder(arco: Arco)
	for i = 1, SEGMENTOS do
		arco.miolo[i].Transparency = 1
		arco.brilho[i].Transparency = 1
	end
end

local function colocar(p: BasePart, a: Vector3, b: Vector3, largura: number)
	local d = b - a
	p.Size = Vector3.new(largura, largura, d.Magnitude + largura)
	p.CFrame = CFrame.lookAt((a + b) / 2, b)
end

-- Um raio novo: nasce perto da pele do bicho e pula para fora em ziguezague.
local function refazer(estado: Estado, arco: Arco, centro: Vector3, gerador: Random)
	if gerador:NextNumber() < 0.25 then
		esconder(arco) -- pisca: às vezes some por um instante
		return
	end
	local r = estado.raio
	local dir = gerador:NextUnitVector()
	dir = Vector3.new(dir.X, math.abs(dir.Y) * 0.8 + 0.1, dir.Z).Unit -- mais para cima e para os lados
	local inicio = centro + dir * r * 0.55
	local fim = centro + dir * r * (1.05 + estado.tipo.alcance * gerador:NextNumber(0.5, 1))
	local lado = dir:Cross(Vector3.yAxis)
	if lado.Magnitude < 0.01 then
		lado = Vector3.xAxis
	end
	lado = lado.Unit
	local pts = { inicio }
	for k = 1, SEGMENTOS - 1 do
		local t = k / SEGMENTOS
		local desvio = r * 0.22 * (if k % 2 == 0 then 1 else -1) * gerador:NextNumber(0.5, 1.2)
		table.insert(pts, inicio:Lerp(fim, t) + lado * desvio + Vector3.yAxis * gerador:NextNumber(-0.1, 0.1) * r)
	end
	table.insert(pts, fim)
	local largura = math.max(r * 0.05, 0.06)
	local corMiolo = if gerador:NextNumber() < 0.5 then BRANCO else estado.tipo.cor2
	for i = 1, SEGMENTOS do
		local a, b = pts[i], pts[i + 1]
		local m, g = arco.miolo[i], arco.brilho[i]
		colocar(m, a, b, largura)
		colocar(g, a, b, largura * 2.6)
		m.Color = corMiolo
		m.Transparency = 0
		g.Transparency = 0.5
	end
end

local rng = Random.new()

-- Chame várias vezes por segundo enquanto o bicho estiver visível.
function Poder.passo(estado: Estado, agora: number)
	local modelo = estado.modelo
	if not modelo.Parent then
		return
	end
	local centro = (modelo:GetPivot() * estado.centro).Position
	for _, arco in estado.arcos do
		if agora >= arco.proxima then
			arco.proxima = agora + TROCA * rng:NextNumber(0.7, 1.6)
			refazer(estado, arco, centro, rng)
		end
	end
	local casca = estado.casca
	if casca then
		local pulso = 1 + math.sin(agora * 3) * 0.04
		local d = estado.raio * 2.25 * pulso
		casca.Size = Vector3.new(d, d, d)
		casca.CFrame = CFrame.new(centro)
	end
end

function Poder.destruir(estado: Estado)
	for _, arco in estado.arcos do
		for i = 1, SEGMENTOS do
			arco.miolo[i]:Destroy()
			arco.brilho[i]:Destroy()
		end
	end
	if estado.casca then
		estado.casca:Destroy()
	end
	table.clear(estado.arcos)
end

return Poder
