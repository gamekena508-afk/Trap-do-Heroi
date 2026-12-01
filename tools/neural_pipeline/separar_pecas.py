"""Mede e separa peças soltas de um GLB de personagem.

Ordem do Pai, 2026-08-26: personagem tem de vir com peças separadas para animar
sem bugar. O Meshy entrega **malha única** (medido: 1 nó, 1 primitiva), então a
separação é etapa daqui.

Regra que sai da medição: o que estiver geometricamente solto vira objeto
próprio; o que estiver fundido no corpo continua fundido e é REPORTADO, para
virar acessório gerado à parte em vez de mentira de separação.
"""
import argparse, json, os, sys
import bpy

def args():
    argv = sys.argv[sys.argv.index("--") + 1:] if "--" in sys.argv else []
    p = argparse.ArgumentParser()
    p.add_argument("--entrada", required=True)
    p.add_argument("--saida", default="")
    p.add_argument("--relatorio", default="")
    p.add_argument("--min-faces", type=int, default=40,
                   help="peça menor que isso é ruído, volta para o corpo")
    return p.parse_args(argv)

a = args()
bpy.ops.wm.read_homefile(use_empty=True)
bpy.ops.import_scene.gltf(filepath=a.entrada)
malhas = [o for o in bpy.context.scene.objects if o.type == "MESH"]
antes = {
    "objetos": len(malhas),
    "faces": sum(len(o.data.polygons) for o in malhas),
    "vertices": sum(len(o.data.vertices) for o in malhas),
}

for o in malhas:
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")

pecas = []
for o in [x for x in bpy.context.scene.objects if x.type == "MESH"]:
    pecas.append({
        "nome": o.name,
        "faces": len(o.data.polygons),
        "vertices": len(o.data.vertices),
        "dimensoes": [round(d, 3) for d in o.dimensions],
    })
pecas.sort(key=lambda p: -p["faces"])
uteis = [p for p in pecas if p["faces"] >= a.min_faces]

registro = {
    "operation": "separar_pecas",
    "entrada": a.entrada,
    "antes": antes,
    "pecas_soltas": len(pecas),
    "pecas_uteis": len(uteis),
    "detalhe": uteis[:20],
    "veredito": ("separavel" if len(uteis) > 1 else
                 "malha_unica: acessorio precisa ser gerado a parte"),
}
if a.saida and len(uteis) > 1:
    bpy.ops.export_scene.gltf(filepath=a.saida, export_format="GLB",
                              export_image_format="JPEG")
    registro["saida"] = a.saida
print("SEPARACAO_JSON " + json.dumps(registro, ensure_ascii=False))
if a.relatorio:
    with open(a.relatorio, "w", encoding="utf-8") as f:
        json.dump(registro, f, ensure_ascii=False, indent=2)
