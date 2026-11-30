--!strict
-- Insígnias (badges) do Roblox. Criar insígnia no Creator Hub é grátis (até 5 por dia).
-- Os IDs ficam em Config.Insignias; com ID 0 nada é entregue.
-- Cada entrega roda em segundo plano e nunca trava o jogo.

local BadgeService = game:GetService("BadgeService")
local Players = game:GetService("Players")
local ReplicatedStorage = game:GetService("ReplicatedStorage")

local Config = require(ReplicatedStorage.Shared.Config)

local Insignias = {}

-- jogador -> chaves já entregues (ou já confirmadas) nesta sessão
local entregues: { [Player]: { [string]: boolean } } = {}

local function ordem(raridade: string): number
	for i, r in Config.OrdemRaridades do
		if r == raridade then
			return i
		end
	end
	return 0
end

function Insignias.dar(jogador: Player, chave: string)
	local id = Config.Insignias[chave]
	if type(id) ~= "number" or id <= 0 then
		return
	end
	local ja = entregues[jogador]
	if not ja then
		ja = {}
		entregues[jogador] = ja
	end
	if ja[chave] then
		return
	end
	ja[chave] = true
	task.spawn(function()
		local okTem, tem = pcall(BadgeService.UserHasBadgeAsync, BadgeService, jogador.UserId, id)
		if okTem and tem then
			return
		end
		local ok = pcall(BadgeService.AwardBadge, BadgeService, jogador.UserId, id)
		if not ok and jogador.Parent == Players then
			-- deixa tentar de novo na próxima vez que a condição acontecer
			ja[chave] = nil
		end
	end)
end

-- Confere as insígnias que dependem do que o jogador já tem (serve também para quem já jogava antes).
function Insignias.conferir(jogador: Player, perfil: any)
	local achadas = 0
	local maior = 0
	for id in perfil.descobertas do
		achadas += 1
		local c = Config.PorId[id]
		if c then
			maior = math.max(maior, ordem(c.raridade))
		end
	end
	if achadas >= Config.InsigniaColecao then
		Insignias.dar(jogador, "colecionador")
	end
	if maior >= ordem("lendario") then
		Insignias.dar(jogador, "lendaria")
	end
	if maior >= ordem("mitico") then
		Insignias.dar(jogador, "mitica")
	end
	if perfil.estatisticas and (perfil.estatisticas.fusoes or 0) > 0 then
		Insignias.dar(jogador, "fusao")
	end
end

function Insignias.sair(jogador: Player)
	entregues[jogador] = nil
end

return Insignias
