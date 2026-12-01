#!/usr/bin/env bash
# Liga os hooks versionados neste clone.
set -euo pipefail

raiz=$(git rev-parse --show-toplevel)
cd "$raiz"

chmod +x .githooks/commit-msg .githooks/pre-commit .githooks/validar-mensagem.sh
git config core.hooksPath .githooks

echo "hooks ativos: $raiz/.githooks"
echo "  core.hooksPath=$(git config --get core.hooksPath)"
echo
echo "teste rápido da regra de assunto:"
if .githooks/validar-mensagem.sh "wip"; then
  echo "FALHOU: 'wip' deveria ser recusado" >&2
  exit 1
fi
if ! .githooks/validar-mensagem.sh "Hooks de validação de commit no clone"; then
  echo "FALHOU: assunto válido foi recusado" >&2
  exit 1
fi
echo "ok"
