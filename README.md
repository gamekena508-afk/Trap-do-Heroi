> **Geração dos modelos:** [Pipeline de geração 3D](docs/PIPELINE_GERACAO_MODELOS_3D_V1.md). Inclui Meshy/alternativas, rig, animação, Blender, importação Godot, orçamento e prioridades, com status real de ferramentas no Windows.

<!-- INÍCIO: DIREÇÃO NARRATIVA V4 -->
> **Planejamento vigente (não confundir com gameplay existente):** [Bíblia de Lore V4](docs/LORE_COMPLETA_V4.md) · [Matriz de sagas, inimigos e chefes](docs/MATRIZ_SAGAS_INIMIGOS_V1.md) · [Combate em trio e troca de personagem](docs/SISTEMA_COMBATE_TRIO_E_TROCA_V1.md). Os nove são a **primeira leva** de companheiros; o mundo e o elenco poderão expandir. Rubro + até dois aliados no campo, com futura troca de controle entre os três. A V3 é histórica e não define mais o limite do elenco nem o design de Braska.

# Trap do Herói

**Direção atual:** [visão oficial](docs/VISAO_DO_JOGO.md) · [plano completo](docs/PLANO_DE_DIRECAO.md) · [roadmap](docs/ROADMAP_E_STATUS.md). Registros herdados abaixo ainda não revalidados.

**Equipe (protótipo):** interaja com a placa Equipe na Vila Carvalho (E). Recrute e selecione até dois aliados para a floresta.

Protótipo de action RPG em terceira pessoa feito em **Godot 4.7**.

> **Aviso sobre este repositório.** O que está aqui é o jogo. Foram deixados de
> fora, de propósito: `tools/mesh2motion-app/` (app de terceiro, vendorizado,
> cujo bundle continha chaves de API), os diretórios de *staging* de geração de
> asset, a quarentena e o cache `.godot/`. Todos são reproduzíveis pelos scripts
> em `tools/` — ou, no caso do rigger, clonáveis do upstream.

## Como rodar

```bash
godot --path .            # ou o binário completo do Godot 4.7
```

Na máquina de origem:

```bash
/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64 \
  --path /home/julianshin/Documentos/automatização/jogos/hero-hero-clicker
```

## Controles

| Tecla | Ação |
|---|---|
| `WASD` | mover |
| `ESPAÇO` | pular |
| `SHIFT` / `K` | esquiva |
| `J` / botão esquerdo | atacar |
| `L` / botão direito | guarda (segurando; os primeiros 0,22 s são **aparo**) |
| `F` | mirar / travar alvo |
| `E` | interagir |
| `1` `2` `3` | itens da hotbar |
| `Q` | poção |
| `TAB` / `I` | inventário |
| `M` | mapa |
| `H` | árvore de habilidades |
| `ESC` | pausa |

## Sistemas implementados

- **Locomoção e combate** com `AnimationTree`, blend space por velocidade real,
  combo, esquiva com i-frames, hit stop, guarda e aparo.
- **Árvore de habilidades** (§13) com três ramos, ápice exclusivo e orçamento
  fechado: 35 pontos no nível 30 contra 42 de custo — dá para fechar dois ramos,
  nunca três.
- **Famílias de arma** (espada, machado, lança) com alcance, arco, cadência e
  dano próprios, além de maestria por uso.
- **Chefe em três fases**, com rugido de transição, telegrafo e trilha em
  camadas.
- **Mundo vivo**: ciclo dia/noite, rotina de NPC por horário, cristais, hordas,
  acampamentos que evoluem e névoa de guerra.
- **Coleta e venda**: árvore derrubada vira material e vira ouro na cidade.
- **Loot** com curva de raridade, *pity* garantido e tabela por região e
  horário.
- **Save versionado** (v3) com escrita atômica, backup e migração de v1 e v2.

## Como provar que não quebrou

```bash
G=/caminho/para/Godot_v4.7-stable_linux.x86_64
$G --headless --editor --quit      # registra os `class_name` novos
HERO_GAUNTLET=1 $G --headless      # locomoção, eixo frontal, T-pose
HERO_MUNDO=1    $G --headless      # sistemas do mundo, 17 casos
HERO_AUTOPLAY=1 $G --headless      # loop completo do jogo
```

Se você criou um `class_name` novo e não rodou `--editor --quit`, o autoload
`DebugShots` deixa de compilar e o jogo sobe **sem nenhuma bateria**, em
silêncio.

## Em obra

- `scripts/rede_mundo.gd` (§19: estradas, rios, povoados e ruínas) está
  **desligado** atrás de `HERO_REDE=1`. A lógica passa nos testes de
  determinismo, emenda, distância mínima e ponte, mas o custo trava a geração de
  chunk — medido: o autoplay não fechou em 300 s com a rede ligada e fecha em
  **30 s** com ela desligada. A causa exata ainda não foi isolada.
- Vaca ainda é malha estática, sem rig.
- Arena autoral e introdução com câmera para o chefe.
- Desempenho em GPU dedicada: **NÃO VERIFICADO** — as medições desta máquina
  saíram da iGPU AMD.

---

## Histórico técnico

Godot 4.7 third-person action RPG prototype. The official engine binary on
this machine is `/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64`.

## Run

```bash
/home/julianshin/Apps/Godot_v4.7-stable_linux.x86_64 \
  --path /home/julianshin/Documentos/automatização/jogos/hero-hero-clicker
```

## Current 3D pipeline

The original `assets/modelos/heroi/heroi.glb` is a static mesh with no armature
or actions. Mesh2Motion was staged at `tools/mesh2motion-app` from commit
`118791c930e2b7be48231b3b33ee87328916ca06`; its local build completed with
`npm run build`. The hero was imported into Mesh2Motion, fitted to the Human
rig, skinned, and exported with five selected actions: `Death_A`, `Idle_A`,
`Jog`, `Sword_Regular_Combo`, and `Walk`.

The promoted staging asset is
`assets/modelos/heroi/heroi_rigged.glb`. Its SHA-256 is recorded in the
handoff notes and must be rechecked after any replacement. The old GLB remains
untouched as a fallback source.

## Status

**Superseded on 2026-08-26.** The hero no longer selects clips with loose
`AnimationPlayer.play()` calls. `scripts/anim_maquina.gd` builds an
`AnimationTree` state machine with a velocity-driven 1D blend space, and
`scripts/anim_lib.gd` transfers 27 real clips from the Mesh2Motion library onto
the same 66-bone skeleton. Jump, dodge, hit and the three-hit combo use real
clips; the old squash/stretch and `TAU` model-rotation stand-ins are gone. Blender 5.1.2 measured the promoted
Mesh2Motion hero mesh with a 1.814 m Y dimension and no source rotation, so
`scripts/heroi.gd` keeps that export Y-up; the shared loader retains an
explicit opt-in Z-up path for assets that require it. Equipment attaches to the imported `hand_r` bone, with a static
fallback for non-rigged models. Equipment pickups use their real GLBs when
available and retain a colored cube fallback for unknown types. The official
Godot runtime was exercised with `HERO_AUTOPLAY=1` under `xvfb-run` and
completed with exit code 0; the latest log recorded
`animation_player=true`, `clips=true`, `hand_attachment=true`,
`pickup GLB staged: true`, `pickup collected: true`, combat, inventory,
death, and save/load success. The professional/AAA visual gate is still open
for a dedicated visual review because the captured environments and UI remain
a prototype baseline even though the rigging and pickup integrations are
proven.

The current visual baseline also uses `scripts/world_style.gd` for shared
procedural ground variation, sky/fog, filmic tonemapping, and shadowed sun
lighting. The village adds a central plaza, gate path, lanterns, and boundary
vegetation; the HUD uses readable framed panels. The latest autoplay captures
the first attack in `tests/prova_06_combate.png`, the real equipment pickup in
`tests/prova_07_pickup.png`, the inventory in
`tests/prova_08_ui_inventario.png`, and the death flow in
`tests/prova_10_try_again.png`.

The UI root now sizes itself to the actual `CanvasLayer` viewport and centers
modal screens through `scripts/autoload/ui_manager.gd`; the latest inventory
and death captures are centered and the HUD minimap is visible. Inventory
labels use readable text tokens instead of renderer-dependent emoji glyphs.
NPC GLBs are normalized through `scripts/model_lib.gd`, so the village
characters and cow sit on the ground. The AAA visual gate remains open for an
independent perceptual review.

## Enemy rigging slice

Mesh2Motion also produced `assets/modelos/goblin/goblin_rigged.glb` from the
original `assets/modelos/goblin/goblin.glb` using its Human template. The
promoted file is 18,576,464 bytes with SHA-256
`a316b1a638b3db6e251900bd1ab6a781d6b3cb45a02a66a36218c0980d7e3e07`; the
original remains unchanged with SHA-256
`0dd6f93d1888795d54cbe486c2192783296363f74d5616f6fec62be8cada0dc4`.
`scripts/inimigo.gd` prefers the rigged file, keeps the promoted Mesh2Motion
exports upright in Godot, and falls back to the static GLB. The official Godot headless
autoplay validated `animation_player=true`, all five enemy clips, enemy defeat,
pickup, save/load, and `LOOP COMPLETO VALIDADO`; the structured evidence is in
`tests/mesh2motion_goblin_run.json` and `tests/runtime_goblin_headless.log`.
The visual AAA gate remains open. An earlier post-write headless log reported
two audio stream instances at shutdown; the first final boss recheck was clean,
but the later post-documentation recheck reproduced the two-instance warning.
The autoplay now drains three process frames and frees shutdown players
synchronously. One recheck was clean, but later verbose runs reproduced the
same two `AudioStreamWAV`/`AudioStreamPlaybackWAV` leaks; audio shutdown is
`PARTIAL`, not solved.

The same pipeline now also provides
`assets/modelos/cavaleiro/cavaleiro_rigged.glb`, generated from the original
`cavaleiro.glb` with the Human template. Godot validates both goblin and
cavaleiro with `Skeleton3D`, `AnimationPlayer`, and the five enemy clips. The
asset evidence is in `tests/mesh2motion_cavaleiro_run.json` and
`tests/blender_cavaleiro_audit.json`. The audio cleanup now stops and frees
temporary players synchronously, but the two-stream shutdown warning remains
`NOT VERIFIED` as fully solved.

The Dragon template also produced
`assets/modelos/dragao_jovem/dragao_jovem_rigged.glb` from the original young
dragon. Blender 5.1.2 verified one 99-bone armature, one skinned mesh, and
non-zero deformation for `Fly_Flap`, `Fly_Glide`, `Idle`, and `Walk`; `Rest_Pose`
is intentionally static. Godot validates the dragon `Skeleton3D`,
`AnimationPlayer`, `Fly_Flap`, `Fly_Glide`, `Idle`, and `Walk` through the
autoplay checkpoint. The structured evidence is in
`tests/mesh2motion_dragao_jovem_run.json` and
`tests/blender_dragao_jovem_audit.json`.

`scripts/inimigo.gd` now resolves role aliases, so Dragon clips drive idle,
walk, attack, hit, and death fallbacks without requiring humanoid clip names.
The same Dragon workflow now also provides
`assets/modelos/dragao_anciao/dragao_anciao_rigged.glb` for the production boss.
The original 28,853,756-byte GLB remains untouched; the promoted export is
9,048,848 bytes with SHA-256
`a883a42d074d0f08dd0ef38f0022d2079f7c935f1aedc18afae39f3b749f3af7`.
Blender verified one 99-bone armature, one skinned main mesh, five actions,
and non-zero deformation. The official Godot import and headless autoplay both
exited 0 and logged `variant=vharkul animation_player=true skeleton=true
clips=true upright=true`, plus pickup, save/load, and loop completion. The
structured records are `tests/mesh2motion_dragao_anciao_run.json` and
`tests/blender_dragao_anciao_audit.json`; the AAA visual gate remains open.

The final post-write technical recheck is in
`tests/import_dragao_anciao_final.log` and
`tests/runtime_dragao_anciao_final.log`. Both official Godot commands exited
0; the runtime validated the boss rig, pickup, save/load, and complete loop.
`tests/import_audio_free_final.log` and
`tests/runtime_audio_free_final.log` are the latest recheck; both commands
exited 0, while the verbose runtime identifies the two retained audio objects.
The cross-run diagnosis is structured in `tests/audio_shutdown_probe.json` and
keeps the shutdown state as `PARTIAL`.

The forest return portal was visually corrected in `scripts/floresta.gd`: the
overexposed white disk is now a controlled emissive ring with a translucent
core. The same-state graphical proof is in
`tests/postcheck_portal_landmark.json` and `tests/prova_05_floresta.png`; the
AAA visual gate remains open.

The Vharkul checkpoint now has a dedicated close capture and a restrained rim
light for readability. Godot validated the boss skeleton, clips, upright state,
pickup, save/load, and loop in `tests/postcheck_boss_visual.json`; the capture
is `tests/prova_boss_vharkul.png`. This is a review artifact, not AAA approval.

The HUD location toast is now a framed banner with a three-second readable
interval. The final graphical proof is in
`tests/postcheck_hud_toast_banner.json` and `tests/prova_05_floresta.png`; the
earlier indentation regression was corrected before the passing recheck.

## Latest verified correction

On 2026-08-25, same-state captures showed the hero lying on the ground. Blender
measurements of `heroi_rigged.glb` proved the source was already Y-up; the
post-write Godot headless run exited 0 and logged `animation_player=true`,
`hand_attachment=true`, all enemy rig checks, pickup collection, save/load, and
`LOOP COMPLETO VALIDADO`. The post-write compatibility capture reached
`tests/prova_05_floresta.png` and `tests/prova_06_combate.png`; the characters
are upright, while the broader professional visual gate remains open because
the world still uses stylized procedural environment geometry.

## Controls and NPC animation correction

**Updated on 2026-08-26.** The runtime input contract is `WASD` movement,
`Alt` walk, `Space` jump, `Shift`/`K` dodge, `J`/left mouse attack,
`F`/middle mouse lock-on, `E` interaction, `Q` quick potion, `1`/`2`/`3` and the
mouse wheel for the three-item hotbar, `Tab`/`I` backpack, `M` map, `Esc` pause.
Jump uses real `Jump_Start`/`Jump_Air`/`Jump_Land` clips with coyote time and an
input buffer; dodge uses `Roll` (or `Backflip` with no direction) and is refused
in the air. The landing squash tween was removed.

The original village humanoid GLBs (`aldeao.glb` and `anao.glb`) remain static
sources. Dedicated clean T-pose -> Meshy -> Mesh2Motion -> Blender LOD exports
now ship as `assets/modelos/aldeao/aldeao_rigged_anime.glb` (30,000 polygons,
3,584,948 bytes, SHA-256
`ce52b839dd1021306d7c3bece006eea405373079b630949a718e7a347825a1a7`) and
`assets/modelos/anao/anao_rigged_anime.glb` (35,000 polygons, 4,529,732 bytes,
SHA-256 `439eb584f2b99891e8228ac6846eb546bbdb2178c5879861c47b1ca92d62146a`).
Village roles use those assets directly; each starts `Idle_A` and exposes
`Walk`, `Jog`, `Idle_Talking`, and `Greeting`. The official headless autoplay
logged dedicated paths and full clip coverage for 4/4 humanoid NPCs in
`tests/runtime_npc_anime_v1_headless.log`. The same-state village capture is
`tests/prova_npcs_anime_v1.png`. It proves correct scale and visible animation
assets, not professional environment/UI quality; that broader gate remains open.

`tools/.gdignore`, `assets/modelos/_quarantine/.gdignore`, and
`assets/referencias/staging/.gdignore` keep generation outputs and failed
candidates out of Godot's runtime import scan without deleting evidence.

**Corrected on 2026-08-26.** Earlier text in this file said the audio shutdown
leak was `PARTIAL`. Re-measured after the animation and scene rework: neither
`HERO_AUTOPLAY=1` nor `HERO_MUNDO=1` prints an `ObjectDB instances were leaked`
line, including under `--verbose`. The historical diagnosis in
`tests/audio_shutdown_probe.json` is kept as a record of the old state, not as
the current state. The leak was not chased deliberately; it stopped reproducing,
so the honest label is "no longer reproducible here", not "fixed by design".


## Test batteries (2026-08-26)

Every battery runs on the official binary and writes a JSON record.

| Command | What it proves | Record |
| --- | --- | --- |
| `HERO_GAUNTLET=1 godot --headless` | forward axis, 8 directions, zero input, 30/60/120 Hz parity, jump, dodge, combo, key spam | `tests/postcheck_locomocao.json` |
| `HERO_MUNDO=1 godot --headless` | day/night, NPC routine, crystals, camps, hordes, fog, dialogue, hotbar, quests, save/migration/backup | `tests/postcheck_mundo.json` |
| `HERO_AUTOPLAY=1 godot --headless` | full loop: village, jump, dodge, forest, combat, pickup, level up, save/load | `tests/postcheck_controls_npc.json` |
| `HERO_BENCH=1 godot --rendering-driver opengl3` | FPS, frame time, GPU time, draw calls, triangles, memory, VRAM | `tests/postcheck_performance.json` |
| `HERO_CAPTURAS=1 xvfb-run godot --rendering-driver opengl3` | same-state captures of village at four hours, dialogue, HUD, every UI screen, menu | `tests/provas/*.png` |
| `HERO_EIXO=1 xvfb-run godot --rendering-driver opengl3` | which side of the model is the front | `tests/provas/eixo_*.png` |

## Forward axis — measured, not assumed

With `rotation.y = 0`, a camera placed at **+Z** sees the hero's face
(`tests/provas/eixo_camera_em_Z_positivo.png`). The character front is
`+basis.z`. The previous code used `-basis.z`, so the attack arc pointed
backwards, enemy vision cones looked behind them, the minimap compass was
reversed, and the dialogue portrait framed the back of the NPC's head. The old
combat proof passed only because it spawned the enemy at `-Z` — a false green.
`Heroi.frente()` and `Inimigo.frente()` are now the single source of truth, and
the `eixo_frontal` gauntlet case locks it (`dano_na_frente 10.0`,
`dano_atras 0.0`).

## Animation transfer

`tools/mesh2motion-app/static/animations/human-base-animations.glb` and
`human-addon-animations.glb` hold 162 actions on the same 66-bone Human
skeleton the hero uses. A key-by-key comparison showed the hero's exported
clips are identical to the library clips (max delta 0.034, translation only),
so transfer is a track-path rewrite, not a lossy retarget.

- `tools/anim_pipeline/extrair_acoes.py` builds
  `assets/animacoes/humano_acoes.glb` (54 clips, 66 bones).
- `scripts/anim_lib.gd` rewrites track paths, retimes clips to gameplay
  durations, and refuses any clip that loses more than 20% of its tracks — that
  guard is what stops human clips from being applied to a dragon.
- Per-rig caches for the animation library and the state-machine graph removed
  the chunk-generation hitch (forest minimum FPS 6 → 14–16).

The promoted hero GLB was **not** modified.

## NPC voice

`omnivoicev3` on this machine holds weights only, with no server: `NOT
VERIFIED` as an endpoint. The live service is Voice Forge Studio at
`http://127.0.0.1:8000`, `POST /synthesize`, returning RIFF/WAV in ~7.4 s for a
short line. Seven seconds cannot drive live speech, so the design is
pre-baked audio addressed by hash:

- `tools/voz/prebake_vozes.py` generated 12/12 lines, 0 failures, 4.78 MB,
  mean 8.53 s per line (`tests/prebake_vozes.json`);
- the Python hash and the GDScript hash agree, proven by `voz_em_disco: 1` of 1
  in the world battery;
- if the service is down, dialogue still reads as text and the reason is kept in
  `VozNpc.ultimo_motivo`.

Switching to OmniVoice v3 later means changing `VozNpc.endpoint`.

## Performance — read the hardware before the number

`tests/postcheck_performance.json`. On display `:1` Godot selected the **AMD
integrated GPU (renoir)**, not the RTX 3060, so every figure below is iGPU.
The RTX 3060 target stays `NOT VERIFIED`.

Measured on 2026-08-26 **after** generated art and character mesh budgeting:

| Scene | avg FPS | min | ms/frame | GPU ms | draw calls | triangles |
| --- | --- | --- | --- | --- | --- | --- |
| Village | 62.0 | 60 | 16.13 | 9.32 | 1183 | 1,580,462 |
| Forest, walking | 51.4 | 13 | 19.46 | 12.01 | 1809 | 1,646,037 |
| Forest + 24 enemies | 43.5 | 28 | 22.98 | 15.99 | 2016 | 3,303,638 |

The horde case was the GPU bottleneck (31.1 ms of 30.19 ms). The cause was
character mesh density: the promoted rigs had never been through a mesh budget —
the dark knight and the young dragon carried **729,540 triangles each**.
`tools/neural_pipeline/preparar_asset.py` cut them to 25,000–40,000 with the
armature and all five actions intact, which took the horde from 30.3 to
**43.5 FPS** and halved GPU time. The approved protagonist was **not** touched.

The previous rigs are in `assets/modelos/_quarantine/20260826T175927Z/` with
SHA-256 before and after, plus the rollback command.

## Where the audit stands

`tests/referencial/aqui/TUDO_QUE_FALTA_NO_JOGO.md` is unchanged and remains the
contract. The per-item answer with evidence is in
`tests/referencial/aqui/ESTADO_APOS_ENTREGA_20260826.md`.
