"""Simulador de balanceamento (fora do jogo).

Reproduz as formulas de jogo/src/shared/Config.luau e jogo/src/server/GameServer.server.luau
para um jogador idle tipico (Guerreiro, sintese automatica, veste sempre o melhor item,
treina Forca/Vitalidade com o ouro que sobra). Uso:

    python sim.py            -> compara ANTES x DEPOIS (media de varias partidas)
    python sim.py depois 5   -> so o conjunto "depois", 5 partidas
"""

import copy
import math
import random
import sys

HORAS = 150
RAR = ["comum", "incomum", "raro", "epico", "lendario", "mitico", "imortal", "divino", "secreto"]

# ---------------------------------------------------------------- numeros do Config (ANTES)
ANTES = dict(
    MonstrosPorFase=70,
    HordaInicio=[3, 3, 4, 4, 5, 5, 6, 6, 7],
    HordaTamanho=7,
    DanoHorda=0.6,
    CuraHorda=0.25,
    Heroi=dict(Dano=10, DanoPorNivel=1.0, Variacao=0.25, ChanceCritico=0.10, MultCritico=2.5,
               CriticoMaximo=0.75, Vida=120, VidaPorNivel=16),
    Classe=dict(dano=1.0, vida=1.35, critico=0, intervalo=0.55),  # Guerreiro
    XPBase=5, XPCresc=1.06,
    OuroBase=2, OuroCresc=1.065,
    NivelNormal=(1, 34),
    Pesos=[78, 18, 3.4, 0.55, 0.05, 0, 0, 0, 0],
    Inimigo=dict(VidaBase=30, VidaCrescimento=1.09, DanoBase=2, DanoCrescimento=1.065, MultChefe=14,
                 AtaqueIntervalo=1.6, DanoChefeGolpe=1.3, ReforcoInicio=4.0, ReforcoRampa=0.2,
                 ReforcoPlatoAte=14, ReforcoAteNivel=50),
    ChefeTempo=120,
    Treino=dict(forca=(1.5, 25, 1.2, 200), vitalidade=(14, 25, 1.2, 200)),
    ChanceDrop=0.03,
    ItemNivel=dict(PesoInimigo=0.7, PesoHeroi=0.3, Variacao=2, Crescimento=1.06),
    LimiteInventario=40,
    Mult=[1.0, 1.6, 2.5, 4.0, 7.0, 12.0, 20.0, 30.0, 50.0],
    Forjavel=[True] * 6 + [False] * 3,
    ForjaQtd=6,
    ForjaCusto=dict(comum=10, incomum=30, raro=90, epico=250, lendario=700, mitico=2000),
    ForjaCresc=1.06,
    Sorte=[(2, 8), (1, 70), (0, 20), (-1, 2)],
    MaxResultado=6,  # indice 0-based do Imortal
    RAR=RAR,
    CapBau=5,  # bau do chefe/estagio: no maximo Mitico (indice 0-based)
    Secreto=8,
    BauOuroMult=6, BauChanceItem=0.25,
    ChefeEquip=True,
    SecretoChance=0.0005,
    ValorVenda=dict(comum=3, incomum=8, raro=20, epico=50, lendario=150, mitico=400, imortal=1200,
                    divino=4000, secreto=8000),
    # slot: (atributo, valor) -- igual a Config.Slots
    Slots=dict(arma=("dano", 3), armaSec=("dano", 1.5), elmo=("critico", 0.02), armadura=("vida", 15),
               luvas=("velAtaque", 0.02), calca=("armadura", 6), botas=("velocidade", 1),
               anel=("danoPct", 0.03), brinco=("critDano", 0.08), colar=("vidaPct", 0.03),
               bracelete=("velAtaque", 0.015), cinto=("armadura", 5), broche=("resistencia", 0.02)),
)
CLASSE_SLOTS = {"arma", "armaSec", "elmo", "armadura", "luvas", "calca"}

# ---------------------------------------------------------------- DEPOIS (preenchido no passo 2)
DEPOIS = copy.deepcopy(ANTES)
DEPOIS.update(
    RAR=["comum", "raro", "ultraRaro", "lendario", "imortal", "divino", "secreto"],
    Mult=[1.0, 2.0, 4.0, 8.0, 18.0, 30.0, 50.0],
    Forjavel=[True] * 4 + [False] * 3,
    MaxResultado=4,
    CapBau=3,
    Secreto=6,
    ForjaCusto=dict(comum=10, raro=60, ultraRaro=250, lendario=2000),
    ValorVenda=dict(comum=3, raro=12, ultraRaro=50, lendario=200, imortal=1200, divino=4000, secreto=8000),
    LimiteInventario=80,
    ChanceDrop=0.04,
    Pesos=[74, 22, 3.6, 0.4, 0, 0, 0],
)
DEPOIS["Inimigo"].update(ReforcoInicio=2.0, ReforcoRampa=0.1, MultChefe=32, VidaCrescimento=1.115)


# ---------------------------------------------------------------- formulas (iguais ao Luau)
def xp_inimigo(P, n):
    return max(1, math.floor(P["XPBase"] * P["XPCresc"] ** (n - 1) + 0.5))


def xp_para_nivel(P, n):
    return math.floor(xp_inimigo(P, n) * min(90 + 2 * n, 15 + 8 * n))


def mult_xp(nh, ni):
    d = nh - ni
    return min(1, max(0.05, 1 - 0.2 * max(0, d - 2)))


def ouro_inimigo(P, n):
    return max(1, math.floor(P["OuroBase"] * P["OuroCresc"] ** (n - 1) + 0.5))


def vida_inimigo(P, n, chefe):
    I = P["Inimigo"]
    v = I["VidaBase"] * I["VidaCrescimento"] ** (n - 1)
    plato = I["ReforcoPlatoAte"]
    pico = 1 + I["ReforcoInicio"] * (1 + I["ReforcoRampa"] * (plato - 1))
    if n <= plato:
        v *= 1 + I["ReforcoInicio"] * (1 + I["ReforcoRampa"] * (n - 1))
    elif n < I["ReforcoAteNivel"]:
        v *= pico ** (1 - (n - plato) / (I["ReforcoAteNivel"] - plato))
    if chefe:
        v *= I["MultChefe"]
    return math.floor(v + 0.5)


def dano_inimigo(P, n):
    I = P["Inimigo"]
    return math.floor(I["DanoBase"] * I["DanoCrescimento"] ** (n - 1) + 0.5)


def reducao(P, arm, n):
    k = 10 * dano_inimigo(P, n) + 20
    return min(0.75, arm / (arm + k))


def fases(P):
    a, b = P["NivelNormal"]
    out = []
    for s in range(30):
        ato, num = s // 10 + 1, s % 10 + 1
        chefe = num == 10
        n = math.floor(a + (b - a) * s / 29 + 0.5) + (2 if chefe else 0)
        out.append(dict(ato=ato, num=num, nivel=n, chefe=chefe,
                        ouro=ouro_inimigo(P, n) * (200 if chefe else 1),
                        xp=xp_inimigo(P, n) * (25 if chefe else 1)))
    return out


def custo_forja(P, ri, nivel):
    return math.floor(P["ForjaCusto"].get(P["RAR"][ri], 0) * P["ForjaCresc"] ** (nivel - 1) + 0.5)


def custo_treino(P, t, n):
    v, base, cresc, mx = P["Treino"][t]
    return math.floor(base * cresc ** n + 0.5)


# ---------------------------------------------------------------- jogador
class Jogo:
    def __init__(self, P, seed, classe_propria=True):
        self.P, self.r = P, random.Random(seed)
        self.F = fases(P)
        self.t = 0.0
        self.nivel, self.xp, self.ouro = 1, 0, 0
        self.fase = 0
        self.itens = []  # (slot, ri, nivel, valor, classeOk)
        self.equip = {}
        self.treino = dict(forca=0, vitalidade=0)
        self.marcos = {}
        self.chefes = {}
        self.tentativas = {}
        self.forjas = 0
        self.vendido_cheio = 0
        self.ouro_total = 0

    # ---- itens
    def nivel_drop(self, ni):
        c = self.P["ItemNivel"]
        base = ni * c["PesoInimigo"] + self.nivel * c["PesoHeroi"]
        return max(1, math.floor(base + 0.5) + self.r.randint(-c["Variacao"], c["Variacao"]))

    def raridade(self):
        p = self.P["Pesos"]
        x = self.r.random() * sum(p)
        for i, w in enumerate(p):
            x -= w
            if x <= 0:
                return i
        return 0

    def criar(self, ri, nivel, slot=None, classe=None):
        P = self.P
        slot = slot or self.r.choice(list(P["Slots"]))
        atr, val = P["Slots"][slot]
        mult = P["Mult"][ri]
        if atr in ("critico", "velocidade"):
            bruto = val * (1 + (mult - 1) * 0.25) * (1 + 0.03 * (nivel - 1))
        else:
            bruto = val * mult * P["ItemNivel"]["Crescimento"] ** (nivel - 1)
        bruto *= 0.85 + self.r.random() * 0.3
        ok = True
        if slot in CLASSE_SLOTS:
            ok = classe if classe is not None else (self.r.random() < 0.6 or self.r.random() < 1 / 3)
        return [slot, ri, nivel, bruto, ok]

    def marcar(self, ri):
        nome = self.P["RAR"][ri]
        if nome not in self.marcos:
            self.marcos[nome] = self.t

    def guardar(self, it, forja=False):
        self.marcar(it[1])
        if len(self.itens) + len(self.equip) >= self.P["LimiteInventario"]:
            self.limpar()
            if len(self.itens) + len(self.equip) >= self.P["LimiteInventario"]:
                self.vendido_cheio += 1
                self.ganhar_ouro(self.P["ValorVenda"][self.P["RAR"][it[1]]], bonus=False)
                return
        self.itens.append(it)
        self.vestir()
        self.sintetizar()

    def limpar(self):
        """Jogador ativo: quando enche, vende o item mais fraco do slot com menos copias (nao forma 6)."""
        cont = {}
        for it in self.itens:
            cont[(it[0], it[1])] = cont.get((it[0], it[1]), 0) + 1
        piores = sorted(self.itens, key=lambda it: (it[1], cont[(it[0], it[1])], it[3]))
        for it in piores[:5]:
            self.itens.remove(it)
            self.ganhar_ouro(self.P["ValorVenda"][self.P["RAR"][it[1]]], bonus=False)

    def vestir(self):
        for it in list(self.itens):
            if not it[4]:
                continue
            atual = self.equip.get(it[0])
            if atual is None or it[3] > atual[3]:
                self.itens.remove(it)
                if atual:
                    self.itens.append(atual)
                self.equip[it[0]] = it

    def sintetizar(self):
        P = self.P
        mudou = True
        while mudou:
            mudou = False
            grupos = {}
            for it in self.itens:
                if P["Forjavel"][it[1]]:
                    grupos.setdefault((it[0], it[1]), []).append(it)
            for (slot, ri), g in sorted(grupos.items(), key=lambda kv: kv[0][1]):
                if len(g) < P["ForjaQtd"]:
                    continue
                g.sort(key=lambda it: it[3])
                usar = g[: P["ForjaQtd"]]
                nivel = max(it[2] for it in usar)
                custo = custo_forja(P, ri, nivel)
                if self.ouro < custo:
                    continue
                self.ouro -= custo
                for it in usar:
                    self.itens.remove(it)
                tot = sum(w for _, w in P["Sorte"])
                x, salto = self.r.random() * tot, 1
                for s, w in P["Sorte"]:
                    x -= w
                    if x <= 0:
                        salto = s
                        break
                novo = ri + salto
                if novo > P["MaxResultado"]:
                    novo = min(ri + 1, P["MaxResultado"])
                novo = max(0, novo)
                classe = all(it[4] for it in usar) or slot in CLASSE_SLOTS  # mistura vira da sua classe
                self.forjas += 1
                it = self.criar(novo, nivel, slot, classe=True if classe else None)
                self.marcar(novo)
                self.itens.append(it)
                self.vestir()
                mudou = True
                break

    # ---- stats (igual calcularStats, sem joias/conjunto/avatar = margem do jogador)
    def stats(self):
        P, h, c = self.P, self.P["Heroi"], self.P["Classe"]
        dano = h["Dano"] + (self.nivel - 1) * h["DanoPorNivel"]
        vida = h["Vida"] + (self.nivel - 1) * h["VidaPorNivel"]
        crit, arm, critD, vel, dpct, vpct = h["ChanceCritico"], 0, 0, 0, 0, 0
        for slot, it in self.equip.items():
            atr, v = P["Slots"][slot][0], it[3]
            if atr == "dano":
                dano += max(1, round(v))
            elif atr == "vida":
                vida += v
            elif atr == "critico":
                crit += v
            elif atr == "armadura":
                arm += v
            elif atr == "critDano":
                critD += v
            elif atr == "velAtaque":
                vel += v
            elif atr == "danoPct":
                dpct += v
            elif atr == "vidaPct":
                vpct += v
        dano += self.treino["forca"] * P["Treino"]["forca"][0]
        vida += self.treino["vitalidade"] * P["Treino"]["vitalidade"][0]
        dpct = (1 + dpct) * c["dano"] - 1
        vpct = (1 + vpct) * c["vida"] - 1
        crit = min(crit + c["critico"], h["CriticoMaximo"])
        vel = min(vel, 1.5)
        inter = c["intervalo"] / (1 + vel)
        dano = math.floor(dano * (1 + dpct) + 0.5)
        vida = math.floor(vida * (1 + vpct) + 0.5)
        golpe = dano * (1 + crit * (h["MultCritico"] + critD - 1))
        return dict(dps=golpe / inter, golpe=golpe, vida=vida, arm=arm, dano=dano)

    # ---- economia
    def ganhar_ouro(self, q, bonus=True):
        self.ouro += q
        self.ouro_total += q

    def treinar(self):
        P = self.P
        self.sintetizar()
        reserva = 4 * custo_forja(P, 3, max(1, self.nivel))
        # guarda ouro para a sintese cara que esta quase pronta (4+ itens iguais)
        grupos = {}
        for it in self.itens:
            k = (it[0], it[1])
            grupos[k] = grupos.get(k, []) + [it[2]]
        for (slot, ri), nivs in grupos.items():
            if len(nivs) >= P["ForjaQtd"] - 2 and P["Forjavel"][ri]:
                reserva = max(reserva, 1.5 * custo_forja(P, ri, max(nivs)))
        while True:
            t = min(self.treino, key=lambda k: custo_treino(P, k, self.treino[k]))
            c = custo_treino(P, t, self.treino[t])
            if self.ouro - c < reserva or self.treino[t] >= P["Treino"][t][3]:
                return
            self.ouro -= c
            self.treino[t] += 1

    def ganhar_xp(self, q):
        self.xp += q
        while self.xp >= xp_para_nivel(self.P, self.nivel):
            self.xp -= xp_para_nivel(self.P, self.nivel)
            self.nivel += 1

    def matar(self, f):
        P = self.P
        self.ganhar_ouro(f["ouro"])
        self.ganhar_xp(max(1, math.floor(f["xp"] * mult_xp(self.nivel, f["nivel"]) + 0.5)))
        if not f["chefe"] and self.r.random() < P["ChanceDrop"]:
            self.guardar(self.criar(self.raridade(), self.nivel_drop(f["nivel"])))

    # ---- fases
    def jogar_fase(self):
        P, f = self.P, self.F[self.fase]
        s = self.stats()
        if f["chefe"]:
            return self.lutar_chefe(f, s)
        horda = P["HordaTamanho"]
        if f["ato"] == 1 and f["num"] <= len(P["HordaInicio"]):
            horda = P["HordaInicio"][f["num"] - 1]
        hp_ini = vida_inimigo(P, f["nivel"], False)
        golpes = max(1, math.ceil(hp_ini / max(1, s["golpe"]) - 0.3))
        tk = golpes * (P["Classe"]["intervalo"] * s["golpe"] / s["dps"] / P["Classe"]["intervalo"]) + 0.35
        tk = golpes * (s["golpe"] / s["dps"]) + 0.35
        red = reducao(P, s["arm"], f["nivel"])
        dps_in = dano_inimigo(P, f["nivel"]) * P["DanoHorda"] / P["Inimigo"]["AtaqueIntervalo"] * (1 - red)
        hp = s["vida"]
        mortos = 0
        while mortos < P["MonstrosPorFase"]:
            n = min(horda, P["MonstrosPorFase"] - mortos)
            hp -= dps_in * tk * n * (n + 1) / 2
            if hp <= 0:  # derrota: recomeca a fase (kills = 0)
                self.t += tk * n / 2 + 2.5 + 3
                return False
            for _ in range(n):
                self.matar(f)
            self.t += tk * n + 34 / 16
            mortos += n
            hp = min(s["vida"], hp + s["vida"] * P["CuraHorda"] + s["vida"] * 0.06 * 0.1)
        # bau de estagio
        self.ganhar_ouro(f["ouro"] * P["BauOuroMult"])
        if self.r.random() < P["BauChanceItem"]:
            self.guardar(self.criar(min(self.raridade() + 1, P["CapBau"]), self.nivel_drop(f["nivel"])))
        self.treinar()
        return True

    def lutar_chefe(self, f, s):
        P = self.P
        nome = f"{f['ato']}-10"
        self.tentativas[nome] = self.tentativas.get(nome, 0) + 1
        hp_b = vida_inimigo(P, f["nivel"], True)
        red = reducao(P, s["arm"], f["nivel"])
        dps_b = dano_inimigo(P, f["nivel"]) * (P["Inimigo"]["DanoChefeGolpe"] / P["Inimigo"]["AtaqueIntervalo"] + 0.4)
        dps_b *= 1 - red
        t_matar = hp_b / s["dps"] + 3
        t_morrer = s["vida"] / max(0.01, dps_b)
        if t_matar <= P["ChefeTempo"] and t_matar < t_morrer:
            self.t += t_matar + 4
            self.matar(f)
            self.ganhar_ouro(math.floor(f["ouro"] * 0.5 + 0.5))
            nv = self.nivel_drop(f["nivel"]) + 2
            self.guardar(self.criar(min(self.raridade() + 1, P["CapBau"]), nv))
            if self.r.random() < P["SecretoChance"]:
                self.marcar(P["Secreto"])
            if nome not in self.chefes:
                self.chefes[nome] = self.t
            self.treinar()
            return True
        self.t += min(t_matar, P["ChefeTempo"], t_morrer) + 2.5
        return False

    def rodar(self, horas_max=150, farm_fim=True):
        lim = horas_max * 3600
        while self.t < lim:
            ok = self.jogar_fase()
            f = self.F[self.fase]
            if ok:
                if self.fase < 29:
                    self.fase += 1
                elif not farm_fim:
                    break
            elif f["chefe"]:
                self.fase -= 1  # volta uma fase
            if self.fase == 29 and "3-10" in self.chefes:
                if not farm_fim:
                    break
                self.fase = 28  # fim do conteudo: farma a 3-9 e volta ao Madaro
        return self


def media(P, n=12, horas=HORAS):
    jogos = [Jogo(P, s).rodar(horas) for s in range(n)]
    def med(chave, d):
        vals = sorted(d(j) for j in jogos if d(j) is not None)
        if len(vals) < n / 2:
            return None
        return vals[len(vals) // 2]
    res = {}
    for ch in ["1-10", "2-10", "3-10"]:
        res["Chefe " + ch] = med(ch, lambda j, ch=ch: j.chefes.get(ch))
    for r in P["RAR"][1:-2]:
        res["1o " + r] = med(r, lambda j, r=r: j.marcos.get(r))
    return res, jogos


def fmt(seg):
    if seg is None:
        return f"nunca (>{HORAS:.0f}h)"
    h = seg / 3600
    return f"{h:.1f} h" if h >= 1 else f"{seg/60:.0f} min"


def detalhe(P, seed=1, horas=HORAS):
    j = Jogo(P, seed)
    marcos_fase = {}
    lim = horas * 3600
    while j.t < lim:
        idx = j.fase
        ok = j.jogar_fase()
        if ok:
            nome = f"{j.F[idx]['ato']}-{j.F[idx]['num']}"
            if nome not in marcos_fase:
                s = j.stats()
                marcos_fase[nome] = (j.t, j.nivel, s["dps"], s["vida"])
            if j.fase < 29:
                j.fase += 1
            elif "3-10" in j.chefes:
                j.fase = 28
        elif j.F[idx]["chefe"]:
            j.fase -= 1
    return j, marcos_fase


if __name__ == "__main__":
    qual = sys.argv[1] if len(sys.argv) > 1 else "ambos"
    n = int(sys.argv[2]) if len(sys.argv) > 2 else 12
    if len(sys.argv) > 3:
        HORAS = float(sys.argv[3])
    conjuntos = {"antes": ANTES, "depois": DEPOIS}
    if qual != "ambos":
        conjuntos = {qual: conjuntos[qual]}
    resultados = {k: media(P, n, HORAS)[0] for k, P in conjuntos.items()}
    print(f"{'Marco':16}" + "".join(f"{k:>16}" for k in resultados))
    marcos = []
    for r in resultados.values():
        marcos += [m for m in r if m not in marcos]
    for marco in marcos:
        print(f"{marco:16}" + "".join(f"{(fmt(r[marco]) if marco in r else '-'):>16}" for r in resultados.values()))
    for k, P in conjuntos.items():
        j, mf = detalhe(P, 1, HORAS)
        print(f"\n[{k}] partida 1 - fim da fase: tempo, nivel, DPS, vida")
        for nome, (t, nv, dps, vida) in mf.items():
            if nome.endswith(("-1", "-5", "-9", "-10")):
                f = j.F[[f"{x['ato']}-{x['num']}" for x in j.F].index(nome)]
                print(f"  {nome:5} {fmt(t):>9}  nv {nv:3}  dps {dps:8.0f}  vida {vida:7.0f}"
                      f"  (inimigo nv {f['nivel']} hp {vida_inimigo(P, f['nivel'], f['chefe'])})")
        print(f"  tentativas chefe: {j.tentativas}  sinteses: {j.forjas}  vendidos (cheio): {j.vendido_cheio}")
        print(f"  equipado: " + ", ".join(f"{s}:{P["RAR"][it[1]][:4]}{it[2]}" for s, it in sorted(j.equip.items())))
