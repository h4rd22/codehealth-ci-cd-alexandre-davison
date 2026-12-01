# Monta as Misturebas em 3D no Blender e renderiza as artes da página do jogo.
# Uso: blender -b --python cenas.py -- <cena> <saida.png> [amostras]
# Cenas: icone, capa1 (fuga com o ovo), capa2 (fusão), capa3 (raras), capa4 (roubo na base)
import bpy, bmesh, math, sys, random
from mathutils import Vector, Euler

argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else ["capa1", "out.png"]
CENA, SAIDA = argv[0], argv[1]
AMOSTRAS = int(argv[2]) if len(argv) > 2 else 96
random.seed(7)

# ---------------- base ----------------
bpy.ops.wm.read_factory_settings(use_empty=True)
sc = bpy.context.scene
sc.render.engine = "CYCLES"
prefs = bpy.context.preferences.addons["cycles"].preferences
for tipo in ("OPTIX", "CUDA"):
    try:
        prefs.compute_device_type = tipo
        prefs.get_devices()
        for d in prefs.devices:
            d.use = True
        sc.cycles.device = "GPU"
        break
    except Exception:
        pass
sc.cycles.samples = AMOSTRAS
sc.cycles.use_denoising = True
sc.view_settings.view_transform = "Standard"
sc.view_settings.look = "None"
sc.view_settings.exposure = 0.0
sc.render.film_transparent = False

MATS = {}


def hexc(h, a=1.0):
    h = h.lstrip("#")
    r, g, b = (int(h[i:i + 2], 16) / 255 for i in (0, 2, 4))
    # sRGB -> linear
    f = lambda c: c / 12.92 if c <= 0.04045 else ((c + 0.055) / 1.055) ** 2.4
    return (f(r), f(g), f(b), a)


def mat(nome, cor, rough=0.32, metal=0.0, coat=0.6, emis=0.0, trans=0.0, alpha=1.0, sss=0.0):
    chave = (nome, cor, rough, metal, coat, emis, trans, alpha, sss)
    if chave in MATS:
        return MATS[chave]
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    p = m.node_tree.nodes["Principled BSDF"]
    c = hexc(cor)
    p.inputs["Base Color"].default_value = c
    p.inputs["Roughness"].default_value = rough
    p.inputs["Metallic"].default_value = metal
    p.inputs["Coat Weight"].default_value = coat
    p.inputs["Coat Roughness"].default_value = 0.08
    if sss:
        p.inputs["Subsurface Weight"].default_value = sss
        p.inputs["Subsurface Radius"].default_value = (0.3, 0.15, 0.1)
    if emis:
        p.inputs["Emission Color"].default_value = c
        p.inputs["Emission Strength"].default_value = emis
    if trans:
        p.inputs["Transmission Weight"].default_value = trans
        p.inputs["IOR"].default_value = 1.35
    if alpha < 1:
        p.inputs["Alpha"].default_value = alpha
    MATS[chave] = m
    return m


def emissao(nome, cor, forca=4.0):
    m = bpy.data.materials.new(nome)
    m.use_nodes = True
    nt = m.node_tree
    nt.nodes.clear()
    e = nt.nodes.new("ShaderNodeEmission")
    e.inputs[0].default_value = hexc(cor)
    e.inputs[1].default_value = forca
    o = nt.nodes.new("ShaderNodeOutputMaterial")
    nt.links.new(e.outputs[0], o.inputs[0])
    return m


def suave(ob, sub=2):
    for f in ob.data.polygons:
        f.use_smooth = True
    if sub:
        md = ob.modifiers.new("sub", "SUBSURF")
        md.levels = sub
        md.render_levels = sub
    return ob


def esfera(pai, pos, esc, m, rot=(0, 0, 0), seg=40, sub=1):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=seg, ring_count=seg // 2, radius=1)
    ob = bpy.context.object
    ob.location = pos
    ob.scale = esc
    ob.rotation_euler = rot
    ob.data.materials.append(m)
    suave(ob, sub)
    ob.parent = pai
    return ob


def caixa(pai, pos, esc, m, rot=(0, 0, 0), bevel=0.25):
    bpy.ops.mesh.primitive_cube_add(size=2)
    ob = bpy.context.object
    ob.location = pos
    ob.scale = esc
    ob.rotation_euler = rot
    ob.data.materials.append(m)
    bpy.ops.object.transform_apply(location=False, rotation=False, scale=True)
    b = ob.modifiers.new("bev", "BEVEL")
    b.width = bevel
    b.segments = 6
    b.limit_method = "NONE"
    for f in ob.data.polygons:
        f.use_smooth = True
    ob.parent = pai
    return ob


def cilindro(pai, pos, raio, alt, m, rot=(0, 0, 0), bevel=0.05, verts=48):
    bpy.ops.mesh.primitive_cylinder_add(vertices=verts, radius=raio, depth=alt)
    ob = bpy.context.object
    ob.location = pos
    ob.rotation_euler = rot
    ob.data.materials.append(m)
    b = ob.modifiers.new("bev", "BEVEL")
    b.width = bevel
    b.segments = 4
    b.limit_method = "ANGLE"
    for f in ob.data.polygons:
        f.use_smooth = True
    ob.parent = pai
    return ob


def cone(pai, pos, r1, r2, alt, m, rot=(0, 0, 0), verts=32, sub=0):
    bpy.ops.mesh.primitive_cone_add(vertices=verts, radius1=r1, radius2=r2, depth=alt)
    ob = bpy.context.object
    ob.location = pos
    ob.rotation_euler = rot
    ob.data.materials.append(m)
    suave(ob, sub)
    ob.parent = pai
    return ob


def vazio(nome, pos=(0, 0, 0), esc=1.0, rotz=0.0):
    e = bpy.data.objects.new(nome, None)
    bpy.context.collection.objects.link(e)
    e.location = pos
    e.scale = (esc, esc, esc)
    e.rotation_euler = (0, 0, math.radians(rotz))
    return e


# ---------------- Mistureba ----------------
ESCURO = "#1c1230"


def rosto(pai, rx, ry, rz, zc, iris, humor="feliz", olhar=(0, 0)):
    """Rosto de boneco de vinil na frente (-Y) de um corpo elipsoide centrado em z=zc."""

    def sup(x, z):
        k = 1 - (x / rx) ** 2 - ((z - zc) / rz) ** 2
        return -ry * math.sqrt(max(k, 0.02))

    olho_m = mat("olho", ESCURO, rough=0.05, coat=1)
    iris_m = mat("iris_" + iris, iris, rough=0.1, emis=0.6)
    bri_m = emissao("brilho", "#ffffff", 6)
    for lado in (-1, 1):
        x = 0.36 * rx * lado
        z = zc + 0.14 * rz
        y = sup(x, z)
        esfera(pai, (x, y + 0.03, z), (0.25 * rx, 0.12 * rx, 0.31 * rx), olho_m, rot=(0, 0, -0.35 * lado))
        esfera(pai, (x + olhar[0] * 0.05, y - 0.035, z - 0.1 * rx + olhar[1] * 0.05), (0.19 * rx, 0.06 * rx, 0.17 * rx), iris_m)
        esfera(pai, (x - 0.07 * rx, y - 0.1, z + 0.12 * rx), (0.09 * rx, 0.04 * rx, 0.1 * rx), bri_m, sub=0)
        esfera(pai, (x + 0.08 * rx, y - 0.1, z - 0.05 * rx), (0.04 * rx, 0.02 * rx, 0.04 * rx), bri_m, sub=0)
        xb = 0.62 * rx * lado
        zb = zc - 0.12 * rz
        esfera(pai, (xb, sup(xb, zb) + 0.04, zb), (0.17 * rx, 0.05 * rx, 0.1 * rx), mat("bochecha", "#ff7fae", rough=0.6, coat=0))
        # sobrancelha brava
        if humor == "bravo":
            caixa(pai, (x, y - 0.06, z + 0.36 * rx), (0.2 * rx, 0.03, 0.045 * rx), mat("escuro", ESCURO), rot=(0, -0.45 * lado, 0), bevel=0.02)
    zb = zc - 0.26 * rz
    yb = sup(0, zb)
    boca_m = mat("boca", "#5a1230", rough=0.4)
    if humor in ("feliz", "bravo", "uau"):
        a = 0.17 if humor == "uau" else 0.1
        esfera(pai, (0, yb + 0.02, zb), (0.24 * rx, 0.06 * rx, a * rx), boca_m)
        esfera(pai, (0, yb - 0.005, zb - a * 0.45 * rx), (0.14 * rx, 0.05 * rx, 0.06 * rx), mat("lingua", "#ff6f95", rough=0.4))
        if humor != "uau":
            caixa(pai, (0, yb - 0.02, zb + 0.08 * rx), (0.1 * rx, 0.02, 0.03 * rx), mat("dente", "#ffffff", rough=0.3), bevel=0.01)


def mistureba(nome, pos, esc, cor, barriga, iris, tipo, rotz=0.0, humor="feliz", olhar=(0, 0), achatado=1.0):
    pai = vazio(nome, pos, esc, rotz)
    rx, ry, rz = 1.0, 0.92, 0.88 * achatado
    zc = rz
    corpo_m = mat("corpo_" + cor, cor, rough=0.28, coat=0.8, sss=0.05)
    if tipo == "torradeira":
        caixa(pai, (0, 0, zc), (rx * 0.98, ry * 0.8, rz * 1.02), mat("metal_torr", cor, rough=0.18, metal=0.85, coat=0.4), bevel=0.45)
        ry = ry * 0.82
    else:
        esfera(pai, (0, 0, zc), (rx, ry, rz), corpo_m)
        # barriga
        esfera(pai, (0, -ry * 0.5, zc - 0.3 * rz), (0.55 * rx, 0.45 * ry, 0.5 * rz), mat("barriga_" + barriga, barriga, rough=0.35, coat=0.6))
    # pezinhos
    for lado in (-1, 1):
        esfera(pai, (0.48 * lado, -0.25, 0.1), (0.32, 0.38, 0.17), mat("pe_" + cor, cor, rough=0.3, coat=0.7))
        # bracinhos
        esfera(pai, (0.98 * lado, -0.15, zc - 0.15), (0.2, 0.22, 0.3), mat("pe_" + cor, cor, rough=0.3, coat=0.7), rot=(0, 0.5 * lado, 0))
    rosto(pai, rx, ry, rz, zc, iris, humor, olhar)
    topo = zc + rz
    preto = mat("escuro", ESCURO)
    if tipo == "chaleira":
        aco = mat("aco", "#d6dbe6", rough=0.15, metal=1.0, coat=0.3)
        cilindro(pai, (0, 0.05, topo - 0.12), 0.62, 0.28, aco, bevel=0.08)
        esfera(pai, (0, 0.05, topo + 0.08), (0.62, 0.62, 0.22), aco)
        esfera(pai, (0, 0.05, topo + 0.34), (0.15, 0.15, 0.15), mat("pegador", "#ff5d5d", rough=0.2, coat=1))
        # bico
        bico = cone(pai, (1.05, -0.1, zc + 0.3), 0.26, 0.11, 0.9, aco, rot=(0, math.radians(55), 0), sub=1)
        # alça
        bpy.ops.mesh.primitive_torus_add(major_radius=0.45, minor_radius=0.08, location=(-1.05, 0.05, zc + 0.3), rotation=(math.radians(90), 0, 0))
        al = bpy.context.object
        al.data.materials.append(aco)
        suave(al, 1)
        al.parent = pai
        # casco de tartaruga nas costas
        esfera(pai, (0, 0.45, zc + 0.05), (0.95, 0.65, 0.85), mat("casco", "#3f8f3a", rough=0.4, coat=0.8))
        for i in range(5):
            a = i / 5 * math.tau
            esfera(pai, (0.45 * math.cos(a), 0.9, zc + 0.05 + 0.45 * math.sin(a)), (0.22, 0.12, 0.22), mat("casco2", "#7cc46b", rough=0.4, coat=0.8))
        # vapor
        vap = mat("vapor", "#ffffff", rough=0.9, coat=0, alpha=1)
        for i, (dx, dz, s) in enumerate([(1.45, 0.95, 0.16), (1.62, 1.3, 0.22), (1.75, 1.75, 0.28)]):
            esfera(pai, (dx, -0.1, zc + dz), (s, s, s), vap)
    elif tipo == "torradeira":
        torr = mat("pao", "#b8682a", rough=0.75, coat=0)
        miolo = mat("miolo", "#ffe2a8", rough=0.85, coat=0)
        for lado in (-1, 1):
            caixa(pai, (0.33 * lado, 0.0, topo + 0.45), (0.27, 0.09, 0.62), torr, rot=(0, -0.18 * lado, 0), bevel=0.12)
            caixa(pai, (0.33 * lado, -0.07, topo + 0.45), (0.21, 0.04, 0.54), miolo, rot=(0, -0.18 * lado, 0), bevel=0.1)
            # fenda
            caixa(pai, (0.33 * lado, 0.0, topo - 0.02), (0.3, 0.12, 0.05), preto, bevel=0.03)
        # alavanca
        caixa(pai, (1.0, -0.1, zc + 0.2), (0.12, 0.2, 0.08), mat("alav", "#ff5d5d", rough=0.2, coat=1), bevel=0.05)
    elif tipo == "tubarao":
        bar = mat("tub_barr", "#ffffff", rough=0.3)
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.6, radius2=0.0, depth=1.1)
        ob = bpy.context.object
        ob.location = (0, 0.25, topo + 0.32)
        ob.scale = (0.25, 1.0, 1.0)
        ob.rotation_euler = (math.radians(-18), 0, math.radians(45 * 0))
        ob.data.materials.append(corpo_m)
        suave(ob, 2)
        ob.parent = pai
        # sola de tênis vermelha
        caixa(pai, (0, 0, 0.12), (1.05, 0.98, 0.14), mat("sola", "#ff3b4a", rough=0.35, coat=0.8), bevel=0.12)
        caixa(pai, (0, 0, 0.02), (1.06, 0.99, 0.05), bar, bevel=0.04)
        # dentinhos
        for i in range(-2, 3):
            cone(pai, (i * 0.08, -ry * 0.9, zc - 0.2 * rz + 0.06), 0.035, 0.0, 0.08, bar, rot=(math.pi, 0, 0))
        # rabo
        cone(pai, (0, 0.95, zc - 0.1), 0.35, 0.05, 0.8, corpo_m, rot=(math.radians(-80), 0, 0), sub=1)
    elif tipo == "dragao":
        asa_m = mat("asa_drag", "#9b6bff", rough=0.3, coat=0.8, emis=0.25)
        for lado in (-1, 1):
            asa = vazio("asa", (0.75 * lado, 0.45, zc + 0.35))
            asa.parent = pai
            for k in range(3):
                ang = math.radians(15 + 28 * k) * lado
                esfera(asa, (math.sin(ang) * 0.75, 0.0, math.cos(ang) * 0.75), (0.32, 0.06, 0.8 - 0.12 * k), asa_m, rot=(0, ang, 0))
        chifre = mat("chifre", "#ffd36b", rough=0.25, coat=1)
        for lado in (-1, 1):
            cone(pai, (0.45 * lado, 0.05, topo - 0.05), 0.15, 0.0, 0.55, chifre, rot=(0, 0.35 * lado, 0), sub=1)
        # crista de cerdas (escova)
        cer = mat("cerda", "#7ef0ff", rough=0.4, emis=0.3)
        for i in range(5):
            cilindro(pai, (0, 0.1 + i * 0.18, topo - 0.05 - i * 0.06), 0.07, 0.4, cer, rot=(math.radians(-15 - i * 10), 0, 0), bevel=0.02, verts=12)
        cone(pai, (0, 0.95, zc - 0.2), 0.3, 0.05, 0.9, corpo_m, rot=(math.radians(-70), 0, 0), sub=1)
        # estrelinhas no corpo
        est = emissao("estrela", "#fff3a0", 8)
        for i in range(7):
            a, b = random.uniform(-1.2, 1.2), random.uniform(0.3, 1.5)
            esfera(pai, (0.9 * math.sin(a), 0.9 * math.cos(a) * 0.5 + 0.2, b), (0.04, 0.04, 0.04), est, sub=0)
    elif tipo == "rei":
        ouro = mat("ouro", "#ffc928", rough=0.15, metal=1.0, coat=0.5)
        cilindro(pai, (0, 0.05, topo + 0.05), 0.55, 0.35, ouro, bevel=0.06)
        for i in range(5):
            a = i / 5 * math.tau + math.pi / 2
            cone(pai, (0.5 * math.cos(a), 0.05 + 0.5 * math.sin(a), topo + 0.42), 0.14, 0.02, 0.45, ouro, sub=1)
            esfera(pai, (0.5 * math.cos(a), 0.05 + 0.5 * math.sin(a), topo + 0.66), (0.07, 0.07, 0.07), emissao("ponta", "#fff6c8", 6), sub=0)
        esfera(pai, (0, -0.5, topo + 0.08), (0.12, 0.06, 0.12), mat("rubi", "#ff2d6a", rough=0.05, coat=1, emis=1.2))
        # capa
        esfera(pai, (0, 0.55, zc - 0.05), (1.05, 0.35, 0.95), mat("capa", "#d6235a", rough=0.6, coat=0.1))
        # cetro
        cilindro(pai, (1.2, -0.2, zc + 0.1), 0.05, 1.5, ouro, rot=(0, 0.25, 0), bevel=0.01, verts=16)
        esfera(pai, (1.39, -0.2, zc + 0.85), (0.16, 0.16, 0.16), mat("gema", "#46d9ff", rough=0.05, coat=1, emis=2))
    elif tipo == "abacate":
        esfera(pai, (0, -ry * 0.62, zc - 0.25), (0.38, 0.32, 0.4), mat("caroco", "#8a4b25", rough=0.3, coat=1))
        faixa = mat("faixa", "#e8333f", rough=0.5, coat=0.2)
        bpy.ops.mesh.primitive_torus_add(major_radius=0.86, minor_radius=0.1, location=(0, 0, zc + 0.42))
        t = bpy.context.object
        t.scale = (1.0, 0.93, 1.0)
        t.data.materials.append(faixa)
        suave(t, 1)
        t.parent = pai
        for lado in (-1, 1):
            esfera(pai, (0.2 * lado, 0.92, zc + 0.3), (0.12, 0.3, 0.06), faixa, rot=(0.5, 0.4 * lado, 0))
    elif tipo == "pinguim":
        esfera(pai, (0, -0.95, zc), (0.18, 0.2, 0.12), mat("bico", "#ffb23f", rough=0.3, coat=1))
        # vulcão / lava no topo
        cone(pai, (0, 0, topo + 0.1), 0.6, 0.3, 0.5, mat("rocha", "#4b3a46", rough=0.7, coat=0), sub=0)
        esfera(pai, (0, 0, topo + 0.38), (0.3, 0.3, 0.1), emissao("lava", "#ff7a1a", 10))
    elif tipo == "unicornio":
        cone(pai, (0, -0.3, topo + 0.25), 0.16, 0.0, 0.8, mat("chifre_u", "#fff2a8", rough=0.2, coat=1, emis=0.5), rot=(-0.3, 0, 0), sub=1)
        cores = ["#ff5d8f", "#ffb03b", "#ffe75c", "#62e08a", "#4fb8ff", "#a77bff"]
        for i, c in enumerate(cores):
            esfera(pai, (0, 0.2 + i * 0.13, topo - 0.05 - i * 0.12), (0.22, 0.18, 0.22), mat("crina" + c, c, rough=0.4, coat=0.6, emis=0.3))
    return pai


def ovo(pos, esc, cor, cor2=None, rot=(0, 0, 0), brilho=0.6, arcoiris=False, zmax=9):
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=1)
    ob = bpy.context.object
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    for v in bm.verts:
        z = v.co.z
        f = 1 - 0.22 * max(z, 0)
        v.co.x *= f
        v.co.y *= f
        v.co.z *= 1.28
    bm.to_mesh(ob.data)
    bm.free()
    ob.location = pos
    ob.scale = (esc, esc, esc)
    ob.rotation_euler = rot
    suave(ob, 1)
    m = bpy.data.materials.new("ovo")
    m.use_nodes = True
    nt = m.node_tree
    p = nt.nodes["Principled BSDF"]
    p.inputs["Roughness"].default_value = 0.08
    p.inputs["Coat Weight"].default_value = 1.0
    p.inputs["Transmission Weight"].default_value = 0.35
    p.inputs["Subsurface Weight"].default_value = 0.3
    if arcoiris:
        tc = nt.nodes.new("ShaderNodeTexCoord")
        grad = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(tc.outputs["Object"], grad.inputs[0])
        mp = nt.nodes.new("ShaderNodeMapRange")
        mp.inputs[1].default_value = -1.2
        mp.inputs[2].default_value = 1.2
        nt.links.new(grad.outputs[2], mp.inputs[0])
        cr = nt.nodes.new("ShaderNodeValToRGB")
        el = cr.color_ramp.elements
        cores = ["#a77bff", "#4fb8ff", "#62e08a", "#ffe75c", "#ffb03b", "#ff5d8f"]
        el[0].color = hexc(cores[0])
        el[1].color = hexc(cores[-1])
        for i, c in enumerate(cores[1:-1], 1):
            e = el.new(i / (len(cores) - 1))
            e.color = hexc(c)
        nt.links.new(mp.outputs[0], cr.inputs[0])
        nt.links.new(cr.outputs[0], p.inputs["Base Color"])
        nt.links.new(cr.outputs[0], p.inputs["Emission Color"])
    else:
        p.inputs["Base Color"].default_value = hexc(cor)
        p.inputs["Emission Color"].default_value = hexc(cor)
    p.inputs["Emission Strength"].default_value = brilho
    ob.data.materials.append(m)
    # pintinhas
    pm = mat("pinta_" + (cor2 or "#ffffff"), cor2 or "#ffffff", rough=0.2, coat=1, emis=0.4)
    for (a, z, s) in [(-0.5, 0.3, 0.2), (0.6, -0.2, 0.26), (0.1, -0.7, 0.16), (-0.9, -0.5, 0.15), (0.7, 0.7, 0.13)]:
        if z > zmax:
            continue
        x, y = math.sin(a), -math.cos(a)
        r = math.sqrt(max(1 - z * z / 1.6, 0.05))
        esfera(ob, (x * r * 0.97, y * r * 0.97, z * 1.0), (s, s * 0.35, s), pm, rot=(0, 0, a))
    return ob


def moeda(pos, esc=0.35, rot=(1.2, 0, 0.3)):
    ouro = mat("moeda", "#ffc81e", rough=0.22, metal=0.55, coat=0.8, emis=0.35)
    ob = cilindro(None, pos, esc, esc * 0.22, ouro, rot=rot, bevel=esc * 0.08)
    bpy.ops.mesh.primitive_torus_add(major_radius=esc * 0.7, minor_radius=esc * 0.07, location=(0, 0, esc * 0.11))
    t = bpy.context.object
    t.data.materials.append(mat("moeda2", "#fff0a0", rough=0.2, metal=0.5, emis=0.5))
    t.parent = ob
    return ob


def brilhinho(pos, s=0.15, cor="#ffffff"):
    m = emissao("bri_" + cor, cor, 12)
    pai = vazio("bri", pos, s)
    for r in [(0, 0, 0), (0, 0, math.pi / 2)]:
        bpy.ops.mesh.primitive_cone_add(vertices=4, radius1=0.25, radius2=0, depth=2)
        ob = bpy.context.object
        ob.rotation_euler = (0, 0, 0) if r[2] == 0 else (0, math.pi / 2, 0)
        ob.scale = (1, 0.3, 1)
        ob.data.materials.append(m)
        ob.parent = pai
    return pai


def avatar(pos, rotz=0, camisa="#2f7bff", calca="#2b2d42", pele="#ffd9a8", correndo=True, bracos_cima=False):
    """Bonequinho genérico de blocos (jogador)."""
    pai = vazio("avatar", pos, 1.0, rotz)
    pm = mat("pele", pele, rough=0.4, coat=0.3)
    caixa(pai, (0, 0, 2.95), (0.5, 0.5, 0.5), pm, bevel=0.18)
    # rosto do avatar
    esc = mat("escuro", ESCURO)
    for lado in (-1, 1):
        esfera(pai, (0.18 * lado, -0.5, 3.05), (0.07, 0.03, 0.11), esc)
    # sorriso em meia-lua
    vs = [(0, 0, 0)] + [(0.2 * math.cos(math.pi + k / 16 * math.pi), 0, 0.16 * math.sin(math.pi + k / 16 * math.pi)) for k in range(17)]
    me = bpy.data.meshes.new("sorriso")
    me.from_pydata(vs, [], [(0, k, k + 1) for k in range(1, 17)])
    sor = bpy.data.objects.new("sorriso", me)
    bpy.context.collection.objects.link(sor)
    sor.location = (0, -0.51, 2.86)
    sor.data.materials.append(mat("boca", "#5a1230", rough=0.4))
    sor.parent = pai
    caixa(pai, (0, 0, 3.48), (0.52, 0.52, 0.12), mat("cabelo", "#3b2414", rough=0.6), bevel=0.08)
    caixa(pai, (0, 0, 1.95), (0.6, 0.32, 0.55), mat("camisa_" + camisa, camisa, rough=0.5, coat=0.2), bevel=0.08)
    ang_b = -2.6 if bracos_cima else 0.9
    for lado in (-1, 1):
        b = vazio("braco", (0.82 * lado, 0, 2.4))
        b.parent = pai
        b.rotation_euler = (ang_b * (1 if bracos_cima else lado), 0, 0)
        caixa(b, (0, 0, -0.5), (0.22, 0.22, 0.55), pm, bevel=0.07)
        p = vazio("perna", (0.28 * lado, 0, 1.4))
        p.parent = pai
        p.rotation_euler = ((0.7 * lado) if correndo else 0, 0, 0)
        caixa(p, (0, 0, -0.65), (0.27, 0.27, 0.68), mat("calca", calca, rough=0.5), bevel=0.07)
    return pai


# ---------------- cenário ----------------
def ceu(c_topo="#59b7ff", c_baixo="#c9f0ff", forca=1.0):
    w = bpy.data.worlds.new("ceu")
    sc.world = w
    w.use_nodes = True
    nt = w.node_tree
    bg = nt.nodes["Background"]
    tc = nt.nodes.new("ShaderNodeTexCoord")
    sep = nt.nodes.new("ShaderNodeSeparateXYZ")
    nt.links.new(tc.outputs["Generated"], sep.inputs[0])
    cr = nt.nodes.new("ShaderNodeValToRGB")
    cr.color_ramp.elements[0].position = 0.45
    cr.color_ramp.elements[0].color = hexc(c_baixo)
    cr.color_ramp.elements[1].position = 0.75
    cr.color_ramp.elements[1].color = hexc(c_topo)
    nt.links.new(sep.outputs[2], cr.inputs[0])
    nt.links.new(cr.outputs[0], bg.inputs[0])
    bg.inputs[1].default_value = forca


def luzes(sol=3.5, ang=(50, 10, -35), rim="#ffe6a8", rimf=900, fill="#bfe3ff"):
    bpy.ops.object.light_add(type="SUN", rotation=tuple(math.radians(a) for a in ang))
    s = bpy.context.object
    s.data.energy = sol
    s.data.angle = math.radians(8)
    s.data.color = hexc("#fff3dc")[:3]
    bpy.ops.object.light_add(type="AREA", location=(4, 6, 6))
    r = bpy.context.object
    r.data.energy = rimf
    r.data.size = 5
    r.data.color = hexc(rim)[:3]
    r.rotation_euler = (Vector((0, 0, 1)) - r.location).to_track_quat("-Z", "Y").to_euler()
    bpy.ops.object.light_add(type="AREA", location=(-3, -9, 4))
    f = bpy.context.object
    f.data.energy = 600
    f.data.size = 8
    f.data.color = hexc(fill)[:3]
    f.rotation_euler = (Vector((0, 0, 1)) - f.location).to_track_quat("-Z", "Y").to_euler()


def chao(cor="#5fd35a", raio=30):
    bpy.ops.mesh.primitive_circle_add(vertices=96, radius=raio, fill_type="NGON")
    ob = bpy.context.object
    ob.data.materials.append(mat("grama", cor, rough=0.7, coat=0.1))
    return ob


def ilha(pos, r, cor="#5fd35a", terra="#b9733f"):
    cilindro(None, (pos[0], pos[1], pos[2] - 0.35), r, 0.7, mat("grama2", cor, rough=0.6, coat=0.2), bevel=0.25, verts=64)
    cone(None, (pos[0], pos[1], pos[2] - 1.9), r * 0.95, r * 0.25, 2.4, mat("terra", terra, rough=0.8, coat=0), verts=10)


def nuvem(pos, s=1.0):
    m = mat("nuvem", "#ffffff", rough=0.9, coat=0, emis=0.35)
    for dx, dz, r in [(0, 0, 1), (1.1, -0.2, 0.75), (-1.1, -0.25, 0.7), (0.5, 0.5, 0.7), (-0.5, 0.45, 0.6)]:
        esfera(None, (pos[0] + dx * s, pos[1], pos[2] + dz * s), (r * s, r * s * 0.8, r * s), m)


def raios_fundo(centro, raio, n, c1, c2, forca=1.6, y=0):
    m1, m2 = emissao("r1", c1, forca), emissao("r2", c2, forca)
    for i in range(n):
        a0 = i / n * math.tau
        a1 = (i + 1) / n * math.tau
        verts = [(centro[0], y, centro[1]), (centro[0] + raio * math.cos(a0), y, centro[1] + raio * math.sin(a0)),
                 (centro[0] + raio * math.cos(a1), y, centro[1] + raio * math.sin(a1))]
        me = bpy.data.meshes.new("raio")
        me.from_pydata(verts, [], [(0, 1, 2)])
        ob = bpy.data.objects.new("raio", me)
        bpy.context.collection.objects.link(ob)
        ob.data.materials.append(m1 if i % 2 == 0 else m2)


def camera(pos, alvo, lente=50, res=(1920, 1080)):
    bpy.ops.object.camera_add(location=pos)
    c = bpy.context.object
    c.data.lens = lente
    c.rotation_euler = (Vector(alvo) - Vector(pos)).to_track_quat("-Z", "Y").to_euler()
    sc.camera = c
    sc.render.resolution_x, sc.render.resolution_y = res
    sc.render.resolution_percentage = 100
    return c


def anel_brilho(pos, r, cor, forca=6, esp=0.06, rot=(math.pi / 2, 0, 0)):
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=esp, location=pos, rotation=rot, major_segments=96)
    t = bpy.context.object
    t.data.materials.append(emissao("anel" + cor, cor, forca))
    return t


# ---------------- cenas ----------------
def cena_icone():
    ceu("#ff4fa3", "#ffb347", 1.0)
    raios_fundo((0, 1.6), 30, 28, "#ffcf3a", "#ff8a2a", 1.3, y=8)
    luzes(sol=3.0, rimf=1500, rim="#ffffff")
    # ovo quebrado: casca de baixo
    o = ovo((0, 0, 0.2), 1.3, "#ffd23a", "#ffffff", brilho=0.9, arcoiris=True, zmax=0.0)
    # corta a parte de cima do ovo com bool
    bpy.ops.mesh.primitive_cube_add(size=2, location=(0, 0, 1.75))
    corte = bpy.context.object
    corte.scale = (3, 3, 1.2)
    bm = bmesh.new()
    bm.from_mesh(corte.data)
    for v in bm.verts:
        if v.co.z < 0:
            v.co.z += 0.0
    bm.to_mesh(corte.data)
    bm.free()
    bo = o.modifiers.new("corte", "BOOLEAN")
    bo.object = corte
    bo.operation = "DIFFERENCE"
    corte.hide_render = True
    # pontas da casca (zigue-zague)
    casca = o.data.materials[0]
    for i in range(10):
        a = i / 10 * math.tau
        cone(None, (1.05 * math.cos(a), 1.05 * math.sin(a), 0.72), 0.3, 0.0, 0.5, casca, rot=(0, 0, a), verts=4)
    m = mistureba("drag", (0, 0, 0.35), 1.55, "#8a5cff", "#d9c6ff", "#ffd23a", "dragao", humor="uau")
    for p in [(-2.1, -0.6, 2.9), (2.0, -0.5, 3.2), (-2.3, -0.3, 0.6), (2.3, -0.6, 1.0), (1.5, -1.2, 3.9)]:
        moeda(p, 0.42, rot=(random.uniform(0.6, 1.8), random.uniform(-0.6, 0.6), random.uniform(0, 3)))
    for p in [(-1.6, -1.0, 4.0), (2.6, -0.8, 2.3), (-2.6, -0.5, 1.9), (0.0, -1.5, 4.4)]:
        brilhinho(p, 0.28)
    camera((0, -9.5, 2.6), (0, 0, 1.55), lente=46, res=(1024, 1024))


def cena_capa1():
    """Fuga com o ovo: jogador correndo com ovo arco-íris, Misturebas atrás."""
    ceu("#3aa6ff", "#bdf0ff", 1.1)
    luzes(sol=4.0, ang=(45, 0, -40), rimf=1200)
    chao("#63d65c", 60)
    # caminho
    cilindro(None, (0, 6, 0.01), 3.0, 0.02, mat("caminho", "#f2d38a", rough=0.8, coat=0), bevel=0.0, verts=64)
    for x, y, s in [(-14, 30, 3.2), (12, 34, 3.8), (-3, 40, 2.6), (22, 26, 2.8)]:
        nuvem((x, y, 11 + s), s)
    # morros
    for x, y, r, c in [(-18, 30, 10, "#4cc45a"), (16, 34, 12, "#56cc63"), (0, 42, 14, "#45b956")]:
        esfera(None, (x, y, -r * 0.55), (r, r * 0.8, r), mat("morro" + c, c, rough=0.7, coat=0.1))
    # bases ao fundo (pilares coloridos)
    for x, c in [(-9, "#ff5d8f"), (-4.5, "#ffb03b"), (5, "#4fb8ff"), (9.5, "#a77bff")]:
        caixa(None, (x, 20, 0.8), (1.6, 1.6, 0.8), mat("base" + c, c, rough=0.4, coat=0.5), bevel=0.2)
        caixa(None, (x, 20, 2.0), (1.0, 1.0, 0.4), mat("baseb", "#ffffff", rough=0.4), bevel=0.15)
    # ovos espalhados no campo
    for x, y, c in [(-6, 9, "#4fb8ff"), (6.5, 10, "#ff7ab8"), (-3.6, 13, "#ffd23a"), (3.5, 14, "#62e08a"), (8.5, 6, "#a77bff"), (-8.5, 5, "#ffb03b")]:
        ovo((x, y, 0.9), 0.75, c, rot=(0.1, 0.2, random.uniform(-0.3, 0.3)))
    # jogador
    av = avatar((2.8, -0.5, 0), rotz=-25, bracos_cima=True)
    ovo((2.8, -0.5, 4.6), 1.05, "#ffffff", rot=(0, 0.2, 0), brilho=1.2, arcoiris=True)
    anel_brilho((2.8, -0.5, 4.6), 1.55, "#fff3a0", 3, 0.03, rot=(math.radians(70), 0, 0.4))
    # Misturebas correndo atrás
    mistureba("chal", (5.6, 2.2, 0), 1.3, "#5cc46a", "#d8f5c7", "#2e8b57", "chaleira", rotz=-30, humor="bravo")
    mistureba("torr", (-0.4, 1.6, 0), 1.25, "#cfd5e4", "#ffffff", "#ff5d8f", "torradeira", rotz=25, humor="bravo")
    mistureba("tub", (-3.6, 4.2, 0), 1.15, "#6fa8dc", "#ffffff", "#1f4e8c", "tubarao", rotz=10, humor="bravo")
    for p in [(0.6, -2.0, 1.2), (4.6, -2.4, 0.9), (1.6, -1.2, 5.9), (3.8, -1.3, 5.6)]:
        moeda(p, 0.3, rot=(random.uniform(0.6, 1.8), 0, random.uniform(0, 3)))
    for p in [(4.0, -1.5, 4.0), (1.2, -1.4, 4.9), (5.6, -1.0, 6.0)]:
        brilhinho(p, 0.25)
    camera((0.2, -12.5, 3.0), (0.2, 2, 2.6), lente=30)


def cena_capa2():
    """Fusão: duas Misturebas entrando num portal e saindo uma rara."""
    ceu("#5b2bb8", "#d6a8ff", 1.0)
    luzes(sol=2.5, ang=(55, 0, 20), rim="#ffb3f0", rimf=1500, fill="#b7a8ff")
    ilha((0, 2, 0), 9, "#7be07a")
    raios_fundo((0, 4.5), 40, 32, "#b98cff", "#8a5cff", 0.9, y=14)
    # portal
    for r, c, f in [(2.6, "#ff7ae0", 8), (2.3, "#7ae9ff", 8), (2.0, "#fff3a0", 6)]:
        anel_brilho((0, 4.5, 3.4), r, c, f, 0.09)
    bpy.ops.mesh.primitive_circle_add(vertices=64, radius=2.0, fill_type="NGON", location=(0, 4.55, 3.4), rotation=(math.pi / 2, 0, 0))
    d = bpy.context.object
    d.data.materials.append(emissao("disco", "#d7b8ff", 2.5))
    mistureba("chal", (-4.6, 1.8, 0), 1.0, "#5cc46a", "#d8f5c7", "#2e8b57", "chaleira", rotz=35, humor="feliz")
    mistureba("aba", (4.6, 1.8, 0), 1.0, "#6fbf3a", "#e6f7a8", "#3f6b1a", "abacate", rotz=-35, humor="feliz")
    mistureba("rei", (0, 1.2, 0.2), 1.45, "#ffcf3a", "#fff1b0", "#d6235a", "rei", humor="uau")
    anel_brilho((0, 1.2, 0.12), 1.9, "#fff3a0", 6, 0.06, rot=(0, 0, 0))
    for p in [(-2.6, -1.0, 3.2), (2.8, -1.0, 3.6), (-1.5, -2, 5.2), (1.8, -1.6, 5.0), (0, -2, 6.0)]:
        brilhinho(p, 0.3, random.choice(["#ffffff", "#fff3a0", "#ffc2f2"]))
    for x, y, s in [(-14, 20, 2.6), (13, 22, 3.0)]:
        nuvem((x, y, 9), s)
    camera((0, -12, 3.6), (0, 2, 2.8), lente=35)


def cena_capa3():
    """Vitrine de raras em pedestais, cada uma com brilho de raridade."""
    ceu("#0f1a4a", "#4a3aa8", 0.9)
    luzes(sol=2.0, ang=(55, 0, 0), rim="#9fd8ff", rimf=1800, fill="#8f7bff")
    chao("#2b2f6b", 60)
    lista = [
        (-6.0, "#5cc46a", "#d8f5c7", "#2e8b57", "chaleira", "#bfbfbf", 0.9),
        (-3.0, "#6fbf3a", "#e6f7a8", "#3f6b1a", "abacate", "#4fb8ff", 1.0),
        (0.0, "#8a5cff", "#d9c6ff", "#ffd23a", "dragao", "#ff4f7a", 1.35),
        (3.0, "#ffcf3a", "#fff1b0", "#d6235a", "rei", "#3fffd0", 1.15),
        (6.0, "#ffffff", "#ffe3f5", "#a77bff", "unicornio", "#ffb23f", 1.0),
    ]
    for x, c, b, i, t, aura, s in lista:
        y = 2 + abs(x) * 0.15
        h = 0.9 if x == 0 else 0.6
        cilindro(None, (x, y, h / 2), 1.25 * s, h, mat("ped", "#e9e6ff", rough=0.25, coat=0.8), bevel=0.12)
        anel_brilho((x, y, h + 0.02), 1.3 * s, aura, 10, 0.05, rot=(0, 0, 0))
        bpy.ops.mesh.primitive_cone_add(vertices=48, radius1=1.25 * s, radius2=1.7 * s, depth=5, location=(x, y, h + 2.5), end_fill_type="NOTHING")
        feixe = bpy.context.object
        fm = bpy.data.materials.new("feixe")
        fm.use_nodes = True
        nt = fm.node_tree
        nt.nodes.clear()
        e = nt.nodes.new("ShaderNodeEmission")
        e.inputs[0].default_value = hexc(aura)
        e.inputs[1].default_value = 1.2
        tr = nt.nodes.new("ShaderNodeBsdfTransparent")
        mx = nt.nodes.new("ShaderNodeMixShader")
        tc = nt.nodes.new("ShaderNodeTexCoord")
        sep = nt.nodes.new("ShaderNodeSeparateXYZ")
        nt.links.new(tc.outputs["Generated"], sep.inputs[0])
        cr = nt.nodes.new("ShaderNodeValToRGB")
        cr.color_ramp.elements[0].color = (0.8, 0.8, 0.8, 1)
        cr.color_ramp.elements[1].color = (1, 1, 1, 1)
        nt.links.new(sep.outputs[2], cr.inputs[0])
        nt.links.new(cr.outputs[0], mx.inputs[0])
        nt.links.new(e.outputs[0], mx.inputs[1])
        nt.links.new(tr.outputs[0], mx.inputs[2])
        o = nt.nodes.new("ShaderNodeOutputMaterial")
        nt.links.new(mx.outputs[0], o.inputs[0])
        feixe.data.materials.append(fm)
        mistureba(t, (x, y, h), s, c, b, i, t, rotz=-x * 3, humor="uau" if x == 0 else "feliz")
    for k in range(40):
        brilhinho((random.uniform(-9, 9), random.uniform(4, 12), random.uniform(3, 9)), random.uniform(0.08, 0.2), random.choice(["#ffffff", "#fff3a0", "#bfe9ff"]))
    camera((0, -11, 3.4), (0, 2.5, 2.0), lente=32)


def cena_capa4():
    """Roubo na base: ladrão fugindo com a Mistureba e preso numa bolha."""
    ceu("#ff8a4a", "#ffd88a", 1.0)
    luzes(sol=3.5, ang=(40, 0, 60), rim="#fff0c8", rimf=1300, fill="#ffd0a8")
    chao("#63d65c", 60)
    # base ao fundo com piso rosa, cerca e Misturebas
    cilindro(None, (-1.5, 9, 0.1), 6.5, 0.2, mat("piso", "#ff7ab8", rough=0.4, coat=0.5), bevel=0.08, verts=64)
    for k in range(22):
        a = k / 22 * math.tau
        if abs(math.sin(a) + 1) < 0.25:
            continue
        caixa(None, (-1.5 + 6.5 * math.cos(a), 9 + 6.5 * math.sin(a), 0.7), (0.18, 0.18, 0.6), mat("cerca", "#ffffff", rough=0.4), bevel=0.08)
    mistureba("b1", (-5.0, 9.5, 0.2), 1.0, "#ff9bd0", "#ffe6f3", "#d6235a", "unicornio", rotz=10, humor="uau")
    mistureba("b2", (-2.2, 11, 0.2), 1.0, "#6fbf3a", "#e6f7a8", "#3f6b1a", "abacate", rotz=-5, humor="uau")
    mistureba("b3", (0.8, 10.5, 0.2), 1.0, "#ffcf3a", "#fff1b0", "#d6235a", "rei", rotz=-15, humor="uau")
    # ladrão carregando o dragão, preso na bolha
    avatar((2.4, 0.6, 0), rotz=-35, camisa="#ff3b4a", bracos_cima=True)
    mistureba("rouba", (2.4, 0.6, 3.65), 0.8, "#8a5cff", "#d9c6ff", "#ffd23a", "dragao", rotz=-35, humor="uau")
    bpy.ops.mesh.primitive_uv_sphere_add(segments=64, ring_count=32, radius=2.9, location=(2.4, 0.6, 2.75))
    b = bpy.context.object
    suave(b, 0)
    bm_ = bpy.data.materials.new("bolha")
    bm_.use_nodes = True
    p = bm_.node_tree.nodes["Principled BSDF"]
    p.inputs["Base Color"].default_value = hexc("#d8fbff")
    p.inputs["Roughness"].default_value = 0.02
    p.inputs["Transmission Weight"].default_value = 1.0
    p.inputs["IOR"].default_value = 1.03
    p.inputs["Thin Film Thickness"].default_value = 450
    p.inputs["Emission Color"].default_value = hexc("#7ae9ff")
    p.inputs["Emission Strength"].default_value = 0.08
    b.data.materials.append(bm_)
    # dono soltando a bolha (braços para frente)
    av = avatar((-3.6, -0.4, 0), rotz=-75, camisa="#2f7bff", correndo=False)
    for ch in av.children:
        if ch.name.startswith("braco"):
            ch.rotation_euler = (-1.5, 0, 0)
    for k in range(6):
        t = (k + 1) / 7
        r = 0.12 + 0.12 * k
        bpy.ops.mesh.primitive_uv_sphere_add(segments=24, ring_count=12, radius=r, location=(-2.6 + 4.2 * t, -0.2 + 0.6 * t, 2.2 + 0.5 * t))
        bb = bpy.context.object
        suave(bb, 0)
        bb.data.materials.append(bm_)
    for p_ in [(0.4, -1.8, 4.9), (4.9, -1.2, 5.2), (0.2, -1.8, 1.6), (5.2, -1.6, 1.8)]:
        brilhinho(p_, 0.3, "#e6fbff")
    for x, y, s in [(-14, 25, 3.0), (14, 28, 3.4)]:
        nuvem((x, y, 10), s)
    camera((0.6, -12.5, 3.0), (0.4, 3.0, 2.6), lente=30)


{"icone": cena_icone, "capa1": cena_capa1, "capa2": cena_capa2, "capa3": cena_capa3, "capa4": cena_capa4}[CENA]()
sc.render.filepath = SAIDA
bpy.ops.render.render(write_still=True)
print("RENDER OK", SAIDA)
