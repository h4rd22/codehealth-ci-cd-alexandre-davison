--!strict
-- Modelos 3D das Misturebas raras (feitos no Blender, arquivo arte/modelos/MisturebasRaras.glb).
-- Depois de importar no Studio (Arquivo > Importar 3D), o modelo "MisturebasRaras" fica no
-- Workspace. Aqui ele vai para ReplicatedStorage.ArteRaras, onde o Modelos.luau procura.
-- Se ninguém importou, nada muda: as Misturebas continuam com as peças de sempre.

local ReplicatedStorage = game:GetService("ReplicatedStorage")

local function procurar(): Instance?
	local ja = ReplicatedStorage:FindFirstChild("ArteRaras")
	if ja then
		return ja
	end
	for _, lugar in { workspace, ReplicatedStorage, game:GetService("ServerStorage") } do
		local achado = lugar:FindFirstChild("MisturebasRaras", true)
		if achado then
			return achado
		end
	end
	return nil
end

local arte = procurar()
if arte and arte.Parent ~= ReplicatedStorage then
	arte.Name = "ArteRaras"
	for _, d in arte:GetDescendants() do
		if d:IsA("BasePart") then
			d.Anchored = true
			d.CanCollide = false
			d.CanTouch = false
			d.CanQuery = false
		end
	end
	arte.Parent = ReplicatedStorage
end
