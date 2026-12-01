--!strict
-- Efeitos só de tela nas Misturebas (não pesa no servidor):
-- - Arco-íris: as cores do degradê ficam andando devagar.
-- Só atualiza as que estão perto da câmera e no máximo 12 vezes por segundo.

local CollectionService = game:GetService("CollectionService")
local RunService = game:GetService("RunService")

local DISTANCIA = 80
local INTERVALO = 1 / 12

type Info = { corpo: BasePart?, partes: { { parte: BasePart, matiz: number } }, tentativas: number? }
local arcoiris: { [Instance]: Info } = {}

local function adicionar(modelo: Instance)
	if not modelo:IsA("Model") then
		return
	end
	local antes = arcoiris[modelo]
	local info: Info = { corpo = modelo.PrimaryPart, partes = {}, tentativas = (antes and antes.tentativas or 0) + 1 }
	for _, p in modelo:GetDescendants() do
		local m = p:GetAttribute("Matiz")
		if p:IsA("BasePart") and type(m) == "number" then
			table.insert(info.partes, { parte = p, matiz = m })
		end
	end
	arcoiris[modelo] = info
end

CollectionService:GetInstanceAddedSignal("Arcoiris"):Connect(adicionar)
CollectionService:GetInstanceRemovedSignal("Arcoiris"):Connect(function(modelo)
	arcoiris[modelo] = nil
end)
for _, modelo in CollectionService:GetTagged("Arcoiris") do
	adicionar(modelo)
end

local acumulado = 0
RunService.Heartbeat:Connect(function(dt)
	acumulado += dt
	if acumulado < INTERVALO then
		return
	end
	acumulado = 0
	local camera = workspace.CurrentCamera
	if not camera then
		return
	end
	local deslocamento = (os.clock() * 0.15) % 1
	local olho = camera.CFrame.Position
	for _, info in arcoiris do
		local corpo = info.corpo
		-- LEVE: tenta de novo só algumas vezes (antes varria o modelo 12x por segundo para sempre)
		if #info.partes == 0 and corpo and corpo.Parent and (info.tentativas or 0) < 30 then
			adicionar(corpo.Parent) -- peças ainda chegando (streaming)
			continue
		end
		if corpo and corpo.Parent and (corpo.Position - olho).Magnitude < DISTANCIA then
			for _, item in info.partes do
				item.parte.Color = Color3.fromHSV((item.matiz + deslocamento) % 1, 0.6, 1)
			end
		end
	end
end)

------------------------------------------------------------------------
-- Revelação das raras: quando você choca uma Lendária, Mítica ou Secreta,
-- a tela escurece, um brilho cresce, explode num flash e a Mistureba aparece
-- em 3D girando, com raios de luz e o nome da raridade.
------------------------------------------------------------------------
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Modelos = require(Shared:WaitForChild("Modelos"))
local Poder = require(Shared:WaitForChild("Poder"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local jogador = Players.LocalPlayer
local somLigado, modoLeve = true, false
local estadoRemoto = remotes:WaitForChild("Estado") :: RemoteEvent
estadoRemoto.OnClientEvent:Connect(function(estado: any)
	if type(estado) == "table" and type(estado.ajustes) == "table" then
		somLigado = estado.ajustes.som ~= false
		modoLeve = estado.ajustes.leve == true
	end
end)

local TITULOS = { lendario = "LENDÁRIA!", mitico = "MÍTICA!!", secreto = "SECRETA!!!" }

local function tocar(pai: Instance, tom: number, volume: number)
	if not somLigado then
		return
	end
	local som = Instance.new("Sound")
	som.SoundId = "rbxasset://sounds/electronicpingshort.wav"
	som.PlaybackSpeed = tom
	som.Volume = volume
	som.Parent = pai
	som:Play()
	som.Ended:Once(function()
		som:Destroy()
	end)
end

local function tween(obj: Instance, tempo: number, props: { [string]: any }, estilo: Enum.EasingStyle?)
	local t =
		TweenService:Create(obj, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

-- Raio desenhado na tela (2D): ziguezague branco com borda colorida que some rápido.
local function raio2D(pai: GuiObject, a: Vector2, b: Vector2, cor: Color3, grossura: number)
	local d = b - a
	if d.Magnitude < 1 then
		return
	end
	local normal = Vector2.new(-d.Y, d.X).Unit
	local pts = { a }
	local n = 6
	for k = 1, n - 1 do
		table.insert(pts, a + d * (k / n) + normal * (math.random() - 0.5) * d.Magnitude * 0.16)
	end
	table.insert(pts, b)
	local grupo = Instance.new("CanvasGroup")
	grupo.Size = UDim2.fromScale(1, 1)
	grupo.BackgroundTransparency = 1
	grupo.ZIndex = 8
	for i = 1, #pts - 1 do
		local p0, p1 = pts[i], pts[i + 1]
		local seg = p1 - p0
		local f = Instance.new("Frame")
		f.AnchorPoint = Vector2.new(0.5, 0.5)
		f.Position = UDim2.fromOffset((p0.X + p1.X) / 2, (p0.Y + p1.Y) / 2)
		f.Size = UDim2.fromOffset(seg.Magnitude + grossura, grossura)
		f.Rotation = math.deg(math.atan2(seg.Y, seg.X))
		f.BackgroundColor3 = Color3.new(1, 1, 1)
		f.BorderSizePixel = 0
		local borda = Instance.new("UIStroke")
		borda.Color = cor
		borda.Thickness = grossura * 0.9
		borda.Parent = f
		f.Parent = grupo
	end
	grupo.Parent = pai
	local t = TweenService:Create(grupo, TweenInfo.new(0.22), { GroupTransparency = 1 })
	t:Play()
	t.Completed:Once(function()
		grupo:Destroy()
	end)
end

-- um raio caindo da borda da tela até o centro (ou atravessando a tela)
local function raioNaTela(gui: ScreenGui, cor: Color3, alvo: Vector2?)
	local w, h = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
	if w < 10 then
		return
	end
	local ang = math.random() * math.pi * 2
	local borda = Vector2.new(w / 2 + math.cos(ang) * w * 0.7, h / 2 + math.sin(ang) * h * 0.7)
	local fim = alvo or Vector2.new(w * (0.3 + math.random() * 0.4), h * (0.3 + math.random() * 0.4))
	raio2D(gui :: any, borda, fim, cor, math.max(4, h / 120))
end

local revelando = 0
local function revelar(id: string)
	local def = Config.PorId[id]
	if not def then
		return
	end
	local nivel = table.find(Config.OrdemRaridades, def.raridade) or 1
	if nivel < 4 then
		return
	end
	revelando += 1
	local meu = revelando
	local info = Config.Raridades[def.raridade]
	local mut = def.mutacao and Config.MutacaoPorId[def.mutacao]
	local cor = info.cor
	local extra = nivel - 4 -- 0 lendária, 1 mítica, 2 secreta

	local gui = Instance.new("ScreenGui")
	gui.Name = "Revelacao"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 100
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")

	local fundo = Instance.new("Frame")
	fundo.Size = UDim2.fromScale(1, 1)
	fundo.BackgroundColor3 = Color3.new(0, 0, 0)
	fundo.BackgroundTransparency = 1
	fundo.BorderSizePixel = 0
	fundo.Parent = gui
	tween(fundo, 0.25, { BackgroundTransparency = 0.3 - extra * 0.08 })

	-- 1) brilho crescendo no meio, com notas subindo
	local bola = Instance.new("Frame")
	bola.AnchorPoint = Vector2.new(0.5, 0.5)
	bola.Position = UDim2.fromScale(0.5, 0.48)
	bola.Size = UDim2.fromOffset(20, 20)
	bola.BackgroundColor3 = cor
	bola.BorderSizePixel = 0
	bola.Parent = gui
	local canto = Instance.new("UICorner")
	canto.CornerRadius = UDim.new(0.5, 0)
	canto.Parent = bola
	local contorno = Instance.new("UIStroke")
	contorno.Color = Color3.new(1, 1, 1)
	contorno.Thickness = 4
	contorno.Parent = bola
	local carga = 0.7 + extra * 0.25
	local tipoPoder = Poder.de(def.base or id)
	if tipoPoder then
		carga += 0.35 -- um pouquinho mais de suspense: raios caindo na bola
		local corRaio = tipoPoder.cor
		task.spawn(function()
			local fim = os.clock() + carga
			while os.clock() < fim and gui.Parent do
				local w, h = gui.AbsoluteSize.X, gui.AbsoluteSize.Y
				raioNaTela(gui, corRaio, Vector2.new(w * 0.5, h * 0.48))
				tocar(gui, 0.3 + math.random() * 0.15, 0.25)
				task.wait(if modoLeve then 0.3 else 0.13)
			end
		end)
	end
	tween(bola, carga, { Size = UDim2.fromOffset(150 + extra * 40, 150 + extra * 40) }, Enum.EasingStyle.Quint)
	task.spawn(function()
		local notas = 5 + extra * 2
		for i = 1, notas do
			tocar(gui, 0.7 + i * 0.12, 0.4)
			task.wait(carga / notas)
		end
		tocar(gui, 2.2, 0.6)
		tocar(gui, 1.1, 0.6)
		if somLigado then
			local estouro = Instance.new("Sound")
			estouro.SoundId = "rbxassetid://9125640290" -- puf mágico (Pro Sound Effects)
			estouro.Volume = 0.7
			estouro.Parent = gui
			estouro:Play()
		end
	end)
	task.wait(carga)
	if meu ~= revelando then
		gui:Destroy()
		return
	end

	-- 2) flash e explosão
	bola:Destroy()
	local flash = Instance.new("Frame")
	flash.Size = UDim2.fromScale(1, 1)
	flash.BackgroundColor3 = Color3.new(1, 1, 1)
	flash.BackgroundTransparency = 0
	flash.BorderSizePixel = 0
	flash.ZIndex = 10
	flash.Parent = gui
	tween(flash, 0.5, { BackgroundTransparency = 1 })
	if tipoPoder then
		-- segundo clarão colorido (trovão) e uma onda de choque saindo do meio
		task.delay(0.16, function()
			flash.BackgroundColor3 = tipoPoder.cor
			flash.BackgroundTransparency = 0.25
			tween(flash, 0.45, { BackgroundTransparency = 1 })
		end)
		local onda = Instance.new("Frame")
		onda.AnchorPoint = Vector2.new(0.5, 0.5)
		onda.Position = UDim2.fromScale(0.5, 0.48)
		onda.Size = UDim2.fromOffset(40, 40)
		onda.BackgroundTransparency = 1
		onda.ZIndex = 9
		local cantoOnda = Instance.new("UICorner")
		cantoOnda.CornerRadius = UDim.new(0.5, 0)
		cantoOnda.Parent = onda
		local aspectoOnda = Instance.new("UIAspectRatioConstraint")
		aspectoOnda.Parent = onda
		local linha = Instance.new("UIStroke")
		linha.Color = tipoPoder.cor
		linha.Thickness = 14
		linha.Parent = onda
		onda.Parent = gui
		tween(onda, 0.6, { Size = UDim2.fromScale(1.6, 1.6) })
		tween(linha, 0.6, { Transparency = 1, Thickness = 2 })
		task.delay(0.65, function()
			onda:Destroy()
		end)
		for _ = 1, if modoLeve then 2 else 5 do
			raioNaTela(gui, tipoPoder.cor, nil)
		end
	end

	-- raios girando
	local raios = Instance.new("Frame")
	raios.AnchorPoint = Vector2.new(0.5, 0.5)
	raios.Position = UDim2.fromScale(0.5, 0.48)
	raios.Size = UDim2.fromOffset(10, 10)
	raios.BackgroundTransparency = 1
	raios.Parent = gui
	if not modoLeve then
		local n = 8 + extra * 4
		for i = 1, n do
			local r = Instance.new("Frame")
			r.AnchorPoint = Vector2.new(0.5, 0.5)
			r.Position = UDim2.fromScale(0.5, 0.5)
			r.Size = UDim2.fromOffset(1600, 60)
			r.Rotation = i * 180 / n
			r.BackgroundColor3 = if i % 2 == 0 then Color3.new(1, 1, 1) else cor
			r.BackgroundTransparency = 0.55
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
	end

	-- a Mistureba em 3D
	local vp = Instance.new("ViewportFrame")
	vp.AnchorPoint = Vector2.new(0.5, 0.5)
	vp.Position = UDim2.fromScale(0.5, 0.46)
	vp.Size = UDim2.fromScale(0.6, 0.6)
	vp.BackgroundTransparency = 1
	vp.Ambient = Color3.fromRGB(200, 200, 210)
	vp.LightColor = Color3.new(1, 1, 1)
	vp.LightDirection = Vector3.new(-1, -1.5, -1)
	vp.Parent = gui
	local aspecto = Instance.new("UIAspectRatioConstraint")
	aspecto.AspectRatio = 1
	aspecto.Parent = vp
	local modelo = Modelos.modelo(id)
	for _, d in modelo:GetDescendants() do
		if d:IsA("BillboardGui") or d:IsA("ParticleEmitter") or d:IsA("Light") then
			d:Destroy()
		end
	end
	modelo:PivotTo(CFrame.new())
	modelo.Parent = vp
	local caixaCf, caixa = modelo:GetBoundingBox()
	local centro = caixaCf.Position
	local raio = caixa.Magnitude / 2
	local camera = Instance.new("Camera")
	camera.FieldOfView = 40
	camera.Parent = vp
	vp.CurrentCamera = camera
	local distancia = raio / math.tan(math.rad(20)) * 0.7
	-- eletricidade e bolha de energia em volta do bicho (peças Neon aparecem no ViewportFrame)
	local estadoPoder = if tipoPoder then Poder.criar(modelo, tipoPoder, modelo, true, modoLeve) else nil

	-- título
	local titulo = Instance.new("TextLabel")
	titulo.AnchorPoint = Vector2.new(0.5, 0.5)
	titulo.Position = UDim2.fromScale(0.5, 0.13)
	titulo.Size = UDim2.fromScale(0.9, 0.12)
	titulo.BackgroundTransparency = 1
	titulo.Font = Enum.Font.FredokaOne
	titulo.TextScaled = true
	titulo.Text = TITULOS[def.raridade] or info.nome
	titulo.TextColor3 = cor
	titulo.Parent = gui
	local borda = Instance.new("UIStroke")
	borda.Thickness = 4
	borda.Color = Color3.new(1, 1, 1)
	borda.Parent = titulo
	local nome = titulo:Clone()
	nome.Position = UDim2.fromScale(0.5, 0.8)
	nome.Size = UDim2.fromScale(0.8, 0.07)
	nome.Text = def.nome
	nome.TextColor3 = cor -- nome na cor da raridade (só Lendária+ chega aqui)
	local bordaNome = nome:FindFirstChildOfClass("UIStroke")
	if bordaNome then
		bordaNome.Color = Color3.new(0, 0, 0)
	end
	nome.Parent = gui
	if mut then
		local tagMut = nome:Clone()
		tagMut.Position = UDim2.fromScale(0.5, 0.87)
		tagMut.Size = UDim2.fromScale(0.6, 0.05)
		tagMut.Text = "MUTAÇÃO " .. string.upper(mut.nome) .. "!"
		tagMut.TextColor3 = mut.cor
		tagMut.Parent = gui
	end
	local rotulos = { titulo, nome }
	if tipoPoder then
		local poderTxt = nome:Clone()
		poderTxt.Position = UDim2.fromScale(0.5, 0.215)
		poderTxt.Size = UDim2.fromScale(0.7, 0.055)
		poderTxt.Text = if extra >= 2 then "PODER MÁXIMO!" else "PODER LIBERADO!"
		poderTxt.TextColor3 = tipoPoder.cor
		poderTxt.Parent = gui
		table.insert(rotulos, poderTxt)
	end
	for _, rotulo in rotulos do
		local escala = Instance.new("UIScale")
		escala.Scale = 0.2
		escala.Parent = rotulo
		tween(escala, 0.5, { Scale = 1 }, Enum.EasingStyle.Back)
	end

	-- anima: câmera chega perto, Mistureba gira, raios giram, tela treme um pouco
	local duracao = 2.6 + extra * 0.5 + (if tipoPoder then 0.9 else 0)
	local proximoRaio = 0
	local inicio = os.clock()
	local conexao
	conexao = RunService.RenderStepped:Connect(function()
		local t = os.clock() - inicio
		local chegada = 1 - (1 - math.min(t / 0.6, 1)) ^ 3
		local d = distancia * (2.4 - 1.4 * chegada)
		local ang = t * 1.6 + math.pi
		camera.CFrame = CFrame.lookAt(centro + Vector3.new(math.sin(ang) * d, raio * 0.35, math.cos(ang) * d), centro)
		raios.Rotation = t * (25 + extra * 15)
		local tremor = math.max(0, 0.4 - t) * (6 + extra * 6)
		vp.Position = UDim2.new(0.5, math.random(-10, 10) * tremor / 10, 0.46, math.random(-10, 10) * tremor / 10)
		if estadoPoder and tipoPoder then
			Poder.passo(estadoPoder, os.clock())
			-- título pisca entre a cor da raridade e a cor do poder, como lâmpada em curto
			titulo.TextColor3 = if math.floor(t * 8) % 2 == 0 then cor else tipoPoder.cor
			if t > 0.4 and t >= proximoRaio and t < duracao - 0.6 then
				proximoRaio = t + (if modoLeve then 0.9 else 0.45) + math.random() * 0.3
				raioNaTela(gui, tipoPoder.cor, nil)
			end
		end
	end)

	task.wait(duracao)
	conexao:Disconnect()
	if meu ~= revelando then
		gui:Destroy()
		return
	end
	-- some devagar e deixa o cartão normal de chocar aparecer
	for _, d in gui:GetDescendants() do
		if d:IsA("Frame") then
			tween(d, 0.35, { BackgroundTransparency = 1 })
		elseif d:IsA("TextLabel") then
			tween(d, 0.35, { TextTransparency = 1 })
		elseif d:IsA("UIStroke") then
			tween(d, 0.35, { Transparency = 1 })
		elseif d:IsA("ViewportFrame") then
			tween(d, 0.35, { ImageTransparency = 1 })
		end
	end
	task.wait(0.4)
	gui:Destroy()
end

local chocou = remotes:WaitForChild("Chocou") :: RemoteEvent
chocou.OnClientEvent:Connect(function(id: any)
	if type(id) == "string" then
		task.spawn(revelar, id)
	end
end)
