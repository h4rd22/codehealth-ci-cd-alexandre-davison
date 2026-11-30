--!strict
-- Quando VOCÊ pega um ovo ou uma Mistureba rara, o momento tem que parecer especial:
-- explosão de brilhos em volta, notas subindo, faixa no alto da tela com a raridade
-- e, de Lendária para cima, um flash colorido e a câmera dando um "pulo".
-- Só roda no seu cliente (os outros veem a aura da carga, que vem do servidor).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")
local TweenService = game:GetService("TweenService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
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

local NOMES_OVO = {
	raro = "OVO RARO!",
	epico = "OVO ÉPICO!",
	lendario = "OVO LENDÁRIO!!",
	mitico = "OVO MÍTICO!!!",
	secreto = "OVO SECRETO!!!",
}

local function tween(obj: Instance, tempo: number, props: { [string]: any }, estilo: Enum.EasingStyle?)
	local t =
		TweenService:Create(obj, TweenInfo.new(tempo, estilo or Enum.EasingStyle.Quad, Enum.EasingDirection.Out), props)
	t:Play()
	return t
end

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

-- Malhas de efeito do VFX Studio (guardadas no Studio em ReplicatedStorage.EfeitosVFX):
-- Onda (anel no chão), Espiral, Raio (coroa elétrica), Funil e Tornado.
-- Se a pasta não existir, o jogo segue só com as partículas.
local function malhaVFX(
	nome: string,
	cf: CFrame,
	tamanho0: number,
	tamanho1: number,
	tempo: number,
	cor: Color3,
	giro: number,
	transparencia: number,
	subir: number?
)
	local pasta = ReplicatedStorage:FindFirstChild("EfeitosVFX")
	local fonte = pasta and pasta:FindFirstChild(nome)
	if not fonte or not fonte:IsA("BasePart") then
		return
	end
	local p = fonte:Clone() :: BasePart
	local forma = p.Size.Unit
	p.Anchored = true
	p.CanCollide = false
	p.CanQuery = false
	p.CanTouch = false
	p.CastShadow = false
	p.Material = Enum.Material.Neon
	p.Color = cor
	p.Transparency = transparencia
	p.Size = forma * tamanho0
	p.CFrame = cf
	p.Parent = workspace
	local info = TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.Out)
	TweenService:Create(p, info, { Size = forma * tamanho1 }):Play()
	TweenService:Create(p, TweenInfo.new(tempo, Enum.EasingStyle.Quad, Enum.EasingDirection.In), {
		Transparency = 1,
	}):Play()
	local inicio = os.clock()
	local conexao: RBXScriptConnection
	conexao = RunService.RenderStepped:Connect(function()
		local t = os.clock() - inicio
		if t >= tempo or not p.Parent then
			conexao:Disconnect()
			p:Destroy()
			return
		end
		local alto = (subir or 0) * (t / tempo)
		p.CFrame = cf * CFrame.new(0, alto, 0) * CFrame.Angles(0, t * giro, 0)
	end)
end

-- Ondas 3D em volta do jogador: quanto mais rara, mais camadas.
local function efeitos3D(nivel: number, cor: Color3)
	local personagem = jogador.Character
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?
	if not raiz or modoLeve or nivel < 2 then
		return
	end
	local pe = CFrame.new(raiz.Position - Vector3.new(0, 2.8, 0))
	local branco = Color3.new(1, 1, 1)
	malhaVFX("Onda", pe, 4, 16 + nivel * 3, 0.8, cor, 2, 0.1)
	if nivel >= 3 then
		task.delay(0.15, malhaVFX, "Onda", pe, 3, 10 + nivel * 2, 0.7, branco, -3, 0.3)
	end
	if nivel >= 4 then
		malhaVFX("Espiral", pe * CFrame.new(0, 3, 0), 3, 11 + (nivel - 4) * 3, 1.1, cor, 7, 0.25)
	end
	if nivel >= 5 then
		malhaVFX("Funil", pe * CFrame.new(0, 6, 0), 18, 2, 0.4, branco, 5, 0.5)
		task.delay(0.3, malhaVFX, "Raio", pe * CFrame.new(0, 1, 0), 5, 15, 0.9, cor, -5, 0.1)
	end
	if nivel >= 6 then
		task.delay(0.2, malhaVFX, "Tornado", pe * CFrame.new(0, 5, 0), 8, 20, 1.8, cor, 9, 0.2, 8)
	end
end

-- maior raridade dentro da carga (ovos têm o atributo Raridade, Misturebas o atributo Criatura)
local function nivelDaCarga(carga: Instance): (number, string?, boolean)
	local melhor, raridade, ehOvo = 0, nil, false
	for _, d in carga:GetDescendants() do
		local r: string? = nil
		local ovo = false
		local atrR = d:GetAttribute("Raridade")
		local atrC = d:GetAttribute("Criatura")
		if type(atrR) == "string" then
			r, ovo = atrR, true
		elseif type(atrC) == "string" and Config.PorId[atrC] then
			r = Config.PorId[atrC].raridade
		end
		if r then
			local n = table.find(Config.OrdemRaridades, r) or 1
			if n > melhor then
				melhor, raridade, ehOvo = n, r, ovo
			end
		end
	end
	return melhor, raridade, ehOvo
end

local function comemorar(raridade: string, ehOvo: boolean, nivel: number)
	local info = Config.Raridades[raridade]
	local cor = info.cor
	local personagem = jogador.Character
	local raiz = personagem and personagem:FindFirstChild("HumanoidRootPart") :: BasePart?

	-- 1) explosão de brilhos em volta do jogador
	if raiz and not modoLeve then
		local anexo = Instance.new("Attachment")
		anexo.Position = Vector3.new(0, 3, 0)
		anexo.Parent = raiz
		local estouro = Instance.new("ParticleEmitter")
		estouro.Texture = "rbxasset://textures/particles/sparkles_main.dds"
		estouro.Color = ColorSequence.new(cor, Color3.new(1, 1, 1))
		estouro.Size = NumberSequence.new({
			NumberSequenceKeypoint.new(0, 0.9 + nivel * 0.15),
			NumberSequenceKeypoint.new(1, 0),
		})
		estouro.Lifetime = NumberRange.new(0.5, 0.9 + nivel * 0.1)
		estouro.Speed = NumberRange.new(10, 16 + nivel * 3)
		estouro.Drag = 4
		estouro.SpreadAngle = Vector2.new(180, 180)
		estouro.LightEmission = 1
		estouro.Enabled = false
		estouro.Parent = anexo
		estouro:Emit(10 + nivel * 8)
		if nivel >= 4 then
			-- segunda onda, mais alta, para as lendárias
			task.delay(0.25, function()
				estouro:Emit(20 + (nivel - 4) * 15)
			end)
		end
		task.delay(2.5, function()
			anexo:Destroy()
		end)
	end

	-- 1b) ondas, espiral e tornado feitos com as malhas do VFX Studio
	efeitos3D(nivel, cor)

	-- 2) notas subindo (mais notas quanto mais rara)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PegouRaro"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 90
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")
	if somLigado then
		local brilho = Instance.new("Sound")
		brilho.SoundId = "rbxassetid://9116394545" -- brilho mágico curto (Pro Sound Effects)
		brilho.Volume = 0.3 + nivel * 0.06
		brilho.Parent = gui
		brilho:Play()
	end
	task.spawn(function()
		for i = 1, 2 + nivel do
			tocar(gui, 0.9 + i * 0.14, 0.35)
			task.wait(0.06)
		end
	end)

	-- 3) faixa no alto da tela
	local faixa = Instance.new("TextLabel")
	faixa.AnchorPoint = Vector2.new(0.5, 0.5)
	faixa.Position = UDim2.fromScale(0.5, 0.18)
	faixa.Size = UDim2.fromScale(0.5, 0.065)
	faixa.BackgroundTransparency = 1
	faixa.Font = Enum.Font.FredokaOne
	faixa.TextScaled = true
	faixa.Text = if ehOvo
		then (NOMES_OVO[raridade] or ("OVO " .. string.upper(info.nome) .. "!"))
		else ("PEGOU UMA " .. string.upper(info.nome) .. "!")
	faixa.TextColor3 = cor
	faixa.Parent = gui
	local contorno = Instance.new("UIStroke")
	contorno.Thickness = 3
	contorno.Color = Color3.fromRGB(28, 18, 48)
	contorno.Parent = faixa
	local escala = Instance.new("UIScale")
	escala.Scale = 0.2
	escala.Parent = faixa
	tween(escala, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	local subtitulo: TextLabel? = nil
	if ehOvo then
		local s = faixa:Clone()
		s.Position = UDim2.fromScale(0.5, 0.235)
		s.Size = UDim2.fromScale(0.4, 0.032)
		s.Text = "Leve para a sua base antes que roubem!"
		s.TextColor3 = Color3.new(1, 1, 1)
		s.Parent = gui
		subtitulo = s
	end

	-- 4) Lendária para cima: flash colorido e a câmera dá um pulo
	if nivel >= 4 and not modoLeve then
		local flash = Instance.new("Frame")
		flash.Size = UDim2.fromScale(1, 1)
		flash.BackgroundColor3 = cor
		flash.BackgroundTransparency = 0.35
		flash.BorderSizePixel = 0
		flash.ZIndex = 0
		flash.Parent = gui
		tween(flash, 0.6, { BackgroundTransparency = 1 })
		local camera = workspace.CurrentCamera
		if camera then
			local fov = camera.FieldOfView
			camera.FieldOfView = fov + 8 + (nivel - 4) * 4
			tween(camera, 0.5, { FieldOfView = fov }, Enum.EasingStyle.Back)
		end
	end

	task.delay(1.8 + nivel * 0.2, function()
		tween(faixa, 0.4, { TextTransparency = 1 })
		tween(contorno, 0.4, { Transparency = 1 })
		if subtitulo then
			tween(subtitulo, 0.4, { TextTransparency = 1 })
			local c = subtitulo:FindFirstChildOfClass("UIStroke")
			if c then
				tween(c, 0.4, { Transparency = 1 })
			end
		end
		task.wait(0.45)
		gui:Destroy()
	end)
end

-- COMBO: cada ovo a mais que você carrega ao mesmo tempo mostra "x2", "x3"...
-- com uma nota mais aguda a cada um. Um rótulo só, reaproveitado (sem lixo na tela).
local telaCombo = Instance.new("ScreenGui")
telaCombo.Name = "Combo"
telaCombo.IgnoreGuiInset = true
telaCombo.DisplayOrder = 85
telaCombo.ResetOnSpawn = false
telaCombo.Parent = jogador:WaitForChild("PlayerGui")
local rotuloCombo = Instance.new("TextLabel")
rotuloCombo.AnchorPoint = Vector2.new(0.5, 0.5)
rotuloCombo.Position = UDim2.fromScale(0.5, 0.32)
rotuloCombo.Size = UDim2.fromScale(0.3, 0.06)
rotuloCombo.BackgroundTransparency = 1
rotuloCombo.Font = Enum.Font.FredokaOne
rotuloCombo.TextScaled = true
rotuloCombo.TextColor3 = Color3.fromRGB(255, 220, 80)
rotuloCombo.Visible = false
rotuloCombo.Parent = telaCombo
local contornoCombo = Instance.new("UIStroke")
contornoCombo.Thickness = 3
contornoCombo.Color = Color3.fromRGB(28, 18, 48)
contornoCombo.Parent = rotuloCombo
local escalaCombo = Instance.new("UIScale")
escalaCombo.Parent = rotuloCombo
local CORES_COMBO = {
	Color3.fromRGB(255, 220, 80),
	Color3.fromRGB(255, 150, 60),
	Color3.fromRGB(255, 90, 160),
	Color3.fromRGB(170, 110, 255),
	Color3.fromRGB(90, 220, 255),
}
local idCombo = 0
local function mostrarCombo(n: number)
	idCombo += 1
	local meu = idCombo
	rotuloCombo.Text = "COMBO x" .. n .. "!"
	rotuloCombo.TextColor3 = CORES_COMBO[math.min(n - 1, #CORES_COMBO)]
	rotuloCombo.TextTransparency = 0
	contornoCombo.Transparency = 0
	rotuloCombo.Visible = true
	escalaCombo.Scale = 0.5 + math.min(n, 6) * 0.05
	tween(escalaCombo, 0.3, { Scale = 1 + math.min(n, 6) * 0.08 }, Enum.EasingStyle.Back)
	tocar(telaCombo, 1 + n * 0.12, 0.4)
	task.delay(1.4, function()
		if meu == idCombo then
			tween(rotuloCombo, 0.3, { TextTransparency = 1 })
			tween(contornoCombo, 0.3, { Transparency = 1 })
		end
	end)
end

local function contarOvos(carga: Instance): number
	local n = 0
	for _, d in carga:GetDescendants() do
		if type(d:GetAttribute("Raridade")) == "string" then
			n += 1
		end
	end
	return n
end
local ultimosOvos = 0

-- O servidor refaz a carga toda vez que ela muda; só comemora quando a raridade
-- mais alta carregada SOBE (pegar o 2º ovo comum depois de um lendário não repete).
local ultimoNivel = 0
local soltouEm = 0

local function vigiar(personagem: Model)
	ultimoNivel = 0
	personagem.ChildAdded:Connect(function(filho)
		if filho.Name ~= "Carga" then
			return
		end
		task.wait() -- deixa as peças chegarem
		local nivel, raridade, ehOvo = nivelDaCarga(filho)
		-- ficou mais de 1 s sem carregar nada: começa do zero
		if soltouEm > 0 and os.clock() - soltouEm > 1 then
			ultimoNivel = 0
			ultimosOvos = 0
		end
		if raridade and nivel >= 2 and nivel > ultimoNivel then
			comemorar(raridade, ehOvo, nivel)
		end
		ultimoNivel = math.max(ultimoNivel, nivel)
		local ovos = contarOvos(filho)
		if ovos >= 2 and ovos > ultimosOvos then
			mostrarCombo(ovos)
		end
		ultimosOvos = ovos
	end)
	personagem.ChildRemoved:Connect(function(filho)
		if filho.Name == "Carga" then
			soltouEm = os.clock()
		end
	end)
end

if jogador.Character then
	vigiar(jogador.Character)
end
jogador.CharacterAdded:Connect(vigiar)

-- Lendária ou mais rara chocando na base: as mesmas ondas 3D em volta de você
local chocou = remotes:WaitForChild("Chocou") :: RemoteEvent
chocou.OnClientEvent:Connect(function(id: any)
	local def = type(id) == "string" and Config.PorId[id]
	if def then
		local info = Config.Raridades[def.raridade]
		local nivel = table.find(Config.OrdemRaridades, def.raridade) or 1
		-- Lendária+ abre a revelação em tela cheia (Visual.client): as ondas vêm quando ela some
		task.spawn(function()
			local telas = jogador:WaitForChild("PlayerGui")
			if nivel >= 4 then
				task.wait(0.3)
				local limite = os.clock() + 12
				while telas:FindFirstChild("Revelacao") and os.clock() < limite do
					task.wait(0.1)
				end
			end
			efeitos3D(nivel, info.cor)
		end)
	end
end)
