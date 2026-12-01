#!/usr/bin/env python3
"""Extrai acoes selecionadas das bibliotecas Mesh2Motion para um GLB enxuto.

Saida: hierarquia completa de ossos + skin minima (para o Godot criar um
Skeleton3D real) + apenas as animacoes pedidas. Sem malha pesada, sem textura.

Uso:
  python3 extrair_acoes.py <saida.glb> <lista.json>
"""
import json
import struct
import sys
import hashlib
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
BIBLIOTECAS = [
    RAIZ / "tools/mesh2motion-app/static/animations/human-base-animations.glb",
    RAIZ / "tools/mesh2motion-app/static/animations/human-addon-animations.glb",
]

TIPOS = {5120: ("b", 1), 5121: ("B", 1), 5122: ("h", 2),
         5123: ("H", 2), 5125: ("I", 4), 5126: ("f", 4)}
COMPS = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}


def ler_glb(caminho):
    dados = caminho.read_bytes()
    if dados[:4] != b"glTF":
        raise SystemExit(f"nao e GLB: {caminho}")
    off, js, binario = 12, None, b""
    while off < len(dados):
        tam, tipo = struct.unpack_from("<II", dados, off)
        bloco = dados[off + 8:off + 8 + tam]
        if tipo == 0x4E4F534A:
            js = json.loads(bloco.decode("utf-8"))
        elif tipo == 0x004E4942:
            binario = bloco
        off += 8 + tam
    return js, binario


def bytes_do_acessor(js, binario, indice):
    a = js["accessors"][indice]
    fmt, tam = TIPOS[a["componentType"]]
    n = COMPS[a["type"]]
    bv = js["bufferViews"][a["bufferView"]]
    inicio = bv.get("byteOffset", 0) + a.get("byteOffset", 0)
    passo = bv.get("byteStride") or tam * n
    saida = bytearray()
    for k in range(a["count"]):
        saida += binario[inicio + k * passo: inicio + k * passo + tam * n]
    return bytes(saida), a


def main():
    saida = Path(sys.argv[1])
    pedidas = json.loads(Path(sys.argv[2]).read_text())

    base_js, base_bin = ler_glb(BIBLIOTECAS[0])
    nomes_no = [n.get("name") for n in base_js["nodes"]]

    # --- hierarquia de ossos, copiada integralmente da biblioteca base ---
    nos = []
    for n in base_js["nodes"]:
        novo = {"name": n.get("name")}
        for chave in ("translation", "rotation", "scale", "children"):
            if chave in n:
                novo[chave] = n[chave]
        nos.append(novo)

    skin_base = base_js["skins"][0]
    juntas = list(skin_base["joints"])

    bin_saida = bytearray()
    buffer_views = []
    acessores = []

    def alinhar(quanto=4):
        while len(bin_saida) % quanto:
            bin_saida.append(0)

    def novo_bv(dados_bytes, alvo=None):
        alinhar()
        off = len(bin_saida)
        bin_saida.extend(dados_bytes)
        bv = {"buffer": 0, "byteOffset": off, "byteLength": len(dados_bytes)}
        if alvo is not None:
            bv["target"] = alvo
        buffer_views.append(bv)
        return len(buffer_views) - 1

    # matrizes inversas de bind
    ibm_bytes, ibm_acc = bytes_do_acessor(base_js, base_bin,
                                          skin_base["inverseBindMatrices"])
    bv_ibm = novo_bv(ibm_bytes)
    acessores.append({"bufferView": bv_ibm, "componentType": 5126,
                      "count": ibm_acc["count"], "type": "MAT4"})
    acc_ibm = len(acessores) - 1

    # malha minima: um triangulo pesado no primeiro osso, so para o Godot
    # materializar um Skeleton3D de verdade no import.
    pos = struct.pack("<9f", 0, 0, 0, 0.001, 0, 0, 0, 0.001, 0)
    ossos = struct.pack("<12H", *([0, 0, 0, 0] * 3))
    pesos = struct.pack("<12f", *([1.0, 0.0, 0.0, 0.0] * 3))
    idx = struct.pack("<3H", 0, 1, 2)
    bv_pos = novo_bv(pos, 34962)
    acessores.append({"bufferView": bv_pos, "componentType": 5126, "count": 3,
                      "type": "VEC3", "min": [0, 0, 0], "max": [0.001, 0.001, 0]})
    acc_pos = len(acessores) - 1
    bv_j = novo_bv(ossos, 34962)
    acessores.append({"bufferView": bv_j, "componentType": 5123, "count": 3,
                      "type": "VEC4"})
    acc_j = len(acessores) - 1
    bv_w = novo_bv(pesos, 34962)
    acessores.append({"bufferView": bv_w, "componentType": 5126, "count": 3,
                      "type": "VEC4"})
    acc_w = len(acessores) - 1
    bv_i = novo_bv(idx, 34963)
    acessores.append({"bufferView": bv_i, "componentType": 5123, "count": 3,
                      "type": "SCALAR"})
    acc_i = len(acessores) - 1

    malhas = [{"name": "AncoraEsqueleto", "primitives": [{
        "attributes": {"POSITION": acc_pos, "JOINTS_0": acc_j, "WEIGHTS_0": acc_w},
        "indices": acc_i}]}]

    # --- animacoes ---
    animacoes = []
    encontradas = {}
    for caminho in BIBLIOTECAS:
        js, binario = ler_glb(caminho)
        nomes_locais = [n.get("name") for n in js["nodes"]]
        for anim in js.get("animations", []):
            origem = anim.get("name")
            if origem not in pedidas or origem in encontradas:
                continue
            destino = pedidas[origem]
            samplers, canais = [], []
            for canal in anim["channels"]:
                s = anim["samplers"][canal["sampler"]]
                nome_osso = nomes_locais[canal["target"]["node"]]
                if nome_osso not in nomes_no:
                    continue
                entrada_b, entrada_a = bytes_do_acessor(js, binario, s["input"])
                saida_b, saida_a = bytes_do_acessor(js, binario, s["output"])
                bv_e = novo_bv(entrada_b)
                acessores.append({"bufferView": bv_e,
                                  "componentType": entrada_a["componentType"],
                                  "count": entrada_a["count"], "type": entrada_a["type"],
                                  "min": entrada_a.get("min"), "max": entrada_a.get("max")})
                acessores[-1] = {k: v for k, v in acessores[-1].items() if v is not None}
                ai = len(acessores) - 1
                bv_s = novo_bv(saida_b)
                acessores.append({"bufferView": bv_s,
                                  "componentType": saida_a["componentType"],
                                  "count": saida_a["count"], "type": saida_a["type"]})
                ao = len(acessores) - 1
                samplers.append({"input": ai, "output": ao,
                                 "interpolation": s.get("interpolation", "LINEAR")})
                canais.append({"sampler": len(samplers) - 1,
                               "target": {"node": nomes_no.index(nome_osso),
                                          "path": canal["target"]["path"]}})
            if canais:
                animacoes.append({"name": destino, "samplers": samplers,
                                  "channels": canais})
                encontradas[origem] = destino

    faltando = sorted(set(pedidas) - set(encontradas))
    if faltando:
        raise SystemExit(f"acoes nao encontradas na biblioteca: {faltando}")

    # --- reaproveita o no de malha original como ancora do skin ---
    # A hierarquia da biblioteca e preservada inteira porque algumas acoes
    # possuem canal apontando para o no raiz "Armature".
    raizes_cena = base_js["scenes"][base_js.get("scene", 0)]["nodes"]
    idx_malha = next(i for i, n in enumerate(base_js["nodes"]) if "mesh" in n)
    nos[idx_malha] = {"name": "AncoraEsqueleto", "mesh": 0, "skin": 0}

    documento = {
        "asset": {"version": "2.0",
                  "generator": "hero-hero-clicker/extrair_acoes.py"},
        "scene": 0,
        "scenes": [{"nodes": raizes_cena}],
        "nodes": nos,
        "meshes": malhas,
        "skins": [{"joints": juntas, "inverseBindMatrices": acc_ibm}],
        "accessors": acessores,
        "bufferViews": buffer_views,
        "animations": animacoes,
    }
    alinhar()
    documento["buffers"] = [{"byteLength": len(bin_saida)}]

    js_bytes = json.dumps(documento, separators=(",", ":")).encode("utf-8")
    while len(js_bytes) % 4:
        js_bytes += b" "
    corpo = (struct.pack("<II", len(js_bytes), 0x4E4F534A) + js_bytes +
             struct.pack("<II", len(bin_saida), 0x004E4942) + bytes(bin_saida))
    saida.parent.mkdir(parents=True, exist_ok=True)
    saida.write_bytes(struct.pack("<I4sI", 0x46546C67 and 0x46546C67, b"", 0)[:0] +
                      b"glTF" + struct.pack("<II", 2, 12 + len(corpo)) + corpo)

    digest = hashlib.sha256(saida.read_bytes()).hexdigest()
    print(json.dumps({
        "saida": str(saida),
        "bytes": saida.stat().st_size,
        "sha256": digest,
        "acoes": len(animacoes),
        "ossos": len(juntas),
        "mapa": encontradas,
    }, indent=2, ensure_ascii=False))


if __name__ == "__main__":
    main()
