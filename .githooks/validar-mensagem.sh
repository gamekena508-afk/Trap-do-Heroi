#!/bin/sh
# Uso: validar-mensagem.sh <arquivo-ou-texto>
# Código 0 = ok. Pensado para o estilo deste repo: assunto em português,
# às vezes longo, corpo narrativo. Não exige tipo Conventional Commits.

set -eu

entrada=${1:-}
if [ -z "$entrada" ]; then
  echo "uso: validar-mensagem.sh <arquivo|texto>" >&2
  exit 2
fi

if [ -f "$entrada" ]; then
  raw=$(sed 's/\r$//' "$entrada")
else
  raw=$entrada
fi

assunto=$(printf '%s\n' "$raw" | sed '/^[[:space:]]*#/d' | sed -n '1p' | sed 's/[[:space:]]*$//')

case "$assunto" in
  Merge\ *|Revert\ *|fixup!\ *|squash!\ *)
    exit 0
    ;;
esac

len=$(printf '%s' "$assunto" | wc -c | tr -d ' ')

if [ -z "$assunto" ]; then
  echo "commit recusado: assunto vazio." >&2
  exit 1
fi

if [ "$len" -lt 10 ]; then
  echo "commit recusado: assunto curto demais ($len chars). Explique o que mudou." >&2
  echo "  recebido: $assunto" >&2
  exit 1
fi

if [ "$len" -gt 120 ]; then
  echo "commit recusado: assunto com $len chars (teto 120). Detalhe no corpo." >&2
  echo "  recebido: $assunto" >&2
  exit 1
fi

norm=$(printf '%s' "$assunto" | tr '[:upper:]' '[:lower:]' | sed 's/[[:punct:]]//g' | sed 's/[[:space:]]//g')
case "$norm" in
  wip|temp|tmp|teste|test|update|fix|fixit|asdf|aaa|xxx|ok|pronto|commit|mudanca|mudança)
    echo "commit recusado: assunto genérico '$assunto'. Diga o que mudou e por quê." >&2
    exit 1
    ;;
esac

exit 0
