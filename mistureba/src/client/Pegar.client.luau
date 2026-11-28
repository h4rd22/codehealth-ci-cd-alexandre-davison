--!strict
-- Quando VOCÊ pega um ovo ou uma Mistureba rara, o momento tem que parecer especial:
-- explosão de brilhos em volta, notas subindo, faixa no alto da tela com a raridade
-- e, de Lendária para cima, um flash colorido e a câmera dando um "pulo".
-- Só roda no seu cliente (os outros veem a aura da carga, que vem do servidor).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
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

	-- 2) notas subindo (mais notas quanto mais rara)
	local gui = Instance.new("ScreenGui")
	gui.Name = "PegouRaro"
	gui.IgnoreGuiInset = true
	gui.DisplayOrder = 90
	gui.ResetOnSpawn = false
	gui.Parent = jogador:WaitForChild("PlayerGui")
	task.spawn(function()
		for i = 1, 2 + nivel do
			tocar(gui, 0.9 + i * 0.14, 0.35)
			task.wait(0.06)
		end
	end)

	-- 3) faixa no alto da tela
	local faixa = Instance.new("TextLabel")
	faixa.AnchorPoint = Vector2.new(0.5, 0.5)
	faixa.Position = UDim2.fromScale(0.5, 0.2)
	faixa.Size = UDim2.fromScale(0.7, 0.09)
	faixa.BackgroundTransparency = 1
	faixa.Font = Enum.Font.FredokaOne
	faixa.TextScaled = true
	faixa.Text = if ehOvo
		then (NOMES_OVO[raridade] or ("OVO " .. string.upper(info.nome) .. "!"))
		else ("PEGOU UMA " .. string.upper(info.nome) .. "!")
	faixa.TextColor3 = cor
	faixa.Parent = gui
	local contorno = Instance.new("UIStroke")
	contorno.Thickness = 4
	contorno.Color = Color3.fromRGB(28, 18, 48)
	contorno.Parent = faixa
	local escala = Instance.new("UIScale")
	escala.Scale = 0.2
	escala.Parent = faixa
	tween(escala, 0.4, { Scale = 1 }, Enum.EasingStyle.Back)
	local subtitulo: TextLabel? = nil
	if ehOvo then
		local s = faixa:Clone()
		s.Position = UDim2.fromScale(0.5, 0.27)
		s.Size = UDim2.fromScale(0.5, 0.045)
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
		end
		if raridade and nivel >= 2 and nivel > ultimoNivel then
			comemorar(raridade, ehOvo, nivel)
		end
		ultimoNivel = math.max(ultimoNivel, nivel)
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
