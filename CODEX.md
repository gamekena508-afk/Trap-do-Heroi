# Codex Handoff

## 2026-08-25 rigging pass

Codex audited the project and found that the original hero GLB imported in
Blender as a mesh without an armature or actions. Mesh2Motion was cloned into
`tools/mesh2motion-app`, installed with Node `v26.4.0`, and built successfully.
The local app accepted the hero GLB, used its Human rig, completed skinning,
and exposed 162 human animations. Five actions were selected and exported.

Evidence asset: `tools/rigged-exports/exported-model.glb`.
Promoted candidate: `assets/modelos/heroi/heroi_rigged.glb`.
Candidate SHA-256: `4005c3087105c7165227ebaad667932c780e59708dd20489efd5513c6e261820`.
Blender imported the candidate with one 66-bone armature and the five expected
actions. Godot runtime capture after the code change remains open.

Codex-owned proof: the official Godot 4.7 binary was run with
`HERO_AUTOPLAY=1 xvfb-run` and the compatibility renderer. It exited 0 after
capturing the menu, village, forest, combat, inventory, and death states. The
autoplay log verified `animation_player=true`, all five expected clips, and
`hand_attachment=true`; it also verified enemy defeat, level 1 -> 3, and
save/load `true`. The loot path previously raised a typed-array runtime error
in `scripts/autoload/item_db.gd:11`; the typed branch assignment was corrected
and the final run produced no script error.

The professional/AAA visual gate remains open. Claude owns the visual review
of the post-write captures; Codex must not claim AAA quality from static
metadata or a passing gameplay loop. The current technical handoff is the
rigged hero integration, hand-bone equipment attachment, and clean autoplay
runtime.

## 2026-08-25 pickup validation pass

Codex corrected `scripts/autoload/fx.gd` so equipment pickups load the matching
GLB through `ModelLib.carregar`, keep the colored cube for unsupported types,
reuse one rarity color for the label/toast, and stop the looping tween before
freeing a collected pickup. `scripts/autoload/debug_shots.gd` now creates one
deterministic epic sword checkpoint, captures it before collection, and moves
the hero onto it for collection proof.

The official import command exited 0 after the patch. The official
compatibility-renderer run with `HERO_AUTOPLAY=1 xvfb-run` also exited 0 and
logged `pickup GLB staged: true`, `pickup collected: true`,
`save/load OK: true`, and `LOOP COMPLETO VALIDADO`; this run emitted no
`ObjectDB` leak warning. The capture is
`tests/prova_07_pickup.png`, and the latest inventory capture is
`tests/prova_08_ui_inventario.png`.

The shared quality-gate script specified by the global contract was not
present at `/home/julianshin/Documentos/serio/plano/runtime/agent_quality_gate.py`
in this workspace, so no quality-gate artifact is claimed. The AAA visual gate
remains open for Claude's same-state perceptual review.

## 2026-08-25 UI and grounding pass

Codex fixed the CanvasLayer layout contract in `scripts/autoload/ui_manager.gd`
by sizing each screen to the actual viewport and centering modal controls with
explicit pixel rectangles. Inventory, shop, forge, quests, pause, credits, and
death screens now share that placement path; the HUD uses explicit viewport
positions for the counters, toast, and minimap. Inventory icons are ASCII-safe
tokens, inventory text uses a dark parchment-readable color, and the death
screen now displays `-10%` instead of the previous literal `-10%%`.

Codex also changed `scripts/npc.gd` to load NPC and cow GLBs through
`ModelLib.carregar`, normalizing their feet to the ground. The credits screen
no longer exposes provider/tool names to visitors.

The official Godot import command exited 0 after this pass. The official
compatibility-renderer autoplay exited 0 and logged
`animation_player=true`, `clips=true`, `hand_attachment=true`,
`pickup GLB staged: true`, `pickup collected: true`, `save/load OK: true`, and
`LOOP COMPLETO VALIDADO`, with no `ObjectDB` leak warning. The refreshed
captures are `tests/prova_02_hud.png`, `tests/prova_08_ui_inventario.png`, and
`tests/prova_10_try_again.png`. The AAA visual gate is still open for Claude's
independent perceptual review.

## 2026-08-25 visual baseline pass

Codex added `scripts/world_style.gd` and applied it to the village and forest
for continuous procedural ground variation, controlled sky/fog, filmic tone
mapping, and shadowed directional lighting. The village now has a central
plaza, a gate path, lantern lights, and boundary trees; `scripts/ui/hud.gd`
frames the main status readouts. The autoplay capture was changed so
`tests/prova_06_combate.png` records the first attack while damage feedback is
visible. The official import and compatibility-renderer runtime completed with
exit code 0 after these writes; the visual gate remains open for Claude's
perceptual review because the world is still a stylized production baseline,
not a final AAA environment.

## 2026-08-25 enemy rigging slice

Codex used the staged Mesh2Motion app at commit
`118791c930e2b7be48231b3b33ee87328916ca06` to process the original goblin with
the Human template. The staging export was promoted to
`assets/modelos/goblin/goblin_rigged.glb` without overwriting the static source.
Blender 5.1.2 verified one 66-bone armature, one skinned mesh, five actions,
and non-zero vertex deformation for all five sampled clips. The exact hashes,
parameters, commands, and evidence paths are in
`tests/mesh2motion_goblin_run.json`.

`scripts/inimigo.gd` now prefers the rigged goblin, normalizes it through
`ModelLib`, preserves the promoted export's measured Y-up orientation, maps idle/walk/attack/hit/death clips,
and retains the static fallback. The official Godot import exited 0. The
official headless runtime exited 0 and logged
`enemy rig: variant=goblin animation_player=true clips=true`, enemy defeat,
pickup collection, save/load, and `LOOP COMPLETO VALIDADO` in
`tests/runtime_goblin_headless.log`. The compatibility-renderer capture reached
the enemy rig and produced `tests/prova_06_combate.png`, but its full visual
autoplay was too slow under llvmpipe; same-state perceptual review remains
`NOT VERIFIED`. The final post-write headless run exposes two leaked audio
stream instances at shutdown; the verbose evidence identifies AudioStreamWAV
and AudioStreamPlaybackWAV, so this remains a follow-up maintenance item rather
than rig proof.

## 2026-08-25 cavaleiro and audio lifecycle slice

Codex repeated the local Mesh2Motion Human workflow for the original
`assets/modelos/cavaleiro/cavaleiro.glb`. The staged export was promoted to
`assets/modelos/cavaleiro/cavaleiro_rigged.glb`; the original file remains
untouched. Blender 5.1.2 verified one 66-bone armature, one skinned mesh, and
non-zero vertex deformation for `Death_A`, `Hit_Knockback`, `Idle_A`,
`Sword_Attack`, and `Walk`. Evidence is in
`tests/mesh2motion_cavaleiro_run.json` and
`tests/blender_cavaleiro_audit.json`.

The generic enemy loader now discovers both rigged assets through the existing
`<base>_rigged.glb` convention. The post-write Godot import exited 0. The
headless autoplay exited 0 and logged both
`variant=goblin animation_player=true skeleton=true clips=true` and
`variant=cavaleiro_trevas animation_player=true skeleton=true clips=true`,
followed by enemy defeat, pickup collection, save/load, and
`LOOP COMPLETO VALIDADO` in `tests/runtime_enemy_rigs_audio_final.log`.

Codex also strengthened `scripts/autoload/audio_manager.gd` to track SFX
players and synchronously stop/free all audio children at shutdown. The run
still reports two `ObjectDB` instances identified as `AudioStreamWAV` and
`AudioStreamPlaybackWAV`; the shutdown issue is therefore `PARTIAL`, not fixed.
The visual AAA gate remains `NOT VERIFIED` and needs same-state perceptual
review.

## 2026-08-25 young dragon rigging slice

Codex used the local Mesh2Motion Dragon template on the original
`assets/modelos/dragao_jovem/dragao_jovem.glb`. The staged export was promoted
to `assets/modelos/dragao_jovem/dragao_jovem_rigged.glb`; the source remains
untouched. Blender 5.1.2 verified one 99-bone armature, one skinned mesh, and
non-zero deformation for `Fly_Flap`, `Fly_Glide`, `Idle`, and `Walk`; the
`Rest_Pose` action is static by design. The exact hashes and parameters are in
`tests/mesh2motion_dragao_jovem_run.json` and
`tests/blender_dragao_jovem_audit.json`.

`scripts/inimigo.gd` now resolves role aliases for humanoid and Dragon clips,
including attack and fallback hit/death playback. `debug_shots.gd` validates
the young Dragon in addition to goblin and cavaleiro. The post-write Godot
import exited 0 and the official headless autoplay logged
`variant=dragao_jovem animation_player=true skeleton=true clips=true`, enemy
defeat, pickup collection, save/load, and `LOOP COMPLETO VALIDADO` in
`tests/runtime_enemy_rigs_dragon.log`.

Two local Mesh2Motion attempts reached the five Dragon animations but hung
during GPU readback. A later staged run succeeded after using the clean
decimated copy, without overwriting the original. The promoted
`assets/modelos/dragao_anciao/dragao_anciao_rigged.glb` has one 99-bone
armature, one skinned mesh, five actions, and non-zero deformation in the
Blender audit. The post-write Godot import and headless runtime both exited 0
and logged `variant=vharkul animation_player=true skeleton=true clips=true
upright=true`. Structured evidence is in
`tests/mesh2motion_dragao_anciao_run.json` and
`tests/blender_dragao_anciao_audit.json`. The professional AAA visual gate
remains `NOT VERIFIED` and still requires independent same-state perceptual
review.

## 2026-08-25 orientation and forest landmark correction

The same-state captures showed the imported hero lying horizontally. A Blender
5.1.2 audit of `assets/modelos/heroi/heroi_rigged.glb` measured the character
mesh at approximately `(0.765, 0.481, 1.814)` with zero source rotation, so the
extra gameplay `-90` degree X rotation was removed from the hero and enemy
loaders. `scripts/model_lib.gd` now measures an opt-in Z-up path before applying
that rotation, without forcing it onto the promoted Mesh2Motion exports.

The forest pass also replaced the flat return-gate marker with a stone portal
and cyan light, and adjusted the forest sky/fog/light balance. The official
Godot import exited 0. The post-write headless runtime exited 0 with hero,
goblin, knight, and young-dragon rig checks, pickup collection, save/load, and
`LOOP COMPLETO VALIDADO`; evidence is in
`tests/runtime_visual_landmark_fix_headless.log`. The compatibility renderer
reached `tests/prova_05_floresta.png` and `tests/prova_06_combate.png`, where
the characters are upright and combat deformation is visible. The portal and
lighting are an incremental visual pass, not proof of AAA quality; that gate
remains `NOT VERIFIED`. That older run retained an audio warning, while the
latest final recheck is recorded separately below. The autoplay shutdown path
now drains three process frames after `AudioManager.desligar()` so queued audio
players can retire before Godot exits.

## 2026-08-25 ancient dragon final recheck

After the ancient-dragon records and handoffs were written, the official Godot
4.7 import exited 0 in `tests/import_dragao_anciao_final.log`. The subsequent
headless compatibility runtime exited 0 in
`tests/runtime_dragao_anciao_final.log` and logged
`variant=vharkul animation_player=true skeleton=true clips=true upright=true`,
pickup collection, save/load, and `LOOP COMPLETO VALIDADO`. The earlier clean
recheck and the later two-instance warning are both retained as evidence. The
three-frame drain acceptance proof is in
`tests/import_audio_free_final.log` and
`tests/runtime_audio_free_final.log`: both commands exited 0 and the gameplay
markers passed, but verbose output still reports two retained objects,
`AudioStreamWAV` and `AudioStreamPlaybackWAV`. Audio shutdown is therefore
`PARTIAL`; the latest evidence is preserved rather than promoted as a fix.
The cross-run evidence is structured in
`tests/audio_shutdown_probe.json`. The AAA visual gate remains `NOT VERIFIED`
pending independent same-state perceptual review.

## 2026-08-25 portal landmark correction

Same-state graphical capture showed the forest return portal as an overexposed
white disk. Codex replaced that mesh with a restrained emissive torus and a
translucent core in `scripts/floresta.gd`, preserving the existing collision
area and portal light. The official Godot import and Xvfb graphical autoplay
both exited 0; the refreshed forest and combat captures are recorded in
`tests/postcheck_portal_landmark.json`. The renderer used Mesa llvmpipe and
reported unsupported V-Sync; independent AAA perceptual approval remains
`NOT VERIFIED`.

## 2026-08-25 Vharkul visual checkpoint

The previous technical boss proof had no dedicated close frame. Codex added a
debug-only camera checkpoint and a restrained `VharkulRimLight` in
`scripts/inimigo.gd` so the ancient dragon's silhouette and materials are
readable without changing its stats, collision, or combat flow. The official
Godot import and Xvfb autoplay exited 0; the boss capture is
`tests/prova_boss_vharkul.png` and the structured evidence is
`tests/postcheck_boss_visual.json`. The renderer used Mesa llvmpipe with an
unsupported V-Sync warning; independent AAA perceptual approval remains
`NOT VERIFIED`.

## 2026-08-25 HUD toast readability correction

The forest location message was previously a low-contrast floating label. Codex
replaced it with a framed toast banner and extended its readable interval to
three seconds in `scripts/ui/hud.gd`. The first graphical attempt exposed an
indentation parse error; that regression was corrected, and the subsequent
headless and Xvfb runs exited 0 with no script errors, boss checkpoint, pickup,
save/load, and loop completion. Evidence is in
`tests/postcheck_hud_toast_banner.json`. The renderer warning and independent
AAA visual gate remain explicit.

## 2026-08-25 controls and NPC T-pose correction

This slice followed the referential folder's critical order: repair movement and
T-pose before expanding the RPG systems. The original source assets were
preserved; no approved GLB was overwritten.

- `scripts/autoload/event_bus.gd`: `Space` is `pular`; `Shift` and `K` are
  `esquivar`.
- `scripts/heroi.gd`: grounded jump with `IMPULSO_PULO=7.2`, no mid-air repeat,
  gravity/landing feedback, and safe animation fallback when the promoted hero
  lacks a `Jump`/`Dodge` clip. The existing roll remains the Shift action.
- `scripts/npc.gd`: detects that the village humanoid sources have no
  `AnimationPlayer`, then uses the already promoted hero rig as a temporary
  same-style NPC fallback. The runtime gate found `4/4` humanoid NPCs with a
  `Skeleton3D` and `AnimationPlayer`; dedicated aldeao/anão exports are still
  pending and must be generated in staging through Mesh2Motion before visual
  promotion.
- `scripts/ui/hud.gd`: adds the bottom-center control legend matching the new
  contract.
- `scripts/autoload/debug_shots.gd`: the regression path now checks NPC rig
  coverage, jump state, dodge state, `pular`/`esquivar` actions, and writes the
  structured postcheck `tests/postcheck_controls_npc.json`.

Pre-write runtime evidence from the official Godot binary showed `jump active:
true`, `dodge active: true`, `npc animation coverage: 4/4`, enemy rig checks,
pickup, save/load, and loop completion. The final post-write record is the
authoritative artifact. The known `AudioStreamWAV`/`AudioStreamPlaybackWAV`
shutdown leak remains partial; it is not conflated with the animation fix. The
AAA/perceptual gate remains `NOT VERIFIED` and still belongs to Claude's visual
review on same-state captures.

## 2026-08-25 dedicated village NPC promotion

Codex replaced the temporary protagonist-clone workaround with dedicated anime
villager and dwarf assets. The promoted files are
`assets/modelos/aldeao/aldeao_rigged_anime.glb` at 30,000 polygons and
`assets/modelos/anao/anao_rigged_anime.glb` at 35,000 polygons. Failed
100k/120k candidates were moved, not deleted, to
`assets/modelos/_quarantine/20260825T211100-0300/`, with before/after hashes.

`scripts/npc.gd` plays `Idle_A` at spawn and `Greeting`/`Idle_Talking` on
interaction before returning to idle. `scripts/autoload/debug_shots.gd` now
rejects protagonist clones or incomplete clips by checking the exact source
path, `Skeleton3D`, all five clips, and active idle. The official Godot run in
`tests/runtime_npc_anime_v1_headless.log` recorded 4/4 coverage and the complete
gameplay loop. `tests/prova_npcs_anime_v1.png` shows the dedicated characters at
correct scale in the real village.

`.gdignore` files exclude tool staging, model quarantine, and reference staging
from Godot's runtime scan while preserving every artifact. Blender's decimate
operation emitted the modifier-order warning again; both LOD exports passed
post-export deformation and visual walk renders in
`tests/runs/blender_aldeao_lod_v2.json` and
`tests/runs/blender_anao_lod_v2.json`.

The requested real Claude Opus 5 high-effort visual attempt used the closed
prompt `tests/runs/opus_visual_slice_prompt_20260825.md`. It produced zero output
and zero allowed-file writes across two unchanged checks, so only verified PID
1062280 was terminated under `NO_PROGRESS_LIMIT=2`. Menu/HUD/village redesign
remains `NOT VERIFIED` and is not claimed as delivered.


## Handoff 2026-08-26 — Kurt (Claude, front-end) para Codex

### Feito, com prova nomeada

- Locomoção, pulo, esquiva, combo e câmera refeitos sobre `AnimationTree`
  (`tests/postcheck_locomocao.json`, `PASS`).
- Mundo vivo: dia/noite, rotina de NPC, cristais protetores, acampamentos que
  evoluem, hordas que marcham e batem no anel, névoa de guerra
  (`tests/postcheck_mundo.json`, `PASS`).
- Save versionado v2 com escrita atômica, backup, 3 slots e migração do v1
  (provado dentro do mesmo arquivo).
- Interface inteira em `UITema`; vila reconstruída com peças autorais
  (`tests/provas/*.png`).
- Performance medida e melhorada (`tests/postcheck_performance.json`).

### Correção que interessa a você

O eixo frontal do personagem era `-basis.z` no código e `+basis.z` no modelo.
Isso invertia golpe, visão do inimigo, bússola e retrato. A prova antiga de
combate passava porque posicionava o inimigo no lado errado — verde falso.
Medido por captura em `tests/provas/eixo_camera_em_Z_positivo.png`.

Se algum script seu usa `-basis.z` como frente de personagem, está invertido.

### Correção de premissa: OmniVoice v3

`omnivoicev3` nesta máquina tem só pesos, sem servidor — `NÃO VERIFICADO` como
endpoint. O serviço vivo é o Voice Forge Studio em `127.0.0.1:8000`, com
~7,4 s por frase. O jogo usa pré-geração com cache por hash
(`tools/voz/prebake_vozes.py`, 12/12 falas, `tests/prebake_vozes.json`).

### Correção sobre o vazamento de áudio

O `README.md` e as notas anteriores diziam `PARTIAL`. Re-medido: nenhuma linha
`ObjectDB instances were leaked` em `HERO_AUTOPLAY` nem em `HERO_MUNDO`,
inclusive com `--verbose`. Não persegui a causa; parou de reproduzir. O rótulo
honesto é "não reproduz mais aqui".

### O que é seu

1. **Decimação de malha dos personagens.** Com 24 inimigos a cena fica limitada
   por GPU: 24,91 ms de 30,19 ms por quadro, 2,8 M de triângulos mesmo com LOD
   agressivo. `tests/optimize_rigged_character.py` já existe no repositório.
2. **Auditoria dos monstros com arma/capa fundida** (§8 do documento).
3. **Silhueta própria por função de NPC** (§7) — hoje é o mesmo modelo
   recolorido.
4. **Medição em RTX 3060.** O display `:1` deu a iGPU AMD; o alvo em 3060
   continua `NÃO VERIFICADO`.

### Defeito meu, registrado

Apaguei `scripts/ui/quests.gd` com `rm` em vez de quarentenar antes de
reescrevê-lo. O projeto não tem git; o conteúdo antigo se perdeu. A tela nova
está no lugar e funciona, mas a regra é quarentena.

### Backups desta rodada

- `.contract-backup/20260826T-locomocao/` — `heroi.gd`, `debug_shots.gd`,
  `npc.gd`, `inimigo.gd` com SHA-256 antes.
- `.contract-backup/20260826T-docs/` — `README.md`, `CLAUDE.md`, `CODEX.md`
  com SHA-256 antes.

Rollback de um arquivo:

```bash
cp .contract-backup/20260826T-docs/README.md \
   /home/julianshin/Documentos/automatização/jogos/hero-hero-clicker/README.md
```

## Handoff 2026-08-26 (fim de tarde) — Kurt

### O que foi feito, com prova

| Item | Prova |
|---|---|
| Fases de combate do chefe (§29) | `tests/postcheck_mundo.json` → `casos.fases_chefe`: `fase_final=3`, `sinais=[2,3]`, `mult_vel_final=1.45`, `mult_dano_final=1.55`, `fase_apos_cura=3`, `erros=0` |
| Trilha de chefe em três camadas | mesmo caso: `trilha_na_fase_3="chefe_final"`, `trilha_apos_encerrar="vila"` |
| Silhueta por função de NPC (§7) | `HERO_AUTOPLAY` → `npc silhueta por funcao: { guarda: 2, mercador: 1, ferreiro: 1, aldeao: 1 }` |
| Acessórios por osso | `tests/inventario_inimigos.json` → `variantes.*.acessorios[].centro_mundo` |
| Duas magas novas | `assets/modelos/elfa_maga/elfa_maga_rigged.glb` (56 ossos, 18 079 faces), `assets/modelos/maga_fogo/maga_fogo_rigged.glb` (56 ossos, 18 080 faces) |
| Cenário 100 % com arte | `tests/postcheck_mundo.json` → `casos.escala_cenario.sem_arte: []` |
| Cristal deixou de sair branco | `tests/provas/vila_portao_13h.png` e `vila_portao_22h.png` |

Baterias após a última escrita: `[gauntlet] PASS`, `[mundo] PASS`,
`[autoplay] LOOP COMPLETO VALIDADO`.

### O que é do Codex

Nada desta entrega tocou backend, identidade, segredo, política ou contrato
protegido. Toda mudança está em `scripts/`, `tests/ferramentas/` e
`tools/neural_pipeline/`.

### O que continua aberto

- Vaca ainda é malha estática, sem rig de criatura.
- Árvore de habilidades e telemetria (§13).
- Estradas, rios e cidades extras no mundo procedural (§19).
- Arena autoral, introdução com câmera controlada e loot/lore exclusivos do
  chefe — §29 só teve **fases, telegrafo e trilha** fechados.
- Cabelo de elfa tem pico de decimação em 18 000 faces.
- Alvo de desempenho na RTX 3060 continua **NÃO VERIFICADO**: toda medição
  desta sessão rodou na iGPU AMD, no display `:1`.
- **O Pai ainda não jogou esta build.** Nenhum número substitui isso.

### Defeito meu, registrado

Numa edição por script eu apaguei o dicionário `ACESSORIOS` inteiro de
`scripts/acessorio_lib.gd`. O jogo continuou subindo e as peças simplesmente
sumiram da tela; gastei três capturas antes de ler o log, que já dizia
`Parse Error: Identifier "ACESSORIOS" not declared`. Regra reforçada: log antes
de imagem, e `assert` no alvo antes de qualquer substituição por script.

## Handoff 2026-08-26 (noite) — Kurt, §13

| Item | Prova |
|---|---|
| Árvore de habilidades | `tests/postcheck_mundo.json` → `casos.habilidades`: `pontos_no_nivel_30=35`, `custo_da_arvore=42`, `gua_apice_bloqueado="ápice já escolhido: Execução"`, `gastos_de_save_adulterado=2`, `erros=0` |
| Bloqueio e aparo | `casos.guarda_aparo`: `dano_sem_guarda=40`, `dano_com_guarda=22`, `dano_com_aparo=0`, `aparo_sem_leitura_em_1_2x=false`, `aparo_com_leitura_em_1_2x=true` |
| Pity de raridade | `casos.loot_pity`: 4 000 sorteios, `pior_seca_sem_raro=7` (teto 8), `pior_seca_sem_epico=29` (teto 30), `por_raridade=[2347,1024,497,132]` |
| Telemetria local | `scripts/autoload/telemetria.gd` → `user://telemetria.json`, escrita atômica |
| Save v3 + migração | `SaveManager.VERSAO=3`; save v2 entra com `comprados: []` |
| Tela de habilidades responsiva | `tests/prova_06_ui_habilidades_tela.png` a 1280×720 |

Baterias após a última escrita: `[gauntlet] PASS`, `[mundo] PASS`
(15 casos, `falhas: []`), `[autoplay] LOOP COMPLETO VALIDADO`.

### Nada disto é do Codex

Mudanças em `scripts/`, `scripts/ui/`, `scripts/autoload/`,
`tests/ferramentas/` e `project.godot` (dois autoloads e uma tecla). Nenhum
backend, segredo, política ou contrato protegido foi tocado.

### Defeito meu, registrado

Escrevi no docstring da árvore que ela custava 39 pontos e que o nível 30 dava
34. Nunca calculei nenhum dos dois: o custo real era 27 e os pontos, 35 — ou
seja, a trava que eu documentei **não existia**. O teste comparou os dois
valores de verdade e reprovou. Corrigi a tabela e a frase antiga, em vez de
acrescentar a verdade nova ao lado da mentira velha.

### Continua aberto

- Tabela de loot por região e por horário; progressão por arma/classe.
- Vaca com rig de criatura.
- Arena autoral, introdução com câmera e loot/lore exclusivos do chefe.
- Estradas, rios e cidades extras (§19).
- Desempenho na RTX 3060: **NÃO VERIFICADO** (medições na iGPU AMD, display `:1`).
- **O Pai ainda não jogou esta build.**

## Handoff 2026-08-28 (fecho) — Kurt

### ⚠️ As duas listas "Continua aberto" acima estão VENCIDAS

Elas descrevem 26 e 27 de agosto. Todo item delas foi fechado depois, e deixar
o texto velho de pé faria o Codex retrabalhar o que já existe. Item a item, com
a prova:

| item que aquelas listas dizem estar aberto | estado real | prova |
|---|---|---|
| Vaca sem rig de criatura | **feito** | template Horse, 4 clipes, 2,07 × 1,40 × 1,21 m em jogo |
| Árvore de habilidades e telemetria (§13) | **feito** | 35 pontos no nível 30 contra 42 de custo; `user://telemetria.json` |
| Estradas, rios e cidades extras (§19) | **feito** | emenda 0,013 m, distância mínima 189 m, pontes |
| Arena, introdução com câmera e loot do chefe (§29) | **feito** | caso `intro_chefe`: dispara, trava, devolve a câmera, não repete |
| Tabela de loot por região e horário | **feito** | campo 0,59 · ruínas 1,53 · madrugada 1,61 de raridade média |
| Progressão por arma/classe | **feito** | espada 2,40 m · machado 2,21 m e +45 % dano · lança 3,72 m |
| Desempenho na RTX 3060 `NÃO VERIFICADO` | **medido** | a placa sempre esteve na máquina; o Godot subia na iGPU. Vila 88,7 FPS a 1080p, GPU 2,03 ms |
| O Pai ainda não jogou | **continua verdade** | é a única linha daquelas listas que segue válida |

### Não há trabalho de Codex nesta entrega

Verificado, e não presumido: nada tocou backend, identidade, segredo, política,
concessão, auditoria ou contrato protegido. Toda mudança está em `scripts/`,
`scripts/ui/`, `scripts/autoload/`, `tests/ferramentas/`, `tools/` e
`project.godot`.

O Pai autorizou, no objetivo da sessão, delegar a um agente externo o que **não
fosse frontend**. Fui procurar o que delegar e **não achei nada**: a fila do
Codex está vazia porque a sessão inteira correu dentro do meu escopo. Delegar
por delegar seria teatro, e chamar isso de "trabalho coordenado" seria mentira.

### O que fica para quem chegar depois

1. **Os 11 quadros lentos que sobram** no fluxo completo, contra um piso medido
   de 10 (o custo de existir sem inimigo nenhum). A causa principal foi achada
   por bissecção e corrigida — era a `AnimationTree` por inimigo, avaliada todo
   quadro mesmo com escala de tempo zero.
2. **As duas linhas do §40 que exigem o Pai jogar.** Nenhum número as substitui,
   e foi ele que escreveu o critério assim.

### O que este projeto ensinou sobre instrumento

Quatro vezes nesta sessão a ferramenta de medição mentiu, e em três delas eu
reportei o número errado antes de descobrir:

- o benchmark guardava a referência ao herói e **nunca escrevia o relatório**;
- a captura de inimigo enquadrava na origem enquanto o bicho andava para a lente;
- `Performance.TIME_PROCESS` devolveu **756 ms num quadro de 122 ms**;
- a própria chave de bissecção lia variável de ambiente a cada chamada, dentro
  do laço que ela media.

Antes de acreditar num número deste projeto, rode a medição duas vezes e compare
a amplitude. Foi assim que se descobriu que a captura da floresta tinha **52
pontos de ruído** — maior que a diferença que estava sendo atribuída a defeito.
