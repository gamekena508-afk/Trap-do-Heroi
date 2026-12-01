#!/usr/bin/env bash
# Lote de cenário no Neural4D, seguindo o plano: gera cru, prepara para o jogo,
# e registra antes/depois em tests/asset_<nome>.json.
set -u
RAIZ="/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker"
N4D="$HOME/.local/share/blender-ia/scripts/neural4d_3d.py"
cd "$RAIZ" || exit 1
mkdir -p tools/neural_staging/preparado assets/modelos/cenario

gerar() {
  local nome="$1" faces="$2" tex="$3" altura="$4" prompt="$5"
  local bruto="tools/neural_staging/${nome}.glb"
  local pronto="tools/neural_staging/preparado/${nome}.glb"
  if [ -f "$pronto" ]; then echo "[pula] $nome já preparado"; return 0; fi
  if [ ! -f "$bruto" ]; then
    echo "[gera] $nome"
    python3 "$N4D" text --prompt "$prompt" --out "$bruto" --quality standard \
      > "tools/neural_staging/${nome}.log" 2>&1 || { echo "[FALHA gerar] $nome"; return 1; }
  fi
  echo "[prepara] $nome  faces=$faces tex=$tex altura=$altura"
  blender --background --python tools/neural_pipeline/preparar_asset.py -- \
    --entrada "$bruto" --saida "$pronto" --faces "$faces" --textura "$tex" \
    --altura "$altura" --relatorio "tests/asset_${nome}.json" \
    > "tools/neural_staging/${nome}_prep.log" 2>&1 || { echo "[FALHA preparar] $nome"; return 1; }
  echo "[ok] $nome -> $(stat -c%s "$pronto") bytes"
}

ESTILO="stylized cartoon anime fantasy game asset, clean readable silhouette, flat painted texture, no ground plane, single centered object, front view neutral"

gerar arvore_seca   5000 512  4.0 "dead bare tree, twisted grey trunk, no leaves, gnarled branches, $ESTILO"
gerar arvore_jovem  4000 512  2.4 "young small tree, slim trunk, one round green canopy, $ESTILO"
gerar pedra_musgo   1200 512  1.4 "mossy grey boulder rock, rounded, patches of green moss, $ESTILO"
gerar arbusto       1500 512  1.0 "round green bush shrub with small berries, $ESTILO"
gerar toco          700  256  0.6 "cut tree stump, visible rings on top, roots at base, $ESTILO"
gerar barril        800  256  0.9 "wooden barrel with iron hoops, $ESTILO"
gerar caixote       600  256  0.8 "wooden crate box with plank frame, $ESTILO"
gerar casa_vila     6000 1024 5.0 "medieval fantasy village cottage, stone base, white plaster walls with dark timber framing, red tiled gable roof with overhang, wooden door, cross-mullion windows, chimney, $ESTILO"
echo "LOTE_FIM"
