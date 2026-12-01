#!/usr/bin/env python3
"""Transforma um GLB cru do Neural4D em asset de jogo.

MEDIDO em 2026-08-26: `neural4d_3d.py text --quality standard` devolveu uma
árvore com **346 232 vértices, 499 975 faces e duas texturas 4096x4096**, num
GLB de 20,3 MB. A floresta inteira do jogo tem ~700 mil triângulos, então uma
única árvore dessas estoura a cena.

A API **não** aceita orçamento baixo na origem: `faceNum` para `mesh_quality=high`
tem de ficar entre 500000 e 1000000. Logo a redução acontece aqui, depois — o
que corrige a regra que o plano trazia antes.

Uso:
  blender --background --python preparar_asset.py -- \\
      --entrada bruto.glb --saida jogo.glb --faces 2500 --textura 512
"""
import argparse
import json
import os
import sys

import bpy


def argumentos():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--entrada", required=True)
    p.add_argument("--saida", required=True)
    p.add_argument("--faces", type=int, default=2500,
                   help="orçamento de faces do asset final")
    p.add_argument("--textura", type=int, default=512,
                   help="lado máximo das texturas")
    p.add_argument("--altura", type=float, default=0.0,
                   help="normaliza a altura em metros (0 = não mexe)")
    p.add_argument("--relatorio", default="")
    p.add_argument("--sem-base", action="store_true",
                   help="remove pedestal de estatueta antes de tudo")
    return p.parse_args(argv)


def cena_nova():
    bpy.ops.wm.read_homefile(use_empty=True)


def medir():
    malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    texturas = {}
    for img in bpy.data.images:
        if img.size[0] > 0:
            texturas[img.name] = list(img.size)
    return {
        "objetos": len(malhas),
        "nomes": [o.name for o in malhas],
        "vertices": sum(len(o.data.vertices) for o in malhas),
        "faces": sum(len(o.data.polygons) for o in malhas),
        "texturas": texturas,
    }


def _colapsar(o, razao, nome):
    mod = o.modifiers.new(name=nome, type="DECIMATE")
    mod.decimate_type = "COLLAPSE"
    mod.ratio = max(min(razao, 1.0), 0.001)
    bpy.context.view_layer.objects.active = o
    bpy.ops.object.modifier_apply(modifier=mod.name)


def decimar(alvo_total: int, passes: int = 4, tolerancia: float = 0.2):
    """Orçamento de faces, distribuído por objeto e aplicado em passadas.

    MEDIDO em 2026-08-26: uma passada só de COLLAPSE **não alcança** o alvo em
    malha cheia de ilhas soltas — o arbusto pedia 3 000 faces e parava em 7 017,
    igual ao resultado de 5 000.

    Repetir a passada ajuda pouco: quatro passadas levaram 7 017 para 6 670.
    A causa é geométrica, não do script: aquele arbusto é feito de ~1 600 folhas
    separadas, e uma folha (quad) **não colapsa abaixo de 2 triângulos**. Ou
    seja, existe um **piso** de faces igual a 2 × número de ilhas.

    Consequência prática: quando o alvo fica abaixo do piso, o caminho não é
    insistir na decimação — é **gerar de novo** pedindo forma sólida em vez de
    folha solta, ou apertar a distância de sumiço da peça.
    """
    for tentativa in range(passes):
        malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
        total = sum(len(o.data.polygons) for o in malhas)
        if total == 0 or total <= alvo_total * (1.0 + tolerancia):
            return
        for o in malhas:
            faces = len(o.data.polygons)
            if faces < 32:
                continue
            cota = max(int(alvo_total * faces / total), 24)
            _colapsar(o, cota / faces, "Orcamento%d" % tentativa)


def remover_base(fatias: int = 48, queda: float = 0.55,
                 altura_max_rel: float = 0.22) -> dict:
    """Corta a base de estatueta que o Meshy cola sob o personagem.

    MEDIDO em 2026-08-26: separar por peça solta **não** acha o pedestal — a
    malha do Meshy vem fragmentada (726 pedaços na elfa arqueira) e o disco
    também está picado. A primeira versão desta função removeu um caco chato de
    0 mm em vez do pedestal.

    O que descreve um pedestal é a **silhueta por altura**: perto do chão o raio
    é grande e cai de repente quando começam os pés. Então o corte é por fatia:
    mede o raio máximo em cada fatia de Z, acha onde ele despenca, e apaga tudo
    abaixo.
    """
    import bmesh
    malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not malhas:
        return {"removida": False, "motivo": "sem malha"}

    zs = [(o.matrix_world @ type(o.location)(c))[2]
          for o in malhas for c in o.bound_box]
    z_min, z_max = min(zs), max(zs)
    altura = z_max - z_min
    if altura < 1e-6:
        return {"removida": False, "motivo": "altura nula"}

    centro_x = sum((o.matrix_world @ type(o.location)(c))[0]
                   for o in malhas for c in o.bound_box) / (len(malhas) * 8)
    centro_y = sum((o.matrix_world @ type(o.location)(c))[1]
                   for o in malhas for c in o.bound_box) / (len(malhas) * 8)

    raio = [0.0] * fatias
    for o in malhas:
        mw = o.matrix_world
        for v in o.data.vertices:
            p = mw @ v.co
            k = min(int((p[2] - z_min) / altura * fatias), fatias - 1)
            d = ((p[0] - centro_x) ** 2 + (p[1] - centro_y) ** 2) ** 0.5
            if d > raio[k]:
                raio[k] = d

    raio_base = max(raio[:2]) if fatias >= 2 else raio[0]
    limite = int(fatias * altura_max_rel)
    corte = -1
    for k in range(1, max(limite, 2)):
        if raio[k] < raio_base * queda:
            corte = k
            break
    if corte < 0 or raio_base <= 0.0:
        return {"removida": False, "motivo": "silhueta sem degrau de pedestal",
                "raio_base": round(raio_base, 4)}

    z_corte = z_min + altura * (corte / fatias)
    apagados = 0
    for o in malhas:
        bm = bmesh.new()
        bm.from_mesh(o.data)
        mw = o.matrix_world
        alvo = [v for v in bm.verts if (mw @ v.co)[2] < z_corte]
        apagados += len(alvo)
        bmesh.ops.delete(bm, geom=alvo, context="VERTS")
        bm.to_mesh(o.data)
        bm.free()
        o.data.update()
    return {"removida": True, "z_corte_rel": round(corte / fatias, 4),
            "vertices_apagados": apagados,
            "raio_base": round(raio_base, 4),
            "raio_apos_corte": round(raio[corte], 4)}


def encolher_texturas(lado: int):
    for img in bpy.data.images:
        if img.size[0] > lado or img.size[1] > lado:
            img.scale(min(img.size[0], lado), min(img.size[1], lado))


def tem_armadura() -> bool:
    return any(o.type == "ARMATURE" for o in bpy.context.scene.objects)


def normalizar_altura(alvo: float):
    """Escala o conjunto para `alvo` metros de altura e apoia no chão.

    NÃO mexe em personagem rigado: escalar só as malhas quebraria o vínculo com
    a armadura. Para personagem, quem normaliza a altura é o `ModelLib` em tempo
    de jogo, que aplica a escala na raiz inteira.
    """
    if alvo <= 0.0:
        return
    if tem_armadura():
        print("AVISO: modelo rigado — altura NAO normalizada aqui")
        return
    malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
    if not malhas:
        return
    minimo = [1e9, 1e9, 1e9]
    maximo = [-1e9, -1e9, -1e9]
    for o in malhas:
        for canto in o.bound_box:
            p = o.matrix_world @ type(o.location)(canto)
            for i in range(3):
                minimo[i] = min(minimo[i], p[i])
                maximo[i] = max(maximo[i], p[i])
    altura = maximo[2] - minimo[2]
    if altura < 1e-6:
        return
    fator = alvo / altura
    for o in malhas:
        o.scale = tuple(s * fator for s in o.scale)
        o.location = tuple(l * fator for l in o.location)
    bpy.context.view_layer.update()
    # apoia no chão em Z=0
    novo_min = min((o.matrix_world @ type(o.location)(c))[2]
                   for o in malhas for c in o.bound_box)
    for o in malhas:
        o.location.z -= novo_min


def main() -> int:
    a = argumentos()
    cena_nova()
    bpy.ops.import_scene.gltf(filepath=a.entrada)
    antes = medir()
    antes["bytes"] = os.path.getsize(a.entrada)
    antes["armaduras"] = len([o for o in bpy.context.scene.objects
                              if o.type == "ARMATURE"])
    antes["acoes"] = len(bpy.data.actions)

    base = {"removida": False}
    if a.sem_base:
        base = remover_base()
    decimar(a.faces)
    encolher_texturas(a.textura)
    normalizar_altura(a.altura)

    os.makedirs(os.path.dirname(a.saida) or ".", exist_ok=True)
    rigado = tem_armadura()
    bpy.ops.export_scene.gltf(
        filepath=a.saida,
        export_format="GLB",
        export_image_format="JPEG",
        export_jpeg_quality=82,
        export_yup=True,
        # `export_apply` congela modificadores e destrói o vínculo de skin.
        export_apply=not rigado,
        export_animations=True,
        export_skins=True,
    )
    depois = medir()
    depois["bytes"] = os.path.getsize(a.saida)
    depois["armaduras"] = len([o for o in bpy.context.scene.objects
                               if o.type == "ARMATURE"])
    depois["acoes"] = len(bpy.data.actions)

    registro = {
        "operation": "preparar_asset_neural4d",
        "entrada": a.entrada,
        "saida": a.saida,
        "orcamento_faces": a.faces,
        "lado_textura": a.textura,
        "altura_alvo_m": a.altura,
        "base_removida": base,
        "antes": antes,
        "depois": depois,
        "reducao_faces_pct": round(
            100.0 * (1.0 - depois["faces"] / max(antes["faces"], 1)), 2),
        "reducao_bytes_pct": round(
            100.0 * (1.0 - depois["bytes"] / max(antes["bytes"], 1)), 2),
    }
    print("RELATORIO_JSON " + json.dumps(registro, ensure_ascii=False))
    if a.relatorio:
        with open(a.relatorio, "w", encoding="utf-8") as f:
            json.dump(registro, f, ensure_ascii=False, indent=2)
    return 0


if __name__ == "__main__":
    sys.exit(main())
