#!/usr/bin/env python3
"""Pré-assa as falas do jogo com a voz de referência de cada persona.

MEDIDO em 2026-08-28: o serviço vivo é `pocket-tts` em 127.0.0.1:8021, rota
`POST /v1/audio/speech` (contrato OpenAI). A voz padrão é `cosette`, com
F0 = 181,8 Hz — feminina. Era ela em todos os NPC.

Vozes escolhidas, com F0 medido por autocorrelação:
    javert   85,9 Hz   guarda
    juergen  88,2 Hz   ferreiro (anão)
    jean    101,7 Hz   aldeão
    giovanni 110,9 Hz  mercador

A chave do arquivo tem de bater EXATAMENTE com `VozNpc.chave()`:
    sha256("persona|referencia|texto")[:32]
Se as duas fórmulas divergirem, o jogo não acha o arquivo e gera de novo em
tempo de jogo — sem erro visível, só uma pausa.
"""
import hashlib
import json
import pathlib
import sys
import urllib.request

RAIZ = pathlib.Path(__file__).resolve().parents[2]
ENDPOINT = "http://127.0.0.1:8021/v1/audio/speech"
VOZES = {"guarda": "javert", "mercador": "giovanni",
         "ferreiro": "juergen", "aldeao": "jean"}


def chave(persona: str, referencia: str, texto: str) -> str:
    bruto = "%s|%s|%s" % (persona, referencia, texto.strip())
    return hashlib.sha256(bruto.encode("utf-8")).hexdigest()[:32]


def falas(no, saco):
    if isinstance(no, dict):
        if isinstance(no.get("texto"), str):
            saco.append(no["texto"])
        for v in no.values():
            falas(v, saco)
    elif isinstance(no, list):
        for v in no:
            falas(v, saco)
    return saco


def main() -> int:
    dados = json.load(open(RAIZ / "dados/dialogos.json", encoding="utf-8"))
    destino = RAIZ / "assets/voz"
    destino.mkdir(parents=True, exist_ok=True)
    feitos, pulados, falhas = 0, 0, 0
    for persona, bloco in dados.items():
        referencia = VOZES.get(persona)
        if referencia is None:
            continue
        for texto in sorted(set(falas(bloco, []))):
            h = chave(persona, referencia, texto)
            alvo = destino / ("%s.wav" % h)
            if alvo.exists():
                pulados += 1
                continue
            corpo = json.dumps({"model": "tts-1", "input": texto,
                                "voice": referencia,
                                "response_format": "wav"}).encode("utf-8")
            req = urllib.request.Request(
                ENDPOINT, data=corpo,
                headers={"Content-Type": "application/json"})
            try:
                with urllib.request.urlopen(req, timeout=180) as r:
                    wav = r.read()
            except Exception as e:  # noqa: BLE001
                print("[FALHA] %s/%s: %s" % (persona, h[:8], e))
                falhas += 1
                continue
            if len(wav) < 1000:
                print("[FALHA] %s/%s: resposta de %d bytes" % (persona, h[:8], len(wav)))
                falhas += 1
                continue
            alvo.write_bytes(wav)
            feitos += 1
            print("[ok] %-9s %s %6d bytes  %s" % (persona, h[:8], len(wav), texto[:44]))
    print("RESUMO gerados=%d pulados=%d falhas=%d" % (feitos, pulados, falhas))
    return 1 if falhas else 0


if __name__ == "__main__":
    sys.exit(main())
