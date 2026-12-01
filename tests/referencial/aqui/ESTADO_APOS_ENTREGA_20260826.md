# Hero Hero Clicker — estado depois da entrega de 2026-08-26

Companheiro de `TUDO_QUE_FALTA_NO_JOGO.md`, que **não foi alterado**: aquele é o
contrato de auditoria do Codex e continua valendo como pedido. Este arquivo diz
o que foi feito contra cada item, com o número medido ao lado.

Responsável desta rodada: Kurt (Claude, front-end).
Runtime: `/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64` (4.7.stable).

---

## Regra que este documento segue

Cada linha abaixo é `FEITO`, `PARCIAL`, `ABERTO` ou `NÃO VERIFICADO`, e só é
`FEITO` quando existe um arquivo de prova nomeado. Sem arquivo, não é feito.

---

## A descoberta que destravou a PARTE I

O projeto já tinha, dentro de `tools/mesh2motion-app/static/animations/`, duas
bibliotecas com **162 animações** no **mesmo esqueleto humano de 66 ossos** que
o protagonista usa. A comparação chave por chave provou que os clipes que o
Mesh2Motion exportou no herói são **iguais** aos da biblioteca (delta máximo
0,034, e só em translação de encaixe). Ou seja: transferir clipe é reescrever o
caminho da track, não retargetar com perda.

- Extrator: `tools/anim_pipeline/extrair_acoes.py` + `acoes_humano.json`.
- Saída: `assets/animacoes/humano_acoes.glb` — 54 clipes, 66 ossos.
- Transferência em jogo: `scripts/anim_lib.gd`.
- Guarda de segurança: se mais de 20% das tracks não acharem osso no destino, o
  clipe é recusado — é o que impede aplicar animação humana num dragão.

O GLB original do herói **não foi tocado**. Nada foi re-exportado.

---

## PARTE I — bloqueadores

| Item | Estado | Prova |
| --- | --- | --- |
| §1 WASD | `FEITO` | `tests/postcheck_locomocao.json` — 8 direções com `alinhamento 1.0`, diagonal e cardinal com 0% de diferença, parada em 0,447 m / 0,183 s, distância 5,333 / 5,287 / 5,263 m a 30/60/120 Hz (erro 1,31%) |
| §2 Shift/esquiva | `FEITO` | clipe real `Roll` (e `Backflip` sem direção); 4,39–4,66 m a 30/60/120 Hz; invulnerabilidade em 23 quadros a 60 Hz; esquiva no ar bloqueada |
| §3 Pulo | `FEITO` | sequência `Pulo → Ar → Pouso → Locomocao`, ápice 1,184 m, `usou_idle_no_ar: false`, pulo duplo bloqueado |
| §4 Câmera | `PARCIAL` | SpringArm com margem, limites −58°/+20°, suavização exponencial, FOV por velocidade, lock-on com `F`, corte ao teleportar. **Falta** teste humano em corredor apertado |
| §5 Máquina de estados | `FEITO` | `scripts/heroi.gd` com enum único; caso `spam` do gauntlet: 240 quadros de teclas aleatórias, `y_min 0.0`, volta sozinho para `Locomocao` |

### Defeito grave achado e corrigido nesta rodada: eixo frontal

Medido por captura, não por leitura de código: com `rotation.y = 0`, a câmera
em **+Z** vê o **rosto** (`tests/provas/eixo_camera_em_Z_positivo.png`). O
código inteiro usava `-basis.z` como frente. Consequências reais que existiam:

- o golpe do herói saía pelas costas;
- o cone de visão do inimigo olhava para trás;
- a bússola do minimapa e do mapa apontava ao contrário;
- o retrato do diálogo enquadrava a nuca do NPC.

A prova antiga passava porque posicionava o inimigo em `-Z` — **verde falso**.
Agora existe `Heroi.frente()` / `Inimigo.frente()` como ponto único, e o caso
`eixo_frontal` do gauntlet trava o comportamento: `dano_na_frente 10.0`,
`dano_atras 0.0`.

---

## PARTE II — personagens

| Item | Estado | Prova |
| --- | --- | --- |
| §6 Protagonista | `FEITO` (clipes) | 27 clipes injetados: jump start/air/land, roll, backflip, dodge L/R, hit chest/head/knockback, três golpes de espada distintos, golpe aéreo, bloqueio, strafe, sprint, interagir, beber, vitória |
| §7 NPCs da vila | `PARCIAL` | rotina por horário, caminhada real (2,00 m em 2 s), conversa encarando o jogador, retrato ao vivo, trabalho por função. **Aberto**: silhueta própria por função (ainda é o mesmo modelo recolorido) |
| §8 Auditoria de monstros | `ABERTO` | continua pendente; é trabalho de pipeline de asset, não de front-end |

---

## PARTE III — combate, itens, progressão

| Item | Estado | Prova |
| --- | --- | --- |
| §9 Combate | `FEITO` em maior parte | três golpes distintos (`Golpe_A/B/C`), janela de hit por fração do clipe, hit stop local (sem mexer em `Engine.time_scale`), tremor de câmera, stagger por poise, knockback de 2,6 m/s, telegrafo em anel que cresce, separação entre inimigos |
| §10 Hotbar de 3 itens | `FEITO` | `tests/postcheck_mundo.json` → `hotbar`: tamanho 3, uso consome poção (3→2), cooldown bloqueia o segundo uso, seleção por tecla e roda, slot vazio recusa |
| §11 Armaduras | `PARCIAL` | comparação com o equipado, estados (novo/equipado/bloqueado/favorito), ícones vetoriais próprios. **Aberto**: prova de ausência de clipping em todas as animações |
| §12 Crafting | `FEITO` | `scripts/autoload/receita_db.gd`: 7 receitas, 5 categorias de material, descoberta por matar/quest/região, prévia do item, impedimento explicado em texto, progressão do ferreiro em 5 níveis |
| §13 Loot e progressão | `PARCIAL` | material com categoria por família de inimigo, baú com raridade melhor. **Aberto**: árvore de habilidades e telemetria |

---

## PARTE IV — NPCs, diálogo, voz

| Item | Estado | Prova |
| --- | --- | --- |
| §14 Diálogo anime | `FEITO` | `tests/provas/dialogo_guarda.png`: painel de pergaminho, retrato ao vivo em SubViewport, nome, texto em streaming, escolhas com foco. Movimento bloqueado comprovado (`movimento_bloqueado: true`) |
| §15 Voz de NPC | `PARCIAL — com correção de premissa` | ver abaixo |
| §16 Lore | `PARCIAL` | textos fora do código em `dados/dialogos.json`; falta codex/bestiário |
| §17 Missões | `FEITO` | aceitar/recusar, pré-requisito bloqueando e liberando, etapas encadeadas (8 ratos → falar com o guarda → concluída), prévia de recompensa, diário por aba |

### Correção de premissa sobre OmniVoice v3

O documento pede OmniVoice v3. Medido nesta máquina:

- `/home/julianshin/Documentos/automatização/audio-ia/omnivoicev3` tem **só
  pesos** (`model.safetensors`, `config.json`). Não há servidor. `NÃO VERIFICADO`
  como endpoint.
- O serviço de voz que está **vivo** é o *Voice Forge Studio* em
  `http://127.0.0.1:8000`, `POST /synthesize`, resposta RIFF/WAV,
  **~7,4 s por frase curta**.

Sete segundos não cabe em fala ao vivo. Por isso o desenho é **pré-geração com
cache por hash**, não streaming:

- `tools/voz/prebake_vozes.py` gerou **12 de 12 falas, 0 falhas**, 4,78 MB,
  média de 8,53 s por frase (`tests/prebake_vozes.json`);
- o hash Python e o hash GDScript batem — provado por `voz_em_disco: 1` de 1 no
  gauntlet do mundo;
- se o serviço cair, o diálogo continua legível só com texto, e o motivo fica
  registrado em `VozNpc.ultimo_motivo`.

Trocar para OmniVoice v3 quando ele subir é mudar `VozNpc.endpoint`.

---

## PARTE V — mundo e direção visual

| Item | Estado | Prova |
| --- | --- | --- |
| §18 Vila Carvalho | `FEITO` | `tests/provas/vila_praca_13h.png` e as 16 capturas de vila. Casas com fundação de pedra, reboco, enxaimel, porta com batente, janelas com caixilho em cruz, telhado de duas águas com beiral e cumeeira, oitão, chaminé; fonte com cristal; cerca com montante e travessa; portão com lintel e tabuleta; carroça, varal, barril, caixote, banco, placa, pedra, flor; árvores com raiz, galho e copa em grupos |
| §19 Mundo procedural | `PARCIAL` | seed persistente, chunk formal, 6 biomas conectados, fila de geração com orçamento de 1 chunk por quadro, posição livre com 12 tentativas contra spawn dentro de objeto. **Aberto**: estradas, rios e cidades adicionais |
| §20 Otimização | `PARCIAL` | MultiMesh para tronco/copa/tufo/pedra; LOD de tufo em 55 m; LOD agressivo de inimigo; simulação rala além de 70 m; animação desligada além de 45 m |
| §21 Persistência procedural | `FEITO` | `scripts/autoload/mundo_persistente.gd` + prova de save |
| §22 Biomas | `FEITO` | `scripts/biomas.gd`: floresta, campo, montanha, pântano, ruínas, covil — cada um com paleta, densidade, adereço, inimigo e névoa |

---

## PARTE VI — mundo vivo

Tudo abaixo era `P2 AUSENTE`. Prova: `tests/postcheck_mundo.json` (`PASS`).

| Item | Estado | Número medido |
| --- | --- | --- |
| §23 Dia e noite | `FEITO` | fases `madrugada/amanhecer/dia/dia/entardecer/noite` nas horas 2/6/9/13/18/21; fator de luz `0.0 / 0.352 / 1.0 / 1.0 / 0.741 / 0.0`; energia do sol `0.403 → 1.146 → 0.141`; virada de dia confirmada |
| §24 NPC por horário | `FEITO` | destino muda entre 9 h e 23 h; às 23 h todos com atividade `Dormir`; caminhada real de 2,00 m em 2 s |
| §25 Cristais e cidade segura | `FEITO` | 5 acesos; apagar um deixa 4; apagar todos derruba a proteção e libera monstro; ameaça noturna 0.0 abrigado × 1.0 exposto |
| §26 IA de monstros | `FEITO` | percepção por cone + audição + linha de visada, investigação, perda de alvo, separação, recuo por classe, retorno ao território |
| §27 Hordas persistentes | `FEITO` | 6 hordas criadas em 48 h simuladas; horda de teste marchou **88,0 m** aproximando-se da vila; ao chegar, dano real no anel (`[52, 45, 0, 100, 52]` gravado no save) |
| §28 Acampamentos | `FEITO` | população 28 → 69 em 48 h, nível máximo 3, subacampamento, destruição removendo do conjunto ativo |
| §29 Bosses | `PARCIAL` | arena autoral com obeliscos e luz própria, barra de chefe no HUD. **Aberto**: fases de combate e música própria |

---

## PARTE VII — interface

| Item | Estado | Prova |
| --- | --- | --- |
| §30 HUD | `FEITO` | `tests/provas/hud_em_jogo.png`. Sistema visual único `UITema` (pergaminho/madeira/metal), vitalidade agrupada, recursos, relógio, objetivo ativo, hotbar de 3, stamina de esquiva, prompt contextual, barra de chefe, escala responsiva |
| §31 Menus | `FEITO` | menu com slots de save e confirmação de novo jogo; pausa; configurações reais em 4 abas; inventário; forja; diário; mapa — todos em `UITema`, com estados hover/foco/pressionado/desabilitado |
| §32 Minimapa e mapa | `FEITO` | minimapa com névoa por célula, marcadores distintos, recorte circular, bússola; mapa grande com legenda e seleção de objetivo |
| §33 Névoa de guerra | `FEITO` | 0 → 21 → 42 células reveladas; origem conhecida e distante desconhecida; persiste no save (63 células recuperadas) |
| §34 Áudio | `PARCIAL` | o vazamento de `ObjectDB` **não aparece mais** em nenhuma das provas (`autoplay` e `mundo`, inclusive com `--verbose`). Passos sincronizados com a velocidade real, sons novos de pulo/pouso/esquiva/bloqueio, sliders separados e persistentes, voz de NPC. **Aberto**: música por região e crossfade |
| §35 Feedback visual | `PARCIAL` | poeira em pulo/pouso/esquiva/passada, flash de dano no inimigo, telegrafo em anel, hit stop, tremor, opção de reduzir movimento. **Aberto**: partícula por material |

---

## PARTE VIII — save, testes, performance

| Item | Estado | Prova |
| --- | --- | --- |
| §36 Salvamento | `FEITO` | schema v2, escrita `tmp → rename`, backup `.bak`, 3 slots, resumo por slot. Provado: hora 21,5 e dia 4 voltam; cristal volta em **45,0** exatos; 63 células de névoa; baú e boss lembrados; 6 hordas; etapas de missão idênticas; save v1 migrado (nível 9, ouro 123, missão 1 concluída, hotbar criada); arquivo corrompido cai para o backup |
| §37 Performance | `PARCIAL` | ver quadro abaixo |
| §38 Testes | `PARCIAL` | três baterias automáticas: `HERO_GAUNTLET`, `HERO_MUNDO`, `HERO_AUTOPLAY`, mais `HERO_BENCH`, `HERO_CAPTURAS`, `HERO_EIXO`, `HERO_DIAG` |

### Performance medida — leia o hardware antes do número

`tests/postcheck_performance.json`. **Atenção**: o Godot no display `:1` pegou a
**GPU integrada AMD (renoir)**, não a RTX 3060. Todo número abaixo é da iGPU. O
alvo em RTX 3060 continua **NÃO VERIFICADO**.

| Cena | FPS médio | mínimo | ms/quadro | GPU ms | draw calls | triângulos |
| --- | --- | --- | --- | --- | --- | --- |
| Vila | 80,6 | 69 | 12,40 | 9,15 | 1665 | 684 465 |
| Floresta andando | 58,4 | 14 | 17,11 | 11,76 | 2998 | 711 744 |
| Floresta + 24 inimigos | 33,1 | 15 | 30,19 | 24,91 | 3384 | 2 835 281 |

Antes e depois das otimizações desta rodada, mesma máquina:

| Medida | Antes | Depois |
| --- | --- | --- |
| Vila, FPS médio | 62,4 | 80,6 |
| Vila, FPS mínimo | 38 | 69 |
| Floresta, FPS mínimo (tranco de chunk) | 6 | 14–16 |
| Horda, FPS médio | 27,4 | 33,1 |
| Horda, triângulos | 4 985 341 | 2 835 281 (−43%) |

O que causou a melhora, na ordem: cache da biblioteca de animação por rig,
cache do grafo da máquina de estados por rig, animação desligada além de 45 m,
decisão rala além de 70 m, `lod_bias` agressivo em inimigo comum.

**Gargalo que sobrou, medido**: com 24 inimigos a cena é limitada por GPU
(24,91 ms de 30,19 ms). A causa é densidade de malha do personagem. A correção
é decimação no asset (Blender), fora do front-end — `tests/optimize_rigged_character.py`
já existe no repositório para isso.

---

## §40 — o que continua faltando para chamar de profissional

1. **Teste humano.** O Pai ainda não jogou esta build. Nenhum número acima
   substitui isso. É o item que o próprio documento coloca como obrigatório.
2. Silhueta própria por função de NPC (§7).
3. Auditoria e refação dos monstros com arma fundida (§8).
4. Decimação de malha dos personagens (§7, §37).
5. Fases de combate e música do chefe (§29).
6. Música por região com crossfade (§34).
7. Estradas, rios e cidades adicionais no procedural (§19).
8. Árvore de habilidades e telemetria (§13).

---

## Defeito meu nesta rodada, registrado

Apaguei `scripts/ui/quests.gd` com `rm` em vez de mover para quarentena, antes
de reescrevê-lo. O arquivo foi substituído por uma versão nova e melhor, e o
projeto não usa git, então o conteúdo antigo se perdeu. A regra da casa é
quarentena, não remoção. Fica registrado como erro, não como detalhe.


---

# Segunda rodada — 2026-08-26 (tarde)

Ordens do Pai nesta rodada: consertar o T-pose ao atacar, atualizar os planos,
gerar asset (cenário no Neural4D, personagem no Meshy, **sem teto**), peças
separadas, mais árvores, árvore coletável e vendida na cidade, e variações de
elfa e maga.

## O que o Pai relatou e o que a medição encontrou

| Relato dele | Causa medida | Prova |
|---|---|---|
| "às vezes pisca pra T-pose ao atacar" | o **meu hit stop** fazia `AnimationTree.active = false`, e árvore desligada devolve o esqueleto à pose de descanso | `postcheck_locomocao.json` → `sem_tpose`: 110 quadros, hit stop presente, **0** em pose de descanso |
| "floresta com poucas árvores" | densidade baixa por chunk | densidade × 2,4 e 3 árvores colhíveis por chunk |
| "árvore tem de ser coletada e vendida" | não existia | ciclo provado: derruba → 2 madeiras → toco → não renasce → 8 ouro → receita nova |

## Regras do plano corrigidas — porque a medição me contradisse

1. Escrevi "orçamento de malha na origem com `--faces`". **Errado.** A API do
   Neural4D exige `faceNum` entre 500 000 e 1 000 000 em `high`, e `standard`
   devolveu **499 975 faces + duas texturas 4096²** (20,3 MB) para **uma árvore**.
   O orçamento virou pós-processamento em `tools/neural_pipeline/preparar_asset.py`.

2. Li "peças separadas" como "fatiar o resultado do Meshy". **Errado.** Medido na
   elfa: a malha do Meshy é **única** (1 nó, 1 primitiva, 368 876 faces) e
   separá-la por peça solta dá **726 fragmentos** de 10 cm
   (`tests/pecas_elfa_arqueira.json`). Separação real = corpo limpo no Meshy +
   acessório gerado à parte + junção por osso no Godot.

3. "Insistir na decimação até chegar ao alvo". **Errado.** O arbusto tem piso de
   ~6 600 faces porque é feito de ~1 600 folhas soltas, e um quad não colapsa
   abaixo de 2 triângulos. Quatro passadas levaram 7 017 → 6 670. Abaixo do piso
   o caminho é gerar de novo ou apertar a distância de sumiço.

## Assets gerados e provados no jogo

**Cenário (Neural4D, 8 peças):** árvore copada, seca e jovem, toco, pedra com
musgo, arbusto, casa da vila, barril, caixote. Escala travada pelo caso
`escala_cenario` do `HERO_MUNDO` — altura declarada com 5% de tolerância e base
em y = 0.

**Personagem (Meshy, 3 peças, 90 créditos):** elfa arqueira, elfa maga, maga de
fogo. A elfa arqueira já está **rigada e jogável** — 56 ossos (subconjunto do
template Humano), 9 estados de animação, três variantes no `EnemyDB`
(arqueira, sombria, matriarca-chefe), IA de classe `distancia`.

Referência de imagem: o ChatGPT Proxy respondeu *"Não logado. Conecte a extensão
Chrome"*. O caminho que funcionou foi **ComfyUI local**
(`tools/referencias/gerar_ref.py`).

## Bugs achados de raspão, todos com prova

| Bug | Como apareceu |
|---|---|
| `ModelLib.aabb_local_de` media só a transformação local da malha | uma árvore entrou **gigante e preta**; travado pelo caso `escala_cenario` |
| tufos de grama eram **quadrados verdes** | `ALPHA_SCISSOR` sem textura não recorta nada; agora são lâminas de geometria |
| árvore derrubada **renasceria** | a checagem de "já colhido" estava no `_ready`, que roda antes da chave existir |
| LOD apagava **todo inimigo** sem herói na cena | distância assumida como 999 quando `get_first_node_in_group` volta nulo |
| caminho do playback quebrou 4/4 NPCs | ao pôr a máquina dentro de um `BlendTree`, `parameters/` só existe depois do `add_child` |

## Performance com a arte gerada (iGPU AMD, **não** a RTX 3060)

| Cena | Antes da arte | Com arte | Depois do corte |
|---|---|---|---|
| Vila — triângulos | 684 465 | 1 732 867 | **1 580 462** |
| Floresta — triângulos | 711 744 | 2 368 192 | **1 654 578** |
| Floresta — FPS médio | 58,4 | 48,9 | **51,5** |
| Floresta — draw calls | 2 998 | 1 926 | **1 832** |

## Aberto

- Maga de fogo e elfa maga: geradas, **ainda não rigadas**. A maga de fogo saiu
  com pernas cruzadas e chamas fundidas — ruim para rig, e é exatamente o caso
  que a regra de peças separadas evita. Refazer a referência.
- Acessórios separados (arco, aljava, cajado) para o `BoneAttachment3D`.
- Carroça, placa, banco e portão ainda procedurais.
- Cabelo da elfa tem espículas de decimação a 18 000 faces.
- Personagens antigos (goblin, cavaleiro, dragões, rato) nunca passaram por
  orçamento de malha: são a maior parte dos 4,26 M de triângulos da horda.
- **O Pai ainda não jogou uma sessão longa desta build.**


---

## Orçamento de malha dos personagens antigos — o maior ganho da rodada

Medição que abriu o caso: os rigs promovidos antes desta sessão **nunca**
passaram por orçamento.

| Personagem | Antes | Depois | Redução |
|---|---|---|---|
| Cavaleiro | 729 540 tri · 31,2 MB | **25 021** · 1,9 MB | −96,6% |
| Dragão jovem | 729 540 tri · 31,1 MB | **30 019** · 2,2 MB | −95,9% |
| Homem-rato | 642 404 tri · 28,2 MB | **25 020** · 1,9 MB | −96,1% |
| Goblin | 391 332 tri · 17,7 MB | **25 017** · 1,8 MB | −93,6% |
| Dragão Ancião | 136 168 tri · 8,6 MB | **40 000** · 2,7 MB | −70,6% |
| Aldeão / Anão / Elfa | 30 k / 35 k / 18 k | já estavam no orçamento | — |

**O herói não foi tocado.** Ele está `APROVADO` pelo Pai e mexer nele exige
ordem explícita dele.

O script ganhou caminho seguro para rig: quando existe armadura, a altura
**não** é normalizada (escalar só as malhas quebraria o vínculo com o
esqueleto) e `export_apply` fica desligado (congelar modificador destrói o
skin). Armadura e as 5 ações sobreviveram em todos: verificado no JSON de cada
`tests/orcamento_*.json` e por render em `/tmp/orc_*.png`.

Os rigs anteriores foram para **quarentena**, não apagados:
`assets/modelos/_quarantine/20260826T175927Z/` com SHA-256 antes e depois e o
comando de rollback dentro de `REGISTRO.md`.

### Efeito medido (iGPU AMD)

| Cena | Antes do orçamento | Depois |
|---|---|---|
| Floresta + 24 inimigos — FPS médio | 30,3 | **43,5** (+44%) |
| Floresta + 24 inimigos — FPS mínimo | 10 | **28** (+180%) |
| Floresta + 24 inimigos — GPU por quadro | 31,1 ms | **16,0 ms** (−49%) |
| Floresta + 24 inimigos — triângulos | 4 259 012 | **3 303 638** |
| Vila — FPS mínimo | 26 | **60** |

Nenhum bicho quebrou: `tests/inventario_inimigos.json` mostra as 9 variantes
com esqueleto, pés em y = 0 e a contagem de estados intacta; as capturas em
`tests/provas/inimigos/` confirmam armadura, capa, chifre, asa e dedos.
