# Hero Hero Clicker — plano de correção

Status: **ABERTO** para a fatia de geração de assets.
Atualizado em 2026-08-26 por ordem do Pai.

> A versão anterior deste arquivo estava `FROZEN` numa fatia de NPC que já foi
> entregue, e dizia que a reconstrução da vila e da interface aconteceria "em
> fatias visuais fechadas mais tarde". Isso **já aconteceu** e o texto virou
> mentira. Fica corrigido, não complementado.

---

## Contrato visual

- Preservar o protagonista aprovado e o rig atual dele. Continua **APROVADO**.
- Todo asset novo entra ao lado do original, com sufixo. Nada é sobrescrito.
- `tests/referencial/` continua sendo o contrato de comparação.

---

## Divisão de geração (ordem do Pai, 2026-08-26)

| O que | Onde | Regra |
|---|---|---|
| Personagem, NPC, **monstro complexo** | **Meshy** | T-pose limpa, **peças separadas**, sem teto de gasto |
| Asset de **cenário** e **item** | **Neural4D** | orçamento de malha **depois**, em `preparar_asset.py` |

> ⚠️ Corrigido pela medição de 2026-08-26. A linha acima já dizia "`--faces` na
> origem, sem decimação depois". **A API não permite**: `faceNum` para
> `mesh_quality=high` exige entre 500 000 e 1 000 000, e `standard` devolveu
> 499 975 faces com duas texturas 4096² para **uma árvore** (20,3 MB).
> O orçamento acontece em `tools/neural_pipeline/preparar_asset.py`.

**Peças separadas** vale para tudo que vai ser animado: corpo, arma, capa,
chifre, cauda e acessório em objetos distintos. Motivo medido aqui: o rato veio
com as adagas fundidas e sem osso de cauda, e o rig humano deformou a cauda.

**Criatura sem pose humana** (dragão, quadrúpede, lobo) **não** recebe o
template Humano do Mesh2Motion. Ou ganha esqueleto próprio, ou fica com clipes
de criatura.

---

## Fatia atual: gerar o que falta

Escritor permitido: Kurt (Claude) para código e integração; geração de asset
pelos scripts oficiais da casa.

### A gerar no Meshy (personagem / monstro)

- [x] **Elfa arqueira** — gerada 2026-08-26, 30 cr, 18 000 faces após orçamento
- [x] **Elfa maga** — gerada 2026-08-26
- [x] Maga humana (fogo): `assets/modelos/maga_fogo/maga_fogo_rigged.glb`,
      56 ossos, 18 080 faces, 5 clipes. Variante `maga_fogo` no `EnemyDB`.
- [x] Maga élfica: `assets/modelos/elfa_maga/elfa_maga_rigged.glb`, 56 ossos,
      18 079 faces. Variante `elfa_maga` no `EnemyDB`, corpo PRÓPRIO — não é
      recolor da arqueira.
- [x] Vaca com rig de criatura: template Horse do Mesh2Motion, quatro clipes,
      2,07 × 1,40 × 1,21 m medidos em jogo (ver seção de 28/08).
- [x] Silhueta própria por função de NPC: guarda=elmo+lança, mercador=mochila,
      aldeão=chapéu de palha, ferreiro=martelo. Peças geradas no Neural4D e
      presas por osso (`AcessorioLib.POR_FUNCAO_NPC`). Medido no autoplay:
      `{ guarda: 2, mercador: 1, ferreiro: 1, aldeao: 1 }`.

### A gerar no Neural4D (cenário / item)

- [x] **Árvore copada, seca e jovem** — no jogo, medidas em 4,20 / 4,00 / 2,40 m
- [x] **Toco de árvore cortada** — 0,60 m
- [x] **Pedra com musgo** — 1,40 m
- [x] **Arbusto** — 1,00 m
- [x] **Casa da vila** — 5,00 m, matizada por função no material
- [x] **Barril e caixote** — 0,90 / 0,80 m
- [x] Carroça, placa e banco: arte Neural4D em `assets/modelos/cenario/`,
      ligadas por `CenarioLib` dentro de `VilaArte`. A placa mantém o
      `Label3D` por cima — o texto é informação de jogo, não decoração.
- [x] Portão da vila: `portao.glb`, 4,4 m, escala horizontal acompanha o vão.
- [x] **Acessórios separados**: arco, aljava e cajado no `BoneAttachment3D`,
      calibrados por captura (`tests/inventario_inimigos.json`).

Escala de todas as peças travada pelo caso `escala_cenario` do `HERO_MUNDO`:
altura declarada com 5% de tolerância e base em y = 0.

### Critérios de aceite por asset

1. GLB original nunca sobrescrito; SHA-256 registrado antes e depois.
2. Blender 5.1 em **cena nova**: contar objetos (mais de um, se for animado),
   verts/faces, texturas, screenshot em shading MATERIAL.
3. Import no Godot 4.7 sem erro.
4. Prova de runtime: o asset aparece no jogo, no chão, na escala certa.
5. Para personagem: `Skeleton3D` + `AnimationPlayer` + clipes, sem T-pose em
   gameplay (o caso `sem_tpose` do `HERO_GAUNTLET` cobre isso).

---

## Defeitos corrigidos nesta rodada (com prova)

| Defeito relatado pelo Pai | Causa medida | Prova |
|---|---|---|
| "pisca pra T-pose ao atacar" | hit stop desligava `AnimationTree.active`, e árvore desligada devolve o esqueleto ao rest pose | `postcheck_locomocao.json` → `sem_tpose`: 110 quadros, **0** em pose de descanso |
| "monstro bugado" | rato sem rig, enterrado 95 cm, em T-pose | `tests/inventario_inimigos.json`: pés em `0.00`, 9 estados de animação |
| "monstro grande" / dragão pequeno | todo modelo normalizado a 1,80 m | Vharkul agora **6,41 m** |
| "telhado invertido" | água do telhado com o dobro do comprimento, cruzando a cumeeira | `scripts/vila_arte.gd`, geometria refeita |
| "vendedor com animação estranha" | clipe de trabalho terminava e voltava ao idle em ciclo; mercador fazia `Push` | clipe em loop segura o estado |
| "erros de UI" | painéis maiores que a tela em 1280×720 | `tests/provas/ui/*_1280x720.png` |

---

## Riscos e trabalho em aberto

- Cauda do rato deforma: o rig humano não tem osso de cauda. **Não** se resolve
  fatiando a malha do Meshy — medido: 726 fragmentos inúteis
  (`tests/pecas_elfa_arqueira.json`). Resolve gerando a cauda como acessório
  próprio e prendendo por osso, ou dando esqueleto próprio ao rato.
- NPCs ainda são o mesmo modelo recolorido por função.
- Densidade de malha dos personagens antigos: 24 inimigos = 2,8 M de triângulos
  mesmo com LOD agressivo. Os antigos (goblin, cavaleiro, dragões, rato) nunca
  passaram por orçamento. Corrige rodando `preparar_asset.py` neles, como já foi
  feito na elfa: **368 876 → 18 000 faces (−95,1%)**.
- Medição de performance saiu na **iGPU AMD**, não na RTX 3060: alvo em 3060
  continua `NÃO VERIFICADO`.
- O Pai ainda não jogou uma sessão longa desta build.

## §13 — loot, raridade e progressão (fechado em 2026-08-26)

- [x] **Árvore de habilidades** com decisão real: três ramos, ápice exclusivo e
      orçamento fechado. MEDIDO: 35 pontos no nível 30 contra 42 de custo — dá
      para fechar dois ramos, não três. Tela em `scripts/ui/habilidades_tela.gd`,
      tecla `H`.
- [x] **Bloqueio e aparo** (`L` ou botão direito). Guarda comum reduz 45 %;
      os primeiros 0,22 s são aparo e anulam o dano. MEDIDO: 40 sem guarda,
      22 com guarda, 0 com aparo.
- [x] **Pity de raridade**: seca máxima medida em 4 000 sorteios foi 7 sem Raro
      (teto 8) e 29 sem Épico (teto 30), sem inverter a curva
      (2347/1024/497/132).
- [x] **Telemetria local** (`scripts/autoload/telemetria.gd`): segundos por
      nível, tempo por inimigo (média/melhor/pior) e mortes do herói, em
      `user://telemetria.json`. Nada sai da máquina.
- [x] **Save v3** com migração: save v2 entra sem nó comprado e com os pontos do
      nível dele. O gasto é **recalculado** da lista, nunca lido do arquivo —
      save adulterado não vira ponto infinito.
- [x] Tabela de loot por região e por horário. MEDIDO: raridade média de 0,59
      no campo de dia, 1,53 nas ruínas, 1,61 no campo de madrugada; a montanha
      inclina para elmo e torso sem excluir os outros tipos.
- [x] Progressão por arma: espada 2,40 m, machado 2,21 m com +45 % de dano e
      28 % mais lento, lança 3,72 m. Maestria por uso, passivo a partir de
      Veterano.


## Defeitos que o Pai encontrou jogando (28/08) — fechados

- [x] **Lag onde estão os monstros.** Causa medida: custo linear no número de
      monstros vivos (81 → 57 ms/quadro; 110 → 111 ms). Eu mesmo tinha criado o
      problema ao subir a distância de simulação de 70 para 110 m para resolver
      o "não vejo monstro". Agora ver e simular são coisas separadas: aparece a
      155 m, anima a 40 m, pensa a 60 m, dorme além de 130 m.
- [x] **Carga fria no meio do jogo.** O primeiro inimigo de cada malha custava
      112 ms; a montagem da animação, 34 ms. Aquecimento na entrada da cena
      derrubou para 7,9 ms e 0,8 ms. Quadros travados durante o jogo: 15 → 2, e
      os dois restantes são no carregamento.
- [x] **Voz feminina em NPC masculino.** Duas causas somadas: a tabela mandava
      `""` (voz padrão) e o `endpoint` apontava para a porta 8000, morta — o
      jogo nunca gerou voz, só tocava 24 WAV antigos. Serviço vivo medido em
      `127.0.0.1:8021`. F0 medido por autocorrelação: `cosette` 181,8 Hz
      (feminina) contra `javert` 85,9, `juergen` 88,2, `jean` 101,7 e
      `giovanni` 110,9 Hz.
- [x] **Chave do cache de voz ignorava a voz.** Sem isso, trocar a voz não
      mudaria nada audível: o WAV feminino antigo continuaria sendo encontrado.

## Em andamento

- [x] **Goblin e orc regerados** (o Pai: "monstros precisam de nova geração").
      A auditoria em Blender descartou peso de skin: o defeito era o ENCAIXE do
      esqueleto numa silhueta de cabeça enorme e pescoço curto. As referências
      novas pedem **pescoço visível** — requisito de rig, não estética.
      Proporção de cabeça medida: 0,042 nos dois (humana), contra o limiar de
      0,16 acima do qual a rotação precisa ser atenuada. Pesos: máximo 2
      influências, zero peso ruim. O goblin antigo está em
      `_quarantine/2026-08-28T16-35-26Z/` com SHA-256 antes e depois.
      O orc ganhou base própria (`assets/modelos/orc/`), altura 2,05 m e
      recolor quase branco para a textura gerada aparecer.
- [x] **Vaca com rig de criatura.** Template **Horse** do Mesh2Motion, quatro
      clipes (`Idle`, `Walk`, `Trot`, `Run`), 9 080 faces, máximo 2 influências,
      zero peso ruim. MEDIDO em jogo: 2,07 × 1,40 × 1,21 m, apoiada em y = 0.
      O GLB estático fica como rede de segurança.

## Ferramenta que precisou ser consertada antes de servir

- `tools/mesh2motion-cdp-rig.mjs` tinha o template **fixo em `human`** e uma
  lista de animações fixa (`Idle_A`, `Walk`, `Jog`…). Com a vaca ele morria com
  `required NPC animations unavailable` **sem dizer o que havia**. Agora o
  template é argumento e o log imprime o catálogo do template. Medido no Horse:
  14 animações — `Death, Eating, Head_But, Idle, Kick, Rear, Rest_Pose, Run,
  Sleep, Trot, Turn_Left, Turn_Right, Walk, lay_to_idle`.
- `tests/ferramentas/benchmark.gd` guardava a referência ao herói **uma vez** e
  a usava 20 s depois; quando ele morria, `_medir_cena` estourava e o relatório
  **nunca era escrito**. O arquivo em disco ficava com números de horas antes —
  e eu cheguei a reportá-los como atuais.
- `tests/ferramentas/capturas_inimigos.gd` enquadrava a câmera na ORIGEM
  enquanto o inimigo caminhava na direção dela; a perspectiva inflava a cabeça
  e eu quase reportei isso como defeito de esqueleto.


## §16 — lore e diário de descobertas (28/08)

- [x] **Codex de Carvalho** (`C`): bestiário, lugares e o verbete dos cinco
      cristais. Regra que define o sistema: **nada nasce lido**. Verbete de
      monstro abre na primeira morte; de lugar, na primeira visita. Matar mais
      **aprofunda** o verbete (marcos em 1, 5 e 20), porque conhecimento cresce
      com convivência, não com o primeiro encontro.
- [x] Carvalho, os cristais protetores e Vharkul explicados **dentro do jogo**,
      não num README. O verbete dos cristais diz o que o §16 pedia: eles não
      protegem a vila do bosque — protegem o bosque da vila.
- [x] Save resistente: verbete inventado no arquivo é descartado e o nível é
      travado no máximo da tabela. MEDIDO: `nivel_orc_apos_save_ruim = 3` para
      um save que pedia 99, e `inventado_entrou = false`.
- [x] **Campanha em cinco atos**: Chegada, A ameaça, A descoberta, O confronto
      e Depois de Vharkul. Cada ato tem um **norte escrito** — o jogador nunca
      fica sem saber para onde ir.

      Decisão que evita um sistema paralelo: o ato **não é guardado**, é
      derivado de missão concluída, cristal rachado e chefe morto. Guardar num
      campo próprio criaria um segundo lugar onde a verdade mora, e os dois
      discordariam. MEDIDO: restaurar o mundo devolve o ato sozinho
      (`ato_apos_restaurar = 0`), sem ninguém mexer em nada.
- [x] **Conclusão e estado pós-jogo**: derrubar Vharkul abre o fecho do codex,
      encerra a trilha de chefe e muda o norte para "Carvalho respira. O bosque,
      agora, é problema de quem ficar". O jogador continua podendo jogar — não é
      tela de créditos, é o mundo respondendo.
- [x] **Progressão de diálogo após eventos e chefes**: condição `ato_min` /
      `ato_max` no diálogo, com **10 linhas** já usando. MEDIDO: a linha de
      pós-jogo é invisível antes (`linha_pos_jogo_antes = false`) e aparece
      depois (`= true`), sem ninguém acender bandeira quando o chefe morre.
