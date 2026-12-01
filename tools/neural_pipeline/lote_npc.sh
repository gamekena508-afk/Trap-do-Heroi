#!/usr/bin/env bash
# Acessórios de função de NPC. Silhueta própria sem gerar um corpo por papel.
set -u
RAIZ="/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker"
N4D="$HOME/.local/share/blender-ia/scripts/neural4d_3d.py"
cd "$RAIZ" || exit 1
# não briga com o lote de acessórios que já está rodando
while pgrep -f lote_acessorios >/dev/null; do sleep 20; done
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
E="stylized cartoon anime fantasy game asset, single object only, clean silhouette, flat painted texture, no character, no head, no hands, no ground plane, no base, no pedestal, centered"
gerar elmo_guarda      1200 0.30 "medieval steel guard helmet with nose guard and blue plume, hollow, $E"
gerar lanca            1000 2.10 "simple wooden spear with steel tip and leather grip, $E"
gerar mochila_mercador 1400 0.50 "merchant backpack, brown leather with straps, rolled blanket on top, $E"
gerar chapeu_palha      900 0.22 "wide brim straw farmer hat, $E"
gerar martelo_ferreiro  900 0.75 "blacksmith forging hammer, wooden handle and heavy steel head, $E"
echo "LOTE_NPC_FIM"
