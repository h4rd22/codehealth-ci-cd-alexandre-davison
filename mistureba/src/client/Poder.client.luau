--!strict
-- Raios e aura de energia nas Misturebas com poder (shared/Poder.luau).
-- O servidor marca o modelo com a tag "Poder"; aqui o cliente desenha a eletricidade.
-- Leve: só as 4 mais perto da câmera (até 70 studs), 15 atualizações por segundo,
-- e no modo leve metade dos raios.

local CollectionService = game:GetService("CollectionService")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local RunService = game:GetService("RunService")

local Shared = ReplicatedStorage:WaitForChild("Shared")
local Config = require(Shared:WaitForChild("Config"))
local Poder = require(Shared:WaitForChild("Poder"))
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local DISTANCIA = 70
local MAXIMO = 4
local INTERVALO = 1 / 15

local modoLeve = false
local estadoRemoto = remotes:WaitForChild("Estado") :: RemoteEvent
estadoRemoto.OnClientEvent:Connect(function(estado: any)
	if type(estado) == "table" and type(estado.ajustes) == "table" then
		modoLeve = estado.ajustes.leve == true
	end
end)

local pasta = Instance.new("Folder")
pasta.Name = "PoderLocal"
pasta.Parent = workspace

local marcados: { [Model]: boolean } = {}
local ativos: { [Model]: Poder.Estado } = {}

local function tipoDe(modelo: Model): Poder.Tipo?
	local id = modelo:GetAttribute("Criatura")
	if type(id) ~= "string" then
		return nil
	end
	local def = Config.PorId[id]
	return Poder.de(if def then def.base or def.id else id)
end

local function desligar(modelo: Model)
	local estado = ativos[modelo]
	if estado then
		Poder.destruir(estado)
		ativos[modelo] = nil
	end
end

local function marcar(inst: Instance)
	if inst:IsA("Model") then
		marcados[inst] = true
	end
end
CollectionService:GetInstanceAddedSignal("Poder"):Connect(marcar)
CollectionService:GetInstanceRemovedSignal("Poder"):Connect(function(inst)
	if inst:IsA("Model") then
		marcados[inst] = nil
		desligar(inst)
	end
end)
for _, inst in CollectionService:GetTagged("Poder") do
	marcar(inst)
end

local acumulado = 0
local candidatos: { { modelo: Model, d: number } } = {}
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
	local olho = camera.CFrame.Position
	table.clear(candidatos)
	for modelo in marcados do
		local corpo = modelo.PrimaryPart
		if not modelo.Parent then
			marcados[modelo] = nil
			desligar(modelo)
		elseif corpo then
			local d = (corpo.Position - olho).Magnitude
			local _, naTela = camera:WorldToViewportPoint(corpo.Position)
			if d < DISTANCIA and naTela then
				table.insert(candidatos, { modelo = modelo, d = d })
			end
		end
	end
	table.sort(candidatos, function(a, b)
		return a.d < b.d
	end)
	local querem: { [Model]: boolean } = {}
	for i = 1, math.min(MAXIMO, #candidatos) do
		querem[candidatos[i].modelo] = true
	end
	for modelo in ativos do
		if not querem[modelo] then
			desligar(modelo)
		end
	end
	local agora = os.clock()
	for modelo in querem do
		local estado = ativos[modelo]
		if not estado then
			local tipo = tipoDe(modelo)
			if tipo then
				estado = Poder.criar(modelo, tipo, pasta, false, modoLeve)
				ativos[modelo] = estado
			end
		end
		if estado then
			Poder.passo(estado, agora)
		end
	end
end)
