#!/usr/bin/env bash
# Famílias de arma (§13). Item -> Neural4D, por ordem do Pai.
set -u
RAIZ="/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker"
N4D="$HOME/.local/share/blender-ia/scripts/neural4d_3d.py"
cd "$RAIZ" || exit 1
gerar() {
  local nome="$1" faces="$2" altura="$3" prompt="$4"
  local bruto="tools/neural_staging/${nome}.glb"
  local pronto="tools/neural_staging/preparado/${nome}.glb"
  [ -f "$pronto" ] && { echo "[pula] $nome"; return 0; }
  if [ ! -f "$bruto" ]; then
    echo "[gera] $nome"
    python3 "$N4D" text --prompt "$prompt" --out "$bruto" --quality standard \
      > "tools/neural_staging/${nome}.log" 2>&1 || { echo "[FALHA] $nome"; return 1; }
  fi
  blender --background --python tools/neural_pipeline/preparar_asset.py -- \
    --entrada "$bruto" --saida "$pronto" --faces "$faces" --textura 512 \
    --altura "$altura" --relatorio "tests/asset_${nome}.json" \
    > "tools/neural_staging/${nome}_prep.log" 2>&1 && echo "[ok] $nome"
}
E="stylized cartoon anime fantasy game weapon, single object only, clean silhouette, flat painted texture, no character, no hands, no ground plane, no base, no pedestal, centered, vertical"
gerar arma_machado 1600 1.10 "two handed battle axe, wooden haft with leather grip and wide steel head, $E"
gerar arma_lanca   1200 1.90 "long war spear, ash shaft with steel leaf blade and small crossguard, $E"
echo "LOTE_ARMAS_FIM"
