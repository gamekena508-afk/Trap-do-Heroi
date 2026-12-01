# Handoff for Claude

- Treat `assets/modelos/heroi/heroi_rigged.glb` as the current hero candidate;
  do not judge the old placeholder captures as the final visual state.
- The rigged export came from Mesh2Motion commit
  `118791c930e2b7be48231b3b33ee87328916ca06` and contains 66 bones plus five
  selected actions: `Death_A`, `Idle_A`, `Jog`, `Sword_Regular_Combo`, `Walk`.
- `scripts/heroi.gd` loads the rigged asset first and keeps the original mesh
  only as a missing-asset fallback. Blender 5.1.2 measured the promoted export
  as already Y-up; do not add a -90 degree X rotation to the gameplay model.
- The latest official capture includes `tests/prova_01_menu_inicial.png`,
  `tests/prova_03_vila.png`, `tests/prova_05_floresta.png`,
  `tests/prova_06_combate.png`, `tests/prova_07_pickup.png`,
  `tests/prova_08_ui_inventario.png`, and `tests/prova_10_try_again.png`.
- The pickup checkpoint visibly stages the real `assets/modelos/arma/arma.glb`
  and the runtime log records `pickup GLB staged: true` and
  `pickup collected: true`.
- `scripts/autoload/ui_manager.gd` now sizes CanvasLayer screens to the real
  viewport and centers modal panels explicitly. `tests/prova_08_ui_inventario.png`
  and `tests/prova_10_try_again.png` are the post-fix centered captures.
- `scripts/npc.gd` uses `ModelLib.carregar` for grounded NPC/cow placement;
  `tests/prova_02_hud.png` shows the village NPC standing on the plaza.
- The runtime proof logged `animation_player=true`, `clips=true`, and
  `hand_attachment=true`, and completed with exit code 0. Review those same
  states for deformation, lighting, camera framing, and UI hierarchy; the
  professional visual gate remains open because the captured world is still a
  prototype baseline.
- The latest visual pass is in `scripts/world_style.gd`, `scripts/vila.gd`,
  `scripts/floresta.gd`, and `scripts/ui/hud.gd`: it adds continuous ground
  variation, controlled fog/light, a village plaza/path/lanterns/trees, and
  framed HUD panels. `tests/prova_06_combate.png` is captured during an active
  attack; use it for the same-state review. The professional visual gate is
  still open.
- `assets/modelos/goblin/goblin_rigged.glb` is the first verified enemy rig.
  It came from Mesh2Motion Human with `Death_A`, `Hit_Knockback`, `Idle_A`,
  `Sword_Attack`, and `Walk`; `scripts/inimigo.gd` keeps the static goblin as
  fallback. The Godot headless proof is in
  `tests/mesh2motion_goblin_run.json`; do not promote the result as AAA without
  a same-state visual review. The final post-write headless run exposes two
  audio stream leak lines at shutdown; keep this as a follow-up maintenance
  item, not as rig proof.
- `assets/modelos/cavaleiro/cavaleiro_rigged.glb` is the second verified enemy
  rig. It uses the same five clips and is validated in
  `tests/mesh2motion_cavaleiro_run.json`; `debug_shots.gd` now checks both
  goblin and cavaleiro `Skeleton3D` plus `AnimationPlayer` contracts.
- `assets/modelos/dragao_jovem/dragao_jovem_rigged.glb` is the verified Dragon
  template slice. It contains `Fly_Flap`, `Fly_Glide`, `Idle`, `Rest_Pose`, and
  `Walk`; `tests/mesh2motion_dragao_jovem_run.json` and
  `tests/blender_dragao_jovem_audit.json` hold the asset proof. The generic
  enemy loader resolves Dragon clip aliases and `debug_shots.gd` validates the
  young-dragon skeleton and animation contract. The production boss now uses
  `assets/modelos/dragao_anciao/dragao_anciao_rigged.glb`; Blender verified one
  99-bone armature, one skinned mesh, and five deforming actions, while Godot
  logged `variant=vharkul animation_player=true skeleton=true clips=true
  upright=true` with exit code 0. The original GLB remains untouched. Exact
  hashes and commands are in `tests/mesh2motion_dragao_anciao_run.json` and
  `tests/blender_dragao_anciao_audit.json`; this is technical proof, not AAA
  visual approval. The three-frame drain and synchronous player free are
  implemented, but later verbose runs still identify two retained audio
  objects; audio shutdown remains `PARTIAL`.
- The forest return portal was corrected from an overexposed white disk to an
  emissive torus plus translucent core in `scripts/floresta.gd`. Godot import
  and the Xvfb graphical autoplay exited 0; proof is in
  `tests/postcheck_portal_landmark.json` and `tests/prova_05_floresta.png`.
  Treat this as a targeted landmark correction, not AAA approval.
- `tests/prova_boss_vharkul.png` is the dedicated close checkpoint for the
  ancient dragon. `scripts/inimigo.gd` adds only a restrained Vharkul rim light;
  `tests/postcheck_boss_visual.json` records the Godot proof. Review the boss
  state at the same viewport before making any AAA claim.
- The forest location toast is now a framed HUD banner in `scripts/ui/hud.gd`.
  The parse error from the first edit was corrected; headless and graphical
  autoplay now pass with no script errors. Evidence is in
  `tests/postcheck_hud_toast_banner.json` and `tests/prova_05_floresta.png`.
- The latest post-write visual pass keeps the Mesh2Motion exports upright,
  strengthens the forest palette, and replaces the return-gate slab with a
  lit stone portal in `scripts/floresta.gd`. Evidence is in
  `tests/runtime_visual_landmark_fix_headless.log` and
  `tests/runtime_visual_landmark_fix_xvfb.log`; the world remains a stylized
  prototype and is not promoted as AAA.

## 2026-08-25 controls and NPC T-pose correction

- `scripts/autoload/event_bus.gd` maps `Space` to `pular` and `Shift`/`K` to
  `esquivar`; `Space` is no longer a dodge input.
- `scripts/heroi.gd` adds a grounded jump impulse, one-jump-at-a-time state,
  gravity/landing feedback, and clip/procedural fallbacks for jump and roll.
- `scripts/npc.gd` no longer clones the protagonist as a village fallback.
  Villager roles load `assets/modelos/aldeao/aldeao_rigged_anime.glb`; the
  blacksmith loads `assets/modelos/anao/anao_rigged_anime.glb`. Both are clean
  T-pose -> Meshy -> Mesh2Motion -> Blender LOD exports with `Idle_A`, `Walk`,
  `Jog`, `Idle_Talking`, and `Greeting`.
- The runtime gate checks the exact asset path, skeleton, all five clips, and
  active idle. The official headless run recorded 4/4 in
  `tests/runtime_npc_anime_v1_headless.log`; the village frame is
  `tests/prova_npcs_anime_v1.png`.
- The current village frame still visibly fails the professional environment
  and UI target: procedural box houses, sphere trees, flat plaza, and prototype
  HUD remain. `CORRECTION_PLAN.md` keeps the broader reference prompt open.
- A real `claude-opus-5` high-effort visual implementation attempt used
  `tests/runs/opus_visual_slice_prompt_20260825.md`, but produced no output and
  no file writes across two no-progress checks. Do not describe that visual
  slice as delivered.
- `scripts/ui/hud.gd` displays the new controls in a framed bottom-center bar.
- `scripts/autoload/debug_shots.gd` validates NPC coverage, jump, dodge, and
  input actions and writes `tests/postcheck_controls_npc.json` during autoplay.


## 2026-08-26 — entrega de locomoção, mundo vivo e interface (Kurt)

Leia isto antes de mexer em qualquer coisa deste projeto.

### O que mudou de arquitetura

- **Animação não é mais `play()` solto.** `scripts/anim_maquina.gd` monta um
  `AnimationTree` com máquina de estados e blend space 1D dirigido pela
  velocidade real. `scripts/anim_lib.gd` transfere clipes da biblioteca
  Mesh2Motion para o rig. Herói, NPC e inimigo humanoide usam o mesmo caminho.
- **`assets/animacoes/humano_acoes.glb`** é gerado por
  `tools/anim_pipeline/extrair_acoes.py`. Não edite o GLB à mão; edite
  `acoes_humano.json` e rode o script.
- **Cache por rig.** `AnimLib.preparar()` e `AnimMaquina.construir(..., chave_rig)`
  compartilham biblioteca e grafo entre instâncias do mesmo modelo. Sem isso o
  FPS mínimo da floresta caía para 6.
- **Autoloads novos**: `RelogioMundo`, `Config`, `CristaisManager`,
  `Exploracao`, `QuestDB`, `MundoPersistente`, `ReceitaDB`, `VozNpc`, `Dialogo`.
- **`scripts/ui/ui_tema.gd` (`UITema`) é o sistema visual único.** Toda tela
  passa por ele. Não invente `StyleBoxFlat` solto numa tela nova.
- **`scripts/vila_arte.gd` (`VilaArte`)** tem as peças autorais da vila.
  Casa, árvore, cerca, portão, fonte, cristal, lanterna e adereços.

### A armadilha que já custou caro: eixo frontal

A frente do modelo é **`+basis.z`**, não `-basis.z`. Foi medido por captura
(`tests/provas/eixo_camera_em_Z_positivo.png`), não deduzido. Use
`Heroi.frente()` / `Inimigo.frente()`. Se você escrever `-basis.z` de novo, o
caso `eixo_frontal` do `HERO_GAUNTLET` quebra — e é para quebrar mesmo.

Exceção legítima: `Camera3D` olha para `-Z` por convenção do Godot. O lock-on
usa `-camera.global_transform.basis.z` de propósito e está certo.

### A armadilha do instrumento: mundo compartilhado

`get_tree().current_scene` e uma cena criada à mão **compartilham o mesmo
`World3D`**. Duas vezes isso estragou medição nesta sessão: o herói de teste
nasceu em cima da colisão da fonte da praça (topo em y = 1,0) e a captura do
eixo pegou o menu por cima. Em qualquer ferramenta de teste que monte o próprio
mundo, faça `get_tree().current_scene.free()` antes.

### A armadilha do tempo: `physics_frame` chega antes do passo

O sinal `physics_frame` é emitido **antes** do processamento de física, e a
`AnimationTree` só resolve `travel()` depois de processar — e ainda espera o
cross-fade anterior terminar. Ler `estado_atual()` um quadro depois de mandar
`ir_para()` dá o estado velho. Verifique dentro de uma janela (10–15 quadros),
não no quadro seguinte.

### Como provar que não quebrou

```bash
G=/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64
$G --headless --editor --quit          # registra class_name novo
HERO_GAUNTLET=1 $G --headless          # PASS
HERO_MUNDO=1    $G --headless          # PASS
HERO_AUTOPLAY=1 $G --headless          # LOOP COMPLETO VALIDADO
```

Se você criou um `class_name` novo e não rodou `--editor --quit`, o autoload
`DebugShots` deixa de compilar e o jogo sobe sem nenhuma bateria — silenciosamente.

### O que continua aberto

Está listado, item a item, em
`tests/referencial/aqui/ESTADO_APOS_ENTREGA_20260826.md`. O maior de todos:
**o Pai ainda não jogou esta build**. Nenhum número substitui isso.


## 2026-08-26 (tarde) — geração de asset, T-pose e coleta

### A regra de geração, atualizada por ordem do Pai

- **Personagem, NPC e monstro complexo → Meshy** (sem teto de gasto).
- **Cenário e item → Neural4D** (`neural4d_3d.py`, 6610 pontos medidos).
- **Peças separadas** obrigatórias em tudo que vai ser animado.
- Criatura **sem pose humana** não recebe o template Humano do Mesh2Motion.

`PLANO_MESTRE.md` §4, §5 e §8 e `CORRECTION_PLAN.md` foram reescritos. O texto
antigo dizia "teto 500 créditos" e "Neural4D é fallback de censura" — as duas
frases contradiziam o dono e foram **corrigidas, não complementadas**.

### O que a medição corrigiu no próprio plano

Escrevi no plano "orçamento de malha na origem com `--faces`, não decimação
depois". **Estava errado.** A API do Neural4D recusa orçamento baixo:
`faceNum` para `mesh_quality=high` tem de ficar entre 500 000 e 1 000 000, e
`standard` devolveu **499 975 faces + duas texturas 4096²** num GLB de 20,3 MB
para **uma** árvore. A floresta inteira do jogo tem ~700 mil triângulos.

O orçamento virou etapa de pós-processamento:
`tools/neural_pipeline/preparar_asset.py` (Blender headless) decima por objeto,
encolhe textura, normaliza altura e apoia no chão.

**Número que funciona, medido:** árvore a **8 000 faces / 512²** = 938 KB, copa
sólida. A 2 500 faces a decimação COLLAPSE **abre buraco na folhagem**.

### Como a arte gerada entra sem quebrar nada

`scripts/cenario_lib.gd` (`CenarioLib`) é o **único ponto de troca**: se o GLB
existe em `assets/modelos/cenario/`, ele é usado; se não existe, `VilaArte` usa
a peça procedural. O jogo nunca fica sem a peça, e trocar arte não mexe na cena.

### T-pose no ataque — causa e trava

O Pai relatou "às vezes pisca pra T-pose ao atacar". Causa: o hit stop fazia
`AnimationTree.active = false`, e **árvore desligada devolve o esqueleto à pose
de descanso**. Trocado por um `AnimationNodeTimeScale` na raiz — a máquina de
estados agora vive dentro de um `AnimationNodeBlendTree`.

Consequência: o caminho do playback virou `parameters/Maquina/playback`, e a
lista de `parameters/` **só existe depois que a árvore entra na cena**. Por isso
`tree_root` é definido **após** `add_child` e o playback é buscado sob demanda
por `_pb()`. Ignorar isso quebrou 4/4 NPCs numa iteração.

Trava: caso `sem_tpose` do `HERO_GAUNTLET` compara **cada osso** com a pose de
descanso a cada quadro do combo. Medido: 110 quadros, hit stop presente,
**0 quadros em pose de descanso**.

### Coleta e venda

`scripts/recurso.gd` (`Recurso`): árvore/moita colhível com `[E]`, vira toco,
persiste em `MundoPersistente` e some do jogo até a regra mandar voltar.

⚠️ Armadilha que já mordeu: quem cria o nó chama `add_child` **antes** de
`configurar()`, então a checagem de "já colhido" **não pode** ficar no `_ready`
— a chave ainda está vazia e a árvore renascia. A checagem vive em `configurar`.

## 2026-08-26 (fim de tarde) — fases de chefe, silhueta de NPC e acessórios

### Fases de combate do chefe (§29)

`scripts/inimigo.gd` ganhou `FASES_CHEFE` — três degraus por fração de HP
(100 %, 65 %, 30 %). A virada não é só número: o chefe **para**, ruge por 1,1 s
com o anel de telegrafo aberto, muda a cor da rim light, ganha multiplicador de
velocidade e de dano, e a trilha sobe de camada (`chefe` → `chefe_furia` →
`chefe_final`). O HUD mostra losangos `◆◆◇` e dá um pulso no painel.

Regras que estão travadas por teste (`HERO_MUNDO`, caso `fases_chefe`):

- a fase **nunca regride** — curar o chefe não devolve a leitura visual;
- toda virada tem janela de rugido (sem ela, a mudança acontece no meio de um
  combo e o jogador não lê nada);
- durante o rugido a IA não decide, senão o próprio rugido é cancelado no
  quadro seguinte;
- `boss_encerrado` limpa as **três** camadas de trilha, não só a base.

### Acessórios por osso — o que a medição derrubou

`scripts/acessorio_lib.gd`. Três hipóteses minhas caíram no mesmo dia:

1. **Euler fixo por peça, igual para todo rig.** Falso: `aldeao_rigged_anime`
   tem `hand_r` com Y=(-1, 0, 0); `elfa_rigged` tem Y=(-0.92, -0.23, 0.32).
   O Mesh2Motion ajustou a elfa em pose natural, não em T-pose.
2. **Declarar no espaço do mundo e converter pela inversa da pose do osso.**
   Não sobrevive à animação: a compensação é calculada uma vez, em descanso, e
   a mão se move. Medido: o cajado foi parar em y = 2,97 m.
3. **Fatiar a malha do Meshy em peças.** 726 cacos de 10–24 cm.

O que ficou: deslocamento e rotação no **espaço do osso**, calibrados por
captura. O laço fecha em `tests/inventario_inimigos.json`, que traz
`centro_mundo` e `tamanho_mundo_m` de cada peça. Exemplo real: cajado em
y = -1,35 → centro 2,97 m (peça voando); y = +0,60 → centro 1,14 m (a mão).

⚠️ **Armadilha silenciosa:** escrever `peca.basis` direto **apaga a escala** que
o `ModelLib` aplicou para normalizar a altura. A peça some da tela e **nenhum
erro aparece no log**. Use `rotation_degrees`.

⚠️ Segunda armadilha, minha: uma edição por script comeu o dicionário
`ACESSORIOS` inteiro e o arquivo parou de compilar. Passei três capturas
tentando entender por que o acessório "sumiu" antes de ler o log, que dizia
`Parse Error: Identifier "ACESSORIOS" not declared`. Leia o log antes da imagem.

### Silhueta própria por função de NPC (§7)

Guarda, mercador e aldeão continuam com o mesmo corpo — o que os separa são as
peças presas por osso: `guarda` = elmo + lança, `mercador` = mochila,
`aldeao` = chapéu de palha, `ferreiro` = martelo. `AcessorioLib.POR_FUNCAO_NPC`
+ `equipar_npc` em `scripts/npc.gd`. O autoplay cobra: se a arte existe no disco
e a peça não prendeu, reprova.

### Cristal branco ao meio-dia

`tests/provas/vila_portao_13h.png` mostrava o cristal como **cone de gesso**,
sem traço do ciano. Causa somada: `metallic = 0.35` com `roughness = 0.18` sob
sol direto e tonemap filmic satura o especular, o albedo já vinha clareado, e a
emissão empurrava o resto para 1.0. Corrigido com albedo escurecido, metálico
zerado, especular desligado e um **núcleo interno sem sombreamento** — é ele que
garante a cor com o sol a pino. A forma virou três lascas em vez de um cone.

`CristaisManager` procura o filho chamado **"Corpo"** para escurecer o cristal
danificado; a lasca principal mantém esse nome de propósito, e cada lasca tem
material próprio (compartilhado, o dano parcial sumiria).

### Regra de geração, confirmada pelo Pai

- **Personagem, NPC e monstro complexo → Meshy** (sem teto de gasto).
- **Cenário e item → Neural4D.**

`CenarioLib.inventario()["sem_arte"]` está **vazio**: todas as peças de cenário
declaradas têm arte gerada.

## 2026-08-26 (noite) — §13: árvore, guarda/aparo, pity e telemetria

### Árvore de habilidades — o que faz dela uma decisão

`scripts/autoload/habilidades.gd`. Três ramos (Lâmina, Guarda, Trilha), quatro
nós cada. Duas travas:

1. **Ápice exclusivo** — comprar um tranca os outros dois naquela partida.
2. **Orçamento fechado** — MEDIDO: 35 pontos no nível 30 contra **42** de custo.

⚠️ A primeira versão custava 27 e eu tinha **escrito no docstring** que custava
39, número que nunca calculei. O caso `habilidades` do `HERO_MUNDO` derrubou a
afirmação comparando `pontos_totais()` com `custo_total_arvore()` de verdade.
Regra que fica: número em comentário sai de medição ou não entra.

Respec custa 250 de ouro e **não devolve o ápice**. O gasto é recalculado da
lista de comprados no `de_dicionario`, nunca lido do save.

### Bloqueio e aparo (o que faltava para o ramo Guarda existir)

Descobri ao ligar os efeitos que "Pé Firme", "Leitura" e "Contragolpe"
apontavam para um sistema que **não existia** — nó vazio é propaganda. Então o
bloqueio foi implementado: `L` ou botão direito, segurando. Os primeiros
`JANELA_APARO` (0,22 s) são **aparo**: anulam o dano e batem de volta.
Depois vira guarda comum, que só reduz.

MEDIDO no caso `guarda_aparo`: 40 de dano sem guarda, 22 com guarda, **0** com
aparo; e o nó "Leitura" transforma em aparo o que a 1,2× da janela não era.

⚠️ `_ler_comandos` não recebe `delta`. O cronômetro da guarda anda por
`_t_estado`, com piso em zero — sem o piso, a guarda ficaria eternamente
"dentro da janela" depois de um pouso, porque `_t_estado` zera na troca de
estado.

### Pity de loot

`ItemDB` conta a seca e força Raro em 8 e Épico em 30. MEDIDO em 4 000
sorteios: pior seca 7 e 29, curva preservada (2347/1024/497/132). O contador de
Épico **não** zera ao cair um Raro — senão um Épico quase devido seria adiado.

### Telemetria é LOCAL

`user://telemetria.json`, escrita atômica. Nada sai da máquina, nada carrega
identificador do dono. O tempo de kill conta a partir do **primeiro dano**
naquele inimigo; do spawn mediria caminhada.

### A armadilha do viewport na interface

`tests/prova_06_ui_habilidades_tela.png` pegou a tela de habilidades vazando
pela direita. Causa: tirei a largura da coluna de `UIManager.area_util()`, que
mede o **viewport** (1920 de base — `--resolution` muda a janela, não o
viewport), enquanto o painel é limitado a `TAM.x` por `centralizar`. Três
colunas de ~587 dentro de um painel de 1180.

**Largura de coluna sai do painel, nunca do viewport.**
