--!strict
-- Todos os números do Mistureba ficam aqui. Mude aqui para balancear o jogo.

local Config = {}

------------------------------------------------------------------------
-- Raridades, da mais comum para a mais rara
------------------------------------------------------------------------
Config.OrdemRaridades = { "comum", "raro", "epico", "lendario", "mitico", "secreto" }

Config.Raridades = {
	comum = { nome = "Comum", cor = Color3.fromRGB(200, 200, 200), tamanho = 1.0 },
	raro = { nome = "Raro", cor = Color3.fromRGB(80, 170, 255), tamanho = 1.15 },
	epico = { nome = "Épico", cor = Color3.fromRGB(190, 90, 255), tamanho = 1.3 },
	lendario = { nome = "Lendário", cor = Color3.fromRGB(255, 190, 40), tamanho = 1.5 },
	mitico = { nome = "Mítico", cor = Color3.fromRGB(255, 70, 110), tamanho = 1.7 },
	secreto = { nome = "Secreto", cor = Color3.fromRGB(40, 255, 200), tamanho = 2.0 },
}

------------------------------------------------------------------------
-- As Misturebas: cada uma é a fusão de dois objetos do dia a dia.
-- renda = moedas por segundo enquanto ela está na sua base.
-- corpo/extra = peças simples usadas para montar o modelo (ver Criaturas.luau).
------------------------------------------------------------------------
export type Peca = {
	forma: string, -- "bola", "bloco", "cilindro", "cunha"
	cor: Color3,
	tamanho: Vector3,
	posicao: Vector3?, -- em relação ao centro do corpo
	material: string?,
}

export type Criatura = {
	id: string,
	nome: string,
	raridade: string,
	renda: number,
	descricao: string,
	corpo: Peca,
	extras: { Peca },
	base: string?, -- só nas mutadas: id da Mistureba normal
	mutacao: string?, -- só nas mutadas: id da mutação
}

local function c(r: number, g: number, b: number): Color3
	return Color3.fromRGB(r, g, b)
end

Config.Criaturas = {
	-- Comuns
	{
		id = "chaleiruga",
		nome = "Chaleiruga",
		raridade = "comum",
		renda = 1,
		descricao = "Metade chaleira, metade tartaruga. Apita quando está feliz.",
		corpo = { forma = "bola", cor = c(90, 160, 90), tamanho = Vector3.new(3, 2, 3) },
		extras = {
			{
				forma = "cilindro",
				cor = c(190, 190, 200),
				tamanho = Vector3.new(1.4, 2.2, 2.2),
				posicao = Vector3.new(0, 1.3, 0),
				material = "Metal",
			},
			{
				forma = "cilindro",
				cor = c(190, 190, 200),
				tamanho = Vector3.new(1.6, 0.4, 0.4),
				posicao = Vector3.new(1.4, 1.4, 0),
				material = "Metal",
			},
		},
	},
	{
		id = "tubarone",
		nome = "Tubarone",
		raridade = "comum",
		renda = 2,
		descricao = "Um tubarão que virou tênis de corrida. Muito rápido, pouco nadador.",
		corpo = { forma = "bloco", cor = c(240, 240, 240), tamanho = Vector3.new(3.2, 1.2, 1.6) },
		extras = {
			{
				forma = "cunha",
				cor = c(110, 130, 160),
				tamanho = Vector3.new(0.4, 1.4, 1.2),
				posicao = Vector3.new(0, 1.2, 0),
			},
			{
				forma = "bloco",
				cor = c(255, 60, 60),
				tamanho = Vector3.new(3.3, 0.3, 1.7),
				posicao = Vector3.new(0, -0.7, 0),
			},
		},
	},
	{
		id = "meiaranha",
		nome = "Meiaranha",
		raridade = "comum",
		renda = 2,
		descricao = "Uma meia listrada com oito pernas. Some sempre que você precisa dela.",
		corpo = { forma = "cilindro", cor = c(255, 120, 170), tamanho = Vector3.new(2.6, 1.4, 1.4) },
		extras = {
			{
				forma = "bloco",
				cor = c(40, 40, 40),
				tamanho = Vector3.new(0.2, 0.2, 3.6),
				posicao = Vector3.new(0.6, -0.6, 0),
			},
			{
				forma = "bloco",
				cor = c(40, 40, 40),
				tamanho = Vector3.new(0.2, 0.2, 3.6),
				posicao = Vector3.new(-0.6, -0.6, 0),
			},
		},
	},
	{
		id = "pastelossauro",
		nome = "Pastelossauro",
		raridade = "comum",
		renda = 3,
		descricao = "Um dinossauro crocante recheado de queijo.",
		corpo = { forma = "cunha", cor = c(230, 180, 90), tamanho = Vector3.new(2, 1.4, 3) },
		extras = {
			{
				forma = "bloco",
				cor = c(230, 180, 90),
				tamanho = Vector3.new(0.8, 1.6, 0.8),
				posicao = Vector3.new(0, 1.2, 1.2),
			},
		},
	},
	{
		id = "torracoelho",
		nome = "Torracoelho",
		raridade = "comum",
		renda = 4,
		descricao = "Uma torradeira com orelhas. Pula junto com o pão.",
		corpo = { forma = "bloco", cor = c(200, 200, 210), tamanho = Vector3.new(2.4, 2, 1.6), material = "Metal" },
		extras = {
			{
				forma = "bloco",
				cor = c(255, 230, 240),
				tamanho = Vector3.new(0.4, 1.6, 0.3),
				posicao = Vector3.new(0.5, 1.8, 0),
			},
			{
				forma = "bloco",
				cor = c(255, 230, 240),
				tamanho = Vector3.new(0.4, 1.6, 0.3),
				posicao = Vector3.new(-0.5, 1.8, 0),
			},
		},
	},
	-- Raras
	{
		id = "abacataoninja",
		nome = "Abacatão Ninja",
		raridade = "raro",
		renda = 12,
		descricao = "Treinou a vida toda para nunca virar guacamole.",
		corpo = { forma = "bola", cor = c(80, 140, 40), tamanho = Vector3.new(2.2, 3, 2.2) },
		extras = {
			{
				forma = "bola",
				cor = c(120, 70, 30),
				tamanho = Vector3.new(1.2, 1.2, 1.2),
				posicao = Vector3.new(0, -0.2, -0.7),
			},
			{
				forma = "bloco",
				cor = c(20, 20, 20),
				tamanho = Vector3.new(2.3, 0.4, 2.3),
				posicao = Vector3.new(0, 0.7, 0),
			},
		},
	},
	{
		id = "geladeirapirata",
		nome = "Geladeira Pirata",
		raridade = "raro",
		renda = 15,
		descricao = "Guarda tesouros gelados e nunca devolve o pudim.",
		corpo = { forma = "bloco", cor = c(235, 245, 255), tamanho = Vector3.new(2, 3.4, 1.8) },
		extras = {
			{
				forma = "cunha",
				cor = c(30, 30, 30),
				tamanho = Vector3.new(2.6, 0.8, 1.2),
				posicao = Vector3.new(0, 2.1, 0),
			},
			{
				forma = "bola",
				cor = c(30, 30, 30),
				tamanho = Vector3.new(0.6, 0.6, 0.2),
				posicao = Vector3.new(0.4, 0.8, -0.95),
			},
		},
	},
	{
		id = "polvonete",
		nome = "Polvonete",
		raridade = "raro",
		renda = 18,
		descricao = "Um polvo que é também um patinete. Oito rodinhas!",
		corpo = { forma = "bola", cor = c(200, 80, 200), tamanho = Vector3.new(2.4, 2.2, 2.4) },
		extras = {
			{
				forma = "bloco",
				cor = c(60, 60, 60),
				tamanho = Vector3.new(3.4, 0.3, 1),
				posicao = Vector3.new(0, -1.3, 0),
			},
			{
				forma = "cilindro",
				cor = c(60, 60, 60),
				tamanho = Vector3.new(0.3, 2.4, 0.3),
				posicao = Vector3.new(1.5, 0, 0),
			},
		},
	},
	{
		id = "escovadragao",
		nome = "Escovadragão",
		raridade = "raro",
		renda = 20,
		descricao = "Cospe pasta de dente em vez de fogo. Hálito de menta garantido.",
		corpo = { forma = "bloco", cor = c(60, 180, 255), tamanho = Vector3.new(3.6, 0.8, 0.8) },
		extras = {
			{
				forma = "bloco",
				cor = c(255, 255, 255),
				tamanho = Vector3.new(1.2, 1, 0.9),
				posicao = Vector3.new(1.4, 0.8, 0),
			},
			{
				forma = "cunha",
				cor = c(40, 120, 220),
				tamanho = Vector3.new(0.3, 1.4, 1.6),
				posicao = Vector3.new(-0.6, 0.9, 0),
			},
		},
	},
	-- Épicas
	{
		id = "sofassauro",
		nome = "Sofássauro",
		raridade = "epico",
		renda = 60,
		descricao = "Um T-rex em forma de sofá. Confortável, mas morde se você sentar errado.",
		corpo = { forma = "bloco", cor = c(170, 60, 50), tamanho = Vector3.new(3.4, 1.2, 1.8), material = "Fabric" },
		extras = {
			{
				forma = "bloco",
				cor = c(170, 60, 50),
				tamanho = Vector3.new(3.4, 1.6, 0.5),
				posicao = Vector3.new(0, 1.2, 0.7),
				material = "Fabric",
			},
			{
				forma = "cunha",
				cor = c(80, 160, 70),
				tamanho = Vector3.new(1, 1.2, 1.4),
				posicao = Vector3.new(1.9, 1.4, 0),
			},
		},
	},
	{
		id = "pianoceronte",
		nome = "Pianoceronte",
		raridade = "epico",
		renda = 75,
		descricao = "Toca uma nota grave a cada passo. O chão treme no ritmo.",
		corpo = { forma = "bloco", cor = c(25, 25, 30), tamanho = Vector3.new(3.4, 2, 2), material = "SmoothPlastic" },
		extras = {
			{
				forma = "bloco",
				cor = c(250, 250, 250),
				tamanho = Vector3.new(3, 0.3, 0.6),
				posicao = Vector3.new(0, 0.4, -1.2),
			},
			{
				forma = "cunha",
				cor = c(220, 220, 200),
				tamanho = Vector3.new(0.5, 1.2, 0.8),
				posicao = Vector3.new(0, 1.4, -1.1),
			},
		},
	},
	{
		id = "guardachuvalo",
		nome = "Guarda-Chuvalo",
		raridade = "epico",
		renda = 80,
		descricao = "Um cavalo que abre quando chove. Ótimo para passeios molhados.",
		corpo = { forma = "bloco", cor = c(150, 100, 60), tamanho = Vector3.new(3, 1.6, 1.2) },
		extras = {
			{
				forma = "cilindro",
				cor = c(80, 80, 255),
				tamanho = Vector3.new(0.4, 4, 4),
				posicao = Vector3.new(0, 2.4, 0),
			},
			{
				forma = "cilindro",
				cor = c(60, 60, 60),
				tamanho = Vector3.new(2, 0.2, 0.2),
				posicao = Vector3.new(0, 1.4, 0),
			},
		},
	},
	{
		id = "liquidificorvo",
		nome = "Liquidificorvo",
		raridade = "epico",
		renda = 90,
		descricao = "Bate vitamina e dá conselhos misteriosos. Croc-croc-vrrrum!",
		corpo = { forma = "cilindro", cor = c(180, 230, 255), tamanho = Vector3.new(2.8, 1.8, 1.8), material = "Glass" },
		extras = {
			{
				forma = "bola",
				cor = c(30, 30, 40),
				tamanho = Vector3.new(1.6, 1.6, 1.6),
				posicao = Vector3.new(0, 1.9, 0),
			},
			{
				forma = "cunha",
				cor = c(255, 200, 40),
				tamanho = Vector3.new(0.4, 0.5, 0.9),
				posicao = Vector3.new(0, 1.9, -1.1),
			},
		},
	},
	-- Lendárias
	{
		id = "microleao",
		nome = "Micro-Leão",
		raridade = "lendario",
		renda = 300,
		descricao = "Um leão-micro-ondas. Esquenta a comida com um rugido de 30 segundos.",
		corpo = { forma = "bloco", cor = c(220, 220, 230), tamanho = Vector3.new(3, 2, 2), material = "Metal" },
		extras = {
			{
				forma = "bola",
				cor = c(230, 140, 30),
				tamanho = Vector3.new(3.4, 3.4, 1),
				posicao = Vector3.new(0, 0.6, -1),
			},
			{
				forma = "bloco",
				cor = c(40, 40, 40),
				tamanho = Vector3.new(1.6, 1.2, 0.2),
				posicao = Vector3.new(0, 0, -1.6),
				material = "Glass",
			},
		},
	},
	{
		id = "baleiastelo",
		nome = "Baleiastelo",
		raridade = "lendario",
		renda = 400,
		descricao = "Uma baleia que carrega um castelo de areia nas costas. A maré nunca o derruba.",
		corpo = { forma = "bola", cor = c(60, 100, 200), tamanho = Vector3.new(4, 2.2, 2.4) },
		extras = {
			{
				forma = "bloco",
				cor = c(240, 210, 140),
				tamanho = Vector3.new(1.6, 1.8, 1.6),
				posicao = Vector3.new(0, 1.8, 0),
				material = "Sand",
			},
			{
				forma = "cunha",
				cor = c(240, 210, 140),
				tamanho = Vector3.new(1.6, 0.8, 1.6),
				posicao = Vector3.new(0, 3.1, 0),
				material = "Sand",
			},
		},
	},
	{
		id = "girafatrem",
		nome = "Girafatrem",
		raridade = "lendario",
		renda = 500,
		descricao = "Pescoço de girafa, corpo de trem. Sempre chega na hora, e vê tudo de cima.",
		corpo = { forma = "bloco", cor = c(240, 200, 60), tamanho = Vector3.new(3.6, 1.6, 1.6) },
		extras = {
			{
				forma = "bloco",
				cor = c(240, 200, 60),
				tamanho = Vector3.new(0.6, 3.4, 0.6),
				posicao = Vector3.new(1.4, 2.4, 0),
			},
			{
				forma = "cilindro",
				cor = c(30, 30, 30),
				tamanho = Vector3.new(0.4, 1.2, 1.2),
				posicao = Vector3.new(-1, -0.8, 0.85),
			},
		},
	},
	-- Míticas
	{
		id = "pinguivulcao",
		nome = "Pinguivulcão",
		raridade = "mitico",
		renda = 2000,
		descricao = "Um pinguim com um vulcão na cabeça. Gelado por fora, fervendo por dentro.",
		corpo = { forma = "bola", cor = c(30, 30, 40), tamanho = Vector3.new(2.4, 3.2, 2.4) },
		extras = {
			{
				forma = "bola",
				cor = c(250, 250, 250),
				tamanho = Vector3.new(1.8, 2.4, 0.8),
				posicao = Vector3.new(0, -0.2, -0.9),
			},
			{
				forma = "cunha",
				cor = c(255, 90, 20),
				tamanho = Vector3.new(1.6, 1.4, 1.6),
				posicao = Vector3.new(0, 2.2, 0),
				material = "Neon",
			},
		},
	},
	{
		id = "nuvemcornio",
		nome = "Nuvemcórnio",
		raridade = "mitico",
		renda = 2500,
		descricao = "Uma nuvem de chifre brilhante. Chove purpurina onde passa.",
		corpo = { forma = "bola", cor = c(250, 250, 255), tamanho = Vector3.new(4, 2.4, 2.6) },
		extras = {
			{
				forma = "cunha",
				cor = c(255, 120, 220),
				tamanho = Vector3.new(0.5, 1.8, 0.5),
				posicao = Vector3.new(0, 1.8, -0.8),
				material = "Neon",
			},
			{
				forma = "bola",
				cor = c(220, 230, 255),
				tamanho = Vector3.new(2, 1.6, 2),
				posicao = Vector3.new(1.4, 0.4, 0),
			},
		},
	},
	-- Secretas (só por receita de fusão)
	{
		id = "reimistureba",
		nome = "Rei Mistureba",
		raridade = "secreto",
		renda = 10000,
		descricao = "O rei de todas as misturas. Ninguém sabe do que ele é feito.",
		corpo = { forma = "bola", cor = c(255, 210, 40), tamanho = Vector3.new(3.2, 3.2, 3.2), material = "Neon" },
		extras = {
			{
				forma = "cilindro",
				cor = c(255, 230, 80),
				tamanho = Vector3.new(1, 2.6, 2.6),
				posicao = Vector3.new(0, 2.2, 0),
				material = "Metal",
			},
			{
				forma = "bola",
				cor = c(255, 40, 80),
				tamanho = Vector3.new(0.6, 0.6, 0.6),
				posicao = Vector3.new(0, 2.8, -1),
				material = "Neon",
			},
		},
	},
	{
		id = "bugigangacosmica",
		nome = "Bugiganga Cósmica",
		raridade = "secreto",
		renda = 15000,
		descricao = "Uma caixinha de peças que brilha como uma galáxia. Ainda está se montando.",
		corpo = { forma = "bloco", cor = c(40, 20, 90), tamanho = Vector3.new(3, 3, 3), material = "Neon" },
		extras = {
			{
				forma = "bola",
				cor = c(120, 220, 255),
				tamanho = Vector3.new(1.2, 1.2, 1.2),
				posicao = Vector3.new(1.8, 1.8, 0),
				material = "Neon",
			},
			{
				forma = "cunha",
				cor = c(255, 120, 255),
				tamanho = Vector3.new(1, 1, 1),
				posicao = Vector3.new(-1.8, 1.8, 0),
				material = "Neon",
			},
		},
	},
	{
		id = "lapisquilo",
		nome = "Lapisquilo",
		raridade = "comum",
		renda = 3,
		descricao = "Um esquilo que é um lápis. Escreve recados nas árvores.",
		corpo = { forma = "cilindro", cor = c(250, 200, 60), tamanho = Vector3.new(3, 1.2, 1.2) },
		extras = {
			{
				forma = "cunha",
				cor = c(240, 200, 160),
				tamanho = Vector3.new(0.8, 0.8, 1),
				posicao = Vector3.new(0, 0, -1.8),
			},
			{
				forma = "bola",
				cor = c(160, 100, 60),
				tamanho = Vector3.new(1.2, 1.8, 1.2),
				posicao = Vector3.new(0, 1, 1.4),
			},
		},
	},
	{
		id = "bolachorro",
		nome = "Bolachorro",
		raridade = "comum",
		renda = 3,
		descricao = "Um cachorro de bolacha recheada. Late quando alguém come farelo.",
		corpo = { forma = "cilindro", cor = c(190, 120, 70), tamanho = Vector3.new(0.9, 2.6, 2.6) },
		extras = {
			{ forma = "cilindro", cor = c(255, 250, 240), tamanho = Vector3.new(0.95, 2.2, 2.2) },
			{
				forma = "bola",
				cor = c(150, 90, 50),
				tamanho = Vector3.new(0.6, 1, 0.4),
				posicao = Vector3.new(1, 1.1, 0),
			},
			{
				forma = "bola",
				cor = c(150, 90, 50),
				tamanho = Vector3.new(0.6, 1, 0.4),
				posicao = Vector3.new(-1, 1.1, 0),
			},
		},
	},
	{
		id = "chinelefante",
		nome = "Chinelefante",
		raridade = "comum",
		renda = 4,
		descricao = "Um elefante que virou chinelo. Faz plof plof quando anda.",
		corpo = { forma = "bloco", cor = c(120, 190, 255), tamanho = Vector3.new(1.8, 0.5, 3.4) },
		extras = {
			{
				forma = "bola",
				cor = c(170, 170, 190),
				tamanho = Vector3.new(2, 1.8, 1.8),
				posicao = Vector3.new(0, 1.1, 0),
			},
			{
				forma = "cilindro",
				cor = c(170, 170, 190),
				tamanho = Vector3.new(1.6, 0.5, 0.5),
				posicao = Vector3.new(0, 0.8, -1.2),
			},
		},
	},
	{
		id = "cenourato",
		nome = "Cenourato",
		raridade = "comum",
		renda = 4,
		descricao = "Um ratinho cenoura que guarda tudo debaixo da terra.",
		corpo = { forma = "cunha", cor = c(255, 140, 40), tamanho = Vector3.new(1.6, 1.6, 2.6) },
		extras = {
			{
				forma = "bola",
				cor = c(80, 200, 80),
				tamanho = Vector3.new(1, 1.2, 1),
				posicao = Vector3.new(0, 1.2, 0.8),
			},
			{
				forma = "bola",
				cor = c(230, 230, 230),
				tamanho = Vector3.new(0.8, 0.8, 0.3),
				posicao = Vector3.new(0.6, 1, -0.6),
			},
			{
				forma = "bola",
				cor = c(230, 230, 230),
				tamanho = Vector3.new(0.8, 0.8, 0.3),
				posicao = Vector3.new(-0.6, 1, -0.6),
			},
		},
	},
	{
		id = "abajurubu",
		nome = "Abajurubu",
		raridade = "comum",
		renda = 5,
		descricao = "Um urubu abajur que acende quando fica com medo do escuro.",
		corpo = { forma = "bola", cor = c(60, 60, 70), tamanho = Vector3.new(2.2, 2, 2.2) },
		extras = {
			{
				forma = "cilindro",
				cor = c(255, 240, 150),
				tamanho = Vector3.new(1.6, 2, 2),
				posicao = Vector3.new(0, 1.6, 0),
				material = "Neon",
			},
			{
				forma = "cunha",
				cor = c(255, 200, 80),
				tamanho = Vector3.new(0.5, 0.4, 0.6),
				posicao = Vector3.new(0, 0.2, -1.2),
			},
		},
	},
	{
		id = "sorvetigre",
		nome = "Sorvetigre",
		raridade = "raro",
		renda = 22,
		descricao = "Um tigre de sorvete de três sabores. Ruge e derrete.",
		corpo = { forma = "cunha", cor = c(230, 190, 120), tamanho = Vector3.new(1.6, 2.4, 1.6) },
		extras = {
			{
				forma = "bola",
				cor = c(255, 170, 60),
				tamanho = Vector3.new(2, 1.8, 2),
				posicao = Vector3.new(0, 1.6, 0),
			},
			{
				forma = "bola",
				cor = c(255, 220, 240),
				tamanho = Vector3.new(1.6, 1.4, 1.6),
				posicao = Vector3.new(0, 2.8, 0),
			},
			{
				forma = "bola",
				cor = c(140, 90, 60),
				tamanho = Vector3.new(1.2, 1, 1.2),
				posicao = Vector3.new(0, 3.7, 0),
			},
		},
	},
	{
		id = "relocoruja",
		nome = "Relocoruja",
		raridade = "raro",
		renda = 25,
		descricao = "Uma coruja relógio que nunca deixa você perder a hora do lanche.",
		corpo = { forma = "bola", cor = c(140, 100, 70), tamanho = Vector3.new(2.4, 2.6, 2) },
		extras = {
			{
				forma = "cilindro",
				cor = c(255, 255, 240),
				tamanho = Vector3.new(0.3, 1.8, 1.8),
				posicao = Vector3.new(0, 0.3, -1),
			},
			{
				forma = "bloco",
				cor = c(140, 100, 70),
				tamanho = Vector3.new(0.4, 0.8, 0.4),
				posicao = Vector3.new(0.7, 1.5, 0),
			},
			{
				forma = "bloco",
				cor = c(140, 100, 70),
				tamanho = Vector3.new(0.4, 0.8, 0.4),
				posicao = Vector3.new(-0.7, 1.5, 0),
			},
		},
	},
	{
		id = "mochilontra",
		nome = "Mochilontra",
		raridade = "raro",
		renda = 28,
		descricao = "Uma lontra mochila. Leva seus lanches e boia na piscina.",
		corpo = { forma = "bloco", cor = c(60, 140, 255), tamanho = Vector3.new(2.2, 2.6, 1.4) },
		extras = {
			{
				forma = "bola",
				cor = c(150, 100, 60),
				tamanho = Vector3.new(1.6, 1.4, 1.4),
				posicao = Vector3.new(0, 1.8, 0),
			},
			{
				forma = "bloco",
				cor = c(255, 200, 50),
				tamanho = Vector3.new(1.6, 0.8, 0.3),
				posicao = Vector3.new(0, -0.3, -0.8),
			},
		},
	},
	{
		id = "patinepato",
		nome = "Patinepato",
		raridade = "raro",
		renda = 30,
		descricao = "Um pato de patinete que buzina quac pelas ruas.",
		corpo = { forma = "bola", cor = c(255, 230, 60), tamanho = Vector3.new(2, 1.8, 2) },
		extras = {
			{
				forma = "cunha",
				cor = c(255, 140, 30),
				tamanho = Vector3.new(0.8, 0.4, 0.8),
				posicao = Vector3.new(0, 0.2, -1.3),
			},
			{
				forma = "bloco",
				cor = c(200, 60, 60),
				tamanho = Vector3.new(0.6, 0.3, 3.6),
				posicao = Vector3.new(0, -1.2, 0),
			},
			{
				forma = "cilindro",
				cor = c(80, 80, 80),
				tamanho = Vector3.new(0.4, 2.4, 0.4),
				posicao = Vector3.new(0, 0.4, -1.6),
			},
		},
	},
	{
		id = "cupcameleao",
		nome = "Cupcameleão",
		raridade = "raro",
		renda = 35,
		descricao = "Um camaleão cupcake que muda a cor da cobertura.",
		corpo = { forma = "cilindro", cor = c(255, 120, 170), tamanho = Vector3.new(1.6, 2.2, 2.2) },
		extras = {
			{
				forma = "bola",
				cor = c(120, 230, 140),
				tamanho = Vector3.new(2.4, 1.6, 2.4),
				posicao = Vector3.new(0, 1.4, 0),
			},
			{
				forma = "bola",
				cor = c(255, 60, 60),
				tamanho = Vector3.new(0.6, 0.6, 0.6),
				posicao = Vector3.new(0, 2.4, 0),
			},
		},
	},
	{
		id = "robelha",
		nome = "Robelha",
		raridade = "epico",
		renda = 100,
		descricao = "Uma abelha robô que faz mel de óleo... e de chocolate.",
		corpo = { forma = "bola", cor = c(255, 210, 40), tamanho = Vector3.new(2.4, 2.2, 2.8), material = "Metal" },
		extras = {
			{
				forma = "bloco",
				cor = c(40, 40, 40),
				tamanho = Vector3.new(2.5, 0.4, 2.9),
				posicao = Vector3.new(0, 0, 0),
			},
			{
				forma = "bloco",
				cor = c(190, 230, 255),
				tamanho = Vector3.new(0.2, 1.4, 1.6),
				posicao = Vector3.new(1.3, 1.2, 0),
				material = "Glass",
			},
			{
				forma = "bloco",
				cor = c(190, 230, 255),
				tamanho = Vector3.new(0.2, 1.4, 1.6),
				posicao = Vector3.new(-1.3, 1.2, 0),
				material = "Glass",
			},
		},
	},
	{
		id = "televisapo",
		nome = "Televisapo",
		raridade = "epico",
		renda = 115,
		descricao = "Um sapo televisão que só passa desenho.",
		corpo = { forma = "bloco", cor = c(60, 60, 70), tamanho = Vector3.new(3, 2.2, 1.4) },
		extras = {
			{
				forma = "bloco",
				cor = c(120, 255, 160),
				tamanho = Vector3.new(2.4, 1.6, 0.2),
				posicao = Vector3.new(0, 0, -0.7),
				material = "Neon",
			},
			{
				forma = "bola",
				cor = c(80, 200, 90),
				tamanho = Vector3.new(0.9, 0.9, 0.9),
				posicao = Vector3.new(0.8, 1.4, -0.2),
			},
			{
				forma = "bola",
				cor = c(80, 200, 90),
				tamanho = Vector3.new(0.9, 0.9, 0.9),
				posicao = Vector3.new(-0.8, 1.4, -0.2),
			},
		},
	},
	{
		id = "foguetucano",
		nome = "Foguetucano",
		raridade = "epico",
		renda = 130,
		descricao = "Um tucano foguete que vai e volta da Lua no recreio.",
		corpo = { forma = "cilindro", cor = c(240, 240, 250), tamanho = Vector3.new(3.2, 1.6, 1.6), material = "Metal" },
		extras = {
			{
				forma = "cunha",
				cor = c(255, 150, 30),
				tamanho = Vector3.new(1, 1, 1.8),
				posicao = Vector3.new(0, 0, -2),
			},
			{
				forma = "bola",
				cor = c(255, 90, 40),
				tamanho = Vector3.new(0.8, 0.8, 0.8),
				posicao = Vector3.new(0, 0, 2),
				material = "Neon",
			},
			{
				forma = "cunha",
				cor = c(255, 60, 60),
				tamanho = Vector3.new(0.2, 1.2, 1),
				posicao = Vector3.new(0, 1.1, 1),
			},
		},
	},
	{
		id = "pipocavalo",
		nome = "Pipocavalo",
		raridade = "epico",
		renda = 150,
		descricao = "Um cavalo de pipoca. Cada galope faz um poc!",
		corpo = { forma = "bloco", cor = c(220, 60, 60), tamanho = Vector3.new(1.8, 2, 2.6) },
		extras = {
			{
				forma = "bola",
				cor = c(255, 250, 220),
				tamanho = Vector3.new(2.2, 1.2, 2.8),
				posicao = Vector3.new(0, 1.5, 0),
			},
			{
				forma = "bola",
				cor = c(255, 250, 220),
				tamanho = Vector3.new(1.2, 1.4, 1.4),
				posicao = Vector3.new(0, 2.2, -1.4),
			},
		},
	},
	{
		id = "castelobo",
		nome = "Castelobo",
		raridade = "lendario",
		renda = 650,
		descricao = "Um lobo castelo que uiva para proteger a vila.",
		corpo = { forma = "bloco", cor = c(180, 180, 190), tamanho = Vector3.new(3, 3, 3), material = "Slate" },
		extras = {
			{
				forma = "bloco",
				cor = c(180, 180, 190),
				tamanho = Vector3.new(1, 1.6, 1),
				posicao = Vector3.new(1, 2.2, 1),
				material = "Slate",
			},
			{
				forma = "bloco",
				cor = c(180, 180, 190),
				tamanho = Vector3.new(1, 1.6, 1),
				posicao = Vector3.new(-1, 2.2, 1),
				material = "Slate",
			},
			{
				forma = "cunha",
				cor = c(90, 90, 110),
				tamanho = Vector3.new(0.8, 1.2, 0.6),
				posicao = Vector3.new(0.8, 2, -1.2),
			},
			{
				forma = "cunha",
				cor = c(90, 90, 110),
				tamanho = Vector3.new(0.8, 1.2, 0.6),
				posicao = Vector3.new(-0.8, 2, -1.2),
			},
		},
	},
	{
		id = "trovanguru",
		nome = "Trovanguru",
		raridade = "lendario",
		renda = 750,
		descricao = "Um canguru de trovão. Pula e faz o céu brilhar.",
		corpo = { forma = "bola", cor = c(255, 220, 60), tamanho = Vector3.new(2.4, 3, 2.2) },
		extras = {
			{
				forma = "cunha",
				cor = c(255, 255, 120),
				tamanho = Vector3.new(0.6, 2, 1),
				posicao = Vector3.new(1.4, 1.4, 0),
				material = "Neon",
			},
			{
				forma = "cunha",
				cor = c(255, 255, 120),
				tamanho = Vector3.new(0.6, 2, 1),
				posicao = Vector3.new(-1.4, 1.4, 0),
				material = "Neon",
			},
			{
				forma = "bola",
				cor = c(255, 240, 180),
				tamanho = Vector3.new(1.4, 1.2, 0.8),
				posicao = Vector3.new(0, -0.2, -0.9),
			},
		},
	},
	{
		id = "aquariorca",
		nome = "Aquariorca",
		raridade = "lendario",
		renda = 900,
		descricao = "Uma orca que mora dentro de um aquário... que é ela mesma.",
		corpo = { forma = "bloco", cor = c(150, 220, 255), tamanho = Vector3.new(3.6, 2.4, 2), material = "Glass" },
		extras = {
			{ forma = "bola", cor = c(30, 30, 40), tamanho = Vector3.new(2.6, 1.6, 1.4) },
			{
				forma = "bola",
				cor = c(255, 255, 255),
				tamanho = Vector3.new(1, 0.6, 0.5),
				posicao = Vector3.new(0.6, 0.2, -0.6),
			},
			{
				forma = "cunha",
				cor = c(30, 30, 40),
				tamanho = Vector3.new(0.3, 1.4, 1),
				posicao = Vector3.new(0, 1.6, 0),
			},
		},
	},
	{
		id = "fenixicara",
		nome = "Fenixícara",
		raridade = "mitico",
		renda = 3500,
		descricao = "Uma fênix que nasceu de uma xícara de chocolate quente.",
		corpo = { forma = "cilindro", cor = c(255, 255, 255), tamanho = Vector3.new(1.6, 2.4, 2.4) },
		extras = {
			{
				forma = "bola",
				cor = c(255, 120, 40),
				tamanho = Vector3.new(2.2, 2, 2.2),
				posicao = Vector3.new(0, 1.6, 0),
				material = "Neon",
			},
			{
				forma = "cunha",
				cor = c(255, 200, 40),
				tamanho = Vector3.new(0.3, 2, 1.6),
				posicao = Vector3.new(1.6, 1.8, 0),
				material = "Neon",
			},
			{
				forma = "cunha",
				cor = c(255, 200, 40),
				tamanho = Vector3.new(0.3, 2, 1.6),
				posicao = Vector3.new(-1.6, 1.8, 0),
				material = "Neon",
			},
		},
	},
	{
		id = "dragalaxia",
		nome = "Dragaláxia",
		raridade = "mitico",
		renda = 4500,
		descricao = "Um dragão feito de estrelas. Cada escama é um planetinha.",
		corpo = { forma = "bola", cor = c(70, 40, 140), tamanho = Vector3.new(3, 2.6, 3.6), material = "Neon" },
		extras = {
			{
				forma = "bola",
				cor = c(255, 255, 255),
				tamanho = Vector3.new(0.5, 0.5, 0.5),
				posicao = Vector3.new(1, 1, 0),
				material = "Neon",
			},
			{
				forma = "bola",
				cor = c(255, 220, 120),
				tamanho = Vector3.new(0.6, 0.6, 0.6),
				posicao = Vector3.new(-1, 0.6, 1),
				material = "Neon",
			},
			{
				forma = "cunha",
				cor = c(140, 90, 255),
				tamanho = Vector3.new(0.3, 2.2, 2),
				posicao = Vector3.new(1.8, 1.4, 0),
			},
			{
				forma = "cunha",
				cor = c(140, 90, 255),
				tamanho = Vector3.new(0.3, 2.2, 2),
				posicao = Vector3.new(-1.8, 1.4, 0),
			},
		},
	},
	{
		id = "coalabacaxi",
		nome = "Coalabacaxi",
		raridade = "raro",
		renda = 24,
		descricao = "Um coala vestido de abacaxi. Cheiroso, docinho e meio espinhudo no topo.",
		corpo = { forma = "bola", cor = c(250, 210, 70), tamanho = Vector3.new(2.2, 2.6, 2.2) },
		extras = {},
	},
	{
		id = "coelhogumelo",
		nome = "Coelhogumelo",
		raridade = "raro",
		renda = 26,
		descricao = "Um coelhinho que mora debaixo de um chapéu de cogumelo. Pula de alegria quando chove.",
		corpo = { forma = "bola", cor = c(255, 80, 80), tamanho = Vector3.new(2.2, 2.8, 2.2) },
		extras = {},
	},
	{
		id = "raposanterna",
		nome = "Raposanterna",
		raridade = "epico",
		renda = 110,
		descricao = "Uma raposa com uma lanterna no rabo. Ilumina o caminho de quem se perdeu.",
		corpo = { forma = "bola", cor = c(255, 140, 40), tamanho = Vector3.new(2.2, 2.6, 2.2) },
		extras = {},
	},
	{
		id = "lhamachiclete",
		nome = "Lhamachiclete",
		raridade = "epico",
		renda = 125,
		descricao = "Uma lhama com barriga de máquina de chiclete. Cada bolinha tem um sabor.",
		corpo = { forma = "bola", cor = c(250, 245, 235), tamanho = Vector3.new(2, 3.2, 2) },
		extras = {},
	},
	{
		id = "morcegame",
		nome = "Morcegame",
		raridade = "lendario",
		renda = 700,
		descricao = "Um morcego que é um controle de videogame. Só dorme depois de zerar o jogo.",
		corpo = { forma = "bola", cor = c(150, 70, 230), tamanho = Vector3.new(2.6, 2.4, 2.2) },
		extras = {},
	},
	{
		id = "gatocoptero",
		nome = "Gatocóptero",
		raridade = "mitico",
		renda = 4000,
		descricao = "Um gato com hélice na cabeça e óculos de piloto. Pousa onde quiser, sempre em pé.",
		corpo = { forma = "bola", cor = c(255, 154, 60), tamanho = Vector3.new(2.6, 2.4, 2.4) },
		extras = {
			{
				forma = "bloco",
				cor = c(255, 210, 58),
				tamanho = Vector3.new(4.4, 0.15, 0.4),
				posicao = Vector3.new(0, 2.1, 0),
			},
		},
	},
	{
		id = "misturebasuprema",
		nome = "Mistureba Suprema",
		raridade = "secreto",
		renda = 25000,
		descricao = "Só nasce da fusão de Fenixícara com Dragaláxia. Ninguém sabe do que ela é feita.",
		corpo = { forma = "bola", cor = c(255, 255, 255), tamanho = Vector3.new(3.6, 3.6, 3.6), material = "Neon" },
		extras = {
			{
				forma = "bola",
				cor = c(255, 120, 230),
				tamanho = Vector3.new(1.2, 1.2, 1.2),
				posicao = Vector3.new(2.2, 1.6, 0),
				material = "Neon",
			},
			{
				forma = "bola",
				cor = c(120, 230, 255),
				tamanho = Vector3.new(1.2, 1.2, 1.2),
				posicao = Vector3.new(-2.2, 1.6, 0),
				material = "Neon",
			},
			{
				forma = "bola",
				cor = c(255, 230, 90),
				tamanho = Vector3.new(1.2, 1.2, 1.2),
				posicao = Vector3.new(0, 2.6, 0),
				material = "Neon",
			},
		},
	},
	{
		id = "tartaplaneta",
		nome = "Tartaplaneta",
		raridade = "secreto",
		renda = 15000,
		descricao = "Só nasce da fusão de Aquariorca com Trovanguru. Carrega um planeta inteiro no casco, com luas e tudo.",
		corpo = { forma = "bola", cor = c(111, 214, 122), tamanho = Vector3.new(3, 2, 3) },
		extras = {
			{
				forma = "bola",
				cor = c(242, 164, 94),
				tamanho = Vector3.new(2.6, 2.4, 2.6),
				posicao = Vector3.new(0, 1.2, 0.3),
			},
		},
	},
	-- 10 novas com poder (2026-12-01): modelos em arte/blender/raras.py, efeitos em Especiais/Poder
	{
		id = "pantufoca",
		nome = "Pantufoca",
		raridade = "comum",
		renda = 4,
		descricao = "Uma foquinha que mora dentro de uma pantufa quentinha. Adora dia de frio.",
		corpo = { forma = "bola", cor = c(185, 196, 214), tamanho = Vector3.new(2.2, 2.4, 2.2) },
		extras = {},
	},
	{
		id = "baldinossauro",
		nome = "Baldinossauro",
		raridade = "comum",
		renda = 5,
		descricao = "Um dinossauro que vive num balde de praia. Ruge baixinho para não assustar os siris.",
		corpo = { forma = "bola", cor = c(110, 214, 106), tamanho = Vector3.new(2.2, 2.4, 2.2) },
		extras = {},
	},
	{
		id = "skatexugo",
		nome = "Skatexugo",
		raridade = "raro",
		renda = 27,
		descricao = "Um texugo radical que nunca desce do skate. Já inventou 12 manobras.",
		corpo = { forma = "bola", cor = c(138, 143, 156), tamanho = Vector3.new(2.2, 2.6, 2.2) },
		extras = {},
	},
	{
		id = "pandalampada",
		nome = "Pandalâmpada",
		raridade = "raro",
		renda = 32,
		descricao = "Um panda com uma lâmpada na cabeça. Toda vez que tem uma ideia, ela acende!",
		corpo = { forma = "bola", cor = c(246, 246, 250), tamanho = Vector3.new(2.2, 2.8, 2.2) },
		extras = {},
	},
	{
		id = "tomadragao",
		nome = "Tomadragão",
		raridade = "lendario",
		renda = 550,
		descricao = "Um dragão elétrico ligado na tomada. Solta raios quando fica animado (ou seja, sempre).",
		corpo = { forma = "bola", cor = c(255, 210, 58), tamanho = Vector3.new(2.4, 2.6, 2.4) },
		extras = {},
	},
	{
		id = "gorilava",
		nome = "Gorilava",
		raridade = "lendario",
		renda = 600,
		descricao = "Um gorila de pedra de vulcão com lava correndo nas veias. O abraço dele esquenta.",
		corpo = { forma = "bola", cor = c(58, 51, 64), tamanho = Vector3.new(2.6, 2.6, 2.4) },
		extras = {},
	},
	{
		id = "tubarraio",
		nome = "Tubarraio",
		raridade = "mitico",
		renda = 2800,
		descricao = "Um tubarão que nada dentro de uma nuvem de tempestade. Cada mordida é um trovão.",
		corpo = { forma = "bola", cor = c(47, 111, 216), tamanho = Vector3.new(2.4, 2.4, 2.8) },
		extras = {},
	},
	{
		id = "corujaurora",
		nome = "Corujaurora",
		raridade = "mitico",
		renda = 3200,
		descricao = "Uma coruja da noite polar com asas de aurora boreal. Os olhos brilham como a lua.",
		corpo = { forma = "bola", cor = c(75, 58, 156), tamanho = Vector3.new(2.4, 2.8, 2.4) },
		extras = {},
	},
	{
		id = "zeusquilo",
		nome = "Zeusquilo",
		raridade = "secreto",
		renda = 14000,
		descricao = "Só nasce da fusão de Tomadragão com Gorilava. O esquilo rei do trovão: o rabo dele é pura eletricidade.",
		corpo = { forma = "bola", cor = c(199, 119, 58), tamanho = Vector3.new(2.6, 3.2, 2.6) },
		extras = {},
	},
	{
		id = "supernovaca",
		nome = "Supernovaca",
		raridade = "secreto",
		renda = 30000,
		descricao = "Só nasce da fusão de Tubarraio com Corujaurora. Uma vaca feita de galáxia que dá leite de estrela.",
		corpo = { forma = "bola", cor = c(246, 242, 255), tamanho = Vector3.new(2.8, 2.8, 2.8) },
		extras = {},
	},
} :: { Criatura }

-- Atalho: Config.PorId["chaleiruga"]
local normais: { [string]: Criatura } = {}
for _, criatura in Config.Criaturas do
	normais[criatura.id] = criatura
end

------------------------------------------------------------------------
-- Mutações: ao chocar um ovo, a Mistureba pode nascer especial e render mais.
-- As chances aparecem na tela (painel de ovos e loja).
-- Guardada no perfil como "id*mutacao", ex.: "tubarone*dourada".
------------------------------------------------------------------------
export type Mutacao = {
	id: string,
	nome: string,
	multiplicador: number,
	chance: number, -- em %, por ovo chocado
	cor: Color3,
	material: string,
	soClima: string?, -- só aparece durante esse clima
	tamanho: number?, -- mutações de tamanho mudam a escala e mantêm a cor
}

Config.Mutacoes = {
	{
		id = "dourada",
		nome = "Dourada",
		multiplicador = 2,
		chance = 2.5,
		cor = c(255, 205, 50),
		material = "Foil",
	},
	{
		id = "diamante",
		nome = "Diamante",
		multiplicador = 3,
		chance = 1,
		cor = c(140, 230, 255),
		material = "Glass",
	},
	{
		id = "arcoiris",
		nome = "Arco-íris",
		multiplicador = 5,
		chance = 0.25,
		cor = c(255, 120, 230),
		material = "Neon",
	},
	{
		id = "mini",
		nome = "Mini",
		multiplicador = 1.5,
		chance = 1.5,
		cor = c(150, 255, 200),
		material = "SmoothPlastic",
		tamanho = 0.6,
	},
	{
		id = "gigante",
		nome = "Gigante",
		multiplicador = 2.5,
		chance = 0.75,
		cor = c(255, 140, 70),
		material = "SmoothPlastic",
		tamanho = 1.6,
	},
	{
		id = "acucarada",
		nome = "Açucarada",
		multiplicador = 2.5,
		chance = 4,
		cor = c(255, 160, 220),
		material = "SmoothPlastic",
		soClima = "doces",
	},
	{
		id = "estelar",
		nome = "Estelar",
		multiplicador = 4,
		chance = 2,
		cor = c(110, 90, 255),
		material = "Foil",
		soClima = "estelar",
	},
} :: { Mutacao }

Config.MutacaoPorId = {} :: { [string]: Mutacao }
for _, m in Config.Mutacoes do
	Config.MutacaoPorId[m.id] = m
end

-- Config.PorId["tubarone"] é a normal; Config.PorId["tubarone*dourada"] é montada
-- na hora (e guardada) com nome e renda da mutação.
Config.PorId = setmetatable({}, {
	__index = function(cache: any, chave: any): Criatura?
		if type(chave) ~= "string" then
			return nil
		end
		local normal = normais[chave]
		if normal then
			return normal
		end
		local idBase, idMut = string.match(chave, "^([%w_]+)%*([%w_]+)$")
		local def = idBase and normais[idBase]
		local mut = idMut and Config.MutacaoPorId[idMut]
		if not def or not mut then
			return nil
		end
		local mutada: Criatura = {
			id = chave,
			nome = def.nome .. " " .. mut.nome,
			raridade = def.raridade,
			renda = def.renda * mut.multiplicador,
			descricao = def.descricao,
			corpo = def.corpo,
			extras = def.extras,
			base = def.id,
			mutacao = mut.id,
		}
		rawset(cache, chave, mutada)
		return mutada
	end,
}) :: any

------------------------------------------------------------------------
-- Chuva de ovos no centro do mapa
------------------------------------------------------------------------
Config.Chuva = {
	intervalo = 16, -- segundos entre uma onda e outra
	ovosPorOnda = 8,
	maxOvosNoChao = 20,
	tempoNoChao = 60, -- segundos até o ovo sumir se ninguém pegar
	-- secreto 0,005: 1 em 60 mil por Secreta (e uma Secreta Arco-íris é ~1 em 12 milhões, de verdade)
	pesos = { comum = 70, raro = 22, epico = 6.5, lendario = 1.3, mitico = 0.2, secreto = 0.005 },
	anunciarAPartirDe = "lendario", -- ovos desta raridade em diante viram ovo dourado com anúncio
}

------------------------------------------------------------------------
-- Climas: eventos de servidor com hora marcada (todo mundo vê o relógio).
-- Durante o clima, os ovos chocados ganham chances melhores. Tudo grátis.
------------------------------------------------------------------------
export type Clima = {
	id: string,
	nome: string,
	descricao: string,
	peso: number, -- chance de ser o próximo clima
	cor: Color3,
	chuvaMais: number, -- ovos caem esse tanto de vezes mais rápido
	raros: number, -- multiplica os pesos que não são comum, na chuva
	mutacao: { [string]: number }?, -- multiplica a chance dessas mutações
}

Config.Climas = {
	intervalo = 900, -- segundos entre o fim de um clima e o próximo
	duracao = 180,
	lista = {
		{
			id = "dourada",
			nome = "Chuva Dourada",
			descricao = "Mutação Dourada 3x mais comum!",
			peso = 35,
			cor = c(255, 205, 50),
			chuvaMais = 1.5,
			raros = 1,
			mutacao = { dourada = 3 },
		},
		{
			id = "doces",
			nome = "Tempestade de Doces",
			descricao = "Chove ovo 2x mais e nasce Mistureba Açucarada (x2,5)!",
			peso = 30,
			cor = c(255, 150, 210),
			chuvaMais = 2,
			raros = 1,
		},
		{
			id = "estelar",
			nome = "Noite Estelar",
			descricao = "Ovos raros caem mais e nasce Mistureba Estelar (x4)!",
			peso = 25,
			cor = c(120, 100, 255),
			chuvaMais = 1,
			raros = 2,
		},
		{
			id = "arcoiris",
			nome = "Arco-íris Mágico",
			descricao = "Mutação Arco-íris (x5) 4x mais comum!",
			peso = 10,
			cor = c(255, 120, 230),
			chuvaMais = 1.5,
			raros = 1.5,
			mutacao = { arcoiris = 4, diamante = 2 },
		},
		-- Hora da Mistura: nunca sai no sorteio (peso 0), só no horário marcado (Config.HoraDaMistura)
		{
			id = "misturona",
			nome = "Hora da Mistura",
			descricao = "Ovos 3x, raros 3x e TODAS as mutações 2x!",
			peso = 0,
			cor = c(255, 110, 200),
			chuvaMais = 3,
			raros = 3,
			mutacao = { dourada = 2, diamante = 2, arcoiris = 2, mini = 2, gigante = 2 },
		},
	} :: { Clima },
}

------------------------------------------------------------------------
-- Esteira: Misturebas desfilam no meio do mapa. Quem chegar primeiro compra
-- com moedas e ela vai andando para a base. O preço aparece em cima de cada uma.
------------------------------------------------------------------------
Config.Esteira = {
	intervalo = 4, -- segundos entre uma Mistureba e outra
	velocidade = 4, -- studs por segundo
	segundosPreco = 1500, -- preço = renda dela x este tanto de segundos
	precoMinimo = 50,
	pesos = { comum = 55, raro = 28, epico = 12, lendario = 4, mitico = 0.9, secreto = 0.02 },
	anunciarAPartirDe = "lendario",
}

-- Caixa Surpresa: cai em algum lugar do campo de vez em quando. Quem abrir primeiro ganha.
-- Códigos de presente (digite em AJUSTES). Cada um vale uma vez por conta.
-- Para lançar um código novo, é só adicionar aqui e publicar.
-- FIM DE JOGO: caçar Misturebas raras
-- Garantia (aparece na loja): a cada N ovos comprados sem tirar a raridade,
-- o N-ésimo vem com ela garantida. Zera quando a raridade (ou melhor) sai.
Config.Garantia = {
	brilhante = { raridade = "lendario", ovos = 40 },
	estelar = { raridade = "mitico", ovos = 40 },
	cosmico = { raridade = "mitico", ovos = 8 },
} :: { [string]: { raridade: string, ovos: number } }

-- Mistureba Procurada: a cada hora o jogo escolhe uma Lendária ou Mítica
-- (a mesma em todos os servidores). Quem conseguir ela na hora ganha o prêmio.
Config.Procurada = {
	duracao = 3600,
	raridades = { "lendario", "mitico" },
	premioSegundos = 600, -- 10 min da sua renda
	premioMinimo = 25000,
}

-- Coleção Brilhante: cada Mistureba diferente com mutação (ex.: Fenix Dourada)
-- conta uma vez. Quanto mais, mais renda para sempre. Vale o maior marco.
Config.MarcosBrilhantes = {
	{ achadas = 5, bonus = 0.03 },
	{ achadas = 15, bonus = 0.06 },
	{ achadas = 30, bonus = 0.12 },
	{ achadas = 60, bonus = 0.2 },
	{ achadas = 100, bonus = 0.35 },
	{ achadas = 150, bonus = 0.5 },
	{ achadas = 200, bonus = 0.75 },
}

Config.Codigos = {
	MISTURA = { nome = "2 min de moedas", segundos = 120, minimo = 1500 },
	EVENTO = { nome = "um Ovo Doce", ovo = "doce" },
	OBRIGADO = { nome = "um Ovo Brilhante", ovo = "brilhante" },
} :: { [string]: { nome: string, segundos: number?, minimo: number?, ovo: string? } }

Config.CaixaSurpresa = {
	intervalo = 300,
	duracao = 45, -- some se ninguém abrir
	premios = {
		{ nome = "20 s de moedas", segundos = 20, minimo = 500, peso = 50 },
		{ nome = "Ovo Doce", ovo = "doce", peso = 25 },
		{ nome = "Ovo Brilhante", ovo = "brilhante", peso = 15 },
		{ nome = "1 min de moedas", segundos = 60, minimo = 2000, peso = 10 },
	},
}

-- Hora da Mistura: evento grátis com hora marcada, igual para todos os servidores.
-- diaSemana: 1 = domingo ... 7 = sábado. hora em UTC (Brasília = UTC - 3).
-- Quarta 19h e sábado 15h no horário de Brasília.
Config.HoraDaMistura = {
	horarios = {
		{ diaSemana = 4, hora = 22, minuto = 0 },
		{ diaSemana = 7, hora = 18, minuto = 0 },
	},
	duracao = 1200, -- 20 minutos
	avisoAntes = 300, -- anuncia 5 minutos antes
	testeNoStudio = true, -- no Studio o evento começa 40 s depois de dar Play
}

------------------------------------------------------------------------
-- Ovos da loja de moedas. As chances aparecem na tela antes de comprar.
------------------------------------------------------------------------
export type OvoLoja = {
	id: string,
	nome: string,
	preco: number,
	pesos: { [string]: number },
}

Config.OvosLoja = {
	{ id = "basico", nome = "Ovo Básico", preco = 300, pesos = { comum = 75, raro = 22, epico = 3 } },
	{ id = "doce", nome = "Ovo Doce", preco = 2500, pesos = { comum = 45, raro = 45, epico = 10 } },
	{ id = "brilhante", nome = "Ovo Brilhante", preco = 15000, pesos = { raro = 60, epico = 35, lendario = 5 } },
	{ id = "estelar", nome = "Ovo Estelar", preco = 750000, pesos = { epico = 60, lendario = 35, mitico = 5 } },
	{ id = "cosmico", nome = "Ovo Cósmico", preco = 10000000, pesos = { lendario = 70, mitico = 30 } },
} :: { OvoLoja }

------------------------------------------------------------------------
-- Fusão: duas Misturebas da mesma raridade viram uma da raridade seguinte.
-- As secretas só saem por receita.
------------------------------------------------------------------------
Config.CustoFusao = { comum = 100, raro = 5000, epico = 60000, lendario = 2000000, mitico = 8000000 }

Config.Receitas = {
	{ a = "pinguivulcao", b = "nuvemcornio", resultado = "reimistureba" },
	{ a = "baleiastelo", b = "girafatrem", resultado = "bugigangacosmica" },
	{ a = "fenixicara", b = "dragalaxia", resultado = "misturebasuprema" },
	{ a = "aquariorca", b = "trovanguru", resultado = "tartaplaneta" },
	{ a = "tomadragao", b = "gorilava", resultado = "zeusquilo" },
	{ a = "tubarraio", b = "corujaurora", resultado = "supernovaca" },
}

------------------------------------------------------------------------
-- Base, cadeado e roubo
------------------------------------------------------------------------
Config.Base = {
	vagasIniciais = 8,
	vagasMaximo = 16, -- sem contar o gamepass
	melhorias = { 400, 6000, 150000, 3000000 }, -- cada uma dá +2 vagas (as primeiras são baratas)
	vagasPorMelhoria = 2,
	cadeadoSegundos = 60,
	cadeadoEsperaSegundos = 45, -- depois que abre, quanto tempo até poder trancar de novo
	protecaoNovatoSegundos = 120, -- quem acabou de entrar não pode ser roubado
	minimoParaSerRoubado = 3, -- quem tem menos que isso não pode ser roubado
}

Config.Jogador = {
	velocidade = 18,
	velocidadeCarregando = 12,
	alcanceTapa = 9,
	esperaTapa = 1.2, -- espera entre uma bolha e outra
	tempoNaBolha = 1.5, -- quanto tempo o alvo fica preso na bolha
	imuneDepoisDaBolha = 2.5, -- depois de sair da bolha, não pode ser preso de novo por este tempo
	tempoParaRoubar = 1.5, -- segurar o botão
}

------------------------------------------------------------------------
-- Insígnias (badges). Criar no Creator Hub é grátis (até 5 por dia por jogo).
-- Com ID 0 a insígnia não é entregue.
------------------------------------------------------------------------
Config.Insignias = {
	bemvindo = 857343059016529, -- entrou no jogo
	fusao = 2037766878266269, -- primeira fusão
	lendaria = 1207079665349531, -- achou uma Lendária (ou mais rara)
	mitica = 2570498449634083, -- achou uma Mítica (ou mais rara)
	colecionador = 1214636064282362, -- achou Config.InsigniaColecao Misturebas diferentes
}
Config.InsigniaColecao = 20

-- Ícones da tela (folha 1024x1024 com 16 ícones de 256, arte/hud_icones.png).
-- Com 0 a tela usa os emojis de antes.
Config.HudIcones = 94064191678044

------------------------------------------------------------------------
-- Robux. Os IDs ficam 0 até serem criados no Creator Hub (é grátis criar).
-- Com ID 0 o botão aparece como "em breve".
------------------------------------------------------------------------
Config.Gamepasses = {
	vip = {
		id = 2092768901,
		nome = "VIP",
		preco = 299,
		descricao = "Dobro de moedas para sempre e nome dourado.",
	},
	cadeado = {
		id = 2094556849,
		nome = "Cadeado Reforçado",
		preco = 149,
		descricao = "Sua porta fica trancada 90 segundos em vez de 60.",
	},
	mochila = {
		id = 2097130741,
		nome = "Mochila Dupla",
		preco = 199,
		descricao = "Carregue 2 ovos da chuva de uma vez.",
	},
	basegrande = {
		id = 2092240913,
		nome = "Base Grande",
		preco = 149,
		descricao = "+4 vagas na sua base.",
	},
	sortedupla = {
		id = 2093243022,
		nome = "Sorte Dupla",
		preco = 249,
		descricao = "Mutações (Dourada, Gigante, Mini, Arco-íris...) saem 2x mais e passam mais na fusão.",
	},
	rapido = {
		id = 2092673039,
		nome = "Super Velocidade",
		preco = 99,
		descricao = "Corre 40% mais rápido, até carregando ovos.",
	},
}

Config.VipMultiplicador = 2

-- Bônus de amigos: cada amigo no mesmo servidor dá +10% de moedas (até 5 amigos)
Config.AmigoBonus = 0.1
Config.AmigoMaximo = 5
Config.CadeadoReforcadoSegundos = 90
Config.BaseGrandeVagas = 4
Config.SorteDuplaMutacao = 2
Config.PremioMutacaoMinimo = 2000 -- prêmio da 1ª vez de cada mutação (ou 5 min da renda dela)
Config.PocaoOvos = 3
Config.PocaoMultiplicador = 4

-- Fusão: cada mutação das duas Misturebas tem esta chance de passar para a nova.
-- Se nenhuma passar, a nova ainda pode nascer com mutação, como um ovo.
Config.FusaoHerdarMutacao = 0.4
Config.FusaoHerdarMutacaoSorte = 0.65 -- com o passe Sorte Dupla
Config.RapidoMultiplicador = 1.4

Config.Produtos = {
	sorte = {
		id = 3733959362,
		nome = "Sorte do Servidor",
		preco = 79,
		descricao = "Ovos raros caem 2x mais para TODO o servidor por 15 minutos.",
	},
	ovoarcoiris = {
		id = 3733959440,
		nome = "Ovo Arco-íris",
		preco = 49,
		descricao = "Um ovo pago. As chances estão logo abaixo.",
	},
	moedas = {
		id = 3733959502,
		nome = "Saco de Moedas",
		preco = 25,
		descricao = "Ganha 10 minutos da sua renda atual (mínimo 500 moedas).",
	},
	pocao = {
		id = 3733992006,
		nome = "Poção de Mutação",
		preco = 39,
		descricao = "Os próximos 3 ovos que você chocar têm 4x mais chance de mutação.",
	},
	pacote = {
		id = 3737303900,
		nome = "Pacote Inicial",
		preco = 99,
		descricao = "Uma vez por conta: 2 Ovos Arco-íris, 1 Poção de Mutação e o rastro exclusivo Estrela Inicial.",
	},
	presentevip = {
		id = 3737304067,
		nome = "Presentear VIP",
		preco = 299,
		descricao = "Dê o VIP para um amigo que está no servidor.",
		passe = "vip",
	},
	presentesorte = {
		id = 3737304151,
		nome = "Presentear Sorte Dupla",
		preco = 249,
		descricao = "Dê a Sorte Dupla para um amigo que está no servidor.",
		passe = "sortedupla",
	},
	presente = {
		id = 3733965774,
		nome = "Presente Agora",
		preco = 19,
		descricao = "Abre agora o seu próximo presente por tempo jogando.",
	},
}

-- Presente por tempo jogando: um ovo de graça a cada 5 minutos online,
-- e a cada 3 presentes vem um Ovo Brilhante.
Config.PresenteTempo = {
	intervalo = 300,
	primeiros = { 45, 120, 240 }, -- os primeiros presentes chegam rápido (segundos depois de entrar)
	ovo = "basico",
	especialACada = 3,
	ovoEspecial = "brilhante",
}

Config.SorteMinutos = 15
Config.SorteMultiplicadorRaros = 2
Config.OvoArcoIrisPesos = { epico = 55, lendario = 38, mitico = 7 }
Config.SacoMoedasMinutos = 10
Config.SacoMoedasMinimo = 500

------------------------------------------------------------------------
-- Coisas que fazem voltar todo dia
------------------------------------------------------------------------
-- Renascer: zera moedas e Misturebas, mas a renda fica maior para sempre.
Config.Renascer = {
	precoBase = 150000000, -- moedas para o 1º renascimento
	crescimento = 6, -- cada renascimento custa 6x o anterior (fica bem difícil)
	bonusPorRenascimento = 0.5, -- +50% de renda por renascimento
	-- ao renascer ganha um ovo para recomeçar com uma Mistureba boa (chances na tela)
	ovoPesos = { epico = 70, lendario = 30 },
	-- rastros exclusivos por quantidade de renascimentos
	rastros = {
		{ vezes = 1, rastro = "fenix" },
		{ vezes = 3, rastro = "aurora" },
		{ vezes = 5, rastro = "supernova" },
	},
}

-- Grupo do jogo: quem é membro ganha +10% de moedas e um ovo grátis por dia.
-- id 0 = desligado (nada aparece no jogo).
Config.Grupo = {
	id = 206844079,
	nome = "Mistureba Oficial",
	bonus = 0.1,
	ovoDiario = "brilhante",
}

-- Quem tem Roblox Premium ganha +10% de moedas (não é vendido aqui; é do próprio Roblox)
Config.PremiumBonus = 0.1

-- Ganhos enquanto está fora do jogo
Config.Offline = { maxHoras = 2, porcento = 0.3 }

-- Prêmio por dias seguidos entrando (depois do 7º dia, recomeça no 1º)
Config.PremioDiario = {
	{ moedas = 300 },
	{ moedas = 800 },
	{ moedas = 2000 },
	{ ovo = "basico" },
	{ moedas = 6000 },
	{ moedas = 12000 },
	{ ovo = "brilhante" },
}

-- Misturedex: achar uma Mistureba nova pela primeira vez dá este tanto de segundos da renda dela
Config.PremioDescobertaSegundos = 120

-- Marcos da Misturedex: quanto mais Misturebas diferentes, mais renda para sempre.
-- Vale o maior marco alcançado.
Config.MarcosDex = {
	{ achadas = 5, bonus = 0.1 },
	{ achadas = 10, bonus = 0.25 },
	{ achadas = 20, bonus = 0.5 },
	{ achadas = 30, bonus = 0.75 },
	{ achadas = 40, bonus = 1 },
}

-- Melhorias permanentes compradas com moedas (não somem ao renascer).
-- Preço do próximo nível = precoBase * crescimento ^ nível atual.
export type Upgrade = {
	id: string,
	nome: string,
	descricao: string,
	max: number,
	precoBase: number,
	crescimento: number,
	porNivel: number,
	cor: Color3,
}
Config.Upgrades = {
	{
		id = "renda",
		nome = "Renda Turbo",
		descricao = "+8% de moedas por segundo a cada nível",
		max = 15,
		precoBase = 20000,
		crescimento = 2.6,
		porNivel = 0.08,
		cor = c(255, 205, 60),
	},
	{
		id = "sorte",
		nome = "Trevo da Sorte",
		descricao = "+10% de chance de mutação a cada nível",
		max = 10,
		precoBase = 50000,
		crescimento = 3.5,
		porNivel = 0.1,
		cor = c(120, 230, 120),
	},
	{
		id = "velocidade",
		nome = "Tênis Veloz",
		descricao = "+4% de velocidade a cada nível",
		max = 5,
		precoBase = 3000,
		crescimento = 2.6,
		porNivel = 0.04,
		cor = c(90, 180, 255),
	},
	{
		id = "cadeado",
		nome = "Cadeado Forte",
		descricao = "+5 segundos de base trancada a cada nível",
		max = 6,
		precoBase = 8000,
		crescimento = 2.4,
		porNivel = 5,
		cor = c(200, 140, 255),
	},
	{
		id = "fusao",
		nome = "Fusão Barata",
		descricao = "-5% no preço da fusão a cada nível",
		max = 6,
		precoBase = 25000,
		crescimento = 8,
		porNivel = 0.05,
		cor = c(200, 110, 255),
	},
	{
		id = "roleta",
		nome = "Roleta Rápida",
		descricao = "-30 segundos de espera da roleta grátis a cada nível",
		max = 4,
		precoBase = 300000,
		crescimento = 10,
		porNivel = 30,
		cor = c(255, 120, 170),
	},
	{
		id = "cofrinho",
		nome = "Cofrinho",
		descricao = "+1 hora de moedas guardadas enquanto você está fora",
		max = 4,
		precoBase = 100000,
		crescimento = 5,
		porNivel = 1,
		cor = c(120, 220, 255),
	},
} :: { Upgrade }

-- Temas da base: pintam o chão, as paredes e os pedestais da sua base.
-- Só enfeite (todo mundo vê), não dá vantagem nenhuma.
export type TemaBase = {
	id: string,
	nome: string,
	preco: number,
	chao: Color3,
	parede: Color3,
	faixa: Color3,
	pedestal: Color3,
}
Config.TemasBase = {
	{
		id = "doce",
		nome = "Doceria",
		preco = 40000,
		chao = c(255, 225, 240),
		parede = c(255, 140, 200),
		faixa = c(150, 235, 210),
		pedestal = c(255, 190, 220),
	},
	{
		id = "oceano",
		nome = "Fundo do Mar",
		preco = 250000,
		chao = c(190, 235, 255),
		parede = c(40, 130, 220),
		faixa = c(90, 230, 230),
		pedestal = c(120, 200, 255),
	},
	{
		id = "floresta",
		nome = "Floresta Mágica",
		preco = 1500000,
		chao = c(200, 240, 180),
		parede = c(70, 160, 80),
		faixa = c(255, 220, 90),
		pedestal = c(150, 110, 70),
	},
	{
		id = "galaxia",
		nome = "Galáxia",
		preco = 12000000,
		chao = c(60, 40, 110),
		parede = c(30, 20, 70),
		faixa = c(190, 110, 255),
		pedestal = c(110, 70, 200),
	},
	{
		id = "ouro",
		nome = "Palácio de Ouro",
		preco = 90000000,
		chao = c(255, 245, 200),
		parede = c(240, 180, 30),
		faixa = c(255, 255, 255),
		pedestal = c(255, 210, 60),
	},
} :: { TemaBase }

-- Fusão automática e "Fundir tudo": só junta Misturebas destravadas,
-- da raridade escolhida para baixo, e deixa de fora ingredientes de receita secreta.
Config.AutoFusao = {
	intervalo = 4, -- segundos entre uma rodada automática e outra
	maxPorVez = 30, -- fusões no máximo numa rodada
	-- até que raridade o "Fundir tudo" junta (as duas Misturebas são desta raridade ou menor)
	opcoesAte = { "comum", "raro", "epico", "lendario" },
	ate = "epico",
}

-- Rastros: enfeite que segue o personagem. Só visual, não dá vantagem nenhuma.
-- especial: não se compra com moedas, se ganha (renascendo ou no Pacote Inicial)
export type Rastro = { id: string, nome: string, preco: number, cores: { Color3 }, especial: string? }
Config.Rastros = {
	{ id = "ceu", nome = "Céu", preco = 25000, cores = { c(120, 200, 255), c(255, 255, 255) } },
	{ id = "fogo", nome = "Fogo", preco = 150000, cores = { c(255, 220, 60), c(255, 90, 30) } },
	{ id = "doce", nome = "Doce", preco = 600000, cores = { c(255, 150, 210), c(160, 230, 255) } },
	{ id = "galaxia", nome = "Galáxia", preco = 3000000, cores = { c(120, 60, 255), c(255, 80, 220) } },
	{
		id = "arcoiris",
		nome = "Arco-íris",
		preco = 15000000,
		cores = { c(255, 70, 70), c(255, 220, 60), c(80, 230, 90), c(60, 170, 255), c(190, 90, 255) },
	},
	{ id = "ouro", nome = "Ouro Puro", preco = 80000000, cores = { c(255, 240, 150), c(255, 180, 20) } },
	{
		id = "estrela",
		nome = "Estrela Inicial",
		preco = 0,
		especial = "pacote",
		cores = { c(255, 255, 255), c(255, 230, 120), c(120, 220, 255) },
	},
	{
		id = "fenix",
		nome = "Fênix",
		preco = 0,
		especial = "renascer1",
		cores = { c(255, 240, 120), c(255, 110, 40), c(200, 30, 60) },
	},
	{
		id = "aurora",
		nome = "Aurora",
		preco = 0,
		especial = "renascer3",
		cores = { c(80, 255, 190), c(80, 160, 255), c(220, 110, 255) },
	},
	{
		id = "supernova",
		nome = "Supernova",
		preco = 0,
		especial = "renascer5",
		cores = { c(255, 255, 255), c(255, 90, 220), c(90, 60, 255), c(20, 20, 60) },
	},
} :: { Rastro }

-- Vender uma Mistureba dá este tanto de segundos da renda dela.
-- Tem que ser bem menos que o preço do ovo, senão comprar e vender vira máquina de moedas.
Config.VendaSegundos = 15

-- Roleta grátis: um giro a cada 10 minutos jogando. As chances aparecem na tela.
export type PremioRoleta = {
	nome: string,
	peso: number,
	cor: Color3,
	segundos: number?, -- prêmio em moedas = segundos da sua renda
	minimo: number?,
	ovo: string?, -- ou um ovo da loja
}
Config.Roleta = {
	intervalo = 600,
	premios = {
		{ nome = "1 min de moedas", segundos = 60, minimo = 300, peso = 30, cor = c(255, 220, 80) },
		{ nome = "Ovo Básico", ovo = "basico", peso = 20, cor = c(200, 200, 200) },
		{ nome = "3 min de moedas", segundos = 180, minimo = 800, peso = 18, cor = c(255, 170, 60) },
		{ nome = "Ovo Doce", ovo = "doce", peso = 15, cor = c(255, 140, 200) },
		{ nome = "Ovo Brilhante", ovo = "brilhante", peso = 9, cor = c(80, 170, 255) },
		{ nome = "10 min de moedas", segundos = 600, minimo = 3000, peso = 6, cor = c(120, 255, 120) },
		{ nome = "Ovo Estelar", ovo = "estelar", peso = 2, cor = c(190, 90, 255) },
	} :: { PremioRoleta },
}

-- Missões diárias: 3 por dia (iguais para todo o servidor), trocam à meia-noite UTC.
export type Missao = { tipo: string, meta: number, texto: string }
Config.Missoes = {
	porDia = 3,
	premioSegundos = 180, -- prêmio de cada missão = 3 minutos da sua renda
	premioMinimo = 500,
	ovoFinal = "brilhante", -- completar as 3 dá este ovo
	lista = {
		{ tipo = "ovos", meta = 10, texto = "Choque %d ovos" },
		{ tipo = "ovos", meta = 30, texto = "Choque %d ovos" },
		{ tipo = "chuva", meta = 15, texto = "Pegue %d ovos da chuva" },
		{ tipo = "fusoes", meta = 3, texto = "Faça %d fusões" },
		{ tipo = "roubos", meta = 2, texto = "Roube %d Misturebas" },
		{ tipo = "bolhas", meta = 5, texto = "Prenda %d ladrões numa bolha" },
		{ tipo = "minutos", meta = 15, texto = "Jogue %d minutos" },
		{ tipo = "trancar", meta = 5, texto = "Tranque sua base %d vezes" },
	} :: { Missao },
}

return Config
