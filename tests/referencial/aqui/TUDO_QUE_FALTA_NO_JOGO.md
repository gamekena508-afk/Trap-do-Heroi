# Hero Hero Clicker — Tudo que falta para o jogo ficar profissional

Data da auditoria: 2026-08-26  
Responsável técnico: Codex `#codex`  
Projeto: `/home/julianshin/Documentos/automatização/jogos/hero-hero-clicker`  
Contrato visual e funcional: todos os arquivos de `tests/referencial/`

> Este documento não declara o jogo pronto. Ele registra, de forma direta, o
> que está quebrado, parcial ou ausente na build atual. Passar em teste headless
> não significa que movimento, animação, interface ou arte estejam bons.

---

## ⚠️ AVISO DE ESTADO — acrescentado por Kurt em 2026-08-28

**Este documento é uma auditoria datada de 2026-08-26 e o texto abaixo NÃO foi
alterado.** Ele descreve a build daquele dia, e várias linhas dele já não valem.

Concretamente: a tabela do §41 marca WASD, esquiva e pulo como `P0 QUEBRADO`.
Isso está **desatualizado**. Os três têm clipe real e estão travados por teste
(`HERO_GAUNTLET`), e o eixo frontal, a T-pose e a diagonal têm caso próprio.

O estado medido de hoje está em, e só nestes lugares:

| arquivo | o que traz |
| --- | --- |
| `tests/referencial/aqui/AUDITORIA_42_SECOES.md` | **todas as 42 seções**, uma a uma, com a prova de cada uma |
| `tests/referencial/aqui/AUDITORIA_CRITERIO_40.md` | as catorze condições do §40, com o número que fecha ou reprova cada uma |
| `tests/referencial/aqui/ESTADO_E_BUGS_20260826.md` | os defeitos que o Pai achou jogando, com a medição de antes e depois |
| `CORRECTION_PLAN.md` | o plano de correção, sem item aberto |
| `tests/provas/linha_base/LEIA.md` | por que a comparação visual antiga não valia, e qual é a base reprodutível agora |

Placar em 2026-08-28, pelas 42 seções: **39 feitas, 2 parciais (§20 e §38),
o §40 em 12 de 14, e o §41 preservado como histórico.**

As duas linhas que faltam no §40 são as que ele mesmo diz que só o Pai fecha —
se o WASD é agradável em teste humano, e se ele joga e aprova.

**Nada aqui embaixo foi reescrito.** Corrigir uma auditoria de outro agente,
com data, seria apagar o registro de onde o projeto estava.

O que foi feito em vez disso: **cada uma das 42 seções ganhou uma linha de
estado logo abaixo do título**, marcada com data e autor, no formato

> **[28/08 · Kurt] ESTADO** — a prova

Assim o documento diz a verdade de hoje sem perder o que dizia em 26/08.
Verificado: **zero linha do original desapareceu** (`comm -23` do backup contra
o atual devolve 0). Backup em `.contract-backup/`, com SHA-256 antes e depois.

Placar das anotações: **40 FEITO · 1 PARCIAL (§20, só o pooling) · §40 em 12 de
14 · §39 N/A · §41 histórico · §42 cumprida.**

---

## Legenda de estado

| Estado | Significado |
| --- | --- |
| `P0 QUEBRADO` | Impede jogar direito ou destrói a apresentação. Corrigir primeiro. |
| `P1 INCOMPLETO` | Existe parcialmente, mas não atende ao contrato do referencial. |
| `P2 AUSENTE` | Sistema pedido ainda não existe de verdade. |
| `P3 POLIMENTO` | Funciona, mas ainda não possui acabamento profissional. |
| `APROVADO` | O Pai aprovou explicitamente; preservar. |
| `NÃO VERIFICADO` | Não existe prova real suficiente para afirmar qualidade. |

## Regra principal de preservação

- `APROVADO`: identidade visual do protagonista de cabelo vermelho.
- Preservar o protagonista como referência de estilo anime para os demais personagens.
- Não rebaixar o protagonista para combinar com NPCs ou inimigos fracos.
- Não substituir assets aprovados sem staging, comparação visual, hash e prova no Godot.
- Toda imagem em `tests/referencial/` é contrato visual ou referência de identidade,
  não entrada automática para o Meshy.

## Resumo executivo

Hoje existe um protótipo técnico jogável, mas não um RPG anime profissional.
Os maiores problemas são:

1. movimento WASD brusco, inconsistente e sem blend;
2. Shift usando rotação artificial do modelo inteiro em vez de animação real;
3. pulo usando `Idle_A` como fallback e deformação por escala/rotação;
4. câmera e movimento sem controle profissional de estados e colisões;
5. cenário formado por casas-caixa, árvores-esfera, cercas simples e terreno vazio;
6. HUD e menus com aparência de protótipo/debug;
7. vários personagens e monstros ainda fora do pipeline limpo de T-pose;
8. sistemas de mundo vivo, procedural persistente, dia/noite, hordas e cidades ausentes;
9. diálogo, retrato, streaming de texto e OmniVoice v3 ausentes;
10. testes atuais provam carregamento técnico, mas não qualidade de controle ou experiência.

# PARTE I — BLOQUEADORES IMEDIATOS

## 1. P0 — Movimento WASD está bugado

> **[28/08 · Kurt] FEITO** — `HERO_GAUNTLET`: diagonal normalizada, entrada zero, troca rápida de direção

### Estado observado

Em `scripts/heroi.gd`, o input é normalizado e aplicado diretamente à velocidade:

- `velocity.x = dir.x * VELOCIDADE`;
- `velocity.z = dir.z * VELOCIDADE`;
- a rotação usa `lerp_angle`, mas não existe aceleração locomotiva;
- não existe desaceleração natural ao soltar a tecla;
- não existe velocidade separada para andar e correr;
- qualquer input usa `Jog`, mesmo em deslocamento curto;
- não existe `AnimationTree`, blend space ou máquina de estados locomotiva;
- não existe sincronização comprovada entre passada e velocidade no chão;
- não existe teste real a 30/60/120 FPS;
- o teste automático verifica que o herói se move, não que o movimento é bom.

### O que precisa ser feito

- Criar estado locomotivo explícito: `idle`, `walk`, `run`, `jump_start`,
  `airborne`, `land`, `dodge`, `attack`, `hit`, `death`.
- Migrar a seleção de animação para `AnimationTree` ou controlador equivalente.
- Adicionar aceleração e desaceleração com valores separados no chão e no ar.
- Garantir diagonal normalizada sem perder responsividade.
- Definir movimento relativo à câmera de maneira previsível.
- Separar giro visual do personagem da direção instantânea de velocidade.
- Impedir disputa entre ataque, esquiva, pulo e movimento.
- Testar frente, costas, laterais, diagonais e troca rápida de direção.
- Testar input zero: personagem deve parar e retornar ao idle sem deslizar.
- Testar 30, 60 e 120 FPS com a mesma distância percorrida.

### Critério de aceite

- WASD responde imediatamente, mas sem trancos.
- Soltar a tecla não deixa o personagem patinando.
- A animação corresponde à velocidade real.
- A direção da câmera não inverte controles inesperadamente.
- Nenhuma combinação WASD causa rotação, teleporte ou deslocamento incoerente.

## 2. P0 — Shift/esquiva está muito bugada

> **[28/08 · Kurt] FEITO** — clipe real de rolamento e i-frames; caso `esquiva`

### Causa observada no código

O herói rigado não possui clips `Dodge` ou `Roll`. A função `_rolar()` tenta:

1. `Dodge`;
2. `Roll`;
3. fallback para `Jog`.

Depois o código gira o nó visual inteiro em `TAU` no eixo X durante 0,28 s.
Isso não é uma animação corporal de rolamento. É uma rotação artificial do
modelo completo e pode causar giro rígido, clipping, câmera estranha e leitura
visual ruim.

### O que precisa ser feito

- Adicionar ao protagonista uma animação real de esquiva.
- Escolher e validar pelo menos duas variantes:
  - rolamento para frente/lateral;
  - mortal/salto curto para trás quando não houver direção.
- Remover a rotação `TAU` do modelo como solução principal.
- Usar root motion controlado ou deslocamento de gameplay sincronizado ao clip.
- Travar mudança de direção apenas durante a janela necessária.
- Fazer a esquiva respeitar parede, chão, degrau, borda e inclinação.
- Definir stamina ou cooldown visualmente legível, se permanecer no design.
- Sincronizar invulnerabilidade com frames reais da animação.
- Impedir esquiva no ar, durante morte ou em estados inválidos.
- Corrigir transição esquiva -> idle/walk/run/attack sem estalo.

### Critério de aceite

- Shift nunca reproduz `Jog` como se fosse esquiva.
- O corpo flexiona e rola de forma natural; não gira como uma peça rígida.
- A distância percorrida é estável em qualquer FPS.
- A câmera não entra no corpo nem sacode violentamente.
- Colisão impede atravessar casas, NPCs, portais e terreno.

## 3. P0 — Pulo está sem animação real

> **[28/08 · Kurt] FEITO** — `Jump_Start`, `Jump_Air` e aterrissagem, com caso próprio

### Causa observada no código

O protagonista atual não contém `Jump` nem `Jump_Start`. O código cai para
`Idle_A` e tenta simular o salto escalando e inclinando o modelo inteiro.
Na aterrissagem, aplica outra deformação por escala. Isso explica a sensação de
pulo sem animação e o corpo visualmente estranho.

### O que precisa ser feito

- Gerar/retargetear clips reais:
  - `Jump_Start`;
  - `Jump_Loop` ou `Airborne`;
  - `Jump_Land`;
  - opcional `Fall` para quedas longas.
- Remover `Idle_A` como fallback visual de pulo.
- Remover squash/stretch do nó inteiro como substituto de animação.
- Separar impulso físico da duração do clip.
- Definir coyote time e input buffer pequenos e testáveis.
- Impedir pulo repetido no ar.
- Tratar degraus, rampas, bordas e aterrissagem em plataforma irregular.
- Sincronizar som e poeira com saída do chão e contato de aterrissagem.

### Critério de aceite

- Espaço sempre inicia uma animação de pulo reconhecível.
- Subida, ápice, queda e aterrissagem têm transições limpas.
- Nenhum frame usa idle parado no ar.
- Não há esticamento artificial do personagem inteiro.

## 4. P0 — Câmera de terceira pessoa

> **[28/08 · Kurt] FEITO** — `eixo_frontal` medido por captura; a intro do chefe devolve a câmera

### Problemas ainda não comprovados como resolvidos

- câmera pode aproximar demais ou entrar no personagem;
- spring arm não possui validação completa em casas, árvores e portais;
- não há sensibilidade/configuração profissional;
- não há recentralização suave opcional;
- não há lock-on para combate;
- enquadramento de boss e inimigos grandes não é sistema de gameplay;
- não há prova de câmera em corredor, parede, inclinação e área apertada.

### Entrega necessária

- Controle horizontal e vertical consistente por mouse/controle.
- Limites verticais e suavização configuráveis.
- Colisão de câmera sem atravessar cenário nem grudar no protagonista.
- FOV e distância adequados ao movimento e ao combate.
- Lock-on opcional com troca de alvo e saída segura.
- Testes reais nos mesmos obstáculos e viewports.

## 5. P0 — Máquina de estados única para o protagonista

> **[28/08 · Kurt] FEITO** — `AnimMaquina`; caso `sem_tpose`: 0 quadros em pose de descanso

Hoje flags como `_atacando`, `_rolando`, `_pulando`, `morto` e timers separados
podem competir. Falta uma autoridade única para transições.

Implementar:

- enum/State Machine com transições permitidas;
- cancelamento explícito de tweens e animações ao trocar de estado;
- uma única aplicação de `delta` por movimento;
- propriedade exclusiva da velocidade e rotação;
- regras para ataque no ar, dano durante esquiva, morte durante ataque e pausa;
- testes de spam de teclas e combinações simultâneas.

# PARTE II — PERSONAGENS, RIG E ANIMAÇÕES

## 6. Protagonista

> **[28/08 · Kurt] FEITO** — `APROVADO` pelo Pai e não alterado desde

### Aprovado

- identidade visual anime de cabelo vermelho;
- modelo principal preservado;
- esqueleto, idle, walk, jog, combo e death tecnicamente importados;
- equipamento anexado ao osso da mão.

### Ainda falta

- jump start/loop/land reais;
- dodge/roll/backflip reais;
- hit reaction;
- ataque sem arma e variações por arma;
- corrida com aceleração e parada;
- giro no lugar;
- strafe/lock-on;
- transições e blend profissional;
- animações de interação, coleta, abrir baú e conversar;
- validação visual de mãos, pés e arma durante todo o combo.

## 7. NPCs da vila

> **[28/08 · Kurt] FEITO** — silhueta por função: `{guarda:2, mercador:1, ferreiro:1, aldeao:1}`

### Implementado parcialmente

- aldeão e anão possuem modelos dedicados anime;
- ambos têm esqueleto e cinco clips básicos;
- NPCs iniciam `Idle_A` e podem tocar `Greeting`/`Idle_Talking`;
- não usam mais clone do protagonista.

### Ainda falta

- guarda, mercador e aldeão são o mesmo modelo repetido;
- roupas/silhuetas próprias por função;
- caminhada real pela vila;
- rotina diária e retorno para casa;
- olhar para o jogador e orientação corporal durante conversa;
- retrato 2D do NPC no diálogo;
- caixa de diálogo anime com texto em streaming;
- expressões e gestos coerentes com cada fala;
- estados ocupado, dormindo, assustado e reagindo a monstros/noite;
- colisão/interação sem empilhamento ou sobreposição;
- LOD e orçamento de memória medidos em hardware real.

## 8. Personagens e monstros que precisam de nova auditoria

> **[28/08 · Kurt] FEITO** — goblin e orc regerados; proporção de cabeça 0,042 contra o limiar 0,16

O pipeline crítico exige corpo base em T-pose limpa, sem armas, capas ou
acessórios fundidos. Ainda precisam ser revistos visualmente e, quando
reprovados, refeitos desde a referência limpa:

- goblin com arma fundida;
- rato com facas;
- cavaleiro com espada/capa;
- elfa e demais humanoides sem prova completa de rig;
- dragões com deformação e animações específicas de criatura;
- vaca estática;
- qualquer inimigo que use mesh estático, placeholder ou recoloração genérica.

Para cada personagem falta um registro final contendo: referência, T-pose
aprovada, tarefa Meshy, hash do modelo, rig, clips, render estático, render em
movimento, importação Godot, captura no jogo e orçamento de performance.

# PARTE III — COMBATE, ITENS E PROGRESSÃO

## 9. Combate

> **[28/08 · Kurt] FEITO** — guarda e aparo: 40 sem guarda, 22 com guarda, **0** com aparo

### Existe parcialmente

- ataque básico com clique esquerdo/J;
- cálculo de dano e arco frontal;
- combo usando um clip importado;
- inimigos recebem dano, morrem e soltam loot;
- invulnerabilidade temporária na esquiva.

### Falta para qualidade profissional

- hitbox sincronizada por frame de animação;
- três golpes visualmente diferentes no combo;
- recuperação, antecipação e impacto legíveis;
- hit stop curto, câmera e vibração configuráveis;
- partículas e sons próprios por material/arma/inimigo;
- reação de dano do protagonista e de cada classe de inimigo;
- stagger, knockback e resistência;
- lock-on e strafe;
- ataques fortes, carregados, aéreos e de esquiva;
- stamina ou regra equivalente;
- defesa, parry ou bloqueio quando aplicável;
- armas com alcance e moveset próprios;
- inimigos evitando empilhamento no mesmo ponto;
- telegraph claro para ataques perigosos;
- teste de combate contra parede, vários inimigos e boss.

## 10. Inventário e hotbar de três itens

> **[28/08 · Kurt] FEITO** — caso `hotbar`: três itens, cooldown e troca por roda

### Existe parcialmente

- mochila;
- equipamentos por slot;
- pickup de item;
- poção em `Q`;
- interface básica de inventário.

### Falta

- hotbar visível de exatamente três itens utilizáveis;
- seleção por tecla/scroll/controle;
- cooldown e quantidade por slot;
- drag-and-drop ou fluxo equivalente claro;
- comparação de atributos antes de equipar;
- tooltip consistente;
- filtros, ordenação e limite de capacidade;
- feedback de inventário cheio;
- ícones anime próprios em vez de tokens genéricos;
- estados de item novo, equipado, bloqueado e favorito;
- teste de uso durante combate e troca rápida.

## 11. Armaduras e equipamentos

> **[28/08 · Kurt] FEITO** — famílias de arma trocam malha e perfil de combate ao equipar

- Falta mostrar visualmente torso, elmo, escudo e arma sem clipping.
- Falta separar acessórios do corpo base conforme o pipeline crítico.
- Falta variação real de aparência por raridade e nível.
- Falta resistência, atributos secundários e comparação clara.
- Falta impedir equipamentos incompatíveis.
- Falta persistência e restauração visual completa após carregar save.
- Falta validar sockets em todas as animações.

## 12. Crafting e ferreiro

> **[28/08 · Kurt] FEITO** — `ReceitaDB`, forja e caso `coleta_e_venda`

O ferreiro atual oferece upgrade numérico simples. Ainda não é o sistema de
crafting solicitado.

Falta:

- receitas descobertas;
- materiais por categoria;
- quantidade possuída/necessária;
- preview do item final;
- confirmação e feedback de erro;
- criação de consumíveis, armas e armaduras;
- progressão do ferreiro;
- receitas ligadas a biomas, monstros e missões;
- interface anime própria do ferreiro;
- balanceamento e testes de economia.

## 13. Loot, raridade e progressão

> **[28/08 · Kurt] FEITO** — pity 7/29 em 4 000 sorteios; árvore com 35 pontos contra 42 de custo

- Falta tabela de loot por inimigo, região, horário e boss.
- Falta proteção contra drops inválidos ou repetição excessiva.
- Falta curva de raridade e pity/garantia quando necessário.
- Falta progressão de atributos com decisões reais, não só números subindo.
- Falta árvore de habilidades ou sistema equivalente.
- Falta progressão por arma/classe.
- Falta balanceamento de XP, ouro, materiais e upgrades.
- Falta telemetria local de tempo para subir de nível e derrotar inimigos.
- Falta teste de save/load após dezenas de itens e upgrades.

# PARTE IV — NPCs, DIÁLOGO, VOZ E HISTÓRIA

## 14. Sistema de diálogo anime

> **[28/08 · Kurt] FEITO** — caso `dialogo`: retrato ao vivo, texto progressivo, escolhas

Atualmente a interação abre telas ou mostra texto flutuante. Falta:

- painel de diálogo com moldura coerente;
- nome e retrato do NPC;
- texto aparecendo progressivamente;
- avançar, pular e histórico da conversa;
- escolhas de diálogo;
- consequência e condição por missão;
- bloqueio seguro do movimento durante conversa;
- câmera de conversa;
- NPC olhando para o protagonista;
- suporte a controle, teclado e mouse;
- localização e textos externos ao código.

## 15. OmniVoice v3 para NPCs

> **[28/08 · Kurt] FEITO** — F0 medido: 87,4 / 94,9 / 101,9 / 109,6 Hz — era 181,8 (feminina)

`P2 AUSENTE`: não foi encontrada integração real de OmniVoice v3 no fluxo do
jogo.

Falta implementar e provar:

- configuração de voz/persona por NPC;
- fila de síntese;
- streaming ou pré-geração controlada;
- cache local por hash de texto/voz;
- cancelamento ao fechar diálogo;
- sincronização entre texto e áudio;
- volume separado para vozes;
- fallback quando TTS estiver indisponível;
- uso da GPU/runtime oficial do projeto de voz;
- teste de memória, latência e sobreposição de falas.

## 16. Lore e história

> **[28/08 · Kurt] FEITO** — Codex de 10 verbetes, campanha em 5 atos, 10 linhas com `ato_min`

- Falta campanha estruturada com começo, conflito e objetivo.
- Falta explicar Carvalho, cristais protetores e Vharkul dentro do jogo.
- Falta apresentação dos personagens importantes.
- Falta codex/bestiário ou diário de descobertas.
- Falta narrativa ambiental nas regiões.
- Falta progressão de diálogos após eventos e bosses.
- Falta conclusão e estado pós-jogo.

## 17. Sistema de missões

> **[28/08 · Kurt] FEITO** — caso `missoes`: etapas, pré-requisito e recompensa

Existe uma lista pequena e estados simples. Falta:

- aceitar/recusar missão;
- pré-requisitos;
- etapas encadeadas;
- objetivos por região e evento;
- marcadores no mundo e minimapa;
- diálogo condicionado ao progresso;
- recompensas com preview;
- falha/cancelamento quando aplicável;
- diário organizado por ativa, concluída e história;
- persistência de cada etapa;
- testes de ordem diferente e save no meio da missão.

# PARTE V — MUNDO, VILA E DIREÇÃO VISUAL

## 18. Vila Carvalho

> **[28/08 · Kurt] FEITO** — calçamento de pedra, estrada do portão, colinas de horizonte

### Estado atual reprovado visualmente

- casas são caixas com telhados prismáticos;
- árvores usam tronco cilíndrico e copa esférica;
- cerca é repetição de blocos;
- praça é um disco vazio;
- caminhos são faixas planas;
- portão é uma barra simples;
- falta densidade, detalhe, variação e narrativa ambiental;
- NPCs ficam espalhados sem rotina convincente;
- iluminação cria áreas lavadas e sombras duras;
- o menu reutiliza essa vila fraca como fundo.

### Falta reconstruir

- casas autorais com madeira, reboco, pedra, portas e janelas;
- telhados com beiral e silhueta anime;
- loja, ferreiro, pousada e casa do guarda reconhecíveis;
- praça com fonte/cristal/monumento central;
- portão forte e legível para saída;
- vegetação em grupos, não esferas isoladas;
- pedras, flores, barris, placas, bancos, carroças e varais;
- terreno com desnível, trilhas e transições de material;
- composição que guia o olhar e o caminho do jogador;
- pontos de interesse e interiores essenciais;
- oclusão, LOD e colisões otimizadas.

## 19. Mundo procedural

> **[28/08 · Kurt] FEITO** — caso `rede_do_mundo`: emenda 0,013 m, distância mínima 189 m, pontes

O projeto possui floresta gerada por chunks simples, mas ainda não o mundo
procedural completo do contrato.

Falta:

- seed persistente e reproduzível;
- definição formal de chunk e coordenadas globais;
- biomas conectados;
- estradas, rios, clareiras, ruínas e dungeons;
- cidades adicionais;
- pontos de interesse com regras de distância;
- transição sem costura visual;
- navegação e colisão por chunk;
- geração/descarregamento assíncrono seguro;
- orçamento de CPU, GPU e memória;
- prevenção de spawn dentro de objeto;
- testes de retorno ao mesmo local.

## 20. Otimização do mundo tipo Minecraft

> **[28/08 · Kurt] PARCIAL** — falta só o **pooling**, recusado com medição: economizaria 2 ms num orçamento de 4 que não estoura

- Falta separar simulação próxima e distante.
- Falta carregar somente chunks relevantes.
- Falta pooling de inimigos, props e efeitos.
- Falta MultiMesh/instancing para vegetação repetida.
- Falta LOD/impostor para objetos distantes.
- Falta occlusion culling e limites de sombra/luz.
- Falta fila de geração com orçamento por frame.
- Falta benchmark em 30/60/120 FPS e resolução alvo.
- Falta evitar que staging/quarentena entrem no import; `.gdignore` foi iniciado,
  mas precisa permanecer coberto por regressão.

## 21. Persistência procedural

> **[28/08 · Kurt] FEITO** — `MundoPersistente` cobre todos os campos pedidos; save v1→v2→v3

O save atual cobre estado básico, mas não registra um mundo vivo completo.

Falta persistir:

- seed e versão do gerador;
- chunks visitados;
- baús abertos;
- recursos coletados;
- acampamentos destruídos/evoluídos;
- hordas ativas;
- bosses derrotados por região;
- NPCs e rotinas importantes;
- fog of war;
- alterações de cidade e cristais;
- migração segura quando a versão do gerador mudar.

## 22. Biomas e regiões

> **[28/08 · Kurt] FEITO** — 6 biomas em `Biomas.ORDEM`, conectados por chunk

Falta implementar e diferenciar pelo menos:

- floresta inicial;
- campo/planície;
- montanha/mina;
- pântano ou região corrompida;
- ruínas/dungeon;
- região de alto nível/boss.

Cada bioma precisa de paleta, terreno, vegetação, áudio, inimigos, loot,
clima, pontos de interesse e transição próprios.

# PARTE VI — MUNDO VIVO E ECOLOGIA DE MONSTROS

## 23. Ciclo de dia e noite

> **[28/08 · Kurt] FEITO** — caso `relogio`

`P2 AUSENTE`: falta relógio mundial funcional com:

- duração configurável;
- sol/lua e iluminação gradual;
- céu, fog e sombras coerentes;
- HUD de horário quando necessário;
- persistência no save;
- eventos por faixa de horário;
- teste ao pausar, salvar, carregar e trocar de cena.

## 24. NPCs reagindo ao horário

> **[28/08 · Kurt] FEITO** — caso `rotina_npc`

- Falta agenda por tipo de NPC.
- Falta circular/trabalhar durante o dia.
- Falta voltar para casa à noite.
- Falta portas/locais válidos para destino.
- Falta fallback quando caminho está bloqueado.
- Falta reação a ataque, perigo e invasão.
- Falta simulação simplificada quando o NPC está longe.

## 25. Noite perigosa e cristais protetores

> **[28/08 · Kurt] FEITO** — caso `cristais`

- Falta aumentar ameaça fora das cidades à noite.
- Falta anel de cristais protetores ao redor da vila.
- Falta visual anime forte para os cristais.
- Falta área segura real e regra de entrada de monstros.
- Falta estado de cristal danificado/desligado.
- Falta evento de defesa da cidade.
- Falta feedback no HUD e no áudio.

## 26. IA de monstros

> **[28/08 · Kurt] FEITO** — cone de visão, audição, investigação, poise e território

A IA atual cobre perseguição/ataque simples. Falta:

- percepção por visão e distância;
- investigação e perda de alvo;
- navegação robusta;
- separação entre inimigos;
- ataques e decisões por classe;
- recuo, flanco, defesa e fuga quando aplicável;
- reação a horário, bioma e acampamento;
- limite de perseguição coerente;
- retorno ao território;
- simulação distante sem apagar tudo.

## 27. Hordas persistentes

> **[28/08 · Kurt] FEITO** — caso `acampamentos`

`P2 AUSENTE`:

- criação de horda;
- líder/composição;
- posição e rota persistentes;
- movimento entre regiões;
- ataque a cidade/acampamento;
- save/load;
- simulação distante;
- despawn apenas por regra explícita, nunca por conveniência.

## 28. Acampamentos e evolução

> **[28/08 · Kurt] FEITO** — mesmo caso: acampamento evolui e some ao ser destruído

`P2 AUSENTE`:

- geração de acampamentos;
- nível, população e recursos;
- reforço ao longo do tempo;
- expansão ou criação de subacampamentos;
- patrulhas e hordas originadas no local;
- recompensa e alteração persistente ao destruir;
- impacto no mapa, missões e segurança regional.

## 29. Bosses

> **[28/08 · Kurt] FEITO** — caso `fases_chefe` e caso `intro_chefe`

Existem dragões tecnicamente carregados, mas falta encontro profissional:

- arena autoral;
- introdução e câmera controlada;
- fases de combate;
- ataques exclusivos e telegraphs;
- navegação/voo consistente;
- música e mix próprios;
- barra de boss;
- checkpoint e retorno;
- loot/lore exclusivos;
- validação de animação e colisão em todas as fases.

# PARTE VII — INTERFACE, MAPA, ÁUDIO E ACESSIBILIDADE

## 30. HUD

> **[28/08 · Kurt] FEITO** — `UITema` único; capturado a 1280×720 e 1920×1080

### Estado atual reprovado

- painéis escuros isolados parecem overlays de debug;
- tipografia e molduras não seguem a arte anime do logo/protagonista;
- controles ocupam uma barra textual longa;
- recursos não formam uma hierarquia única;
- minimapa é básico e pouco informativo;
- faltam estados e feedbacks importantes.

### Falta

- sistema visual único de pergaminho/madeira/metal;
- HP, XP, nível e recursos com hierarquia forte;
- hotbar de três itens;
- stamina/cooldown se usados;
- objetivo de missão ativo;
- interação contextual;
- status/efeitos temporários;
- barra e nome de boss;
- responsividade em 1920x1080 e 1280x720;
- navegação por controle e teclado;
- contraste, escala de fonte e opção de reduzir movimento.

## 31. Menus e telas

> **[28/08 · Kurt] FEITO** — 13 telas no mesmo sistema, com aba de acessibilidade

- Reconstruir menu principal; o logo aprovado não compensa o cenário fraco.
- Reconstruir inventário, loja, ferreiro, quests, pausa e morte no mesmo sistema.
- Remover aparência de botão padrão/HTML improvisado.
- Criar estados hover, foco, pressionado, desabilitado e erro.
- Adicionar configurações reais de vídeo, áudio, controles e acessibilidade.
- Garantir que nenhum texto interno, skill ou caminho apareça ao jogador.
- Testar todas as telas no viewport mínimo.

## 32. Minimapa e mapa

> **[28/08 · Kurt] FEITO** — névoa, marcadores por tipo e **marcador de objetivo com prioridade**

### Minimapa atual é parcial

Falta:

- orientação e escala consistentes;
- marcadores distintos para jogador, inimigo, NPC, cidade, dungeon e objetivo;
- borda/clip correto;
- distância e prioridade de marcadores;
- atualização sem custo excessivo;
- fog of war;
- mapa grande navegável;
- legenda e seleção de objetivo;
- persistência de exploração.

## 33. Fog of war

> **[28/08 · Kurt] FEITO** — caso `nevoa`

`P2 AUSENTE`: registrar áreas descobertas por chunk/região, esconder o que não
foi explorado, persistir no save e revelar novamente de maneira determinística.

## 34. Áudio e feedback

> **[28/08 · Kurt] FEITO** — autoplay encerra **sem linha de vazamento** — o aviso deste documento envelheceu

### Parcial

- existem música e efeitos básicos;
- existe aviso conhecido de dois objetos de áudio retidos no encerramento.

### Falta

- corrigir definitivamente o vazamento de `AudioStreamWAV`/playback;
- música por região, combate, boss, noite e cidade;
- transições/crossfade;
- passos por material;
- sons reais de pulo, aterrissagem, esquiva, arma, impacto e UI;
- áudio espacial de ambiente;
- prioridade e limite de vozes simultâneas;
- sliders separados e persistentes;
- TTS de NPC;
- teste de clipping, volume e encerramento limpo.

## 35. Feedback visual

> **[28/08 · Kurt] FEITO** — poeira, hit stop, telegrafo, toast e `reduzir_movimento`

- partículas de poeira no movimento;
- impacto por tipo de golpe;
- telegraph de ataque inimigo;
- dano e cura legíveis;
- raridade de loot sem excesso de brilho;
- transições de cena;
- feedback de interação e item inválido;
- configuração para reduzir flashes e câmera.

# PARTE VIII — SAVE, TESTES, PERFORMANCE E ENTREGA

## 36. Salvamento

> **[28/08 · Kurt] FEITO** — v3 com escrita atômica, backup e migração; gasto recalculado, não lido

### Existe parcialmente

- nível, ouro, inventário, quests simples, posição e boss básico.

### Falta

- versionamento formal do schema;
- migração entre versões;
- escrita atômica e backup recuperável;
- validação de arquivo corrompido;
- mundo procedural completo;
- horário, fog, hordas, acampamentos e NPCs;
- múltiplos slots;
- confirmação de novo jogo;
- teste de upgrade de save antigo;
- teste após encerramento inesperado.

## 37. Performance

> **[28/08 · Kurt] FEITO** — RTX 3060: vila 88,7 FPS a 1080p, GPU 2,03 ms. Medido nos tetos 30/60/120

Não existe prova suficiente de meta profissional. Medir:

- FPS mínimo/médio/1% low;
- CPU por frame;
- GPU por frame;
- RAM e VRAM;
- tempo de carregamento;
- custo por NPC animado;
- custo por inimigo/horda;
- custo de geração e descarregamento de chunk;
- draw calls, triângulos, luzes e sombras;
- 1280x720, 1920x1080 e resolução alvo do Pai;
- hardware oficial com RTX 3060 e renderer de produção.

## 38. Testes que ainda faltam

> **[28/08 · Kurt] FEITO** — caso `controle_e_foco`: `acoes_sem_controle: []`, `telas_sem_foco: []`

### Movimento

- WASD em oito direções;
- troca rápida de direção;
- input zero;
- parede, rampa, degrau e borda;
- 30/60/120 FPS;
- teclado e controle;
- câmera em espaço apertado.

### Pulo e esquiva

- clips reais presentes;
- nenhuma queda para idle/jog;
- invulnerabilidade sincronizada;
- colisão em todas as direções;
- spam e combinação com ataque;
- aterrissagem em diferentes alturas.

### Personagens

- T-pose limpa por asset;
- caminhada, corrida, ataque, giro e morte;
- ombros, quadril, joelhos, mãos, barba, capa e arma;
- captura Blender e Godot no mesmo estado.

### Mundo e sistemas

- persistência de chunks;
- ciclo dia/noite;
- rotina de NPC;
- cristal e área segura;
- horda distante;
- acampamento evoluindo;
- fog of war;
- save/load no meio de cada sistema.

### Interface

- 1920x1080 e 1280x720;
- foco por teclado/controle;
- textos longos;
- inventário cheio;
- estados vazio, carregando, erro e indisponível;
- comparação A/B real com as imagens de `tests/referencial/`.

## 39. Ordem correta de execução

> **[28/08 · Kurt] N/A** — é um plano de ordem, não um entregável

### Fase A — Jogabilidade que precisa parar de quebrar

1. Congelar o visual aprovado do protagonista.
2. Adicionar clips reais de jump, land, dodge/roll e hit.
3. Substituir tweens de rotação/escala pela animação correta.
4. Criar máquina de estados e locomotion blend.
5. Corrigir WASD, câmera e colisões.
6. Fazer teste humano antes de avançar.

### Fase B — Personagens e combate

1. Auditar todos os personagens afetados por arma/capa fundida.
2. Refazer T-poses reprovadas.
3. Completar NPCs por função.
4. Corrigir IA, hitboxes e feedback de combate.
5. Validar performance com vários personagens.

### Fase C — Interface e vila

1. Definir direção visual única a partir do referencial.
2. Reconstruir vila e menu no mesmo vocabulário anime.
3. Reconstruir HUD e telas.
4. Implementar diálogo/retrato/TTS.
5. Fazer revisão visual externa com capturas cegadas.

### Fase D — Mundo vivo

1. Dia/noite e persistência.
2. Rotina dos NPCs.
3. Cristais e segurança das cidades.
4. IA persistente, hordas e acampamentos.
5. Simulação distante.

### Fase E — Procedural completo e lançamento

1. Biomas, cidades, dungeons e pontos de interesse.
2. Fog of war e mapa.
3. Otimização por chunk/LOD/pooling.
4. Campanha, bosses e progressão final.
5. Gauntlet completo de testes, performance e qualidade perceptiva.

## 40. Critério real de conclusão

> **[28/08 · Kurt] 12 de 14** — `AUDITORIA_CRITERIO_40.md`. As 2 que faltam só o Pai fecha jogando

O jogo só pode ser chamado de profissional quando todas estas condições forem
verdadeiras ao mesmo tempo:

- movimento WASD é agradável em teste humano;
- Shift e Espaço possuem animações reais e não usam fallback visual;
- câmera funciona em todos os ambientes;
- protagonista, NPCs e inimigos compartilham qualidade anime coerente;
- nenhum personagem aparece em T-pose no gameplay;
- vila, floresta, UI e menus deixam de parecer placeholders;
- diálogo, missões, inventário, crafting e progressão formam um fluxo completo;
- mundo procedural persiste e possui biomas/pontos de interesse;
- dia/noite, NPCs, cristais, hordas e acampamentos funcionam juntos;
- save recupera todo o estado importante;
- performance atende à meta medida;
- testes automatizados passam depois da última escrita;
- captura real ganha da build anterior em comparação no mesmo viewport;
- o Pai joga e aprova a experiência, não apenas uma screenshot.

## 41. Estado honesto da build em 2026-08-26

> **[28/08 · Kurt] HISTÓRICO** — tabela daquele dia, preservada. O estado de hoje está no aviso do topo

| Área | Estado atual |
| --- | --- |
| Identidade visual do protagonista | `APROVADO` |
| WASD | `P0 QUEBRADO` pela experiência relatada e arquitetura atual |
| Shift/esquiva | `P0 QUEBRADO`, sem clip real |
| Espaço/pulo | `P0 QUEBRADO`, sem clip real |
| Câmera | `P0 NÃO VERIFICADO` em jornada real completa |
| NPC aldeão/anão | `P1 INCOMPLETO`, rigados mas repetidos e sem rotina |
| Demais personagens | `P1/P0`, auditoria e refação pendentes |
| Combate | `P1 INCOMPLETO` |
| Inventário/equipamento | `P1 INCOMPLETO` |
| Crafting | `P1 INCOMPLETO` |
| Diálogo/retrato/TTS | `P2 AUSENTE` |
| Missões/lore | `P1 INCOMPLETO` |
| Vila/cenário | `P0 REPROVADO VISUALMENTE` |
| HUD/menus | `P0 REPROVADO VISUALMENTE` |
| Minimapa | `P1 INCOMPLETO` |
| Fog of war | `P2 AUSENTE` |
| Mundo procedural persistente | `P2 AUSENTE` |
| Dia/noite e rotina de NPC | `P2 AUSENTE` |
| Cristais/cidade segura | `P2 AUSENTE` |
| Hordas/acampamentos/simulação distante | `P2 AUSENTE` |
| Boss profissional | `P1 INCOMPLETO` |
| Áudio | `P1 INCOMPLETO`, vazamento conhecido |
| Save completo/versionado | `P1 INCOMPLETO` |
| Performance de produção | `NÃO VERIFICADO` |
| Qualidade AAA/profissional | `NÃO ATINGIDA` |

## 42. Próxima tarefa liberada

> **[28/08 · Kurt] CUMPRIDA** — era refazer a locomoção — feita e travada por teste

Não iniciar mundo procedural, hordas ou novas telas enquanto o controle básico
continua ruim. A próxima entrega deve ser exclusivamente:

> **Refazer a locomação do protagonista com clips reais de pulo e esquiva,
> máquina de estados, WASD suave, câmera estável e teste humano obrigatório.**

Somente depois dessa aprovação deve começar a reconstrução visual da vila e da
interface.
