#!/usr/bin/env python3
"""Pré-assa as falas dos NPCs no serviço de voz local.

O jogo NÃO sintetiza ao vivo: medido em 2026-08-26, `POST /synthesize` leva
~7,4 s por frase curta. O nome do arquivo é o mesmo hash que o `VozNpc` calcula
em tempo de jogo, então o que este script gera é exatamente o que o jogo procura.

Uso:
  python3 tools/voz/prebake_vozes.py [--endpoint http://127.0.0.1:8000] [--forcar]
"""
import argparse
import hashlib
import json
import sys
import time
import urllib.error
import urllib.request
from pathlib import Path

RAIZ = Path(__file__).resolve().parents[2]
DIALOGOS = RAIZ / "dados/dialogos.json"
SAIDA = RAIZ / "assets/voz"


def chave(voz: str, texto: str) -> str:
    """Mesma identidade usada por `VozNpc.chave` no GDScript."""
    bruto = f"{voz}|{texto.strip()}".encode("utf-8")
    return hashlib.sha256(bruto).hexdigest()[:32]


def falas():
    dados = json.loads(DIALOGOS.read_text(encoding="utf-8"))
    for tipo, bloco in dados.items():
        if tipo.startswith("_") or not isinstance(bloco, dict):
            continue
        voz = str(bloco.get("voz", tipo))
        for id_no, no in bloco.get("nos", {}).items():
            texto = str(no.get("texto", "")).strip()
            if texto:
                yield {"tipo": tipo, "no": id_no, "voz": voz, "texto": texto}


def sintetizar(endpoint: str, texto: str, tempo_limite: int) -> bytes:
    corpo = json.dumps({"text": texto, "language": "pt"}).encode("utf-8")
    req = urllib.request.Request(
        endpoint.rstrip("/") + "/synthesize", data=corpo,
        headers={"Content-Type": "application/json"}, method="POST")
    with urllib.request.urlopen(req, timeout=tempo_limite) as r:
        return r.read()


def main() -> int:
    ap = argparse.ArgumentParser()
    ap.add_argument("--endpoint", default="http://127.0.0.1:8000")
    ap.add_argument("--timeout", type=int, default=180)
    ap.add_argument("--forcar", action="store_true")
    args = ap.parse_args()

    SAIDA.mkdir(parents=True, exist_ok=True)
    lista = list(falas())
    registro = {
        "operation": "prebake_vozes_npc",
        "endpoint": args.endpoint,
        "total": len(lista),
        "gerados": [],
        "reaproveitados": [],
        "falhas": [],
    }
    for i, f in enumerate(lista, 1):
        h = chave(f["voz"], f["texto"])
        destino = SAIDA / f"{h}.wav"
        if destino.exists() and not args.forcar:
            registro["reaproveitados"].append(h)
            continue
        inicio = time.time()
        try:
            bytes_wav = sintetizar(args.endpoint, f["texto"], args.timeout)
        except (urllib.error.URLError, TimeoutError, OSError) as e:
            registro["falhas"].append({"hash": h, "erro": str(e), **f})
            print(f"[{i}/{len(lista)}] FALHA {f['tipo']}/{f['no']}: {e}",
                  file=sys.stderr)
            continue
        if bytes_wav[:4] != b"RIFF":
            registro["falhas"].append(
                {"hash": h, "erro": "resposta não é WAV", **f})
            continue
        destino.write_bytes(bytes_wav)
        dur = time.time() - inicio
        registro["gerados"].append({
            "hash": h, "tipo": f["tipo"], "no": f["no"],
            "bytes": destino.stat().st_size,
            "sha256": hashlib.sha256(bytes_wav).hexdigest(),
            "segundos": round(dur, 2),
        })
        print(f"[{i}/{len(lista)}] {f['tipo']}/{f['no']} -> {destino.name} "
              f"({destino.stat().st_size} B, {dur:.1f}s)")

    caminho = RAIZ / "tests/prebake_vozes.json"
    caminho.write_text(json.dumps(registro, indent=2, ensure_ascii=False))
    print(json.dumps({k: (len(v) if isinstance(v, list) else v)
                      for k, v in registro.items()}, ensure_ascii=False))
    return 1 if registro["falhas"] else 0


if __name__ == "__main__":
    sys.exit(main())
