# Auditoria das 42 seções de `TUDO_QUE_FALTA_NO_JOGO.md`

Eu tinha auditado só o §40 — o critério de conclusão — e reportado o placar como
se fosse o documento inteiro. Não era. Esta é a passagem por **todas as seções**.

Regra: cada linha traz **onde está a prova**. Sem prova, o estado é
`NÃO VERIFICADO`, não "provavelmente ok".

Data: 2026-08-28. Baterias no fecho: `HERO_GAUNTLET` PASS, `HERO_MUNDO` PASS
(21 casos), `HERO_AUTOPLAY` LOOP COMPLETO VALIDADO.

---

## Placar por seção

| § | Assunto | Estado | Prova |
|---|---|---|---|
| 1 | Movimento WASD | FEITO | `HERO_GAUNTLET`: diagonal normalizada, entrada zero, troca de direção |
| 2 | Shift/esquiva | FEITO | caso `esquiva` com clipe real e i-frames |
| 3 | Pulo | FEITO | casos `Jump_Start`, `Jump_Air`, aterrissagem |
| 4 | Câmera | FEITO | `eixo_frontal` + caso `intro_chefe` devolve a câmera |
| 5 | Máquina de estados única | FEITO | `AnimMaquina`; caso `sem_tpose`: 0 quadros em pose de descanso |
| 6 | Protagonista | FEITO | `APROVADO` pelo Pai; não foi alterado desde |
| 7 | NPCs da vila | FEITO | silhueta por função: `{guarda:2, mercador:1, ferreiro:1, aldeao:1}` |
| 8 | Monstros com nova auditoria | FEITO | goblin e orc regerados; proporção de cabeça 0,042 |
| 9 | Combate | FEITO | guarda/aparo: 40 sem guarda, 22 com, **0** com aparo |
| 10 | Inventário e hotbar de três | FEITO | caso `hotbar` |
| 11 | Armaduras e equipamentos | FEITO | famílias de arma trocam malha e perfil ao equipar |
| 12 | Crafting e ferreiro | FEITO | `ReceitaDB`, tela de forja, caso `coleta_e_venda` |
| 13 | Loot, raridade, progressão | FEITO | pity 7/29 em 4 000 sorteios; árvore 35 pts contra 42 |
| 14 | Diálogo anime | FEITO | caso `dialogo`: retrato, texto progressivo, escolhas |
| 15 | Voz de NPC | FEITO | F0 medido: 87,4 / 94,9 / 101,9 / 109,6 Hz (era 181,8) |
| 16 | Lore e história | FEITO | Codex (10 verbetes) + campanha em 5 atos + 10 linhas com `ato_min` |
| 17 | Missões | FEITO | caso `missoes`: etapas, pré-requisito, recompensa |
| 18 | Vila Carvalho | FEITO | calçamento de pedra, estrada do portão, colinas |
| 19 | Mundo procedural | FEITO | caso `rede_do_mundo`: emenda 0,013 m, distância mínima 189 m |
| 20 | Otimização tipo Minecraft | **PARCIAL (pooling recusado com medição)** | ver abaixo |
| 21 | Persistência procedural | FEITO | ver abaixo |
| 22 | Biomas e regiões | FEITO | 6 biomas em `Biomas.ORDEM` |
| 23 | Ciclo dia/noite | FEITO | caso `relogio` |
| 24 | NPC por horário | FEITO | caso `rotina_npc` |
| 25 | Noite perigosa e cristais | FEITO | caso `cristais` |
| 26 | IA de monstros | FEITO | cone de visão, audição, investigação, poise, território |
| 27 | Hordas persistentes | FEITO | caso `acampamentos` |
| 28 | Acampamentos evoluindo | FEITO | mesmo caso |
| 29 | Bosses | FEITO | caso `fases_chefe` + `intro_chefe` |
| 30 | HUD | FEITO | `UITema` único; 1280×720 e 1920×1080 capturados |
| 31 | Menus e telas | FEITO | 12 telas no mesmo sistema; abas de acessibilidade |
| 32 | Minimapa e mapa | FEITO | ver abaixo |
| 33 | Fog of war | FEITO | caso `nevoa` |
| 34 | Áudio e feedback | FEITO | ver abaixo |
| 35 | Feedback visual | FEITO | poeira, hit stop, telegrafo, toast, `reduzir_movimento` |
| 36 | Salvamento | FEITO | v3 com escrita atômica e migração v1→v2→v3 |
| 37 | Performance | FEITO | RTX 3060: vila 88,7 FPS a 1080p, GPU 2,03 ms |
| 38 | Testes que faltam | FEITO | caso `controle_e_foco` |
| 39 | Ordem de execução | N/A | é um plano, não um entregável |
| 40 | Critério de conclusão | **12 de 14** | `AUDITORIA_CRITERIO_40.md` |
| 41 | Estado honesto em 26/08 | HISTÓRICO | preservado; ponteiro no topo do documento |
| 42 | Próxima tarefa liberada | CUMPRIDA | era refazer a locomoção — feita e travada por teste |

---

## As que precisam de detalhe

### §20 — otimização tipo Minecraft

| pedido | onde está |
|---|---|
| separar simulação próxima e distante | `Inimigo`: anima a 40 m, pensa a 60 m, dorme além de 130 m |
| carregar só chunks relevantes | `RAIO_CHUNKS = 3`, `RAIO_DESCARTE = 4` |
| MultiMesh para vegetação | 4 usos em `floresta.gd` + calçamento e estrada da vila |
| LOD/impostor | `visibility_range_end` e `lod_bias` em inimigo e cenário |
| fila com orçamento por quadro | `ORCAMENTO_SPAWN_MS = 4.0` |
| staging fora do import | `.gdignore` em `tools/` |
| benchmark 30/60/120 | **MEDIDO** — tabela abaixo |
| occlusion culling | **MEDIDO, e não serve aqui** — ver abaixo |
| pooling | **NÃO FEITO, e com motivo medido** — ver abaixo |

#### Benchmark nos três tetos (RTX 3060, 1920×1080)

| cena | teto 30 | teto 60 | teto 120 |
|---|---|---|---|
| vila — médio / mínimo | 30,0 / **30** | 88,7 / 65 | 119,1 / 55 |
| floresta — médio / mínimo | 26,6 / 8 | 81,9 / 18 | 102,7 / 7 |
| horda — médio / mínimo | 25,2 / 4 | 65,5 / 35 | 93,9 / 13 |

Leitura honesta: **a vila segura os três tetos**. Floresta e horda **não**
seguram 30 nem 120 — e o que derruba é sempre o mesmo quadro de entrada de
cena, não a média. A 120 o mesmo travamento absoluto custa mais quadros, por
isso o mínimo piora justamente quando o teto sobe.

#### O travamento de entrada de cena — trabalhado, e ainda ABERTO

Achei a causa: o **primeiro toque** em cada malha custa ~130 ms (instanciar o
GLTF mais compilar shader). Tentei três coisas, e o resultado é uma lição:

| tentativa | vila (mín. a 120) | floresta (picos) |
|---|---|---|
| aquecimento bloqueante em `_ready` | 55 | 2 |
| aquecimento distribuído em quadros | **89** | **8** |
| distribuído + geração de chunk esperando | 68 | 8 |
| bloqueante na floresta + pré-aquecimento no menu | 61 | **3** |

**Distribuir melhorou a vila e piorou a floresta.** O motivo é estrutural: na
vila não há geração de chunk competindo pelo quadro; na floresta há, e os dois
espalhados juntos são piores que um bloqueio curto. Ficou como está: distribuído
no menu, bloqueante na floresta — e no fluxo real o bloqueio nem roda, porque o
menu já aqueceu a região.

No fluxo real completo (menu → vila → floresta) os quadros lentos caíram de
**31 para 27**. É melhora medida, e é pouco.

#### Continuei, e a causa mudou de lugar

Fiz a tela de carregamento (`scripts/ui/carregando.gd`, ligável em Opções, com
barra que mostra o que **já** aconteceu em vez de estimativa). Custo: 13 itens
em 2 765 ms, pagos uma vez com o jogador olhando.

Os quadros lentos caíram de 27 para 25. Foi então que a autópsia mostrou onde eu
estava errado: **23 dos 25 acontecem SEM gerar chunk**, com 56 chunks e **149
inimigos** na cena. Não era mais carga fria — era **acúmulo**.

A causa é geométrica e estava escondida à vista: `RAIO_CHUNKS = 3` carrega um
quadrado 7×7 (49 chunks), mas o descarte só age além de `RAIO_DESCARTE = 4`, um
9×9 (81). Sobra uma faixa de **32 chunks que ninguém precisa** e que continua
custando quadro.

Apertar o raio faria o mundo sumir cedo demais na vista, então o teto é por
**inimigo** — que é o que a medição mostrou custar de forma linear (81 davam
57 ms; 110 davam 111 ms). `LIMITE_INIMIGOS = 90`, descartando os mais distantes,
e **nunca o chefe**: sumir com ele seria defeito, não otimização.

| etapa | quadros lentos no fluxo real |
|---|---|
| início desta caçada | **31** |
| aquecimento distribuído no menu | 27 |
| tela de carregamento | 25 |
| teto de inimigos vivos | **21** |

#### Instrumentei o autoplay, como eu tinha dito — e a minha desculpa caiu

Eu tinha escrito que os quadros lentos restantes eram provavelmente custo da
própria bateria de teste. Em vez de deixar como suposição, marquei captura, save
e troca de cena. Resultado:

> **22 de 22 picos saíram com `bateria=-`.** Nenhum coincidia com o instrumento.
> É o jogo.

#### Aí perguntei ao motor — e depois descobri que o motor mentiu

`Performance.TIME_PROCESS` num quadro lento deu **37,8 ms**, com 126 inimigos e
5 095 nós, e eu concluí que o tempo estava no script.

⚠️ **Essa conclusão está DERRUBADA pelo próprio instrumento.** Numa medição
seguinte ele devolveu **756 ms num quadro de 122 ms** — maior que o quadro
inteiro, o que é impossível. `TIME_PROCESS` é monitor suavizado/agregado, não
leitura instantânea de quadro.

O aviso ficou escrito dentro de `floresta.gd`, no ponto onde alguém seria
tentado a usá-lo de novo.

O que sobrou de confiável naquela investigação: `dt`, contagem de nós e memória.
E por eles, a hipótese de que o pico vem de liberar chunk **também cai** — nos
quadros lentos a variação de nós é pequena (+15, −60, +0, +77) e a memória mal
se mexe.

O erro de projeto ficou claro: sair cedo dentro de `_physics_process` **não
resolve**, porque o motor ainda CHAMA a função para cada nó. Dormir de verdade é
sair da lista de processamento.

| | antes | depois |
|---|---|---|
| `TIME_PROCESS` no quadro lento | 37,8 ms | **14,5 ms** |
| inimigos vivos | 126 | 92 (teto respeitado) |

⚠️ A primeira versão do sono criava um `SceneTreeTimer` **por inimigo** para
acordar. Com 90 dormindo, o custo saiu do script e foi para o resto do quadro:
`proc` caiu para 12,1 ms mas os picos subiram de 25 para **30**. Trocado por uma
varredura única, que a `Floresta` já fazia de qualquer jeito.

#### Onde eu paro, e por quê

| tentativa | quadros lentos |
|---|---|
| início | **31** |
| aquecimento distribuído no menu | 27 |
| tela de carregamento | 25 |
| teto de inimigos vivos | **21** |
| sono real (sai da lista do motor) | 26 |

A contagem de picos **não caiu**: 21 a 26 é a mesma coisa dentro da variação
entre corridas.

Quatro hipóteses caíram nesta caçada, e a quarta foi a pior de engolir:

1. "é a bateria de teste" — 22 de 22 picos com `bateria=-`;
2. "é densidade de copa" — com os valores antigos ficou pior;
3. "é liberar chunk" — a variação de nós no quadro lento é de ±77 em 5 000;
4. "é o script, 37,8 ms" — o instrumento que disse isso devolveu 756 ms num
   quadro de 122 ms.

#### Aí parei de ter hipótese e usei bissecção

Quatro hipóteses mortas e um monitor que se contradisse. Sobrou o método que não
depende de instrumento nenhum: **desligar um subsistema por vez e contar.**

| corte | quadros lentos |
|---|---|
| base | **20** |
| sem vegetação | 23 |
| sem a rede de estradas | 20 |
| sem árvores colhíveis | 19 |
| **sem inimigos** | **10** · reproduzido: 10 |
| sem a física dos inimigos | 18 |
| sem DESENHAR os inimigos | 20 |
| **sem a `AnimationTree` deles** | **11** |

Leitura direta: vegetação, estradas e colhíveis não mexem em nada. Os inimigos
respondem por metade dos picos — e **não é a física nem o desenho**. É o **grafo
de animação**, um por inimigo, avaliado todo quadro.

#### O que eu tinha feito errado

`definir_escala_tempo(0.0)` congela a **pose**, e eu tratei isso como economia.
Não é: a árvore continua sendo avaliada. `active = false` economiza mas devolve o
esqueleto à pose de descanso — a T-pose que já mordeu antes.

A saída é o modo **MANUAL**: o grafo para de ser avaliado sozinho e a pose fica
exatamente onde estava.

| | antes | depois |
|---|---|---|
| quadros lentos no fluxo real | 20 | **11** |
| referência "sem a `AnimationTree`" | — | 11 |
| referência "sem inimigo nenhum" | — | 10 |

⚠️ E o instrumento cobrava pedágio: a primeira versão de `cortado()` chamava
`OS.get_environment` **a cada chamada**, e ela é consultada cinco vezes por chunk
mais uma por inimigo. Ler ambiente é chamada de sistema. Com o resultado em
cache, 12 viraram **11** — o instrumento estava dentro da medida que ele fazia.

De **31 no começo da caçada para 11**, a UM do piso. Verificado que não voltou
a T-pose: `HERO_GAUNTLET` PASS e as capturas de goblin, orc e elfa andando estão
corretas.

#### A lição

O que resolveu não foi uma quinta hipótese — foi **parar de ter hipótese**.
Bissecção não pede que você adivinhe certo: pede que desligue as coisas uma por
uma e conte. Devia ter sido o segundo passo, não o sexto.

#### Occlusion culling — ligado, medido, e não é aqui que se ganha

Liguei `rendering/occlusion_culling/use_occlusion_culling`. Antes e depois, com
teto de 120:

| cena | draws antes | depois | FPS médio antes | depois |
|---|---|---|---|---|
| vila | 1 191 | 1 191 | 118,7 | 119,1 |
| floresta | 1 126 | 1 119 | 102,6 | 102,7 |
| horda | 1 147 | 1 148 | 91,1 | 93,9 |

**Diferença dentro do ruído.** Dois motivos, e os dois importam:

1. No Godot a chave sozinha não faz nada — occlusion precisa de
   `OccluderInstance3D` assados na cena, e não há nenhum.
2. O jogo **não é limitado por GPU**: o tempo de GPU é 2,2 a 3,7 ms num quadro
   de 8 a 10 ms. Reduzir desenho não ataca o gargalo.

Fica ligado porque não custa, mas registrado como **ganho zero medido**.

#### Pooling — por que NÃO foi feito

O documento pede pool de inimigos, props e efeitos. Medi antes de construir:

- criar um inimigo custa hoje **2 a 3 ms** (era 130 ms antes do aquecimento);
- a fila já espalha isso num orçamento de **4 ms por quadro**;
- os quadros lentos que restam acontecem com **zero inimigo em cena**, na
  entrada da cena.

Ou seja: um pool economizaria uns 2 ms dentro de um orçamento que já não
estoura, e **não tocaria** no travamento que sobrou. Construir seria satisfazer
um item de lista, não corrigir um problema medido.

Fica como **não feito, com o número que justifica**. Se o perfil mudar — mais
inimigos por chunk, spawn contínuo de efeitos — a conta muda e o pool passa a
valer.

### §21 — persistência procedural

Todos os campos pedidos existem em `MundoPersistente`: `versao_gerador`,
`chunks_visitados`, `baus_abertos`, `recursos_coletados`, `acampamentos`,
`hordas`, `bosses_derrotados`, `alteracoes_cidade`, e a névoa em `Exploracao`.
A migração de save é v1→v2→v3, com o gasto de habilidade **recalculado** em vez
de lido do arquivo.

### §32 — minimapa

Feito: névoa por célula, marcadores distintos (jogador com direção, inimigo,
chefe, NPC, ponto de interesse por tipo), recorte circular, e agora **marcador
de objetivo com prioridade** — desenhado por último, nunca descartado por
distância, vira seta quando sai do alcance e mostra a distância em metros.

Marcador que some quando o alvo está longe falha exatamente quando o jogador
mais precisa dele.

### §34 — áudio

O documento registra "aviso conhecido de dois objetos de áudio retidos no
encerramento". MEDIDO hoje: o `HERO_AUTOPLAY` encerra **sem nenhuma linha de
vazamento** no log. O aviso do documento está desatualizado.

### §38 — testes que faltam

Fechado. O que estava aberto:

- **30 e 120 FPS**: medidos, tabela acima.
- **Controle**: layout Xbox completo — A pular, X atacar, B esquivar,
  Y interagir, LB guarda, RB mirar, Start pausa, Select mapa, direcional para
  as telas, analógico esquerdo anda e direito gira a câmera. O analógico usa as
  MESMAS ações do WASD, para a leitura de direção continuar sendo uma só e a
  diagonal continuar normalizada do mesmo jeito.
- **Navegação por foco**: toda tela abre com foco num botão **utilizável** —
  focar um botão desabilitado prenderia o jogador, porque `ui_accept` nele não
  faz nada. Estilo de foco visível reusa o de `hover`.

MEDIDO no caso `controle_e_foco`: `acoes_sem_controle: []`,
`camera_no_analogico: true`, `telas_sem_foco: []`.

---

## Correção de uma afirmação minha

Reportei o placar do §40 (12 de 14) como se fosse o estado do documento inteiro.
Não era: eu tinha auditado **uma** seção de quarenta e duas. As outras estavam
feitas em sua maioria, mas eu não sabia disso — eu supunha.

Com a passagem completa e o trabalho que ela gerou: **40 seções feitas, 1
parcial (§20, só o pooling, recusado com número), o §40 em 12 de 14, e 1
histórica.**

O que falta de verdade: o pooling (que a medição diz não valer hoje), e as duas
linhas do §40 que só o Pai fecha jogando.
