--!strict
-- Música de fundo: três faixas alegres da biblioteca do Roblox (APM), tocando em sequência.
-- Liga e desliga em AJUSTES > Música de fundo (ou junto com Sons).

local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")
local SoundService = game:GetService("SoundService")
local TweenService = game:GetService("TweenService")

local FAIXAS = {
	"rbxassetid://1839311958", -- Silly Comedy
	"rbxassetid://1839893490", -- Cheeky
	"rbxassetid://1839802242", -- Bouncy Funk
}
local VOLUME = 0.25

local _ = Players.LocalPlayer
local remotes = ReplicatedStorage:WaitForChild("Remotes")

local musica = Instance.new("Sound")
musica.Name = "MusicaMistureba"
musica.Volume = 0
musica.Parent = SoundService

local ligada = true
local faixa = math.random(1, #FAIXAS)

local function tocarFaixa()
	musica.SoundId = FAIXAS[faixa]
	musica.TimePosition = 0
	musica:Play()
	TweenService:Create(musica, TweenInfo.new(2), { Volume = if ligada then VOLUME else 0 }):Play()
end

musica.Ended:Connect(function()
	faixa = faixa % #FAIXAS + 1
	tocarFaixa()
end)

local estadoRemoto = remotes:WaitForChild("Estado") :: RemoteEvent
estadoRemoto.OnClientEvent:Connect(function(estado: any)
	if type(estado) == "table" and type(estado.ajustes) == "table" then
		local agora = estado.ajustes.som ~= false and estado.ajustes.musica ~= false
		if agora ~= ligada then
			ligada = agora
			TweenService:Create(musica, TweenInfo.new(0.6), { Volume = if ligada then VOLUME else 0 }):Play()
		end
	end
end)

tocarFaixa()
