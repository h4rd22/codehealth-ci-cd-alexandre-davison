--!strict
-- Placar global: as 10 maiores rendas de todos os servidores, num painel grande no mapa.
-- Usa OrderedDataStore; tudo dentro de pcall porque o Roblox às vezes falha.

local DataStoreService = game:GetService("DataStoreService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Util = require(ReplicatedStorage.Shared.Util)
local Mapa = require(script.Parent.Mapa)

local Placar = {}

local ENVIAR_SEGUNDOS = 120
local LER_SEGUNDOS = 60
local TOP = 10

local nomes: { [number]: string } = {}
local function nomeDe(userId: number): string
	if nomes[userId] then
		return nomes[userId]
	end
	local ok, nome = pcall(Players.GetNameFromUserIdAsync, Players, userId)
	local n = if ok and type(nome) == "string" then nome else "Jogador"
	nomes[userId] = n
	return n
end

local function construirPainel(): { TextLabel }
	local painel = Instance.new("Part")
	painel.Name = "PlacarGlobal"
	painel.Anchored = true
	painel.CanCollide = true
	painel.Size = Vector3.new(22, 26, 1)
	painel.CFrame = CFrame.new(0, 13, -(Mapa.RAIO_CAMPO + 10))
	painel.Color = Color3.fromRGB(45, 35, 85)
	painel.Material = Enum.Material.SmoothPlastic
	painel.Parent = workspace
	local moldura = Instance.new("SelectionBox")
	moldura.Adornee = painel
	moldura.Color3 = Color3.fromRGB(255, 205, 60)
	moldura.LineThickness = 0.25
	moldura.Parent = painel

	local gui = Instance.new("SurfaceGui")
	gui.Face = Enum.NormalId.Back -- o lado de trás (+Z) olha para o campo
	gui.CanvasSize = Vector2.new(440, 520)
	gui.LightInfluence = 0
	gui.Parent = painel
	local lista = Instance.new("UIListLayout")
	lista.Padding = UDim.new(0, 4)
	lista.HorizontalAlignment = Enum.HorizontalAlignment.Center
	lista.Parent = gui
	local function texto(conteudo: string, cor: Color3, altura: number): TextLabel
		local t = Instance.new("TextLabel")
		t.Size = UDim2.new(1, -20, 0, altura)
		t.BackgroundTransparency = 1
		t.Font = Enum.Font.FredokaOne
		t.TextScaled = true
		t.Text = conteudo
		t.TextColor3 = cor
		t.TextStrokeTransparency = 0.2
		t.Parent = gui
		return t
	end
	texto("MAIORES RENDAS", Color3.fromRGB(255, 220, 80), 56)
	texto("de todos os servidores", Color3.fromRGB(210, 210, 240), 24)
	local linhas = {}
	local cores = { Color3.fromRGB(255, 215, 0), Color3.fromRGB(220, 220, 235), Color3.fromRGB(230, 150, 80) }
	for i = 1, TOP do
		table.insert(linhas, texto(i .. ". ...", cores[i] or Color3.new(1, 1, 1), 40))
	end
	return linhas
end

function Placar.iniciar(rendaDe: (jogador: Player) -> number)
	local ok, store = pcall(function()
		return DataStoreService:GetOrderedDataStore("Mistureba_maioresRendas")
	end)
	local linhas = construirPainel()
	if not ok or not store then
		linhas[1].Text = "Placar indisponível"
		return
	end
	local loja = store :: OrderedDataStore

	task.spawn(function()
		while true do
			for _, jogador in Players:GetPlayers() do
				local valor = math.floor(rendaDe(jogador))
				if valor > 0 then
					pcall(loja.SetAsync, loja, tostring(jogador.UserId), valor)
				end
				task.wait(1)
			end
			task.wait(ENVIAR_SEGUNDOS)
		end
	end)

	task.spawn(function()
		task.wait(5)
		while true do
			local okLer, paginas = pcall(loja.GetSortedAsync, loja, false, TOP)
			if okLer and paginas then
				local pagina = (paginas :: DataStorePages):GetCurrentPage()
				for i = 1, TOP do
					local item = pagina[i]
					if item then
						local id = tonumber(item.key) or 0
						linhas[i].Text = string.format("%d. %s  %s/s", i, nomeDe(id), Util.numero(item.value))
					else
						linhas[i].Text = i .. ". ---"
					end
				end
			end
			task.wait(LER_SEGUNDOS)
		end
	end)
end

return Placar
