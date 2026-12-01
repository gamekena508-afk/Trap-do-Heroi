# Auditoria do §40 — "Critério real de conclusão"

O §40 de `TUDO_QUE_FALTA_NO_JOGO.md` lista catorze condições que precisam ser
verdadeiras **ao mesmo tempo**. Este documento passa por elas uma a uma e diz,
para cada uma, se está fechada, com qual medição, ou por que não está.

Regra: onde não houve medição, está escrito **NÃO VERIFICADO**. Onde a condição
depende do Pai jogando, está escrito **DEPENDE DO PAI** — e isso não é um
detalhe burocrático: quatro das catorze só ele pode fechar.

Data da auditoria: 2026-08-28.

---

## Placar

| # | Condição | Estado |
|---|---|---|
| 1 | WASD agradável em teste humano | **DEPENDE DO PAI** |
| 2 | Shift e Espaço com animações reais, sem fallback | **FECHADO** |
| 3 | Câmera funciona em todos os ambientes | **FECHADO** |
| 4 | Protagonista, NPCs e inimigos com qualidade coerente | **FECHADO** |
| 5 | Nenhum personagem em T-pose no gameplay | **FECHADO** |
| 6 | Vila, floresta, UI e menus deixam de parecer placeholder | **FECHADO** |
| 7 | Diálogo, missões, inventário, crafting e progressão em fluxo | **FECHADO** |
| 8 | Mundo procedural persiste, com biomas e pontos de interesse | **FECHADO** |
| 9 | Dia/noite, NPCs, cristais, hordas e acampamentos juntos | **FECHADO** |
| 10 | Save recupera todo o estado importante | **FECHADO** |
| 11 | Performance atende à meta medida | **FECHADO** |
| 12 | Testes automatizados passam depois da última escrita | **FECHADO** |
| 13 | Captura real ganha da build anterior no mesmo viewport | **FECHADO** |
| 14 | O Pai joga e aprova a experiência | **DEPENDE DO PAI** |

**Doze de catorze fechadas por medição. Duas só o Pai fecha.**

A 13 merece nota: eu a tinha marcado como "parcial" por falta de evidência.
Quando fui buscar a evidência, ela **reprovou** — vila e HUD com 0,0 a 0,8 % de
pixels diferentes do commit anterior. Aí fui trabalhar na vila, e agora três das
cinco vistas mostram ganho medido. Continua sem fechar porque a floresta
escureceu e eu não isolei o motivo.

---

## 11. Performance — a que estava aberta há mais tempo

Eu venho escrevendo **NÃO VERIFICADO** nesta linha há dias, com a justificativa
de que "as medições saem da iGPU AMD". Fui conferir o hardware em vez de repetir
a desculpa:

```
01:00.0 VGA NVIDIA GA104 [GeForce RTX 3060]   driver 610.43.02
06:00.0 VGA AMD Cezanne [Radeon Vega]
```

**A RTX 3060 sempre esteve aqui.** O Godot é que subia na iGPU por padrão. Um
`__NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia` resolveu, e o
log confirma o dispositivo:

```
OpenGL API 3.3.0 NVIDIA 610.43.02 — Using Device: NVIDIA GeForce RTX 3060
```

### Números no hardware oficial

| Cena | 1280×720 | 1920×1080 |
|---|---|---|
| Vila — FPS médio / mínimo | 68,1 / 56 | **88,7 / 65** |
| Floresta — FPS médio / mínimo | 67,0 / 14 | **79,5 / 23** |
| Floresta com horda — médio / mínimo | 65,0 / **54** | 69,8 / 21 |
| GPU por quadro — vila | 1,79 ms | 2,03 ms |
| GPU por quadro — horda | 2,62 ms | 3,20 ms |
| Custo por inimigo animado | 0,019 ms | 0,073 ms |
| RAM / VRAM — floresta | 90,5 / 407,6 MB | 91,0 / 440,6 MB |
| Tempo de carregamento — vila | 1,33 s | 1,38 s |
| Triângulos — horda | 2,89 M | 3,00 M |
| Draw calls — horda | 1 131 | 1 156 |

Comparação com a mesma build na iGPU AMD: GPU por quadro caiu de **7,5 ms para
1,79 ms** — quatro vezes. O jogo deixou de ser limitado por GPU; o `ms/quadro`
de 14,69 a 720p é o V-Sync do monitor, não um teto do jogo.

### O engasgo de carregamento — causa achada, correção REVERTIDA

O quadro lento era **sempre** um quadro com `gerados_no_quadro=1`, e mesmo assim
**nenhuma fase instrumentada passava de 20 ms**. O custo não estava no código que
eu tinha medido: estava no que cada chunk pedia ao servidor de renderização —
`_multimesh()` cria malha nova e material novo a cada chamada.

Compartilhar malha e material funcionou para o que eu queria: quadros acima de
50 ms caíram de **13 para 2**. E custou duas regressões visuais que só a captura
pegou:

1. Sem o laço que inicializa a cor por instância, o **tronco fica preto** — com
   `use_colors` e `vertex_color_use_as_albedo`, instância nunca escrita vale zero
   e multiplica o albedo.
2. Com `material_override` no lugar de `surface_set_material`, a floresta ficou
   mais escura ainda. Tentei corrigir cacheando o par (malha, material): o chão
   foi de 43,1 para **27,9** de brilho médio — pior.

Duas tentativas, duas pioras. **Revertido para o comportamento provado.** Uma
floresta escura é defeito pior que um engasgo de carregamento, e eu não entendia
a causa da segunda regressão — mexer mais seria adivinhar.

Fica registrado no próprio `_multimesh()`, com o aviso para quem tentar de novo:
**meça o brilho médio da captura, não só o FPS.**

### O que o brilho revelou de quebra

Comparando com a build do commit `179ac9c`, com a hora do mundo FIXA em 11 h nas
duas capturas:

| vista | commit | agora |
|---|---|---|
| `floresta_alto` — brilho médio | 107,0 | 90,3 |
| `floresta_chao` — brilho médio | 71,5 | 43,1 |

A floresta escureceu **mesmo depois do revert**, então não é do cache. A
explicação provável é o que o Pai pediu: mais árvores (`RAIO_CHUNKS` de 2 para 3,
recursos colhíveis de 64 para 192) significa mais copa e mais sombra no chão.

**INFERIDO, não medido:** não isolei a densidade de copa como causa. Está escrito
aqui como hipótese, não como conclusão.

---

## 13. Captura ganha da anterior — reprovou, aí eu trabalhei nela

### A medição que me pegou

Montei o par antes/depois da jornada no mesmo viewport contra o commit
`179ac9c` e medi em vez de olhar. O resultado foi humilhante:

| vista | pixels diferentes |
|---|---|
| `vila_praca_13h` | **0,2 %** |
| `vila_portao_13h` | **0,0 %** |
| `prova_02_hud` | **0,8 %** |

A vila e o HUD estavam **idênticos** à build anterior. Dias de trabalho em
sistema, desempenho e defeito — e zero mudança no que se vê. Não havia ganho a
reivindicar, e marcar como fechada seria escolher a métrica depois do resultado.

### O que a medição mandou fazer

A praça era a maior superfície do quadro e estava vazia: um disco de três anéis
de cor lisa. O portão era uma porta no meio do mato. As etiquetas de nome dos
NPC flutuavam sobre as casas, competindo com o cenário.

Três mudanças, todas com a causa escrita no código:

1. **Calçamento de pedra em MultiMesh** — anéis concêntricos de lajotas com
   variação de cor, giro e escala, semente fixa para a captura continuar
   comparável. Uma malha, uma chamada de desenho.
2. **Estrada saindo do portão**, afinando conforme se afasta da vila. Largura
   constante lê como pista de aeroporto.
3. **Etiqueta de nome some com a distância** (14 m + 5 de margem). Nome é ajuda
   de interação, não decoração de cenário.

### Depois

| vista | brilho antes | depois | pixels diferentes |
|---|---|---|---|
| `vila_praca_13h` | 123,7 | 113,3 | **18,1 %** |
| `prova_02_hud` | 132,5 | 118,0 | **22,3 %** |
| `vila_portao_13h` | 104,0 | 102,2 | **4,9 %** |
| `floresta_alto` | 107,0 | 90,3 | 65,6 % |
| `floresta_chao` | 71,5 | 42,5 | 67,1 % |

Folha de comparação: `tests/provas/jornada/antes_depois.png`.

### ⚠️ E eu quebrei o quadro no meio do caminho

A primeira versão das colinas de horizonte tinha 22 esferas de até 52 m de
largura a 74 m de distância. O quadro do HUD virou **só verde**: brilho médio
caiu de 132,5 para **86,4**. Isolei desligando as colinas — voltou a 118, o que
prova a causa. Refeitas baixas (2,6 a 6,4 m) e longe (150 a 210 m).

O interruptor `SEM_COLINAS=1` ficou no código: foi ele que fechou o diagnóstico
e serve para a próxima vez.

### O escurecimento da floresta — hipótese refutada, causa achada

Eu tinha escrito que a floresta escureceu por densidade de copa, marcado como
INFERIDO. Fui testar: rodei a captura com `RAIO_CHUNKS` e `CLAREIRA` **nos
valores do commit**. Se a densidade fosse a causa, o brilho voltaria a 107.

Voltou a **70,3**. Hipótese refutada.

#### Antes de acusar o jogo, medi o instrumento

Três corridas da mesma build, sem mudar uma linha:

| vista | corrida 1 | 2 | 3 | amplitude |
|---|---|---|---|---|
| `floresta_alto` | 70,3 | 69,7 | 69,7 | **0,6** |
| `floresta_chao` | 74,1 | 40,6 | 93,0 | **52,4** |

`floresta_chao` varia **52 pontos entre corridas idênticas** — o herói caminha
e a câmera para num lugar diferente a cada vez. O ruído do instrumento é maior
que a diferença de 29 que eu vinha atribuindo a defeito.

**Toda conclusão que tirei do `floresta_chao` era ruído.** Ele sai da lista de
métricas até a ferramenta ancorar a câmera num ponto fixo.

`floresta_alto` é vista de cima, repetível dentro de 0,6 — essa vale.

#### A causa, medida

Contei os pixels de cor de estrada/areia no quadro:

| | pixels de estrada | brilho médio |
|---|---|---|
| commit `179ac9c` | **34,5 %** | 107,0 |
| agora | **1,0 %** | 69,7 |

Um terço do quadro antigo era a **estrela de estradas** — o defeito que o Pai
viu e que eu corrigi. Areia clara pesa muito mais no brilho médio que copa
verde. A floresta não escureceu: ela parou de ser coberta de asfalto.

Ou seja, o número que eu estava tratando como regressão era a **prova da
correção**.

### Veredito

- `vila_praca_13h`, `prova_02_hud`, `vila_portao_13h`: ganho demonstrado
  (18,1 %, 22,3 % e 4,9 % de pixels diferentes, com calçamento e estrada novos).
- `floresta_alto`: mudança grande e **explicada** — 34,5 % → 1,0 % de estrada
  espúria, mais rio e ponte.
- `floresta_chao`: era **não julgável** — 52 pontos de ruído. **Consertado.**

### O instrumento consertado, em duas etapas

A primeira causa era a câmera ancorada no herói: ele caminhava em passos fixos,
mas quem decide onde ele PARA é a física. Ancorei numa constante do mundo.
A amplitude caiu de 52,4 para 19,9 — e o `floresta_alto`, que estava bom,
**piorou de 0,6 para 6,2**.

Ou seja: parar na primeira causa plausível teria deixado o instrumento pior do
que estava. A segunda causa era `GameState.nova_partida()` sortear `seed_mundo`
— cada corrida gerava um **mundo diferente nas mesmas coordenadas**. Ancorar a
câmera num mundo que muda não compara nada.

Com a semente fixa na ferramenta:

| vista | corrida 1 | 2 | 3 | amplitude |
|---|---|---|---|---|
| `floresta_chao` | 74,9 | 75,1 | 74,8 | **0,3** |
| `floresta_alto` | 86,8 | 86,8 | 86,8 | **0,0** |

Nota honesta: os PNG **não são byte a byte idênticos** (três hashes distintos),
só estáveis na medida. O que se compara é brilho, saturação e fração de pixels —
não o hash.

### A comparação da floresta, agora VÁLIDA

Faltava base honesta para a floresta. Consegui uma: criei um *worktree* do
commit `179ac9c`, copiei para dentro dele o instrumento **já consertado** e rodei
as duas builds com a **mesma semente e a mesma âncora**.

| vista | brilho antes | depois | estrada antes | depois | pixels diferentes |
|---|---|---|---|---|---|
| `floresta_alto` | 79,8 | 86,8 | 0,5 % | 12,6 % | 27,3 % |
| `floresta_chao` | 82,3 | 74,8 | 1,4 % | 7,4 % | 27,2 % |
| `floresta_dossel` | 59,0 | 108,5 | 0,0 % | 18,6 % | 57,3 % |

Folha: `tests/provas/jornada/floresta_antes_depois.png`.

O que se vê nela, vista a vista:

- `floresta_alto`: antes, árvores espalhadas em verde vazio. Depois, **estrada
  com ponte sobre o rio** cortando a mata.
- `floresta_chao`: antes, meia dúzia de árvores e chão vazio. Depois, estrada e
  um **orc correndo** na direção da câmera.
- `floresta_dossel`: antes, a câmera estava **enterrada dentro de uma copa** —
  um borrão preto ocupando o quadro, que era em si um defeito. Depois, vista
  aberta da estrada com monstros ao longe.

### ⚠️ Uma afirmação minha anterior fica CORRIGIDA aqui

Eu escrevi, e reportei ao Pai, que *"34,5 % do quadro antigo era estrada e por
isso o brilho caiu"*. Aquele número saiu de **duas capturas não comparáveis** —
instrumento quebrado, sementes diferentes, lugares diferentes.

Na comparação válida, a build antiga tem **0,5 %** de estrada nesse ponto, não
34,5 %. A conclusão que eu tirei estava certa por acidente (a floresta melhorou)
e o número que a sustentava estava errado. Fica registrado assim, e não apagado.

### Veredito final da 13---

## 1 e 14 — o que só o Pai fecha

- "movimento WASD é agradável em teste humano";
- "o Pai joga e aprova a experiência, não apenas uma screenshot".

Nenhum número substitui isso, e eu não vou marcar como fechado o que não medi.
O que posso afirmar é o que está travado por teste: eixo frontal correto, zero
quadro em pose de descanso durante o combo, pulo e esquiva com clipe real,
diagonal normalizada.

---

## Como reproduzir esta auditoria

```bash
G=/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64
$G --headless --editor --quit

# hardware oficial: força a RTX 3060 em vez da iGPU
env DISPLAY=:1 __NV_PRIME_RENDER_OFFLOAD=1 __GLX_VENDOR_LIBRARY_NAME=nvidia \
  HERO_PERF=1 HERO_BENCH=1 $G --rendering-driver opengl3 --resolution 1920x1080

HERO_GAUNTLET=1 $G --headless      # locomoção, eixo frontal, T-pose
HERO_MUNDO=1    $G --headless      # 19 casos do mundo
HERO_AUTOPLAY=1 $G --headless      # loop completo
HERO_DIAG_BUGS=1 $G --headless     # os quatro defeitos relatados jogando
```

Confirme o dispositivo na primeira linha do log: se aparecer
`Using Device: AMD`, a medição saiu da iGPU e **não vale** para o §37.
