-- MagiaVFX: camada de partículas das magias com as texturas da biblioteca do plugin VFX Studio
-- (flipbooks de gelo, raio, fogo e círculos mágicos). Fica POR CIMA dos efeitos do EfeitosMagia
-- (Henrique): cada magia ganha antecipação (círculo nos pés do herói), rastro e impacto.
-- Tudo com Emit (sem emissores ligados), limite de partículas por segundo e limpeza com Debris.
-- O estágio da magia (dados.estagio 1/2/3, Nv 1-2 / 3-4 / 5+) deixa tudo maior e mais denso.

local Debris = game:GetService("Debris")

local MagiaVFX = {}

-- Texturas (ids da biblioteca do VFX Studio). grade = flipbook NxN.
local T = {
	circuloMagico = { id = 113584395506096 },
	anelArcano = { id = 12329133324 },
	brilho = { id = 90431684950883 },
	onda = { id = 80341143172428 },
	-- gelo
	geada = { id = 125731804949428, grade = 4 },
	ondaGelo = { id = 88071472734604 },
	cristais = { id = 18453368738 },
	floco = { id = 111395970734311, grade = 4 },
	nevoaCristal = { id = 18451844545, grade = 8 },
	-- raio
	raio4 = { id = 90248930916040, grade = 4 },
	eletricidade = { id = 12390096354, grade = 8 },
	raioAlto = { id = 15826927544, grade = 4 },
	anelFaisca = { id = 108785631872605 },
	-- fogo
	chama8 = { id = 89217948183956, grade = 8 },
	impactoChama = { id = 116790366520257, grade = 4 },
	explosaoChama = { id = 70806699712008, grade = 4 },
	ondaFogo = { id = 17000896359, grade = 4 },
	explosao = { id = 14816565543, grade = 4 },
}

local COR = {
	gelo = Color3.fromRGB(120, 205, 255),
	geloClaro = Color3.fromRGB(210, 240, 255),
	raio = Color3.fromRGB(200, 140, 255),
	raioClaro = Color3.fromRGB(255, 245, 160),
	fogo = Color3.fromRGB(255, 120, 40),
	fogoClaro = Color3.fromRGB(255, 220, 120),
	arcano = Color3.fromRGB(190, 120, 255),
}

-- Limite: no máximo ~360 partículas por segundo (o resto é cortado proporcionalmente)
local LIMITE = 360
local janela, gastas = 0, 0
local function cota(qtd)
	local agora = os.clock()
	if agora - janela > 1 then
		janela, gastas = agora, 0
	end
	local livre = LIMITE - gastas
	if livre <= 0 then
		return 0
	end
	qtd = math.min(qtd, livre)
	gastas += qtd
	return qtd
end

local GRADES = {
	[2] = Enum.ParticleFlipbookLayout.Grid2x2,
	[4] = Enum.ParticleFlipbookLayout.Grid4x4,
	[8] = Enum.ParticleFlipbookLayout.Grid8x8,
}

-- Solta partículas num ponto.
-- c: tex, cor, cor2, tam {ini, fim}, vida, qtd, vel, espalhar, chao, luz, transp {ini, fim}, rot, gira, sobe, fps
local function emitir(pos, c)
	if typeof(pos) ~= "Vector3" then
		return
	end
	local qtd = cota(math.max(1, math.floor(c.qtd or 1)))
	if qtd <= 0 then
		return
	end
	local a = Instance.new("Attachment")
	a.WorldPosition = pos
	a.Parent = workspace.Terrain
	local e = Instance.new("ParticleEmitter")
	e.Enabled = false
	e.Texture = "rbxassetid://" .. c.tex.id
	if c.tex.grade and GRADES[c.tex.grade] then
		e.FlipbookLayout = GRADES[c.tex.grade]
		e.FlipbookMode = Enum.ParticleFlipbookMode.OneShot
		e.FlipbookFramerate = NumberRange.new(c.fps or 30)
	end
	local cor = c.cor or Color3.new(1, 1, 1)
	e.Color = ColorSequence.new(cor, c.cor2 or cor)
	local t0, t1 = c.tam[1], c.tam[2] or c.tam[1]
	e.Size = NumberSequence.new(t0, t1)
	local tr = c.transp or { 0, 1 }
	e.Transparency = NumberSequence.new({
		NumberSequenceKeypoint.new(0, tr[1]),
		NumberSequenceKeypoint.new(0.7, math.min(1, tr[1] + 0.15)),
		NumberSequenceKeypoint.new(1, tr[2]),
	})
	e.Lifetime = NumberRange.new(c.vida * 0.8, c.vida)
	e.LightEmission = c.luz or 1
	e.LightInfluence = 0
	e.Speed = NumberRange.new((c.vel or 0) * 0.6, c.vel or 0)
	e.SpreadAngle = Vector2.new(c.espalhar or 180, c.espalhar or 180)
	e.Rotation = NumberRange.new(0, c.rot or 360)
	e.RotSpeed = NumberRange.new(-(c.gira or 0), c.gira or 0)
	e.Acceleration = Vector3.new(0, c.sobe or 0, 0)
	e.ZOffset = c.zoff or 0
	if c.chao then
		-- deitado no chão (onda, círculo)
		e.Orientation = Enum.ParticleOrientation.VelocityPerpendicular
		e.EmissionDirection = Enum.NormalId.Top
		e.Speed = NumberRange.new(0.01)
		e.SpreadAngle = Vector2.zero
	end
	e.Parent = a
	e:Emit(qtd)
	Debris:AddItem(a, c.vida + 0.3)
end

local function heroi()
	local p = game:GetService("Players").LocalPlayer
	local char = p.Character
	local r = char and char:FindFirstChild("HumanoidRootPart")
	return r and r.Position
end

local function chao(pos)
	return pos - Vector3.new(0, 2.6, 0)
end

-- Antecipação: círculo mágico girando nos pés do herói + brilho na mão
local function antecipar(cor, k)
	local h = heroi()
	if not h then
		return
	end
	emitir(chao(h) + Vector3.new(0, 0.15, 0), {
		tex = T.circuloMagico,
		cor = cor,
		tam = { 5 * k, 7 * k },
		vida = 0.55,
		qtd = 1,
		chao = true,
		gira = 220,
		transp = { 0.1, 1 },
	})
	emitir(h + Vector3.new(0, 1.5, 0), {
		tex = T.brilho,
		cor = cor,
		tam = { 1.5 * k, 4 * k },
		vida = 0.25,
		qtd = 2,
	})
end

-- Rastro: partículas ao longo do caminho de "de" até "para"
local function rastro(de, para, tex, cor, k, tempoTotal)
	if typeof(de) ~= "Vector3" or typeof(para) ~= "Vector3" then
		return
	end
	local passos = 5
	for i = 1, passos do
		local p = de:Lerp(para, i / passos) + Vector3.new(0, 1.2, 0)
		task.delay((tempoTotal or 0.2) * i / passos, emitir, p, {
			tex = tex,
			cor = cor,
			tam = { 1.6 * k, 0.4 },
			vida = 0.45,
			qtd = 2,
			vel = 1.5,
			gira = 90,
		})
	end
end

-- Impacto: clarão + onda no chão + flipbook do elemento + faíscas
local function impacto(pos, el, k, raio)
	raio = raio or 6
	local corA, corB = COR[el], COR[el .. "Claro"] or COR[el]
	emitir(pos, { tex = T.brilho, cor = corB, tam = { raio * 0.9 * k, 0 }, vida = 0.2, qtd = 1 })
	emitir(chao(pos) + Vector3.new(0, 0.2, 0), {
		tex = el == "gelo" and T.ondaGelo or (el == "fogo" and T.ondaFogo or T.onda),
		cor = corA,
		tam = { raio * 0.4, raio * 2.2 * k },
		vida = 0.45,
		qtd = 1,
		chao = true,
	})
	if el == "gelo" then
		emitir(pos, { tex = T.geada, cor = corB, tam = { raio * 0.8 * k, raio * 1.1 * k }, vida = 0.5, qtd = 2 })
		emitir(pos, {
			tex = T.cristais,
			cor = corA,
			tam = { 0.9 * k, 0.2 },
			vida = 0.7,
			qtd = 10 * k,
			vel = 14,
			sobe = -30,
			gira = 300,
			luz = 0.4,
		})
	elseif el == "raio" then
		emitir(pos, { tex = T.eletricidade, cor = corA, tam = { raio * 0.9 * k, raio * k }, vida = 0.35, qtd = 2 })
		emitir(pos, { tex = T.anelFaisca, cor = corB, tam = { 1, raio * 1.4 * k }, vida = 0.3, qtd = 1 })
	else
		emitir(pos, {
			tex = T.impactoChama,
			cor = corB,
			cor2 = corA,
			tam = { raio * 0.8 * k, raio * 1.2 * k },
			vida = 0.5,
			qtd = 2,
		})
		emitir(pos, {
			tex = T.chama8,
			cor = corA,
			tam = { 1.2 * k, 0.3 },
			vida = 0.8,
			qtd = 8 * k,
			vel = 10,
			sobe = 8,
			luz = 0.8,
		})
	end
end

local Receita = {}

Receita.lancaGelo = function(d, k)
	antecipar(COR.gelo, k)
	local dist = (typeof(d.de) == "Vector3" and typeof(d.para) == "Vector3") and (d.para - d.de).Magnitude or 20
	rastro(d.de, d.para, T.floco, COR.geloClaro, k, dist / 70)
	task.delay(dist / 70, impacto, d.para, "gelo", k, 4)
end

Receita.novaGelo = function(d, k)
	antecipar(COR.gelo, k)
	impacto(d.centro, "gelo", k, d.raio or 11)
	emitir(d.centro, {
		tex = T.floco,
		cor = COR.geloClaro,
		tam = { 1.4 * k, 0.2 },
		vida = 1,
		qtd = 18 * k,
		vel = 18,
		gira = 120,
	})
end

Receita.nevasca = function(d, k)
	antecipar(COR.gelo, k)
	local dur = d.duracao or 3
	for i = 0, math.floor(dur / 0.5) do
		task.delay(i * 0.5, function()
			emitir(d.centro + Vector3.new(0, 1, 0), {
				tex = T.nevoaCristal,
				cor = COR.gelo,
				tam = { (d.raio or 13) * 0.8 * k, (d.raio or 13) * 1.2 * k },
				vida = 0.9,
				qtd = 2,
				gira = 30,
				transp = { 0.3, 1 },
			})
			emitir(d.centro + Vector3.new(0, 12, 0), {
				tex = T.floco,
				cor = COR.geloClaro,
				tam = { 0.9 * k, 0.3 },
				vida = 1.2,
				qtd = 10 * k,
				vel = 6,
				sobe = -18,
				espalhar = 70,
			})
		end)
	end
	task.delay(dur, impacto, d.centro, "gelo", k, d.raio or 13)
end

Receita.correnteRaio = function(d, k)
	antecipar(COR.raio, k)
	for i, p in ipairs(d.pontos or {}) do
		task.delay((i - 1) * 0.07, impacto, p, "raio", k, 3.5)
	end
end

Receita.furiaTrovao = function(d, k)
	antecipar(COR.raio, k)
	for _, p in ipairs(d.pontos or {}) do
		task.delay(0.2, function()
			emitir(p + Vector3.new(0, 6, 0), {
				tex = T.raioAlto,
				cor = COR.raioClaro,
				tam = { 9 * k, 11 * k },
				vida = 0.3,
				qtd = 1,
			})
			impacto(p, "raio", k, 5)
		end)
	end
end

Receita.tempestade = function(_, k)
	antecipar(COR.raio, k * 1.3)
end

Receita.tempestadeGolpe = function(d, k)
	emitir(
		d.pos + Vector3.new(0, 6, 0),
		{ tex = T.raio4, cor = COR.raioClaro, tam = { 8 * k, 10 * k }, vida = 0.25, qtd = 1 }
	)
	impacto(d.pos, "raio", k, 4)
end

Receita.bolaFogo = function(d, k)
	antecipar(COR.fogo, k)
	rastro(d.de, d.para, T.chama8, COR.fogo, k, d.tempo or 0.3)
	task.delay(d.tempo or 0.3, impacto, d.para, "fogo", k, d.raio or 6)
end

Receita.anelChamas = function(d, k)
	antecipar(COR.fogo, k)
	local r = d.raio or 12
	emitir(chao(d.centro) + Vector3.new(0, 0.3, 0), {
		tex = T.ondaFogo,
		cor = COR.fogoClaro,
		cor2 = COR.fogo,
		tam = { 2, r * 2.4 * k },
		vida = 0.55,
		qtd = 1,
		chao = true,
	})
	for i = 1, 8 do
		local ang = i / 8 * math.pi * 2
		local p = d.centro + Vector3.new(math.cos(ang), 0, math.sin(ang)) * r * 0.7
		task.delay(0.1, emitir, p, {
			tex = T.explosaoChama,
			cor = COR.fogoClaro,
			cor2 = COR.fogo,
			tam = { 3 * k, 5 * k },
			vida = 0.5,
			qtd = 1,
		})
	end
end

Receita.meteoro = function(d, k)
	antecipar(COR.fogo, k * 1.3)
	local r = d.raio or 10
	task.delay(d.tempo or 0.9, function()
		emitir(d.centro, {
			tex = T.explosao,
			cor = COR.fogoClaro,
			cor2 = COR.fogo,
			tam = { r * 1.2 * k, r * 2 * k },
			vida = 0.7,
			qtd = 2,
		})
		impacto(d.centro, "fogo", k, r)
		emitir(chao(d.centro) + Vector3.new(0, 0.3, 0), {
			tex = T.chama8,
			cor = COR.fogo,
			tam = { 2.5 * k, 1 },
			vida = 1.6,
			qtd = 14 * k,
			vel = 3,
			sobe = 4,
			espalhar = 60,
		})
	end)
end

Receita.explosaoMorte = function(d, k)
	emitir(
		d.centro,
		{ tex = T.explosaoChama, cor = COR.fogoClaro, cor2 = COR.fogo, tam = { 3 * k, 6 * k }, vida = 0.45, qtd = 1 }
	)
end

Receita.eco = function(d)
	emitir(chao(d.pos) + Vector3.new(0, 0.2, 0), {
		tex = T.anelArcano,
		cor = COR.arcano,
		tam = { 2, 9 },
		vida = 0.5,
		qtd = 1,
		chao = true,
		gira = 180,
	})
end

-- Toca a camada do VFX Studio para uma magia. Nunca quebra o jogo (pcall).
function MagiaVFX.tocar(id, dados)
	local f = Receita[id]
	if not f or type(dados) ~= "table" then
		return
	end
	local estagio = tonumber(dados.estagio) or 1
	local k = 1 + (estagio - 1) * 0.3 -- estágio 2 = 1,3x; estágio 3 = 1,6x
	local ok, erro = pcall(f, dados, k)
	if not ok then
		warn("[MagiaVFX] " .. tostring(id) .. ": " .. tostring(erro))
	end
end

-- Passiva Kori no Yaiba: cristais extras nos acertos de gelo
function MagiaVFX.cristaisGelo(pos, nivel)
	emitir(pos, {
		tex = T.cristais,
		cor = COR.geloClaro,
		tam = { 0.6 + (nivel or 1) * 0.05, 0.1 },
		vida = 0.5,
		qtd = 3,
		vel = 9,
		sobe = -25,
		gira = 300,
		luz = 0.4,
	})
end

return MagiaVFX
