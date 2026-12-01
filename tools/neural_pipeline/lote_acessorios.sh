#!/usr/bin/env bash
# Acessórios SEPARADOS (ordem do Pai): entram por BoneAttachment3D, não fundidos.
set -u
RAIZ="/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker"
N4D="$HOME/.local/share/blender-ia/scripts/neural4d_3d.py"
cd "$RAIZ" || exit 1
mkdir -p tools/neural_staging/preparado assets/modelos/cenario

gerar() {
  local nome="$1" faces="$2" tex="$3" altura="$4" prompt="$5"
  local bruto="tools/neural_staging/${nome}.glb"
  local pronto="tools/neural_staging/preparado/${nome}.glb"
  [ -f "$pronto" ] && { echo "[pula] $nome"; return 0; }
  if [ ! -f "$bruto" ]; then
    echo "[gera] $nome"
    python3 "$N4D" text --prompt "$prompt" --out "$bruto" --quality standard \
      > "tools/neural_staging/${nome}.log" 2>&1 || { echo "[FALHA] $nome"; return 1; }
  fi
  blender --background --python tools/neural_pipeline/preparar_asset.py -- \
    --entrada "$bruto" --saida "$pronto" --faces "$faces" --textura "$tex" \
    --altura "$altura" --relatorio "tests/asset_${nome}.json" \
    > "tools/neural_staging/${nome}_prep.log" 2>&1 && echo "[ok] $nome"
}

E="stylized cartoon anime fantasy game asset, single object only, clean readable silhouette, flat painted texture, no character, no hands, no ground plane, no base, no pedestal, centered, side view"

gerar arco_elfico  1800 512 1.20 "elven longbow, curved wooden limbs with green and gold engraving, taut bowstring, $E"
gerar aljava       1200 512 0.55 "leather quiver full of feathered arrows, brown strap, $E"
gerar cajado       1600 512 1.60 "wizard staff, twisted wooden shaft with a glowing crystal at the top, $E"
gerar carroca      3000 512 1.60 "wooden hand cart with two spoked wheels and a pull handle, $E"
gerar placa_madeira 900 512 1.90 "wooden signpost, blank hanging plank on a post, $E"
gerar banco_madeira 900 512 0.90 "simple wooden park bench with backrest, $E"
gerar portao       4000 512 5.00 "large medieval wooden village gate with stone pillars and a crossbeam, $E"
echo "ACESSORIOS_FIM"
