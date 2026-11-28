-- Rosto de anime desenhado com SurfaceGui (sem imagem para subir): olhos grandes com
-- íris colorida, pupila e brilho, sobrancelhas bravas e boca. Usado nos inimigos que
-- vinham com a cabeça lisa (sem rosto), o que deixava o jogo com cara de "boneco vazio".
local RostoAnime = {}

local IRIS = {
	Color3.fromRGB(70, 110, 200),
	Color3.fromRGB(60, 150, 110),
	Color3.fromRGB(150, 90, 50),
	Color3.fromRGB(110, 70, 170),
	Color3.fromRGB(40, 40, 50),
}
local CONTORNO = Color3.fromRGB(24, 16, 22)

local function caixa(pai, pos, tam, cor, raio, transp)
	local f = Instance.new("Frame")
	f.AnchorPoint = Vector2.new(0.5, 0.5)
	f.Position = pos
	f.Size = tam
	f.BackgroundColor3 = cor
	f.BackgroundTransparency = transp or 0
	f.BorderSizePixel = 0
	if raio then
		local c = Instance.new("UICorner")
		c.CornerRadius = raio
		c.Parent = f
	end
	f.Parent = pai
	return f
end

local function olho(sg, x, lado, iris, brilha)
	-- branco do olho (formato de amêndoa: cantos bem arredondados)
	local branco = caixa(
		sg,
		UDim2.fromScale(x, 0.5),
		UDim2.fromScale(0.15, 0.36),
		Color3.fromRGB(250, 248, 245),
		UDim.new(0.45, 0)
	)
	branco.ClipsDescendants = true
	local s = Instance.new("UIStroke")
	s.Color = CONTORNO
	s.Thickness = 3
	s.Parent = branco
	-- íris olhando levemente para o meio (parece focado no herói)
	local ir =
		caixa(branco, UDim2.fromScale(0.5 - 0.08 * lado, 0.56), UDim2.fromScale(0.62, 0.9), iris, UDim.new(0.5, 0))
	local g = Instance.new("UIGradient")
	g.Rotation = 90
	g.Color = ColorSequence.new(iris:Lerp(Color3.new(0, 0, 0), 0.35), iris:Lerp(Color3.new(1, 1, 1), 0.3))
	g.Parent = ir
	caixa(ir, UDim2.fromScale(0.5, 0.5), UDim2.fromScale(0.45, 0.45), Color3.fromRGB(12, 8, 14), UDim.new(0.5, 0))
	caixa(ir, UDim2.fromScale(0.32, 0.3), UDim2.fromScale(0.3, 0.3), Color3.new(1, 1, 1), UDim.new(0.5, 0), 0.05)
	if brilha then
		ir.BackgroundColor3 = iris
		g.Color = ColorSequence.new(iris, iris:Lerp(Color3.new(1, 1, 1), 0.5))
	end
	-- pálpebra de cima grossa (traço clássico de anime)
	caixa(sg, UDim2.fromScale(x, 0.33), UDim2.fromScale(0.17, 0.06), CONTORNO, UDim.new(0.5, 0))
	-- sobrancelha brava (inclinada para o meio)
	local sob =
		caixa(sg, UDim2.fromScale(x + 0.01 * lado, 0.17), UDim2.fromScale(0.16, 0.06), CONTORNO, UDim.new(0.5, 0))
	sob.Rotation = -14 * lado -- ponta de dentro mais baixa = cara de bravo
end

-- cabeca: a Head do boneco. opcoes: { iris = Color3, brilha = bool (olho aceso, p/ elite) }
function RostoAnime.aplicar(cabeca, opcoes)
	-- só em cabeça clássica (Part); MeshPart costuma ter o rosto pintado na textura
	if not cabeca or not cabeca:IsA("Part") then
		return
	end
	-- não cobre um rosto que já existe
	for _, d in ipairs(cabeca:GetChildren()) do
		if d:IsA("Decal") or d:IsA("SurfaceGui") then
			return
		end
	end
	opcoes = opcoes or {}
	local iris = opcoes.iris or IRIS[math.random(#IRIS)]
	local sg = Instance.new("SurfaceGui")
	sg.Name = "RostoAnime"
	sg.Face = Enum.NormalId.Front
	sg.SizingMode = Enum.SurfaceGuiSizingMode.FixedSize
	-- canvas com a mesma proporção da frente da cabeça (cabeça R6 é 2 x 1)
	local proporcao = cabeca.Size.X / math.max(cabeca.Size.Y, 0.01)
	sg.CanvasSize = Vector2.new(math.floor(256 * proporcao), 256)
	sg.LightInfluence = 0.6
	sg.Parent = cabeca
	-- o rosto ocupa a parte central (a cabeça R6 é mais larga que o rosto)
	local rosto = Instance.new("Frame")
	rosto.AnchorPoint = Vector2.new(0.5, 0.5)
	rosto.Position = UDim2.fromScale(0.5, 0.52)
	rosto.Size = UDim2.fromScale(math.min(1, 1.25 / proporcao), 0.9)
	rosto.BackgroundTransparency = 1
	rosto.Parent = sg
	olho(rosto, 0.3, -1, iris, opcoes.brilha)
	olho(rosto, 0.7, 1, iris, opcoes.brilha)
	-- boca pequena e séria
	caixa(rosto, UDim2.fromScale(0.5, 0.86), UDim2.fromScale(0.12, 0.04), CONTORNO, UDim.new(0.5, 0))
end

return RostoAnime
