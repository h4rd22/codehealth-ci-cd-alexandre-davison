# Balanceamento (Lucas): Normal, Atos 1 a 3

O simulador está em `sim.py` (Python, roda fora do jogo). Ele copia as fórmulas do `Config.luau` e do `GameServer.server.luau`: XP, ouro, chance e raridade do drop, nível do item, síntese de 6 com sorte (+2/+1/0/-1), custo da forja, treino, vida e dano dos inimigos, armadura, hordas, cura por horda e tempo do chefe (`ChefeTempo` = 120 s). Se perder para o chefe, o herói volta uma fase.

Para rodar: `python sim.py ambos 10 150` (10 partidas de 150 h). O resultado mais recente está em `resultado.txt`.

**Jogador simulado:** um Guerreiro idle. Ele veste sempre o melhor item, sintetiza tudo o que der e treina Força/Vitalidade com o ouro que sobra, guardando ouro para a próxima síntese cara. Quando a mochila enche, vende primeiro os itens de raridade mais baixa. O simulador **não** conta joias, conjuntos, avatares nem as magias do Mago. Na prática, isso dá ao jogador uma folga de uns 10 a 30%.

## Metas

| Marco | Meta |
|---|---|
| Chefe Ato 1 (Pen) | ~2,5–3 h, várias tentativas (muro) |
| Chefe Ato 2 (Deidaro) | ~5–6 h |
| Chefe Ato 3 (Madaro) | ~8–9 h |
| 1º Raro / Épico | ~15 min / ~30–60 min (dopamina logo no começo) |
| 1º Lendário | ~7 h |
| 1º Mítico | ~20 h |
| 1º Imortal | muito raro: 50–100 h |
| Secreto | 1 em 2.000 vitórias contra o chefe (não mexi) |

## Antes × depois (mediana de 10 partidas)

| Marco | Antes | Depois |
|---|---|---|
| Chefe 1-10 (Pen) | 4,7 h | **2,7 h** (cerca de 14 tentativas) |
| Chefe 2-10 (Deidaro) | 7,3 h (passava na 1ª tentativa) | **5,7 h** (cerca de 25 tentativas) |
| Chefe 3-10 (Madaro) | 9,5 h (sem muro) | **8,3 h** (muro de ~1 h) |
| 1º Incomum | 10 min | 6 min |
| 1º Raro | 2,3 h | **16 min** |
| 1º Épico | 9,4 h | **28 min** |
| 1º Lendário | 18 h | **7,4 h** |
| 1º Mítico | 95 h | **21 h** |
| 1º Imortal | nunca (>150 h) | **~100 h** (de 50 a 100 h conforme a sorte) |

### O que estava ruim antes

- O Ato 1 era lento por causa de inimigos "esponja": tinham de 5x a 15x de vida extra. O Ato 2 e o Ato 3 ficavam **planos**: a vida dos inimigos quase não crescia entre a 2-1 e a 3-9, então os dois passavam rápido. O Deidaro morria na primeira tentativa e o Madaro não segurava ninguém.
- Na 1ª hora quase só caíam itens Comuns. O primeiro Raro saía com mais de 2 h e o primeiro Épico com ~9 h: pouca dopamina.
- O Imortal nunca saía, e por isso a **Gravação (que exige Imortal) ficava inalcançável**.

## Mudanças aplicadas (só números, em `Config.luau`)

| Número | Antes | Depois | Por quê |
|---|---|---|---|
| `Inimigo.MultChefe` | 14 | **32** | Cada chefe vira um muro que pede farmar e sintetizar |
| `Inimigo.VidaCrescimento` | 1,09 | **1,115** | O Ato 2 e o Ato 3 voltam a ficar mais difíceis a cada fase |
| `Inimigo.ReforcoInicio` / `ReforcoRampa` | 4,0 / 0,2 | **2,0 / 0,1** | Menos "esponja" no Ato 1: as mortes ficam mais rápidas (mais ritmo e mais drops) |
| `ChanceDrop` | 3% | **4%** | Mais itens = mais material para a síntese |
| Pesos do Normal | 78/18/3,4/0,55/0,05 | **70/20/7/2/0,3** | Raro e Épico logo cedo; Lendário em ~7 h |
| `LimiteInventario` | 40 | **80** | Com 13 espaços e síntese de 6, uma mochila de 40 enchia e travava a síntese |

## Buracos encontrados

1. **Farmar o chefe com "Repetir" (o MAIOR).** Cada vitória contra o Pen dá 1.200 de ouro (200x + 50% do baú). É o mesmo que uma fase 3-9 inteira (70 inimigos, ~4 min). Além disso, vem **1 item garantido uma raridade acima**, 2 a 4 pergaminhos e joia 20x mais provável. Um herói forte mata o Pen em ~10–15 s, o que dá cerca de **15x mais ouro e 5x mais itens por hora** do que farmar fases, e um Rinnegan (Secreto) a cada ~8 h. *Isso não se resolve só com números.* Sugestão (precisa mudar código, cabe ao parent decidir): o baú do chefe repetido só dá o item garantido uma vez a cada X minutos, ou o "Repetir" não vale para a fase do chefe.
2. **Atributos em % crescem como os de valor fixo.** Anel (dano %), brinco (dano crítico), colar (vida %), luvas e bracelete (velocidade de ataque) multiplicam por 1,06 a cada nível do item, como o dano da arma. Como esses % se multiplicam entre si, um anel Lendário no nível 40 já dá +200% de dano. No Normal o jogo segura, porque a velocidade de ataque tem teto de 150%. **No Pesadelo e acima vai explodir.** Sugestão de fórmula: usar para os % o mesmo "crescimento suave" que o elmo e as botas já usam (`criarItem`, no GameServer).
3. **Números que o código não usa:** `DropsChefe.Ouro` e `DropsChefe.Equipamento` (épico 75% / lendário 22% / mítico 3%). Na prática, o baú do chefe usa os pesos da dificuldade +1 raridade. Dá para apagar esses números ou ligá-los no código.
4. **Vender × sintetizar:** está bem. Sintetizar sempre custa mais ouro do que a venda rende, e a Alquimia não cria ouro infinito (6 Míticos vendidos = 2.400; o Imortal vale 1.200). O treino tem custo que cresce 1,2x por nível, então não dá ouro infinito.
5. **Ouro sobrando no fim:** depois do Madaro o ouro se acumula (o treino passa de 800 mil por nível). Hoje não há onde gastar. Vale pensar em um destino para esse ouro quando o Pesadelo abrir.
6. **Dificuldades trancadas:** `VidaCrescimento` vale para todas. Quando o Pesadelo abrir, é preciso **rodar o simulador de novo** (mudar `NivelNormal` e os pesos em `sim.py`).
