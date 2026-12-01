#!/usr/bin/env bash
# Mesh2Motion usa uma sessão de Chromium só: as rigs vão em fila, nunca juntas.
set -u
RAIZ="/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker"
cd "$RAIZ" || exit 1
# espera a rig que já está rodando
while pgrep -f mesh2motion-cdp-rig >/dev/null; do sleep 15; done
for NOME in orc_v2; do
  ENTRADA="tools/meshy_staging/preparado/${NOME}.glb"
  SAIDA="tools/mesh2motion-staging/${NOME}"
  [ -f "$SAIDA/exported-model.glb" ] && { echo "[pula] $NOME"; continue; }
  [ -f "$ENTRADA" ] || { echo "[sem entrada] $NOME"; continue; }
  rm -rf "$SAIDA"
  echo "[rig] $NOME"
  node tools/mesh2motion-cdp-rig.mjs "$ENTRADA" "$SAIDA" \
    > "/tmp/rig_${NOME}.log" 2>&1 && echo "[ok] $NOME" || echo "[FALHA] $NOME"
  while pgrep -f mesh2motion-cdp-rig >/dev/null; do sleep 10; done
done
echo "FILA_RIG_FIM"
