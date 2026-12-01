#!/usr/bin/env bash
# Personagens no Meshy, um por vez. Ordem do Pai: personagem/NPC/monstro no
# Meshy, sem teto de gasto. Referência é A-pose limpa, mãos vazias, sem capa.
set -u
RAIZ="/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker"
cd "$RAIZ" || exit 1
mkdir -p tools/meshy_staging
for NOME in elfa_arqueira elfa_maga maga_fogo; do
  DEST="tools/meshy_staging/${NOME}"
  if [ -f "${DEST}/${NOME}.glb" ] || [ -d "$DEST" ] && ls "$DEST"/*.glb >/dev/null 2>&1; then
    echo "[pula] $NOME já existe"; continue
  fi
  echo "[meshy] $NOME"
  python3 "$HOME/.local/share/blender-ia/scripts/meshy_3d.py" \
    --image "tools/referencias/${NOME}.png" --out "$DEST" --name "$NOME" \
    --pose a-pose --res 2k > "tools/meshy_staging/${NOME}.log" 2>&1 \
    && echo "[ok] $NOME" || echo "[FALHA] $NOME (ver tools/meshy_staging/${NOME}.log)"
done
echo "MESHY_LOTE_FIM"
