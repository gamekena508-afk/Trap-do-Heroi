#!/usr/bin/env python3
"""Referência T-pose para o Meshy, gerada no ComfyUI local.

O ChatGPT Proxy exige a extensão do Chrome logada e estava indisponível em
2026-08-26. O ComfyUI local resolve o mesmo problema sem depender de sessão de
navegador — e sem risco de censura, que a regra da casa já registrou.
"""
import argparse, json, time, urllib.request, uuid, sys, os

BASE = "http://127.0.0.1:8188"
# O negativo precisa brigar com a tendência do modelo de fazer FOLHA DE
# PERSONAGEM com várias poses: medido em 2026-08-26, o primeiro resultado veio
# com seis vistas numa imagem só, e o Meshy precisa de UMA figura.
NEGATIVO = ("character sheet, reference sheet, multiple views, multiple poses, "
            "two people, duplicate, grid, collage, side view, back view, "
            "cropped, close-up, portrait, bust, text, watermark, signature, "
            "blurry, extra limbs, extra arms, deformed hands, sitting, "
            "walking, action pose, dynamic pose, contrapposto, arms down, "
            "arms crossed, holding weapon, cape, cloak, hood up, "
            "dark background, colored background, nsfw, nude")

def post(caminho, dados):
    req = urllib.request.Request(BASE + caminho,
                                 data=json.dumps(dados).encode(),
                                 headers={"Content-Type": "application/json"})
    return json.loads(urllib.request.urlopen(req, timeout=60).read())

def fluxo(ckpt, positivo, semente, largura, altura, passos):
    return {
        "1": {"class_type": "CheckpointLoaderSimple",
              "inputs": {"ckpt_name": ckpt}},
        "2": {"class_type": "CLIPTextEncode",
              "inputs": {"text": positivo, "clip": ["1", 1]}},
        "3": {"class_type": "CLIPTextEncode",
              "inputs": {"text": NEGATIVO, "clip": ["1", 1]}},
        "4": {"class_type": "EmptyLatentImage",
              "inputs": {"width": largura, "height": altura, "batch_size": 1}},
        "5": {"class_type": "KSampler",
              "inputs": {"seed": semente, "steps": passos, "cfg": 5.5,
                         "sampler_name": "dpmpp_2m", "scheduler": "karras",
                         "denoise": 1.0, "model": ["1", 0],
                         "positive": ["2", 0], "negative": ["3", 0],
                         "latent_image": ["4", 0]}},
        "6": {"class_type": "VAEDecode",
              "inputs": {"samples": ["5", 0], "vae": ["1", 2]}},
        "7": {"class_type": "SaveImage",
              "inputs": {"filename_prefix": "ref_tpose", "images": ["6", 0]}},
    }

def main():
    p = argparse.ArgumentParser()
    p.add_argument("--prompt", required=True)
    p.add_argument("--saida", required=True)
    p.add_argument("--ckpt", default="waiIllustriousSDXL_v140.safetensors")
    p.add_argument("--largura", type=int, default=832)
    p.add_argument("--altura", type=int, default=1216)
    p.add_argument("--passos", type=int, default=28)
    p.add_argument("--semente", type=int, default=0)
    a = p.parse_args()

    semente = a.semente or int(uuid.uuid4().int % 2**31)
    cliente = str(uuid.uuid4())
    r = post("/prompt", {"prompt": fluxo(a.ckpt, a.prompt, semente,
                                         a.largura, a.altura, a.passos),
                         "client_id": cliente})
    pid = r["prompt_id"]
    for _ in range(600):
        time.sleep(2)
        hist = json.loads(urllib.request.urlopen(
            f"{BASE}/history/{pid}", timeout=30).read())
        if pid in hist:
            saidas = hist[pid].get("outputs", {})
            for no in saidas.values():
                for img in no.get("images", []):
                    url = (f"{BASE}/view?filename={img['filename']}"
                           f"&subfolder={img.get('subfolder','')}"
                           f"&type={img.get('type','output')}")
                    dados = urllib.request.urlopen(url, timeout=60).read()
                    os.makedirs(os.path.dirname(a.saida) or ".", exist_ok=True)
                    open(a.saida, "wb").write(dados)
                    print(json.dumps({"ok": True, "saida": a.saida,
                                      "bytes": len(dados), "semente": semente,
                                      "ckpt": a.ckpt}, ensure_ascii=False))
                    return 0
            print(json.dumps({"ok": False, "erro": "sem imagem na resposta"}))
            return 1
    print(json.dumps({"ok": False, "erro": "tempo esgotado"}))
    return 1

if __name__ == "__main__":
    sys.exit(main())
