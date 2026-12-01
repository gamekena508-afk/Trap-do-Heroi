#!/usr/bin/env bash
# Regeração dos monstros que deformam ao animar.
#
# MOTIVO MEDIDO (2026-08-28): o goblin enterra a face no peito ao atacar e
# tomba o crânio ao andar. A auditoria em Blender descartou peso de skin
# (`max_influencias=4`, `peso_ruim=0` em 21 407 vértices) e a atenuação de
# rotação de pescoço melhorou pouco: o defeito está no ENCAIXE do esqueleto
# numa silhueta de cabeça enorme e pescoço curto.
#
# Ordem do Pai: personagem/NPC/monstro complexo -> Meshy, sem teto de gasto.
# A referência pede proporção mais próxima do humano no pescoço, para o
# template Humano do Mesh2Motion encaixar sem enterrar a cabeça.
set -u
RAIZ="/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker"
cd "$RAIZ" || exit 1
mkdir -p tools/meshy_staging tools/referencias

gerar_ref() {
  local nome="$1"; shift
  local prompt="$*"
  [ -f "tools/referencias/${nome}.png" ] && { echo "[pula ref] $nome"; return 0; }
  # A ferramenta pede --saida, não --nome. Errei a chamada na primeira versão e
  # o lote inteiro falhou em cadeia: sem referência, o Meshy não tem imagem.
  python3 tools/referencias/gerar_ref.py --prompt "$prompt" \
    --saida "tools/referencias/${nome}.png" \
    > "tools/referencias/${nome}.log" 2>&1 && echo "[ref ok] $nome" \
    || echo "[ref FALHA] $nome"
}

meshy() {
  local nome="$1"
  local dest="tools/meshy_staging/${nome}"
  if ls "$dest"/*.glb >/dev/null 2>&1; then echo "[pula] $nome"; return 0; fi
  echo "[meshy] $nome"
  python3 "$HOME/.local/share/blender-ia/scripts/meshy_3d.py" \
    --image "tools/referencias/${nome}.png" --out "$dest" --name "$nome" \
    --pose a-pose --res 2k > "tools/meshy_staging/${nome}.log" 2>&1 \
    && echo "[ok] $nome" || echo "[FALHA] $nome"
}

# Pescoço visível e cabeça proporcional são requisito de RIG, não estética.
gerar_ref goblin_v2 "green goblin warrior, stylized anime fantasy, standing A-pose, \
arms out to the sides, VISIBLE NECK, head proportional to body, leather tunic, \
bare feet, full body, front view, clean silhouette, neutral background"
gerar_ref orc_v2 "orc warrior, stylized anime fantasy, standing A-pose, arms out \
to the sides, visible neck, broad shoulders, leather and fur armor, full body, \
front view, clean silhouette, neutral background"

meshy goblin_v2
meshy orc_v2
echo "REGERACAO_FIM"
