# Modela as 13 Misturebas raras (Lendárias, Míticas e Secretas) para o jogo.
# Uso:
#   blender -b --python raras.py -- exportar <saida.glb>      -> arquivo para importar no Studio
#   blender -b --python raras.py -- previa <saida.png> [id]   -> foto de todas (ou de uma)
# Cada Mistureba vira um vazio com o nome do id. As peças são juntadas por cor e material
# e o nome de cada malha diz como pintar no Roblox: "<papel>__RRGGBB__<Material>".
# Frente = -Y no Blender. O código do jogo vira a malha para a frente certa sozinho.
import bpy, bmesh, math, sys, random
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["previa", "raras.png"]
MODO, SAIDA = argv[0], argv[1]
SO = argv[2] if len(argv) > 2 else None
random.seed(3)

bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene

# ---------------- registro das peças ----------------
PECAS = []  # (obj, cor_hex, material, papel)


def hexc(h):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (f(r), f(g), f(b), 1.0)


def _reg(ob, cor, matl, papel, sub):
    for f in ob.data.polygons:
        f.use_smooth = True
    if sub:
        m = ob.modifiers.new("sub", "SUBSURF")
        m.levels = sub
        m.render_levels = sub
    PECAS.append((ob, cor.lstrip("#").lower(), matl, papel))
    return ob


def esfera(pos, esc, cor, matl="SmoothPlastic", rot=(0, 0, 0), papel="Peca", sub=1, seg=20):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, radius=1, location=pos, rotation=rot)
    ob = bpy.context.object
    ob.scale = esc
    return _reg(ob, cor, matl, papel, sub)


def caixa(pos, esc, cor, matl="SmoothPlastic", rot=(0, 0, 0), bevel=0.2, papel="Peca"):
    bpy.ops.mesh.primitive_cube_add(size=2, location=pos, rotation=rot)
    ob = bpy.context.object
    ob.scale = esc
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = ob.modifiers.new("bev", "BEVEL")
    b.width = min(bevel, min(esc) * 0.95)
    b.segments = 3
    return _reg(ob, cor, matl, papel, 0)


def cilindro(pos, raio, alt, cor, matl="SmoothPlastic", rot=(0, 0, 0), verts=24, bevel=0.04, papel="Peca"):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=raio, depth=alt, location=pos, rotation=rot)
    ob = bpy.context.object
    if bevel:
        b = ob.modifiers.new("bev", "BEVEL")
        b.width = min(bevel, raio * 0.5, alt * 0.45)
        b.segments = 2
        b.limit_method = "ANGLE"
    return _reg(ob, cor, matl, papel, 0)


def cone(pos, r1, r2, alt, cor, matl="SmoothPlastic", rot=(0, 0, 0), verts=16, sub=1, papel="Peca"):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=alt, location=pos, rotation=rot)
    ob = bpy.context.object
    return _reg(ob, cor, matl, papel, sub)


def toro(pos, R, r, cor, matl="SmoothPlastic", rot=(0, 0, 0), esc=(1, 1, 1), papel="Peca"):
    bpy.ops.mesh.primitive_torus_add(major_radius=R, minor_radius=r, location=pos, rotation=rot, major_segments=32, minor_segments=10)
    ob = bpy.context.object
    ob.scale = esc
    return _reg(ob, cor, matl, papel, 0)


def raio_zigue(pos, alt, cor, rot=(0, 0, 0), esc=1.0):
    """Raio (trovão) achatado, Neon."""
    pts = [(-0.15, 0.5), (0.18, 0.5), (0.02, 0.1), (0.22, 0.1), (-0.2, -0.55), (-0.02, -0.08), (-0.2, -0.08)]
    me = bpy.data.meshes.new("raio")
    bm = bmesh.new()
    vs = [bm.verts.new((x * alt * esc, 0, y * alt * esc)) for x, y in pts]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.y += 0.08 * alt
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("raio", me)
    bpy.context.collection.objects.link(ob)
    ob.location = pos
    ob.rotation_euler = rot
    return _reg(ob, cor, "Neon", "Peca", 0)


ESCURO = "1c1230"


# ---------------- corpo padrão ----------------
def bicho(cor, barriga, iris, rx=1.0, ry=0.92, rz=0.9, humor="feliz", bracos=True, pes=True, cor_pe=None, barriga_on=True):
    zc = rz
    esfera((0, 0, zc), (rx, ry, rz), cor, papel="Corpo", seg=28)
    if barriga_on:
        esfera((0, -ry * 0.5, zc - 0.28 * rz), (0.58 * rx, 0.46 * ry, 0.52 * rz), barriga, papel="Barriga")
    cp = cor_pe or cor
    for lado in (-1, 1):
        if pes:
            esfera((0.45 * lado * rx, -0.22, 0.12), (0.3, 0.36, 0.17), cp)
        if bracos:
            esfera((0.97 * lado * rx, -0.12, zc - 0.12), (0.19, 0.21, 0.29), cor, rot=(0, 0.5 * lado, 0))
    rosto(rx, ry, rz, zc, iris, humor)
    return zc, zc + rz


def meia_lua(pos, larg, alt, prof, cor, papel="Boca", para_baixo=True, matl="SmoothPlastic"):
    """Boca em D (sorrisão): meio disco extrudado."""
    me = bpy.data.meshes.new("meialua")
    bm = bmesh.new()
    n = 14
    vs = [bm.verts.new((larg * math.cos(math.pi + k / n * math.pi if para_baixo else k / n * math.pi), 0, alt * math.sin(math.pi + k / n * math.pi if para_baixo else k / n * math.pi))) for k in range(n + 1)]
    f = bm.faces.new(vs)
    r = bmesh.ops.extrude_face_region(bm, geom=[f])
    for v in [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.y += prof
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("meialua", me)
    bpy.context.collection.objects.link(ob)
    ob.location = pos
    return _reg(ob, cor, matl, papel, 0)


def rosto(rx, ry, rz, zc, iris, humor="feliz"):
    """Olhões de boneco de vinil. humor: feliz, uau, bravo, sorrisao, pisca, lingua."""

    def sup(x, z):
        k = 1 - (x / rx) ** 2 - ((z - zc) / rz) ** 2
        return -ry * math.sqrt(max(k, 0.02))

    for lado in (-1, 1):
        x = 0.37 * rx * lado
        z = zc + 0.15 * rz
        y = sup(x, z)
        if humor == "pisca" and lado == 1:
            # olho fechado piscando: arquinho
            for k in range(7):
                t = (k / 6 - 0.5) * 2.2
                esfera((x + math.sin(t) * 0.2 * rx, y - 0.02, z + math.cos(t) * 0.12 * rx - 0.06 * rx), (0.045 * rx, 0.04, 0.045 * rx), ESCURO, papel="Olho", sub=0, seg=10)
        else:
            esfera((x, y + 0.03, z), (0.28 * rx, 0.12 * rx, 0.34 * rx), ESCURO, rot=(0, 0, -0.3 * lado), papel="Olho")
            esfera((x, y - 0.02, z - 0.12 * rx), (0.21 * rx, 0.07 * rx, 0.17 * rx), iris, papel="Iris")
            esfera((x - 0.08 * rx, y - 0.09, z + 0.13 * rx), (0.1 * rx, 0.04 * rx, 0.11 * rx), "ffffff", "Neon", papel="Brilho", sub=0, seg=12)
            esfera((x + 0.09 * rx, y - 0.09, z - 0.06 * rx), (0.045 * rx, 0.02 * rx, 0.045 * rx), "ffffff", "Neon", papel="Brilho", sub=0, seg=10)
        xb = 0.64 * rx * lado
        zb = zc - 0.12 * rz
        esfera((xb, sup(xb, zb) + 0.04, zb), (0.18 * rx, 0.05 * rx, 0.11 * rx), "ff7fae", papel="Bochecha")
        if humor == "bravo":
            caixa((x, y - 0.07, z + 0.4 * rx), (0.22 * rx, 0.035, 0.05 * rx), ESCURO, rot=(0, -0.45 * lado, 0), bevel=0.02)
    zb = zc - 0.28 * rz
    yb = sup(0, zb)
    if humor in ("sorrisao", "lingua", "pisca"):
        meia_lua((0, yb + 0.06, zb + 0.06 * rx), 0.26 * rx, 0.2 * rx, -0.1, "5a1230")
        esfera((0, yb - 0.02, zb - 0.07 * rx), (0.15 * rx, 0.06, 0.07 * rx), "ff6f95", papel="Lingua")
        caixa((0, yb - 0.04, zb + 0.03 * rx), (0.14 * rx, 0.025, 0.035 * rx), "ffffff", bevel=0.01)
        if humor == "lingua":
            esfera((0.06 * rx, yb - 0.1, zb - 0.2 * rx), (0.11 * rx, 0.06, 0.14 * rx), "ff6f95", papel="Lingua", rot=(0.4, 0, 0))
    else:
        a = 0.16 if humor == "uau" else 0.1
        esfera((0, yb + 0.02, zb), (0.22 * rx, 0.06 * rx, a * rx), "5a1230", papel="Boca")
        esfera((0, yb - 0.005, zb - a * 0.45 * rx), (0.13 * rx, 0.05 * rx, 0.055 * rx), "ff6f95", papel="Lingua")


def asa_morcego(lado, raiz, cor_osso, cor_membrana, tam=1.0):
    """Asa de dragão: 3 dedos (ossos) e membranas entre eles."""
    x0, y0, z0 = raiz
    pontas = []
    for k, ang in enumerate((25, 55, 85)):
        a = math.radians(ang)
        L = (1.5 - 0.25 * k) * tam
        px, pz = x0 + lado * math.sin(a) * L, z0 + math.cos(a) * L
        pontas.append((px, pz))
        meio = ((x0 + px) / 2, (z0 + pz) / 2)
        comp = math.hypot(px - x0, pz - z0)
        cilindro((meio[0], y0, meio[1]), 0.05 * tam, comp, cor_osso, rot=(0, lado * a, 0), verts=10, bevel=0)
        cone((px, y0, pz), 0.08 * tam, 0.0, 0.25 * tam, cor_osso, rot=(0, lado * a, 0), sub=0, verts=8)
    # membranas (malha fina)
    me = bpy.data.meshes.new("membrana")
    bm = bmesh.new()
    v0 = bm.verts.new((x0, y0 + 0.02, z0))
    vs = [bm.verts.new((px, y0 + 0.02, pz)) for px, pz in pontas]
    vb = bm.verts.new((x0 + lado * 0.55 * tam, y0 + 0.02, z0 - 0.35 * tam))
    vm = [bm.verts.new(((pontas[i][0] + pontas[i + 1][0]) / 2 - lado * 0.12 * tam, y0 + 0.02, (pontas[i][1] + pontas[i + 1][1]) / 2 - 0.12 * tam)) for i in range(2)]
    vmb = bm.verts.new(((pontas[0][0] + vb.co.x) / 2 - lado * 0.05, y0 + 0.02, (pontas[0][1] + vb.co.z) / 2))
    bm.faces.new([v0, vs[0], vm[0], vs[1]])
    bm.faces.new([v0, vs[1], vm[1], vs[2]])
    bm.faces.new([v0, vb, vmb, vs[0]])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    r = bmesh.ops.extrude_face_region(bm, geom=list(bm.faces))
    for v in [e for e in r["geom"] if isinstance(e, bmesh.types.BMVert)]:
        v.co.y += 0.05
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("membrana", me)
    bpy.context.collection.objects.link(ob)
    _reg(ob, cor_membrana, "SmoothPlastic", "Asa", 0)


def asa_penas(lado, raiz, cores, tam=1.0, n=5, matl="SmoothPlastic", abre=1.0):
    x0, y0, z0 = raiz
    for k in range(n):
        ang = math.radians(20 + k * 22 * abre)
        L = (1.4 - 0.12 * k) * tam
        cx, cz = x0 + lado * math.sin(ang) * L * 0.55, z0 + math.cos(ang) * L * 0.55
        esfera((cx, y0 + 0.02 * k, cz), (0.2 * tam, 0.06, L * 0.55), cores[k % len(cores)], matl, rot=(0, lado * ang, 0), papel="Asa")


def estrela4(pos, s, cor, rot=(0, 0, 0)):
    for r in ((0, 0, 0), (0, math.pi / 2, 0)):
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.22 * s, radius2=0, depth=2 * s, location=pos, rotation=r)
        ob = bpy.context.object
        ob.scale = (1, 0.35, 1)
        _reg(ob, cor, "Neon", "Estrela", 0)


def moeda_coroa(z, raio, cor_ouro, joias, y=0.05, pontas=5, alt=0.35):
    cilindro((0, y, z), raio, alt, cor_ouro, "SmoothPlastic", bevel=0.05, verts=28)
    for i in range(pontas):
        a = i / pontas * math.tau + math.pi / 2
        cone((raio * 0.92 * math.cos(a), y + raio * 0.92 * math.sin(a), z + alt * 0.5 + 0.18), 0.13, 0.03, 0.4, cor_ouro, sub=1, verts=10)
        esfera((raio * 0.92 * math.cos(a), y + raio * 0.92 * math.sin(a), z + alt * 0.5 + 0.42), (0.07, 0.07, 0.07), "fff3b0", "Neon", sub=0, seg=10)
    for i, cj in enumerate(joias):
        a = -math.pi / 2 + (i - (len(joias) - 1) / 2) * 0.8
        esfera((raio * math.cos(a) * 1.02, y + raio * math.sin(a) * 1.02, z), (0.1, 0.05, 0.11), cj, "Neon", sub=0, seg=12)


# ---------------- as 13 ----------------
def dragalaxia():
    zc, topo = bicho("5a32a0", "c8a5ff", "cd6eff", humor="uau")
    for lado in (-1, 1):
        asa_morcego(lado, (0.6 * lado, 0.45, zc + 0.35), "3d2378", "8a55ff", tam=1.15)
        cone((0.42 * lado, 0.05, topo - 0.08), 0.15, 0.0, 0.6, "ffd36b", rot=(0, 0.4 * lado, 0), sub=1)
    # crista de estrelas
    for i in range(5):
        estrela4((0, 0.15 + i * 0.2, topo + 0.05 - i * 0.12), 0.22 - i * 0.02, "fff3a0")
    # cauda com estrela na ponta
    for i in range(4):
        t = i / 3
        esfera((0.2 * math.sin(t * 2), 0.8 + t * 0.7, zc - 0.5 + t * 0.6), (0.28 - 0.06 * i, 0.3 - 0.06 * i, 0.28 - 0.06 * i), "5a32a0")
    estrela4((0.35, 1.6, zc + 0.2), 0.35, "ffd36b")
    # pintinhas de galáxia
    for i in range(14):
        a, b = random.uniform(-2.4, 2.4), random.uniform(0.25, 1.65)
        esfera((0.98 * math.sin(a), 0.9 * math.cos(a) * 0.95 + 0.04, b), (0.04, 0.04, 0.04), random.choice(["ffffff", "bfe9ff", "fff3a0"]), "Neon", sub=0, seg=8)


def fenixicara():
    # xícara embaixo, fênix saindo dela
    cilindro((0, 0, 0.55), 1.05, 1.1, "fffaf2", bevel=0.12, verts=36)
    toro((0, 0, 1.08), 1.0, 0.09, "fffaf2")
    toro((1.15, 0, 0.6), 0.32, 0.09, "fffaf2", rot=(math.pi / 2, 0, 0))
    toro((0, 0, 0.65), 1.06, 0.06, "ff7a3b")
    cilindro((0, 0, 1.05), 0.98, 0.06, "6b3a1f", bevel=0)
    zc, topo = 1.75, 2.55
    esfera((0, 0, zc), (0.85, 0.78, 0.8), "ff7d37", papel="Corpo", seg=28)
    esfera((0, -0.4, zc - 0.25), (0.5, 0.38, 0.42), "ffe196", papel="Barriga")
    rosto(0.85, 0.78, 0.8, zc, "ffc83c", "sorrisao")
    cone((0, -0.82, zc - 0.05), 0.12, 0.0, 0.3, "ffb23f", rot=(math.radians(90), 0, 0), sub=1)
    # crista de fogo
    for i, (dx, h, c) in enumerate([(0, 0.9, "ffd23a"), (-0.25, 0.65, "ff8a2a"), (0.25, 0.65, "ff8a2a"), (-0.45, 0.45, "ff4a2a"), (0.45, 0.45, "ff4a2a")]):
        cone((dx, 0.05, topo + h * 0.4), 0.16, 0.0, h, c, "Neon", rot=(0, dx * 0.6, 0), sub=1)
    for lado in (-1, 1):
        asa_penas(lado, (0.6 * lado, 0.2, zc + 0.1), ["ff4a2a", "ff8a2a", "ffd23a"], tam=1.15, n=5, matl="Neon")
    # vapor de chocolate
    for i, (dx, dz, s) in enumerate([(-1.25, 1.4, 0.15), (-1.35, 1.7, 0.2)]):
        esfera((dx, 0, dz), (s, s, s), "ffffff", "SmoothPlastic")


def nuvemcornio():
    zc = 0.95
    esfera((0, 0, zc), (1.0, 0.92, 0.85), "fcfaff", papel="Corpo", seg=28)
    for (dx, dy, dz, s) in [(-0.8, 0.2, 0.55, 0.5), (0.8, 0.2, 0.55, 0.5), (-0.6, 0.5, 1.3, 0.45), (0.6, 0.5, 1.3, 0.45), (0, 0.75, 1.45, 0.5), (-0.95, 0.4, 1.0, 0.42), (0.95, 0.4, 1.0, 0.42), (0, 0.8, 0.6, 0.6)]:
        esfera((dx, dy, dz), (s, s, s), "fcfaff")
    esfera((0, -0.48, zc - 0.25), (0.55, 0.42, 0.45), "ffe1f0", papel="Barriga")
    rosto(1.0, 0.92, 0.85, zc, "ff78d2", "pisca")
    # chifre espiral dourado brilhando
    cone((0, -0.55, zc + 1.25), 0.2, 0.0, 1.0, "fff0a0", "Neon", rot=(-0.45, 0, 0), sub=1, verts=12)
    for i in range(4):
        toro((0, -0.45 - i * 0.09, zc + 0.92 + i * 0.2), 0.17 - i * 0.035, 0.03, "ffc83c", rot=(-0.45, 0, 0))
    # crina arco-íris
    for i, c in enumerate(["ff5d8f", "ffb03b", "ffe75c", "62e08a", "4fb8ff", "a77bff"]):
        esfera((0, 0.0 + i * 0.2, zc + 1.0 - i * 0.12), (0.24, 0.2, 0.22), c, "Neon")
    for lado in (-1, 1):
        cone((0.45 * lado, 0.1, zc + 0.8), 0.14, 0.0, 0.35, "fcfaff", rot=(0, 0.4 * lado, 0), sub=1)
    # gotinhas de purpurina
    for i in range(6):
        esfera((random.uniform(-1.3, 1.3), random.uniform(-0.6, 0.6), random.uniform(0.2, 0.7)), (0.06, 0.06, 0.08), random.choice(["ff78d2", "7ae9ff", "fff3a0"]), "Neon", sub=0, seg=8)


def pinguivulcao():
    zc, topo = bicho("41373c", "ffeede", "ff7828", rz=1.0, cor_pe="ff9a2a", humor="bravo")
    cone((0, -0.95, zc), 0.2, 0.0, 0.35, "ffa23a", rot=(math.radians(90), 0, 0), sub=1)
    for lado in (-1, 1):
        esfera((1.02 * lado, 0.05, zc - 0.05), (0.15, 0.35, 0.6), "41373c", rot=(0, 0.3 * lado, 0))
    # vulcão na cabeça
    cone((0, 0.05, topo + 0.25), 0.75, 0.35, 0.75, "5b4a52", sub=1, verts=14)
    cilindro((0, 0.05, topo + 0.63), 0.33, 0.06, "ff7a1a", "Neon", bevel=0)
    for i in range(5):
        a = i / 5 * math.tau + 0.3
        esfera((0.5 * math.cos(a), 0.05 + 0.5 * math.sin(a), topo + 0.25), (0.08, 0.08, 0.28), "ff5a10", "Neon", sub=1)
    esfera((0, 0.05, topo + 0.85), (0.25, 0.25, 0.2), "ffb43a", "Neon")
    # rachaduras de lava no corpo
    for i in range(5):
        a = random.uniform(-2.2, 2.2)
        z = random.uniform(0.6, 1.7)
        caixa((math.sin(a) * 0.98, math.cos(a) * 0.9, z), (0.03, 0.03, 0.15), "ff6a10", "Neon", rot=(0, random.uniform(-0.6, 0.6), a), bevel=0.01)


def capa_costas(z_topo, z_baixo, r_topo, r_baixo, cor, y0=0.05, ang=(-15, 195), ondas=7):
    """Capa aberta só nas costas: meia saia que alarga até o chão, com ondinhas na barra."""
    me = bpy.data.meshes.new("capa")
    bm = bmesh.new()
    nA, nZ = 36, 14
    grade = []
    for j in range(nZ + 1):
        h = j / nZ
        z = z_topo + (z_baixo - z_topo) * h
        linha = []
        for i in range(nA + 1):
            a = math.radians(ang[0] + (ang[1] - ang[0]) * i / nA)
            r = r_topo + (r_baixo - r_topo) * (h ** 0.8) + 0.06 * h * math.sin(ondas * a)
            linha.append(bm.verts.new((r * math.cos(a), y0 + r * math.sin(a), z)))
        grade.append(linha)
    for j in range(nZ):
        for i in range(nA):
            bm.faces.new((grade[j][i], grade[j][i + 1], grade[j + 1][i + 1], grade[j + 1][i]))
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(me)
    bm.free()
    ob = bpy.data.objects.new("capa", me)
    bpy.context.collection.objects.link(ob)
    so = ob.modifiers.new("sol", "SOLIDIFY")
    so.thickness = 0.06
    return _reg(ob, cor, "SmoothPlastic", "Capa", 1)


def reimistureba():
    """Rei Mistureba caprichado: coroa de verdade, capa com gola de arminho, bigode real, medalha e cetro na mão."""
    rx, ry, rz = 1.05, 0.95, 0.98
    zc, topo = bicho("7348d2", "ffe8b4", "ffc33c", rx=rx, ry=ry, rz=rz, humor="sorrisao")
    ouro, ouro_esc, veludo = "ffc328", "e59a12", "d6235a"

    def sup(x, z, folga=0.0):
        k = 1 - (x / rx) ** 2 - ((z - zc) / rz) ** 2
        return -ry * math.sqrt(max(k, 0.02)) - folga

    # --- coroa: aro com frisos, 5 pontas largas, bolinhas, veludo e joias ---
    z0 = topo - 0.16
    esfera((0, 0.02, z0 + 0.3), (0.5, 0.5, 0.28), veludo, papel="Coroa")
    cilindro((0, 0.02, z0 + 0.15), 0.6, 0.32, ouro, bevel=0.05, verts=40)
    toro((0, 0.02, z0 - 0.01), 0.61, 0.055, ouro_esc)
    toro((0, 0.02, z0 + 0.31), 0.61, 0.045, ouro_esc)
    for i in range(5):
        a = -math.pi / 2 + i / 5 * math.tau
        x, y = 0.56 * math.cos(a), 0.02 + 0.56 * math.sin(a)
        cone((x, y, z0 + 0.55), 0.2, 0.03, 0.5, ouro, rot=(-0.18 * math.sin(a), 0.18 * math.cos(a), 0), verts=12)
        esfera((1.06 * x, 0.02 + 1.06 * (y - 0.02), z0 + 0.84), (0.085, 0.085, 0.085), "fff3b0", "Neon", sub=0, seg=12)
    for i, cj in enumerate(["46d9ff", "ff2d6a", "62e08a", "ff2d6a", "46d9ff"]):
        a = -math.pi / 2 + (i - 2) * 0.62
        esc = 0.15 if i == 2 else 0.09
        esfera((0.62 * math.cos(a), 0.02 + 0.62 * math.sin(a), z0 + 0.15), (esc, 0.06, esc * 1.15), cj, "Neon", rot=(0, 0, a + math.pi / 2), sub=0, seg=14)
    esfera((0, 0.02, z0 + 0.6), (0.1, 0.1, 0.1), ouro)
    cruz_z = z0 + 0.72
    caixa((0, 0.02, cruz_z), (0.035, 0.035, 0.12), ouro, bevel=0.02)
    caixa((0, 0.02, cruz_z + 0.03), (0.09, 0.035, 0.035), ouro, bevel=0.02)

    # --- capa vermelha caindo até o chão, com forro dourado ---
    capa_costas(zc + 0.42, 0.04, 0.97, 1.32, veludo)
    capa_costas(0.1, 0.03, 1.33, 1.36, ouro)
    # gola de arminho (branca com pintinhas pretas) só nas costas e nos ombros
    for i in range(22):
        t = i / 21
        a = math.radians(-15 + 210 * t)
        x, y = 0.98 * math.cos(a), 0.08 + 0.86 * math.sin(a)
        esfera((x, y, zc + 0.42 - 0.06 * math.sin(t * math.pi)), (0.25, 0.22, 0.2), "ffffff", papel="Gola", sub=1, seg=14)
        if i % 4 == 2:
            esfera((x * 1.2, 0.08 + (y - 0.08) * 1.2, zc + 0.45), (0.04, 0.03, 0.07), ESCURO, sub=0, seg=8)

    # --- cetro na mão direita: bastão com anéis, estrela e joia brilhante ---
    hx, hy, hz = 1.1, -0.28, zc - 0.05
    esfera((hx, hy, hz), (0.2, 0.2, 0.2), "7348d2")
    cilindro((hx, hy, 1.05), 0.055, 1.9, ouro, verts=14, bevel=0.01)
    for zz in (0.35, hz - 0.28, hz + 0.28, 1.75):
        toro((hx, hy, zz), 0.075, 0.03, ouro_esc)
    esfera((hx, hy, 2.1), (0.24, 0.24, 0.24), "46d9ff", "Neon")
    toro((hx, hy, 2.1), 0.27, 0.045, ouro, rot=(math.pi / 2, 0, 0))
    toro((hx, hy, 2.1), 0.27, 0.045, ouro, rot=(math.pi / 2, 0, math.pi / 2))
    estrela4((hx, hy, 2.48), 0.22, "fff3a0")



def bugigangacosmica():
    zc, topo = bicho("323c82", "8ce1ff", "6ef0ff", humor="lingua")
    # antena
    cilindro((0, 0, topo + 0.25), 0.04, 0.55, "c0c8e0", verts=10, bevel=0)
    esfera((0, 0, topo + 0.6), (0.14, 0.14, 0.14), "ff5d8f", "Neon")
    # parafusos e engrenagem
    for lado in (-1, 1):
        cilindro((1.0 * lado, 0.1, zc + 0.35), 0.13, 0.12, "c0c8e0", rot=(0, math.pi / 2, 0), verts=6, bevel=0.02)
    toro((0, 0.85, zc + 0.2), 0.35, 0.08, "c0c8e0", rot=(math.pi / 2, 0, 0))
    for i in range(8):
        a = i / 8 * math.tau
        caixa((0.43 * math.cos(a), 0.85, zc + 0.2 + 0.43 * math.sin(a)), (0.07, 0.06, 0.07), "c0c8e0", bevel=0.02)
    # planetinhas em órbita
    toro((0, 0, zc + 0.1), 1.55, 0.025, "a0e6ff", "Neon", rot=(0.35, 0.2, 0))
    for (a, s, c) in [(0.4, 0.22, "ffb03b"), (2.4, 0.17, "ff5d8f"), (4.2, 0.26, "62e08a")]:
        esfera((1.55 * math.cos(a), 1.55 * math.sin(a) * 0.95, zc + 0.1 + 0.5 * math.sin(a) * 0.35), (s, s, s), c, "SmoothPlastic")
    esfera((-1.35, -0.4, zc + 0.9), (0.24, 0.24, 0.24), "ffd36b")
    toro((-1.35, -0.4, zc + 0.9), 0.38, 0.04, "fff3a0", "Neon", rot=(0.5, 0.3, 0))
    for i in range(10):
        a, b = random.uniform(-2.4, 2.4), random.uniform(0.3, 1.6)
        esfera((0.99 * math.sin(a), 0.92 * math.cos(a) * 0.95 + 0.04, b), (0.035, 0.035, 0.035), "ffffff", "Neon", sub=0, seg=8)


def misturebasuprema():
    zc, topo = bicho("faf6ff", "ffdef5", "ff6ec8", rx=1.05, humor="uau")
    for lado in (-1, 1):
        asa_penas(lado, (0.55 * lado, 0.4, zc + 0.3), ["ffffff", "ffd6f5", "c9b8ff", "a0e6ff"], tam=1.5, n=6, abre=1.1)
    toro((0, 0.15, topo + 0.55), 0.55, 0.06, "fff3a0", "Neon", esc=(1, 1, 1))
    moeda_coroa(topo + 0.05, 0.38, "ffc328", ["ff2d6a"], pontas=3, alt=0.22)
    # joias em volta (arco-íris)
    for i, c in enumerate(["ff5d8f", "ffb03b", "ffe75c", "62e08a", "4fb8ff", "a77bff"]):
        a = i / 6 * math.tau
        p = (1.5 * math.cos(a), 1.5 * math.sin(a) * 0.9, zc + 0.3 + 0.35 * math.sin(a * 2))
        esfera(p, (0.14, 0.14, 0.22), c, "Neon", sub=0, seg=6)
    for i in range(5):
        estrela4((random.uniform(-1.4, 1.4), random.uniform(-0.6, 0.2), random.uniform(2.0, 2.8)), 0.18, "fff3a0")


def microleao():
    zc, topo = bicho("ffcd5f", "fff5de", "ffa028", humor="sorrisao")
    # juba
    for i in range(14):
        a = i / 14 * math.tau
        esfera((1.0 * math.cos(a), 0.2 + 0.25 * abs(math.sin(a)) * 0, zc + 0.1 + 0.95 * math.sin(a)), (0.34, 0.3, 0.34), "ff8a2a" if i % 2 else "ff6a1a")
    for lado in (-1, 1):
        esfera((0.55 * lado, 0.0, topo - 0.05), (0.2, 0.12, 0.2), "ffcd5f")
    # micro-ondas na barriga: janela brilhando e botões
    caixa((0, -0.72, zc - 0.58), (0.36, 0.06, 0.22), "2b2d42", bevel=0.05)
    caixa((0, -0.76, zc - 0.58), (0.28, 0.03, 0.15), "fff0a0", "Neon", bevel=0.03)
    for k in range(3):
        cilindro((0.45, -0.72, zc - 0.45 - k * 0.12), 0.05, 0.05, "ff5d5d", rot=(math.pi / 2, 0, 0), verts=10, bevel=0)
    # cauda com tufo
    cilindro((0.2, 1.0, zc - 0.3), 0.06, 0.7, "ffcd5f", rot=(-1.0, 0.3, 0), verts=10, bevel=0)
    esfera((0.35, 1.3, zc + 0.05), (0.18, 0.18, 0.2), "ff6a1a")
    # raios de sol atrás
    for i in range(12):
        a = i / 12 * math.tau
        cone((1.5 * math.cos(a), 0.6, zc + 0.1 + 1.5 * math.sin(a)), 0.12, 0.0, 0.4, "ffd23a", "Neon", rot=(0, -a + math.pi / 2, 0), sub=0, verts=6)


def baleiastelo():
    zc = 0.85
    esfera((0, 0.2, zc), (1.05, 1.35, 0.85), "5591eb", papel="Corpo", seg=28)
    esfera((0, -0.35, zc - 0.3), (0.75, 0.8, 0.45), "e6f5ff", papel="Barriga")
    rosto(1.05, 1.15, 0.85, zc, "5ac8ff", "feliz")
    # cauda
    for lado in (-1, 1):
        esfera((0.45 * lado, 1.75, zc + 0.35), (0.5, 0.15, 0.22), "5591eb", rot=(0, 0.5 * lado, 0))
    for lado in (-1, 1):
        esfera((1.05 * lado, 0.0, zc - 0.35), (0.35, 0.2, 0.12), "5591eb", rot=(0, 0.4 * lado, 0))
    # castelo de areia nas costas
    areia = "f2d38a"
    caixa((0, 0.45, zc + 0.95), (0.55, 0.5, 0.3), areia, bevel=0.08)
    for (dx, dy) in [(-0.45, 0.05), (0.45, 0.05), (-0.45, 0.85), (0.45, 0.85)]:
        cilindro((dx, dy, zc + 1.25), 0.17, 0.7, areia, verts=12)
        cone((dx, dy, zc + 1.7), 0.21, 0.0, 0.3, "e8a14f", sub=0, verts=12)
    cilindro((0, 0.45, zc + 1.45), 0.25, 0.7, areia, verts=14)
    cone((0, 0.45, zc + 1.95), 0.3, 0.0, 0.4, "e8a14f", sub=0, verts=14)
    cilindro((0, 0.45, zc + 2.3), 0.02, 0.35, "ffffff", verts=6, bevel=0)
    caixa((0.12, 0.45, zc + 2.4), (0.12, 0.01, 0.07), "ff3b6b", bevel=0.005)
    caixa((0, 0.0, zc + 1.0), (0.12, 0.03, 0.18), "8a5a2b", bevel=0.03)
    # esguicho
    for i, (dz, s) in enumerate([(0.25, 0.1), (0.5, 0.14), (0.75, 0.18)]):
        esfera((-0.55 + i * 0.05, -0.2, zc + 0.85 + dz), (s, s, s), "7ae9ff", "Neon")


def girafatrem():
    # corpo de trem (vagão) com rodas, pescoço de girafa
    caixa((0, 0.2, 0.75), (0.95, 1.2, 0.6), "ffcd5a", bevel=0.25)
    for (dx, dy) in [(-0.95, -0.5), (0.95, -0.5), (-0.95, 0.9), (0.95, 0.9)]:
        cilindro((dx, dy, 0.38), 0.36, 0.16, "e8333f", rot=(0, math.pi / 2, 0), verts=24)
        cilindro((dx * 1.05, dy, 0.38), 0.12, 0.1, "ffd23a", rot=(0, math.pi / 2, 0), verts=12, bevel=0.01)
    caixa((0, 0.2, 1.37), (0.98, 1.22, 0.06), "e8333f", bevel=0.03)
    # chaminé com fumaça
    cilindro((0, 1.1, 1.75), 0.18, 0.7, "2b2d42", verts=14)
    for i, (dz, s) in enumerate([(2.25, 0.2), (2.6, 0.26), (2.95, 0.32)]):
        esfera((0.1 * i, 1.15 + 0.1 * i, dz), (s, s, s), "eef2f8")
    # manchas de girafa
    for i in range(7):
        a = random.uniform(-1, 1)
        esfera((0.96 * (1 if i % 2 else -1), random.uniform(-0.5, 1.0), random.uniform(0.5, 1.1)), (0.04, 0.2, 0.15), "c97b2c", sub=0, seg=10)
    # pescoço e cabeça
    cilindro((0, -0.55, 1.75), 0.32, 1.3, "ffcd5a", rot=(0.25, 0, 0), verts=20, bevel=0.1)
    for i in range(4):
        esfera((0.3 * (1 if i % 2 else -1), -0.5 - i * 0.05, 1.3 + i * 0.3), (0.04, 0.12, 0.1), "c97b2c", sub=0, seg=10)
    zc = 2.75
    esfera((0, -0.75, zc), (0.75, 0.7, 0.62), "ffcd5a", papel="Corpo", seg=28)
    esfera((0, -1.25, zc - 0.25), (0.42, 0.3, 0.3), "fff5de", papel="Barriga")
    import types
    # rosto deslocado para a cabeça
    _rosto_em((0, -0.75, 0), 0.75, 0.7, 0.62, zc, "ffaa32", "lingua")
    for lado in (-1, 1):
        cilindro((0.25 * lado, -0.7, zc + 0.75), 0.05, 0.35, "c97b2c", verts=8, bevel=0)
        esfera((0.25 * lado, -0.7, zc + 0.95), (0.1, 0.1, 0.1), "8a4b25")
        esfera((0.72 * lado, -0.65, zc + 0.3), (0.22, 0.08, 0.12), "ffcd5a", rot=(0, 0.4 * lado, 0))


def _rosto_em(desl, rx, ry, rz, zc, iris, humor="feliz"):
    """Rosto numa cabeça que não está na origem."""
    ini = len(PECAS)
    rosto(rx, ry, rz, zc, iris, humor)
    for ob, *_ in PECAS[ini:]:
        ob.location.x += desl[0]
        ob.location.y += desl[1]


def castelobo():
    zc, topo = bicho("96a0be", "ebf0fa", "78beff", humor="bravo")
    # orelhas de lobo
    for lado in (-1, 1):
        cone((0.5 * lado, 0.05, topo - 0.05), 0.25, 0.0, 0.55, "96a0be", rot=(0, 0.35 * lado, 0), sub=1, verts=4)
        cone((0.5 * lado, -0.02, topo - 0.05), 0.13, 0.0, 0.35, "ffb6c8", rot=(0, 0.35 * lado, 0), sub=1, verts=4)
    # focinho
    esfera((0, -0.95, 0.7), (0.32, 0.25, 0.2), "ebf0fa")
    esfera((0, -1.18, 0.78), (0.1, 0.07, 0.07), ESCURO, sub=0, seg=10)
    # ameias de castelo em volta da cabeça
    for i in range(8):
        a = i / 8 * math.tau
        caixa((0.75 * math.cos(a), 0.05 + 0.72 * math.sin(a), topo - 0.18), (0.14, 0.14, 0.14), "c8cee0", bevel=0.03)
    # escudo e espada
    esfera((-1.15, -0.25, zc - 0.05), (0.08, 0.45, 0.55), "3a5bd9", rot=(0, 0, 0.35))
    esfera((-1.2, -0.3, zc - 0.05), (0.04, 0.2, 0.25), "ffd23a", rot=(0, 0, 0.35))
    caixa((1.2, -0.25, zc + 0.35), (0.06, 0.03, 0.6), "dfe6f5", rot=(0, 0.25, 0), bevel=0.02)
    caixa((1.12, -0.25, zc - 0.25), (0.22, 0.05, 0.05), "ffd23a", rot=(0, 0.25, 0), bevel=0.02)
    # cauda
    esfera((0, 0.95, zc - 0.4), (0.25, 0.45, 0.25), "96a0be", rot=(-0.6, 0, 0))


def trovanguru():
    zc, topo = bicho("5069dc", "dcebff", "ffe646", rz=1.0, humor="sorrisao")
    for lado in (-1, 1):
        esfera((0.38 * lado, 0.05, topo + 0.35), (0.16, 0.08, 0.5), "5069dc", rot=(0, 0.25 * lado, 0))
        esfera((0.38 * lado, -0.02, topo + 0.35), (0.09, 0.04, 0.35), "ffd6e0", rot=(0, 0.25 * lado, 0))
        esfera((0.55 * lado, -0.1, 0.12), (0.25, 0.55, 0.15), "5069dc")
    # bolsinha
    esfera((0, -0.82, zc - 0.45), (0.45, 0.12, 0.3), "c8dcff")
    # rabo grosso
    cone((0, 1.0, 0.5), 0.35, 0.1, 1.2, "5069dc", rot=(-1.25, 0, 0), sub=1)
    # raios
    for (pos, r) in [((-1.3, -0.1, 1.9), (0, 0, 0.3)), ((1.35, -0.1, 1.6), (0, 0, -0.3)), ((0, -0.2, topo + 1.0), (0, 0, 0.1))]:
        raio_zigue(pos, 0.9, "ffe646", rot=r)
    # nuvenzinha de tempestade
    for dx in (-0.25, 0.05, 0.3):
        esfera((1.35 + dx, 0.2, 2.45), (0.25, 0.22, 0.2), "8c96b4")


def aquariorca():
    zc = 0.85
    esfera((0, 0.15, zc), (1.0, 1.25, 0.85), "2d3246", papel="Corpo", seg=28)
    esfera((0, -0.45, zc - 0.3), (0.7, 0.6, 0.45), "f5f8ff", papel="Barriga")
    for lado in (-1, 1):
        esfera((0.45 * lado, -0.75, zc + 0.35), (0.2, 0.08, 0.13), "f5f8ff", rot=(0, 0, 0.3 * lado))
        esfera((1.0 * lado, 0.0, zc - 0.35), (0.4, 0.22, 0.12), "2d3246", rot=(0, 0.4 * lado, 0))
        esfera((0.45 * lado, 1.6, zc + 0.35), (0.5, 0.15, 0.2), "2d3246", rot=(0, 0.5 * lado, 0))
    rosto(1.0, 1.05, 0.85, zc, "5adcff", "pisca")
    # aquário de vidro nas costas com água, peixinhos e plantinha
    esfera((0, 0.35, zc + 0.95), (0.7, 0.7, 0.55), "bff0ff", "Glass", papel="Vidro")
    esfera((0, 0.35, zc + 0.8), (0.6, 0.6, 0.3), "3cb4ff", "Glass")
    for (dx, dy, dz, c) in [(-0.25, 0.2, 0.95, "ff8a2a"), (0.25, 0.5, 1.1, "ffe646"), (0.0, 0.6, 0.8, "ff5d8f")]:
        esfera((dx, dy, zc + dz), (0.12, 0.07, 0.08), c, "Neon", sub=0, seg=10)
        cone((dx + 0.15, dy, zc + dz), 0.07, 0.0, 0.12, c, "Neon", rot=(0, math.pi / 2, 0), sub=0, verts=6)
    for i in range(3):
        cone((0.3 - i * 0.25, 0.6, zc + 0.6), 0.05, 0.0, 0.35, "3ccc6a", sub=0, verts=6)
    # barbatana dorsal saindo do aquário
    bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.45, radius2=0.0, depth=1.0, location=(0, 0.95, zc + 1.15), rotation=(-0.4, 0, 0))
    ob = bpy.context.object
    ob.scale = (0.25, 1, 1)
    _reg(ob, "2d3246", "SmoothPlastic", "Peca", 1)


# ---------------- novas (2026-11-30) ----------------
def barra(p0, p1, raio, cor, matl="SmoothPlastic", verts=10, papel="Peca"):
    """Cilindro ligando dois pontos."""
    a, b = Vector(p0), Vector(p1)
    d = b - a
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=raio, depth=d.length, location=(a + b) / 2)
    ob = bpy.context.object
    ob.rotation_euler = d.to_track_quat("Z", "Y").to_euler()
    return _reg(ob, cor, matl, papel, 0)


def gatocoptero():
    """Gato-helicóptero: hélice no lugar das orelhas do meio, óculos de aviador, esquis e rabo com hélice."""
    rx, ry, rz = 1.0, 0.92, 0.88
    laranja, creme, metal, amarelo = "ff9a3c", "fff1dc", "5c6b8a", "ffd23a"
    zc = 1.12
    esfera((0, 0, zc), (rx, ry, rz), laranja, papel="Corpo", seg=28)
    esfera((0, -ry * 0.5, zc - 0.3), (0.58, 0.45, 0.48), creme, papel="Barriga")
    # listras de gato malhado nas costas e na testa
    for i in range(3):
        a = math.radians(70 + i * 20)
        esfera((0, ry * math.cos(a) * 0.98, zc + rz * math.sin(a) * 0.98), (0.55 - 0.08 * i, 0.07, 0.09), "d9661e", rot=(a - math.pi / 2, 0, 0), sub=1)
    for lado in (-1, 1):
        esfera((0.96 * lado, 0.0, zc + 0.05), (0.07, 0.42, 0.08), "d9661e", sub=1)
    # orelhas de gato
    for lado in (-1, 1):
        cone((0.55 * lado, 0.05, zc + rz - 0.05), 0.3, 0.02, 0.6, laranja, rot=(0, 0.35 * lado, 0), verts=4, sub=1)
        cone((0.55 * lado, -0.04, zc + rz - 0.07), 0.16, 0.0, 0.36, "ffb6c8", rot=(0, 0.35 * lado, 0), verts=4, sub=1)
    rosto(rx, ry, rz, zc, "62e08a", "sorrisao")
    # bigodes
    for lado in (-1, 1):
        for k in (-1, 0, 1):
            x0 = 0.42 * lado
            barra((x0, -0.82, zc - 0.25), (x0 + 0.75 * lado, -0.8, zc - 0.25 + 0.12 * k), 0.018, "ffffff", verts=6)
    # nariz
    esfera((0, -0.93, zc - 0.13), (0.09, 0.05, 0.065), "ff6f95", sub=0, seg=12)
    # óculos de aviador na testa
    zg = zc + 0.62
    for lado in (-1, 1):
        x = 0.3 * lado
        k = 1 - (x / rx) ** 2 - ((zg - zc) / rz) ** 2
        y = -ry * math.sqrt(max(k, 0.02)) - 0.06
        toro((x, y, zg), 0.2, 0.06, "8b5a2b", rot=(math.pi / 2 - 0.5, 0, 0))
        esfera((x, y + 0.02, zg), (0.18, 0.06, 0.18), "8fe8ff", "Glass", rot=(-0.5, 0, 0), sub=0, seg=16)
    caixa((0, -0.86, zg + 0.02), (0.1, 0.04, 0.05), "8b5a2b", rot=(-0.5, 0, 0), bevel=0.02)
    for lado in (-1, 1):
        esfera((0.62 * lado, -0.62, zg - 0.05), (0.2, 0.2, 0.06), "8b5a2b", rot=(-0.55, 0, 0.9 * lado), sub=1)
    # mastro e hélice grande
    cilindro((0, 0.05, zc + rz + 0.22), 0.09, 0.5, metal, bevel=0.02, verts=16)
    esfera((0, 0.05, zc + rz + 0.5), (0.2, 0.2, 0.13), amarelo)
    for i in range(3):
        a = i / 3 * math.tau + 0.3
        cx, cy = 0.95 * math.cos(a), 0.05 + 0.95 * math.sin(a)
        caixa((cx, cy, zc + rz + 0.52), (0.9, 0.13, 0.03), amarelo, rot=(0.12, 0, a), bevel=0.03)
        esfera((1.78 * math.cos(a), 0.05 + 1.78 * math.sin(a), zc + rz + 0.52), (0.1, 0.13, 0.04), "ff3d5e", rot=(0, 0, a), sub=0, seg=10)
    # rabo de gato subindo, com hélice pequena na ponta
    pts = [(0, 0.85, zc - 0.5), (0.25, 1.25, zc - 0.25), (0.35, 1.45, zc + 0.25), (0.3, 1.45, zc + 0.75)]
    for i, p in enumerate(pts):
        esfera(p, (0.2 - 0.02 * i, 0.2 - 0.02 * i, 0.24), laranja if i % 2 == 0 else "d9661e")
    tx, ty, tz = 0.3, 1.45, zc + 1.0
    esfera((tx, ty, tz), (0.08, 0.08, 0.08), metal, sub=0, seg=10)
    for a in (0, math.pi):
        caixa((tx + 0.25 * math.cos(a), ty, tz + 0.25 * math.sin(a)), (0.25, 0.03, 0.06), amarelo, rot=(0, -a, 0), bevel=0.02)
    # esquis de pouso
    for lado in (-1, 1):
        barra((0.62 * lado, -0.95, 0.12), (0.62 * lado, 0.95, 0.12), 0.07, metal, verts=12)
        esfera((0.62 * lado, -0.98, 0.18), (0.075, 0.12, 0.1), metal, rot=(-0.5, 0, 0), sub=0, seg=12)
        for yy in (-0.45, 0.45):
            barra((0.62 * lado, yy, 0.12), (0.42 * lado, yy, 0.55), 0.05, metal, verts=8)
    # patinhas segurando o manche
    for lado in (-1, 1):
        esfera((0.85 * lado, -0.42, zc - 0.32), (0.2, 0.22, 0.2), creme)


def tartaplaneta():
    """Tartaruga que carrega um planeta com anel no casco, com luas girando em volta."""
    verde, verde_esc, creme = "6fd67a", "3fa857", "f6f0c8"
    zc = 0.62
    # corpo baixinho (barriga/pele) e patas
    esfera((0, 0.05, zc), (1.0, 1.05, 0.5), verde, papel="Corpo", seg=28)
    for lx in (-1, 1):
        for ly in (-1, 1):
            esfera((0.78 * lx, 0.62 * ly + 0.05, 0.22), (0.28, 0.3, 0.24), verde)
            for k in (-1, 0, 1):
                esfera((0.78 * lx + 0.1 * k, 0.62 * ly + 0.05 - 0.26, 0.06), (0.06, 0.05, 0.05), creme, sub=0, seg=8)
    # cabeça grande e fofa na frente
    hz = 1.2
    hy = -1.2
    esfera((0, hy + 0.35, 0.85), (0.32, 0.4, 0.3), verde)  # pescoço
    esfera((0, hy, hz), (0.62, 0.55, 0.52), verde)
    _rosto_em((0, hy), 0.62, 0.55, 0.52, hz, "5aa0ff", "sorrisao")
    # o planeta-casco (listras de Júpiter)
    pz = 1.35
    cores = ["ff9a5c", "ffc98a", "e8743b", "ffd9a8", "d65a2e"]
    esfera((0, 0.25, pz), (1.12, 1.12, 1.05), "f2a45e", papel="Casco", seg=32)
    for i, zz in enumerate((-0.55, -0.25, 0.05, 0.35, 0.65)):
        r = math.sqrt(max(1 - (zz / 1.05) ** 2, 0.05))
        toro((0, 0.25, pz + zz), 1.1 * r, 0.075, cores[i], esc=(1, 1, 0.8))
    # grande mancha vermelha
    esfera((0.62, -0.62, pz - 0.18), (0.22, 0.12, 0.14), "c83b2a", rot=(0, 0, -0.78), sub=1)
    # anel inclinado brilhante (dois tons)
    anel = (-0.38, 0.18, 0)
    toro((0, 0.25, pz), 1.55, 0.11, "b9a4ff", rot=anel, esc=(1, 1, 0.25))
    toro((0, 0.25, pz), 1.78, 0.07, "6fd0ff", "Neon", rot=anel, esc=(1, 1, 0.25))
    toro((0, 0.25, pz), 1.98, 0.05, "ff9ad8", rot=anel, esc=(1, 1, 0.25))
    # luinhas e estrelas em volta
    for i, (c, s) in enumerate([("dfe6ff", 0.2), ("ff8ad0", 0.15), ("8fffd8", 0.13)]):
        a = (0.4, 2.6, 3.9)[i]
        x, y = 2.15 * math.cos(a), 0.25 + 2.05 * math.sin(a)
        esfera((x, y, pz + 0.55 * math.sin(a + 1)), (s, s, s), c, "Neon" if i else "SmoothPlastic", sub=1, seg=14)
    for i in range(6):
        a = i / 6 * math.tau + 0.2
        estrela4((1.5 * math.cos(a), 0.25 + 1.5 * math.sin(a), pz + 1.0 + 0.2 * math.sin(i)), 0.14, "fff3a0")
    # astronauta pequeno de bandeirinha no topo do planeta
    caixa((0.05, 0.3, pz + 1.3), (0.015, 0.015, 0.32), "dfe6f5", bevel=0.005)
    caixa((0.2, 0.3, pz + 1.52), (0.15, 0.01, 0.09), "ff3d5e", bevel=0.005)
    # cauda curtinha
    cone((0, 1.15, 0.45), 0.16, 0.0, 0.45, verde, rot=(-1.3, 0, 0), sub=1, verts=10)


def raposanterna():
    """Raposa com uma lanterna de papel acesa na ponta do rabo e cachecol azul."""
    laranja, branco, escuro = "ff8a2a", "fff6ea", "3a2418"
    zc, topo = bicho(laranja, branco, "7a4a1e", humor="feliz")
    for lado in (-1, 1):
        cone((0.52 * lado, 0.05, topo + 0.12), 0.36, 0.02, 0.85, laranja, rot=(0, 0.32 * lado, 0), verts=4, sub=1)
        cone((0.52 * lado, -0.06, topo + 0.08), 0.2, 0.0, 0.55, branco, rot=(0, 0.32 * lado, 0), verts=4, sub=1)
    # focinho
    esfera((0, -0.86, zc - 0.1), (0.22, 0.16, 0.12), branco)
    esfera((0, -1.0, zc - 0.05), (0.07, 0.045, 0.05), escuro, sub=0, seg=12)
    # cachecol azul com pontas caindo
    toro((0, 0, zc - 0.52), 0.86, 0.12, "3a7bff", esc=(1.0, 0.95, 1.0))
    caixa((0.45, -0.76, zc - 0.76), (0.13, 0.06, 0.24), "3a7bff", rot=(0, 0.25, 0), bevel=0.05)
    # rabo fofo subindo atrás, ponta branca
    pts = [(0.25, 0.9, 0.45), (0.55, 1.25, 0.8), (0.7, 1.35, 1.3), (0.6, 1.2, 1.75)]
    for i, p in enumerate(pts):
        r = 0.36 - 0.03 * i
        esfera(p, (r, r, r * 1.15), laranja if i < 3 else branco)
    # lanterna de papel pendurada na ponta
    lx, ly, lz = 0.6, 1.05, 2.45
    barra((0.6, 1.2, 1.95), (lx, ly, lz + 0.38), 0.025, escuro, verts=6)
    esfera((lx, ly, lz), (0.36, 0.36, 0.42), "ffcf3a", "Neon", seg=24)
    for dz in (-0.2, 0.0, 0.2):
        r = 0.36 * math.sqrt(max(1 - (dz / 0.42) ** 2, 0.05))
        toro((lx, ly, lz + dz), r + 0.01, 0.018, "e8452c")
    cilindro((lx, ly, lz + 0.4), 0.17, 0.08, "e8452c", bevel=0.02)
    cilindro((lx, ly, lz - 0.4), 0.17, 0.08, "e8452c", bevel=0.02)
    for k in range(4):
        a = k / 4 * math.tau
        barra((lx + 0.08 * math.cos(a), ly + 0.08 * math.sin(a), lz - 0.44), (lx + 0.1 * math.cos(a), ly + 0.1 * math.sin(a), lz - 0.7), 0.015, "ffd23a", verts=5)


# ---------------- 10 novas com poder (2026-12-01) ----------------
def raio_grosso(p0, p1, cor, raio=0.05, quebras=4, desvio=0.18, semente=0, matl="Neon"):
    """Raio de eletricidade em ziguezague ligando dois pontos (barrinhas Neon)."""
    rng = random.Random(semente)
    a, b = Vector(p0), Vector(p1)
    d = b - a
    lado = d.cross(Vector((0, 0, 1)))
    if lado.length < 1e-3:
        lado = Vector((1, 0, 0))
    lado.normalize()
    cima = lado.cross(d).normalized()
    pts = [a]
    for k in range(1, quebras):
        t = k / quebras
        s = desvio * (1 if k % 2 else -1) * rng.uniform(0.6, 1.2)
        pts.append(a + d * t + lado * s + cima * rng.uniform(-0.5, 0.5) * desvio)
    pts.append(b)
    for i in range(len(pts) - 1):
        barra(tuple(pts[i]), tuple(pts[i + 1]), raio, cor, matl, verts=6)
        esfera(tuple(pts[i + 1]), (raio, raio, raio), cor, matl, sub=0, seg=8)


def pantufoca():
    """Comum: foca fofinha que mora dentro de uma pantufa rosa com pompom."""
    rosa, rosa_esc, cinza, branco = "ff9ec4", "e8709f", "b9c4d6", "f4f7ff"
    # pantufa (sola + peito do pé)
    caixa((0, 0.1, 0.18), (0.95, 1.35, 0.18), "fff1f6", bevel=0.16)
    esfera((0, 0.25, 0.55), (0.98, 1.3, 0.55), rosa, papel="Corpo", seg=28)
    toro((0, -0.25, 0.95), 0.62, 0.13, "ffffff", esc=(1, 0.75, 1), rot=(0.25, 0, 0))
    # foca saindo da pantufa
    zc = 1.35
    esfera((0, -0.25, zc), (0.72, 0.66, 0.62), cinza, seg=24)
    _rosto_em((0, -0.25), 0.72, 0.66, 0.62, zc, "3a6bd8", "feliz")
    esfera((0, -0.87, zc - 0.18), (0.24, 0.13, 0.13), branco)
    esfera((0, -0.97, zc - 0.1), (0.07, 0.05, 0.05), ESCURO, sub=0, seg=10)
    for lado in (-1, 1):
        for k in (-1, 0, 1):
            barra((0.14 * lado, -0.95, zc - 0.17), (0.55 * lado, -0.92, zc - 0.14 + 0.07 * k), 0.012, "ffffff", verts=5)
        # nadadeiras apoiadas na borda da pantufa
        esfera((0.62 * lado, -0.6, 0.98), (0.3, 0.16, 0.1), cinza, rot=(0, 0.3 * lado, 0.5 * lado))
    # pompom e orelhinhas de coelho da pantufa
    esfera((0, -1.15, 0.55), (0.25, 0.25, 0.25), "ffffff", seg=16)
    for lado in (-1, 1):
        esfera((0.55 * lado, 0.95, 1.2), (0.16, 0.12, 0.45), rosa, rot=(0.3, 0.35 * lado, 0))
        esfera((0.55 * lado, 0.88, 1.2), (0.08, 0.06, 0.32), rosa_esc, rot=(0.3, 0.35 * lado, 0))


def baldinossauro():
    """Comum: dinossaurinho verde brincando dentro de um balde de praia com pazinha."""
    verde, verde_esc, azul = "6ed66a", "3fa84a", "3aa0ff"
    zc, topo = bicho(verde, "e8ffc8", "2a6b2a", humor="sorrisao", pes=False)
    # balde (cone invertido) cobrindo a parte de baixo
    cone((0, 0, 0.32), 0.82, 1.02, 0.64, azul, verts=32, sub=0)
    toro((0, 0, 0.64), 1.02, 0.06, "ffd23a")
    toro((0, 0, 0.1), 0.85, 0.05, "ffd23a")
    # alça do balde
    toro((0, 0, 0.64), 1.05, 0.04, "ffd23a", rot=(math.pi / 2, 0, 0), esc=(1, 1, 1))
    # escamas nas costas
    for i in range(4):
        a = math.radians(60 + i * 22)
        cone((0, 0.92 * math.cos(a) * 0.95, zc + 0.9 * math.sin(a) * 0.95), 0.18 - 0.02 * i, 0.0, 0.38, verde_esc, rot=(a - math.pi / 2, 0, 0), sub=1, verts=6)
    # rabo saindo pelas costas do balde
    for i, (y, z, r) in enumerate([(0.95, 0.95, 0.24), (1.25, 1.1, 0.18), (1.45, 1.3, 0.13)]):
        esfera((0.1 * i, y, z), (r, r * 1.2, r), verde)
    # pazinha laranja
    barra((1.15, -0.35, 0.5), (1.25, -0.55, 1.75), 0.05, "ff8a2a", verts=8)
    esfera((1.27, -0.6, 1.95), (0.22, 0.06, 0.28), "ff8a2a", rot=(0.15, 0, -0.08))
    # estrela-do-mar no balde
    estrela4((0, -0.98, 0.32), 0.2, "ff6f95", rot=(math.pi / 2, 0, 0))


def skatexugo():
    """Raro: texugo radical em cima de um skate, de boné virado."""
    cinza, preto, branco = "8a8f9c", "2b2b36", "f4f4f8"
    # skate
    caixa((0, 0, 0.32), (0.75, 1.55, 0.06), "ff3d5e", bevel=0.05)
    for yy in (-1.5, 1.5):
        caixa((0, yy, 0.38), (0.75, 0.15, 0.04), "ff3d5e", rot=(0.4 * (1 if yy > 0 else -1), 0, 0), bevel=0.04)
    for lx in (-1, 1):
        for ly in (-1, 1):
            cilindro((0.55 * lx, 0.95 * ly, 0.14), 0.14, 0.12, "ffd23a", rot=(0, math.pi / 2, 0), bevel=0.03)
    # texugo
    zc = 1.25
    esfera((0, 0, zc), (0.95, 0.9, 0.85), cinza, papel="Corpo", seg=28)
    esfera((0, -0.45, zc - 0.25), (0.55, 0.42, 0.5), branco, papel="Barriga")
    # faixa branca na cara e listras pretas dos olhos
    for lado in (-1, 1):
        esfera((0.38 * lado, -0.6, zc + 0.15), (0.2, 0.3, 0.42), preto, rot=(0.5, 0, -0.25 * lado))
        esfera((0.45 * lado, -0.2, 0.55), (0.25, 0.3, 0.2), preto)
        esfera((0.92 * lado, -0.15, zc - 0.1), (0.18, 0.2, 0.28), preto, rot=(0, 0.6 * lado, 0))
        esfera((0.6 * lado, 0.1, zc + 0.8), (0.15, 0.1, 0.13), preto)
    rosto(0.95, 0.9, 0.85, zc, "8a4fff", "lingua")
    esfera((0, -0.92, zc - 0.05), (0.1, 0.06, 0.07), ESCURO, sub=0, seg=12)
    # boné virado para trás
    zb = zc + 0.7
    esfera((0, 0.05, zb), (0.62, 0.62, 0.32), "2fbf71")
    caixa((0, 0.65, zb - 0.12), (0.35, 0.3, 0.03), "2fbf71", rot=(-0.2, 0, 0), bevel=0.03)
    esfera((0, 0.05, zb + 0.3), (0.07, 0.07, 0.05), "ffffff", sub=0, seg=10)
    # rabinho
    esfera((0, 0.85, zc - 0.3), (0.2, 0.3, 0.2), preto, rot=(-0.6, 0, 0))


def pandalampada():
    """Raro: panda com uma lâmpada acesa na cabeça (teve uma ideia brilhante!)."""
    branco, preto = "f6f6fa", "2b2b36"
    zc, topo = bicho(branco, "ffffff", "4a3a2a", humor="uau", cor_pe=preto)
    for lado in (-1, 1):
        esfera((0.38 * lado, -0.78, zc + 0.15), (0.22, 0.12, 0.27), preto, rot=(0, 0, -0.5 * lado))
        esfera((0.62 * lado, 0.05, topo - 0.12), (0.22, 0.14, 0.22), preto)
        esfera((0.97 * lado, -0.12, zc - 0.12), (0.2, 0.22, 0.3), preto, rot=(0, 0.5 * lado, 0))
    esfera((0, -0.93, zc - 0.12), (0.09, 0.05, 0.06), ESCURO, sub=0, seg=12)
    # lâmpada: rosca de metal + bulbo amarelo brilhante + filamento
    zl = topo + 0.15
    for k in range(3):
        cilindro((0, 0.05, zl + k * 0.1), 0.2, 0.08, "b9c1d0", verts=20, bevel=0.03)
    esfera((0, 0.05, zl + 0.62), (0.42, 0.42, 0.48), "ffe66b", "Neon", seg=24)
    toro((0, 0.05, zl + 0.6), 0.12, 0.025, "ffffff", "Neon", rot=(math.pi / 2, 0, 0))
    # faísquinhas da ideia
    for i in range(5):
        a = math.radians(-60 + i * 30)
        p0 = (0.6 * math.sin(a), 0.05, zl + 0.62 + 0.6 * math.cos(a))
        p1 = (0.9 * math.sin(a), 0.05, zl + 0.62 + 0.9 * math.cos(a))
        barra(p0, p1, 0.03, "fff3a0", "Neon", verts=6)
    # broto de bambu na mão
    barra((0.95, -0.4, 0.5), (1.05, -0.45, 1.6), 0.06, "5bbf4a", verts=8)
    esfera((1.12, -0.45, 1.5), (0.18, 0.04, 0.08), "7ad85a", rot=(0, -0.6, 0))


def tomadragao():
    """Lendária: dragão elétrico. Chifres de pino de tomada, rabo de fio com plugue e raios na crista."""
    amarelo, azul, metal, eletrico = "ffd23a", "2a3d8f", "c9d1e0", "7ae8ff"
    zc, topo = bicho(amarelo, "fff3c4", "29b6ff", humor="sorrisao", cor_pe="e5a91a")
    # chifres = pinos de tomada de metal
    for lado in (-1, 1):
        caixa((0.36 * lado, 0.0, topo + 0.3), (0.07, 0.18, 0.36), metal, "Metal", rot=(0, 0.3 * lado, 0), bevel=0.05)
        cilindro((0.36 * lado + 0.11 * lado, 0.0, topo + 0.38), 0.07, 0.16, "8a93a8", rot=(0, math.pi / 2 + 0.3 * lado, 0), verts=12, bevel=0.02)
    # crista de raios nas costas (de pé, saindo do corpo)
    for i, (yy, zz, h) in enumerate([(0.35, topo + 0.25, 0.85), (0.75, zc + 0.75, 0.75), (0.98, zc + 0.25, 0.6)]):
        raio_zigue((0, yy, zz), h, eletrico, rot=(0, 0, math.pi / 2))
    # raio na barriga
    raio_zigue((0, -0.9, zc - 0.6), 0.45, "29b6ff", rot=(0, 0, 0))
    # asas azuis de morcego com membrana elétrica
    for lado in (-1, 1):
        asa_morcego(lado, (0.6 * lado, 0.45, zc + 0.35), azul, "3fb7ff", tam=1.1)
    # rabo de fio com plugue na ponta
    pts = [(0, 0.85, 0.5), (0.4, 1.3, 0.35), (0.8, 1.55, 0.55), (1.0, 1.55, 0.95)]
    for i in range(len(pts) - 1):
        barra(pts[i], pts[i + 1], 0.1, "333a4d", verts=10)
        esfera(pts[i + 1], (0.1, 0.1, 0.1), "333a4d", sub=0, seg=10)
    caixa((1.0, 1.55, 1.2), (0.22, 0.16, 0.22), "f4f4f8", bevel=0.06)
    for lado in (-1, 1):
        caixa((1.0 + 0.08 * lado, 1.55, 1.5), (0.03, 0.06, 0.12), metal, bevel=0.01)
    # faíscas saindo do plugue e entre os chifres
    raio_grosso((1.0, 1.55, 1.62), (1.25, 1.35, 2.25), eletrico, raio=0.035, semente=1)
    # bochechas de pilha
    for lado in (-1, 1):
        esfera((0.66 * lado, -0.6, zc - 0.15), (0.16, 0.06, 0.12), "ff5d5d", "Neon", sub=0, seg=12)


def gorilava():
    """Lendária: gorila de pedra vulcânica com rachaduras de lava e coroa de fogo."""
    pedra, pedra_esc, lava, lava2 = "3a3340", "28232e", "ff6a1a", "ffd23a"
    zc, topo = bicho(pedra, "5a4f63", "ff8a2a", rx=1.1, ry=0.95, rz=0.95, humor="bravo", cor_pe=pedra_esc)
    # rachaduras de lava pelo corpo
    rng = random.Random(7)
    for i in range(9):
        a = rng.uniform(-2.6, 2.6)
        z = rng.uniform(zc - 0.45, zc + 0.6)
        x, y = 1.08 * math.sin(a), -0.93 * math.cos(a)
        esfera((x, y, z), (0.05, 0.05, rng.uniform(0.16, 0.3)), lava, "Neon", rot=(0, rng.uniform(-0.8, 0.8), a), sub=0, seg=8)
    # punhos gigantes de lava
    for lado in (-1, 1):
        esfera((1.25 * lado, -0.45, 0.55), (0.42, 0.42, 0.4), pedra_esc)
        for k in range(3):
            esfera((1.25 * lado + 0.12 * (k - 1), -0.82, 0.62), (0.1, 0.06, 0.12), lava, "Neon", sub=0, seg=10)
    # testa de gorila
    esfera((0, -0.6, zc + 0.48), (0.65, 0.28, 0.16), pedra_esc)
    esfera((0, -0.93, zc - 0.2), (0.32, 0.12, 0.2), "5a4f63")
    # coroa de chamas
    for i in range(7):
        a = i / 7 * math.tau
        h = 0.55 + 0.25 * (i % 2)
        cone((0.45 * math.cos(a), 0.05 + 0.45 * math.sin(a), topo + h / 2 - 0.05), 0.16, 0.0, h, lava if i % 2 else lava2, "Neon", sub=1, verts=8)
    esfera((0, 0.05, topo + 0.05), (0.45, 0.45, 0.12), lava, "Neon", sub=0, seg=16)
    # pedrinhas de magma flutuando
    for i in range(4):
        a = i / 4 * math.tau + 0.4
        esfera((1.6 * math.cos(a), 0.1 + 1.5 * math.sin(a), zc + 0.8 + 0.2 * (i % 2)), (0.13, 0.13, 0.13), lava2 if i % 2 else lava, "Neon", sub=0, seg=10)


def tubarraio():
    """Mítica: tubarão que nada numa nuvem de tempestade e solta raios pela barbatana."""
    azul, azul_esc, branco, eletrico = "2f6fd8", "1d3f8f", "eef4ff", "8ff0ff"
    zc = 1.05
    esfera((0, 0.1, zc), (0.95, 1.35, 0.85), azul, papel="Corpo", seg=28)
    esfera((0, -0.4, zc - 0.32), (0.66, 0.7, 0.45), branco, papel="Barriga")
    rosto(0.95, 1.18, 0.85, zc, "ffe646", "sorrisao")
    # dentinhos
    for k in range(-2, 3):
        cone((0.08 * k, -1.12, zc - 0.3), 0.04, 0.0, 0.09, "ffffff", rot=(math.pi, 0, 0), sub=0, verts=5)
    # barbatana dorsal em forma de raio
    raio_zigue((0, 0.35, zc + 1.15), 1.1, "ffe646", rot=(0, 0, math.pi / 2), esc=1.0)
    # nadadeiras e rabo
    for lado in (-1, 1):
        esfera((0.95 * lado, -0.1, zc - 0.35), (0.45, 0.22, 0.1), azul_esc, rot=(0, 0.5 * lado, 0))
    cone((0, 1.6, zc + 0.15), 0.45, 0.0, 0.8, azul_esc, rot=(-math.pi / 2 + 0.4, 0, 0), sub=1, verts=4)
    cone((0, 1.6, zc - 0.25), 0.35, 0.0, 0.6, azul_esc, rot=(-math.pi / 2 - 0.5, 0, 0), sub=1, verts=4)
    # nuvem de tempestade embaixo (ele "nada" nela)
    for (dx, dy, s) in [(-0.8, -0.2, 0.5), (0.0, -0.3, 0.6), (0.8, -0.1, 0.5), (-0.4, 0.6, 0.5), (0.45, 0.65, 0.55), (0, 1.3, 0.45)]:
        esfera((dx, dy, 0.32), (s, s, s * 0.6), "6c7490", seg=16)
    # raios descendo da nuvem
    for i, (x, y) in enumerate([(-0.9, -0.6), (0.85, -0.5), (0.1, 1.5)]):
        raio_grosso((x, y, 0.2), (x * 1.25, y - 0.2, -0.05), eletrico, raio=0.04, quebras=3, desvio=0.12, semente=10 + i)
    # coroinha de faíscas
    for i in range(6):
        a = i / 6 * math.tau
        estrela4((1.5 * math.cos(a), 0.1 + 1.6 * math.sin(a), zc + 0.9), 0.14, "fff3a0")


def corujaurora():
    """Mítica: coruja da noite polar com asas de aurora boreal e olhos de lua."""
    roxo, roxo_cl, aur = "4b3a9c", "b9a8ff", ["5affb0", "4ad8ff", "c77dff", "ff7ad9"]
    zc = 1.0
    esfera((0, 0, zc), (0.92, 0.86, 1.0), roxo, papel="Corpo", seg=28)
    esfera((0, -0.45, zc - 0.25), (0.62, 0.45, 0.62), roxo_cl, papel="Barriga")
    # peninhas em V na barriga
    for i in range(3):
        for j in range(3 - i % 2):
            esfera((-0.25 + j * 0.25 + 0.12 * (i % 2), -0.88, zc - 0.05 - i * 0.22), (0.08, 0.04, 0.06), "ffffff", sub=0, seg=10)
    # disco do rosto + olhos de lua grandes
    for lado in (-1, 1):
        esfera((0.36 * lado, -0.7, zc + 0.35), (0.36, 0.1, 0.36), "e9e3ff")
        esfera((0.36 * lado, -0.79, zc + 0.35), (0.26, 0.06, 0.26), "fff3a0", "Neon", papel="Olho")
        esfera((0.36 * lado, -0.84, zc + 0.35), (0.15, 0.04, 0.15), ESCURO, papel="Iris")
        esfera((0.31 * lado, -0.88, zc + 0.42), (0.05, 0.02, 0.05), "ffffff", "Neon", sub=0, seg=8)
        # tufos de orelha com estrelinha
        cone((0.55 * lado, 0.0, zc + 1.05), 0.2, 0.0, 0.5, roxo, rot=(0, 0.45 * lado, 0), verts=5, sub=1)
        estrela4((0.72 * lado, 0.0, zc + 1.4), 0.16, "fff3a0")
    cone((0, -0.92, zc + 0.12), 0.1, 0.0, 0.25, "ffb43a", rot=(math.pi, 0, 0), verts=8, sub=1)
    # asas de aurora (faixas onduladas Neon em degradê)
    for lado in (-1, 1):
        for k, cor in enumerate(aur):
            L = 1.5 - 0.15 * k
            ang = math.radians(25 + k * 20)
            x0, z0 = 0.8 * lado, zc + 0.5
            cx, cz = x0 + lado * math.sin(ang) * L * 0.55, z0 + math.cos(ang) * L * 0.5 - 0.1
            esfera((cx, 0.25 + 0.04 * k, cz), (0.18, 0.05, L * 0.58), cor, "Neon", rot=(0, lado * ang, 0), papel="Asa")
    # pezinhos de garra amarela
    for lado in (-1, 1):
        for k in (-1, 0, 1):
            esfera((0.35 * lado + 0.1 * k, -0.45, 0.06), (0.06, 0.18, 0.06), "ffb43a", sub=0, seg=10)
    # meia-lua flutuando atrás
    toro((0, 0.95, zc + 1.35), 0.42, 0.09, "fff3a0", "Neon", rot=(math.pi / 2, 0, 0))
    esfera((0.18, 0.88, zc + 1.42), (0.38, 0.1, 0.38), roxo)


def zeusquilo():
    """Secreta: esquilo rei do trovão. Coroa de louros, barba de nuvem, raio gigante e rabo elétrico."""
    marrom, creme, ouro, eletrico, branco = "c7773a", "ffe6c4", "ffc83a", "8ff0ff", "f4f8ff"
    zc, topo = bicho(marrom, creme, "4ad8ff", humor="bravo", cor_pe="9a5526")
    # orelhinhas com tufo
    for lado in (-1, 1):
        cone((0.5 * lado, 0.05, topo + 0.05), 0.22, 0.0, 0.5, marrom, rot=(0, 0.3 * lado, 0), verts=6, sub=1)
        cone((0.55 * lado, 0.05, topo + 0.35), 0.08, 0.0, 0.25, "ffffff", rot=(0, 0.3 * lado, 0), verts=6, sub=1)
    # coroa de louros dourada
    for i in range(14):
        a = -math.pi / 2 + (i - 6.5) / 14 * math.tau * 0.85
        esfera((0.5 * math.cos(a), 0.05 + 0.5 * math.sin(a), topo - 0.06), (0.15, 0.07, 0.09), ouro, "Metal", rot=(0.5, 0, a + math.pi / 2), sub=1)
    esfera((0, -0.47, topo + 0.02), (0.11, 0.06, 0.11), eletrico, "Neon", sub=0, seg=12)
    # barba de nuvem branca
    for (dx, dz, s) in [(-0.3, -0.62, 0.25), (0.0, -0.75, 0.3), (0.3, -0.62, 0.25), (-0.15, -0.95, 0.2), (0.15, -0.95, 0.2), (0, -1.1, 0.16)]:
        esfera((dx * 0.9, -0.8, zc + dz + 0.05), (s * 0.85, s * 0.6, s * 0.85), branco)
    # cinto dourado
    toro((0, 0, zc - 0.55), 0.85, 0.07, ouro, "Metal")
    # raio gigante na mão direita
    raio_zigue((1.3, -0.35, zc + 0.55), 1.5, "ffe646", rot=(0, 0, -0.25), esc=1.0)
    # rabão de esquilo enorme e felpudo, com eletricidade correndo
    pts = [(0, 0.85, 0.55), (0.0, 1.3, 1.0), (0.0, 1.5, 1.65), (0.0, 1.35, 2.3), (0.0, 0.95, 2.6)]
    for i, p in enumerate(pts):
        r = 0.5 + 0.08 * min(i, 2) - 0.08 * max(i - 2, 0)
        esfera(p, (r * 0.85, r, r), marrom if i % 2 == 0 else "e08a4a", seg=20)
    esfera((0.0, 0.75, 2.45), (0.3, 0.3, 0.3), creme, seg=16)
    for i in range(len(pts) - 1):
        a, b = Vector(pts[i]), Vector(pts[i + 1])
        raio_grosso(tuple(a + Vector((0.42, 0, 0))), tuple(b + Vector((0.4, 0, 0))), eletrico, raio=0.03, quebras=3, desvio=0.1, semente=20 + i)
        raio_grosso(tuple(a + Vector((-0.42, 0, 0))), tuple(b + Vector((-0.4, 0, 0))), eletrico, raio=0.03, quebras=3, desvio=0.1, semente=30 + i)
    # nuvenzinhas de trono sob os pés
    for (dx, dy) in [(-0.6, -0.2), (0.6, -0.2), (0, 0.4)]:
        esfera((dx, dy, 0.12), (0.45, 0.4, 0.2), branco, seg=16)


def supernovaca():
    """Secreta: vaca cósmica feita de galáxia, chifres de cristal e uma estrela explodindo atrás."""
    noite, mancha, cristal, rosa, branco = "241a66", "3a2c9c", "8ff0ff", "ff7ad9", "f6f2ff"
    zc, topo = bicho(branco, "ffd6ef", "6a3cff", rx=1.05, humor="sorrisao", cor_pe=noite)
    # manchas de galáxia (roxo + azul) com estrelinhas
    rng = random.Random(11)
    manchas = [(-1.25, zc + 0.35, 0.42, noite), (1.35, zc - 0.05, 0.4, mancha), (2.5, zc + 0.35, 0.45, noite), (3.6, zc - 0.25, 0.38, mancha), (-0.6, zc + 0.75, 0.28, mancha)]
    for (a, z, s, c) in manchas:
        k = math.sqrt(max(1 - ((z - zc) / 0.9) ** 2, 0.2))
        x, y = 1.03 * k * math.sin(a), -0.94 * k * math.cos(a)
        esfera((x, y, z), (s, 0.1, s * 0.85), c, rot=(0, 0, a), sub=1)
        for j in range(3):
            esfera((x * 1.03 + rng.uniform(-0.12, 0.12) * math.cos(a), y * 1.03 + rng.uniform(-0.12, 0.12) * math.sin(a), z + rng.uniform(-0.2, 0.2)), (0.035, 0.035, 0.035), rng.choice(["ffffff", "8ff0ff", "fff3a0"]), "Neon", sub=0, seg=8)
    # focinho rosa de vaca
    esfera((0, -0.95, zc - 0.25), (0.45, 0.22, 0.28), "ff9ad8")
    for lado in (-1, 1):
        esfera((0.17 * lado, -1.15, zc - 0.22), (0.06, 0.03, 0.08), "c24a8a", sub=0, seg=10)
        # orelhas
        esfera((0.95 * lado, 0.0, topo - 0.35), (0.35, 0.12, 0.16), branco, rot=(0, -0.3 * lado, 0))
        # chifres de cristal
        cone((0.45 * lado, 0.0, topo + 0.25), 0.15, 0.0, 0.7, cristal, "Neon", rot=(0, 0.5 * lado, 0), verts=6, sub=0)
    # sino de estrela no pescoço
    toro((0, 0, zc - 0.55), 0.85, 0.07, rosa, "Neon")
    estrela4((0, -0.95, zc - 0.75), 0.28, "fff3a0")
    # estrela explodindo atrás (raios em leque)
    for i in range(12):
        b = i / 12 * math.tau
        L = 0.9 if i % 2 else 1.4
        r0 = 0.55
        cone(((r0 + L * 0.5) * math.sin(b), 1.15, zc + 0.75 + (r0 + L * 0.5) * math.cos(b)), 0.16, 0.0, L, "ffe66b" if i % 2 else "ff9ad8", "Neon", rot=(0, b, 0), verts=4, sub=0)
    esfera((0, 1.15, zc + 0.75), (0.5, 0.15, 0.5), "fff3a0", "Neon", sub=0, seg=16)
    # anéis de energia girando em volta
    toro((0, 0, zc + 0.1), 1.45, 0.05, cristal, "Neon", rot=(0.3, 0.15, 0), esc=(1, 1, 1))
    toro((0, 0, zc + 0.1), 1.6, 0.04, rosa, "Neon", rot=(-0.25, -0.2, 0), esc=(1, 1, 1))
    # rabo com pompom de estrela
    barra((0, 0.9, zc - 0.2), (0.35, 1.3, zc - 0.6), 0.05, branco, verts=8)
    estrela4((0.4, 1.35, zc - 0.7), 0.22, cristal)


RARAS = [
    ("dragalaxia", dragalaxia), ("fenixicara", fenixicara), ("nuvemcornio", nuvemcornio),
    ("pinguivulcao", pinguivulcao), ("reimistureba", reimistureba), ("bugigangacosmica", bugigangacosmica),
    ("misturebasuprema", misturebasuprema), ("microleao", microleao), ("baleiastelo", baleiastelo),
    ("girafatrem", girafatrem), ("castelobo", castelobo), ("trovanguru", trovanguru), ("aquariorca", aquariorca),
    ("gatocoptero", gatocoptero), ("tartaplaneta", tartaplaneta), ("raposanterna", raposanterna),
    ("pantufoca", pantufoca), ("baldinossauro", baldinossauro), ("skatexugo", skatexugo),
    ("pandalampada", pandalampada), ("tomadragao", tomadragao), ("gorilava", gorilava),
    ("tubarraio", tubarraio), ("corujaurora", corujaurora), ("zeusquilo", zeusquilo),
    ("supernovaca", supernovaca),
]

# ---------------- montar ----------------
raiz = bpy.data.objects.new("MisturebasRaras", None)
bpy.context.collection.objects.link(raiz)
MATS = {}


def material(cor, matl):
    k = (cor, matl)
    if k in MATS:
        return MATS[k]
    m = bpy.data.materials.new(f"{cor}_{matl}")
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = hexc(cor)
    p.inputs["Roughness"].default_value = 0.3
    p.inputs["Coat Weight"].default_value = 0.6
    if matl == "Neon":
        p.inputs["Emission Color"].default_value = hexc(cor)
        p.inputs["Emission Strength"].default_value = 4
    if matl == "Glass":
        p.inputs["Transmission Weight"].default_value = 0.9
        p.inputs["Roughness"].default_value = 0.02
    MATS[k] = m
    return m


SOS = SO.split(",") if SO else None
lista = [r for r in RARAS if not SOS or r[0] in SOS]
UMA = SOS is not None and len(SOS) == 1
for i, (rid, fn) in enumerate(lista):
    PECAS.clear()
    fn()
    # junta por (papel principal, cor, material)
    grupos = {}
    for ob, cor, matl, papel in PECAS:
        bpy.context.view_layer.objects.active = ob
        for m in list(ob.modifiers):
            with bpy.context.temp_override(object=ob, active_object=ob):
                bpy.ops.object.modifier_apply(modifier=m.name)
        ob.data.materials.clear()
        ob.data.materials.append(material(cor, matl))
        chave = (cor, matl)
        grupos.setdefault(chave, []).append((ob, papel))
    pai = bpy.data.objects.new(rid, None)
    bpy.context.collection.objects.link(pai)
    pai.parent = raiz
    for (cor, matl), obs in grupos.items():
        papeis = [p for _, p in obs]
        papel = "Corpo" if "Corpo" in papeis else ("Olho" if "Olho" in papeis else papeis[0])
        bpy.ops.object.select_all(action="DESELECT")
        for ob, _ in obs:
            ob.select_set(True)
        bpy.context.view_layer.objects.active = obs[0][0]
        if len(obs) > 1:
            bpy.ops.object.join()
        ob = bpy.context.view_layer.objects.active
        bpy.ops.object.transform_apply(location=True, rotation=True, scale=True)
        tris = sum(len(p.vertices) - 2 for p in ob.data.polygons)
        if tris > 18000:
            d = ob.modifiers.new("dec", "DECIMATE")
            d.ratio = 17000 / tris
            with bpy.context.temp_override(object=ob, active_object=ob):
                bpy.ops.object.modifier_apply(modifier="dec")
        ob.name = f"{papel}__{cor}__{matl}"
        ob.data.name = ob.name
        ob.parent = pai
    if MODO == "previa" and not UMA:
        pai.location = ((i % 5) * 4.2 - 8.4, (i // 5) * 4.0, 0)

if MODO == "exportar":
    bpy.ops.export_scene.gltf(filepath=SAIDA, export_format="GLB", export_apply=True, export_yup=True, use_selection=False)
    print("EXPORT OK", SAIDA)
    tot = 0
    for ob in bpy.data.objects:
        if ob.type == "MESH":
            tot += len(ob.data.polygons)
    print("faces", tot, "malhas", sum(1 for o in bpy.data.objects if o.type == "MESH"))
else:
    sc.render.engine = "CYCLES"
    prefs = bpy.context.preferences.addons["cycles"].preferences
    try:
        prefs.compute_device_type = "OPTIX"
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = "GPU"
    except Exception:
        pass
    sc.cycles.samples = 48
    sc.cycles.use_denoising = True
    sc.view_settings.view_transform = "Standard"
    w = bpy.data.worlds.new("w")
    sc.world = w
    w.use_nodes = True
    w.node_tree.nodes["Background"].inputs[0].default_value = hexc("2a2350")
    w.node_tree.nodes["Background"].inputs[1].default_value = 0.6
    bpy.ops.object.light_add(type="SUN", rotation=(math.radians(50), 0, math.radians(-30)))
    bpy.context.object.data.energy = 3.5
    bpy.ops.object.light_add(type="AREA", location=(0, -14, 8))
    l = bpy.context.object
    l.data.energy = 3000
    l.data.size = 12
    l.rotation_euler = (math.radians(55), 0, 0)
    bpy.ops.mesh.primitive_plane_add(size=80)
    bpy.context.object.data.materials.append(material("3a3270", "SmoothPlastic"))
    if UMA:
        import os

        bpy.ops.object.camera_add(location=(-4.5, 4.8, 3.2) if os.environ.get("VISTA") == "costas" else (2.2, -6.5, 2.6))
        cam = bpy.context.object
        cam.rotation_euler = (Vector((0, 0, 1.3)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        sc.render.resolution_x = sc.render.resolution_y = 900
    else:
        bpy.ops.object.camera_add(location=(0, -17, 9))
        cam = bpy.context.object
        cam.rotation_euler = (Vector((0, 4.5, 1.2)) - cam.location).to_track_quat("-Z", "Y").to_euler()
        cam.data.lens = 30
        sc.render.resolution_x, sc.render.resolution_y = 1920, 1200
    sc.camera = cam
    sc.render.filepath = SAIDA
    bpy.ops.render.render(write_still=True)
    print("RENDER OK", SAIDA)
