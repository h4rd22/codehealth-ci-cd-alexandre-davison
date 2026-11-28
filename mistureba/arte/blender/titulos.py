# Coloca título e frase nas artes renderizadas no Blender (usa o Chrome sem janela).
# Uso: python titulos.py <pasta_dos_renders> <pasta_saida> [nomes...]
import base64, os, subprocess, sys, tempfile

CHROME = r"C:\Program Files\Google\Chrome\Application\chrome.exe"
ENTRADA, SAIDA = sys.argv[1], sys.argv[2]
SO = sys.argv[3:]
os.makedirs(SAIDA, exist_ok=True)
AQUI = os.path.dirname(os.path.abspath(__file__))
fonte = base64.b64encode(open(os.path.join(AQUI, "..", "fonts", "LuckiestGuy-Regular.ttf"), "rb").read()).decode()

LETRAS = [("M", "#ff5d8f", "#ff9a3b"), ("I", "#ff9a3b", "#ffd23a"), ("S", "#ffd23a", "#ffe75c"), ("T", "#c6f04a", "#62e08a"),
          ("U", "#62e08a", "#3fd6c5"), ("R", "#4fd0ff", "#4f9bff"), ("E", "#6f8bff", "#a77bff"), ("B", "#a77bff", "#e07bff"),
          ("A", "#ff7be0", "#ff5d8f")]


def titulo(tam):
    letras = "".join(f'<span class="l" style="--c1:{a};--c2:{b}">{l}</span>' for l, a, b in LETRAS)
    return f'<div class="tit" style="font-size:{tam}px"><div class="tras">MISTUREBA</div><div class="frente">{letras}</div></div>'


def faixa(txt, tam, cor="#fff", fundo="#ff3b6b"):
    return f'<div class="faixa" style="font-size:{tam}px;color:{cor};background:{fundo}">{txt}</div>'


ARTES = {
    "capa1": (1920, 1080, f'<div style="position:absolute;left:70px;top:50px;transform:rotate(-4deg)">{titulo(190)}<div style="margin:6px 0 0 40px">{faixa("PEGUE O OVO E FUJA!", 76)}</div></div>'),
    "capa2": (1920, 1080, f'<div style="position:absolute;left:0;right:0;top:36px;text-align:center">{faixa("FUNDA 2 E NASCE UMA RARA!", 88, "#fff", "#8a3bff")}</div><div style="position:absolute;left:0;right:0;bottom:36px;text-align:center;transform:rotate(-2deg)">{titulo(150)}</div>'),
    "capa3": (1920, 1080, f'<div style="position:absolute;left:0;right:0;top:36px;text-align:center">{titulo(170)}</div><div style="position:absolute;left:0;right:0;bottom:44px;text-align:center">{faixa("COLECIONE 40 MISTUREBAS!", 84, "#1c1230", "#ffd23a")}</div>'),
    "capa4": (1920, 1080, f'<div style="position:absolute;left:60px;top:46px;transform:rotate(-4deg)">{faixa("ROUBE...", 96, "#fff", "#ff3b4a")}</div><div style="position:absolute;right:60px;top:60px;transform:rotate(4deg)">{faixa("...OU PRENDA NA BOLHA!", 80, "#1c1230", "#7ae9ff")}</div><div style="position:absolute;left:0;right:0;bottom:30px;text-align:center">{titulo(140)}</div>'),
    "evento": (1920, 1080, f'<div style="position:absolute;left:0;right:0;top:30px;text-align:center;transform:rotate(-2deg)">{faixa("EVENTO: HORA DA MISTURA!", 96, "#fff", "#ff3bb0")}</div><div style="position:absolute;left:0;right:0;top:200px;text-align:center">{faixa("OVOS 3X • RAROS 3X • MUTAÇÕES 2X", 60, "#1c1230", "#ffe75c")}</div><div style="position:absolute;left:0;right:0;top:300px;text-align:center">{faixa("QUARTA 19H • SÁBADO 15H", 60, "#fff", "#8a3bff")}</div><div style="position:absolute;left:0;right:0;bottom:24px;text-align:center;transform:rotate(-2deg)">{titulo(120)}</div>'),
    "icone": (1024, 1024, f'<div style="position:absolute;left:0;right:0;bottom:26px;text-align:center;transform:rotate(-3deg)">{titulo(148)}</div>'),
}

FONTE = {"evento": "capa2"}

CSS = """
@font-face{font-family:LG;src:url(data:font/ttf;base64,%s)}
html,body{margin:0;width:%dpx;height:%dpx;overflow:hidden;font-family:LG}
.fundo{position:absolute;inset:0;background:url('%s') center/cover}
.vin{position:absolute;inset:0;background:radial-gradient(ellipse at center, rgba(0,0,0,0) 58%%, rgba(20,8,40,.35) 100%%)}
.tit{position:relative;display:inline-block;white-space:nowrap;line-height:1;filter:drop-shadow(0 .05em .06em rgba(0,0,0,.45))}
.tras,.frente{letter-spacing:2px}
.tras{position:absolute;left:0;top:0;color:#1c1230;-webkit-text-stroke:.2em #1c1230;text-shadow:0 .09em 0 #1c1230}
.frente{position:relative}
.l{display:inline-block;background:linear-gradient(180deg,var(--c1),var(--c2));-webkit-background-clip:text;background-clip:text;color:transparent}
.faixa{display:inline-block;padding:.14em .45em .02em;border-radius:.4em;border:.08em solid #1c1230;box-shadow:0 .1em 0 #1c1230, 0 .16em .3em rgba(0,0,0,.35);letter-spacing:2px;line-height:1.05}
"""

for nome, (w, h, corpo) in ARTES.items():
    if SO and nome not in SO:
        continue
    arq = os.path.join(ENTRADA, f"final_{FONTE.get(nome, nome)}.png")
    if not os.path.exists(arq):
        continue
    url = "file:///" + os.path.abspath(arq).replace("\\", "/")
    html = f"<html><head><meta charset='utf-8'><style>{CSS % (fonte, w, h, url)}</style></head><body><div class='fundo'></div><div class='vin'></div>{corpo}</body></html>"
    tmp = os.path.join(tempfile.gettempdir(), f"titulo_{nome}.html")
    open(tmp, "w", encoding="utf8").write(html)
    out = os.path.abspath(os.path.join(SAIDA, f"{nome}.png"))
    subprocess.run([CHROME, "--headless=new", "--disable-gpu", "--hide-scrollbars", "--allow-file-access-from-files",
                    "--force-device-scale-factor=1", f"--window-size={w},{h}", "--virtual-time-budget=3000",
                    f"--screenshot={out}", "file:///" + tmp.replace("\\", "/")], check=True, capture_output=True)
    print("ok", nome)
