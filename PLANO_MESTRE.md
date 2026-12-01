# 🎮 PLANO MESTRE — "Hero Hero" (título provisório)

> **Documento vivo do projeto.** Tudo que foi decidido fica aqui pra não se perder.
> Atualizar o status (☐→✅) a cada etapa concluída, com prova.
>
> **Criado:** 2026-08-24 · **Status geral:** ☐ PLANO APROVADO — EXECUÇÃO NÃO INICIADA
> **Decisões do Pai:** Godot 4.7 · RPG de ação 3ª pessoa · herói moreno claro de cabelo vermelho
> começa de tanga e equipa gear · mapa+loot procedurais · 500 créditos Meshy · variantes por
> recolor em runtime · inventário + UI completa + menu inicial · lore expansível

---

## 📑 ÍNDICE

1. [Visão geral](#1-visão-geral)
2. [Protagonista](#2-protagonista)
3. [Mundo & Lore](#3-mundo--lore)
4. [Raças e recolors](#4-raças--recolors)
5. [Orçamento de créditos](#5-orçamento-de-créditos-meshy)
6. [Gameplay — o loop](#6-gameplay--o-loop)
7. [Sistemas](#7-sistemas)
8. [Pipeline de arte](#8-pipeline-de-arte)
9. [Arquitetura Godot](#9-arquitetura-godot-47)
10. [Checklist de execução](#10-checklist-de-execução)
11. [Riscos e fallbacks](#11-riscos-e-fallbacks)
12. [Critérios de aceitação](#12-critérios-de-aceitação)
13. [Registro de decisões](#13-registro-de-decisões)

---

## 1. Visão geral

| Item | Decisão |
|---|---|
| Gênero | RPG de Ação 3D, terceira pessoa, combate em tempo real |
| Engine | Godot 4.7 (`~/Apps/Godot_v4.7-stable_linux.x86_64`) |
| Plataforma | PC primeiro (1920×1080 paisagem), controles touch prontos pra mobile |
| Referência visual | Anúncio analisado: `../copia/v1/analise_bzhhy441NOk.md` |
| Estilo | Cartoon mobile (botões verdes, painéis de madeira, fonte gorda) |
| Pitch | *Sair da vila de tanga com um porrete e, lutando e lootando numa floresta procedural, virar um herói blindado capaz de matar o Dragão Ancião.* |
| Pasta do projeto | `/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker/` |

---

## 2. Protagonista

- **Pele morena clara, cabelo vermelho** (pedido do Pai, fixo)
- Começa **só de tanga com porrete** (igual ao herói do anúncio)
- **Equipamento anexável por slot/bone** — peças 3D grudam no corpo:

| Slot | Item inicial | Progressão |
|---|---|---|
| Arma | Porrete | Espada → espadas melhores por raridade |
| Torso | Nenhum (tanga) | Armadura de torso |
| Elmo | Nenhum | Elmos por raridade |
| Escudo | Nenhum | Escudos por raridade |

- Visual muda de verdade no 3D: cada peça é um GLB separado anexado ao bone do slot

---

## 3. Mundo & Lore

- **Vila = hub fixo e seguro**, com NPCs:
  - **Ferreiro** — melhora equipamento com ouro + materiais
  - **Mercador** — compra e vende loot
  - **Guarda** — dá quests (ex.: "mate 10 homens-rato")
  - **Aldeões** — vida e diálogos
- **Floresta procedural** em volta da vila (gerada por seed): árvores, pedras, baús, acampamentos inimigos
- **Distância = dificuldade:** perto da vila inimigos fracos; longe, recolors fortes; no fundo da floresta, o **Dragão Ancião** (boss final)
- **Lore base (expansível):** hordas de homens-rato e cavaleiros das trevas invadem as vilas do reino; o herói nasce na vila atacada, fraco e desarmado, e vira lenda. Novas regiões/raças entram como expansão de lore sem quebrar nada.
- **Homenagem ao anúncio:** vaca na vila; tela de morte "TRY AGAIN?" com YES/NO

---

## 4. Raças, recolors e o que ainda falta gerar

**Economia:** modelos-base no Meshy → N inimigos por **recolor em runtime**
(material override por instância no Godot — 1 modelo = N versões).

### Estado medido em 2026-08-26

| # | Modelo base | Onde gera | Variantes por recolor | Estado |
|---|---|---|---|---|
| 1 | Herói (moreno claro, cabelo vermelho) | Meshy | — (muda pelo equipamento) | ✅ rigado, **aprovado pelo Pai** |
| 2 | Homem-rato | Meshy | Rato-guerreiro, arqueiro, chefe | ✅ rigado 2026-08-26 · ⚠️ cauda deforma (sem osso próprio) |
| 3 | Goblin | Meshy | Goblin, Orc (escala+), Demi-humano | ✅ rigado |
| 4 | Cavaleiro das trevas | Meshy | Vermelho, Caos, mini-boss | ✅ rigado |
| 5 | **Elfa** | Meshy | **Elfa arqueira, Elfa maga** | ☐ **A GERAR** (GLB estático existe, sem rig) |
| 6 | Anão | Meshy | Anão guerreiro, Ferreiro (NPC) | ✅ rigado |
| 7 | Dragão jovem | Meshy | — | ✅ rigado (esqueleto de criatura) |
| 8 | Dragão ancião (boss) | Meshy | — | ✅ rigado |
| 9 | Aldeão | Meshy | Mercador, Guarda, NPC de quest | ✅ rigado · ⚠️ silhueta igual entre funções |
| 10 | Vaca | Meshy | — | ⚠️ estática, sem rig |
| 11–14 | Espada, Armadura, Elmo, Escudo | Neural4D | recolor por raridade | ✅ GLB existe |
| 15 | Baú de loot | Neural4D | — | ✅ GLB existe |
| 16 | **Maga humana** | Meshy | **Maga de fogo, maga de gelo** | ☐ **A GERAR** |

### Cenário e itens — **Neural4D** (ordem do Pai, 2026-08-26)

A frase antiga *"Props de cenário GRÁTIS via PolyHaven/Sketchfab CC0"* está
**corrigida**: PolyHaven e Sketchfab continuam permitidos como complemento, mas
o gerador oficial de cenário passa a ser o Neural4D.

| Asset de cenário | Estado |
|---|---|
| Árvore (3 variações: copada, seca, jovem) | ☐ **A GERAR no Neural4D** |
| Pedra / rochedo | ☐ **A GERAR no Neural4D** |
| Arbusto / moita | ☐ **A GERAR no Neural4D** |
| Casa da vila (3 fachadas) | ☐ **A GERAR no Neural4D** |
| Barril, caixote, carroça, placa, banco | ☐ **A GERAR no Neural4D** |
| Portão da vila | ☐ **A GERAR no Neural4D** |
| Toco de árvore cortada | ☐ **A GERAR no Neural4D** |

> Enquanto o asset não chega, o jogo usa a geometria procedural de
> `scripts/vila_arte.gd`. Ela é **substituível peça a peça**: cada função
> (`arvore`, `pedra`, `arbusto`, `casa`, `barril`…) é um ponto único de troca.

---

## 5. Orçamento de geração

> **Atualizado em 2026-08-26 por ordem do Pai.** A versão anterior deste plano
> dizia "teto aprovado 500 créditos" e tratava o Neural4D como fallback de
> censura. As duas frases estavam desatualizadas e **contradiziam** o que o
> dono pede hoje. Ficam corrigidas, não complementadas.

### Divisão de trabalho (ordem do Pai, 2026-08-26)

| O que gerar | Onde | Por quê |
|---|---|---|
| **Personagem, NPC e monstro complexo** | **Meshy** | precisa de topologia limpa e T-pose para rigar |
| **Asset de cenário e item** | **Neural4D** | árvore, pedra, arbusto, casa, barril, baú, moeda, placa |

### Meshy — **sem teto de gasto**

- O teto de 500 créditos **foi revogado pelo Pai em 2026-08-26**.
- Custo de referência: 30 créditos por tarefa. Tarefa `FAILED` devolve crédito.
- Consultar saldo:
  `curl -s -H "Authorization: Bearer $(cat ~/.secrets/meshy_api_key)" https://api.meshy.ai/openapi/v1/balance`
- Comando:
  `python3 ~/.local/share/blender-ia/scripts/meshy_3d.py --image <ref.png> --out <pasta> --name <nome> --pose t-pose --res 2k`

### Neural4D — gerador de cenário e itens

- **Saldo medido em 2026-08-26: 6610 pontos**, piso de 30 por geração
  (`python3 ~/.local/share/blender-ia/scripts/neural4d_3d.py points`).
- Texto → 3D: `neural4d_3d.py text --prompt "<texto>" --out <arquivo.glb> --quality high`
- Imagem → 3D: `neural4d_3d.py image --image <ref.png> --out <arquivo.glb>`
- ⚠️ **Corrigido pela medição de 2026-08-26.** A frase anterior deste plano dizia
  "limite a malha na origem com `--faces`, não decimação depois". **Está errada**:
  a API recusa orçamento baixo — `faceNum` para `mesh_quality=high` tem de ficar
  entre **500 000 e 1 000 000**, e `standard` devolveu **499 975 faces com duas
  texturas 4096×4096** num GLB de **20,3 MB** para uma única árvore.
- O orçamento acontece **depois**, em
  `tools/neural_pipeline/preparar_asset.py` (Blender headless):
  decima por objeto, encolhe textura, normaliza altura e apoia no chão.
- **Orçamento medido que funciona** (`tests/asset_*.json`):

  | Asset | Faces | Textura | Resultado |
  |---|---|---|---|
  | Árvore "herói" (colhível) | **8 000** | 512² | 938 KB, copa sólida, raiz legível |
  | Árvore de fundo | 2 500 | 512² | 476 KB — **rasga a copa**, só serve longe |
  | Pedra, arbusto | 1 200–1 500 | 512² | — |
  | Barril, caixote, toco | 500–800 | 256² | — |
  | Casa | 6 000 | 1024² | — |

  Abaixo de ~5 000 faces a decimação COLLAPSE **abre buraco na folhagem**;
  comprovado em `/tmp/arvore_prep.png` (2 500) contra `/tmp/arvore_8000.png`.

### Regra de separação de peças (ordem do Pai, 2026-08-26)

Monstro e personagem **têm de nascer com as peças separadas** — corpo, arma,
capa, chifre, cauda, acessório em objetos distintos. Motivo medido: o rato veio
com as adagas fundidas e a cauda sem osso, e o rig humano deformou a cauda.

#### Como isso funciona na prática — **medido, não suposto**

O Meshy entrega **malha única**. Medido em 2026-08-26 na elfa arqueira:
1 nó, 1 primitiva, 368 876 faces. Separar por "peça solta" no Blender devolveu
**726 fragmentos** (592 com mais de 40 faces), todos cacos de 10 a 24 cm —
não "corpo + arco + aljava". Registro em `tests/pecas_elfa_arqueira.json`.

**Conclusão que substitui a leitura ingênua da ordem:** separação de peças
**não** sai de fatiar o resultado do Meshy. Ela sai de:

1. **gerar o corpo limpo** — Meshy, A-pose ou T-pose, mãos vazias, sem capa,
   sem arma (é o que o plano já exigia como "T-pose limpa");
2. **gerar o acessório à parte** — arco, aljava, cajado, capa, chifre no
   Neural4D, como item;
3. **juntar no Godot por osso** (`BoneAttachment3D`), que é como o herói já
   segura a arma em `hand_r`.

Assim o acessório acompanha a animação sem deformar, e trocar equipamento não
exige gerar o personagem de novo.

4. Criatura sem pose humana (dragão, quadrúpede, lobo) **não** recebe o
   template Humano: ou ganha esqueleto próprio, ou fica com clipes de criatura.

#### Orçamento de personagem — medido

| Etapa | Número |
|---|---|
| Meshy cru (elfa arqueira) | 368 876 faces · 20,5 MB |
| Depois de `preparar_asset.py` | **18 000 faces · 1,17 MB** (−95,1%) |
| Textura | 1024² |
| Altura normalizada | 1,75 m, pés em y = 0 |

#### Referência de imagem quando o ChatGPT Proxy está fora

Medido em 2026-08-26: `generate-image.mjs` respondeu *"Não logado. Conecte a
extensão Chrome"*. O caminho que funcionou sem depender de navegador foi o
**ComfyUI local** (`tools/referencias/gerar_ref.py`, checkpoint
`waiIllustriousSDXL_v140`).

⚠️ O modelo tende a devolver **folha de personagem com várias vistas**, e o
Meshy precisa de **uma** figura. O negativo tem de brigar com isso
explicitamente: `character sheet, reference sheet, multiple views, multiple
poses, grid, collage, side view, back view`.

## 6. Gameplay — o loop

```
MENU INICIAL → VILA (quests/loja/ferreiro) → PORTÃO → FLORESTA PROCEDURAL
     ↑                                                        │
EQUIPAR/UPGRADE ← INVENTÁRIO ← LOOT ← LUTAR (3ª pessoa) ←────┘
     └────────── LEVEL UP ← XP ←────────────────────────────┘
```

- **Combate:** WASD/joystick move · ataque com combo de 3 golpes · esquiva (roll) ·
  **números de dano voando** (-25, -529, igual ao anúncio)
- **Loot:** baús + drop de inimigos · raridades **Comum/Raro/Épico/Lendário**
  (cor da borda + stats mudam)
- **Level up:** +HP/+dano · inimigos escalam com distância da vila e nível do herói
- **Morte = TRY AGAIN (igual ao anúncio):** respawn na vila, **mantém o loot**,
  perde pouco ouro — retry rápido de propósito
- **Meta-loop:** ouro → ferreiro → floresta mais longe → recolor forte → loot melhor
  → **Dragão Ancião**

---

## 7. Sistemas

### 7.1 Inventário
- Grid **5×6**, ícone + cor de raridade na borda (cinza/verde/roxo/dourado)
- Tipos: equipamento (4 slots) · consumíveis empilháveis (poção HP, poção XP) ·
  materiais de upgrade · ouro (não ocupa slot)
- Equipar por clique → peça vai pro slot e **aparece no herói 3D**
- Comparação de stats item vs equipado (seta verde/vermelha)
- Vender no mercador · consumir pela hotbar · persistência no save

### 7.2 UI completa
- **HUD:** HP · barra XP + nível (estilo "LVL 7" do ad) · ouro · hotbar de poção ·
  minimapa · botões inventário/menu
- **Telas fechadas:** Inventário · Personagem (paperdoll 4 slots) · Loja · Ferreiro ·
  Quest log · Mapa · Pause/Settings · **Menu Inicial** · **TRY AGAIN**
- **Feedback:** dano voando · toast de loot ("+ Espada Rara!") · flash de LEVEL UP ·
  diálogo com NPC
- Layout paisagem, touch só aparece em telas touch, mouse/teclado no PC

### 7.3 Menu inicial
- Splash do logo com animação (fade + zoom + brilho, estilo mobile AAA)
- Botões: **JOGAR** (carrega save) / **NOVO JOGO** · Configurações (volume música/SFX,
  qualidade, câmera) · Créditos · Sair
- **Fundo: vila 3D ao vivo com câmera orbitando devagar**
- Fluxo: `SPLASH → MENU → JOGAR → VILA ↔ FLORESTA ↔ (todas as telas) → TRY AGAIN → VILA`

### 7.4 Save
- Nível/XP · ouro · inventário completo · equipamento vestido · posição · quests

### 7.5 Áudio
- Música tema (menu, calma) · trilha de ação (floresta) ·
  SFX: golpe, moeda, level up, morte, abrir baú

---

### 7.6 Coleta e venda de recursos (ordem do Pai, 2026-08-26)

A floresta tem de dar o que colher, e a cidade tem de comprar.

- **Árvore é interagível**: `[E]` derruba, deixa um **toco** no lugar e entrega
  `madeira` para a mochila.
- A árvore derrubada **persiste no save** por chunk, igual ao baú: não renasce
  ao voltar. Renasce só por regra explícita de tempo de jogo.
- Materiais colhíveis entram no mesmo sistema de categoria do ferreiro
  (`ReceitaDB.CATEGORIAS`), então dá para forjar com eles.
- **Venda no mercador**: cada material tem preço; a loja compra por categoria.
- Densidade da floresta **aumentada** — o Pai apontou que estava rala.

---

## 8. Pipeline de arte

> **Atualizado em 2026-08-26.** O desenho anterior colocava o Neural4D como
> "fallback do Pai" para quando o ChatGPT Proxy censurasse. Hoje o Neural4D é
> **o gerador de cenário e itens**, de primeira linha, e não fallback de nada.

```
PERSONAGEM / NPC / MONSTRO COMPLEXO
  ChatGPT Proxy (referência T-pose, SEM pele)   [grátis]
        ▼
  Meshy 6: meshy_3d.py (foto T-pose → GLB PBR)  [sem teto de gasto]
        ▼
  Mesh2Motion local (rig) → AnimLib (clipes)    [grátis, no repo]

CENÁRIO / ITEM
  Neural4D: neural4d_3d.py text|image           [6610 pontos]
        ▼
  PolyHaven/Sketchfab CC0 via Blender MCP       [grátis, complemento]

AMBOS
  Validação Blender 5.1: cena NOVA, contar objetos e peças,
  verts/faces, texturas, screenshot em shading MATERIAL
        ▼
  GLB → Godot 4.7 → prova de runtime
```

### Comandos

- Meshy: `python3 ~/.local/share/blender-ia/scripts/meshy_3d.py --image <ref.png> --out <pasta> --name <nome> --pose t-pose --res 2k`
- Neural4D texto: `python3 ~/.local/share/blender-ia/scripts/neural4d_3d.py text --prompt "<texto>" --out <arquivo.glb> --quality high --faces 6000`
- Neural4D imagem: `python3 ~/.local/share/blender-ia/scripts/neural4d_3d.py image --image <ref.png> --out <arquivo.glb>`
- ChatGPT Proxy: `node ~/.codex/skills/generate-project-images/scripts/generate-image.mjs --prompt "..." --output "..."`

### Regras que não se negociam

- ⚠️ **NUNCA** mandar textura de pele pro ChatGPT Proxy (censura provada 2026-08-20).
- **Peças separadas** em tudo que vai ser animado (ver §5).
- **T-pose limpa** para personagem: sem arma, capa ou acessório fundido.
- Orçamento de malha na **origem** (`--faces`), não por decimação depois.
- Asset promovido só com SHA-256 antes/depois e prova em Godot.
- O GLB original nunca é sobrescrito: o rigado nasce ao lado, com sufixo.

## 9. Arquitetura Godot 4.7

**Autoloads (singletons):**
- `UIManager` — abre/fecha telas empilhadas
- `InventoryManager` — dados de inventário separados da visual
- `EventBus` — sinais de dano/loot/XP → UI reage sem acoplamento
- `SaveManager` — salvar/carregar
- `AudioManager` — música + SFX

**Cenas:** Menu · Vila · Floresta · Herói (com AttachmentPoint por slot) ·
Inimigo base (1 script + Resource de config: recolor, stats, escala) · NPC ·
Baú · telas de UI independentes (1 .tscn cada)

**Performance mobile:** low-poly · 1 luz direcional · sombras baratas ·
recolor em vez de modelos novos · culling

**Estrutura de pastas:**
```
hero-hero-clicker/
├── PLANO_MESTRE.md          ← este arquivo
├── GUIA.md                  ← GDD completo (lore, fichas, fórmulas)
├── assets/
│   ├── referencias/         ← imagens do ChatGPT Proxy
│   ├── modelos/             ← GLBs validados
│   └── ui/                  ← logo, ícones
├── project.godot
├── scenes/
├── scripts/
└── tests/                   ← provas/screenshots de validação
```

---

## 10. Checklist de execução

| # | Etapa | Status | Prova |
|---|---|---|---|
| 0 | Plano aprovado + PLANO_MESTRE.md na raiz | ☐ | este arquivo |
| 1 | GUIA.md (GDD completo) | ☐ | arquivo |
| 2 | Referências + logo (ChatGPT Proxy) | ☐ | PNGs em assets/referencias/ |
| 3 | 16 modelos Meshy validados no Blender | ☐ | GLBs + screenshots |
| 4 | Projeto Godot: menu + vila + herói 3ª pessoa | ☐ | jogo abre |
| 5 | Combate + inimigos com recolor | ☐ | screenshot de luta |
| 6 | Loot + inventário + equipamento | ☐ | screenshot do inventário |
| 7 | XP/level up + ferreiro/mercador | ☐ | screenshot de level up |
| 8 | Floresta procedural com seed | ☐ | 2 seeds diferentes provados |
| 9 | TRY AGAIN + save/load | ☐ | save persiste entre runs |
| 10 | Loop total jogável + relatório final | ☐ | screenshots de cada sistema |

---

## 11. Riscos e fallbacks

| Risco | Fallback |
|---|---|
| ChatGPT censura referência da tanga | **Neural4D text-to-3D direto** (decisão do Pai); 3º recurso: ComfyUI local |
| Meshy falha/402 | retry (FAILED devolve crédito) → Neural4D → buffer de 20cr |
| Performance mobile | low-poly, 1 luz, recolor em vez de modelos novos |
| Escopo inflar | raças novas = recolor futuro; este plano é o corte |
| Estilo dos assets destoar | prompts padronizados + referência única de estilo |

---

## 12. Critérios de aceitação

- ☐ GUIA.md completo na pasta do projeto
- ☐ 16 GLB validados no Blender (verts/faces + texturas + screenshot material)
- ☐ Créditos gastos ≤ 500 (saldo antes 878, conferir depois)
- ☐ Jogo abre no menu inicial com logo
- ☐ Loop completo jogável: vila → floresta → luta → loot → inventário → equipar → level up → TRY AGAIN → save/load
- ☐ Recolor funcionando (mesmo modelo com cores diferentes em 2 inimigos)
- ☐ Screenshots de prova de cada sistema em tests/
- ☐ Nenhum arquivo do Pai original modificado fora da pasta do projeto

---

## 13. Registro de decisões

| Data | Decisão |
|---|---|
| 2026-08-24 | Baixado o anúncio de referência (shorts bzhhy441NOk) + análise em `../copia/v1/` |
| 2026-08-24 | Skill `baixa-video-youtube` criada; skill `analisa-video-gif` atualizada com fallback de visão |
| 2026-08-24 | Engine: Godot 4 (escolhido pelo Pai) |
| 2026-08-24 | Escopo: jogo completo com progressão (escolha do Pai) |
| 2026-08-24 | 3D: personagens via Meshy 6, refs/logo via ChatGPT Proxy (pedido do Pai) |
| 2026-08-24 | Gênero: terceira pessoa ação; procedural: mapa + loot; herói começa de tanga e equipa gear (respostas do Pai) |
| 2026-08-24 | Mundo: vila, NPCs, elfas, anões, dragões, cavaleiros das trevas, homens-rato, demi-humanos, orcs, goblins "e muito mais" (pedido do Pai) |
| 2026-08-24 | Sem portões de fase: execução direta até o loop total (pedido do Pai) |
| 2026-08-24 | Créditos limitados → variantes por recolor runtime (material override por instância) |
| 2026-08-24 | Orçamento: 500 créditos Meshy (pedido do Pai) |
| 2026-08-24 | Fallback da censura: Neural4D text-to-3D direto (decisão do Pai) |
| 2026-08-24 | Inventário + sistema de UI + menu inicial adicionados ao plano (cobrança do Pai) |
| 2026-08-25 | Rigging: Mesh2Motion local foi usado no herói; export com armature de 66 ossos e 5 ações (`Death_A`, `Idle_A`, `Jog`, `Sword_Regular_Combo`, `Walk`) entrou em staging. A captura Godot pós-integração ainda está pendente. |
| 2026-08-26 | **Teto de 500 créditos Meshy REVOGADO** — sem teto de gasto (ordem do Pai) |
| 2026-08-26 | **Divisão de geração**: personagem, NPC e monstro complexo → **Meshy**; asset de cenário e item → **Neural4D** (ordem do Pai) |
| 2026-08-26 | Neural4D deixa de ser "fallback de censura" e passa a ser o **gerador oficial de cenário** (ordem do Pai). Saldo medido: 6610 pontos |
| 2026-08-26 | **Peças separadas** obrigatórias em tudo que vai ser animado — corpo, arma, capa, cauda em objetos distintos (ordem do Pai) |
| 2026-08-26 | Criatura **sem pose humana** não recebe o template Humano do Mesh2Motion: esqueleto próprio ou clipes de criatura (ordem do Pai) |
| 2026-08-26 | Faltam gerar: **elfa** (arqueira, maga) e **maga humana** (fogo, gelo) — variações pedidas pelo Pai |
| 2026-08-26 | Floresta: **mais árvores**, e árvore **coletável e vendível** na cidade (ordem do Pai) |
| 2026-08-26 | Defeito corrigido: o hit stop desligava `AnimationTree.active` e o esqueleto voltava à **T-pose** no acerto. Trocado por `AnimationNodeTimeScale`. Provado: 110 quadros, 0 em pose de descanso |
| 2026-08-26 | Defeito corrigido: eixo frontal do modelo é `+basis.z`; o código usava `-basis.z` (golpe pelas costas, visão do inimigo invertida). Medido por captura |
| 2026-08-26 | Defeito corrigido: monstro sem rig entrava sem normalização (rato enterrado 95 cm, em T-pose) e todo bicho era normalizado a 1,80 m (Vharkul do tamanho de um homem) |
